# EROFS dynamic partitions — MERGED to shipping (2026-12-14)

All dynamic partitions (system, product, system_ext, vendor, odm,
vendor_dlkm, system_dlkm) are EROFS instead of ext4, mirroring stock
HyperOS. Motivation: smaller read-only images (faster partition
writes when flashing) and faster cold launches.

**Merge verdict (2026-12-14): merged `exp/erofs` → `amethystos/parts`
after on-device proof** — exp2 booted EROFS with postinstall disabled;
exp3 with postinstall re-enabled installs and boots cleanly thanks to
the update_engine mount-options fix (`patches/0009`). Rollback to
ext4 via full-zip sideload also verified on hardware. The shipping
0.6.4 release artifacts were rebuilt as EROFS (ext4 target-files kept
as `*-ext4.zip` alongside for delta generation).

Measured caveat: the full OTA zip came out **larger** with EROFS
(2.7 GB vs 2.4 GB ext4) — ext4 sparse/zero-heavy data compresses better
in the payload layer, while EROFS is already compressed internally.
So EROFS does not shrink OTA transfer size here; its wins are flash
write volume and read/launch speed. Delta OTAs remain the transfer
optimization either way.

Status: **flash-verified and merged** (see findings below). The
checklist section is kept as the record of what was tested.

## Changes (device tree branch `exp/erofs`)

- `BoardConfig.mk`: `BOARD_*IMAGE_FILE_SYSTEM_TYPE := erofs` for all
  seven dynamic partitions.
- `rootdir/etc/fstab.qcom`: those partitions `erofs ro` (stock flags;
  no `barrier/discard`), `first_stage_mount` ordering unchanged —
  this ordering was the 0.3.1 lesson (ext4 attempt reverted).
- Kernel: prebuilt GKI already has `CONFIG_EROFS_FS=y` (verified in
  `/proc/filesystems` on 0.6.2; same kernel here). AVB hashtree
  configuration unchanged.

## Host verification (done)

- `dump.erofs` superblock magic valid for vendor/odm/vendor_dlkm/
  system_dlkm raw images; system/product/system_ext are sparse-wrapped
  by the build — unsparsed with `simg2img` and magic verified EROFS.
- Sparse sizes vs ext4 (0.6.3 target-files): system 631M vs 962M,
  product 949M vs 1523M, system_ext 326M vs 600M, vendor 593M vs
  1016M, odm 1.2G vs 1860M — roughly 35–45% smaller.

## On-device findings so far (2026-12-14)

- **exp1 sideload failed at postinstall** (`kPostInstallMountError`,
  status 63, Step 2/2): payload applied and signature verified fine,
  but update_engine's postinstall mount of the EROFS system/vendor
  images failed in recovery. The payload manifest carries no
  `filesystem_type` for either ext4 or EROFS builds (generator does
  not emit it despite `FILESYSTEM_TYPE_*` in the postinstall config —
  our device.mk originally hardcoded `ext4` there anyway, fixed to
  `erofs` on this branch), so the mount falls back ext4→erofs and the
  erofs `mount()` itself is denied/fails in recovery context.
  Slot was not switched; ext4 0.6.4 remained bootable throughout.
- **exp2** therefore disables OTA postinstall entirely
  (`RUN_POSTINSTALL_*` removed on this branch): otapreopt dexopt
  moves to first boot and checkpoint_gc is skipped. This isolates
  the runtime question — first-stage mount and normal EROFS reads
  at boot — from the recovery postinstall mount path. If exp2 boots,
  merging EROFS later requires either fixing the recovery erofs
  mount (policy/libblkid) or accepting the postinstall trade-off.
- **exp2 result (2026-12-14, on device): BOOTS.** Sideloaded cleanly,
  slot switched, all six dynamic partitions mounted `erofs`
  (`/product`, `/system_ext`, `/vendor`, `/vendor_dlkm`,
  `/system_dlkm`, `/odm` verified in `mount`), post-flash-check
  ALL PASS. Rolled back to ext4 0.6.4 afterwards (full zip via
  same-build recovery; EROFS slot left inactive). **Merge verdict:
  blocked on postinstall** — EROFS runtime is proven, but OTA
  postinstall mount fails in recovery (exp1), so shipping EROFS
  means either shipping without otapreopt/checkpoint_gc postinstall
  or fixing the recovery mount path first. Left as branch.

## On-device test checklist (required before merge)

1. Back up everything (including persist). Flash the experiment zip
   from the ext4 0.6.4 recovery (`adb sideload`) — do **not** use the
   delta OTA for this conversion test.
2. First boot completes; `mount | grep erofs` shows all seven
   partitions; `cat /proc/filesystems` lists erofs.
3. `post-flash-check.sh`, fingerprint, camera, Dolby, Wi-Fi, GPS,
   telephony spot-checks pass.
4. Reboot twice; settings/data persist. Sideload the **ext4** 0.6.4
   zip back (rollback path) and confirm it boots cleanly.
5. Compare cold-boot app-launch timing and flash duration vs ext4.

## Rollback

Reflash the ext4 0.6.4 zip from `releases/0.6.4/` (full zip, not the
delta) in recovery. Data partition is f2fs and untouched by either
filesystem choice; no format needed unless first boot fails
repeatedly, in which case format data from recovery first.

Artifacts: `~/android/amethyst/releases/0.6.4-erofs-exp/` (separate
from the shipping 0.6.4 set; no OTA feed entry points at these).
