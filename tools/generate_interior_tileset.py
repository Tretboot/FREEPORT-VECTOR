"""Calm, High-Readability Style-A Architectural Deck & Wall Tileset + Blender Prop Ink Pass.

Replaces the noisy per-tile grid lines, harsh corridor bars, and distracting engine
zebra stripes with calm, cohesive, matte brushed-steel deck plates & sleek Zelda-3/4
bulkhead walls matching `style_a_clean_neo_anime_roof_zoom.jpg`, AND inks all 21 3D
Blender interior props/crates/modules with crisp `#0B1220` Clean Neo-Anime contours
and soft grounded contact drop-shadows!
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_TILES = Path("godot_project/assets/tilesets/interior")
OUT_PROPS = Path("godot_project/assets/sprites/props")
OUT_MODS = Path("godot_project/assets/sprites/modules")
TMP_NORM = Path("blender_assets/tmp_prop_normals")

S = 512
OUT_SZ = 128
INK = (11, 18, 32, 255)


def _rgba(hex_str: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def _save(img: Image.Image, path: Path, size: int = OUT_SZ) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    small = img.resize((size, size), Image.Resampling.LANCZOS)
    small.save(path, "PNG", optimize=True, compress_level=9)


def _soft_metal_grain(im: Image.Image, strength: int = 4) -> None:
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(0, S, 24):
        col = (255, 255, 255, strength) if (y // 24) % 2 == 0 else (10, 18, 32, strength + 2)
        d.line((0, y, S, y), fill=col, width=4)


# --- CALM, CLEAN STYLE-A ARCHITECTURAL DECK & WALL TILES ---

def make_floor_standard(alt: bool = False) -> Image.Image:
    """Ultra-calm matte brushed-steel room deck (matches Style-A's clean interior clarity!)."""
    im = Image.new("RGBA", (S, S), _rgba("#677A90" if not alt else "#62758B"))
    _soft_metal_grain(im, strength=3)
    d = ImageDraw.Draw(im, "RGBA")
    # Whisper-soft panel seam (NO dark cage border!)
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#55687D", 110), width=4)
    d.line((4, 4, S - 4, 4), fill=_rgba("#8CA1B8", 70), width=3)
    d.line((4, 4, 4, S - 4), fill=_rgba("#8398AF", 55), width=3)
    if alt:
        # Subtle recessed inspection hatch seam (low contrast — zero visual clutter!)
        d.rounded_rectangle((72, 72, S - 72, S - 72), radius=18, fill=_rgba("#5E7085"), outline=_rgba("#4C5E73", 135), width=4)
        d.line((96, 86, S - 96, 86), fill=_rgba("#7E93AA", 90), width=3)
    return im


def make_floor_corridor() -> Image.Image:
    """Sleek, continuous dark-navy steel corridor deck (NO jail-bar horizontal ribs!)."""
    im = Image.new("RGBA", (S, S), _rgba("#3A4D64"))
    _soft_metal_grain(im, strength=4)
    d = ImageDraw.Draw(im, "RGBA")
    # Very subtle longitudinal panel bevels so corridors flow smoothly room-to-room
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#2C3D52", 100), width=4)
    d.rectangle((0, 44, S, S - 44), fill=_rgba("#435770"))
    d.line((0, 44, S, 44), fill=_rgba("#5D7491", 115), width=4)
    d.line((0, S - 44, S, S - 44), fill=_rgba("#28384D", 130), width=4)
    # Faint central metallic walkway seam
    d.line((0, S // 2, S, S // 2), fill=_rgba("#32445A", 110), width=4)
    return im


def make_floor_engine() -> Image.Image:
    """Calm grounded gunmetal engineering deck (NO blinding cyan/magenta zebra stripes!)."""
    im = Image.new("RGBA", (S, S), _rgba("#3D4E63"))
    _soft_metal_grain(im, strength=4)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#2B3A4D", 130), width=5)
    # Clean recessed industrial deck plating with subtle vented center panel
    d.rounded_rectangle((36, 36, S - 36, S - 36), radius=16, fill=_rgba("#45576D"), outline=_rgba("#2F4054", 140), width=4)
    d.line((52, 46, S - 52, 46), fill=_rgba("#6A7F99", 90), width=3)
    # Quiet low-contrast sub-floor grating slots
    for y in range(156, S - 140, 48):
        d.rounded_rectangle((96, y, S - 96, y + 18), radius=6, fill=_rgba("#2F3F52"))
    return im


def make_floor_cockpit() -> Image.Image:
    """Clean, refined deep-slate command bridge floor."""
    im = Image.new("RGBA", (S, S), _rgba("#2E4159"))
    _soft_metal_grain(im, strength=4)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#213146", 120), width=4)
    d.rounded_rectangle((30, 30, S - 30, S - 30), radius=18, fill=_rgba("#354B66"), outline=_rgba("#486485", 100), width=4)
    return im


def make_floor_secret() -> Image.Image:
    im = Image.new("RGBA", (S, S), _rgba("#26213D"))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#18142B"), width=6)
    for off in range(-S, S * 2, 72):
        d.line((off, 0, off + S, S), fill=_rgba("#312B4F"), width=12)
    return im


def make_hidden_hatch() -> Image.Image:
    im = make_floor_standard(False)
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle((62, 62, S - 62, S - 62), radius=20, fill=_rgba("#72869C"), outline=_rgba("#36495E"), width=9)
    d.rounded_rectangle((S // 2 - 44, 78, S // 2 + 44, 112), radius=8, fill=_rgba("#2D4057"), outline=INK, width=5)
    d.ellipse((S - 114, S - 114, S - 84, S - 84), fill=_rgba("#F2B134"), outline=INK, width=5)
    return im


def make_wall_top(outer: bool = False) -> Image.Image:
    """Clean, uncluttered beveled titanium-slate outer wall top cap (matching Style-A!)."""
    base = "#3A4E66" if outer else "#32445A"
    im = Image.new("RGBA", (S, S), _rgba(base))
    _soft_metal_grain(im, strength=4)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, S - 1, S - 1), outline=_rgba("#233245", 130), width=5)
    d.rounded_rectangle((30, 30, S - 30, S - 30), radius=16, fill=_rgba("#435872" if outer else "#3A4E66"), outline=_rgba("#2A3B50", 120), width=5)
    d.line((52, 42, S - 52, 42), fill=_rgba("#7790AC", 125), width=4)
    return im


def make_wall_z34(outer: bool = False) -> Image.Image:
    """Sleek, clean Zelda-3/4 North Bulkhead Wall (NO busy mini-boxes or LED spam!)."""
    im = Image.new("RGBA", (S, S), _rgba("#33465E"))
    _soft_metal_grain(im, strength=4)
    d = ImageDraw.Draw(im, "RGBA")
    split_y = int(S * 0.44)

    # Top cap (clean smooth titanium-slate)
    d.rectangle((0, 0, S - 1, split_y), fill=_rgba("#3E536D" if outer else "#374B63"))
    d.line((0, 8, S, 8), fill=_rgba("#7B95B2", 140), width=5)
    # Clean crisp beveled lip separating roof cap from vertical wall face
    d.rectangle((0, split_y - 8, S, split_y + 10), fill=_rgba("#8CA5C0"), outline=INK, width=5)

    # Clean vertical inner room wall face (2 calm architectural bays, soft gradient)
    d.rectangle((0, split_y + 10, S, S), fill=_rgba("#4E6580"))
    for x0, x1 in ((18, S // 2 - 10), (S // 2 + 10, S - 18)):
        d.rounded_rectangle((x0, split_y + 28, x1, S - 46), radius=10, fill=_rgba("#445A74"), outline=_rgba("#2B3D52", 150), width=5)
        d.line((x0 + 14, split_y + 38, x1 - 14, split_y + 38), fill=_rgba("#708AA6", 130), width=4)
    # Clean dark baseboard trim
    d.rectangle((0, S - 32, S, S), fill=_rgba("#233347"), outline=INK, width=4)
    d.line((0, S - 32, S, S - 32), fill=_rgba("#6C85A0", 150), width=4)
    return im


def make_door(locked: bool = False) -> Image.Image:
    im = make_floor_corridor()
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((22, 16, S - 22, S - 16), fill=_rgba("#283B52"), outline=INK, width=10)
    for x0, x1 in ((44, S // 2 - 6), (S // 2 + 6, S - 44)):
        d.rectangle((x0, 36, x1, S - 36), fill=_rgba("#738BA6"), outline=INK, width=8)
        d.line((x0 + 12, 46, x1 - 12, 46), fill=_rgba("#B8CDE3"), width=5)
    led = _rgba("#E63956") if locked else _rgba("#22E3FF")
    d.line((S // 2, 48, S // 2, S - 48), fill=led, width=12)
    return im


def ink_blender_prop(diff_path: Path, norm_name: str, add_shadow: bool = True) -> None:
    """Applies crisp Clean Neo-Anime #0B1220 ink + soft grounded drop-shadow to a 3D Blender prop!"""
    norm_path = TMP_NORM / f"{norm_name}.png"
    if not diff_path.exists() or not norm_path.exists():
        return
    diff = np.asarray(Image.open(diff_path).convert("RGBA"), dtype=np.float32)
    norm = np.asarray(Image.open(norm_path).convert("RGBA"), dtype=np.float32)
    alpha = diff[:, :, 3] / 255.0

    # 1. Crisp silhouette contour
    a_pad = np.pad(alpha, 2, mode="edge")
    a_max = np.maximum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
        a_pad[1:-3, 1:-3], a_pad[3:-1, 3:-1], a_pad[1:-3, 3:-1], a_pad[3:-1, 1:-3],
    ])
    a_min = np.minimum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
    ])
    sil_edge = np.clip((a_max - a_min) * 1.4, 0.0, 1.0)

    # 2. 3D Normal & luminance crease ink
    n_rgb = norm[:, :, :3] / 255.0
    n_pad = np.pad(n_rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")
    gx = np.linalg.norm(n_pad[1:-1, 2:, :] - n_pad[1:-1, :-2, :], axis=-1)
    gy = np.linalg.norm(n_pad[2:, 1:-1, :] - n_pad[:-2, 1:-1, :], axis=-1)
    crease = np.clip((np.hypot(gx, gy) - 0.17) / 0.26, 0.0, 1.0) * alpha

    lum = (diff[:, :, 0] * 0.299 + diff[:, :, 1] * 0.587 + diff[:, :, 2] * 0.114) / 255.0
    l_pad = np.pad(lum, 1, mode="edge")
    l_grad = np.hypot(l_pad[1:-1, 2:] - l_pad[1:-1, :-2], l_pad[2:, 1:-1] - l_pad[:-2, 1:-1])
    mat_ink = np.clip((l_grad - 0.12) / 0.22, 0.0, 1.0) * alpha * 0.72

    ink = np.clip(np.maximum(sil_edge * 0.94, np.maximum(crease * 0.78, mat_ink)), 0.0, 1.0)
    rgb = np.clip((diff[:, :, :3] / 255.0 - 0.45) * 1.06 + 0.48, 0.0, 1.0)
    ink_col = np.array([11.0 / 255.0, 18.0 / 255.0, 32.0 / 255.0], dtype=np.float32)
    out_rgb = rgb * (1.0 - ink[:, :, None]) + ink_col[None, None, :] * ink[:, :, None]
    out_alpha = np.clip(np.maximum(alpha, sil_edge * 0.92), 0.0, 1.0)

    fg = np.zeros_like(diff, dtype=np.uint8)
    fg[:, :, :3] = np.clip(out_rgb * 255.0, 0, 255).astype(np.uint8)
    fg[:, :, 3] = np.clip(out_alpha * 255.0, 0, 255).astype(np.uint8)
    fg_im = Image.fromarray(fg, mode="RGBA")

    if add_shadow:
        h, w = fg.shape[:2]
        sh_mask = Image.fromarray((np.clip(alpha * 125.0, 0, 255)).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=max(2, w // 36)))
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        sh_layer = Image.new("RGBA", (w, h), (7, 13, 24, 255))
        sh_layer.putalpha(sh_mask)
        canvas.alpha_composite(sh_layer, (max(2, w // 42), max(4, h // 26)))
        canvas.alpha_composite(fg_im, (0, 0))
        fg_im = canvas

    fg_im.save(diff_path, "PNG", optimize=True, compress_level=9)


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
    }
    for name, img in tiles.items():
        _save(img, OUT_TILES / f"{name}.png")

    # Apply Clean Neo-Anime Ink + Soft Drop-Shadow to all 21 3D Blender Props!
    int_props = ["reactor", "cockpit_helm", "console", "passenger_seat", "bot_dock", "animal_cage", "thruster", "airlock"]
    for p in int_props:
        ink_blender_prop(OUT_TILES / f"{p}.png", p, add_shadow=(p != "airlock"))
    for p in ["legal_med_supplies", "legal_reactor_coils", "grey_unmarked_booze", "contra_data_cores", "contra_ai_shards", "heavy_ore_pod", "spare_bot_head"]:
        ink_blender_prop(OUT_PROPS / f"{p}.png", p, add_shadow=True)
    for p in ["dummy_coolant_tank", "aux_reactor_cell", "sensor_array_pod", "aux_thruster_pod", "point_defense_turret", "chaff_spoofer_pod", "docking_port_ext", "stealth_dock_clamp"]:
        ink_blender_prop(OUT_MODS / f"{p}.png", p, add_shadow=True)

    print(f"[InteriorStudio] Upgraded {len(tiles)} calm architectural deck/wall tiles + inked 21 3D Blender props!")


if __name__ == "__main__":
    generate_all()
