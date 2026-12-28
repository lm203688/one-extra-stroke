#!/usr/bin/env python3
"""Render the Compile Errors: One Extra Stroke 1024x1024 app icon with Pillow.

A fired-clay tablet in ink brown light. The equation 4+4=8 is cut into it as
seven-segment wedges; the lower-left wedge of the 8 is still glowing ember —
the one stroke that was just tapped into place.
"""
import os
import random
from PIL import Image, ImageDraw, ImageFilter

S = 2048
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icon.png")

INK = (42, 26, 16)
INK_SOFT = (74, 47, 27)
CLAY_TOP = (223, 172, 116)
CLAY_MID = (201, 151, 95)
CLAY_BOT = (163, 114, 68)
CREAM = (240, 226, 200)
EMBER = (255, 150, 63)
EMBER_HOT = (255, 214, 150)


def lerp(a, b, k):
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


def round_line(d, p0, p1, width, fill):
    """A thick stroke with round caps."""
    d.line([p0, p1], fill=fill, width=width)
    r = width / 2.0
    for (x, y) in (p0, p1):
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def seven_seg(d, x, y, w, h, t, segs, on, off=None):
    """Draw a seven-segment glyph in box (x, y, w, h) with stroke thickness t."""
    gap = t * 0.34  # separation at the corners
    lx = x + t / 2.0
    rx = x + w - t / 2.0
    ty = y + t / 2.0
    by = y + h - t / 2.0
    my = y + h / 2.0
    cx0 = x + t / 2.0 + gap + t * 0.30
    cx1 = x + w - t / 2.0 - gap - t * 0.30
    geo = {
        "a": ((cx0, ty), (cx1, ty)),
        "b": ((rx, y + t / 2.0 + gap), (rx, my - gap)),
        "c": ((rx, my + gap), (rx, by - gap)),
        "d": ((cx0, by), (cx1, by)),
        "e": ((lx, my + gap), (lx, by - gap)),
        "f": ((lx, y + t / 2.0 + gap), (lx, my - gap)),
        "g": ((cx0, my), (cx1, my)),
    }
    for name, (p0, p1) in geo.items():
        if name in on:
            round_line(d, p0, p1, t, segs[name])
        elif off is not None and name in off:
            round_line(d, p0, p1, int(t * 0.72), off)


DIGITS = {
    "0": "abcdef",
    "1": "bc",
    "2": "abged",
    "3": "abgcd",
    "4": "fgbc",
    "5": "afgcd",
    "6": "afgecd",
    "7": "abc",
    "8": "abcdefg",
    "9": "abfgcd",
}


