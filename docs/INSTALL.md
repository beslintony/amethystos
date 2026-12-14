# Install AmethystOS

> **Warning:** unlocking the bootloader wipes the phone. Back up first. You are
> responsible for your own device. Read [FIRMWARE.md](FIRMWARE.md) first.

## 1. Prerequisites

- HyperOS Global `OS3.0.307.0.WOPMIXM` or newer same-region firmware.
- Unlocked bootloader.
- **Remove your Google account in HyperOS before wiping** (Settings → Accounts → remove Google account). Because AmethystOS is vanilla (no GApps), leaving Factory Reset Protection (FRP) active from HyperOS causes Android 17 to hide notifications, restrict Quick Settings, and block setting a lock screen PIN/fingerprint until FRP is cleared.
- `adb` and `fastboot` from Android platform-tools.
- The AmethystOS zip (or its `*.zip.part*` assets) and the `recovery.img` from
  the **same build**.
- A full stock fastboot package for your exact model, for recovery.

## 2. Back up

At minimum: photos, documents, chat backups, authenticator seeds, and account
credentials. Also back up `persist` (fingerprint and sensor calibration):

```bash
# With root (Magisk or a temporary rooted boot image)
adb shell su -c 'dd if=/dev/block/bootdevice/by-name/persist of=/sdcard/persist.img'
adb pull /sdcard/persist.img
```

Keep the stock `boot`, `init_boot`, `vendor_boot`, `dtbo`, `vbmeta` and
`vbmeta_system` images from your firmware package.

## 3. Flash recovery

```bash
fastboot devices
fastboot getvar product          # amethyst
fastboot getvar current-slot
fastboot getvar has-slot:recovery

fastboot flash recovery recovery.img
fastboot reboot recovery
```

If recovery does not start, stop and check the active slot and AVB chain before
writing anything else.

## 4. Install the ROM

In recovery:

1. Factory reset → **Format data / factory reset** (required when coming from
   stock, or when the signing keys changed).
2. Apply update → **Apply from ADB**.
3. Reassemble and verify the release zip (it ships as split parts because it
   exceeds GitHub's 2 GiB per-asset limit):

```bash
cat AmethystOS-0.6.2-20261213-amethyst.zip.part* \
  > AmethystOS-0.6.2-20261213-amethyst.zip
sha256sum -c SHA256SUMS.txt --ignore-missing
```

4. Sideload:

```bash
adb devices
adb sideload AmethystOS-0.6.2-20261213-amethyst.zip
```

Do not reboot during the sideload. When it finishes, reboot to system.

## 5. First boot

5–15 minutes is normal; the phone may reboot once. Do not interrupt it. If it
stays on the logo for more than 20 minutes, collect recovery and `logcat`
output before retrying.

After boot:

```bash
adb shell getprop ro.amethystos.version
adb shell getprop ro.lineage.version
adb shell getprop ro.build.tags            # release-keys
adb shell getprop lineage.updater.uri
```

Then run the test matrix in [TESTING.md](TESTING.md).

## 6. Updating

With the same signing keys, sideload a newer build over the old one in
recovery. A key change requires a data wipe. Never flash a zip and a recovery
from different builds.

Automatic in-ROM OTA is paused while releases exceed GitHub's 2 GiB per-asset
limit; the Updater feed is intentionally empty, and **Check for updates**
reports no update. Reassemble the split zip and sideload it as in step 4. See
[OTA.md](OTA.md).

## 7. Restoring stock

1. Download the fastboot ROM for your exact model and region.
2. Verify anti-rollback and the package contents.
3. Use `flash_all_except_storage` to keep data, or `flash_all` for a clean
   install.
4. Keep the bootloader unlocked until HyperOS boots and reads your files.
