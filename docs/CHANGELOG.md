# Changelog

## Unreleased (next build)

- **About phone / Android version / Build number are AmethystOS-branded:** the
  AmethystOS version row shows `0.6.4 (Android 17)`, Android version shows
  `17 · AmethystOS 0.6.4`, and Build number shows
  `AmethystOS 0.6.4 (CP2A.260605.016)` — no LineageOS wording in the UI. The
  `ro.lineage.*` properties stay intact for OTA and MindTheGapps survival.
- **Recovery typography:** modern recovery UI uses proportional **Noto Sans**
  font atlases for body, menu and boot/title text instead of the old
  RobotoMono bitmap look, with per-glyph centering and larger readable cells.
- **Icon branding:** Settings and Launcher adaptive icons now use the faceted
  Amethyst crystal instead of the stock LineageOS gear/circle mark.
- **App-drawer search finds more than installed apps:** when no app matches,
  Trebuchet indexes local files from MediaStore and shows ranked file results
  plus **Search Play Store** and **Search Files** actions. The in-memory index
  uses NFKD/diacritic normalization, camelCase/digit tokenization, token
  prefix matching, IDF weighting, trigram-narrowed bounded Levenshtein fuzzy
  matching, phrase/order bonuses, recency and open-count boosts, and excludes
  hidden files and `Android/data`, `Android/obb`, `Android/sandbox`. File
  indexing and ranking run off the Launcher model thread with stale-result
  cancellation.
- **Lock screen shortcuts out of the box (One UI / iPhone style):** SystemUI
  defaults to torch on the bottom-left and camera on the bottom-right; the
  camera affordance launches the secure camera without unlocking. Legacy
  upstream quick-affordance syncing was disabled (it auto-injected the QR
  scanner into `bottom_end` and persisted home/wallet defaults), and a
  one-time migration clears only those legacy artifacts from existing users
  so the new torch/camera defaults apply after upgrade. The existing Settings
  → Security & privacy → Lock screen → **Shortcuts** picker (provided by
  ThemePicker) can still choose any affordance, including QR scanner.
- **Launcher dexpreopt fix:** `PRODUCT_DEXPREOPT_SPEED_APPS` now names the
  actual `Launcher3QuickStep` module instead of `TrebuchetQuickStep`.
- **New patch:** `patches/0010-packages-apps-Launcher3.patch` (added to
  `scripts/apply-patches.sh`); device-tree overlay/permission changes are in
  `device/xiaomi/amethyst`.

## 0.6.4 (2026-12-14, built — pending on-device verification)

> **EROFS amendment (same day):** after on-device proof (exp2 boots,
> exp3 installs+boots with postinstall fixed via `patches/0009`),
> EROFS was merged to shipping and the 0.6.4 artifacts below were
> rebuilt as EROFS. See `docs/EROFS-EXPERIMENT.md`. The delta OTA
> converts ext4 0.6.3 → EROFS 0.6.4 directly.

Thermal compatibility release: audited `mi_thermald` sconfig selection
against the configurations actually shipped for the Global SKU and fixed
every place our defaults diverged. Details in
[docs/audits/2026-12-14/THERMAL-REVERSE-ENGINEERING.md](audits/2026-12-14/THERMAL-REVERSE-ENGINEERING.md).

- **Thermal sconfig mapping was mostly dead.** The IDs previously used for
  Battery (20), Performance/Game (9), Camera (12) and Dialer (13) have no
  matching configuration file on Global stock, so mi_thermald silently kept
  the boot config. Remapped to IDs that ship: Battery profile →7 (class0),
  Performance/Game →19 (mgame), Camera→15, Dialer→5, Video/YouTube→11.
- **Restored missing blobs:** `thermal-{,gl-,demo-ind-,in-}dolbyvision.conf`
  (sconfig 4) present in stock ODM but missed by extraction.
