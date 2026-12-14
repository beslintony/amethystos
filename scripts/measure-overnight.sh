#!/usr/bin/env bash
# Overnight idle-drain measurement (start/collect pair).
#
#   ./scripts/measure-overnight.sh start [label]    # evening: snapshot + reset batterystats
#   ./scripts/measure-overnight.sh collect <dir>    # morning (>=6h later): dump + SUMMARY
#
# Drain is computed from COULOMB counters in batterystats ("Screen off
# discharge"), NOT the per-uid mAh model — the model overestimates radio/OOS
# cost badly when the modem is out of service. See docs/MEASURING.md.
set -uo pipefail

if ! command -v adb >/dev/null 2>&1; then
    export PATH="$HOME/platform-tools:$PATH"
fi
command -v adb >/dev/null 2>&1 || { echo "adb not found in PATH." >&2; exit 1; }

CMD="${1:-}"
case "$CMD" in
    start)
        LABEL="${2:-run1}"
        STAMP="$(date -u +%Y%m%d-%H%M%S)"
        OUT_DIR="${HOME}/.amethystos/baselines/overnight-${LABEL}-${STAMP}"
        mkdir -p "$OUT_DIR"
        adb wait-for-device
        [ "$(adb get-state 2>/dev/null)" = "device" ] || { echo "ERROR: no adb device." >&2; exit 1; }

        {
            echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
            echo "version=$(adb shell getprop ro.amethystos.version | tr -d '\r')"
            echo "incremental=$(adb shell getprop ro.build.version.incremental | tr -d '\r')"
            echo "perf_profile=$(adb shell getprop persist.amethystos.perf_profile | tr -d '\r')"
            echo "thermal_sconfig=$(adb shell getprop persist.amethystos.thermal_sconfig | tr -d '\r')"
            echo "brightness=$(adb shell settings get system screen_brightness | tr -d '\r') auto=$(adb shell settings get system screen_brightness_mode | tr -d '\r')"
            echo "peak_refresh=$(adb shell settings get system peak_refresh_rate | tr -d '\r') min_refresh=$(adb shell settings get system min_refresh_rate | tr -d '\r')"
            echo "airplane=$(adb shell settings get global airplane_mode_on | tr -d '\r')"
        } > "$OUT_DIR/start-state.txt"

        adb shell dumpsys battery > "$OUT_DIR/battery-start.txt" 2>/dev/null || true
        adb shell dumpsys telephony.registry > "$OUT_DIR/telephony-start.txt" 2>/dev/null || true
        cp "$OUT_DIR/start-state.txt" "$OUT_DIR/state.txt"

        echo "Resetting batterystats..."
        adb shell dumpsys batterystats --reset
        adb shell dumpsys batterystats 2>/dev/null | grep -E "Start clock time|Time on battery:" | head -3

        cat <<EOF

Overnight run armed in: $OUT_DIR

Now:
  1. UNPLUG USB. Do not charge overnight.
  2. Leave Wi-Fi + SIM as you normally would (note signal conditions here:
     good / poor / out-of-service — it dominates the radio estimate).
  3. In the morning (>=6h), plug back in and run:
       ./scripts/measure-overnight.sh collect $OUT_DIR
EOF
        ;;
    collect)
        OUT_DIR="${2:-}"
        [ -d "$OUT_DIR" ] || { echo "Usage: $0 collect <overnight_dir_from_start>" >&2; exit 2; }
        adb wait-for-device
        [ "$(adb get-state 2>/dev/null)" = "device" ] || { echo "ERROR: no adb device." >&2; exit 1; }

        echo "collect_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT_DIR/state.txt"
        adb shell dumpsys batterystats > "$OUT_DIR/batterystats.txt" 2>/dev/null || true
        adb shell dumpsys battery > "$OUT_DIR/battery-end.txt" 2>/dev/null || true
        adb shell dumpsys telephony.registry > "$OUT_DIR/telephony-end.txt" 2>/dev/null || true

        python3 - "$OUT_DIR" <<'PY' > "$OUT_DIR/SUMMARY.txt"
import re, sys
from pathlib import Path
root = Path(sys.argv[1])
bs = (root / "batterystats.txt").read_text(errors="ignore")

