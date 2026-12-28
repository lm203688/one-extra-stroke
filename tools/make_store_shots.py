#!/usr/bin/env python3
"""Compose App Store frames for Compile Errors: One Extra Stroke (M2).

Usage:
    make_store_shots.py            # uses shots_tall/ and shots_wide/ next to the project
Outputs into store/:
    iphone-01..08.png   1320x2868  (iPhone 6.9")
    ipad-01..06.png     2064x2752  (iPad 13")

Raw captures: shots_tall/ (720x1560, 19.5:9) and shots_wide/ (1024x1366, 4:3).
Palette: ink brown, fired clay, ember orange, cream, pale-green sigil.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = "/usr/share/fonts/truetype/lato"
F_BLACK = os.path.join(FONT_DIR, "Lato-Black.ttf")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_SEMI = os.path.join(FONT_DIR, "Lato-Semibold.ttf")
F_SEMIBOLD = F_SEMI

BG_TOP = (12, 9, 7)
BG_MID = (31, 22, 15)
BG_BOT = (14, 10, 8)
CREAM = (240, 226, 200)
EMBER = (224, 137, 58)
SIGIL = (127, 176, 138)
MUTED = (168, 146, 120)
CLAY = (201, 151, 95)

# (raw shot, kicker, headline, accent)
SHOTS_IPHONE = [
    ("01_title.png", "COMPILE ERRORS · VOLUME II", "ONE EXTRA\nSTROKE.", EMBER),
    ("02_tablet_01.png", "A CLAY-TABLET PUZZLE", "ONE WEDGE\nIS WRONG.", EMBER),
    ("03_hint.png", "HINT GLOWS A SIGN", "FIND THE SIGN,\nNOT THE STROKE.", EMBER),
    ("04_tablet_true.png", "TAP · REPAIR · SEAL", "THE TABLET\nIS TRUE.", SIGIL),
    ("08_chapters.png", "SIX CHAPTERS", "SIXTY\nTABLETS.", EMBER),
    ("09_daily.png", "A FRESH SEEDED TABLET", "ONE MORE,\nEVERY DAY.", EMBER),
    ("11_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS. NO IAP.", SIGIL),
    ("10_daily_true.png", "NO TIMER · NO FAIL", "JUST ONE\nSTROKE.", SIGIL),
]
SHOTS_IPAD = [
    ("01_title.png", "COMPILE ERRORS · VOLUME II", "ONE EXTRA\nSTROKE.", EMBER),
    ("08_chapters.png", "SIX CHAPTERS", "SIXTY\nTABLETS.", EMBER),
    ("04_tablet_true.png", "TAP · REPAIR · SEAL", "THE TABLET\nIS TRUE.", SIGIL),
    ("09_daily.png", "A FRESH SEEDED TABLET", "ONE MORE,\nEVERY DAY.", EMBER),
    ("02_tablet_01.png", "A CLAY-TABLET PUZZLE", "ONE WEDGE\nIS WRONG.", EMBER),
    ("11_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS. NO IAP.", SIGIL),
]
FOOTER = "PREMIUM  ·  OFFLINE  ·  NO ADS  ·  NO IAP"


def font(path, size):
    return ImageFont.truetype(path, size)


def vertical_gradient(w, h, top, mid, bottom):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def add_glow(img, cx, cy, rx, ry, color, strength):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (int(255 * strength),))
    ov = ov.filter(ImageFilter.GaussianBlur(max(rx, ry) * 0.45))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def draw_spaced(draw, text, cx, y, fnt, fill, spacing):
    """Centre a line of text with extra letter spacing (kicker style)."""
    widths = [draw.textlength(ch, font=fnt) for ch in text]
    total = sum(widths) + spacing * max(0, len(text) - 1)
    x = cx - total / 2.0
    for ch, wch in zip(text, widths):
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += wch + spacing


def draw_centered_block(draw, text, cx, y, fnt, fill, line_gap):
    """Draw a multi-line headline centred on cx; returns the y below the block."""
    for line in text.split("\n"):
        w = draw.textlength(line, font=fnt)
        draw.text((cx - w / 2.0, y), line, font=fnt, fill=fill)
        y += fnt.size + line_gap
    return y


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


def compose(raw_path, kicker, head, accent, out_size, layout):
    W, H = out_size
    base = vertical_gradient(W, H, BG_TOP, BG_MID, BG_BOT)
    base = add_glow(base, W * 0.18, H * 0.08, W * 0.34, W * 0.30, EMBER, 0.10)
    base = add_glow(base, W * 0.86, H * 0.72, W * 0.38, W * 0.34, CLAY, 0.10)
    draw = ImageDraw.Draw(base)

    fk = font(F_BOLD, layout["kicker"])
    fh = font(F_BLACK, layout["head"])
    ff = font(F_SEMIBOLD, layout["footer"])

    draw_spaced(draw, kicker, W / 2.0, layout["kicker_y"], fk, accent + (235,), layout["kicker_sp"])
    # short rule under the kicker
    ry = layout["kicker_y"] + layout["kicker"] + layout["rule_gap"]
    draw.line([(W / 2.0 - layout["rule"], ry), (W / 2.0 + layout["rule"], ry)], fill=(240, 226, 200, 60), width=3)

    end_y = draw_centered_block(draw, head, W / 2.0, layout["head_y"], fh, CREAM, layout["line_gap"])

    # framed screenshot with a soft shadow
    shot = Image.open(raw_path).convert("RGB")
    sw = layout["shot_w"]
    sh = int(round(sw * shot.size[1] / shot.size[0]))
    shot = shot.resize((sw, sh), Image.LANCZOS)
    sx = (W - sw) // 2
    sy = max(end_y + layout["shot_gap"], layout["shot_min_y"])

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([sx + 10, sy + 26, sx + sw + 10, sy + sh + 26], radius=layout["radius"], fill=(0, 0, 0, 190))
    shadow = shadow.filter(ImageFilter.GaussianBlur(34))
    base = Image.alpha_composite(base.convert("RGBA"), shadow).convert("RGB")

    mask = rounded_mask((sw, sh), layout["radius"])
    base.paste(shot, (sx, sy), mask)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([sx, sy, sx + sw - 1, sy + sh - 1], radius=layout["radius"], outline=(240, 226, 200, 70), width=layout["border"])
    # accent top lip on the frame
    draw.rounded_rectangle([sx - 3, sy - 3, sx + sw + 2, sy + sh + 2], radius=layout["radius"] + 3, outline=accent + (120,), width=layout["border"])

    # footer: accent dot + spaced caption
    fy = H - layout["footer_y"]
    draw.line([(W / 2.0 - layout["rule"], fy - 34), (W / 2.0 + layout["rule"], fy - 34)], fill=(240, 226, 200, 40), width=2)
    draw_spaced(draw, FOOTER, W / 2.0, fy, ff, MUTED + (255,), layout["footer_sp"])
    return base


LAYOUT_IPHONE = dict(
    kicker=34, kicker_y=86, kicker_sp=10, rule_gap=22, rule=110,
    head=138, head_y=150, line_gap=10,
    shot_w=940, shot_gap=64, shot_min_y=605, radius=72, border=6,
    footer=30, footer_y=96, footer_sp=6,
)
LAYOUT_IPAD = dict(
    kicker=40, kicker_y=90, kicker_sp=12, rule_gap=26, rule=150,
    head=156, head_y=178, line_gap=10,
    shot_w=1340, shot_gap=74, shot_min_y=720, radius=84, border=7,
    footer=34, footer_y=96, footer_sp=8,
)


def main():
    tall = os.path.join(ROOT, "shots_tall")
    wide = os.path.join(ROOT, "shots_wide")
    out = os.path.join(ROOT, "store")
    os.makedirs(out, exist_ok=True)
    made = 0
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPHONE, 1):
        img = compose(os.path.join(tall, name), kicker, head, accent, (1320, 2868), LAYOUT_IPHONE)
        p = os.path.join(out, "iphone-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPAD, 1):
        img = compose(os.path.join(wide, name), kicker, head, accent, (2064, 2752), LAYOUT_IPAD)
        p = os.path.join(out, "ipad-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    print("frames:", made)


if __name__ == "__main__":
    sys.exit(main())
