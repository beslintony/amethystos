# Research addendum — ecosystem, kernel, stock glue (2026-12-14)

Sources: full clones/fetches of BluedMC (EvoX/Rising), Daxandere (our base),
xiaomi-amethyst (PixelOS), Novicio, amethyst-playground (original bring-up),
MiCode flourite-v-oss, Fairphone FP6 (official LineageOS SM7635), PAL source,
custom-kernel repos. Tags: (a) verified in fetched source, (b) README/forum
claim, (c) not found. Two research passes (ROM landscape + kernel/stock).

## Ecosystem map (a)

- One bring-up lineage: `amethyst-playground` → forks BluedMC (Evolution X /
  RisingOS), xiaomi-amethyst (PixelOS), Novicio (LOS/crDroid/DerpFest), Daxandere
  (clean LOS 24, our base). **No official LineageOS/crDroid/ArrowOS amethyst.**
- Xiaomi has **never released amethyst kernel/DTS source** (open MiCode issues).
  Official sibling: `flourite-v-oss` (6.1.68, SM7635-AC) whose devicetree ships
  an amethyst overlay. Community OSS kernels rebuild on flourite+FP6 pieces.

## Kernel verdict: stay prebuilt (a/b)

- Every ROM ships prebuilt stock 6.1.138 (`TARGET_NO_KERNEL_OVERRIDE`).
- BluedMC's OSS 6.1.194 kernel: **boot unresolved** per its own
  `BUILDING.amethyst.md` — 2 CRC mismatches, 107 stock modules without
  providers, `sched-walt.ko` needs `metis/mist`. EvoX releases still carry prebuilt.
- OSS drops Xiaomi's unpublished boost modules (`migt/metis/miev/mi_*`,
  `perf_helper`...) — stock init chmods their sysfs; on OSS those lines go dead.
- Scheduler/memory config is identical everywhere (a): WALT is a QTI vendor
  module (`=m`, governor `"walt"`), schedutil fallback, utilclamp/EAS on,
  **MGLRU on** (`CONFIG_LRU_GEN_ENABLED=y` in gki_defconfig — nothing to enable),
  DAMON on, PSI on, **sched_ext absent** in all 6.1 trees.
- PERFORMANCE.md "OSS kernel evaluation (0.3)" → **close as blocked upstream**;
  revisit only if/when BluedMC boots a source kernel. Custom Google-GKI kernels
  (TechAmethyst / chknkernel, 6.1.172–176, KSU/SUSFS or schedutil-default)
  exist as flashable experiments, shipped by no ROM.

## Audio (a) — our fix matches the proven trees

| Tree | DAP |
|---|---|
| BluedMC (EvoX/Rising), Novicio | stock `libhwdap.so`, DAX 3.8.5.20 |
| Daxandere (our previous base) | `libswdap.so`, DAX 3.7.0.8 ← the spinning outlier |
| PixelOS, playground | no Dolby at all |

No public report of the PregainHandler spin exists — inherited Dax bug,
now fixed in 0.6.3 (host-verified in built image; runtime proof pending flash).

`adsp_sleep_monitor.conf`: **no reader found** in PAL, device trees, or kernel
(c). Kernel `adsp_sleepmon.c` panic defaults are driver-side
(`LPI_WAIT_TIME=15` etc., debugfs panic state); PAL votes via ioctl
(`ADSPSLEEPMON_IOCTL_AUDIO_ACTIVITY`, gated `-DADSP_SLEEP_MONITOR`). Our
committed vendor copy (1/1, from stock vendor.img extraction) is therefore
likely inert or firmware-read — harmless either way; don't claim OSS-verified
stock parity for it. The ODM blob (0/0) also ships. Monitor post-flash logs.

## Memory/ZRAM/swappiness — traced the real boot chain (a)

- `vendor/etc/init/hw/init.qti.kernel.rc` (stock blob): `on init` →
  `start memory-boot` → `init.kernel.post_boot-memory.sh`: ZRAM 75% RAM cap
  6 GB ✓ (matches observed 6144 MB), dedup on, **swappiness 160 for amethyst**,
  `compaction_proactiveness=0`.