def main():
    rng = random.Random(11)
    # --- warm ink-brown backdrop -------------------------------------------------
    img = Image.new("RGB", (S, S), (18, 13, 9))
    d = ImageDraw.Draw(img)
    for y in range(S):
        k = y / (S - 1)
        c = lerp((38, 26, 17), (14, 10, 7), k ** 0.85)
        d.line([(0, y), (S, y)], fill=c)

    # ember glow behind the tablet
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r, a in [(900, 26), (760, 34), (620, 44), (500, 52)]:
        gd.ellipse([S / 2 - r, S / 2 - 30 - r, S / 2 + r, S / 2 - 30 + r], fill=(224, 137, 58, a))
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")

    # --- tablet shadow -----------------------------------------------------------
    TX0, TY0, TX1, TY1, RAD = 148, 292, 1900, 1756, 190
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([TX0 + 10, TY0 + 44, TX1 + 10, TY1 + 44], radius=RAD, fill=(0, 0, 0, 190))
    shadow = shadow.filter(ImageFilter.GaussianBlur(46))
    img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")

    # --- clay tablet with vertical gradient ---------------------------------------
    tw, th = TX1 - TX0, TY1 - TY0
    grad = Image.new("RGB", (tw, th))
    gp = grad.load()
    for y in range(th):
        k = y / (th - 1)
        if k < 0.55:
            c = lerp(CLAY_TOP, CLAY_MID, k / 0.55)
        else:
            c = lerp(CLAY_MID, CLAY_BOT, (k - 0.55) / 0.45)
        for x in range(tw):
            # gentle horizontal light falloff: brighter left, deeper right
            kx = x / (tw - 1)
            f = 1.0 - 0.09 * kx + 0.03 * (0.5 - abs(kx - 0.5))
            gp[x, y] = (min(255, int(c[0] * f)), min(255, int(c[1] * f)), min(255, int(c[2] * f)))
    mask = Image.new("L", (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw - 1, th - 1], radius=RAD, fill=255)
    img.paste(grad, (TX0, TY0), mask)
    d = ImageDraw.Draw(img)

    # dark fired rim, inner bevel light, top highlight
    d.rounded_rectangle([TX0, TY0, TX1, TY1], radius=RAD, outline=(104, 67, 37), width=26)
    d.rounded_rectangle([TX0 + 34, TY0 + 34, TX1 - 34, TY1 - 34], radius=RAD - 30, outline=(236, 196, 148), width=10)
    d.rounded_rectangle([TX0 + 58, TY0 + 58, TX1 - 58, TY1 - 58], radius=RAD - 50, outline=(176, 126, 78), width=5)

    # clay speckles and two hairline cracks (kept away from the glyphs)
    speck = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sp = ImageDraw.Draw(speck)
    for _ in range(520):
        px = rng.randint(TX0 + 80, TX1 - 80)
        py = rng.randint(TY0 + 80, TY1 - 80)
        if abs(px - S / 2) < 900 and abs(py - S / 2) < 380:
            continue
        r = rng.choice([2, 3, 4, 5, 7])
        a = rng.randint(18, 56)
        col = (92, 60, 34, a) if rng.random() < 0.6 else (248, 222, 188, a)
        sp.ellipse([px - r, py - r, px + r, py + r], fill=col)
    img = Image.alpha_composite(img.convert("RGBA"), speck).convert("RGB")
    d = ImageDraw.Draw(img)
    crack = (110, 72, 40)
    d.line([(TX1 - 220, TY0 + 78), (TX1 - 250, TY0 + 150), (TX1 - 206, TY0 + 214), (TX1 - 238, TY0 + 292)], fill=crack, width=8, joint="curve")
    d.line([(TX0 + 96, TY1 - 210), (TX0 + 160, TY1 - 170), (TX0 + 190, TY1 - 104), (TX0 + 262, TY1 - 86)], fill=crack, width=8, joint="curve")

    # --- equation 4+4=8 in wedges -------------------------------------------------
    # layout inside the tablet
    t = 80
    dh = 540
    dw = 336
    dy = S / 2 - dh / 2 - 16
    opw = 168
    gap = 72
    total = 3 * dw + 2 * opw + 4 * gap
    x = (S - total) / 2.0

    ink_col = (40, 25, 15)
    ink_edge = (104, 68, 40)
    # soft inset groove shadow first (drawn as a slightly larger soft dark copy)
    groove = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gdr = ImageDraw.Draw(groove)

    def draw_glyph(dr, ch, gx, segs_override=None, fill=None):
        if ch in DIGITS:
            on = DIGITS[ch]
            segs = {k: (fill or (0, 0, 0, 255)) for k in "abcdefg"}
            off = "abcdefg" if ch in ("4", "8", "9", "0", "5", "6") else None
            # only hint the grooves of the digit's own shape family
            off = None
            if segs_override:
                for k, v in segs_override.items():
                    segs[k] = v
            seven_seg(dr, gx, dy, dw, dh, t, segs, on, off)
        elif ch == "+":
            cx = gx + opw / 2.0
            cy = dy + dh / 2.0
            round_line(dr, (cx - opw / 2.0, cy), (cx + opw / 2.0, cy), t, fill or ink_col)
            round_line(dr, (cx, cy - opw / 2.0), (cx, cy + opw / 2.0), t, fill or ink_col)
        elif ch == "=":
            cx = gx + opw / 2.0
            cy = dy + dh / 2.0
            for offs in (-opw * 0.30, opw * 0.30):
                round_line(dr, (cx - opw / 2.0, cy + offs), (cx + opw / 2.0, cy + offs), t, fill or ink_col)

    # groove shadows: draw glyphs offset +10,+14 blurred dark
    xs = []
    cur = x
    for ch in "4+4=8":
        if ch in DIGITS:
            xs.append((ch, cur, dw))
            cur += dw + gap
        else:
            xs.append((ch, cur, opw))
            cur += opw + gap

    # ember halo behind the highlighted wedge (8's segment e)
    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hdr = ImageDraw.Draw(halo)
    gx8 = [xx for (ch, xx, ww) in xs if ch == "8"][0]
    lx = gx8 + t / 2.0
    my = dy + dh / 2.0
    by = dy + dh - t / 2.0
    gap_s = t * 0.34
    p0 = (lx, my + gap_s)
    p1 = (lx, by - gap_s)
    round_line(hdr, p0, p1, int(t * 1.9), (255, 140, 50, 150))
    halo = halo.filter(ImageFilter.GaussianBlur(44))
    img = Image.alpha_composite(img.convert("RGBA"), halo).convert("RGB")
    d = ImageDraw.Draw(img)

    # carve groove shadows
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shd = ImageDraw.Draw(sh)
    cur2 = x
    for ch in "4+4=8":
        ww = dw if ch in DIGITS else opw
        tmp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        td = ImageDraw.Draw(tmp)
        draw_glyph(td, ch, cur2, fill=(0, 0, 0, 150))
        td_shift = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        td_shift.paste(tmp, (8, 12))
        sh = Image.alpha_composite(sh, td_shift.filter(ImageFilter.GaussianBlur(10)))
        cur2 += ww + gap
    img = Image.alpha_composite(img.convert("RGBA"), sh).convert("RGB")
    d = ImageDraw.Draw(img)

    cur3 = x
    for ch in "4+4=8":
        ww = dw if ch in DIGITS else opw
        if ch == "8":
            segs = {k: INK for k in "abcdefg"}
            segs["e"] = EMBER_HOT
            seven_seg(d, cur3, dy, dw, dh, t, segs, DIGITS["8"], None)
            # hot core on the glowing wedge + dark rim so it reads as a raised ember stroke
            round_line(d, (lx, my + gap_s + 6), (lx, by - gap_s - 6), int(t * 0.36), (255, 176, 92))
            round_line(d, (lx - t / 2.0 + 0, my + gap_s + 12), (lx - t / 2.0, by - gap_s - 12), 8, (255, 240, 214))
        else:
            draw_glyph(d, ch, cur3, fill=ink_col)
            # bevel highlight along the upper-left of each wedge
            if ch in DIGITS:
                segs_hl = {k: ink_edge for k in "abcdefg"}
                seven_seg(d, cur3 - 3, dy - 3, dw, dh, max(10, t - 22), segs_hl, DIGITS[ch], None)
                seven_seg(d, cur3, dy, dw, dh, t - 22, {k: ink_col for k in "abcdefg"}, DIGITS[ch], None)
            else:
                cx = cur3 + opw / 2.0
                cy = dy + dh / 2.0
                if ch == "+":
                    round_line(d, (cx - opw / 2.0, cy - 3), (cx + opw / 2.0, cy - 3), max(10, t - 22), ink_edge)
                    round_line(d, (cx - 3, cy - opw / 2.0), (cx - 3, cy + opw / 2.0), max(10, t - 22), ink_edge)
                    round_line(d, (cx - opw / 2.0, cy), (cx + opw / 2.0, cy), t - 22, ink_col)
                    round_line(d, (cx, cy - opw / 2.0), (cx, cy + opw / 2.0), t - 22, ink_col)
                else:
                    for offs in (-opw * 0.30, opw * 0.30):
                        round_line(d, (cx - opw / 2.0, cy + offs - 3), (cx + opw / 2.0, cy + offs - 3), max(10, t - 22), ink_edge)
                        round_line(d, (cx - opw / 2.0, cy + offs), (cx + opw / 2.0, cy + offs), t - 22, ink_col)
        cur3 += ww + gap

    # a few ember sparks drifting up from the glowing wedge
    sparks = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    spd = ImageDraw.Draw(sparks)
    sx, sy = lx - t * 0.9, dy + dh + 20
    for i, (ox, oy, r, a) in enumerate([(-40, 40, 16, 200), (-96, 104, 11, 170), (-18, 150, 9, 150), (-130, 190, 7, 120)]):
        spd.ellipse([sx + ox - r * 2.4, sy + oy - r * 2.4, sx + ox + r * 2.4, sy + oy + r * 2.4], fill=(255, 170, 88, a // 2))
    sparks = sparks.filter(ImageFilter.GaussianBlur(12))
    img = Image.alpha_composite(img.convert("RGBA"), sparks).convert("RGB")
    d = ImageDraw.Draw(img)
    for (ox, oy, r, a) in [(-40, 40, 13, 236), (-96, 104, 9, 210), (-18, 150, 7, 180), (-130, 190, 5, 150)]:
        d.ellipse([sx + ox - r, sy + oy - r, sx + ox + r, sy + oy + r], fill=(255, 206, 140))

    # subtle vignette
    vig = Image.new("L", (S, S), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-S * 0.16, -S * 0.16, S * 1.16, S * 1.16], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(170))
    black = Image.new("RGB", (S, S), (10, 7, 5))
    img = Image.composite(img, black, vig)
    img = img.resize((1024, 1024), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, optimize=True)
    print("wrote", os.path.abspath(OUT), img.size, img.mode)


if __name__ == "__main__":
    main()