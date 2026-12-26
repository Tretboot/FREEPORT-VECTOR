"""4x-Supersampled Clean Neo-Anime Interior Deck Tileset & Cargo Prop Generator.

Generates razor-sharp 128x128 px (rendered at 512x512 and Lanczos-downsampled)
interior ship tiles and transparent cargo/interactable props matching the locked
Style A + Style C Clean Neo-Anime aesthetic (crisp #0B1220 ink outlines, cool
titanium/slate blues, electric cyan & frontier gold tactical accents, ZERO brown).

All output paths are modular PNGs in `godot_project/assets/tilesets/interior/`
and `godot_project/assets/sprites/props/` so future Nano Banana replacements drop in
with zero code changes.
"""

from __future__ import annotations

from pathlib import Path
import math
from PIL import Image, ImageDraw

OUT_TILES = Path("godot_project/assets/tilesets/interior")
OUT_PROPS = Path("godot_project/assets/sprites/props")

S = 512  # 4x supersample canvas -> downsampled to 128x128!
OUT_SZ = 128
INK = (11, 18, 32, 255)  # #0B1220


def _rgba(hex_str: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def _save(img: Image.Image, path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    small = img.resize((OUT_SZ, OUT_SZ), Image.Resampling.LANCZOS)
    small.save(path, "PNG")
    return path


def _draw_chamfer_rect(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], ch: int, fill, outline=INK, width: int = 12):
    x0, y0, x1, y1 = box
    pts = [
        (x0 + ch, y0), (x1 - ch, y0),
        (x1, y0 + ch), (x1, y1 - ch),
        (x1 - ch, y1), (x0 + ch, y1),
        (x0, y1 - ch), (x0, y0 + ch),
    ]
    draw.polygon(pts, fill=fill)
    if outline is not None and width > 0:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def _draw_rivets(draw: ImageDraw.ImageDraw, pts: list[tuple[int, int]], r: int = 7, fill=_rgba("#4B627D")):
    for cx, cy in pts:
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=INK, width=4)


def make_floor_standard(alt: bool = False) -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#9FB4C9" if not alt else "#8FA7BF"))
    d = ImageDraw.Draw(im)
    # Recessed outer seam border
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#4E647D"), width=12)
    # Subtle top-left highlight & bottom-right bevel shadow
    d.line((10, 10, S - 10, 10), fill=_rgba("#C6D7E8"), width=8)
    d.line((10, 10, 10, S - 10), fill=_rgba("#BDD0E3"), width=8)
    d.line((10, S - 10, S - 10, S - 10), fill=_rgba("#6A8099"), width=8)
    d.line((S - 10, 10, S - 10, S - 10), fill=_rgba("#6A8099"), width=8)

    if not alt:
        # Clean inner deck panel with corner chamfers
        _draw_chamfer_rect(d, (46, 46, S - 46, S - 46), 28, fill=_rgba("#ACC0D4"), outline=_rgba("#5D748F"), width=8)
        d.line((78, 54, S - 78, 54), fill=_rgba("#D2E0EE"), width=6)
        _draw_rivets(d, [(32, 32), (S - 32, 32), (32, S - 32), (S - 32, S - 32)], r=8)
    else:
        # Recessed industrial metal grating strips
        _draw_chamfer_rect(d, (40, 40, S - 40, S - 40), 20, fill=_rgba("#6A7F96"), outline=_rgba("#384B63"), width=10)
        for y in range(74, S - 64, 48):
            d.rounded_rectangle((68, y, S - 68, y + 22), radius=8, fill=_rgba("#304259"), outline=_rgba("#1B283B"), width=5)
            d.line((76, y + 26, S - 76, y + 26), fill=_rgba("#AFC3D6"), width=4)
        _draw_rivets(d, [(28, 28), (S - 28, 28), (28, S - 28), (S - 28, S - 28)], r=7)
    return im


