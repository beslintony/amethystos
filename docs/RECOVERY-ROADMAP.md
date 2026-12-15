# AmethystOS Recovery — Architecture, Design & Roadmap

Status: active program. Inputs: K3.1 Pro architecture/design review, Kimi-For-Coding code audit
and touch-architecture analysis, DeepSeek stock/OrangeFox/SM7635 research, on-device evidence
(2026-12-14/15). Constraints are hard: stay on the LineageOS recovery engine; every screen must
be escapable by touch **and** keys; graceful degradation; always-on unauthenticated shell ADB;
verification/payload/anti-downgrade checks untouched; performance and responsiveness first-class.

## 1. Touch end-state (single source of truth)

Device: FocalTech FT3683G SPI touch, Tianma panel, THP-only firmware. There is **no** host-side
switch to legacy frame format (DeepSeek + Kimi + Muse all verified from disassembly). The
kernel normal parser rejects THP frames (`unknown touch event(5)`); the vendor framework's
`report_touch_event()` path is dead code (`register_xiaomi_input_dev` has no callers;
`input device is empty` observed). Stock Android and OrangeFox-amethyst both run a userspace THP
decoder and inject **24-byte `struct input_event` records directly into the `focaltech_ts` evdev
node** (`/dev/input/eventN`, found by name/ABS caps), then `EV_SYN/SYN_REPORT`.

Chosen architecture (proven on device 2026-12-15):
```
FT3683G IRQ raw THP frame -> focaltech_touch raw ring
  -> touchmode (device tree): bind id 0, HAL boot modes, /proc/tp_lockdown_info cycle,
     enable_touch_raw=1, mmap frame ring (area 1, 81920 B), poll + ioctl nr4
  -> THP decoder: BE mutual array 646x(17x38) at F+0x40, touch = negative diff
     (finger shunts mutual cap), adaptive baseline, component centroid, INF mapping
  -> 24-byte input_event records written to focaltech_ts evdev (Protocol B)
  -> minui input thread -> RecoveryUI
```
Key calibration facts measured on device:
- Header validated: `proto=0xa5 sub=0x5f len44=2859 col=38 row=17 len2c=2859`, hdr bad=0.
 - Idle no-touch heartbeat frames ~1.06 Hz (active scan 120 Hz; low-power analog touch wake).
- Real finger hold: `min diff -700..-830`; baseline drift absorbs positive phantom offsets
  (touch-during-baseline contamination must not lock a positive node forever).
- LE parsing of mutual array produces phantom storm (all 10 slots, auto-navigation); wire is BE.
- Direct evdev injection confirmed with `getevent`: BTN_TOUCH, BTN_TOOL_FINGER,
  ABS_MT_TRACKING_ID 100, ABS_MT_POSITION_X/Y, SYN_REPORT, release sequence.

Open tuning items: negative-component thresholds (seed -220 / grow -100), persistence
(2 frames or peak>=450), coordinate mapping verification against known tap targets, 120 Hz
active scan after boot (avoid idle latency or accept <=350 ms first tap), optional use of
vendor `libtouchreport_alg_fts_00.so` via a replay harness if field accuracy needs it.
Rollback: `DECODER_INJECT 0` log-only mode; disable `touch_init` service for keys-only recovery.

## 2. Architecture

Layering inside Lineage recovery (no TWRP/OF core import):
```
recovery_main / start_recovery      (keep: args, BCB, retry, rescue, automatic flows)
  AmethystRecoveryController
    ActionRegistry (stable IDs, risk, availability)
    ScreenStack (home/subscreen/modal; back guarantee)
    OperationExecutor (single mutating op, cancellation states)
    Services: Installer/Wipe facades, StorageService, SlotService, LogService,
              BackupService, DeviceInfoService
ScreenRecoveryUI subclass (AmethystScreenRecoveryUI)
  theme tokens, focus manager, legacy ShowMenu adapter, UiDispatcher
minui InputRouter: per-device calibration, rotation, coalescing, keys/touch normalize
touchmode: modes + THP ring + decoder + evdev TouchSink
```
Keep `verify_package`/payload/update_engine/sideload/minadbd/FUSE/VolumeManager/minui DRM
untouched as authoritative. Replace growing `PromptAndWait()` switch and nested-modal flows
incrementally; keep a legacy UI fallback via build flag for rollback.

## 3. Design system & invariants

- Every non-root screen has visible Back and a key path; Cancel is default on destructive
  dialogs; Power activates focused control only (fix ShowConfirmSlider keys-only trap: P0).
- Unified key/touch: Vol±/arrows move focus, Power/Enter activate, Back/Esc cancel; tap
  activation only on same target down/up; scroll never activates.