- **Stock-parity props (Global 304):** `vendor.qc2audio.suspend.enabled=true`
  (was false — audio codec never suspended), offload track/multiaac/gapless +
  HAL output-suspend props, SF latch pair flipped to stock 0/1, GL
  backpressure on, touch timer 400→200 ms.
- **INTERACTION hint:** silver min-freq pin 1228800→787200 plus WALT adaptive
  high/low pair on gold (1612800/1056000), mirroring stock perf2 silky-scroll
  resources instead of a permanent silver floor while scrolling.
- **Recovery hardening:** every init `wait` is now time-bounded (no boot hang
  on a missing sysfs node); default backlight 200→140 for long sideloads.
- **Memory:** ZRAM prefers zstd (guarded on kernel support, before disksize).
- **AmethystParts UI cleanup:** shorter Settings → System summaries (EN/DE),
  compact two-line Perf telemetry, per-app refresh picker disabled while its
  toggle is off.
- **Recovery metadata + device info:** header shows `AmethystOS <version>`
  with product model/device (Lineage fallback retained); Advanced menu gains
  **Show device info** (build/version/fingerprint, slot, verified-boot and
  vbmeta state). Recorded as `patches/0006-bootable-recovery.patch`.
- **Recovery ADB always on:** adbd now starts unconditionally in recovery
  with `ro.adb.secure.recovery=0` (set at init time) on user builds too —
  host tooling/agents get an `adb shell` (shell user) in recovery at any
  time instead of only during sideload. A root shell was attempted
  (adbd privilege-drop patch + sepolicy carve-outs) but adbd dies on the
  su transition under user policy — observed on hardware and parked; see
  the revert commit in the device tree. Tradeoff of the shipped state:
  anyone with USB access in recovery gets a shell (recovery already
  requires physical access).
- **AmethystParts additions:** Hardware page gains a battery cycle-count row
  and a Power section with Reboot to recovery / Reboot to bootloader.
- **OTA:** signed 0.6.3→0.6.4 delta (~20 MB) and a populated
  `docs/ota/amethyst.json` prepared locally (not yet published).

## 0.6.3 (2026-12-14)

Dolby Pregain spin fix (the 0.6.2 battery killer: 99.5% CPU in audioserver):

- Switched DAP from software `libswdap.so` to stock hardware path
  (`libhwdap.so` + `libshoebox.so`, spatializer → `libswspatializer.so`),
  matching HyperOS exactly; v1's stock A16 Codec2 service crashed on
  Android 17 (`SIGSEGV` tombstone) and was replaced by keeping the fork's
  A17 C2 service with only the stock DAP runtime (v2, verified live:
  Pregain thread 0.0% CPU, suspend delays ~10× better).
- Restored stock `adsp_sleep_monitor.conf` (vendor 1/1, odm 0/0).

## 0.6.2 (2026-12-13)

Hardware, recovery, power-HAL, and status-bar polish release:

- **Recovery real battery % & race-free sideload:**
  - Staged the 6 ADSP DLKMs in `vendor_boot` (`modules.load.recovery`), `pd-mapper.recovery` + QMI/`libjson` recovery libraries, and build-time `/vendor/firmware_mnt` mountpoint.
  - Mounted active `modem${ro.boot.slot_suffix}` read-only on `/firmware` (for `ueventd`) and `/vendor/firmware_mnt` (for `pd-mapper`), ran `vendor.pd_mapper` under `u:r:recovery:s0`, and unmounted cleanly on `init.svc.vendor.pd_mapper=stopped` so sideload never hits `EBUSY`.
  - Added `allow init vendor_sysfs_battery_supply:dir r_dir_perms;` to eliminate the 15s recovery boot wait stall.
