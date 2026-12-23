#!/usr/bin/env python3
"""Generate AmethystOS recovery UI alpha-mask icons (8-bit L PNG).

Usage: gen-recovery-ui-assets.py <output-images-dir>
Icons are drawn at 4x supersampling on a 72*SS canvas and downsampled to
72x72 xxhdpi masks (white = ink, black = transparent) for minui
res_create_alpha_surface + gr_texticon tinting.
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

SS = 4
SIZE = 72
N = SIZE * SS


def canvas():
    im = Image.new("L", (N, N), 0)
    return im, ImageDraw.Draw(im)


def s(v):
    return int(round(v * SS))


def line(d, pts, w=6.5):
    pts = [(s(x), s(y)) for x, y in pts]
    d.line(pts, fill=255, width=s(w), joint="curve")
    r = w * SS / 2.0
    for x, y in pts:
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)


def circle(d, cx, cy, r, w=6.5):
    d.ellipse([s(cx - r), s(cy - r), s(cx + r), s(cy + r)], outline=255, width=s(w))


def arc(d, cx, cy, r, start, end, w=6.5):
    d.arc([s(cx - r), s(cy - r), s(cx + r), s(cy + r)], start, end, fill=255, width=s(w))


def rrect(d, x0, y0, x1, y1, radius, fill=False, w=6.5):
    box = [s(x0), s(y0), s(x1), s(y1)]
    if fill:
        d.rounded_rectangle(box, radius=s(radius), fill=255)
    else:
        d.rounded_rectangle(box, radius=s(radius), outline=255, width=s(w))


def poly(d, pts):
    d.polygon([(s(x), s(y)) for x, y in pts], fill=255)


def arrow_down(d, cx=36, top=16, bottom=46, half=13, w=6.5):
    line(d, [(cx, top), (cx, bottom - 4)], w)
    line(d, [(cx - half, bottom - half - 2), (cx, bottom - 2), (cx + half, bottom - half - 2)], w)


def arrow_up(d, cx=36, top=16, bottom=46, half=13, w=6.5):
    line(d, [(cx, bottom), (cx, top + 4)], w)
    line(d, [(cx - half, top + half + 2), (cx, top + 2), (cx + half, top + half + 2)], w)


def tray(d, x0=16, x1=56, y=48, h=8):
    line(d, [(x0, y), (x0, y + h), (x1, y + h), (x1, y)], 6)


ICONS = {}


def add(name):
    def deco(fn):
        ICONS[name] = fn
        return fn
    return deco


@add("am_ic_back")
def _(d):
    line(d, [(44, 16), (24, 36), (44, 56)], 7)


@add("am_ic_chevron")
def _(d):
    line(d, [(28, 16), (48, 36), (28, 56)], 7)


@add("am_ic_up")
def _(d):
    line(d, [(16, 44), (36, 24), (56, 44)], 7)


@add("am_ic_reboot")
def _(d):
    arc(d, 36, 38, 20, -60, 240, 6.5)
    line(d, [(36, 12), (36, 34)], 6.5)
    poly(d, [(36, 30), (28, 40), (44, 40)])
    # arrow head at arc end
    poly(d, [(53, 20), (47, 35), (62, 31)])


@add("am_ic_power")
def _(d):
    arc(d, 36, 38, 20, -55, 235, 6.5)
    line(d, [(36, 10), (36, 36)], 7)


@add("am_ic_install")
def _(d):
    arrow_down(d, 36, 12, 44, 13, 6.5)
    tray(d, 16, 56, 50, 8)


@add("am_ic_backup")
def _(d):
    arrow_up(d, 36, 14, 42, 12, 6.5)
    tray(d, 16, 56, 50, 8)


@add("am_ic_restore")
def _(d):
    arrow_down(d, 36, 12, 42, 12, 6.5)
    tray(d, 16, 56, 50, 8)


@add("am_ic_wipe")
def _(d):
    line(d, [(16, 22), (56, 22)], 6.5)
    line(d, [(29, 15), (43, 15)], 6.5)
    rrect(d, 21, 28, 51, 60, 5, w=6)
    line(d, [(31, 36), (31, 52)], 5)
    line(d, [(41, 36), (41, 52)], 5)


@add("am_ic_delete")
def _(d):
    line(d, [(16, 22), (56, 22)], 6.5)
    line(d, [(29, 15), (43, 15)], 6.5)
    rrect(d, 21, 28, 51, 60, 5, w=6)
    line(d, [(31, 36), (41, 52)], 5)
    line(d, [(41, 36), (31, 52)], 5)


@add("am_ic_advanced")
def _(d):
    for y, cx in ((20, 28, ), (36, 46), (52, 24)):
        line(d, [(14, y), (58, y)], 5)
        d.ellipse([s(cx - 6), s(y - 6), s(cx + 6), s(y + 6)], fill=255)


@add("am_ic_fastboot")
def _(d):
    poly(d, [(40, 10), (20, 40), (35, 40), (31, 62), (53, 30), (38, 30)])


@add("am_ic_mount")
def _(d):
    rrect(d, 14, 24, 58, 56, 7, w=6)
    line(d, [(14, 36), (58, 36)], 5)
    line(d, [(28, 24), (28, 18)], 5)
    line(d, [(44, 24), (44, 18)], 5)
    d.ellipse([s(22), s(43), s(30), s(51)], fill=255)


@add("am_ic_log")
def _(d):
    rrect(d, 16, 12, 56, 60, 6, w=6)
    for y in (26, 36, 46):
        line(d, [(26, y), (46, y)], 4.5)


@add("am_ic_folder")
def _(d):
    poly(d, [(12, 24), (30, 24), (36, 31), (60, 31), (60, 57), (12, 57)])
    poly(d, [(16, 28), (58, 35), (58, 57), (16, 57)])


@add("am_ic_file")
def _(d):
    poly(d, [(20, 12), (44, 12), (54, 24), (54, 60), (20, 60)])
    line(d, [(44, 12), (44, 24), (54, 24)], 5)
    for y in (36, 45):
        line(d, [(29, y), (45, y)], 4.5)


@add("am_ic_info")
def _(d):
    circle(d, 36, 36, 24, 6.5)
    line(d, [(36, 32), (36, 49)], 6)
    d.ellipse([s(32), s(20), s(40), s(28)], fill=255)


@add("am_ic_slot")
def _(d):
    rrect(d, 12, 20, 34, 52, 5, w=6)
    rrect(d, 38, 20, 60, 52, 5, w=6)
    line(d, [(19, 36), (27, 36)], 4.5)
    line(d, [(45, 36), (53, 36)], 4.5)
    line(d, [(46, 30), (50, 36), (46, 42)], 4)


@add("am_ic_save")
def _(d):
    arrow_down(d, 36, 12, 42, 11, 6.5)
    tray(d, 14, 58, 48, 10)


@add("am_ic_rescue")
def _(d):
    circle(d, 36, 36, 23, 6.5)
    circle(d, 36, 36, 10, 5)
    for a in (45, 135, 225, 315):
        r = math.radians(a)
        line(d, [(36 + 11 * math.cos(r), 36 + 11 * math.sin(r)),
                 (36 + 22 * math.cos(r), 36 + 22 * math.sin(r))], 4.5)


@add("am_ic_test")
def _(d):
    circle(d, 36, 36, 24, 6.5)
    poly(d, [(30, 23), (50, 36), (30, 49)])


@add("am_ic_checkbox")
def _(d):
    rrect(d, 14, 14, 58, 58, 9, w=6.5)


@add("am_ic_checkbox_on")
def _(d):
    rrect(d, 14, 14, 58, 58, 9, fill=True)
    # Knock the check mark out of the filled box so it shows the background.
    pts = [(s(x), s(y)) for x, y in [(23, 37), (32, 46), (50, 26)]]
    d.line(pts, fill=0, width=s(7), joint="curve")
    r = 7 * SS / 2.0
    for x, y in pts:
        d.ellipse([x - r, y - r, x + r, y + r], fill=0)


@add("am_ic_storage")
def _(d):
    rrect(d, 14, 15, 58, 34, 6, w=6)
    rrect(d, 14, 38, 58, 57, 6, w=6)
    d.ellipse([s(22), s(21), s(28), s(27)], fill=255)
    d.ellipse([s(22), s(44), s(28), s(50)], fill=255)


@add("am_ic_link")
def _(d):
    rrect(d, 10, 27, 42, 45, 9, w=5.5)
    rrect(d, 30, 27, 62, 45, 9, w=5.5)


@add("am_ic_warning")
def _(d):
    poly(d, [(36, 12), (62, 56), (10, 56)])
    line(d, [(36, 28), (36, 43)], 6.5)
    d.ellipse([s(32.5), s(47), s(39.5), s(53)], fill=255)


@add("am_ic_success")
def _(d):
    circle(d, 36, 36, 24, 6.5)
    line(d, [(24, 37), (33, 46), (49, 27)], 7)


@add("am_ic_error")
def _(d):
    circle(d, 36, 36, 24, 6.5)
    line(d, [(27, 27), (45, 45)], 7)
    line(d, [(45, 27), (27, 45)], 7)


@add("am_ic_slider")
def _(d):
    # Slide-to-confirm moves right, so the double chevron must point right.
    line(d, [(22, 20), (38, 36), (22, 52)], 6.5)
    line(d, [(40, 20), (56, 36), (40, 52)], 6.5)


# Modern UI font atlases and brand mark (generated only on the host).
FONT_SPECS = [
    # name, cell_w, cell_h, source_px, regular/bold TTF files
    # Noto Sans is proportional and much easier to read than the old monospace
    # atlases. Wider cells keep every glyph inside its minui character cell.
    ("am_font_body", 44, 68, 40, "NotoSans-Regular.ttf", "NotoSans-Bold.ttf"),
    ("am_font_menu", 44, 76, 42, "NotoSans-Regular.ttf", "NotoSans-Bold.ttf"),
    ("am_font_title", 68, 112, 64, "NotoSans-Regular.ttf", "NotoSans-Bold.ttf"),
]


def gen_font_atlas(out, name, cell_w, cell_h, px_size, ttf_dir, regular_file, bold_file):
    image = Image.new("L", (cell_w * 96, cell_h * 2), 0)
    draw = ImageDraw.Draw(image)
    for row, ttf_file in enumerate((regular_file, bold_file)):
        font = ImageFont.truetype(os.path.join(ttf_dir, ttf_file), px_size)
        ascent, descent = font.getmetrics()
        # Fixed baseline per row so every glyph sits on the same line.
        baseline = row * cell_h + (cell_h + ascent - descent) // 2
        for idx in range(96):
            ch = chr(0x20 + idx)
            cell_x = idx * cell_w
            if ch == " ":
                continue
            # Center each glyph independently; a monospace "M" advance would
            # clip wide proportional glyphs into neighbouring cells.
            advance = font.getlength(ch)
            pen_x = (cell_w - advance) / 2.0
            draw.text((cell_x + pen_x, baseline), ch, font=font, fill=255, anchor="ls")
            # Validate each glyph stays inside its cell.
            bx = draw.textbbox((cell_x + pen_x, baseline), ch, font=font, anchor="ls")
            if bx[0] < cell_x or bx[2] > cell_x + cell_w or bx[1] < row * cell_h or bx[3] > (row + 1) * cell_h:
                raise RuntimeError(
                    f"{name}: glyph {ch!r} bbox {bx} exceeds cell {idx} row {row}")
    # Assert no ink touches a cell boundary.
    pix = image.load()
    for row in range(2):
        for idx in range(96):
            x0, y0 = idx * cell_w, row * cell_h
            for x in (x0, x0 + cell_w - 1):
                for y in range(y0, y0 + cell_h):
                    if pix[x, y] != 0:
                        raise RuntimeError(f"{name}: ink touches horizontal cell boundary")
            for y in (y0, y0 + cell_h - 1):
                for x in range(x0, x0 + cell_w):
                    if pix[x, y] != 0:
                        raise RuntimeError(f"{name}: ink touches vertical cell boundary")
    assert image.mode == "L"
    image.save(os.path.join(out, name + ".png"), optimize=True)

def gen_brand_mark(out):
    # 128x128 one-channel alpha mask: faceted Amethyst diamond.
    size = 128
    image = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(image)
    cx, cy = size // 2, size // 2
    for dy in range(-52, 53):
        half = 52 - abs(dy)
        if half <= 0:
            continue
        draw.line([(cx - half, cy + dy), (cx + half, cy + dy)], fill=255)
    # Facet cutout lines remain dark seam visual via alpha gaps (still one mask).
    for dy in range(-44, 45):
        half = 44 - abs(dy)
        if half <= 0:
            continue
        draw.line([(cx, cy + dy), (cx + half // 2, cy + dy)], fill=180)
    image.save(os.path.join(out, "am_brand_mark.png"), optimize=True)


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 1
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, fn in sorted(ICONS.items()):
        im, d = canvas()
        fn(d)
        small = im.resize((SIZE, SIZE), Image.LANCZOS)
        # Threshold faint antialias noise only from the outer edge? keep grayscale.
        small = small.point(lambda v: 0 if v < 8 else v)
        assert small.mode == "L" and small.size == (SIZE, SIZE)
        small.save(os.path.join(out, name + ".png"), optimize=True)
    ttf_dir = os.environ.get(
        "RECOVERY_UI_FONT_DIR",
        "/usr/share/fonts/truetype/noto",
    )
    for spec in FONT_SPECS:
        gen_font_atlas(out, spec[0], spec[1], spec[2], spec[3], ttf_dir, spec[4], spec[5])
    gen_brand_mark(out)
    print(f"generated {len(ICONS)} icons, {len(FONT_SPECS)} font atlases and brand mark in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
