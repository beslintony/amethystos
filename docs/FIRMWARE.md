# Firmware base and regions

AmethystOS is built against **HyperOS Global `OS3.0.307.0.WOPMIXM`** inputs:
the kernel kit, DTBs, modules and vendor blobs in the trees all come from that
package. The device reports model `24115RA8EG` (`amethyst_global`).

## What to run before flashing

Check the installed firmware:

```bash
adb shell getprop ro.build.version.incremental
```

It must return `OS3.0.307.0.WOPMIXM` (or a newer Global build in the same
branch). If it does not:

1. Back up everything, including `persist` (see [INSTALL.md](INSTALL.md)).
2. Download the full fastboot package for `amethyst` Global 307.
3. Verify its anti-rollback (`anti_version.txt`) and region before flashing.
4. Flash it with the package's `flash_all_except_storage` script if you want to
   keep data, or `flash_all` for a clean slate.
5. Confirm HyperOS boots and can read your files.
6. Only then flash AmethystOS.

## EEA / other regions

The current trees are **Global 307**. An EEA device on
`OS3.0.307.0.WOPEUXM` is very close, but it is not the base these blobs were
extracted from. Two supported options:

- **Recommended for the first release:** flash the matching Global 307
  fastboot package before installing AmethystOS. This matches the ROM 1:1.
- **Later:** build an EEA variant. The `amethyst` package for EEA 307 is
  available, and `extract-files.py` in the device tree can regenerate the
  vendor blobs from it. That should become `vendor/xiaomi/amethyst-eea` or a
  second product once the Global build is stable.

Do not mix modem, `persist`, or boot-chain images from different regions or
devices. If IMEI is null after a flash, restore the correct firmware; do not
flash another device's `modem`/`persist`.

## Anti-rollback

Xiaomi firmware packages carry `anti_version.txt`. Never downgrade below the
value already fused on the device. The bootloader will refuse, and a forced
downgrade can brick the device. If in doubt, flash the same or a newer
version.

## Recovery and slots

`amethyst` has a dedicated, slotted `recovery` partition and uses Virtual A/B.
Check before flashing:

```bash
fastboot getvar product              # must be amethyst
fastboot getvar current-slot
fastboot getvar has-slot:recovery    # must be yes
```

The ROM zip flashes the inactive slot and switches after a successful install.
Do not reboot in the middle of a sideload. See [INSTALL.md](INSTALL.md) for the
recovery procedure.
