# Forks and local commits

The manifest pins forks under `beslintony` so a build does not change when an
upstream branch moves. This page records why each fork differs from upstream.

## `android_device_xiaomi_amethyst` (`lineage-24.0`)

Upstream: `Daxandere/android_device_xiaomi_amethyst`

| Commit | Why |
|---|---|
| AmethystOS product (`amethystos_amethyst.mk`) | Product identity and OTA endpoint |
| Drop MIUI Camera hooks | Aperture-only build; no vendor MiuiCamera tree |
| Add `hardware/qcom-caf/wlan` + `qcwcn` namespaces | LineageOS 24 exposes WLAN modules in sub-namespaces |
| Exclude `vendor/st/opensource/keymaster` | The device uses prebuilt ST keymint/ESE `odm` blobs; the source tree collides with their module names |
| Let `dolby.mk` own the Dolby VINTF fragments | The BoardConfig fallback added the same `media.c2` fragment twice; the VINTF assembler rejects duplicates |

Branch `amethystos/performance` adds the 0.2 work: ADPF, GAME/LOW_POWER/
EXPENSIVE_RENDERING hints and 60 Hz AOD. It is not merged into the release
branch until the base build passes.

## `android_hardware_dolby` (`17.0-everpal`)

Upstream: `Daxandere/android_hardware_dolby`

| Commit | Why |
|---|---|
| Use `vendor_audio_prop` on Qualcomm amethyst | Upstream changed the Dolby sepolicy to the MediaTek-only `vendor_mtk_audio_prop`; the type does not exist on this device |

## `android_external_json-c` (`lineage-24.0`)

- Exposes `recovery_available: true` on `libjson` so Qualcomm's `pd-mapper.recovery` can link and run in recovery for ADSP fuel-gauge discovery.

## `proprietary_vendor_xiaomi_amethyst` (`lineage-24.0`)

- Marks `pd-mapper` and QMI libraries (`libqmi_cci`, `libqmi_csi`, `libqmi_common_so`, `libqmi_encdec`) as `recovery_available: true` for recovery ADSP battery reporting.
- Adds `lseek: 1` to `qsap_qapeservice.policy` seccomp policy.

## Upstream patches (`patches/` + `scripts/apply-patches.sh`)

To avoid maintaining full forks of large LineageOS repositories, small UI/branding/QS patches are stored in `patches/` and applied idempotently via `./scripts/apply-patches.sh` after `repo sync`:

| Patch | Target repo | Purpose |
|---|---|---|
| `0001-frameworks-base.patch` | `frameworks/base` | Backgrounded legacy `TorchTileService` → `flashlight` QS migration; `CircleBatteryBody` proportional font-scale-immune % (including `100` & while charging) |
| `0002-packages-apps-Settings.patch` | `packages/apps/Settings` | About phone `AmethystOS <ver> (LineageOS 24.0 base)` display; `BatteryPercentageSwitchPreference` & controller wired to `LineageSettings.System.STATUS_BAR_SHOW_BATTERY_PERCENT` |
| `0003-packages-apps-Updater.patch` | `packages/apps/Updater` | Hero `ro.amethystos.version` display + `LOS 24.0` subtitle, 3D crystal facets, faceted diamond AGSL background shader, Material You `primary` Lottie tinting, consistent notification version |
| `0004-packages-apps-LineageParts.patch` | `packages/apps/LineageParts` | Empty `stats_lineage_url` early return in `StatsUploadJobService` (prevents retry loop when telemetry URL is cleared) |
| `0005-vendor-lineage.patch` | `vendor/lineage` | Sets `ro.lineagelegal.url` to `https://beslintony.github.io/amethystos/legal.html` |

Recovery branding (`bootable/recovery` PNGs + Calm Amethyst `screen_ui.cpp` colors) is applied reproducibly via `./scripts/rebrand-recovery.py`.

## Upstream, unchanged

- `android_device_xiaomi_amethyst-kernel` — prebuilt Global 307 kernel kit
- `android_hardware_xiaomi` — LineageOS
- `packages_apps_ViPER4AndroidFX` — BluedMC-Amethyst

## Unused forks

`device_xiaomi_amethyst-miuicamera` and `vendor_xiaomi_amethyst-miuicamera` are
kept on GitHub for reference only. They are not in the manifest and are never
built.