- Progress: honest per-phase states (waiting host, receiving, verifying, metadata, writing,
  postinstall, finalizing); background non-cancellable write to restricted home with logs
  reachable; other mutations disabled; no fake global percentage.
- Logs: indexed viewer (bounded memory, prev/next/back/top/bottom, UTF-safe), streaming export
  with atomic rename, per-target result, byte-budgeted prune (62 MiB /metadata), single dmesg
  capture reused for export+sidecar.
- Theme tokens: surfaces #24173D, primary #6D3BD1, lavender #9E7BFF/#C9A7FF; text contrast
  ≥4.5:1; targets ≥48dp (primary 56dp); body 18dp, title 22-24dp; focus by shape+contrast+bold.
- Accessibility: large text, high contrast, reduced motion; settings under
  /metadata/recovery; unknown/corrupt -> defaults. Localized static assets kept; dynamic menus
  en-US fallback (minui ASCII font) until a font project.
- Touch never required: degraded touch shows "Touch unavailable; use keys".
- Remove misleading Enable ADB item (always-on ADB already works; the dead property calls can
  be dropped) or make it a real status line.
- Fix upstream stage-marker inverted check while in recovery.cpp.

## 4. Feature priorities

P0 (foundation): working/live-proven touch or safe keys fallback; navigation/action/focus
  foundation; install/sideload/local package flow with preflight + truthful phases; wipe with
  exact scope; device info/slot tools; log viewer/export/prune; remove Enable ADB; brightness
  (fix backlight fight: init 140 vs InitScreensaver 2047); settings; perf instrumentation.
  Also fix P0 slider trap (Vol keys cancel/confirm choice), P1 ShowFile EOF trap, ShowInfo
  fallback overflow, slot switch clean shutdown, BattMonitor lock hold, PrintV vblank redraw
  coalescing, text-mode progress bar overlap.

P1 (maintenance): allowlisted file manager (browse/preview/copy/move/rename/mkdir/delete,
  canonical descriptor-relative traversal, symlink/EROFS guards); external SD/USB mount;
  slot/OTA state incl. snapshot merge state (never casual mark-successful); boot-image
  backup/restore (allowlisted boot-chain partitions, manifest+sha256, completion marker,
  strict target validation); log search/filter + external export; keyboard support.

P2 (gated): real FBE unlock via vold/Gatekeeper/KeyMint (proof of concept first, no crypto
  shortcut, no credential leaks); decrypted /data backup (multiuser/xattr/SELinux safe);
  super/logical backup via liblp; terminal (forkpty, scrollback, escapable palette; keys-only
  preset palette); optional gestures/themes; compression/encryption later.
Reject/defer: multi-ZIP queues, generic partition flashing, addon/Magisk manager, network log
sharing, OF password-gating ADB, permissive SELinux, AVB/SPL spoofing.

## 5. Performance budgets & instrumentation

Measure monotonic time, report p50/p95/p99. Targets: interactive frame p95≤33ms/p99≤50ms idle
redraw 0; touch response p95≤100ms/p99≤150ms release-to-visible; key p95≤50ms; THP decode
p95≤2ms/p99≤4ms at 120Hz; boot to usable ≤12s & ≤10% regression; CPU <2% idle; sideload
≥35MiB/s provisional; verify/write/postinstall ≥95% baseline per phase; UI during OTA p95
≤100ms; log call p95≤1ms; 16MiB export ≤5s atomic; viewer ≤8MiB cache; shell PSS ≤32MiB;
image growth ≤8MiB under 100MiB partition limit.
Existing hot spots to fix: BattMonitorThreadLoop holds updateMutex across HAL init/retries;
PrintV full redraw + vblank wait per call; progress bar double-flip/flicker; Save-log sync fork
dmesg twice; ShowFile getc+lock per byte; backlight fight.

## 6. Phases

Phase 0 — Baseline/harness: record frame/input/boot/OTA/throughput/memory/image-size/log-IO
baselines; inventory every screen and key exits; capture THP idle/tap/charger corpora; preserve
0.6.4 images + regression cases. Rollback: instrumentation only, build switch.

Phase 1 — Touch vertical slice: finish THP decoder tuning (negative components, persistence,
coordinate verification, idle-scan latency), evdev sink with all-up on error/exit, health
state, rate-limited logs; per-device minui calibration/hotplug; eliminate type5 flood (kernel
patch/rate-limit or stay raw=1). Acceptance: grid/idle/charger/drag/slider; no phantom;
keys-only everywhere. Rollback: DECODER_INJECT 0 / disable touch_init.

Phase 2 — Navigation shell: Amethyst action registry + screen stack + focus/theme + legacy
adapter; migrate P0 menus; tri-state confirm; accessibility/haptics optional; fix slider trap
etc. Acceptance: key-only walkthrough every action, touch walkthrough, cancel default,
BCB/wipe/sideload unchanged.

