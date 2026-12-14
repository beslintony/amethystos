# Maintaining AmethystOS

## Repository layout

| Path | Purpose |
|---|---|
| `manifests/amethyst.xml` | Pinned source manifest (forks + extras) |
| `scripts/sync.sh` | `repo init` / manifest install / `repo sync` / thermal patch / key link |
| `scripts/build.sh` | `lunch amethystos_amethyst-<release>-<variant>` + `m bacon` |
| `scripts/keys.sh` | Generate and link release keys |
| `scripts/ota_json.py` | Build the Updater JSON from a signed zip |
| `scripts/release.sh` | Publish a GitHub release and refresh the OTA JSON |
| `docs/ota/amethyst.json` | Updater metadata (empty while releases exceed 2 GiB) |

The device tree is a fork of
[`Daxandere/android_device_xiaomi_amethyst`](https://github.com/Daxandere/android_device_xiaomi_amethyst)
(`lineage-24.0`). Our only device-tree changes are:

- `amethystos_amethyst.mk` — product identity and OTA URI
- `AndroidProducts.mk` — register the product
- `device.mk` — optional ViPER inherit
- `BoardConfig.mk` — no external camera include

Everything else should stay upstream. This keeps merges small.

## Feature branches

`lineage-24.0` is the release branch. Feature work lives on separate branches
until it passes the test matrix:

| Branch | Purpose |
|---|---|
| `lineage-24.0` | Release product (Aperture only, no MIUI Camera) |
| `amethystos/performance` | 0.2 power hints, ADPF, AOD 60 Hz, Tier 1 perf/battery optimizations |
| `amethystos/parts` | 0.2–0.5 `AmethystParts` Settings app, QS tiles, SELinux, Aperture RRO, Calm Amethyst branding |
| `amethystos/aperture` | 0.3 Aperture sensor profiles fork (only if needed after RRO phase) |

Merge a feature branch into `lineage-24.0` only after a clean build and the
relevant tests. Rebase it on `lineage-24.0` before merging.

## Local device-tree fixes

These are small, upstreamable fixes on top of Daxandere's `lineage-24.0` tree:

- `device.mk`: add `hardware/qcom-caf/wlan` and `hardware/qcom-caf/wlan/qcwcn`
  to `PRODUCT_SOONG_NAMESPACES` (LineageOS 24 exposes the WLAN modules in
  sub-namespaces).
- `device.mk`: exclude `vendor/st/opensource/keymaster` from
  `PRODUCT_SOURCE_ROOT_DIRS`; the device uses the prebuilt ST keymint/ESE blobs
  from the vendor image and the source tree collides with their module names.
- `BoardConfig.mk`: point the optional Dolby VINTF entries at
  `hardware/dolby/configs/vintf/` (the repo has no root-level manifest files).

See [FORKS.md](FORKS.md) for the full list, including the Dolby sepolicy fix.

Do not remove the prebuilt `odm` ST blobs. If upstream fixes the namespaces or
the collision, drop the local workaround.

## Branch strategy

| Repository | Branch | Tracks |
|---|---|---|
| `android_device_xiaomi_amethyst` | `lineage-24.0` | Daxandere `lineage-24.0` + our product commits |
| kernel / vendor | `lineage-24.0` | Daxandere `lineage-24.0` |
| `android_hardware_dolby` | `17.0-everpal` | Daxandere |
| ViPER4AndroidFX | `seventeen` | BluedMC-Amethyst |

Do not mix `lineage-23.2` and `lineage-24.0` projects. Do not add the Qualcomm
CAF projects to the local manifest; LineageOS `snippets/lineage.xml` provides
them and duplicates abort `repo sync`.

## Upstream sync (monthly, or when LineageOS ships a security update)

```bash
# 1. Update our forks from their upstreams (GitHub UI or git).
#    Device tree:
cd ~/android/amethyst/android_device_xiaomi_amethyst
git fetch upstream            # if configured; otherwise fetch Daxandere directly
git merge upstream/lineage-24.0
git push origin lineage-24.0

# 2. Update the source tree and rebuild.
cd /path/to/amethystos
./scripts/sync.sh
./scripts/build.sh

# 3. Run the test matrix, then release.
```

For kernel/vendor/MIUI camera/ViPER forks, keep a clean `upstream` remote and
merge only when the upstream branch moves. Record the resolved revisions with:

```bash
cd ~/android/amethyst/lineage-24.0
repo manifest -r -o /path/to/amethystos/manifests/pinned-$(date +%F).xml
```

## Patch policy

- Prefer upstream fixes over local patches.
- Keep device-tree changes behind `inherit-product-if-exists` or `-include`
  so a missing optional repo does not break a plain LineageOS build.
- Never disable a `neverallow` check. Add the narrow sepolicy rule.
- Every local patch needs a one-line comment explaining why it exists and when
  it can be dropped.
- Keep the OTA URI and `ro.amethystos.version` in the product makefile; do not
  scatter them through the tree.

## Release cadence

Aim for one signed release per month, plus emergency releases for critical
security fixes. Each release must pass [TESTING.md](TESTING.md) and the
[RELEASE.md](RELEASE.md) checklist.

## Issue triage

Ask for:

- Build date / `ro.lineage.version`
- `ro.build.fingerprint` and `ro.build.tags`
- Firmware version (`ro.build.version.incremental`)
- `adb logcat -d` and `adb shell dmesg`
- Whether the issue reproduces on a clean flash with no Magisk/modules

Label issues by area: `camera`, `audio/dolby`, `viper`, `telephony`, `ota`,
`kernel`, `upstream`.

## Security

- Watch the Android Security Bulletin and LineageOS's monthly merge.
- Rebuild and release within a few days of a critical bulletin.
- Do not publish builds signed with test keys.
- Do not publish keys, `persist` dumps, IMEI, or device serial numbers.

## Known limitations

- The current tree targets Global 307 firmware; EEA support is planned.
- Aperture is the only camera app; the camera HAL/blobs stay because there is
  no open replacement for the Qualcomm ISP stack.
- Dolby is hardware/DAX3-based; verify it does not break normal speaker audio.
