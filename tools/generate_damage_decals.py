"""FREEPORT VECTOR — Procedural 4x-Supersampled Damage Decals, Normal Maps & Quirky Wusel Sprites.

Generates crisp Clean Neo-Anime damage overlay decals (albedo + tangent-space normal maps)
for exterior hull scars & interior deck damage, plus distinct top-down Wusel sprites for
our 3 new quirky crew species (Tiny Tinkerer, Giant Loader, Holo-Optic Navigator).
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
DMG_DIR = ROOT / "godot_project" / "assets" / "sprites" / "damage"
WUSEL_DIR = ROOT / "godot_project" / "assets" / "sprites" / "wusel"
INK = (11, 18, 32, 255)


def make_normal_from_height(height_img: Image.Image, strength: float = 3.2) -> Image.Image:
    """Converts a grayscale heightfield image to a Godot-2D tangent-space normal map."""
    w, h = height_img.size
    px = height_img.load()
    out = Image.new("RGBA", (w, h), (128, 128, 255, 255))
    opx = out.load()
    for y in range(h):
        ym = max(0, y - 1)
        yp = min(h - 1, y + 1)
        for x in range(w):
            xm = max(0, x - 1)
            xp = min(w - 1, x + 1)
            hl = px[xm, y] / 255.0
            hr = px[xp, y] / 255.0
            hu = px[x, ym] / 255.0
            hd = px[x, yp] / 255.0
            dx = (hl - hr) * strength
            dy = (hu - hd) * strength
            dz = 1.0
            inv = 1.0 / math.sqrt(dx * dx + dy * dy + dz * dz)
            r = int(max(0, min(255, (dx * inv * 0.5 + 0.5) * 255)))
            g = int(max(0, min(255, (-dy * inv * 0.5 + 0.5) * 255)))
            b = int(max(0, min(255, (dz * inv * 0.5 + 0.5) * 255)))
            opx[x, y] = (r, g, b, 255)
    return out


def build_damage_decals() -> None:
    DMG_DIR.mkdir(parents=True, exist_ok=True)
    sz = 128

    # 1. Scorch Crater (impact dent + charred soot ring + glowing hot rim)
    im = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    h_im = Image.new("L", (sz, sz), 128)
    hd = ImageDraw.Draw(h_im)
    cx, cy = sz // 2, sz // 2
    for r, a in [(54, 45), (42, 110), (30, 185), (18, 235)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(10, 14, 22, a))
    hd.ellipse([cx - 42, cy - 42, cx + 42, cy + 42], fill=178)
    hd.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=48)
    # Jagged radial scorch tears
    for ang_deg in range(0, 360, 32):
        ang = math.radians(ang_deg + (ang_deg % 7) * 2)
        r_out = 46 + (ang_deg % 3) * 6
        p0 = (cx + math.cos(ang) * 14, cy + math.sin(ang) * 14)
        p1 = (cx + math.cos(ang) * r_out, cy + math.sin(ang) * r_out)
        d.line([p0, p1], fill=(15, 22, 34, 210), width=4)
        hd.line([p0, p1], fill=70, width=3)
    d.arc([cx - 22, cy - 22, cx + 22, cy + 22], 25, 210, fill=(242, 145, 42, 220), width=3)
    d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(8, 12, 20, 245), outline=(255, 190, 72, 180), width=2)
    im = im.filter(ImageFilter.GaussianBlur(radius=0.6))
    im.save(DMG_DIR / "scorch_crater.png")
    make_normal_from_height(h_im.filter(ImageFilter.GaussianBlur(radius=1.5))).save(DMG_DIR / "scorch_crater_normal.png")

    # 2. Hull Breach Crack (shattered titanium plates + exposed midnight steel rib + cyan spark)
    im2 = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(im2)
    h2 = Image.new("L", (sz, sz), 128)
    hd2 = ImageDraw.Draw(h2)
    poly = [(20, 56), (44, 34), (82, 26), (108, 52), (96, 86), (58, 102), (28, 84)]
    d2.polygon(poly, fill=(14, 20, 32, 235), outline=(185, 205, 225, 220))
    hd2.polygon(poly, fill=35)
    # Bent armor rib lines
    for y_rib in (46, 64, 80):
        d2.line([(32, y_rib), (96, y_rib - 4)], fill=(54, 72, 96, 230), width=4)
        hd2.line([(32, y_rib), (96, y_rib - 4)], fill=165, width=4)
    # Fractures radiating outwards
    for seg in [((44, 34), (24, 14)), ((82, 26), (104, 10)), ((108, 52), (122, 62)), ((58, 102), (48, 122)), ((28, 84), (10, 96))]:
        d2.line(seg, fill=(11, 18, 32, 240), width=3)
        hd2.line(seg, fill=60, width=3)
    d2.line([(48, 52), (72, 66), (62, 78)], fill=(34, 227, 255, 235), width=2)
    im2.save(DMG_DIR / "hull_breach_crack.png")
    make_normal_from_height(h2.filter(ImageFilter.GaussianBlur(radius=1.2))).save(DMG_DIR / "hull_breach_crack_normal.png")

    # 3. Plasma Laser Burn Streak (diagonal molten amber-crimson laser gash)
    im3 = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(im3)
    h3 = Image.new("L", (sz, sz), 128)
    hd3 = ImageDraw.Draw(h3)
    d3.line([(16, 98), (112, 30)], fill=(12, 16, 26, 210), width=22)
    d3.line([(20, 95), (108, 33)], fill=(190, 56, 48, 185), width=10)
    d3.line([(26, 91), (102, 37)], fill=(255, 212, 108, 220), width=4)
    hd3.line([(16, 98), (112, 30)], fill=180, width=20)
    hd3.line([(22, 94), (106, 34)], fill=35, width=9)
    im3 = im3.filter(ImageFilter.GaussianBlur(radius=0.8))
    im3.save(DMG_DIR / "plasma_burn.png")
    make_normal_from_height(h3.filter(ImageFilter.GaussianBlur(radius=1.5))).save(DMG_DIR / "plasma_burn_normal.png")

    # 4. Molten Welded Door Cut Seam (glowing orange-gold cut line + slag beads)
    im4 = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d4 = ImageDraw.Draw(im4)
    d4.line([(20, 64), (108, 64)], fill=(242, 118, 24, 150), width=18)
    d4.line([(24, 64), (104, 64)], fill=(255, 214, 92, 235), width=7)
    d4.line([(28, 64), (100, 64)], fill=(255, 250, 225, 255), width=3)
    im4.save(DMG_DIR / "welded_seam.png")

    # 5. Tactical Teleporter Pad Glow Ring
    im5 = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d5 = ImageDraw.Draw(im5)
    d5.ellipse([10, 10, 118, 118], fill=(12, 30, 54, 215), outline=(11, 18, 32, 255), width=4)
    d5.ellipse([18, 18, 110, 110], outline=(34, 227, 255, 245), width=4)
    d5.ellipse([32, 32, 96, 96], fill=(16, 54, 82, 200), outline=(242, 177, 52, 235), width=3)
    for a in range(0, 360, 60):
        rad = math.radians(a)
        d5.line([(64 + math.cos(rad) * 20, 64 + math.sin(rad) * 20), (64 + math.cos(rad) * 44, 64 + math.sin(rad) * 44)], fill=(34, 227, 255, 220), width=3)
    d5.ellipse([50, 50, 78, 78], fill=(128, 244, 255, 235), outline=(255, 255, 255, 255), width=2)
    im5.save(DMG_DIR / "teleporter_ring.png")
    print("[DamageDecals] Generated 5 damage/FX decals + 3 normal maps in", DMG_DIR)


def build_quirky_wusels() -> None:
    """4x-supersampled (256->64) unmistakable top-down Wusel sprites for our 3 quirky species."""
    WUSEL_DIR.mkdir(parents=True, exist_ok=True)
    S = 256
    cx, cy = S // 2, S // 2

    # 1. tiny_tinkerer: Compact diminutive mechanic with oversized gleaming brass/cyan welding goggles & big ears!
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Compact utility vest shoulders
    d.rounded_rectangle([cx - 56, cy - 36, cx + 56, cy + 52], radius=24, fill=(38, 66, 108, 255), outline=INK, width=9)
    d.rounded_rectangle([cx - 42, cy - 26, cx + 42, cy + 40], radius=16, fill=(214, 226, 240, 255), outline=INK, width=6)
    # Wrench sticking out of right pocket!
    d.line([(cx + 36, cy + 12), (cx + 68, cy - 18)], fill=(242, 177, 52, 255), width=11)
    # Cute furry ears sticking sideways
    d.ellipse([cx - 68, cy - 24, cx - 28, cy + 8], fill=(166, 186, 206, 255), outline=INK, width=7)
    d.ellipse([cx + 28, cy - 24, cx + 68, cy + 8], fill=(166, 186, 206, 255), outline=INK, width=7)
    # Round head
    d.ellipse([cx - 40, cy - 46, cx + 40, cy + 30], fill=(182, 200, 218, 255), outline=INK, width=8)
    # Oversized brass & cyan welding goggles on top of head!
    d.rounded_rectangle([cx - 46, cy - 34, cx + 46, cy - 2], radius=12, fill=(196, 146, 52, 255), outline=INK, width=7)
    d.ellipse([cx - 38, cy - 32, cx - 4, cy - 2], fill=(34, 227, 255, 255), outline=INK, width=6)
    d.ellipse([cx + 4, cy - 32, cx + 38, cy - 2], fill=(242, 177, 52, 255), outline=INK, width=6)
    d.ellipse([cx - 30, cy - 26, cx - 18, cy - 14], fill=(235, 252, 255, 255))
    d.ellipse([cx + 12, cy - 26, cx + 24, cy - 14], fill=(255, 244, 200, 255))
    im.resize((64, 64), Image.LANCZOS).save(WUSEL_DIR / "tiny_tinkerer.png")

    # 2. giant_loader: Massive wide-shouldered titanium-amber exosuit gentle giant!
    im2 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(im2)
    # Huge armored pauldrons
    d2.rounded_rectangle([cx - 104, cy - 58, cx + 104, cy + 72], radius=34, fill=(214, 224, 235, 255), outline=INK, width=10)
    d2.rounded_rectangle([cx - 98, cy - 48, cx - 46, cy + 56], radius=20, fill=(242, 177, 52, 255), outline=INK, width=8)
    d2.rounded_rectangle([cx + 46, cy - 48, cx + 98, cy + 56], radius=20, fill=(242, 177, 52, 255), outline=INK, width=8)
    # Glowing cyan shoulder pistons
    d2.rounded_rectangle([cx - 78, cy - 12, cx - 64, cy + 28], radius=5, fill=(34, 227, 255, 255), outline=INK, width=4)
    d2.rounded_rectangle([cx + 64, cy - 12, cx + 78, cy + 28], radius=5, fill=(34, 227, 255, 255), outline=INK, width=4)
    # Heavy collar + broad slate-teal head
    d2.ellipse([cx - 54, cy - 54, cx + 54, cy + 52], fill=(42, 62, 90, 255), outline=INK, width=8)
    d2.ellipse([cx - 42, cy - 44, cx + 42, cy + 38], fill=(104, 146, 162, 255), outline=INK, width=8)
    d2.arc([cx - 32, cy - 34, cx + 32, cy + 20], 200, 340, fill=(176, 224, 236, 255), width=6)
    im2.resize((64, 64), Image.LANCZOS).save(WUSEL_DIR / "giant_loader.png")

    # 3. holo_mystic: Sleek violet-white flight coat + luminous triple-optic headband!
    im3 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(im3)
    d3.rounded_rectangle([cx - 74, cy - 44, cx + 74, cy + 62], radius=28, fill=(26, 40, 74, 255), outline=INK, width=9)
    d3.rounded_rectangle([cx - 58, cy - 32, cx + 58, cy + 48], radius=20, fill=(224, 232, 246, 255), outline=INK, width=6)
    # Magenta collar trim
    d3.arc([cx - 52, cy - 44, cx + 52, cy + 44], 10, 170, fill=(255, 62, 138, 255), width=9)
    # Silver-violet hair + head
    d3.ellipse([cx - 46, cy - 54, cx + 46, cy + 38], fill=(184, 162, 228, 255), outline=INK, width=8)
    # Triple luminous optic lenses across forehead!
    for ox, r_lens, col in [(cx - 22, 10, (34, 227, 255, 255)), (cx, 13, (242, 177, 52, 255)), (cx + 22, 10, (34, 227, 255, 255))]:
        d3.ellipse([ox - r_lens, cy - 28 - r_lens, ox + r_lens, cy - 28 + r_lens], fill=col, outline=INK, width=5)
    im3.resize((64, 64), Image.LANCZOS).save(WUSEL_DIR / "holo_mystic.png")
    print("[QuirkyWusels] Generated tiny_tinkerer, giant_loader, holo_mystic in", WUSEL_DIR)


if __name__ == "__main__":
    build_damage_decals()
    build_quirky_wusels()