def make_floor_engine() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#465970"))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#202E42"), width=14)
    # Recessed cable trench running horizontally
    d.rectangle((14, 196, S - 14, 316), fill=_rgba("#1E2C40"), outline=INK, width=8)
    # Cyan & gold conduits inside glass-covered trench
    d.line((14, 232, S - 14, 232), fill=_rgba("#22E3FF"), width=14)
    d.line((14, 278, S - 14, 278), fill=_rgba("#F2B134"), width=12)
    # Ribbed steel cover bars
    for x in range(44, S - 20, 76):
        d.rectangle((x, 190, x + 24, 322), fill=_rgba("#6E839C"), outline=INK, width=6)
    # Top/bottom ribbed plates
    for y0 in (28, 344):
        _draw_chamfer_rect(d, (32, y0, S - 32, y0 + 136), 18, fill=_rgba("#586E87"), outline=_rgba("#26364D"), width=8)
    return im


def make_floor_cockpit() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#1C2F47"))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#0F1B2C"), width=14)
    _draw_chamfer_rect(d, (38, 38, S - 38, S - 38), 24, fill=_rgba("#243A57"), outline=_rgba("#38587D"), width=8)
    # Subtle glowing cyan deck guide rails
    d.line((58, 72, S - 58, 72), fill=_rgba("#22E3FF", 190), width=8)
    d.line((58, S - 72, S - 58, S - 72), fill=_rgba("#22E3FF", 190), width=8)
    return im


def make_floor_secret() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#211D38"))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#121024"), width=12)
    # Stealth diagonal ribbing
    for off in range(-S, S * 2, 64):
        d.line((off, 0, off + S, S), fill=_rgba("#2E284D"), width=18)
    d.rectangle((26, 26, S - 26, S - 26), outline=_rgba("#FF3E8A", 110), width=6)
    return im


