# Thermal behavior notes — sconfig selection and stock-parity tuning (2026-12-14)

Behavioral compatibility notes for AmethystOS 0.6.4 thermal/power tuning.
Only our own configuration choices and high-level behavioral conclusions
are recorded here; no proprietary configuration contents are reproduced.

## What was wrong

- Several `mi_thermald` sconfig IDs previously used by AmethystParts and
  `init.amethystos.rc` (9, 12, 13, 20) do not correspond to any thermal
  configuration shipped for the Global SKU. Selecting them was a silent
  no-op: the daemon kept the boot configuration. That affected the
  Battery and Performance profile defaults, camera, and dialer switching.
- Stock firmware enables audio Codec2 suspend and several audio-offload
  features that we had disabled or not set, increasing DSP/CPU residency
  during music playback.
- Two SurfaceFlinger props (latch pacing pair, GL backpressure) and the
  touch timer differed from stock Global firmware defaults.

## Changes in 0.6.4

- **sconfig remap** to IDs that ship a Global configuration file:
  Battery profile → 7 (class0), Performance/Game → 19 (mgame),
  Camera → 15, Dialer → 5 (phone), Video/YouTube → 11 (video).
  Balanced remains 0 (normal). Applied in `ThermalProfileHelper.kt`,
  `init.amethystos.rc`, and telemetry labels.
- **Restored missing blobs**: the dolbyvision thermal configurations
  present in stock ODM but missed by our extraction (vendor commit
  `20f5910`).
- **Audio props**: `vendor.qc2audio.suspend.enabled=true` plus stock
  offload track/multiaac/gapless and HAL output-suspend props.
- **SurfaceFlinger props**: latch pair and GL backpressure set to stock
  values; touch timer 400 → 200 ms. The idle timer stays at our tuned
  600 ms (stock: 1100 ms).
- **INTERACTION hint**: silver min-freq pin lowered (1228800 → 787200)
  and WALT adaptive high/low pair on the gold cluster added, mirroring
  the stock scroll-boost approach (adaptive frequencies instead of
  sustained min-freq pins). New `adaptiveLowFreqGold` powerhint node.

## Acceptance tests (on device, next flash)

Fixed workloads, screen-on, Wi-Fi, 50% brightness (see
`docs/PERFORMANCE.md`, `scripts/measure-gfxinfo.sh`,
`scripts/measure-overnight.sh`):

1. **Video**: 30 min 1080p YouTube → skin/battery temperature and
   batterystats vs the 0.6.3 baseline; confirm
   `/sys/class/thermal/thermal_message/sconfig` reads `11` while playing.
2. **Browsing**: 20 min fixed scroll workload → gfxinfo p50/p99 not worse
   than 0.6.3 (13 ms / 36 ms), battery-temperature delta lower.
3. **Music**: 30 min playback → audioserver CPU ≈ 0, no thermal rise
   trend; screen-off playback engages the offload path
   (`dumpsys media.audio_flinger`).
4. **Profiles**: Battery → sconfig `7`; Performance → `19`; camera
   recording → `15`; phone call → `5`.
5. **Regression**: `post-flash-check.sh` PASS, no new AVC denials or
   tombstones, overnight drain ≤ 1.5%/h (coulomb-based).

## Known unknowns

- Which regional thermal map a given unit selects depends on its
  hardware version; Global and India maps agree on the IDs used above.
- The exact trigger semantics of the stricter `per-*` configuration
  series live in the stock framework writer and were not needed here.
