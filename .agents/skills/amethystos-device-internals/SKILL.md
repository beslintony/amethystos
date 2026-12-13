---
name: amethystos-device-internals
description: >-
  Device-specific hardware, kernel, SELinux, PowerHAL, recovery ADSP battery, UDFPS, and
  SystemUI internals for Xiaomi Redmi Note 14 Pro+ 5G (amethyst / SM7635). Use when tuning
  power/thermals, fixing recovery battery or sideload, debugging UDFPS/fingerprint, or editing
  status-bar battery percentage and refresh-rate behavior.
---

# AmethystOS Device Internals (`amethyst` / SM7635)

## Recovery Real Battery % (ADSP + `pd-mapper`)

The fuel gauge (`/sys/class/power_supply/battery` + `usb`) is an ADSP `pmic_glink` child. Five pieces must stay aligned:

1. **Kernel modules (`BoardConfig.mk`):** All 6 ADSP DLKMs (`snd_event_dlkm`, `q6_pdr_dlkm`, `q6_notifier_dlkm`, `gpr_dlkm`, `spf_core_dlkm`, `adsp_loader_dlkm`) live in `vendor_boot` and load via `modules.load.recovery`.
2. **PD-Mapper (`device.mk`, `vendor/xiaomi/amethyst`, `external/json-c`):** Select `pd-mapper.recovery` (pulls in `libjson` + `libqmi_*` into `recovery/root/system/{bin,lib64}`).
3. **Build-time mountpoint (`device.mk`):** `rootdir/etc/firmware_mnt.keep` creates `recovery/root/vendor/firmware_mnt` at build time (SELinux `neverallow` forbids runtime `mkdir`/`symlink` inside `/vendor`).
4. **Init script (`rootdir/etc/init.recovery.qcom.rc`, `prebuilt_root` with `install_in_root: true`):**
   - `service vendor.pd_mapper /system/bin/pd-mapper` MUST specify `seclabel u:r:recovery:s0`.
   - Mount active `modem${ro.boot.slot_suffix}` read-only on `/firmware` (in recovery `ueventd.rc`'s `firmware_directories`) AND `/vendor/firmware_mnt` (hardcoded in `pd-mapper`). **Never** use a recursive bind-mount — it causes `EBUSY` on sideload.
   - Start `vendor.pd_mapper`, write `1` to `/sys/kernel/boot_adsp/boot`, `wait /sys/class/power_supply/battery/capacity 15`, `stop vendor.pd_mapper`, and unmount both in `on property:init.svc.vendor.pd_mapper=stopped` (`umount /vendor/firmware_mnt` + `umount /firmware`).
5. **SELinux (`sepolicy/vendor/init.te` & `recovery.te`):**
   - `init.te` needs `allow init vendor_sysfs_battery_supply:dir r_dir_perms;` (without `dir search`, `wait` stalls 15s on every recovery boot).
   - `recovery.te` (`recovery_only`) grants `recovery` read access to `vendor_sysfs_{battery,usb}_supply`, `firmware_file`, and `self:qipcrtr_socket`.

## Power HAL (`libperfmgr`), WALT & Thermals

- `rootdir/Android.bp`: `init.target.power.rc` MUST use `sub_dir: "init"` (not `init/hw`) so `init` auto-parses it and sets `vendor.powerhal.init=1` + `chown system system` / `chmod 0664` on the 6 WALT sysfs nodes.
- `sepolicy/vendor/init.te`: `vendor_init` needs `allow vendor_init sysfs_devices_system_cpu:file { w_file_perms setattr };` for those `chown`/`chmod` commands.
- `sepolicy/vendor/hal_power.te`: `hal_power_default` needs `sysfs_devices_system_cpu` dir/file access.
- `configs/power/powerhint.json`: Every `Actions[].Value` MUST exist verbatim in `Nodes[].Values` or `libperfmgr` aborts with `SIGABRT` and Watchdog boot-loops `system_server`.
- `configs/power/task_profiles.json`: Defines `SCHED_QOS_SENSITIVE_{STANDARD,EXTREME}`, `SCHED_QOS_NONE`, `PreferIdleSet`, `PreferHighCapSet`.

## UDFPS / Goodix Fingerprint

- `udfps/UdfpsHandler.cpp`: `mLastHbmValue` must remain `std::atomic<int>{-1}`.
- `props/vendor.prop`: Keep `ro.vendor.extension_library=libqti-perfd-client.so` and `ro.vendor.perf-hal.ver=3.0` (required by `libgf_hal.so`), with `ro.vendor.perf.scroll_opt=0` so QTI scroll boosts stay off and `libperfmgr`/ADPF remains sole hint owner.
- `sepolicy/vendor/hal_fingerprint.te`: Keep `hal_client_domain(hal_fingerprint_default, vendor_hal_perf)`.

## Status-Bar Battery % & QS Flashlight

- **Battery %:** LineageOS 24 SystemUI (`BatteryRepository.kt`) reads `LineageSettings.System.STATUS_BAR_SHOW_BATTERY_PERCENT` (`0`=Hidden, `1`=Inside icon, `2`=Next to icon), ignoring AOSP's `Settings.System.SHOW_BATTERY_PERCENT`. `BatteryPercentageSwitchPreference.kt` and `BatteryPercentagePreferenceController.java` are wired to `LineageSettings.System`, synced with `StatusBarSettings`, and disabled/checked in Text style (`STATUS_BAR_BATTERY_STYLE == 2`). `CircleBatteryBody` in `UnifiedBattery.kt` scales text proportionally (`0.44f`, `0.32f` for `100`) and keeps showing % while charging.
- **Flashlight:** Never re-introduce a custom `TorchTileService`. `UserTileSpecRepository.kt` migrates legacy `custom(org.amethystos.parts/.TorchTileService)` entries to native `flashlight` on a background dispatcher.
