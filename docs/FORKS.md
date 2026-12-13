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

## Upstream, unchanged

- `android_device_xiaomi_amethyst-kernel` — prebuilt Global 307 kernel kit
- `proprietary_vendor_xiaomi_amethyst` — Global 307 blobs
- `android_hardware_xiaomi` — LineageOS
- `packages_apps_ViPER4AndroidFX` — BluedMC-Amethyst

## Unused forks

`device_xiaomi_amethyst-miuicamera` and `vendor_xiaomi_amethyst-miuicamera` are
kept on GitHub for reference only. They are not in the manifest and are never
built.