- **Power HAL (`libperfmgr`) + WALT + `task_profiles.json`:**
  - Moved `init.target.power.rc` from `/vendor/etc/init/hw/` to `/vendor/etc/init/` so `vendor.powerhal.init=1` actually runs at boot.
  - Added `chown system system` / `chmod 0664` on the 6 WALT sysfs nodes (`adaptive_high_freq`, `down_rate_limit_us`) with `vendor_init` `setattr` permission and `hal_power_default` CPU sysfs access.
  - Added `/vendor/etc/task_profiles.json` for `SCHED_QOS_*`, `PreferIdleSet`, and `PreferHighCapSet`.
- **Flashlight QS tile & Fingerprint / UDFPS:**
  - Removed broken custom `TorchTileService` and added backgrounded `UserTileSpecRepository` migration to AOSP's native `flashlight` tile.
  - Made `UdfpsHandler::mLastHbmValue` atomic, restored Goodix perf shim props (`ro.vendor.extension_library`, `ro.vendor.perf-hal.ver=3.0` with `ro.vendor.perf.scroll_opt=0`), and added `hal_fingerprint.te` + `hal_sensors.te` rules.
- **Refresh-rate idle drop & Display/Telecomm overlays:**
  - Unpinned `min_refresh_rate=0.0f` across all performance profiles with a one-time boot migration from `0.6.0`.
  - Fixed `config_mainDisplayShape` for the 1220×2712 rounded screen and fixed `TelecommOverlayAmethyst` target (`com.android.server.telecom.resources` / `TelecomLibCustomization`).
- **Status-bar battery percentage inside circle icon:**
  - Always displays percentage inside the circle when enabled (including `100` at `0.32f` scale and while charging, with the green/amber ring indicating charging/power-save), and preserves mode `2` on redundant enable in `BatteryPercentageSwitchPreference`.

## 0.6.1 (2026-12-13)

Battery, thermals, battery-percentage-in-icon, and full AmethystOS branding:

- Softened `INTERACTION`, `LAUNCH`, and ADPF boosts in `powerhint.json`, restored Wi-Fi thermal mitigation (`gThermalMitigationEnable=1`), fixed `ro.product.device` zRAM swappiness (`160`), lowered SurfaceFlinger idle/touch timers (`600ms`/`400ms`), and fixed AOD brightness floor (`0.0`).
- Exposed **Settings → Battery → Battery percentage** (`config_battery_percentage_setting_available=true`) wired directly to `LineageSettings.System.STATUS_BAR_SHOW_BATTERY_PERCENT`, synced with **Settings → System → Status bar**, with font-scale-independent `CircleBatteryBody` sizing.
- **About phone** now shows **AmethystOS version** (`AmethystOS <ver> (LineageOS 24.0 base)`) while keeping `ro.lineage.*` intact for OTA & MindTheGapps survival.
- **Updater** shows AmethystOS version with the 3D faceted crystal emblem, custom faceted diamond AGSL background shader, and dynamic Material You `primary` Lottie animations; replaced remaining LineageOS teal icons (`Settings`, `Launcher3`, `Updater`, framework default app icon) and safely disabled `stats.lineageos.org`.

## 0.6.0 (2026-12-13)

- Unpacked all 6 `AmethystParts` sub-menus directly into **Settings → System**, unified **AmethystOS updates**, disabled diagnostics by default (`def_stats_collection=false`), and skipped the Lineage diagnostics page in Google SetupWizard (`wizard_script.xml`).

## 0.5.0 / 0.5.1 (2026-12-13)

- Applied Calm Amethyst Monet seed (`#6D3BD1`), rebranded AmethystOS Recovery & `fastbootd`, bundled 7 core Google Material You apps, and populated all 7 `default_wallpaper.png` density buckets so the AmethystOS default wallpaper wins over LineageOS build-time overlays.

## 0.4.0 (2026-12-13)

- Integrated MindTheGapps (`cinnamonbun` / Android 17) directly into the ROM build with A/B OTA survival.

## 0.3.1 (2026-12-13)

- Fixed `fstab.qcom` first-stage mount (`ext4` ordering) and hardware-verified clean boot on `amethyst`.

