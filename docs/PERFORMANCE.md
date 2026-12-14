# Performance and battery plan

The goal is a phone that feels fast at 120 Hz, stays cool, and loses little
power overnight. Every change needs a before/after measurement and a rollback.

## Baseline first

Collect a baseline on a clean flash before tuning:

```bash
# Frame timing / jank
adb shell dumpsys gfxinfo com.android.systemui reset
adb shell dumpsys gfxinfo com.android.systemui

# CPU/GPU frequency and residency
adb shell dumpsys cpuinfo
adb shell cat /sys/class/kgsl/kgsl-3d0/gpu_busy_percentage
adb shell cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq

# Thermal
adb shell cat /sys/class/thermal/thermal_zone*/temp

# Battery
adb shell dumpsys batterystats --reset
# ... run a fixed workload / overnight idle ...
adb shell dumpsys batterystats > batterystats.txt
```

Fixed workloads:

- 30 min YouTube 1080p over Wi-Fi, 50% brightness, speaker.
- 30 min camera preview + 4K recording.
- 20 min 120 Hz UI scrolling.
- 8 h overnight idle with Wi-Fi and SIM.
- 30 min gaming (if used).

Record: battery percent, peak skin temperature, average FPS, jank %, and the
top wakelocks.

Repeatable procedures (see [MEASURING.md](MEASURING.md)):

```bash
./scripts/measure-gfxinfo.sh <label>            # fixed UI workload -> gfxinfo baseline
./scripts/measure-overnight.sh start <label>    # evening: snapshot + reset batterystats
./scripts/measure-overnight.sh collect <dir>    # morning: screen-off %/h from coulomb counters
./scripts/compare-benchmarks.py <old> <new>     # gfxinfo/baseline diff report
```

## Safe tuning (0.2)

### Power HAL and hints

The device tree already uses libperfmgr/ADPF on Snapdragon 7s Gen 3 (`sm7635` / `volcano`:
1×2.5 GHz + 3×2.4 GHz + 4×1.8 GHz, Adreno 710, WALT scheduler). Cherry-pick the safe BluedMC
power commits into our device tree:

- `amethyst: power: add GAME, LOW_POWER and EXPENSIVE_RENDERING hints`
- `amethyst: power: enable ADPF hint sessions`
- `amethyst: overlay: AOD brightness sensor and 60 Hz AOD`
- `amethyst: display: Route only WFD virtual displays to HWC like HyperOS`

**Pre-build hygiene:** always validate `configs/power/powerhint.json` so every `Action`
references an existing `Node` name (e.g., `msmPerfCpuMaxFreq`, `ddrBoostFreq`) and a valid
entry in that node's `Values` array; `libperfmgr` silently fails to parse mismatched names.

Do not enable the opt-in 1150 MHz GPU boost by default; keep it for the
Performance profile only.

### CPU/GPU

- Keep the stock **`walt`** cpufreq governor (`init.kernel.post_boot-volcano_default_4_3_1.sh`
  already sets `down_rate_limit_us=0` at idle so frequencies drop immediately, and limits
  touch `input_boost_freq` to `1228800` on the little cluster only); tune only with
  measurements.
- Let the GPU idle aggressively in Balanced/Battery; avoid a fixed minimum
  frequency.
- Do not disable cores or force a single governor across all profiles.

### Memory

- Keep the vendor zram size unless a measured workload improves.
- Test swappiness and LMKD tunables separately; revert if cold-app launch or
  camera startup regresses.
- MGLRU is already enabled by the prebuilt kernel (`lru_gen/enabled=0x3`
  verified on device, 0.6.3); nothing to enable.

### Thermal

- Keep the quiet_therm/TYPE_SKIN patch.
- Tune trip points so sustained camera/charging does not throttle the UI to
  unusable levels.
- Verify charging temperature and 4K recording stability.

### Display

- Adaptive 60/120 Hz by default; keep 120 Hz for scrolling and games.
- AOD at 60 Hz where supported.
- Brightness curve: no aggressive dimming that hurts outdoor use.
- Optional per-app refresh rate later.

### Background

- Tune Doze/deviceidle and app standby.
- Audit wakelocks after a clean flash; fix or document the top offenders.
- Wi-Fi power save on when idle; test throughput first.
- No blanket background-kill hacks; they break notifications.

### Charging

- 80% charge limit via **Lineage Health** (`vendor.lineage.health-service.default` is already
  included in `device.mk`; no custom reimplementation needed).
- Bypass charging for gaming only if the hardware sysfs node is verified (`device.mk` currently
  sets `charging_control_supports_bypass=false`).
- Battery health note surfaced in `AmethystParts`.

## User profiles (0.2)

A small Performance panel inside **`AmethystParts`** (single device-side system app injected
into AOSP Settings via `IA_SETTINGS`, avoiding a `packages/apps/Settings` fork) with three profiles:

| Profile | CPU/GPU | Refresh | Background | Use |
|---|---|---|---|---|
| Battery | capped, GPU idle | 60 Hz default | stricter standby | travel, long days |
| Balanced | stock | adaptive 60/120 | stock | default |
| Performance | higher sustained | 120 Hz | relaxed | gaming, camera, heavy apps |

Implementation options:

1. **Preferred:** PowerManager + a system app that sets power hints and
   per-profile properties; the framework already exposes power hints.
2. A magisk-free `init` property + sysfs script (less clean, harder to
   validate).
3. Kernel-level tuning (only after the prebuilt kernel is understood).

Start with (1). The panel should also show current CPU/GPU/thermal state and a
"reset to Balanced" button.

## Verified optimization backlog (audited from device tree)

These are concrete gaps verified against our `lineage-24.0` device tree and
upstream `BluedMC-Amethyst` / `exp/qs-home-cool-gpu` commits, ranked by safety:

