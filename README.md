![AmethystOS Banner](docs/assets/banner.png)

# AmethystOS

AmethystOS is a small, maintainable custom ROM for the **Xiaomi Redmi Note 14 Pro+ 5G**
(`amethyst`, SM7635 / Snapdragon 7s Gen 3). It is based on **LineageOS 24.0
(Android 17)** and adds a curated set of device extras on top:

- Aperture (LineageOS open camera) with per-sensor/lens profiles
- Dolby Atmos / DAX3 audio processing
- ViPER4Android FX
- LineageOS's clean, de-Googled base (vanilla zip, no GApps)
- Signed release builds with a working OTA updater

> **Unofficial.** This project is not affiliated with LineageOS, Xiaomi, or the
> upstream device maintainers. Flashing custom firmware can brick your device.
> Read [docs/FIRMWARE.md](docs/FIRMWARE.md) and [docs/BUILD.md](docs/BUILD.md)
> before you start.

## Status

| Item | Value |
|---|---|
| Version | [0.1.0 pre-release](https://github.com/beslintony/amethystos/releases/tag/v0.1.0) (2026-12-13) |
| Base | LineageOS 24.0 / Android 17 (`CP2A`) |
| Kernel | Prebuilt GKI 6.1 kit for Global 307 |
| Firmware base | HyperOS Global `OS3.0.307.0.WOPMIXM` |
| Build variant | `user`, signed with project release keys |
| OTA | LineageOS Updater + GitHub Pages metadata + GitHub Releases assets |

## Download

Signed pre-release (not hardware-tested yet):

- [AmethystOS 0.1.0 zip](https://github.com/beslintony/amethystos/releases/download/v0.1.0/AmethystOS-0.1.0-20261213-amethyst.zip)
- [Recovery image](https://github.com/beslintony/amethystos/releases/download/v0.1.0/AmethystOS-0.1.0-20261213-amethyst-recovery.img)
- [Release notes](docs/RELEASE-0.1.0.md)

## Repositories

| Path | Repository |
|---|---|
| Maintainer repo (this one) | [`beslintony/amethystos`](https://github.com/beslintony/amethystos) |
| Device tree | [`beslintony/android_device_xiaomi_amethyst`](https://github.com/beslintony/android_device_xiaomi_amethyst) |
| Kernel kit | [`beslintony/android_device_xiaomi_amethyst-kernel`](https://github.com/beslintony/android_device_xiaomi_amethyst-kernel) |
| Vendor blobs | [`beslintony/proprietary_vendor_xiaomi_amethyst`](https://github.com/beslintony/proprietary_vendor_xiaomi_amethyst) |
| Dolby | [`beslintony/android_hardware_dolby`](https://github.com/beslintony/android_hardware_dolby) |
| ViPER4Android | [`beslintony/packages_apps_ViPER4AndroidFX`](https://github.com/beslintony/packages_apps_ViPER4AndroidFX) |

## Building

```bash
git clone https://github.com/beslintony/amethystos
cd amethystos
./scripts/sync.sh              # repo init + sync (~100+ GB, first run)
./scripts/keys.sh              # generate release keys (once)
./scripts/check-device-tree.sh # validate powerhint.json, XML overlays & tree hygiene
./scripts/build.sh             # lunch amethystos_amethyst + bacon
./scripts/verify-build.sh      # verify release-keys signature, OTA cert & props
./scripts/flash.sh             # flash recovery & sideload zip
./scripts/post-flash-check.sh  # verify SELinux, libperfmgr, release-keys & hardware
./scripts/benchmark.sh         # capture ADB baseline (thermals, ZRAM, EROFS, Camera2)
./scripts/compare-benchmarks.py # diff two baseline runs into a Markdown report
./scripts/parse-camera2.py     # parse camera2-dump.txt into Aperture sensor profiles
./scripts/desk.sh              # launch wired USB-C virtual desktop via scrcpy
./scripts/install-apps.sh      # list or ADB-install curated FOSS app suite
./scripts/make-incremental-ota.sh # generate ~100-250 MB signed delta OTA zip
```

See [docs/BUILD.md](docs/BUILD.md) for host packages, disk/RAM requirements and
troubleshooting.

## Installing

The installation procedure is the same as the upstream LineageOS tree:

1. Be on HyperOS Global `OS3.0.307.0.WOPMIXM` (or a newer same-region build).
2. Unlock the bootloader.
3. Flash the `recovery.img` from the same build.
4. Sideload the ROM zip, then format data if moving from stock or changing keys.

The full checklist, including `persist` backup and slot handling, is in
[docs/INSTALL.md](docs/INSTALL.md).

## Maintaining

Feature and design plans:

- [docs/FEATURES.md](docs/FEATURES.md) — camera, audio, HyperOS parity, feasibility
- [docs/CAMERA.md](docs/CAMERA.md) — Aperture-only camera and per-sensor profiles
- [docs/PERFORMANCE.md](docs/PERFORMANCE.md) — battery/performance tuning plan
- [docs/DESIGN.md](docs/DESIGN.md) — Calm Amethyst design language
- [docs/DESKTOP.md](docs/DESKTOP.md) — wireless desk/dock mode
- [docs/ROADMAP.md](docs/ROADMAP.md) — milestones
- [docs/FORKS.md](docs/FORKS.md) — fork-specific commits and why

See [docs/MAINTAINING.md](docs/MAINTAINING.md) for the upstream sync cadence,
patch policy, branch layout, testing matrix and release process.

## License

The build scripts and documentation in this repository are Apache-2.0. The
device trees and vendor blobs keep their upstream licenses.
