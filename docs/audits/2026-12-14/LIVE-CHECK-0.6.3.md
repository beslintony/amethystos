# Live check — 0.6.3 v2 in daily use (2026-12-14 ~10:15, uptime 16 min)

Device: 24115RA8EG, `24.0-20261214-UNOFFICIAL-AmethystOS-amethyst`
(incremental 1797237333), screen mostly off since flash (39 s screen-on in
the current batterystats window) — idle-desk profile, not yet a
daily-driver stress sample.

## Verified working

- **Audio spin stays dead**: Dolby Pregain Handler 0.0% CPU, TIME+ 0:00.00
  after 16 min (0.6.2: 99.5%, 186:58). audioserver uid drain ~0 (0.15 mAh
  window vs 405 mAh on 0.6.2).
- Suspend health: SuspendControl total delay 19.6 s/181× and failed-suspend
  2.0 s/9× (0.6.2: 215 s/1746×, 49 s/83×). userspace-abort 2.8 s/261×.
- Zero crashes/FATALs, zero AVC denials, no new tombstones since v1's C2
  crash (08:45). post-flash-check PASS. Fingerprint HAL deaths 0.
- LMKD kills 0, MGLRU on (`lru_gen/enabled=0x3`), refresh peak=120/min=0.
- Thermals: battery 25.2 °C; hottest CPU zones ~40 °C (charging + setup).

## Improvement candidates (priority order)

1. **Prove idle drain on 0.6.3** — current window is 19 min, mostly
   suspended/charging; coulomb counters are quantization noise at this
   scale. Overnight unplugged run (Wi-Fi + SIM, controlled signal) for a
   real screen-off %/h vs the 0.55%/h measured on 0.6.2.
2. **Dolby end-to-end playback test** — C2/DMS services survive the boot
   path, but HW-DAP parameter writes (shared_ptr ABI path, new vs fork SW
   runtime) are unproven until real Atmos playback + preset toggle.
   Also: LunarisDolby holds ACCESS_LOCAL_NETWORK since boot and logs
   AppOps "op not finished (169)" ~1/min (15× in first 16 min) — check
   whether the service needs it; test revoke.
3. **Frame pacing** — SystemUI p50 13 ms on both builds (>8.3 ms @120 Hz);
   current samples are boot-dominated (p99 129 ms). Reset gfxinfo, run a
   fixed scroll workload, then A/B: BluedMC `AdpfConfig` uclamp cherry-pick,
   SF latch swap, idle-timer 600↔800 ms.
4. **ZRAM zstd** — post-boot memory script never forces an algorithm
   (lzo-rle kernel default likely; 2.83× ratio on 0.6.2). One-line A/B in
   `init.kernel.post_boot-memory.sh` before disksize.
5. **Thermal sconfig 0 vs 20** — stock daemon default unknown (stock rc
   only chowns); ours 0, Blued/Pixel 20. A/B with skin-temp + drain.
6. **Publish the verified delta OTA** (8.6 MB, in releases/0.6.3/) +
   populate `docs/ota/amethyst.json`; archive target-files per build
   (v2 TF still only in `out/` intermediates).
7. **Docs**: CHANGELOG/ROADMAP still describe 0.6.2 as current; TESTING.md
   43 unchecked — fold in this audit series (docs/audits/2026-12-14/) when
   updating.
8. **Watch**: load average 3.5–4.2 at idle-awake while cpuinfo shows ≤1%
   per process (D-state tasks?); CPU zones ~40 °C under light load/charging
   — recheck under sustained load (4K recording soak still unchecked).
   Fingerprint accepts=0 this boot (device not yet FP-unlocked; UDFPS
   LHBM caveat from upstream TESTING still unverified here).
