"""High-Craft 4x-Supersampled Clean Neo-Anime Ship Interior, Connected Wall & Module Generator.

Upgrades interior walls & decks far closer to locked Style A / Style D mockups:
- Thick, textured, brushed-titanium & midnight-slate bulkhead walls with recessed
  vertical ribs, coolant conduits, panel bolts, subtle cyan/amber status strips,
  and directional floor ambient occlusion overlays!
- Rich brushed-steel deck plating with directional panel seams, recessed deck
  grating with sub-floor pipes, cargo-bay hazard strips, glowing plasma engine
  conduits (matching Style A's bottom engine room!), and cockpit glass/floor glows.
- Modular placeable interior & external hull attachment sprites:
  - Interior: Dummy Coolant Tank, Aux Reactor Cell, Room Terminal, Bot Dock, etc.
  - External Hardpoints: Long-Range Sensor Array Pod, Auxiliary Booster Thruster Pod,
    Transponder Spoofer/Chaff Pod, Point-Defense Turret!
"""

from __future__ import annotations

from pathlib import Path
import math
from PIL import Image, ImageDraw

OUT_TILES = Path("godot_project/assets/tilesets/interior")
OUT_PROPS = Path("godot_project/assets/sprites/props")
OUT_MODULES = Path("godot_project/assets/sprites/modules")

S = 512  # 4x supersample -> Lanczos down to 128x128!
OUT_SZ = 128
INK = (11, 18, 32, 255)  # #0B1220


def _rgba(hex_str: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def _save(img: Image.Image, path: Path, size: int = OUT_SZ) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    small = img.resize((size, size), Image.Resampling.LANCZOS)
    small.save(path, "PNG")
    return path


def _chamfer_poly(box: tuple[int, int, int, int], ch: int) -> list[tuple[int, int]]:
    x0, y0, x1, y1 = box
    return [
        (x0 + ch, y0), (x1 - ch, y0),
        (x1, y0 + ch), (x1, y1 - ch),
        (x1 - ch, y1), (x0 + ch, y1),
        (x0, y1 - ch), (x0, y0 + ch),
    ]


def _draw_chamfer_rect(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], ch: int, fill, outline=INK, width: int = 12):
    pts = _chamfer_poly(box, ch)
    draw.polygon(pts, fill=fill)
    if outline is not None and width > 0:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def _draw_rivets(draw: ImageDraw.ImageDraw, pts: list[tuple[int, int]], r: int = 7, fill=_rgba("#4B627D")):
    for cx, cy in pts:
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=INK, width=4)


