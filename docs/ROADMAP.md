# Roadmap

## Shipped

### 0.6.2 — Recovery battery %, Power HAL/WALT, UDFPS (current)

- Recovery reports the real ADSP fuel gauge (`battery` + `usb`) and supports
  race-free A/B sideload without `EBUSY`.
- `libperfmgr` starts from `/vendor/etc/init/` with WALT ownership,
  `task_profiles.json`, and `hal_power_default` CPU sysfs access.
- Native AOSP flashlight QS tile replaces the broken custom service.
- Goodix UDFPS perf shim and atomic HBM state; refresh-rate idle drop to 60 Hz.
- Status-bar battery percentage inside the circle icon, including while charging.

### 0.2.0 – 0.6.1

- Performance/battery profiles, ADPF hints, `mi_thermald` sconfig mappings.
- Unpacked `AmethystParts` in **Settings → System** (Performance, Audio,
  Display, Privacy, Desk, About).
- Aperture-only camera with per-sensor RRO tuning; Dolby Atmos + ViPER guard.
- Built-in MindTheGapps + 7 Google Material You apps with OTA survival.
- Calm Amethyst UI, wallpapers, boot animation, rebranded Recovery/`fastbootd`.
- Signed `user` (`release-keys`) builds with a reproducible manifest.

## 0.7.0 — Delivery, idle drain, and firmware coverage

- [ ] **Restore in-ROM OTA:** ship a payload under GitHub's 2 GiB asset limit
      (delta/incremental OTA) or publish on a host without that limit, then
      populate `docs/ota/amethyst.json` with a verified single-file entry.
- [ ] **Idle-drain audit:** overnight `batterystats`, wakelocks, modem
      `OUT_OF_SERVICE` search, Wi-Fi power save, and thermal envelope on the
      current build.
- [ ] **EEA and newer firmware:** validate a second region/anti-rollback base
      and document the firmware matrix.
- [ ] **Fingerprint and display soak:** UDFPS unlock reliability across
      temperature/AOD states; refresh-rate switching in games and video.
- [ ] **Upstream housekeeping:** fork or pin remaining local patches in the
      manifest (`frameworks/base`, `Settings`, `Updater`, `LineageParts`,
      `vendor/lineage`) so a clean `repo sync` is reproducible.

## 1.0.0 — Stable

- [ ] 30 days of daily-driver use with no critical regressions.
- [ ] Camera, telephony, Dolby/ViPER, and updates stable across two releases.
- [ ] Recovery/firmware troubleshooting guide validated on hardware.
- [ ] Decide whether to apply for official LineageOS device status.

## Explicit non-goals

- Porting closed-source MIUI Camera/HyperOS apps or AI models.
- Bundling Magisk, ad-block hosts, or modded apps (document them as add-ons).
- Wired HDMI/DeX on hardware without DP alt mode.
- Cross-flashing firmware or boot-chain images from other devices.