Phase 3 — Operation runner, OTA polish, LogService: serialized executor/UIDispatcher, truthful
phases, background restricted home, cancellation only where safe; LogService extraction,
streaming, atomic writes, byte-budget prune, viewer index. Acceptance: signed full/delta OTA,
all failure cases pre-write reject, cancel safe states, ENOSPC safe, perf budgets.

Phase 4 — P1 storage/file manager/slot: StorageService over fs_mgr/VolumeManager, allowlisted
file manager, external media, expanded slot/snapshot state, log search. Acceptance: symlink/..
/EROFS/ENOSPC/hot-unplug/locked-data; no concurrent mutations.

Phase 5 — P1 boot backup/restore: manifests/hashes/completion markers; allowlist boot chain;
strict validation before writes. Acceptance: round-trip hash match + boot, tamper/truncate/
wrong-device/wrong-size rejected, interrupted marked incomplete, no-space leaves untouched.

Phase 6 — P2: FBE unlock POC -> masked UI -> data backup; super backup; terminal; gestures/
themes. Acceptance: credential handling safe, restore preserves xattrs/SELinux, terminal exits,
all prior regressions pass.

## 7. Progress (2026-12-15)

- Touch: WORKING on device 2026-12-15. touchmode helper now decodes BE mutual
  (negative-diff components, first-frame baseline + drift, 3-frame weak-peak
  persistence) and injects 24-byte input_event records into focaltech_ts evdev.
  Verified taps navigate the menu; idle clean; no stuck touches. Flash both
  recovery slots when updating (slot _a holds stale recovery otherwise).
- Safety/UX fixes shipped in `0006-bootable-recovery.patch`: ShowConfirmSlider
  keys-only trap fixed (default Cancel, Vol keys switch focus, Power activates
  focused, modal blocks Power+VolUp text-toggle chord); ShowFile stays on last
  page at EOF; visible `< Back` rows added to Advanced and Factory reset
  submenus; dead Enable ADB item removed; stage-marker inverted check fixed;
  slot switch now returns Device::REBOOT for full cleanup before reboot.
- Performance/robustness fixes shipped: BattMonitorThreadLoop runs HAL calls
  outside updateMutex; InitScreensaver preserves init-set brightness (140)
  instead of overwriting at 50%; PrintV skips redraws when text hidden; Save-log
  captures dmesg once (was twice), logs fsync/close/mount errors, prunes old
  exports; backlight no longer fights init.rc.
- Feature shipped: Backup & restore (main menu). Allowlisted boot-chain
  partitions (boot, init_boot, vendor_boot, dtbo, vbmeta, recovery) for active
  slot; destinations RAM /tmp, /sdcard when decrypted, /metadata; streamed copy
  with progress, SHA-256 manifest + COMPLETE marker; restore validates
  image size/partition capacity/SHA-256 and confirms before writing; verified
  on device (backup blob SHA matches manifest; restore completed).
- Feature shipped: File manager (Advanced -> Browse files). Allowlisted roots
  (/sdcard when decrypted, /metadata/recovery, /tmp, /mnt/system), sorted
  listing, symlinked-aware display (never followed), view text via ShowFile,
  delete with confirmation; verified on device. View recovery logs now also
  lists dmesg-*.log sidecars.

Delivery rule: first valuable release = production-qualified touch or explicit keys-only
fallback + new navigation foundation + polished OTA/sideload + robust logs/device/slot tools +
measured performance. File manager and boot backup follow independently; FBE/data backup/
terminal stay opt-in branches until acceptance suites pass.

## 8. v2 typed architecture implementation (2026-12-15)

Implemented in `0006-bootable-recovery.patch` (source: `bootable/recovery`) and the
`amethyst` device tree:

- **Pure host-tested core**: `ui_types.h/.cpp` (typed Menu/Confirm/Message/Document/
  Operation/Progress models, legacy result mapping, sanitizer/wrap/ellipsis, slider
  reducer, per-surface damage tracker, operation/progress validation/estimation),
  `file_browser.h` (provider/action seam for future root-level file manager),
  `tests/amethyst` host test module (`m amethyst_ui_core_test`; 9 test groups passing).
- **Single-owner presentation**: `AmethystUiController` owns all modern screens,
  the shared progress component, universal slider confirmation (all risk tiers),
  dismiss-anywhere Message (no OK), structured/file/live-log Document viewer,
  Operation card, and sole `gr_flip()` call site with per-surface damage history.
  Main-thread pump with eventfd input wake, joinable key timer, raw key/touch
  Protocol A/B decoder, keys-only 1 s Power Back, screensaver dim/off pause,
  touch readiness markers/footer, 7-power emergency reboot (suppressed in
  modals/unsafe writes).
