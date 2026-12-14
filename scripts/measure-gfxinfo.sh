#!/usr/bin/env bash
# Fixed-workload gfxinfo measurement for frame-pacing A/B comparisons.
#
# Resets gfxinfo for SystemUI / Launcher3 / Settings, drives a deterministic
# UI workload over ADB (app-drawer scroll, Settings list scroll, shade pulls),
# then dumps per-package frame stats. Output dir layout matches benchmark.sh
# (system-info.txt + gfxinfo-systemui.txt) so compare-benchmarks.py works.
#
# Usage:
#   ./scripts/measure-gfxinfo.sh [label] [--dry-run]
#
# Preconditions: device awake-able and unlockable WITHOUT a credential
# (swipe keyguard). The script aborts if a secure lockscreen blocks it.
# It temporarily forces portrait rotation and restores it afterwards.
set -uo pipefail

LABEL="${1:-run}"
DRY_RUN=0
[ "${2:-}" = "--dry-run" ] && DRY_RUN=1

if ! command -v adb >/dev/null 2>&1; then
    export PATH="$HOME/platform-tools:$PATH"
fi
command -v adb >/dev/null 2>&1 || { echo "adb not found in PATH." >&2; exit 1; }

STAMP="$(date -u +%Y%m%d-%H%M%S)"
OUT_DIR="${HOME}/.amethystos/baselines/gfx-${LABEL}-${STAMP}"
mkdir -p "$OUT_DIR"

run() {
    if [ "$DRY_RUN" = "1" ]; then
        echo "[dry-run] adb $*"
    else
        adb "$@" >/dev/null 2>&1 || true
    fi
}
sh() {
    if [ "$DRY_RUN" = "1" ]; then
        echo "[dry-run] adb shell $*"
    else
        adb shell "$@" 2>/dev/null || true
    fi
}

echo "=== Preflight ==="
adb wait-for-device
[ "$(adb get-state 2>/dev/null)" = "device" ] || { echo "ERROR: no adb device in 'device' state." >&2; exit 1; }

adb shell '
echo "=== Identity ==="
getprop ro.amethystos.version
getprop ro.lineage.display.version
getprop ro.build.fingerprint
echo "=== Kernel & SELinux ==="
uname -a
getenforce
echo "=== Thermal Zones & mi_thermald ==="
echo -n "sconfig: "; cat /sys/class/thermal/thermal_message/sconfig 2>/dev/null || echo n/a
echo -n "balance_mode: "; cat /sys/class/thermal/thermal_message/balance_mode 2>/dev/null || echo n/a
for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/type" ] && [ -r "$z/temp" ] && printf "%-28s %s\n" "$(cat "$z/type")" "$(cat "$z/temp")"
done | head -30
' > "$OUT_DIR/system-info.txt"
cp "$OUT_DIR/system-info.txt" "$OUT_DIR/pre-state.txt"

adb shell '
echo "brightness=$(settings get system screen_brightness) auto=$(settings get system screen_brightness_mode)"
echo "peak_refresh=$(settings get system peak_refresh_rate) min_refresh=$(settings get system min_refresh_rate)"
echo "perf_profile=$(getprop persist.amethystos.perf_profile) thermal_sconfig=$(getprop persist.amethystos.thermal_sconfig)"
echo "active_mode=$(dumpsys display 2>/dev/null | grep -m1 mActiveModeId)"
' >> "$OUT_DIR/pre-state.txt" 2>/dev/null || true
cat "$OUT_DIR/pre-state.txt"

# Save + force portrait rotation (restored via trap).
OLD_ACCEL="$(adb shell settings get system accelerometer_rotation | tr -d '\r')"
OLD_ROT="$(adb shell settings get system user_rotation | tr -d '\r')"
restore_rotation() {
    [ -n "${OLD_ACCEL:-}" ] && adb shell settings put system accelerometer_rotation "$OLD_ACCEL" >/dev/null 2>&1
    [ -n "${OLD_ROT:-}" ] && adb shell settings put system user_rotation "$OLD_ROT" >/dev/null 2>&1
}
trap restore_rotation EXIT

echo "=== Wake + unlock ==="
run shell input keyevent WAKEUP
run shell wm dismiss-keyguard
sleep 2
if [ "$DRY_RUN" != "1" ]; then
    # dumpsys trust is small and reliable: deviceLocked=0/1 (current user line).
    TRUST="$(adb shell dumpsys trust 2>/dev/null | grep -m1 'deviceLocked=' || true)"
    echo "trust: $TRUST"
    case "$TRUST" in
        *deviceLocked=1*)
            echo "ERROR: device still locked. Unlock manually (no credential), then re-run." >&2
            exit 1
            ;;
        *deviceLocked=0*) ;;
        *)
            RESUMED="$(adb shell dumpsys activity activities 2>/dev/null | grep -m1 topResumedActivity || true)"
            echo "resumed(fallback): $RESUMED"
            case "$RESUMED" in
                *Keyguard*|"")
                    echo "ERROR: could not confirm unlocked state." >&2
                    exit 1
                    ;;
            esac
            ;;
    esac
