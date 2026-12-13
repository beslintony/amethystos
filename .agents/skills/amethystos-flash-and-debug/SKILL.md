---
name: amethystos-flash-and-debug
description: >-
  Flash AmethystOS builds and recovery/vendor_boot images to Redmi Note 14 Pro+ 5G (amethyst)
  over USB and debug boot-loops, SELinux denials, PowerHAL/WALT, thermals, and overlays via
  ADB/fastboot. Use whenever flashing, sideloading, or inspecting live device state.
---

# AmethystOS Flash & Live Debug

## Host Binaries

Always use the LineageOS build tree's host tools (do not rely on outdated distro `adb`/`fastboot`):
- `ADB=/home/bax/android/amethyst/lineage-24.0/out/host/linux-x86/bin/adb`
- `FB=/home/bax/android/amethyst/lineage-24.0/out/host/linux-x86/bin/fastboot`

## Safety Rules

- **Never** wipe data (`fastboot -w` or Factory reset) or flash without explicit user confirmation.
- For risky recovery/kernel tests, flash **only the active slot** first (keep the inactive slot as a known-good fallback).
- For normal releases, flash `recovery.img` (and `vendor_boot.img` when recovery modules changed) to **both** `_a` and `_b` slots so both slots stay consistent:
  ```bash
  "$FB" flash recovery_a "$REL/recovery.img"
  "$FB" flash recovery_b "$REL/recovery.img"
  "$FB" flash vendor_boot_a "$REL/vendor_boot.img"
  "$FB" flash vendor_boot_b "$REL/vendor_boot.img"
  "$FB" reboot recovery
  ```
- Dirty upgrades between signed `release-keys` AmethystOS builds (e.g. `0.6.1` → `0.6.2`) require **no data wipe**: in recovery, select **Apply update → Apply from ADB**, then run `"$ADB" sideload "$ZIP"`. Expect `Total xfer: 2.00x`.

## Live Debugging Playbook

1. **Boot-loop / stuck at boot animation** (on dirty upgrades, `/data/misc/adb/adb_keys` persists so `adb logcat` works during boot animation!):
   ```bash
   "$ADB" logcat -d -b crash -b system -b main | grep -E "FATAL EXCEPTION|Watchdog|SIGABRT|libperfmgr|Abort message:" | tail -n 60
   ```
   - `PowerManagerService.nativeInit()` Watchdog + `android.hardware.power-service.lineage-libperfmgr` `SIGABRT` = invalid `powerhint.json` (`Action` value missing from `Nodes[].Values`).
2. **Post-boot health check:**
   ```bash
   "$ADB" shell '
     echo "ver=$(getprop ro.amethystos.version) boot=$(getprop sys.boot_completed) slot=$(getprop ro.boot.slot_suffix) powerhal=$(getprop vendor.powerhal.init)"
     dumpsys battery | grep -E "level|status|temperature"
   '
   "$ADB" logcat -d | grep -E "avc: denied|libperfmgr|powerhal-libperfmgr" | tail -n 30
   ```
3. **Sideload abort `Failed to unmount /vendor/firmware_mnt`:**
   - Caused by a bind-mount or un-reaped process holding `/vendor/firmware_mnt` busy in recovery. Flash a clean `recovery.img` to both slots via fastboot first.
4. **RRO overlay verification (host-side or on-device):**
   - Use `idmap2 dump` or inspect `out/target/product/amethyst/{vendor,product}/overlay/*.apk` with `aapt2 dump resources`.
