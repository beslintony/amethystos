![AmethystOS Banner](docs/assets/banner.png)

# AmethystOS

AmethystOS is a small, maintainable custom ROM for the **Xiaomi Redmi Note 14 Pro+ 5G**
(`amethyst`, SM7635 / Snapdragon 7s Gen 3). It is based on **LineageOS 24.0
(Android 17)** and adds a curated set of device extras and UI polish on top:

- **Calm Amethyst Material 3 Expressive UI:** `#6D3BD1` / `#9E7BFF` / `#C9A7FF` seed palette, custom wallpapers, faceted crystal boot animation, rebranded AmethystOS Recovery & `fastbootd`, and rebranded Updater card with custom AGSL crystal shader
- **Unpacked `AmethystParts` in Settings → System:** Performance & thermal profiles (`mi_thermald` + `libperfmgr`/ADPF), Per-App 60/120 Hz Refresh Rate, Display & Anti-flicker (DC dimming), Audio (Dolby Atmos / DAX3 + ViPER4Android FX guard), Privacy & USB lock, and Desk Mode
- **Built-in MindTheGapps (`cinnamonbun`) + 7 core Google Material You apps** (pre-bundled with OTA survival via `backuptool_ab.sh`)
- **Aperture open camera** with per-sensor/lens profiles and 4K30/60 video tuning
- **Real ADSP battery & charging reporting in Recovery**, status-bar battery percentage inside the circle icon (including while charging), and signed `user` (`release-keys`) builds with verified release artifacts and SHA-256 sums

> **Unofficial.** This project is not affiliated with LineageOS, Xiaomi, or the
> upstream device maintainers. Flashing custom firmware can brick your device.
> Read [docs/FIRMWARE.md](docs/FIRMWARE.md) and [docs/BUILD.md](docs/BUILD.md)
> before you start.

## Status

| Item | Value |
|---|---|
| Version | [0.6.4](https://github.com/beslintony/amethystos/releases) (2026-12-14, built — pending on-device verification) |
| Base | LineageOS 24.0 / Android 17 (`CP2A.260605.016`) |
| Kernel | Prebuilt GKI 6.1 kit for Global 307 |
| Firmware base | HyperOS Global `OS3.0.307.0.WOPMIXM` |
| GApps | Built-in MindTheGapps (`cinnamonbun`) + 7 Google Material You apps |
| Build variant | `user`, signed with project release keys |
| OTA | Manual sideload of split release zips; in-ROM Updater paused above 2 GiB |

## Download

See [GitHub Releases](https://github.com/beslintony/amethystos/releases) for the latest signed builds (`AmethystOS-*.zip.part*` + `recovery.img` + `vendor_boot.img` + `SHA256SUMS.txt`). Because builds with built-in GApps exceed GitHub's 2 GiB single-asset limit, reassemble the split zip under its original name before sideloading:

```bash
cat AmethystOS-0.6.4-20261214-amethyst.zip.part* \
  > AmethystOS-0.6.4-20261214-amethyst.zip
sha256sum -c SHA256SUMS.txt --ignore-missing
```

Automatic in-ROM OTA is paused while releases exceed that limit; see [docs/OTA.md](docs/OTA.md) and [docs/INSTALL.md](docs/INSTALL.md).

## Repositories

| Path | Repository |
|---|---|
| Maintainer repo (this one) | [`beslintony/amethystos`](https://github.com/beslintony/amethystos) |
| Device tree | [`beslintony/android_device_xiaomi_amethyst`](https://github.com/beslintony/android_device_xiaomi_amethyst) |
| Kernel kit | [`beslintony/android_device_xiaomi_amethyst-kernel`](https://github.com/beslintony/android_device_xiaomi_amethyst-kernel) |
| Vendor blobs | [`beslintony/proprietary_vendor_xiaomi_amethyst`](https://github.com/beslintony/proprietary_vendor_xiaomi_amethyst) |
| `json-c` (recovery `pd-mapper` dep) | [`beslintony/android_external_json-c`](https://github.com/beslintony/android_external_json-c) |
| Dolby | [`beslintony/android_hardware_dolby`](https://github.com/beslintony/android_hardware_dolby) |
| ViPER4Android | [`beslintony/packages_apps_ViPER4AndroidFX`](https://github.com/beslintony/packages_apps_ViPER4AndroidFX) |

## Building

```bash
git clone https://github.com/beslintony/amethystos
cd amethystos
./scripts/sync.sh              # repo init + sync (~100+ GB, first run)
./scripts/apply-patches.sh     # apply upstream LineageOS UI/branding/QS patches
./scripts/rebrand-recovery.py  # apply Calm Amethyst recovery assets & colors
./scripts/keys.sh              # generate release keys (once)
./scripts/check-device-tree.sh # validate powerhint.json, XML overlays & tree hygiene
./scripts/build.sh             # lunch amethystos_amethyst + bacon
./scripts/verify-build.sh      # verify release-keys, OTA cert, powerhint.json & recovery root
./scripts/flash.sh             # flash recovery & sideload zip (auto-delta, hash-verified; --recovery-only for recovery-only updates)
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
