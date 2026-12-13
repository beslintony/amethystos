---
name: amethystos-branding-and-overlays
description: >-
  Maintain AmethystOS Calm Amethyst visual identity, RRO overlays, wallpapers, Updater
  UI/AGSL shader/Lottie assets, About phone version display, and Recovery rebranding. Use
  when modifying themes, icons, wallpapers, overlays, SetupWizard, Updater, or Settings UI.
---

# AmethystOS Branding & Overlays

## Calm Amethyst Palette

- Primary brand purple: `#6D3BD1` (high contrast 5.9:1 on light surfaces; use for icons, Lottie static fallback, Updater card, Monet seed)
- Accent lavender: `#9E7BFF` / `#B594F7`
- Soft highlight: `#C9A7FF` / `#E5D4FF`
- Dark surface ink: `#24173D`

## RRO Precedence & Common Gotchas

1. **Default wallpaper (`default_wallpaper.png`):**
   - `vendor/lineage/overlay/common` merges density-specific PNGs at build time via `PRODUCT_PACKAGE_OVERLAYS`, which beats a `drawable-nodpi`-only RRO at runtime.
   - `FrameworksOverlayAmethyst` MUST populate all 7 density buckets (`drawable-hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`, `nodpi`, `sw600dp-nodpi`, `sw720dp-nodpi`).
   - Note: `WallpaperManagerService` persists per-user wallpapers; changing `default_wallpaper` only affects fresh users/clean flashes.
2. **Framework bool overrides (`FrameworksOverlayAmethyst`):**
   - Static `/vendor/overlay` RRO (priority 100) unconditionally overrides build-time `PRODUCT_PACKAGE_OVERLAYS` values (e.g. `config_battery_percentage_setting_available=true`, `theming_defaults`).
3. **Platform-signed overlays:**
   - `LineagePlatformOverlayAmethyst` requires `certificate: "platform"` in `Android.bp`.
4. **Telecomm overlay (`TelecommOverlayAmethyst`):**
   - Must target `android:targetPackage="com.android.server.telecom.resources"` with `android:targetName="TelecomLibCustomization"` (matches `overlayable.xml`).
5. **SetupWizard skip (`SetupWizardOverlayAmethyst`):**
   - Google SetupWizard reads `res/raw/wizard_script.xml` (not `lineage_wizard_script.xml`) to skip the `lineage_settings` diagnostics step.
6. **Teal LineageOS icon overrides:**
   - `SettingsOverlayAmethyst`: `res/drawable/ic_launcher_{background,foreground}.xml`
   - `Launcher3OverlayAmethyst` (`com.android.launcher3`): `res/drawable/ic_launcher_background.xml`
   - `UpdaterOverlayAmethyst`: `res/drawable/ic_launcher_background.xml` + `lineage_mark_tight.xml` + `res/raw/sysupdater_{progress,error}.json`
   - `FrameworksOverlayAmethyst`: `res/drawable/sym_def_app_icon_background.xml`

## Upstream UI Patches (`amethystos/patches/`)

- **About phone** (`0002-packages-apps-Settings.patch`): `my_device_info.xml` + `LineageVersionDetailPreference{,Controller}` show **AmethystOS version** → `AmethystOS <ver> (LineageOS 24.0 base)` from `ro.amethystos.version`.
- **Updater** (`0003-packages-apps-Updater.patch`): `DeviceInfoUtils.displayVersion` drives the hero card & `NotificationHelper`, `UpdaterCard.kt` removes `ColorFilter.tint` (preserving 3D crystal facets) and renders a custom faceted diamond AGSL shader, and `LottieColorUtils.kt` dynamically tints `keyPath = arrayOf("**", "fill", "**")` to `MaterialTheme.colorScheme.primary`.
- **Recovery & `fastbootd`:** Re-apply Calm Amethyst PNGs & `screen_ui.cpp` colors after syncing `bootable/recovery` via `/home/bax/.t3/projects/redmi-5g/amethystos/scripts/rebrand-recovery.py`.