### Tier 1 — High-impact, low-risk (stage for 0.2)

| Optimization | Source / Target | Expected win |
|---|---|---|
| **ART `userfaultfd` GC** | `374514b` (`device.mk`) | Concurrent mark-compact GC; less GC stutter & lower RAM fragmentation |
| **8192 MB Dalvik heap profile** | `5b02fea` (`device.mk`, replaces 6144 MB profile) | Matches 8/12 GB hardware; fewer GC stalls in heavy apps/camera |
| **Disable `qcacld` RX wakelock** | `c66b6b5` (`WCNSS_qcom_cfg.ini`) | Directly cuts overnight Wi-Fi idle drain |
| **Disable SurfaceFlinger transaction tracing** | `61c00d8` (`props/vendor.prop`) | Removes per-frame tracing CPU/memory overhead in production |
| **Disable QCOM system daemon** | `cf750be` (`init.qcom.rc`, `vendor.prop`) | Cuts unnecessary background daemon overhead |
| **Route only WFD virtual displays to HWC** | `a68a509` (`props/vendor.prop`) | Matches HyperOS; smoother Miracast/Desk mode & screen recording |
| **Disable wallpaper zoom on shade pull-down** | `82ac207` (`overlay/FrameworksOverlayAmethyst`) | Cuts GPU/SF work on every notification shade swipe |
| **5 GHz Wi-Fi + 11d + dedupe NUD tracking** | `4fd17d3`, `74fc972` (`WCNSS_qcom_cfg.ini`) | Better 5 GHz throughput and roaming |
| **Color mode → composition color space map** | `67eabb6` (`overlay/FrameworksOverlayAmethyst`) | Accurate sRGB / Display P3 rendering on AMOLED |
| **SmartPA sync before audio HAL + USB-C analog audio** | `a133d3c`, `cbfb3f3` | Eliminates speaker boot race; fixes passive USB-C audio dongles |

### Tier 2 — Measured evaluations (0.2b / 0.3)

| Optimization | Check required before enabling | Expected win |
|---|---|---|
| **EROFS for read-only dynamic partitions** | Verify `erofs` in `/proc/filesystems` on 0.1 boot (`BoardConfig.mk` + `fstab.qcom` currently use `ext4`) | 30–40% smaller system/vendor images, smaller OTAs, faster cold app launch |
| **Dexpreopt `speed` for core UI** | Verify `PRODUCT_DEXPREOPT_SPEED_APPS` for SystemUI / Trebuchet / Settings | Zero JIT warmup jank after boot/OTA |
| **ZRAM algorithm (`zstd` vs `lz4`)** | Shipped in 0.6.4: guarded `echo zstd` before disksize in `init.kernel.post_boot-memory.sh`. Verify ratio vs 2.8x lzo-rle baseline on device | Better compression ratio if CPU cost stays flat |
| **Codec2 store & HWC3 `PresentOrValidate` patch** | `c5b8f80` (`extract-files.py`) | Smoother video decode and HWC3 frame pacing |
| **PSI-based LMKD (`ro.lmk.*`)** | Currently unset in device/Lineage props; tune `use_psi=true`, `use_minfree_levels=false`, and thrashing/stall limits for 8/12 GB RAM + 6 GB ZRAM | Keeps more background apps alive without UI jank |
| **Display idle drop timer (`debug.sf.set_idle_timer_ms`)** | `props/odm.prop` currently sets `1100` ms; benchmark `800` ms with `use_content_detection_for_refresh_rate=true` | Faster 120→60 Hz drop while reading; lower AMOLED power |
| **SurfaceFlinger latch pacing** | Resolved by stock parity in 0.6.4: Global 304 `vendor_a/build.prop` ships `latch_unsignaled=0`, `auto_latch_unsignaled=1` (we had the inverse). Re-measure gfxinfo p50 after flash | Cleaner 120 Hz frame pacing under load |
| **INTERACTION GPU floor (688 vs 763 MHz)** | `0770c0b` / `51509f7` (`exp/qs-home-cool-gpu`) | Smoother 120 Hz scroll vs battery cost — only adopt if jank drops without hurting drain |

## OSS kernel evaluation (0.3) — closed as blocked upstream (2026-12-14)

Researched in `docs/audits/2026-12-14/RESEARCH-ADDENDUM.md`: every ROM ships
the prebuilt stock 6.1.138 kernel; the OSS tree's boot is unresolved upstream
(BluedMC: 2 CRC mismatches, 107 stock modules without providers, missing
`metis/mist` for `sched-walt.ko`). Revisit only if/when a source kernel boots
everywhere. The current build uses the prebuilt GKI 6.1 kit, which is the
stable choice.
An OSS kernel tree exists (`android_kernel_xiaomi_sm7635`) and is used by the
Evolution X builds. Evaluate it only as a separate build:

- boot, camera, modem, Wi-Fi, Bluetooth, Dolby and OTA must all pass;
- compare idle drain and sustained performance;
- keep the prebuilt-kernel build as the release fallback.

Do not mix OSS kernel modules with the prebuilt vendor modules.

## Guardrails

- No `permissive` SELinux.
- No disabling thermal protection.
- No overclocking/undervolting in a release build.
- No "battery saver" that kills notifications or breaks alarms.
- Every tuning commit gets a measured justification and a revert path.

## Release criteria

A performance/battery release is ready when:

- overnight idle drain is ≤ 1.5%/h with Wi-Fi + SIM;
- 120 Hz UI jank is not worse than the previous release;
- 30 min 4K recording does not overheat or drop frames;
- charging and thermal peaks are within the previous release's range;
- no new wakelock or crash appears in the test matrix.