- `on property:sys.boot_completed=1` → `kernel-post-boot` (volcano WALT tuning
  via chip-family dispatcher) **and** `qcom-post-boot` (generic
  `init.qcom.post_boot.sh`) start concurrently. Generic script's global
  swappiness=100 writes live in non-volcano branches; its volcano path
  (`configure_memory_parameters`) appears not to overwrite global swappiness,
  so **160 probably survives** — verify on device when booted
  (`/proc/sys/vm/swappiness` is shell-denied; needs a privileged read).
- **ZRAM algorithm is NOT forced** (except lz4 for Go/low-RAM): memory script
  only sets lz4 when `low_ram=true`. No `ZRAM_DEF_COMP_*` override found in
  vendor fragments → kernel default, most likely **lzo-rle**. Observed ratio
  2.83× (385 MB phys / 1090 MB swapped). Concrete experiment for 0.6.4:
  `echo zstd > /sys/block/zram0/comp_algorithm` in
  `configure_zram_parameters` before disksize (runs at `on init`, correct
  order) — measure ratio + swap-in latency. `CONFIG_CRYPTO_ZSTD=y` ✓.

## Power/thermal deltas worth A/B-ing (a)

- **powerhint**: BluedMC = 43 actions (WALT `/proc/sys/walt/*` nodes,
  core_ctl, bus_dcvs, GAME/LOW_POWER/EXPENSIVE_RENDERING) + `AdpfConfig`
  (uclamp Init=162 High=480 Low=2, report 166 ms). Ours (Dax-derived) = stripped
  set, no `/proc/sys/walt` (SELinux: labelled plain `proc` — deliberate in Dax),
  no AdpfConfig. Cherry-pick candidate: AdpfConfig only, A/B via gfxinfo.
  Note branch drift in docs vs JSON — trust the JSON.
- **Thermal sconfig**: ours/Dax = 0 (deliberate), Blued/Pixel/Novicio = 20
  ("mgme" written at boot_completed in stock-derived init), playground = 19.
  Unexplained divergence; A/B idle + sustained-load skin temps.
- Display idle timer: stock odm.prop 1100 ms; ours 600 ms (0.6.1). Keep.
- Already aligned with stock-derived trees ✓: UFS clkscale/hibern8 off at
  init (on in charger), SmartPA restart block, `qc2audio.suspend.enabled=false`,
  `rx_wakelock_timeout=0`, MIGT/metis sysfs chmods (0777 — hardening candidate
  BluedMC claimed but never landed; dead `fan_control` services ship in all trees).

## Camera (a/b)

- Global SKU has **no telephoto hardware** (BluedMC MiuiCamera README profile
  table); ID 4 is logical/in-sensor-zoom — our overlay already ignores 4/5/6 ✓.
- 200 MP full-res is not exposed via Camera2 (verified live dump earlier) —
  ceiling is HAL-level, not app-level. MiuiCamera optional module exists for
  other trees if ever wanted (non-goal per FEATURES.md).

## OTA (a) — we're ahead; keep delta, skip EROFS for now

- No other tree does delta OTA or EROFS images (all ext4 by decision, e.g. Dax
  DECISIONS D004; EvoX ships 3.6–3.9 GB full zips via SourceForge).
- Our 0.6.2→0.6.3 delta (8.8 MB, signed, metadata verified) is the first
  working in-ROM update path on this device. Archive target-files per build
  from now on (`obj/PACKAGING/target_files_intermediates/...` or zip it in
  `build.sh`/`release.sh`) and delta generation becomes one command.
- EROFS: novel on SM7635, was reverted here in 0.3.1 — only retry as isolated
  experiment after delta pipeline is routine.

## Updated backlog

| # | Item | Test |
|---|---|---|
| 0 | Verify Pregain thread dead on 0.6.3 (post-flash `top -H`) | thread ≈0%, load <1 in doze |
| 1 | Archive TF per build; publish delta via `ota_json.py`; fill TESTING.md | Updater offers 0.6.3 on a 0.6.2 device |
| 2 | ZRAM zstd A/B (one-line in memory script) | ratio vs 2.83×, launch/swap latency |
| 3 | Confirm swappiness=160 + `lru_gen/enabled` on device (privileged read) | sysfs values |
| 4 | AdpfConfig cherry-pick A/B; sconfig 0-vs-20 A/B | gfxinfo p50, skin temp, idle drain |
| 5 | Hey Google audioserver crash check (other trees warn) | enable GA, watch audioserver CPU |
| 6 | Close OSS-kernel + MGLRU items in PERFORMANCE.md (blocked/done) | docs |