def make_hidden_hatch() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im)
    # Looks like standard floor, with recessed smugglers' latch seam & faint amber pin
    _draw_chamfer_rect(d, (76, 76, S - 76, S - 76), 24, fill=_rgba("#9DB2C7"), outline=_rgba("#2C3E54"), width=10)
    d.rectangle((S // 2 - 42, 82, S // 2 + 42, 114), fill=_rgba("#31445C"), outline=INK, width=6)
    d.ellipse((S - 116, S - 116, S - 88, S - 88), fill=_rgba("#F2B134"), outline=INK, width=5)
    return im


def make_wall_top(outer: bool = False) -> Image.Image:
    base = "#223652" if outer else "#1C2A3E"
    im = Image.new("RGBA", (S, S), _rgba(base))
    d = ImageDraw.Draw(im)
    if outer:
        # Clean titanium-white outer hull trim bevel
        d.rectangle((0, 0, S - 1, S - 1), fill=_rgba("#263D5E"), outline=INK, width=16)
        _draw_chamfer_rect(d, (28, 28, S - 28, S - 28), 22, fill=_rgba("#DCE6F0"), outline=INK, width=12)
        _draw_chamfer_rect(d, (88, 88, S - 88, S - 88), 16, fill=_rgba("#2C4569"), outline=INK, width=10)
    else:
        d.rectangle((0, 0, S - 1, S - 1), fill=_rgba("#1B293D"), outline=INK, width=14)
        _draw_chamfer_rect(d, (32, 32, S - 32, S - 32), 18, fill=_rgba("#293C57"), outline=_rgba("#4D6787"), width=8)
    return im


def make_wall_z34(outer: bool = False) -> Image.Image:
    """Zelda-3/4 style wall tile: top armor cap (top 58%) + vertical south inner bulkhead face (bottom 42%)."""
    im = Image.new("RGBA", (S, S), _rgba("#1C2A3E"))
    d = ImageDraw.Draw(im)
    split_y = int(S * 0.56)

    # Top cap
    cap_col = "#DCE6F0" if outer else "#263954"
    d.rectangle((0, 0, S - 1, split_y), fill=_rgba(cap_col), outline=INK, width=14)
    if outer:
        d.rectangle((28, 24, S - 28, split_y - 26), fill=_rgba("#223B61"), outline=INK, width=10)
    else:
        d.line((18, 22, S - 18, 22), fill=_rgba("#4E698A"), width=8)

    # South vertical beveled wall face (classic Zelda-3/4 room depth!)
    d.rectangle((0, split_y, S - 1, S - 1), fill=_rgba("#435A75"), outline=INK, width=14)
    d.line((14, split_y + 10, S - 14, split_y + 10), fill=_rgba("#7E97B3"), width=10)
    # Recessed horizontal wall panel & subtle pipe
    d.rounded_rectangle((36, split_y + 34, S - 36, S - 46), radius=12, fill=_rgba("#324761"), outline=INK, width=8)
    d.line((44, split_y + 78, S - 44, split_y + 78), fill=_rgba("#5D7796"), width=12)
    # Floor ambient occlusion shadow along bottom edge
    d.rectangle((0, S - 26, S, S), fill=_rgba("#131D2E"))
    return im


def make_door(locked: bool = False) -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im)
    # Heavy bulkhead door frame
    d.rectangle((24, 18, S - 24, S - 18), fill=_rgba("#2B3F59"), outline=INK, width=14)
    # Split sliding leaves
    d.rectangle((48, 38, S // 2 - 8, S - 38), fill=_rgba("#677E99"), outline=INK, width=10)
    d.rectangle((S // 2 + 8, 38, S - 48, S - 38), fill=_rgba("#677E99"), outline=INK, width=10)
    # Center glowing seam & lock LED
    led = _rgba("#E63956") if locked else _rgba("#22E3FF")
    d.rectangle((S // 2 - 14, 48, S // 2 + 14, S - 48), fill=_rgba("#121D2E"))
    d.line((S // 2, 62, S // 2, S - 62), fill=led, width=14)
    d.ellipse((S // 2 - 34, S // 2 - 34, S // 2 + 34, S // 2 + 34), fill=_rgba("#162438"), outline=INK, width=10)
    d.ellipse((S // 2 - 18, S // 2 - 18, S // 2 + 18, S // 2 + 18), fill=led)
    return im


def make_airlock() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#1E2C40"))
    d = ImageDraw.Draw(im)
    # Hazard chevron border in Frontier Gold & Navy
    d.rectangle((0, 0, S - 1, S - 1), fill=_rgba("#F2B134"), outline=INK, width=12)
    for off in range(-S, S * 2, 88):
        d.polygon([(off, 0), (off + 44, 0), (off - S + 44, S), (off - S, S)], fill=_rgba("#162336"))
    # Inner steel airlock pressure hatch
    _draw_chamfer_rect(d, (54, 54, S - 54, S - 54), 34, fill=_rgba("#4B617A"), outline=INK, width=14)
    _draw_chamfer_rect(d, (108, 108, S - 108, S - 108), 22, fill=_rgba("#6D849E"), outline=INK, width=10)
    d.ellipse((S // 2 - 44, S // 2 - 44, S // 2 + 44, S // 2 + 44), fill=_rgba("#24374F"), outline=INK, width=10)
    d.ellipse((S // 2 - 18, S // 2 - 18, S // 2 + 18, S // 2 + 18), fill=_rgba("#F2B134"))
    return im


def make_reactor() -> Image.Image:
    im = make_floor_engine()
    d = ImageDraw.Draw(im)
    # Heavy octagonal containment ring
    _draw_chamfer_rect(d, (32, 32, S - 32, S - 32), 78, fill=_rgba("#1A283D"), outline=INK, width=16)
    # Glowing cyan plasma core rings
    d.ellipse((78, 78, S - 78, S - 78), fill=_rgba("#0C4E69"), outline=INK, width=12)
    d.ellipse((116, 116, S - 116, S - 116), fill=_rgba("#22E3FF"), outline=_rgba("#A8F8FF"), width=10)
    d.ellipse((174, 174, S - 174, S - 174), fill=_rgba("#EAFBFF"))
    # 4 containment clamps
    for ang in (0, 90, 180, 270):
        rad = math.radians(ang)
        cx = int(S // 2 + math.cos(rad) * 168)
        cy = int(S // 2 + math.sin(rad) * 168)
        d.rounded_rectangle((cx - 34, cy - 34, cx + 34, cy + 34), radius=10, fill=_rgba("#DCE6F0"), outline=INK, width=10)
    return im


def make_thruster() -> Image.Image:
    im = make_floor_engine()
    d = ImageDraw.Draw(im)
    # Left-facing heavy thruster manifold
    d.rounded_rectangle((74, 48, S - 24, S - 48), radius=24, fill=_rgba("#263A54"), outline=INK, width=16)
    d.rectangle((22, 86, 134, S - 86), fill=_rgba("#162336"), outline=INK, width=14)
    # Glowing cyan plasma exhaust throat on left
    d.rectangle((28, 118, 86, S - 118), fill=_rgba("#22E3FF"))
    d.rectangle((28, 160, 64, S - 160), fill=_rgba("#D6FCFF"))
    # Cooling fins
    for y in range(96, S - 96, 64):
        d.rounded_rectangle((164, y, S - 58, y + 32), radius=8, fill=_rgba("#607794"), outline=INK, width=8)
    return im


def make_cockpit_helm() -> Image.Image:
    im = make_floor_cockpit()
    d = ImageDraw.Draw(im)
    # Curved wrap-around helm desk facing right (+X)
    pts = [(220, 48), (430, 82), (464, 256), (430, 430), (220, 464), (176, 390), (268, 360), (294, 256), (268, 152), (176, 122)]
    d.polygon(pts, fill=_rgba("#1A2A42"), outline=INK)
    d.line(pts + [pts[0]], fill=INK, width=14, joint="curve")
    # Glowing cyan holographic flight displays
    d.polygon([(310, 122), (402, 146), (416, 232), (324, 232)], fill=_rgba("#22E3FF"), outline=INK)
    d.polygon([(324, 280), (416, 280), (402, 366), (310, 390)], fill=_rgba("#22E3FF"), outline=INK)
    # Pilot command chair on left
    d.rounded_rectangle((56, 174, 198, 338), radius=32, fill=_rgba("#384E6B"), outline=INK, width=12)
    d.rounded_rectangle((74, 196, 142, 316), radius=18, fill=_rgba("#5A7596"), outline=INK, width=8)
    return im


def make_console() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im)
    # Wall-hugging tactical console at top edge
    d.rounded_rectangle((44, 24, S - 44, 248), radius=24, fill=_rgba("#1E2F47"), outline=INK, width=14)
    # Glowing cyan monitor & gold status bar
    d.rounded_rectangle((78, 52, 310, 174), radius=12, fill=_rgba("#22E3FF"), outline=INK, width=10)
    d.line((102, 92, 280, 92), fill=_rgba("#D6FCFF"), width=10)
    d.line((102, 130, 234, 130), fill=_rgba("#0C4E69"), width=10)
    # Tactile keypad & switches on right
    d.rounded_rectangle((334, 54, S - 74, 174), radius=10, fill=_rgba("#121D2E"), outline=INK, width=8)
    d.ellipse((356, 76, 392, 112), fill=_rgba("#F2B134"))
    d.ellipse((356, 126, 392, 162), fill=_rgba("#3CE89E"))
    return im


def make_passenger_seat() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im)
    # Clean futuristic cabin seat facing south
    d.rounded_rectangle((78, 56, S - 78, S - 92), radius=36, fill=_rgba("#2E435E"), outline=INK, width=14)
    # Seat cushion
    d.rounded_rectangle((106, 144, S - 106, S - 118), radius=24, fill=_rgba("#4D6787"), outline=INK, width=10)
    # Cyan headrest stripe
    d.rounded_rectangle((116, 74, S - 116, 128), radius=16, fill=_rgba("#22E3FF"), outline=INK, width=8)
    # Armrests
    d.rounded_rectangle((56, 140, 108, S - 112), radius=14, fill=_rgba("#DCE6F0"), outline=INK, width=10)
    d.rounded_rectangle((S - 108, 140, S - 56, S - 112), radius=14, fill=_rgba("#DCE6F0"), outline=INK, width=10)
    return im


def make_bot_dock() -> Image.Image:
    im = make_floor_standard(True)
    d = ImageDraw.Draw(im)
    _draw_chamfer_rect(d, (54, 54, S - 54, S - 54), 68, fill=_rgba("#18273D"), outline=INK, width=14)
    d.ellipse((114, 114, S - 114, S - 114), fill=_rgba("#122033"), outline=_rgba("#3CE89E"), width=18)
    d.ellipse((188, 188, S - 188, S - 188), fill=_rgba("#3CE89E"), outline=INK, width=10)
    return im


def make_animal_cage_tile() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im)
    # Recessed titanium animal transport cage on deck
    d.rounded_rectangle((52, 52, S - 52, S - 52), radius=26, fill=_rgba("#203047"), outline=INK, width=14)
    # Soft cushion inside
    d.ellipse((116, 134, S - 116, S - 114), fill=_rgba("#3E526B"), outline=INK, width=8)
    # Cute curled amber-silver critter peeking inside
    d.ellipse((178, 176, 336, 332), fill=_rgba("#C9D6E3"), outline=INK, width=10)
    d.ellipse((212, 206, 304, 294), fill=_rgba("#F2B134"))
    # Top cage energy bars
    for x in range(112, S - 92, 68):
        d.line((x, 66, x, S - 66), fill=_rgba("#DCE6F0"), width=12)
    # Glowing amber magnetic latch on front
    d.rounded_rectangle((204, S - 82, 308, S - 36), radius=10, fill=_rgba("#F2B134"), outline=INK, width=10)
    return im


# --- TRANSPARENT CARGO & PROP SPRITES (128x128) ---

def make_cargo_crate(primary: str, accent: str, style: str = "standard") -> Image.Image:
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if style == "external_pod":
        # Oversized armored external mag-clamp shipping pod
        _draw_chamfer_rect(d, (24, 38, S - 24, S - 38), 46, fill=_rgba("#DCE6F0"), outline=INK, width=16)
        _draw_chamfer_rect(d, (72, 74, S - 72, S - 74), 26, fill=_rgba(primary), outline=INK, width=12)
        # Heavy magnetic clamp rails on left/right
        d.rounded_rectangle((14, 152, 68, S - 152), radius=12, fill=_rgba("#243957"), outline=INK, width=12)
        d.rounded_rectangle((S - 68, 152, S - 14, S - 152), radius=12, fill=_rgba("#243957"), outline=INK, width=12)
        d.rectangle((128, 146, S - 128, 198), fill=_rgba(accent), outline=INK, width=10)
        d.rectangle((128, S - 198, S - 128, S - 146), fill=_rgba(accent), outline=INK, width=10)
        return im

    # Drop shadow
    d.rounded_rectangle((66, 82, S - 46, S - 36), radius=30, fill=(5, 10, 20, 110))
    # Main crisp cel-shaded crate body
    _draw_chamfer_rect(d, (56, 56, S - 56, S - 56), 34, fill=_rgba(primary), outline=INK, width=16)
    # Specular top bevel highlight
    d.line((96, 76, S - 96, 76), fill=(255, 255, 255, 165), width=12)
    # Inner recessed frame
    _draw_chamfer_rect(d, (112, 112, S - 112, S - 112), 20, fill=_rgba("#1C2D45"), outline=INK, width=12)

    if style == "med":
        # Bright mint medical cross!
        d.rectangle((224, 144, 288, S - 144), fill=_rgba(accent), outline=INK, width=8)
        d.rectangle((144, 224, S - 144, 288), fill=_rgba(accent), outline=INK, width=8)
    elif style == "coil":
        # Glowing sky-blue reactor coil rings
        for y in (154, 226, 298):
            d.rounded_rectangle((142, y, S - 142, y + 46), radius=16, fill=_rgba(accent), outline=INK, width=8)
    elif style == "booze":
        # Amber bottles peeking through top grate
        for cx in (186, 256, 326):
            for cy in (198, 312):
                d.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), fill=_rgba(accent), outline=INK, width=8)
                d.ellipse((cx - 12, cy - 12, cx + 12, cy + 12), fill=_rgba("#FFF1C2"))
    elif style == "data":
        # Crimson encrypted data server blades
        for x in (150, 214, 278, 342):
            d.rounded_rectangle((x - 20, 146, x + 20, S - 146), radius=8, fill=_rgba(accent), outline=INK, width=8)
    elif style == "ai_shard":
        # Glowing neon-magenta crystal core
        d.polygon([(256, 134), (356, 256), (256, 378), (156, 256)], fill=_rgba(accent), outline=INK)
        d.polygon([(256, 178), (316, 256), (256, 334), (196, 256)], fill=_rgba("#FFD6EC"))
    elif style == "bot_head":
        # Cute spare robot head sitting inside open tech crate!
        d.rounded_rectangle((164, 168, 348, 344), radius=46, fill=_rgba("#DCE6F0"), outline=INK, width=12)
        d.rounded_rectangle((192, 224, 320, 286), radius=16, fill=_rgba("#0B1220"), outline=INK, width=8)
        d.ellipse((212, 240, 242, 270), fill=_rgba(accent))
        d.ellipse((270, 240, 300, 270), fill=_rgba(accent))

    _draw_rivets(d, [(86, 86), (S - 86, 86), (86, S - 86), (S - 86, S - 86)], r=9, fill=_rgba("#DCE6F0"))
    return im


def make_industrial_bot_portrait() -> Image.Image:
    """Crisp 4x-supersampled Neo-Anime Industrial Autonomous Robot bust for Paperdoll CharGen."""
    im = Image.new("RGBA", (768, 896), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = 384
    # Armored torso & shoulders
    torso = [(146, 550), (260, 476), (508, 476), (622, 550), (590, 886), (178, 886)]
    d.polygon(torso, fill=_rgba("#263A57"), outline=INK)
    d.line(torso + [torso[0]], fill=INK, width=14, joint="curve")
    # Titanium chest plate
    chest = [(216, 520), (552, 520), (520, 774), (248, 774)]
    d.polygon(chest, fill=_rgba("#DCE6F0"), outline=INK)
    d.line(chest + [chest[0]], fill=INK, width=12, joint="curve")
    # Cyan core & stripes
    d.ellipse((cx - 56, 600, cx + 56, 712), fill=_rgba("#122036"), outline=INK, width=10)
    d.ellipse((cx - 34, 622, cx + 34, 690), fill=_rgba("#22E3FF"))
    d.line((182, 574, 246, 754), fill=_rgba("#22E3FF"), width=18)
    d.line((586, 574, 522, 754), fill=_rgba("#22E3FF"), width=18)
    # Articulated neck
    d.rectangle((cx - 56, 404, cx + 56, 502), fill=_rgba("#1B2A40"), outline=INK, width=12)
    # Angular titanium head
    head = [(236, 174), (310, 128), (458, 128), (532, 174), (518, 386), (440, 434), (328, 434), (250, 386)]
    d.polygon(head, fill=_rgba("#DCE6F0"), outline=INK)
    d.line(head + [head[0]], fill=INK, width=14, joint="curve")
    # Dark glossy visor strip with twin glowing cyan optics
    d.rounded_rectangle((262, 232, 506, 326), radius=26, fill=_rgba("#0D1729"), outline=INK, width=10)
    d.rounded_rectangle((296, 256, 362, 302), radius=14, fill=_rgba("#22E3FF"))
    d.rounded_rectangle((406, 256, 472, 302), radius=14, fill=_rgba("#22E3FF"))
    # Side antenna fins
    d.rounded_rectangle((204, 224, 244, 344), radius=10, fill=_rgba("#263A57"), outline=INK, width=10)
    d.rounded_rectangle((524, 224, 564, 344), radius=10, fill=_rgba("#263A57"), outline=INK, width=10)
    d.line((544, 224, 558, 96), fill=_rgba("#DCE6F0"), width=12)
    d.ellipse((544, 78, 574, 108), fill=_rgba("#22E3FF"), outline=INK, width=6)
    return im.resize((384, 448), Image.Resampling.LANCZOS)


def generate_all() -> None:
    tiles = {
        "floor_standard": make_floor_standard(False),
        "floor_alt": make_floor_standard(True),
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

    bot_p = Path("godot_project/assets/portraits/bases/body_industrial_bot.png")
    bot_p.parent.mkdir(parents=True, exist_ok=True)
    make_industrial_bot_portrait().save(bot_p, "PNG")
    print(f"Generated {len(tiles)} interior tiles, {len(props)} cargo props, and industrial bot portrait.")


if __name__ == "__main__":
    generate_all()
