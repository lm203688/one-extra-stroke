#!/usr/bin/env python3
"""Build docs/contact_sheet.png (11 M2 captures at 360x640) for review and delivery."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = "/usr/share/fonts/truetype/lato"
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (23, 18, 14)
CREAM = (240, 226, 200)
EMBER = (224, 137, 58)
MUTED = (150, 132, 110)

SHOTS = [
    ("01_title.png", "01 · TITLE"),
    ("02_tablet_01.png", "02 · TABLET 01"),
    ("03_hint.png", "03 · HINT GLOWS A SIGN"),
    ("04_tablet_true.png", "04 · TABLET IS TRUE"),
    ("05_chapter_iii.png", "05 · CHAPTER III"),
    ("06_chapter_vi.png", "06 · CHAPTER VI"),
    ("07_invalid.png", "07 · UNKNOWN SIGN"),
    ("08_chapters.png", "08 · CHAPTER LIST"),
    ("09_daily.png", "09 · DAILY TABLET"),
    ("10_daily_true.png", "10 · DAILY TRUE"),
    ("11_settings.png", "11 · SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "COMPILE ERRORS: ONE EXTRA STROKE  ·  M2 CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 34), title, font=fb, fill=CREAM)
    sub = "11 captures at 360x640  ·  Godot 4.8  ·  60 tablets + one seeded daily tablet  ·  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=EMBER)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(70, 55, 40))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()
