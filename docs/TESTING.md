# Test matrix

Run this on every release candidate, on a clean flash, before publishing. Mark
each item pass/fail in the release notes.

## Boot and identity

- [ ] Recovery from the same build flashes and boots.
- [ ] First boot completes in under 20 minutes.
- [ ] `ro.amethystos.version` matches the release.
- [ ] `ro.build.tags` is `release-keys`.
- [ ] `ro.build.type` is `user`.
- [ ] `lineage.updater.uri` points at the project endpoint.
- [ ] OTA check finds the previous release.

## Camera

- [ ] MIUI Camera opens and does not crash.
- [ ] Main 200 MP sensor: photo, 4K video, 1080p60, night mode.
- [ ] Zoom stops: 0.6x, 1x, 2x, 4x (Global profile).
- [ ] Front camera photo and video.
- [ ] Portrait, panorama, slow motion.
- [ ] Watermark write path (MiSys service) works.
- [ ] Aperture (Lineage camera) still works if installed.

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
