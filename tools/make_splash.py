#!/usr/bin/env python3
"""Generate the export splash screen godot_project/assets/ui/splash.png (1920x1080).

Replaces the default "Godot Engine" boot splash in released builds (see the
[display] splash/* settings in project.godot). Godot wird im Bild-Credit
vermerkt, statt das Godot-Logo-Boot-Splash zu zeigen.

Usage:  python tools/make_splash.py
"""

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "godot_project", "assets", "fonts")
OUT = os.path.join(ROOT, "godot_project", "assets", "ui", "splash.png")

BG = (3, 5, 14)
AMBER = (230, 179, 74)
CYAN = (174, 209, 226)
DIM = (110, 130, 145)
OUTLINE = (10, 26, 42)


def load_font(names, size):
    for n in names:
        try:
            return ImageFont.truetype(os.path.join(FONTS, n), size)
        except OSError:
            continue
    raise RuntimeError("no font found: " + str(names))


def main() -> None:
    img = Image.new("RGB", (1920, 1080), BG)
    d = ImageDraw.Draw(img)

    font_title = load_font(["Orbitron-Variable.ttf", "ChakraPetch-Bold.ttf"], 116)
    font_sub = load_font(["ChakraPetch-Regular.ttf", "ChakraPetch-Bold.ttf"], 34)
    font_credit = load_font(["ChakraPetch-Regular.ttf", "ShareTechMono-Regular.ttf"], 20)

    title = "FREEPORT VECTOR"
    sub = "EIN TRETBOOT-PROJEKT"
    credit = "GODOT ENGINE 4.7 - MIT LICENSE - GODOTENGINE.ORG"

    def draw_center(text, font, y, fill, stroke=None, stroke_w=0):
        l, t, r, b = d.textbbox((0, 0), text, font=font)
        d.text(((1920 - (r - l)) // 2 - l, y - t), text, font=font,
               fill=fill, stroke_width=stroke_w, stroke_fill=stroke or fill)
        return b - t

    h1 = draw_center(title, font_title, 420, AMBER, OUTLINE, 3)
    draw_center(sub, font_sub, 420 + h1 + 42, CYAN)
    # Bottom-Credit (Godot-Engine-Dank statt Boot-Splash-Logo)
    draw_center(credit, font_credit, 1006, DIM)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT)
    print(f"wrote {OUT} ({os.path.getsize(OUT)} bytes)")


if __name__ == "__main__":
    main()