def dur_seconds(s):
    if not s: return 0.0
    total = 0.0
    # Strip tokens largest-first so "403ms" is never misread as minutes.
    for pat, mul, conv in [(r"(\d+)ms", 0.001, int), (r"(\d+)h", 3600, int),
                            (r"(\d+)m", 60, int), (r"(\d+(?:\.\d+)?)s", 1, float)]:
        m = re.search(pat, s)
        if m:
            total += conv(m.group(1)) * mul
            s = s.replace(m.group(0), " ", 1)
    return total

def find(pat, txt=bs, group=1):
    m = re.search(pat, txt)
    return m.group(group) if m else None

def find_dur(pat, txt=bs):
    m = re.search(pat, txt)
    return dur_seconds(m.group(1)) if m else 0.0

capacity = float(find(r"Estimated battery capacity:\s*(\d+)") or 4800)
off_discharge = float(find(r"Screen off discharge:\s*([\d.]+)") or 0)
on_discharge = float(find(r"Screen on discharge:\s*([\d.]+)") or 0)
total_discharge = float(find(r"\n\s*Discharge:\s*([\d.]+)") or 0)
deep_discharge = float(find(r"Device deep doze discharge:\s*([\d.]+)") or 0)
# "Time on battery screen off: X realtime, Y uptime"
m = re.search(r"Time on battery screen off:\s*([^\n]+)", bs)
off_realtime_h = 0.0
if m:
    m2 = re.search(r"realtime", m.group(1))
    seg = m.group(1).split("realtime")[0]
    off_realtime_h = dur_seconds(seg) / 3600
screen_on_s = find_dur(r"Screen on:\s*([^\n]+)")
pct_per_h = (off_discharge / capacity * 100 / off_realtime_h) if off_realtime_h > 0 else 0.0
deep_pct_h = (deep_discharge / capacity * 100 / off_realtime_h) if off_realtime_h > 0 else 0.0

print("# Overnight idle-drain summary")
print()
state = (root / "state.txt").read_text(errors="ignore") if (root / "state.txt").exists() else ""
print("```")
print(state.strip())
print("```")
print()
print(f"| Metric | Value |")
print(f"| --- | --- |")
print(f"| Capacity (mAh) | {capacity:.0f} |")
print(f"| Screen-off realtime | {off_realtime_h:.2f} h |")
print(f"| Screen-on time | {screen_on_s/60:.1f} min |")
print(f"| Discharge total / off / on (mAh) | {total_discharge:.0f} / {off_discharge:.0f} / {on_discharge:.0f} |")
print(f"| **Screen-off drain** | **{pct_per_h:.2f} %/h** (gate: <=1.50 %/h) |")
print(f"| Deep-doze drain | {deep_pct_h:.2f} %/h ({deep_discharge:.0f} mAh) |")
print()
print("## Kernel wakelocks (top by time)")
kw = []
for name, dur, cnt in re.findall(r"Kernel Wake lock ([^:]+):\s*([^\n(]+)\((\d+) times\)", bs):
    kw.append((dur_seconds(dur), name.strip(), cnt, dur.strip()))
for secs, name, cnt, raw in sorted(kw, reverse=True)[:10]:
    print(f"- {name}: {raw} ({cnt}x)")
print()
print("## Top per-uid consumers (model estimate, indicative only)")
seen = {}
for uid, mah in re.findall(r"^\s+UID (1041|1000|0|1001|2000|u0a\d+):\s*([\d.]+)", bs, re.M):
    if uid not in seen:
        seen[uid] = float(mah)
for uid, mah in sorted(seen.items(), key=lambda kv: -kv[1])[:8]:
    print(f"- UID {uid}: {mah} mAh")
print()
oos = find(r"oos\s+([0-9.]+%[^\n]*)")
if oos: print(f"Cellular OOS: {oos}")
wifi = find(r"Wifi Battery drain: ([^\n]+)")
if wifi: print(f"WiFi drain (connectivity acct): {wifi}")
print()
print("VERDICT:", "PASS" if 0 < pct_per_h <= 1.5 else ("FAIL" if pct_per_h > 1.5 else "CHECK WINDOW (0 screen-off hours?)"))
PY
        cat "$OUT_DIR/SUMMARY.txt"
        echo "Saved: $OUT_DIR"
        ;;
    *)
        echo "Usage: $0 start [label] | collect <overnight_dir>" >&2
        exit 2
        ;;
esac