## 0.2.0 (2026-12-13)

Performance, battery, `AmethystParts`, display/privacy polish, and Desk Mode foundation:

- **Performance & battery (`amethystos/performance`):**
  - ADPF hint sessions (`debug.sf.enable_adpf_cpu_hint`, uclamp PID) and validated `GAME` / `LOW_POWER` / `EXPENSIVE_RENDERING` power hints.
  - ART `userfaultfd` GC, 8192 MB Dalvik heap profile, PSI-based LMKD tuning for 8/12 GB RAM + 6 GB ZRAM, and `speed` dexpreopt for core UI apps (`Aperture`, `Settings`, `SystemUI`, `TrebuchetQuickStep`).
  - Disabled `qcacld` RX wakelock, QCOM system daemon, SurfaceFlinger transaction tracing, and wallpaper zoom on shade pull-down; added 5 GHz/11d Wi-Fi enhancements.
  - Wired Xiaomi `mi_thermald` `sconfig` thermal profiles (`20` Battery, `0` Balanced, `9` Game/Performance, `12` Camera, `13` Dialer, `14` Video) with automatic per-app switching via `TaskStackListener` and enforcing Treble-clean SELinux policy.
- **`AmethystParts` (zero-fork Material 3 Expressive Settings extension):**
  - Battery / Balanced / Performance profiles with boot restore, Reset to Balanced, live CPU/GPU/battery-health/voltage telemetry, and Lineage Health 80% Charging Control link.
  - Live Per-App 60/120 Hz Refresh Rate service + searchable app picker, Pocket Mode (single-shot proximity guard), Anti-flicker (DC dimming) toggle, Private DNS quick-presets (Mullvad / Quad9 / Cloudflare), and opt-in USB data lock when locked.
  - Audio & effects dashboard with active output awareness (Speaker / USB-C / Bluetooth) and `AudioEffectsGuard` double-processing warning for Dolby Atmos + ViPER4Android FX.
  - Four Quick Settings tiles: Performance, Audio, Desk, and Camera.
- **Camera, Dialer, Desk & Branding:**
  - `ApertureOverlayAmethyst` 4K30/60 video config + `ro.camerax.extensions.enabled=true` alignment; `DialerOverlayAmethyst` regional `VOICE_CALL` recording.
  - External desktop windowing toggle, dimmed OLED Desk screen, and wired USB-C virtual desktop helper (`scripts/desk.sh`).
  - Calm Amethyst boot animation (`TARGET_BOOTANIMATION`), default wallpaper, 0.8× motion defaults, and `PRODUCT_BRAND := Redmi` fingerprint alignment.
- **Tooling & CI:**
  - GitHub Actions CI on both repos, `check-device-tree.sh`, `post-flash-check.sh`, `benchmark.sh`, `parse-camera2.py`, `install-apps.sh`, and curated FOSS app catalog (`apps/recommended-apps.json`).

## 0.1.0 (building)

First signed AmethystOS build for the Redmi Note 14 Pro+ 5G (`amethyst`).
Published as a pre-release; not hardware-tested yet. See [RELEASE-0.1.0.md](RELEASE-0.1.0.md).

- Base: LineageOS 24.0 / Android 17 (`CP2A`), user build.
- Kernel: prebuilt GKI 6.1 kit for HyperOS Global `OS3.0.307.0.WOPMIXM`.
- AmethystOS product identity and OTA endpoint.
- Aperture-only camera; MIUI Camera and its vendor trees are not built.
- Optional Dolby Atmos / DAX3.
- Optional ViPER4Android FX.
- Vanilla (no GApps).
- Signed with project release keys.

Known limitations:

- Targets Global 307 firmware; EEA support is planned.
- Per-sensor Aperture profiles are planned for 0.3.
- eSIM switcher and 60 Hz behavior need a device-specific pass.
