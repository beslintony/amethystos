# Changelog

## 0.2.0 (staged on `amethystos/parts`)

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
