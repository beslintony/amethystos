# Roadmap

## 0.1.0 — Genesis (current)

- [x] Fork device/kernel/vendor trees and pin them in a local manifest
- [x] AmethystOS product layer with its own OTA endpoint
- [ ] First signed `user` build (keep `PRODUCT_BRAND := Redmi` to preserve fingerprint/app compatibility; carry identity via `ro.amethystos.*`)
- [ ] Aperture, Dolby and ViPER verified together on hardware (including `audio_effects.xml` chain & call audio)
- [ ] Dump real Camera2 characteristics (`dumpsys media.camera`) on hardware to ground 0.3 profiles
- [ ] Clean-flash test matrix
- [ ] Public release + working OTA

## 0.2.0 — Performance, battery & `AmethystParts` foundation (chosen focus)

- [ ] **`AmethystParts` shell**: single device-side system app injected into AOSP Settings via `IA_SETTINGS` (no `packages/apps/Settings` fork), housing Performance, Audio, Desk, and About as they land
- [ ] **Performance panel**: Battery / Balanced / Performance profiles via PowerManager/power hints, live CPU/GPU/thermal state, battery health, and Lineage Health 80% charge limit (already wired via `vendor.lineage.health-service.default`)
- [ ] **Safe power tuning**: BluedMC GAME/LOW_POWER/EXPENSIVE_RENDERING hints (with `powerhint.json` schema/node validation), ADPF hint sessions, AOD 60 Hz, WFD routing
- [ ] **Display & privacy polish**: DC dimming (anti-flicker), per-app 60/120 Hz refresh rules, Private DNS quick-presets (Mullvad / Quad9 / Cloudflare), Pocket Mode & Game Touch boost evaluation
- [ ] **CI hygiene**: GitHub Actions validating scripts, docs, `powerhint.json`, XML overlays, and MIUI Camera exclusion on every push/PR
- [ ] **Thermal**: quiet_therm/TYPE_SKIN validation and profile tuning
- [ ] **Memory**: zram/LMKD measurements; keep stock unless a test wins
- [ ] **Background**: Doze/deviceidle audit, wakelock cleanup, Wi-Fi power save
- [ ] **Baseline report**: fixed workloads, overnight drain, frame timing, charging temperature
- [ ] No regression in camera, calls, Dolby, ViPER or OTA

See [PERFORMANCE.md](PERFORMANCE.md).

## 0.3.0 — Audio & camera

- [ ] **Audio & effects dashboard** inside `AmethystParts`: Dolby and ViPER toggles, presets, safe-routing / mutual-exclusion guard (preventing accidental double-processing/clipping), links to advanced UIs, and Quick Settings tiles
- [ ] **Aperture phase 1 (zero-fork RRO)**: tune `ApertureOverlayAmethyst`, resolve `ro.camerax.extensions.enabled` (`vendor.prop` vs `odm.prop`), verify all present lenses and 4K/60 streams
- [ ] **Aperture phase 2 (fork only for gaps)**: per-sensor/lens profiles driven by real 0.1 Camera2 dumps, high-res where HAL exposes it, RAW/DNG, Pro controls, watermark, and Camera Quick Settings tile
- [ ] Test calls/VoIP/speaker/headphones/Bluetooth with Dolby and ViPER
- [ ] Deeper native audio control if the apps expose stable intents

See [FEATURES.md](FEATURES.md) and [CAMERA.md](CAMERA.md).

## 0.4.0 — Design & UI

- [ ] Boot animation, wallpaper, and About AmethystOS page inside `AmethystParts`
- [ ] Curated `AmethystWallpapers` pack, `Updater`/`SetupWizard`/`LineageParts` branding RROs, and Calm Amethyst Recovery rebrand
- [ ] Incremental/delta OTA pipeline (`scripts/make-incremental-ota.sh`) to shrink monthly updates from ~2.3 GB to ~100–250 MB
- [ ] Font (`Inter`) and icon polish, 0.8× motion, predictive back
- [ ] Unified AmethystOS Settings section (`AmethystParts`: Performance, Audio, Desk, About)
- [ ] Light/dark/dynamic color and 130% font-scale audit

See [DESIGN.md](DESIGN.md).

## 0.5.0 — AmethystOS Desk (wireless + USB-C virtual display)

- [ ] Native AOSP Desktop Windowing + built-in taskbar enabled on external/virtual displays (no third-party Taskbar APK unless needed)
- [ ] **Wireless Desk**: Miracast/WFD Quick Settings tile + Bluetooth HID + phone-as-touchpad
- [ ] **Wired USB-C PC/Monitor Desk**: documented & integrated `scrcpy --new-display` workflow (60 fps low-latency virtual desktop over USB-C without DP Alt Mode) + native DeviceAsWebcam (UVC)
- [ ] **Storage & continuity**: KDE Connect + WebDAV/SFTP/MTP file access
- [ ] Desk app layout, audio routing, and one-tap exit action
- [ ] Test matrix on real TVs and USB-C hosts

See [DESKTOP.md](DESKTOP.md).

## 1.0.0 — Stable

- [ ] 30 days of daily-driver use with no critical regressions
- [ ] Camera, telephony, Dolby and OTA stable across two releases
- [ ] Recovery/firmware troubleshooting guide validated on hardware
- [ ] Decide whether to apply for official LineageOS device status

## Explicit non-goals

- Porting closed-source MIUI Camera/HyperOS apps or AI models
- GApps in the default release (vanilla is the baseline)
- Bundling Magisk, ad-block hosts, or modded apps (document them as add-ons)
- Wired HDMI/DeX on hardware without DP alt mode
- Cross-flashing firmware or boot-chain images from other devices
