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

- Keep schedutil; tune `rate_limit_us`, `hispeed_freq`, and little/big
  capacities only with measurements.
- Let the GPU idle aggressively in Balanced/Battery; avoid a fixed minimum
  frequency.
- Do not disable cores or force a single governor across all profiles.

### Memory

- Keep the vendor zram size unless a measured workload improves.
- Test swappiness and LMKD tunables separately; revert if cold-app launch or
  camera startup regresses.
- Enable MGLRU only if the kernel supports it and paging tests improve.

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

## OSS kernel evaluation (0.3)

The current build uses the prebuilt GKI 6.1 kit, which is the stable choice.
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
