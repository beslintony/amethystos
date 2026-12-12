#!/usr/bin/env bash
# Generate AmethystOS branding assets (boot animation + wallpaper).
#
# Output (gitignored):
#   branding/out/bootanimation.zip
#   branding/out/wallpaper.png
#
# The bootanimation.zip is a single static frame at the device resolution
# (1220x2712). It is intentionally small so boot time is not affected.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/out"
W=1220
H=2712
BG1="#2a1747"
BG2="#0e0b14"
ACCENT="#b98cff"
ACCENT2="#e7d6ff"
TEXT="#ece7f5"

command -v magick >/dev/null || { echo "ImageMagick 7 (magick) is required" >&2; exit 1; }
mkdir -p "$OUT/part0"
rm -f "$OUT/part0"/*.png "$OUT/wallpaper.png" "$OUT/bootanimation.zip"

# Background + gem + wordmark.
magick -size "${W}x${H}" "radial-gradient:${BG1}-${BG2}" \
    -fill "$ACCENT" -stroke "$ACCENT2" -strokewidth 2 \
    -draw "polygon 610,930 800,1120 610,1330 420,1120" \
    -fill "#8b5cf6" -stroke none \
    -draw "polygon 610,930 610,1330 420,1120" \
    -fill "#d8b4fe" -stroke none \
    -draw "polygon 610,930 800,1120 610,1120" \
    -fill "$TEXT" -stroke none -font DejaVu-Sans -pointsize 96 -gravity center \
    -annotate +0+340 "AmethystOS" \
    -fill "#a79bbd" -font DejaVu-Sans -pointsize 34 \
    -annotate +0+430 "Android 17  ·  amethyst" \
    "$OUT/wallpaper.png"

cp "$OUT/wallpaper.png" "$OUT/part0/000.png"
printf '%s %s 60\nc 1 0 part0\n' "$W" "$H" > "$OUT/desc.txt"

(cd "$OUT" && zip -q -0 bootanimation.zip desc.txt part0/000.png)
ls -lh "$OUT/wallpaper.png" "$OUT/bootanimation.zip"
