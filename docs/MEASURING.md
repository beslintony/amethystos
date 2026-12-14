# Measuring performance and battery (runbook)

Two repeatable procedures replace ad-hoc `dumpsys` grabs. Both write into
`~/.amethystos/baselines/` and are designed for A/B comparisons
(before/after a tuning change, old build vs new build).

## 1. Fixed-workload gfxinfo — `scripts/measure-gfxinfo.sh`

```bash
./scripts/measure-gfxinfo.sh baseline2026        # label is free-form
./scripts/compare-benchmarks.py <old_dir> <new_dir>
```

What it does:

1. Snapshots state (version, brightness, peak/min refresh, perf profile,
   sconfig, thermals) into `pre-state.txt`.
2. Wakes the device and dismisses the keyguard. **Aborts if a secure
   lockscreen blocks it** — unlock manually first.
3. Forces portrait (restores your rotation setting afterwards).
4. Resets gfxinfo for SystemUI, Launcher3, Settings.
5. Drives a fixed workload (~2–3 min): app-drawer scroll both ways,
   Settings list scroll (10 up / 5 down), 3 notification-shade pulls.
6. Dumps per-package gfxinfo + a parsed `SUMMARY.txt` table
   (frames, janky %, p50/p90/p95/p99).

Notes/limits:

- Deterministic-ish, not perfectly: background sync, thermals, and radio
  state add noise. Run twice per configuration and take the median;
  compare like-for-like (same brightness, same refresh settings).
  The 0.6.3 baseline (`gfx-baseline063-20261214-092141`) ran with
  auto-brightness on (`brightness=1 auto=1`, dim indoor) — fix brightness
  manually before A/B runs so the variable is controlled.
- `--dry-run` prints every adb command without touching the UI.
- Output layout matches `benchmark.sh` (`system-info.txt`,
  `gfxinfo-systemui.txt`, …) so `compare-benchmarks.py` works directly.
- Unlock check uses `dumpsys trust` (`deviceLocked=0/1`) after
  `wm dismiss-keyguard`; if it aborts, no numbers were collected.

## 2. Overnight idle drain — `scripts/measure-overnight.sh`

```bash
# Evening (device plugged in is fine for setup):
./scripts/measure-overnight.sh start run1
#   -> prints the run dir; then UNPLUG and leave it alone overnight

# Morning (>= 6 h later, after plugging back in):
./scripts/measure-overnight.sh collect ~/.amethystos/baselines/overnight-run1-<stamp>
```

`start` snapshots battery/radio/display state and resets batterystats.
`collect` dumps fresh batterystats and writes `SUMMARY.txt` with:

- **Screen-off drain %/h** from coulomb counters
  (`Screen off discharge` ÷ estimated capacity ÷ screen-off realtime hours)
- Deep-doze drain, screen-on time, top kernel wakelocks
  (`userspace-abort`, `SuspendControl.*`, UART/BT), top per-uid consumers,
  cellular out-of-service share
- PASS/FAIL vs the release gate: **screen-off ≤ 1.5 %/h**

Interpretation warnings (learned the hard way):

- Use coulomb numbers, not the per-uid mAh *model*. With the modem
  out-of-service (indoor/no signal) the model charged 316 mAh to
  `mobile_radio` while connectivity accounting said 68 mAh. Record signal
  conditions at `start` (the script saves telephony state for exactly this).
- Windows shorter than ~6 h or mostly on-charger are quantization noise
  (fuel-gauge steps), not rates.
- For a clean A/B, vary one thing (airplane on/off, signal location,
  tuning) and keep everything else identical.

## Release gate (from PERFORMANCE.md)

A performance/battery release is ready when:

- overnight idle drain ≤ 1.5 %/h with Wi-Fi + SIM,
- 120 Hz UI jank not worse than the previous release (this script),
- 30 min 4K recording without overheating/frame drops (manual test),
- no new wakelock/crash in the overnight summary.