def _add_brushed_metal_grain(im: Image.Image, horizontal: bool = True, strength: int = 8) -> None:
    """Adds crisp subtle anisotropic brushed-metal streaks matching Style A's sleek titanium look."""
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(0, S, 16):
        col = (255, 255, 255, strength) if (i // 16) % 2 == 0 else (10, 18, 32, strength + 4)
        if horizontal:
            d.line((0, i, S, i), fill=col, width=4)
        else:
            d.line((i, 0, i, S), fill=col, width=4)


# --- UPGRADED RICH INTERIOR DECK TILES ---

def make_floor_standard(alt: bool = False) -> Image.Image:
    """Calm, readable brushed-titanium room deck plate (NO high-contrast noisy checkerboard!)."""
    base_hex = "#7D95AE" if not alt else "#758DA6"
    im = Image.new("RGBA", (S, S), _rgba(base_hex))
    _add_brushed_metal_grain(im, horizontal=True, strength=5)
    d = ImageDraw.Draw(im, "RGBA")

    # Ultra-clean subtle deck panel seam so large rooms read as cohesive calm decks!
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#586E87", 170), width=6)
    d.line((6, 6, S - 6, 6), fill=_rgba("#A6BCD3", 120), width=4)
    d.line((6, 6, 6, S - 6), fill=_rgba("#9DB3CA", 100), width=4)

    if not alt:
        # Subtle recessed corner service bolts + whisper-quiet panel frame
        _draw_chamfer_rect(d, (28, 28, S - 28, S - 28), 22, fill=_rgba("#849CB5"), outline=_rgba("#637A94", 150), width=5)
        _draw_rivets(d, [(32, 32), (S - 32, 32), (32, S - 32), (S - 32, S - 32)], r=5, fill=_rgba("#576E87"))
    else:
        # Calm industrial flush service plate (harmonious luminance with floor_standard!)
        _draw_chamfer_rect(d, (32, 32, S - 32, S - 32), 20, fill=_rgba("#7A92AB"), outline=_rgba("#5B728C", 160), width=5)
        # Subtle recessed central inspection channel
        d.rounded_rectangle((76, 198, S - 76, S - 198), radius=12, fill=_rgba("#677F99"), outline=_rgba("#4C627B"), width=5)
        for x in range(110, S - 100, 48):
            d.line((x, 214, x, S - 214), fill=_rgba("#516882"), width=6)
        _draw_rivets(d, [(32, 32), (S - 32, 32), (32, S - 32), (S - 32, S - 32)], r=5, fill=_rgba("#576E87"))
    return im


def make_floor_corridor() -> Image.Image:
    """Distinct sleek dark-slate central Corridor walkway with recessed anti-slip center
    tread and subtle metallic edge trim — immediately guides the eye through the ship!"""
    im = Image.new("RGBA", (S, S), _rgba("#2A3B52"))
    _add_brushed_metal_grain(im, horizontal=True, strength=7)
    d = ImageDraw.Draw(im, "RGBA")

    # Crisp dark corridor frame & subtle raised brushed border
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#172334"), width=8)
    # Recessed textured walkway core
    d.rectangle((26, 26, S - 26, S - 26), fill=_rgba("#334761"), outline=_rgba("#1C2A3E"), width=6)
    # Subtle ribbed center metallic tread lines
    for y in range(86, S - 76, 46):
        d.line((68, y, S - 68, y), fill=_rgba("#455D7A", 140), width=8)
        d.line((68, y + 8, S - 68, y + 8), fill=_rgba("#202F44", 140), width=4)
    # Subtle corner light-catch bolts
    _draw_rivets(d, [(42, 42), (S - 42, 42), (42, S - 42), (S - 42, S - 42)], r=5, fill=_rgba("#5F7B9B"))
    return im


def make_floor_engine() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#3A4C63"))
    _add_brushed_metal_grain(im, horizontal=True, strength=10)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#1A2638"), width=12)
    # Recessed armored plasma conduit channel (matching Style A's glowing magenta/cyan engine bay!)
    d.rectangle((10, 178, S - 10, 334), fill=_rgba("#152030"), outline=INK, width=8)
    d.line((10, 222, S - 10, 222), fill=_rgba("#22E3FF"), width=16)
    d.line((10, 222, S - 10, 222), fill=_rgba("#C7FAFF"), width=6)
    d.line((10, 286, S - 10, 286), fill=_rgba("#FF3E8A"), width=14)
    d.line((10, 286, S - 10, 286), fill=_rgba("#FFB8D8"), width=5)
    # Bolted armored floor bridge clamps over the conduits
    for x in range(44, S - 20, 84):
        d.rounded_rectangle((x, 168, x + 28, 344), radius=6, fill=_rgba("#6E849E"), outline=INK, width=6)
        d.line((x + 6, 174, x + 6, 338), fill=_rgba("#B8CDE3"), width=4)
    # Ribbed dark steel upper & lower walkway plates
    for y0 in (24, 360):
        _draw_chamfer_rect(d, (26, y0, S - 26, y0 + 124), 16, fill=_rgba("#4C617A"), outline=_rgba("#223247"), width=8)
        d.line((54, y0 + 14, S - 54, y0 + 14), fill=_rgba("#7D95B0", 140), width=5)
    return im


def make_floor_cockpit() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#1E314A"))
    _add_brushed_metal_grain(im, horizontal=False, strength=8)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#101D2E"), width=12)
    _draw_chamfer_rect(d, (32, 32, S - 32, S - 32), 22, fill=_rgba("#273F5E"), outline=_rgba("#3D5F87"), width=8)
    # Recessed tactical light strips
    d.line((56, 66, S - 56, 66), fill=_rgba("#22E3FF", 190), width=8)
    d.line((56, S - 66, S - 56, S - 66), fill=_rgba("#22E3FF", 190), width=8)
    _draw_rivets(d, [(54, 120), (S - 54, 120), (54, S - 120), (S - 54, S - 120)], r=6, fill=_rgba("#6384A8"))
    return im


def make_floor_secret() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#201C36"))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#110E22"), width=12)
    for off in range(-S, S * 2, 58):
        d.line((off, 0, off + S, S), fill=_rgba("#2D264C"), width=16)
    _draw_chamfer_rect(d, (34, 34, S - 34, S - 34), 18, fill=None, outline=_rgba("#FF3E8A", 120), width=6)
    return im


def make_hidden_hatch() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (68, 68, S - 68, S - 68), 24, fill=_rgba("#91A7BD"), outline=_rgba("#26384E"), width=12)
    # Flush smuggling recessed handle + subtle amber magnetic latch dot
    d.rounded_rectangle((S // 2 - 50, 80, S // 2 + 50, 118), radius=8, fill=_rgba("#293C54"), outline=INK, width=7)
    d.line((S // 2 - 34, 99, S // 2 + 34, 99), fill=_rgba("#8CA4BD"), width=6)
    d.ellipse((S - 118, S - 118, S - 84, S - 84), fill=_rgba("#F2B134"), outline=INK, width=6)
    return im


# --- UPGRADED STYLE A / STYLE D TEXTURED ZELDA-3/4 INTERIOR & EXTERIOR BULKHEAD WALLS ---

def make_wall_top(outer: bool = False) -> Image.Image:
    """Rich textured wall top-cap with brushed armor plating, panel seams, and recessed cable ribs."""
    base = "#2B3F59" if outer else "#23344A"
    im = Image.new("RGBA", (S, S), _rgba(base))
    _add_brushed_metal_grain(im, horizontal=True, strength=10)
    d = ImageDraw.Draw(im, "RGBA")

    # Subtle internal armor plate seams & beveled center rib (NO square white border per tile!)
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#162233"), width=8)
    _draw_chamfer_rect(d, (36, 36, S - 36, S - 36), 22, fill=_rgba("#314763" if outer else "#2B3E57"), outline=_rgba("#182538"), width=8)
    # Top highlight catch & brushed steel center ridge
    d.line((64, 46, S - 64, 46), fill=_rgba("#5D7999", 180), width=6)
    d.rounded_rectangle((112, 184, S - 112, S - 184), radius=14, fill=_rgba("#1E2E42"), outline=_rgba("#4C6685"), width=6)
    # Twin recessed steel bolts
    _draw_rivets(d, [(72, 72), (S - 72, 72), (72, S - 72), (S - 72, S - 72)], r=8, fill=_rgba("#6A84A3"))
    return im


def make_wall_z34(outer: bool = False) -> Image.Image:
    """Textured Zelda-3/4 North Bulkhead Wall (matching Style A's cutaway interior walls!).

    Top 48%: Beveled brushed-slate wall cap with top light edge & rivets.
    Bottom 52%: Detailed vertical inner room bulkhead wall with metallic wall panels,
    recessed horizontal conduit pipe, glowing subtle cyan/amber status light strip,
    and baseboard floor shadow!
    """
    im = Image.new("RGBA", (S, S), _rgba("#223247"))
    _add_brushed_metal_grain(im, horizontal=True, strength=9)
    d = ImageDraw.Draw(im, "RGBA")
    split_y = int(S * 0.46)

    # 1. Top Wall Cap (46%)
    d.rectangle((0, 0, S - 1, split_y), fill=_rgba("#2B3F59" if outer else "#25374F"), outline=_rgba("#141F30"), width=8)
    d.rounded_rectangle((28, 28, S - 28, split_y - 24), radius=14, fill=_rgba("#364D6B"), outline=_rgba("#18263A"), width=7)
    d.line((44, 38, S - 44, 38), fill=_rgba("#728FAE", 190), width=6)
    # Sharp lip separating horizontal roof cap from vertical wall face
    d.rectangle((0, split_y - 10, S, split_y + 12), fill=_rgba("#8CA6C2"), outline=INK, width=6)

    # 2. Vertical Inner Bulkhead Face (54% — rich architectural texture!)
    d.rectangle((0, split_y + 12, S, S), fill=_rgba("#4B637E"))
    # Vertical structural bulkhead ribs (3 bays per tile!)
    for x in (14, 174, 336):
        d.rounded_rectangle((x, split_y + 28, x + 144, S - 46), radius=10, fill=_rgba("#3A506B"), outline=_rgba("#1A283B"), width=7)
        # Inner brushed panel bevel highlight
        d.line((x + 12, split_y + 38, x + 132, split_y + 38), fill=_rgba("#6D89A8"), width=5)
        # Subtle recessed vent louvers in middle panel
        if x == 174:
            for ly in range(split_y + 56, S - 92, 24):
                d.line((x + 24, ly, x + 120, ly), fill=_rgba("#1C2A3D"), width=8)
                d.line((x + 24, ly + 8, x + 120, ly + 8), fill=_rgba("#597391"), width=3)

    # Recessed horizontal steel coolant pipe + tiny cyan indicator LED
    pipe_y = S - 78
    d.line((0, pipe_y, S, pipe_y), fill=_rgba("#1A2738"), width=24)
    d.line((0, pipe_y, S, pipe_y), fill=_rgba("#6B84A0"), width=14)
    d.line((0, pipe_y - 4, S, pipe_y - 4), fill=_rgba("#AEC4DC"), width=4)
    # Small glowing cyan bulkhead status strip on right panel
    d.rounded_rectangle((368, split_y + 52, 444, split_y + 68), radius=4, fill=_rgba("#22E3FF"), outline=INK, width=4)

    # Heavy dark baseboard trim + crisp bottom contact shadow
    d.rectangle((0, S - 36, S, S), fill=_rgba("#1D2B3E"), outline=INK, width=6)
    d.line((0, S - 36, S, S - 36), fill=_rgba("#7E97B3"), width=5)
    return im


def make_door(locked: bool = False) -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im, "RGBA")
    # Heavy titanium bulkhead door jamb
    d.rectangle((18, 12, S - 18, S - 12), fill=_rgba("#263952"), outline=INK, width=12)
    # Textured sliding bulkhead blast leaves with recessed ridges
    for x0, x1 in ((42, S // 2 - 8), (S // 2 + 8, S - 42)):
        d.rectangle((x0, 34, x1, S - 34), fill=_rgba("#6E86A1"), outline=INK, width=9)
        d.line((x0 + 12, 44, x1 - 12, 44), fill=_rgba("#B8CDE3"), width=6)
        d.rounded_rectangle((x0 + 22, 112, x1 - 22, S - 112), radius=8, fill=_rgba("#506882"), outline=_rgba("#25364D"), width=6)
    led = _rgba("#E63956") if locked else _rgba("#22E3FF")
    d.rectangle((S // 2 - 14, 42, S // 2 + 14, S - 42), fill=_rgba("#101A2B"))
    d.line((S // 2, 54, S // 2, S - 54), fill=led, width=14)
    d.ellipse((S // 2 - 36, S // 2 - 36, S // 2 + 36, S // 2 + 36), fill=_rgba("#162438"), outline=INK, width=10)
    d.ellipse((S // 2 - 18, S // 2 - 18, S // 2 + 18, S // 2 + 18), fill=led)
    return im


def make_airlock() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#1E2C40"))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), fill=_rgba("#F2B134"), outline=INK, width=12)
    for off in range(-S, S * 2, 84):
        d.polygon([(off, 0), (off + 42, 0), (off - S + 42, S), (off - S, S)], fill=_rgba("#162336"))
    _draw_chamfer_rect(d, (50, 50, S - 50, S - 50), 34, fill=_rgba("#4B617A"), outline=INK, width=14)
    _draw_chamfer_rect(d, (104, 104, S - 104, S - 104), 22, fill=_rgba("#6D849E"), outline=INK, width=10)
    d.ellipse((S // 2 - 48, S // 2 - 48, S // 2 + 48, S // 2 + 48), fill=_rgba("#24374F"), outline=INK, width=10)
    d.ellipse((S // 2 - 20, S // 2 - 20, S // 2 + 20, S // 2 + 20), fill=_rgba("#F2B134"))
    return im


def make_reactor() -> Image.Image:
    im = make_floor_engine()
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (26, 26, S - 26, S - 26), 80, fill=_rgba("#1A283D"), outline=INK, width=14)
    # Soft cyan plasma bloom halo
    d.ellipse((62, 62, S - 62, S - 62), fill=_rgba("#0C4E69"), outline=INK, width=12)
    d.ellipse((106, 106, S - 106, S - 106), fill=_rgba("#22E3FF"), outline=_rgba("#A8F8FF"), width=10)
    d.ellipse((168, 168, S - 168, S - 168), fill=_rgba("#EAFBFF"))
    for ang in (0, 90, 180, 270):
        rad = math.radians(ang)
        cx = int(S // 2 + math.cos(rad) * 172)
        cy = int(S // 2 + math.sin(rad) * 172)
        d.rounded_rectangle((cx - 34, cy - 34, cx + 34, cy + 34), radius=10, fill=_rgba("#DCE6F0"), outline=INK, width=10)
    return im


def make_thruster() -> Image.Image:
    im = make_floor_engine()
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle((70, 44, S - 20, S - 44), radius=24, fill=_rgba("#263A54"), outline=INK, width=14)
    d.rectangle((20, 82, 134, S - 82), fill=_rgba("#162336"), outline=INK, width=12)
    d.rectangle((26, 114, 88, S - 114), fill=_rgba("#22E3FF"))
    d.rectangle((26, 156, 66, S - 156), fill=_rgba("#D6FCFF"))
    for y in range(92, S - 92, 64):
        d.rounded_rectangle((160, y, S - 54, y + 32), radius=8, fill=_rgba("#607794"), outline=INK, width=8)
    return im


def make_cockpit_helm() -> Image.Image:
    im = make_floor_cockpit()
    d = ImageDraw.Draw(im, "RGBA")
    pts = [(216, 44), (434, 80), (468, 256), (434, 432), (216, 468), (174, 390), (266, 360), (294, 256), (266, 152), (174, 122)]
    d.polygon(pts, fill=_rgba("#1A2A42"), outline=INK)
    d.line(pts + [pts[0]], fill=INK, width=14, joint="curve")
    d.polygon([(310, 120), (406, 144), (420, 232), (324, 232)], fill=_rgba("#22E3FF"), outline=INK)
    d.polygon([(324, 280), (420, 280), (406, 368), (310, 392)], fill=_rgba("#22E3FF"), outline=INK)
    d.rounded_rectangle((52, 170, 198, 342), radius=32, fill=_rgba("#384E6B"), outline=INK, width=12)
    d.rounded_rectangle((70, 192, 140, 320), radius=18, fill=_rgba("#5A7596"), outline=INK, width=8)
    return im


def make_console() -> Image.Image:
    """Slim wall-hugging tactical terminal sprite (transparent bottom half so it sits naturally on deck!)."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Floor contact drop shadow
    d.rounded_rectangle((56, 42, S - 44, 244), radius=24, fill=(6, 12, 22, 110))
    # Slim beveled metal desk/console unit hugging the upper half of the tile
    d.rounded_rectangle((52, 24, S - 52, 222), radius=22, fill=_rgba("#1C2E47"), outline=INK, width=14)
    d.line((80, 36, S - 80, 36), fill=_rgba("#6F8AA8"), width=6)
    # Glowing crisp cyan holo display screen
    d.rounded_rectangle((84, 54, 318, 168), radius=10, fill=_rgba("#143B54"), outline=INK, width=9)
    d.rounded_rectangle((96, 66, 306, 156), radius=6, fill=_rgba("#22E3FF"))
    d.line((112, 94, 286, 94), fill=_rgba("#D6FCFF"), width=9)
    d.line((112, 126, 232, 126), fill=_rgba("#0C4E69"), width=9)
    # Compact side keypad & status LEDs
    d.rounded_rectangle((336, 54, S - 78, 168), radius=10, fill=_rgba("#121D2E"), outline=INK, width=8)
    d.ellipse((358, 74, 396, 112), fill=_rgba("#F2B134"))
    d.ellipse((358, 124, 396, 162), fill=_rgba("#3CE89E"))
    return im


def make_passenger_seat() -> Image.Image:
    """Compact ergonomic sci-fi cabin seat (transparent backdrop so floor flows cleanly underneath!)."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle((106, 96, S - 92, S - 92), radius=34, fill=(6, 12, 22, 105))
    d.rounded_rectangle((100, 78, S - 100, S - 108), radius=34, fill=_rgba("#2B415C"), outline=INK, width=13)
    d.rounded_rectangle((124, 158, S - 124, S - 128), radius=22, fill=_rgba("#4B6787"), outline=INK, width=9)
    d.rounded_rectangle((136, 94, S - 136, 142), radius=14, fill=_rgba("#22E3FF"), outline=INK, width=8)
    d.rounded_rectangle((78, 154, 122, S - 124), radius=12, fill=_rgba("#DCE6F0"), outline=INK, width=9)
    d.rounded_rectangle((S - 122, 154, S - 78, S - 124), radius=12, fill=_rgba("#DCE6F0"), outline=INK, width=9)
    return im


def make_bot_dock() -> Image.Image:
    im = make_floor_standard(True)
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (50, 50, S - 50, S - 50), 68, fill=_rgba("#18273D"), outline=INK, width=14)
    d.ellipse((112, 112, S - 112, S - 112), fill=_rgba("#122033"), outline=_rgba("#3CE89E"), width=18)
    d.ellipse((188, 188, S - 188, S - 188), fill=_rgba("#3CE89E"), outline=INK, width=10)
    return im


def make_animal_cage_tile() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle((48, 48, S - 48, S - 48), radius=26, fill=_rgba("#203047"), outline=INK, width=14)
    d.ellipse((114, 130, S - 114, S - 110), fill=_rgba("#3E526B"), outline=INK, width=8)
    d.ellipse((178, 174, 336, 330), fill=_rgba("#C9D6E3"), outline=INK, width=10)
    d.ellipse((212, 204, 304, 294), fill=_rgba("#F2B134"))
    for x in range(110, S - 90, 68):
        d.line((x, 62, x, S - 62), fill=_rgba("#DCE6F0"), width=12)
    d.rounded_rectangle((204, S - 82, 308, S - 34), radius=10, fill=_rgba("#F2B134"), outline=INK, width=10)
    return im


# --- NEW BUILDABLE INTERIOR & EXTERNAL HULL ATTACHMENT MODULE SPRITES ---

def make_module_dummy_tank() -> Image.Image:
    """Dummy Coolant Tank (GDD Addendum 2.1): Explains hidden void volume in customs scans!"""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle((46, 56, S - 46, S - 56), radius=34, fill=_rgba("#384E69"), outline=INK, width=14)
    # Twin cylindrical titanium coolant canisters
    for y0 in (86, 274):
        d.rounded_rectangle((74, y0, S - 74, y0 + 150), radius=60, fill=_rgba("#DCE6F0"), outline=INK, width=12)
        d.rectangle((146, y0 + 6, 204, y0 + 144), fill=_rgba("#22E3FF"), outline=INK, width=8)
        d.rectangle((S - 204, y0 + 6, S - 146, y0 + 144), fill=_rgba("#22E3FF"), outline=INK, width=8)
        d.line((100, y0 + 36, S - 100, y0 + 36), fill=(255, 255, 255, 180), width=10)
    return im


def make_module_aux_reactor() -> Image.Image:
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (54, 54, S - 54, S - 54), 56, fill=_rgba("#22344D"), outline=INK, width=14)
    d.ellipse((116, 116, S - 116, S - 116), fill=_rgba("#FF3E8A"), outline=INK, width=12)
    d.ellipse((168, 168, S - 168, S - 168), fill=_rgba("#22E3FF"), outline=INK, width=8)
    d.ellipse((212, 212, S - 212, S - 212), fill=_rgba("#FFFFFF"))
    return im


def make_ext_sensor_array() -> Image.Image:
    """External Long-Range Sensor Dish Pod (+450m Sensor Radius!)."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (72, 92, S - 72, S - 92), 42, fill=_rgba("#263A57"), outline=INK, width=14)
    # Wide titanium radar dish + glowing cyan emitter ring
    d.ellipse((104, 104, S - 104, S - 104), fill=_rgba("#DCE6F0"), outline=INK, width=14)
    d.ellipse((158, 158, S - 158, S - 158), fill=_rgba("#162942"), outline=_rgba("#22E3FF"), width=14)
    d.ellipse((214, 214, S - 214, S - 214), fill=_rgba("#22E3FF"))
    # Twin side telemetry fins
    d.rounded_rectangle((28, 216, 118, 296), radius=10, fill=_rgba("#F2B134"), outline=INK, width=10)
    d.rounded_rectangle((S - 118, 216, S - 28, 296), radius=10, fill=_rgba("#F2B134"), outline=INK, width=10)
    return im


def make_ext_booster_pod() -> Image.Image:
    """External Auxiliary Booster Thruster Pod (+1400 kN Thrust, shifts CoM!)."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    pts = [(90, 92), (430, 128), (476, 256), (430, 384), (90, 420), (54, 340), (54, 172)]
    d.polygon(pts, fill=_rgba("#DCE6F0"), outline=INK)
    d.line(pts + [pts[0]], fill=INK, width=14, joint="curve")
    d.rectangle((146, 146, 376, 366), fill=_rgba("#223857"), outline=INK, width=12)
    d.rectangle((176, 224, 386, 288), fill=_rgba("#F2B134"), outline=INK, width=8)
    # Left exhaust glow nozzle
    d.rounded_rectangle((24, 148, 104, 364), radius=16, fill=_rgba("#122036"), outline=INK, width=12)
    d.rectangle((34, 176, 78, 336), fill=_rgba("#22E3FF"))
    return im


def make_ext_turret_pod() -> Image.Image:
    """External Twin Point-Defense Turret Mount."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Armored octagonal turret ring
    _draw_chamfer_rect(d, (82, 82, 344, S - 82), 54, fill=_rgba("#2C425E"), outline=INK, width=14)
    d.ellipse((116, 116, 310, S - 116), fill=_rgba("#DCE6F0"), outline=INK, width=12)
    # Twin forward cannon barrels pointing right (+X)
    d.rounded_rectangle((260, 168, 484, 222), radius=10, fill=_rgba("#4B627D"), outline=INK, width=12)
    d.rounded_rectangle((260, 290, 484, 344), radius=10, fill=_rgba("#4B627D"), outline=INK, width=12)
    # Crimson optics sensor dome
    d.ellipse((178, 220, 248, 290), fill=_rgba("#E63956"), outline=INK, width=10)
    return im


def make_ext_spoofer_pod() -> Image.Image:
    """External Transponder Spoofer & Chaff Pod."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    _draw_chamfer_rect(d, (56, 76, S - 56, S - 76), 44, fill=_rgba("#1E2540"), outline=INK, width=14)
    _draw_chamfer_rect(d, (112, 126, S - 112, S - 126), 24, fill=_rgba("#2E3B5E"), outline=_rgba("#FF3E8A"), width=10)
    for cx in (176, 256, 336):
        d.ellipse((cx - 26, 230, cx + 26, 282), fill=_rgba("#FF3E8A"), outline=INK, width=8)
    return im


# --- CARGO CRATES ---

def make_cargo_crate(primary: str, accent: str, style: str = "standard") -> Image.Image:
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    if style == "external_pod":
        _draw_chamfer_rect(d, (22, 36, S - 22, S - 36), 46, fill=_rgba("#DCE6F0"), outline=INK, width=16)
        _draw_chamfer_rect(d, (70, 72, S - 70, S - 72), 26, fill=_rgba(primary), outline=INK, width=12)
        d.rounded_rectangle((12, 150, 68, S - 150), radius=12, fill=_rgba("#243957"), outline=INK, width=12)
        d.rounded_rectangle((S - 68, 150, S - 12, S - 150), radius=12, fill=_rgba("#243957"), outline=INK, width=12)
        d.rectangle((126, 144, S - 126, 198), fill=_rgba(accent), outline=INK, width=10)
        d.rectangle((126, S - 198, S - 126, S - 144), fill=_rgba(accent), outline=INK, width=10)
        return im

    d.rounded_rectangle((66, 82, S - 46, S - 36), radius=30, fill=(5, 10, 20, 115))
    _draw_chamfer_rect(d, (54, 54, S - 54, S - 54), 34, fill=_rgba(primary), outline=INK, width=16)
    d.line((96, 74, S - 96, 74), fill=(255, 255, 255, 175), width=12)
    _draw_chamfer_rect(d, (110, 110, S - 110, S - 110), 20, fill=_rgba("#1C2D45"), outline=INK, width=12)

    if style == "med":
        d.rectangle((224, 144, 288, S - 144), fill=_rgba(accent), outline=INK, width=8)
        d.rectangle((144, 224, S - 144, 288), fill=_rgba(accent), outline=INK, width=8)
    elif style == "coil":
        for y in (154, 226, 298):
            d.rounded_rectangle((142, y, S - 142, y + 46), radius=16, fill=_rgba(accent), outline=INK, width=8)
    elif style == "booze":
        for cx in (186, 256, 326):
            for cy in (198, 312):
                d.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), fill=_rgba(accent), outline=INK, width=8)
                d.ellipse((cx - 12, cy - 12, cx + 12, cy + 12), fill=_rgba("#FFF1C2"))
    elif style == "data":
        for x in (150, 214, 278, 342):
            d.rounded_rectangle((x - 20, 146, x + 20, S - 146), radius=8, fill=_rgba(accent), outline=INK, width=8)
    elif style == "ai_shard":
        d.polygon([(256, 134), (356, 256), (256, 378), (156, 256)], fill=_rgba(accent), outline=INK)
        d.polygon([(256, 178), (316, 256), (256, 334), (196, 256)], fill=_rgba("#FFD6EC"))
    elif style == "bot_head":
        d.rounded_rectangle((164, 168, 348, 344), radius=46, fill=_rgba("#DCE6F0"), outline=INK, width=12)
        d.rounded_rectangle((192, 224, 320, 286), radius=16, fill=_rgba("#0B1220"), outline=INK, width=8)
        d.ellipse((212, 240, 242, 270), fill=_rgba(accent))
        d.ellipse((270, 240, 300, 270), fill=_rgba(accent))

    _draw_rivets(d, [(86, 86), (S - 86, 86), (86, S - 86), (S - 86, S - 86)], r=9, fill=_rgba("#DCE6F0"))
    return im


def generate_all() -> None:
    tiles = {
        "floor_standard": make_floor_standard(False),
        "floor_alt": make_floor_standard(True),
        "corridor": make_floor_corridor(),
        "floor_engine": make_floor_engine(),
        "floor_cockpit": make_floor_cockpit(),
        "floor_secret": make_floor_secret(),
        "hidden_hatch": make_hidden_hatch(),
        "wall_outer": make_wall_top(True),
        "wall_inner": make_wall_top(False),
        "wall_z34_outer": make_wall_z34(True),
        "wall_z34_inner": make_wall_z34(False),
        "door_open": make_door(False),
        "door_locked": make_door(True),
        "airlock": make_airlock(),
        "reactor": make_reactor(),
        "thruster": make_thruster(),
        "cockpit_helm": make_cockpit_helm(),
        "console": make_console(),
        "passenger_seat": make_passenger_seat(),
        "bot_dock": make_bot_dock(),
        "animal_cage": make_animal_cage_tile(),
    }
    for name, img in tiles.items():
        _save(img, OUT_TILES / f"{name}.png")

    props = {
        "legal_med_supplies": make_cargo_crate("#DCE6F0", "#3CE89E", "med"),
        "legal_reactor_coils": make_cargo_crate("#4B698C", "#22E3FF", "coil"),
        "grey_unmarked_booze": make_cargo_crate("#3B4D66", "#F2B134", "booze"),
        "contra_data_cores": make_cargo_crate("#222F45", "#E63956", "data"),
        "contra_ai_shards": make_cargo_crate("#1D1B38", "#FF3E8A", "ai_shard"),
        "heavy_ore_pod": make_cargo_crate("#314663", "#F2B134", "external_pod"),
        "spare_bot_head": make_cargo_crate("#2C4566", "#22E3FF", "bot_head"),
    }
    for name, img in props.items():
        _save(img, OUT_PROPS / f"{name}.png")

    modules = {
        "dummy_coolant_tank": make_module_dummy_tank(),
        "aux_reactor_cell": make_module_aux_reactor(),
        "sensor_array_pod": make_ext_sensor_array(),
        "aux_thruster_pod": make_ext_booster_pod(),
        "point_defense_turret": make_ext_turret_pod(),
        "chaff_spoofer_pod": make_ext_spoofer_pod(),
    }
    for name, img in modules.items():
        _save(img, OUT_MODULES / f"{name}.png")

    print(f"Upgraded {len(tiles)} interior tiles, {len(props)} cargo props, and {len(modules)} ship modules.")


if __name__ == "__main__":
    generate_all()
