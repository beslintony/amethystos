# Roadmap

## 0.1.0 — Genesis (current)

- [x] Fork device/kernel/vendor trees and pin them in a local manifest
- [x] AmethystOS product layer with its own OTA endpoint
- [ ] First signed `user` build
- [ ] Aperture, Dolby and ViPER verified together on hardware
- [ ] Clean-flash test matrix
- [ ] Public release + working OTA

## 0.2.0 — Performance & battery (chosen focus)

- [ ] **Performance panel**: Battery / Balanced / Performance profiles, live
      CPU/GPU/thermal state, battery health, 80% charge limit
- [ ] **Safe power tuning**: BluedMC GAME/LOW_POWER/EXPENSIVE_RENDERING hints,
      ADPF hint sessions, AOD 60 Hz, WFD routing
- [ ] **Thermal**: quiet_therm/TYPE_SKIN validation and profile tuning
- [ ] **Memory**: zram/LMKD measurements; keep stock unless a test wins
- [ ] **Background**: Doze/deviceidle audit, wakelock cleanup, Wi-Fi power save
- [ ] **Baseline report**: fixed workloads, overnight drain, frame timing,
      charging temperature
- [ ] No regression in camera, calls, Dolby, ViPER or OTA

See [PERFORMANCE.md](PERFORMANCE.md).

## 0.3.0 — Audio & camera

- [ ] **Audio & effects dashboard** in Settings: Dolby and ViPER toggles,
      presets, links to the advanced UIs; Quick Settings tiles
- [ ] **Aperture profiles**: per-sensor/lens profiles, lens picker,
      high-res where Camera2 interop works, grid/level, stabilization, frame
      rate, watermark, Pro mode
- [ ] Camera Quick Settings tile (Aperture is the only camera)
- [ ] Test calls/VoIP/speaker/headphones with both effects enabled
- [ ] Deeper native audio control if the apps expose stable intents

See [FEATURES.md](FEATURES.md).

## 0.4.0 — Design & UI

- [ ] Boot animation, wallpaper, About AmethystOS page
- [ ] Font and icon polish, 0.8× motion, predictive back
- [ ] AmethystOS Settings section (Performance, Audio, Desk, About)
- [ ] Light/dark/dynamic color and 130% font-scale audit

See [DESIGN.md](DESIGN.md).

## 0.5.0 — Wireless Desk mode

- [ ] Wireless cast (WFD) Quick Settings tile
- [ ] Freeform/desktop windows + taskbar
- [ ] Bluetooth/USB keyboard and mouse
- [ ] WebDAV/SFTP/MTP file access
- [ ] Desk app layout and exit action
- [ ] Test matrix on real TVs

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
