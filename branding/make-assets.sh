#!/usr/bin/env bash
# Generate AmethystOS Calm Amethyst branding assets (wallpaper + 3D crystal OLED boot animation).
#
# Output (gitignored):
#   branding/out/wallpaper.png       (clean, text-free crystalline home wallpaper)
#   branding/out/bootanimation.zip   (3D amethyst crystal OLED fade-in + breathing glow loop)
#   branding/out/boot-preview.png    (full-resolution boot frame preview)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/out"
CRYSTAL_SRC="$ROOT/boot-crystal-source.jpg"
W=1220
H=2712

command -v magick >/dev/null || { echo "ImageMagick 7 (magick) is required" >&2; exit 1; }
[[ -f "$CRYSTAL_SRC" ]] || { echo "Missing $CRYSTAL_SRC" >&2; exit 1; }

mkdir -p "$OUT/part0" "$OUT/part1"
rm -f "$OUT/part0"/* "$OUT/part1"/* "$OUT/wallpaper.png" "$OUT/bootanimation.zip" "$OUT/boot-preview.png"

# 1. Text-free Calm Amethyst crystalline wallpaper (1220x2712)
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

# 2. 3D Translucent Amethyst Crystal OLED Boot Animation (1220x2712, pure #000000 OLED black)
# Center the 3D crystal slightly above vertical center and add a minimalist tracked wordmark below.
magick -size "${W}x${H}" xc:"#000000" \
    \( "$CRYSTAL_SRC" -resize 920x1636 -level 2%,100% \) -gravity center -geometry +0-120 -compose screen -composite \
    -fill "#D7CCF0" -font DejaVu-Sans -pointsize 36 -kerning 12 -gravity south \
    -annotate +0+340 "AMETHYST OS" \
    -strip "$OUT/boot-preview.png"

# part0: 12-frame ease-out fade-in (plays once on boot)
for i in $(seq 0 11); do
    factor=$(awk -v i="$i" 'BEGIN { t=(i+1)/12.0; printf "%.4f", 1.0 - (1.0-t)*(1.0-t) }')
    frame=$(printf '%03d.jpg' "$i")
    magick "$OUT/boot-preview.png" -evaluate multiply "$factor" -quality 92 -strip "$OUT/part0/$frame"
done

# part1: 24-frame seamless sinusoidal breathing glow (loops smoothly until boot completes)
for i in $(seq 0 23); do
    bright=$(awk -v i="$i" 'BEGIN { pi=3.14159265; b=100.0 + 10.0*sin(2.0*pi*i/24.0); printf "%.2f", b }')
    sat=$(awk -v i="$i" 'BEGIN { pi=3.14159265; s=100.0 + 6.0*sin(2.0*pi*i/24.0); printf "%.2f", s }')
    frame=$(printf '%03d.jpg' "$i")
    magick "$OUT/boot-preview.png" -modulate "${bright},${sat},100" -quality 92 -strip "$OUT/part1/$frame"
done

printf '%s %s 30\np 1 0 part0\nc 0 0 part1\n' "$W" "$H" > "$OUT/desc.txt"
(cd "$OUT" && zip -q -0 bootanimation.zip desc.txt part0/*.jpg part1/*.jpg)

# 3. Calm Amethyst 1600x500 Release Banner (for README & GitHub Releases)
magick -size 1600x500 xc:"#0E0B14" \
    \( -size 1600x500 "radial-gradient:#3B1E6D-#0E0B14" \) -compose screen -composite \
    \( "$CRYSTAL_SRC" -resize 360x640 -level 2%,100% \) -gravity west -geometry +130+0 -compose screen -composite \
    -fill "#FBF7FF" -font DejaVu-Sans-Bold -pointsize 84 -gravity west -annotate +520-45 "AmethystOS" \
    -fill "#C9A7FF" -font DejaVu-Sans -pointsize 28 -kerning 3 -gravity west -annotate +524+30 "CALM AMETHYST  ·  LINEAGEOS 24  ·  ANDROID 17" \
    -fill "#958AA5" -font DejaVu-Sans -pointsize 22 -gravity west -annotate +524+88 "Redmi Note 14 Pro+ 5G (amethyst)  ·  Aperture  ·  Dolby  ·  ViPER  ·  Desk" \
    -strip "$OUT/release-banner.png"

ls -lh "$OUT/wallpaper.png" "$OUT/boot-preview.png" "$OUT/bootanimation.zip" "$OUT/release-banner.png"
