#!/usr/bin/env bash
# Generate AmethystOS Calm Amethyst branding assets (wallpaper + boot animation).
#
# Output (gitignored):
#   branding/out/wallpaper.png       (clean, text-free crystalline home wallpaper)
#   branding/out/bootanimation.zip   (fast 12-frame OLED fade-in + static hold)
#   branding/out/boot-preview.png    (final boot frame preview)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/out"
W=1220
H=2712

command -v magick >/dev/null || { echo "ImageMagick 7 (magick) is required" >&2; exit 1; }
mkdir -p "$OUT/part0" "$OUT/part1"
rm -f "$OUT/part0"/*.png "$OUT/part1"/*.png "$OUT/wallpaper.png" "$OUT/bootanimation.zip" "$OUT/boot-preview.png"

# 1. Text-free Calm Amethyst crystalline wallpaper (1220x2712)
# Deep obsidian-violet base (#121016) with soft amethyst light refraction (#6D3BD1 / #C9A7FF)
# and a subtle warm amber highlight (#FFB86B) so Material You extracts the exact brand palette.
magick -size "${W}x${H}" xc:"#121016" \
    \( -size "${W}x${H}" "radial-gradient:#3B1E6D-#121016" -modulate 100,115,100 \) -compose screen -composite \
    \( -size "${W}x${H}" xc:none \
        -fill "rgba(109,59,209,0.28)" -draw "polygon -120,1750 760,920 1340,1480 620,2520" \
        -fill "rgba(154,107,255,0.22)" -draw "polygon 380,620 1320,1080 940,1980 120,1360" \
        -fill "rgba(201,167,255,0.16)" -draw "polygon 610,740 1060,1260 610,1790 160,1260" \
        -fill "rgba(255,184,107,0.09)" -draw "polygon 610,740 1060,1260 740,1260" \
        -blur 0x45 \) -compose over -composite \
    \( -size "${W}x${H}" xc:none \
        -fill "rgba(109,59,209,0.14)" -stroke "rgba(201,167,255,0.22)" -strokewidth 2 \
        -draw "polygon 610,820 960,1260 610,1700 260,1260" \
        -fill "rgba(201,167,255,0.10)" -stroke none \
        -draw "polygon 610,820 960,1260 610,1260" \
        -fill "rgba(42,18,80,0.24)" -stroke none \
        -draw "polygon 610,1260 610,1700 260,1260" \) -compose over -composite \
    -strip "$OUT/wallpaper.png"

# 2. OLED Boot Animation (pure #0E0B14 background, faceted gem + wordmark, 12-frame fade-in)
magick -size "${W}x${H}" xc:"#0E0B14" \
    \( -size "${W}x${H}" xc:none \
        -fill "rgba(109,59,209,0.24)" -draw "circle 610,1150 610,860" \
        -blur 0x90 \) -compose screen -composite \
    -fill "#6D3BD1" -stroke "#C9A7FF" -strokewidth 3 \
    -draw "polygon 610,940 790,1140 610,1360 430,1140" \
    -fill "#9A6BFF" -stroke none \
    -draw "polygon 610,940 610,1360 430,1140" \
    -fill "#C9A7FF" -stroke none \
    -draw "polygon 610,940 790,1140 610,1140" \
    -fill "#EDE5F5" -stroke none \
    -draw "polygon 610,940 700,1140 610,1095" \
    -fill "#FBF7FF" -stroke none -font DejaVu-Sans -pointsize 88 -gravity center \
    -annotate +0+270 "AmethystOS" \
    -fill "#958AA5" -font DejaVu-Sans -pointsize 30 -gravity center \
    -annotate +0+345 "amethyst" \
    -strip "$OUT/boot-preview.png"

# Generate 12 smooth fade-in frames (part0) + 1 final hold frame (part1)
for i in $(seq 0 11); do
    pct=$(( (i + 1) * 100 / 12 ))
    frame=$(printf '%03d.png' "$i")
    magick "$OUT/boot-preview.png" -evaluate multiply "$(awk "BEGIN {printf \"%.4f\", $pct/100}")" \
        -strip "$OUT/part0/$frame"
done
cp "$OUT/boot-preview.png" "$OUT/part1/000.png"

printf '%s %s 30\np 1 0 part0\nc 0 0 part1\n' "$W" "$H" > "$OUT/desc.txt"
(cd "$OUT" && zip -q -0 bootanimation.zip desc.txt part0/*.png part1/*.png)

ls -lh "$OUT/wallpaper.png" "$OUT/boot-preview.png" "$OUT/bootanimation.zip"
