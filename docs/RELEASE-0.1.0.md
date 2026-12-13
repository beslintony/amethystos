# AmethystOS 0.1.0 — first build (pre-release)

This is the first signed AmethystOS build. It is published as a **pre-release**
because it has **not been flash-tested on hardware yet**. Treat it as an
experimental image.

## What it is

- LineageOS 24.0 / Android 17 (`CP2A`), `user` build.
- Prebuilt GKI 6.1 kernel kit for HyperOS Global `OS3.0.307.0.WOPMIXM`.
- **Aperture only** — MIUI Camera and its vendor trees are not built.
- Dolby Atmos / DAX3 (`hardware/dolby`) and ViPER4Android FX included.
- Vanilla: no GApps, no Xiaomi apps, no Play Store.
- Signed with the AmethystOS release key.

## Artifacts

- `AmethystOS-0.1.0-20261213-amethyst.zip`
- `recovery.img` from the same build (100 MB)

SHA-256:

```text
596520b7c6951542a7d15bc24cfd4611f508954552cf2b4e4c398fd98b884ad3  AmethystOS-0.1.0-20261213-amethyst.zip
7ccf4bbc8e3c593ccaf2354b62ba8a0109738727831bb3d14824e7cef20143db  recovery.img
```

Signing key (platform / OTA):

```text
SHA256 Fingerprint=7E:3B:B6:94:DF:A2:08:00:76:5D:7E:21:28:E4:60:3D:5E:2A:76:32:E9:BA:23:A6:A8:7A:18:10:98:20:9F:74
```

## Install

1. Back up everything, including `persist`.
2. Be on HyperOS Global `OS3.0.307.0.WOPMIXM` (or a newer same-region build).
3. Unlock the bootloader.
4. Flash `recovery.img` from this build, reboot to recovery.
5. Format data, then sideload the zip.

Full steps: [INSTALL.md](INSTALL.md). Do not flash this on an EEA device without
flashing the matching Global firmware first.

## Known limitations / untested

- No hardware test yet: boot, camera, telephony, Dolby, ViPER, OTA.
- Aperture sensor profiles and the lens picker are planned for a later release.
- Dolby and ViPER are installed but their runtime behavior is unverified.
- eSIM switcher and 60 Hz behavior need a device pass.
- No wired video output (the hardware lacks USB-C DP alt mode); wireless Desk
  mode is planned later.
- The stock fingerprint is carried over for compatibility; the ROM is Android 17.
- No GApps. Use microG or a GApps package at your own risk.

## Feedback

Report the build date, `ro.build.fingerprint`, firmware version, `logcat` and
whether a clean flash reproduces the issue. Do not report this pre-release to
LineageOS.
