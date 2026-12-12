# Roadmap

## 0.1.0 — Genesis (current)

- [x] Fork device/kernel/vendor trees and pin them in a local manifest
- [x] AmethystOS product layer with its own OTA endpoint
- [ ] First signed `user` build
- [ ] MIUI Camera 6.8, Dolby and ViPER verified together on hardware
- [ ] Clean-flash test matrix
- [ ] Public release + working OTA

## 0.2.0 — Identity

- [ ] AmethystOS boot animation and default wallpaper
- [ ] Settings / About phone branding (`ro.amethystos.version` surfaced)
- [ ] First-boot setup tweaks (no GApps, sensible defaults)
- [ ] Consistent icon and release banner

## 0.3.0 — Regions

- [ ] EEA 307 vendor blobs and a second product (`amethystos_amethyst_eea`)
- [ ] Region detection / install notes
- [ ] Test Global and EEA firmware side by side
- [ ] Document anti-rollback and cross-region rules

## 0.4.0 — Maintenance

- [ ] Monthly LineageOS + Android Security Bulletin sync
- [ ] Pinned manifest per release
- [ ] Release notes template and signed-provenance check
- [ ] Optional self-hosted CI for reproducible builds

## 1.0.0 — Stable

- [ ] 30 days of daily-driver use with no critical regressions
- [ ] Camera, telephony, Dolby and OTA stable across two releases
- [ ] Recovery/firmware troubleshooting guide validated on hardware
- [ ] Decide whether to apply for official LineageOS device status

## Explicit non-goals

- GApps builds in the default release (vanilla is the baseline)
- Bundling Magisk, ad-block hosts, or modded apps (document them as add-ons)
- Cross-flashing firmware or boot-chain images from other devices
