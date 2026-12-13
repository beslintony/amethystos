---
name: amethystos-build-and-verify
description: >-
  Build, validate, and archive signed user (release-keys) AmethystOS ROMs and targeted
  images (such as recoveryimage) for Xiaomi Redmi Note 14 Pro+ 5G (amethyst). Use when
  syncing device trees, applying upstream patches, running full or incremental ROM builds,
  or verifying build artifacts before flashing or releasing.
---

# AmethystOS Build & Verify

## Workspace & Tree Layout

- Maintainer repo (scripts, docs, patches, CI): `/home/bax/.t3/projects/redmi-5g/amethystos` (`origin/main`)
- Dev device tree: `/home/bax/android/amethyst/android_device_xiaomi_amethyst` (`origin/amethystos/parts`)
- LineageOS 24.0 build tree: `/home/bax/android/amethyst/lineage-24.0`
- Release archive root: `/home/bax/android/amethyst/releases/<version>/`
- Release keys: `~/.amethystos/keys/` (linked to `vendor/lineage-priv/keys/`)

## Pre-Build Sync & Patch Hygiene

1. Keep `android_device_xiaomi_amethyst` and `lineage-24.0/device/xiaomi/amethyst` in sync before building:
   ```bash
   rsync -a --delete --exclude='.git' \
     /home/bax/android/amethyst/android_device_xiaomi_amethyst/ \
     /home/bax/android/amethyst/lineage-24.0/device/xiaomi/amethyst/
   ```
2. Verify upstream patches are applied after any `repo sync`:
   ```bash
   /home/bax/.t3/projects/redmi-5g/amethystos/scripts/apply-patches.sh --check
   ```
   (Run without `--check` to apply cleanly.)
3. Bump version consistently in BOTH:
   - `device/xiaomi/amethyst/amethystos_amethyst.mk` (`ro.amethystos.version=<ver>`)
   - `device/xiaomi/amethyst/parts/AndroidManifest.xml` (`android:versionCode` + `android:versionName`)
   - **Never** change `ro.lineage.version` or `ro.lineage.build.version` (`24.0`), because `backuptool_ab.sh` checks `^ro.lineage.version=24.*` for MindTheGapps OTA survival and `Updater` gates updates on `ro.lineage.build.version`.

## Workstation-Friendly Full Build

Always throttle builds (`nice -n 19`, `ionice -c 3`, half-core `JOBS`) so the host stays responsive:

```bash
JOBS=$(( $(nproc) > 8 ? $(nproc) / 2 : $(nproc) ))
nice -n 19 ionice -c 3 env JOBS="$JOBS" /home/bax/.t3/projects/redmi-5g/amethystos/scripts/build.sh
/home/bax/.t3/projects/redmi-5g/amethystos/scripts/verify-build.sh
```

## Targeted Image Build (e.g., `recoveryimage`)

`vendor/lineage/build/envsetup.sh` clears `LINEAGE_BUILD` when `PRODUCT` does not start with `lineage_`, which breaks `$(KERNEL_BUILD_OUT_PREFIX)` in Soong. Always export `LINEAGE_BUILD=amethyst`, `USE_CCACHE=1`, and `TARGET_UNOFFICIAL_BUILD_ID=AmethystOS`:

```bash
cd /home/bax/android/amethyst/lineage-24.0
export USE_CCACHE=1 CCACHE_EXEC="$(command -v ccache)" TARGET_UNOFFICIAL_BUILD_ID="AmethystOS"
unset OUT_DIR OUT_DIR_COMMON_BASE
. build/envsetup.sh
lunch amethystos_amethyst-cp2a-user
export LINEAGE_BUILD="amethyst"
nice -n 19 ionice -c 3 m -j8 recoveryimage
```

## Mandatory Verification & Archiving

`scripts/verify-build.sh` checks:
- `ro.build.type=user`, `ro.build.tags=release-keys`, `lineage.updater.uri`
- OTA zip `otacert` SHA-256 matches `~/.amethystos/keys/releasekey.x509.pem`
- Every `Action` `(Node, Value)` in `/vendor/etc/powerhint.json` exists in `Nodes[].Values` (prevents `libperfmgr` boot-loop!)
- Recovery ramdisk has `/init.recovery.qcom.rc`, `/system/bin/pd-mapper`, `/vendor/firmware_mnt`, and NO `firmware_mnt` bind-mount (prevents sideload `EBUSY`).

Archive outputs to `/home/bax/android/amethyst/releases/<ver>/` with `SHA256SUMS` covering the zip and `recovery.img`, `boot.img`, `init_boot.img`, `vendor_boot.img`, `dtbo.img`.
