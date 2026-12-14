# Test matrix

Run this on every release candidate, on a clean flash, before publishing. Mark
each item pass/fail in the release notes.

> **Evidence so far (2026-12-14):** 0.6.3 was live-audited (see
> `docs/audits/2026-12-14/`): `post-flash-check.sh` PASS, 0 SELinux AVC
> denials, 0 libperfmgr parse errors, fingerprint HAL healthy (0 deaths,
> unlocks OK), Dolby Pregain thread 0.0% CPU, LMKD 0 kills, MGLRU on,
> screen-off drain 0.55%/h (0.6.2 coulomb window). The checkboxes below
> still need a deliberate pass per release candidate — in particular the
> 0.6.4 thermal acceptance tests in
> `docs/audits/2026-12-14/THERMAL-REVERSE-ENGINEERING.md` (video/browse/
> music workloads + sconfig readback per scenario).

## Boot and identity

- [ ] Recovery from the same build flashes and boots.
- [ ] First boot completes in under 20 minutes.
- [ ] `ro.amethystos.version` matches the release.
- [ ] `ro.build.tags` is `release-keys`.
- [ ] `ro.build.type` is `user`.
- [ ] `lineage.updater.uri` points at the project endpoint.
- [ ] **Check for updates** returns the feed without an error (empty while releases exceed 2 GiB).
- [ ] Reassembled zip passes `sha256sum -c SHA256SUMS.txt --ignore-missing`.
- [ ] Sideload from the previous release installs and boots.

## Camera

- [ ] Aperture opens and does not crash.
- [ ] Every present physical camera is enumerated (main, ultrawide, tele, macro, front).
- [ ] Main sensor: JPEG, 4K30/60, 1080p60, HDR/night if available.
- [ ] Zoom/lens switch: 0.6x, 1x, 2x/2.5x, 4x, macro; missing lenses are hidden.
- [ ] Front camera photo and video.
- [ ] RAW/DNG and high-res where the HAL exposes them.
- [ ] Grid/level, timer, watermark (open implementation), slow motion.
- [ ] No crash when a sensor variant is absent.

## Audio

- [ ] Speaker playback, earpiece, headphones, USB-C.
- [ ] Dolby toggle changes output and does not mute.
- [ ] ViPER4Android loads its driver and applies an effect.
- [ ] Calls over earpiece, speaker, Bluetooth.
- [ ] VoLTE / VoWiFi registration (carrier dependent).
- [ ] Microphone on calls, recorder, and camera.

## Connectivity

- [ ] Mobile data (LTE/5G), airplane mode toggle.
- [ ] SMS, MMS, dual SIM if applicable.
- [ ] Wi-Fi 6/6E, hotspot (2.4/5 GHz), Wi-Fi + hotspot concurrency.
- [ ] Bluetooth audio, file transfer, wearables.
- [ ] NFC read/write and payment app enrollment.
- [ ] GPS lock and navigation.
- [ ] USB file transfer and ADB.

## Device

- [ ] Fingerprint unlock (all enrolled fingers), screen-off gesture.
- [ ] Face unlock if enabled.
- [ ] Proximity, light, accelerometer, gyro, compass.
- [ ] Charging (wired 120 W and any wireless accessory).
- [ ] Battery idle drain (< 1.5%/h overnight, no SIM).
- [ ] 60/120 Hz switching, AOD, HDR video, Dolby Vision.
- [ ] IR blaster.
- [ ] eSIM switcher (if the SKU supports it).

## Stability

- [ ] No `FATAL EXCEPTION` in `logcat` during the run.
- [ ] No repeated `avc: denied` in `dmesg`/`logcat` for core services.
- [ ] Reboot twice; settings and data persist.
- [ ] Install an OTA over the air; boot and data survive.
- [ ] Sideload the same zip in recovery; boot and data survive.

## Logs to attach to a release

```bash
adb shell getprop > props.txt
adb logcat -d > logcat.txt
adb shell dmesg > dmesg.txt
adb shell dumpsys media.camera > camera.txt
```