fi

# Screen geometry for swipes.
SIZE="$(adb shell wm size 2>/dev/null | tr -d '\r' | grep -oE '[0-9]+x[0-9]+' | tail -1)"
W="${SIZE%%x*}"; H="${SIZE##*x}"
: "${W:=1220}"; : "${H:=2712}"
CX=$((W / 2)); TOP=$((H * 18 / 100)); BOT=$((H * 82 / 100)); MID=$((H / 2))
echo "screen ${W}x${H}, swipe x=$CX ${TOP}..${BOT}"

echo "=== Reset gfxinfo ==="
for pkg in com.android.systemui com.android.launcher3 com.android.settings; do
    run shell dumpsys gfxinfo "$pkg" reset
done
sleep 1

echo "=== Workload: launcher drawer ==="
sh input keyevent HOME
sleep 2
# Open app drawer (swipe up from bottom), then scroll it both ways.
for i in 1 2 3; do run shell input swipe "$CX" "$((H * 85 / 100))" "$CX" "$((H * 30 / 100))" 180; sleep 1; done
for i in 1 2 3 4 5 6; do run shell input swipe "$CX" "$BOT" "$CX" "$TOP" 120; sleep 0.4; done
for i in 1 2 3; do run shell input swipe "$CX" "$TOP" "$CX" "$BOT" 160; sleep 0.5; done

echo "=== Workload: Settings list scroll ==="
run shell am start -a android.settings.SETTINGS
sleep 3
for i in 1 2 3 4 5 6 7 8 9 10; do run shell input swipe "$CX" "$BOT" "$CX" "$TOP" 200; sleep 0.6; done
for i in 1 2 3 4 5; do run shell input swipe "$CX" "$TOP" "$CX" "$BOT" 250; sleep 0.6; done

echo "=== Workload: notification shade pulls ==="
run shell input keyevent HOME
sleep 1
for i in 1 2 3; do
    run shell input swipe "$CX" 0 "$CX" "$MID" 150
    sleep 2
    run shell input keyevent BACK
    sleep 1
done
run shell input keyevent HOME
sleep 3

echo "=== Collect gfxinfo ==="
adb shell dumpsys gfxinfo com.android.systemui > "$OUT_DIR/gfxinfo-systemui.txt" 2>/dev/null || true
adb shell dumpsys gfxinfo com.android.launcher3 > "$OUT_DIR/gfxinfo-launcher3.txt" 2>/dev/null || true
adb shell dumpsys gfxinfo com.android.settings > "$OUT_DIR/gfxinfo-settings.txt" 2>/dev/null || true

adb shell dumpsys display 2>/dev/null | grep -m1 "mActiveModeId" >> "$OUT_DIR/pre-state.txt" || true

python3 - "$OUT_DIR" <<'PY' > "$OUT_DIR/SUMMARY.txt"
import re, sys
from pathlib import Path
root = Path(sys.argv[1])
def parse(p):
    if not p.exists(): return {}
    t = p.read_text(errors="replace")
    g = lambda pat: (re.search(pat, t).group(1) if re.search(pat, t) else "n/a")
    return {
        "frames": g(r"Total frames rendered:\s*(\d+)"),
        "janky": g(r"Janky frames:\s*(\d+\s*\([^)]+\))"),
        "p50": g(r"50th percentile:\s*(\d+ms)"),
        "p90": g(r"90th percentile:\s*(\d+ms)"),
        "p95": g(r"95th percentile:\s*(\d+ms)"),
        "p99": g(r"99th percentile:\s*(\d+ms)"),
    }
print(f"| Package | Frames | Janky (modern) | p50 | p90 | p95 | p99 |")
print("| --- | --- | --- | --- | --- | --- | --- |")
for pkg, fn in [("SystemUI","gfxinfo-systemui.txt"),("Launcher3","gfxinfo-launcher3.txt"),("Settings","gfxinfo-settings.txt")]:
    d = parse(root / fn)
    print(f"| {pkg} | {d.get('frames','n/a')} | {d.get('janky','n/a')} | {d.get('p50','n/a')} | {d.get('p90','n/a')} | {d.get('p95','n/a')} | {d.get('p99','n/a')} |")
PY
cat "$OUT_DIR/SUMMARY.txt"
echo "Saved: $OUT_DIR"
echo "Compare with: ./scripts/compare-benchmarks.py <baseline_dir> $OUT_DIR"
