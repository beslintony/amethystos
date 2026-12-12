# Branding assets

`make-assets.sh` renders a 1220×2712 wallpaper and a static `bootanimation.zip`
with ImageMagick 7. It is intentionally separate from the build so the first
ROM build does not depend on asset generation.

```bash
./branding/make-assets.sh
```

## Wiring it into the ROM (after the first boot)

The device tree already builds LineageOS's boot animation. To use the generated
one, add to `device/xiaomi/amethyst/BoardConfig.mk`:

```make
SOONG_CONFIG_NAMESPACES += lineage_bootanimation
SOONG_CONFIG_lineage_bootanimation := prebuilt_file
SOONG_CONFIG_lineage_bootanimation_prebuilt_file := vendor/amethyst/bootanimation/bootanimation.zip
```

and copy the asset into the source tree before building:

```bash
mkdir -p "$SRC/vendor/amethyst/bootanimation"
cp branding/out/bootanimation.zip "$SRC/vendor/amethyst/bootanimation/"
```

A default wallpaper overlay is a larger change; keep the wallpaper as a
downloadable extra until the framework overlay is tested on-device.

Do not commit generated binaries. The generator is the source of truth; the
ROM release notes should record the asset hash if it is bundled.