- **Legacy engine compatibility**: typed `RecoveryUI` APIs with defaults for other
  UIs; ScreenRecoveryUI routes typed calls to the controller when the strict gate
  passes (`AMETHYST_RECOVERY_UI_V2=1`, `ro.product.device=amethyst`, 1220x2712,
  480dpi, margin 104) and fails closed to upstream legacy rendering otherwise.
- **Flows migrated**: Device menus, Apply update/package picker, recovery-wipe
  menu, Backup & restore (checkbox editors, destination picker, two-stage critical
  restore confirm, single verify->write operation), File manager provider
  (allowlisted roots, bounded cursor pages, no-follow delete, future root-level
  provider seam), log chooser/file viewer, structured Device info, Save log,
  slot switch, all wipes/install/sideload confirmations with exact copy and
  two-stage critical tiers, result Messages, main-thread minadbd command handoff,
  modern sideload Operation+Cancel, fastboot menu.
- **Universal progress**: shared typed ProgressState/OperationUpdate model;
  indeterminate/determinate/estimated display (`~` estimate, capped 99% until
  direct 100%), truthful phases for backup/restore/save/slot/wipes/OTA/sideload,
  bounded log tail and ring.
- **Assets**: generated 1-channel 8-bit grayscale Roboto Mono atlases
  (`am_font_body/menu/title.png`) + 128x128 brand mark + 29 icon masks via
  `scripts/gen-recovery-ui-assets.py`; packaged in `/res/images`.
- **Device touchmode**: atomic `/tmp/touchmode.ready` after baseline/self-test,
  `/tmp/touchmode.failed` with reason, 20 ms open/bind retry quantization,
  diagnostics moved after ready; touch kernel modules (`xiaomi_touch.ko`,
  `focaltech_touch.ko`) are now packaged directly in `ramdisk-recovery` so
  both A/B recovery slots have touch independent of vendor_boot.

Device qualification completed on device (2026-12-15) with a temporary scripted-input
harness (removed from the final image): Boot->Home startup, font baseline/advance,
menu press feedback, touch + Volume focus on the app-bar Back, Power hold Back and
confirm (visible fill, stage freshness), universal slider tiers and critical two-stage
flow, Message dismiss-anywhere, Document/file text viewer, Device info, File manager
provider actions/delete, Save log, slot-switch failure path, and touch readiness.

Latest live-feedback fixes folded into the final candidate:
- Font atlases now use a fixed baseline and fixed advance per row (no per-glyph
  recentering); body/menu/title sizes adjusted to keep 1 px ink margins.
- Menu screens implement the app-bar Back touch target; Volume Up from row 0
  focuses Back, Volume Down returns to row 0, Power activates focused Back; Power
  hold (1 s) remains Back on all non-root screens.
- Raw input `FlushInput()` only arms the neutral-frame gate when a finger is still
  down across a transition. Previously it armed after every completed touch-up,
  dropping the next tap's down frame until a no-touch frame arrived (perceived as
  laggy / lost taps and intermittent dead Back taps).
- Menu rows highlight on touch-down; slider drag redraws are capped at 60 fps.
- Home summary rows wrap to the card width instead of ellipsizing: version,
  build date/type, product model/codename and optional boot reason all fit.
- Modern layout uses the full 1220x2712 display without the old 104 px top/bottom
  safe bands; the cutout-safe header keeps logo/back, wrapped titles and the
  SLOT/battery stack clear of the centre punch-hole, with icons vertically
  aligned to the title block.
- Font glyph sizes reduced slightly (body 42 px, menu 54 px, title 64 px in the
  fixed-baseline atlases); slider chevron points right in the swipe direction.
- Slider confirmation accepts release past the track's right edge and release
  within the vertical escape zone once armed, fixing natural edge-to-edge
  right swipes on the Switch active slot dialog.
- Slot switching now works in recovery: init.recovery.qcom.rc explicitly starts
  the Qualcomm AIDL boot-control HAL (`vendor.boot-qti`, class early_hal was
  not started by recovery init.rc) after `/dev/block/bootdevice` exists, with a
  matching recovery binary file_contexts label. On success it reboots back to
  recovery on the new slot so the switch is immediately visible.
- Recovery-only sepolicy allows shell-user ADB to write diagnostics/scripts in /tmp;
  the temporary test hooks and `/tmp/touchmode_cmd` are not present in the final
  image.

Remaining polish: measure real-finger first-tap latency after idle, validate signed
OTA/sideload cancel/failure cases and screensaver idle counters, and commit device
tree/patch artifacts.
