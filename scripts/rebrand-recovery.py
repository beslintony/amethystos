#!/usr/bin/env python3
"""Rebrand bootable/recovery for AmethystOS (Calm Amethyst Recovery & fastbootd).

Generates 8-bit non-interlaced RGB PNGs for logo_image.png, logo_image_switch.png,
and fastbootd.png at all 5 recovery densities (mdpi..xxxhdpi) and tunes
ScreenRecoveryUI::SetColor() in screen_ui.cpp to the Calm Amethyst palette.
"""

import argparse
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

# Compact header lockup (half the upstream canvas height): frees ~240px
# at xxhdpi for menu rows while keeping the punch-hole-safe margin.
DENSITIES = {
    "res-mdpi": (256, 80),
    "res-hdpi": (384, 120),
    "res-xhdpi": (512, 160),
    "res-xxhdpi": (768, 240),
    "res-xxxhdpi": (1024, 320),
}

FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/ubuntu/Ubuntu-B.ttf",
]


def load_font(size: int):
    for p in FONT_CANDIDATES:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def render_logo(width: int, height: int, fastbootd: bool) -> Image.Image:
    # Render at 2x and downsample with LANCZOS for crisp anti-aliased edges on pure OLED black.
    W, H = width * 2, height * 2
    img = Image.new("RGB", (W, H), (0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Crystal geometry centered horizontally in upper 62% of the canvas
    cx = W // 2
    top_y = int(H * 0.12)
    mid_y = int(H * 0.36)
    bot_y = int(H * 0.66)
    half_w = int(H * 0.24)

    if fastbootd:
        c_top_l = (255, 224, 178)   # light amber
        c_top_r = (255, 184, 107)   # warm amber
        c_bot_l = (230, 126, 34)    # deep amber
        c_bot_r = (196, 92, 16)     # shadow amber
        c_title = (255, 214, 153)
        c_sub = (255, 184, 107)
        subtitle = "FASTBOOTD"
    else:
        c_top_l = (224, 200, 255)   # bright amethyst highlight
        c_top_r = (181, 140, 255)   # soft violet
        c_bot_l = (126, 76, 224)    # mid amethyst
        c_bot_r = (86, 42, 178)     # deep amethyst
        c_title = (236, 232, 248)
        c_sub = (201, 167, 255)
        subtitle = "RECOVERY"

    top = (cx, top_y)
    left = (cx - half_w, mid_y)
    right = (cx + half_w, mid_y)
    center = (cx, mid_y)
    bottom = (cx, bot_y)

    # Four faceted crystal triangles
    draw.polygon([top, left, center], fill=c_top_l)
    draw.polygon([top, center, right], fill=c_top_r)
    draw.polygon([left, bottom, center], fill=c_bot_l)
    draw.polygon([center, bottom, right], fill=c_bot_r)

    # Subtle inner highlight ridge
    ridge_w = max(2, W // 320)
    draw.line([top, bottom], fill=(255, 255, 255), width=ridge_w)
    draw.line([left, right], fill=(255, 255, 255), width=ridge_w)

    # Wordmark below crystal
    title_font = load_font(max(16, int(H * 0.115)))
    sub_font = load_font(max(12, int(H * 0.062)))

    title = "AmethystOS"
    tb = draw.textbbox((0, 0), title, font=title_font)
    tw = tb[2] - tb[0]
    ty = int(H * 0.72)
    draw.text((cx - tw // 2, ty), title, fill=c_title, font=title_font)

    sb = draw.textbbox((0, 0), subtitle, font=sub_font)
    sw = sb[2] - sb[0]
    sy = int(H * 0.86)
    draw.text((cx - sw // 2, sy), subtitle, fill=c_sub, font=sub_font)

    return img.resize((width, height), Image.Resampling.LANCZOS)


def patch_screen_ui(recovery_dir: Path) -> None:
    src = recovery_dir / "recovery_ui" / "screen_ui.cpp"
    text = src.read_text(encoding="utf-8")

    replacements = [
        # Calm Amethyst palette: dark #6D3BD1, light #C9A7FF, active #8F6BE0
        ("gr_color(0xf8, 0x90, 0xff, 255);", "gr_color(0xc9, 0xa7, 0xff, 255);"),
        ("gr_color(0x7c * 0.20, 0x4d * 0.20, 0xff * 0.20, 255);", "gr_color(0x6d * 0.20, 0x3b * 0.20, 0xd1 * 0.20, 255);"),
        ("gr_color(0x7c, 0x4d, 0xff, 255);", "gr_color(0x6d, 0x3b, 0xd1, 255);"),
        ("gr_color(0, 156, 100, 255);", "gr_color(0x8f, 0x6b, 0xe0, 255);"),
    ]
    changed = 0
    for old, new in replacements:
        if old in text:
            text = text.replace(old, new)
            changed += 1
    src.write_text(text, encoding="utf-8")
    print(f"Patched {src} ({changed} color groups updated)")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--recovery-dir", default="/home/bax/android/amethyst/lineage-24.0/bootable/recovery")
    args = parser.parse_args()
    rec = Path(args.recovery_dir)

    for res_dir, (w, h) in DENSITIES.items():
        img_dir = rec / res_dir / "images"
        if not img_dir.is_dir():
            continue
        rec_logo = render_logo(w, h, fastbootd=False)
        fb_logo = render_logo(w, h, fastbootd=True)
        for name in ("logo_image.png", "logo_image_switch.png"):
            rec_logo.save(img_dir / name, format="PNG", optimize=True)
        fb_logo.save(img_dir / "fastbootd.png", format="PNG", optimize=True)
        print(f"Wrote {res_dir} ({w}x{h}): logo_image, logo_image_switch, fastbootd")

    patch_screen_ui(rec)
    # Regenerate the modern recovery UI icons and proportional Noto Sans font
    # atlases (replaces the old RobotoMono bitmap look).
    subprocess.run([
        sys.executable,
        str(Path(__file__).with_name("gen-recovery-ui-assets.py")),
        str(rec / "res-xxhdpi" / "images"),
    ], check=True)


if __name__ == "__main__":
    main()
