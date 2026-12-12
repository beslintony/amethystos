# Roadmap

## 0.1.0 — Genesis (current)

- [x] Fork device/kernel/vendor trees and pin them in a local manifest
- [x] AmethystOS product layer with its own OTA endpoint
- [ ] First signed `user` build
- [ ] MIUI Camera 6.8, Dolby and ViPER verified together on hardware
- [ ] Clean-flash test matrix
- [ ] Public release + working OTA

## 0.2.0 — Daily driver

The first feature pack, chosen because these are the things you touch every
day.

- [ ] **Audio & effects dashboard** in Settings: Dolby and ViPER toggles,
      presets, links to the advanced UIs; Quick Settings tiles
- [ ] **Camera experience**: default camera chooser, Quick Settings camera tile,
      Aperture feature pass (grid/level, lens picker, stabilization, frame
      rate, watermark, high-res where Camera2 interop works)
- [ ] **Performance panel**: Battery / Balanced / Performance profiles, battery
      health, charge limit, live thermal/CPU state
- [ ] **Safe power tuning**: BluedMC power hints, ADPF, thermal, zram/LMKD,
      Doze audit
- [ ] **Identity**: boot animation, wallpaper, About AmethystOS page, font and
      icon polish
- [ ] Baseline measurements and a before/after report

See [FEATURES.md](FEATURES.md), [PERFORMANCE.md](PERFORMANCE.md) and
[DESIGN.md](DESIGN.md).

## 0.3.0 — HyperOS parity (the good parts)

- [ ] App cloning via work profile (open alternative to dual apps)
- [ ] Second space via work profile / secondary user
- [ ] Call recording where legally allowed
- [ ] IR blaster app
- [ ] Gestures: double-tap to wake/sleep, three-finger screenshot, partial/long
      screenshot
- [ ] Sidebar / floating windows / game mode
- [ ] Privacy dashboard and clipboard indicators
- [ ] OSS kernel evaluation as a separate build
- [ ] Deeper Camera2/high-res work if the HAL exposes it

See the parity table in [FEATURES.md](FEATURES.md).

## 0.4.0 — Desk mode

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
