"""Master Asset Builder for FREEPORT VECTOR Milestone 2.

Slices all Nano Banana raw sheets using exact connected-region / green-gutter bounds,
extracts clean transparent Paperdoll bases from locked style_e portraits, builds
bald-ready paperdoll bases + modular hairstyles & accessories, removes stray speckles
and warm/brown smudges on the derelict wreck, runs the 4x-supersampled interior tile
& cargo prop generator, and produces QA contact sheets in `qa/asset_sheets/`.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

from process_assets import remove_chroma_green, trim_and_fit, build_contact_sheet, _rgb_to_hsv_np
import generate_interior_tileset

ASSETS = Path("godot_project/assets")
QA_SHEETS = Path("qa/asset_sheets")


def _find_spans(mask: np.ndarray, min_len: int = 10) -> list[tuple[int, int]]:
    res: list[tuple[int, int]] = []
    start = None
    for i, v in enumerate(mask):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= min_len:
                res.append((start, i))
            start = None
    if start is not None and len(mask) - start >= min_len:
        res.append((start, len(mask)))
    return res


def _filter_small_islands(img: Image.Image, min_ratio: float = 0.015) -> Image.Image:
    """Remove tiny detached compression/generation speckles from an RGBA sprite."""
    arr = np.array(img.convert("RGBA"))
    alpha = arr[..., 3] > 20
    hh, ww = alpha.shape
    visited = np.zeros((hh, ww), dtype=bool)
    components: list[list[tuple[int, int]]] = []

    for y in range(hh):
        for x in range(ww):
            if alpha[y, x] and not visited[y, x]:
                comp: list[tuple[int, int]] = []
                q: deque[tuple[int, int]] = deque([(y, x)])
                visited[y, x] = True
                while q:
                    cy, cx = q.popleft()
                    comp.append((cy, cx))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < hh and 0 <= nx < ww and alpha[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                components.append(comp)

    if not components:
        return img
    max_area = max(len(c) for c in components)
    thresh = max(16, int(max_area * min_ratio))
    out = arr.copy()
    for c in components:
        if len(c) < thresh:
            for cy, cx in c:
                out[cy, cx] = [0, 0, 0, 0]
    return Image.fromarray(out, mode="RGBA")


def build_wusel_sprites() -> list[Path]:
    src = ASSETS / "sprites/raw/wusel_sprites_raw.jpg"
    out_dir = ASSETS / "sprites/wusel"
    out_dir.mkdir(parents=True, exist_ok=True)

    im = Image.open(src).convert("RGBA")
    cl = remove_chroma_green(im, flood_only=True, remove_interior_chroma=True)
    a = np.array(cl)[..., 3] > 20
    r_spans = _find_spans(a.any(axis=1), 20)
    c_spans = _find_spans(a.any(axis=0), 20)
    assert len(r_spans) == 3 and len(c_spans) == 4, f"Unexpected wusel spans: {r_spans}, {c_spans}"

    names = [
        "nova", "unit09", "keth4", "rogue",
        "bot_pilot", "bot_haul", "bot_repair", "bot_service",
        "inspector", "passenger_neutral", "pirate", "rost_marder",
    ]
    saved: list[Path] = []
    idx = 0
    for y0, y1 in r_spans:
        for x0, x1 in c_spans:
            pad = 6
            cell = cl.crop((max(0, x0 - pad), max(0, y0 - pad), min(cl.width, x1 + pad), min(cl.height, y1 + pad)))
            cell = _filter_small_islands(cell, min_ratio=0.01)
            fitted = trim_and_fit(cell, (128, 128), padding_ratio=0.06, anchor="center")
            p = out_dir / f"{names[idx]}.png"
            fitted.save(p, "PNG")
            saved.append(p)
            idx += 1

    build_contact_sheet(saved, QA_SHEETS / "qa_wusel_sprites.png", cols=4, cell_size=144)
    print(f"[Wusel] Saved {len(saved)} sprites.")
    return saved


def _cool_slate_cleanup(img: Image.Image) -> Image.Image:
    """Desaturate muddy brown/tan rust smudges on the derelict wreck into cool titanium/slate while preserving amber beacons."""
    arr = np.array(img.convert("RGBA"))
    rgb = arr[..., :3]
    a = arr[..., 3]
    h, s, v = _rgb_to_hsv_np(rgb)
    # Brown/tan = warm orange hue (15..42) with low-medium value & moderate saturation (NOT bright glowing amber lights v>0.82!)
    is_brown = (a > 20) & (h >= 12.0) & (h <= 46.0) & (s >= 0.14) & (v < 0.78)
    if np.any(is_brown):
        lum = (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2])
        # Shift brown tint cleanly toward cool slate-steel (#687D96 ratio)
        out = arr.copy()
        out[is_brown, 0] = np.clip(lum[is_brown] * 0.88, 0, 255).astype(np.uint8)
        out[is_brown, 1] = np.clip(lum[is_brown] * 0.96, 0, 255).astype(np.uint8)
        out[is_brown, 2] = np.clip(lum[is_brown] * 1.12, 0, 255).astype(np.uint8)
        return Image.fromarray(out, mode="RGBA")
    return img


def build_sector_ships() -> list[Path]:
    src = ASSETS / "sprites/raw/sector_ships_raw.jpg"
    out_dir = ASSETS / "sprites/sector"
    out_dir.mkdir(parents=True, exist_ok=True)

    im = Image.open(src).convert("RGBA")
    w, h = im.size
    hw, hh = w // 2, h // 2
    specs = [
        ("patrol_corvette", (0, 0, hw, hh), (384, 384), False, False),
        ("station_kestrel_hub", (hw, 0, w, hh), (448, 448), True, False),
        ("wreck_drift_04", (0, hh, hw, h), (384, 384), True, True),
        ("fortuna_rex", (hw, hh, w, h), (448, 448), False, False),
    ]
    saved: list[Path] = []
    for name, box, target_sz, interior_chroma, cool_fix in specs:
        quad = im.crop(box)
        # Slightly stricter hue band so cyan engine glow is kept cleanly while green is completely removed!
        cleaned = remove_chroma_green(
            quad,
            flood_only=True,
            remove_interior_chroma=interior_chroma,
            hue_min=82.0,
            hue_max=152.0,
            sat_min=0.38,
            val_min=0.25,
        )
        cleaned = _filter_small_islands(cleaned, min_ratio=0.004)
        if cool_fix:
            cleaned = _cool_slate_cleanup(cleaned)
        fitted = trim_and_fit(cleaned, target_sz, padding_ratio=0.04, anchor="center")
        p = out_dir / f"{name}.png"
        fitted.save(p, "PNG")
        saved.append(p)

    build_contact_sheet(saved, QA_SHEETS / "qa_sector_ships.png", cols=2, cell_size=240)
    print(f"[Sector] Saved {len(saved)} sector ship/station sprites.")
    return saved


def build_hull_tileset() -> list[Path]:
    src = ASSETS / "tilesets/raw/ship_hull_roof_tileset_raw.jpg"
    out_dir = ASSETS / "tilesets/hull"
    out_dir.mkdir(parents=True, exist_ok=True)

    im = Image.open(src).convert("RGBA")
    cl = remove_chroma_green(im, flood_only=True, remove_interior_chroma=False, hue_min=82.0, hue_max=152.0, sat_min=0.38)
    a = np.array(cl)[..., 3] > 20
    r_spans = _find_spans(a.any(axis=1), 30)
    c_spans = _find_spans(a.any(axis=0), 30)
    assert len(r_spans) == 3 and len(c_spans) == 4, f"Unexpected hull spans: {r_spans}, {c_spans}"

    # Row 0: flat, spine, engine_cowl, canopy
    # Row 1: corner_nw, corner_ne, corner_sw, corner_se
    # Row 2: edge_n, edge_s, nose_mandible, thruster_pod
    layout = [
        [("flat", False), ("spine", False), ("engine_cowl", False), ("canopy", True)],
        [("corner_nw", True), ("corner_ne", True), ("corner_sw", True), ("corner_se", True)],
        [("edge_n", False), ("edge_s", False), ("nose_mandible", True), ("thruster_pod", True)],
    ]
    saved: list[Path] = []
    loaded: dict[str, Image.Image] = {}

    for r_idx, (y0, y1) in enumerate(r_spans):
        for c_idx, (x0, x1) in enumerate(c_spans):
            name, keep_alpha = layout[r_idx][c_idx]
            cell = cl.crop((x0, y0, x1, y1))
            # Tight crop cell vertically/horizontally to remove any tiny transparent border inside row span
            ca = np.array(cell)[..., 3] > 20
            ys, xs = np.where(ca)
            if len(xs) > 0:
                if keep_alpha:
                    # Preserve 45-degree transparent cutouts cleanly while removing empty outer margin
                    cell = cell.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
                else:
                    # Full-bleed square tile: inset by 2px to avoid any anti-aliased edge transparency!
                    cell = cell.crop((int(xs.min()) + 2, int(ys.min()) + 2, max(int(xs.min()) + 4, int(xs.max()) - 1), max(int(ys.min()) + 4, int(ys.max()) - 1)))
            tile = cell.resize((128, 128), Image.Resampling.LANCZOS)
            p = out_dir / f"{name}.png"
            tile.save(p, "PNG")
            loaded[name] = tile
            saved.append(p)

    # Generate 90-degree rotated edge_w, edge_e, and spine_v so EVERY orientation tiles seamlessly!
    rotations = [
        ("edge_w", loaded["edge_n"].rotate(90)),
        ("edge_e", loaded["edge_n"].rotate(-90)),
        ("spine_v", loaded["spine"].rotate(90)),
    ]
    for name, tile in rotations:
        p = out_dir / f"{name}.png"
        tile.save(p, "PNG")
        saved.append(p)

    build_contact_sheet(saved, QA_SHEETS / "qa_hull_tileset.png", cols=5, cell_size=140)
    print(f"[Hull Tileset] Saved {len(saved)} modular exterior hull armor tiles.")
    return saved


def build_paperdoll_hair_and_accessories() -> list[Path]:
    src = ASSETS / "portraits/raw/paperdoll_hair_acc_raw.jpg"
    out_dir = ASSETS / "portraits/layers"
    out_dir.mkdir(parents=True, exist_ok=True)

    im = Image.open(src).convert("RGBA")
    cl = remove_chroma_green(im, flood_only=True, remove_interior_chroma=True, hue_min=80.0, hue_max=154.0, sat_min=0.35)
    a = np.array(cl)[..., 3] > 20
    r_spans = _find_spans(a.any(axis=1), 30)
    assert len(r_spans) == 2, f"Unexpected hair rows: {r_spans}"

    # Slice Row 0 (4 hairstyles) & Row 1 (4 accessories) using column spans per row!
    row_names = [
        ["hair_tousled_anime", "hair_sleek_bob", "hair_undercut_visor", "hair_long_ponytail"],
        ["acc_visor_shades", "acc_cyber_eye", "acc_headset", "acc_extra_arms"],
    ]
    saved: list[Path] = []
    for r_idx, (y0, y1) in enumerate(r_spans):
        row_img = cl.crop((0, max(0, y0 - 8), cl.width, min(cl.height, y1 + 8)))
        ra = np.array(row_img)[..., 3] > 20
        c_spans = _find_spans(ra.any(axis=0), 25)
        # Note: acc_extra_arms has TWO arms separated by an empty center gap -> merge last 2 spans in row 1 if len == 5!
        if r_idx == 1 and len(c_spans) == 5:
            c_spans = c_spans[:3] + [(c_spans[3][0], c_spans[4][1])]
        assert len(c_spans) == 4, f"Unexpected col spans in row {r_idx}: {c_spans}"
        for c_idx, (x0, x1) in enumerate(c_spans):
            name = row_names[r_idx][c_idx]
            cell = row_img.crop((max(0, x0 - 6), 0, min(row_img.width, x1 + 6), row_img.height))
            # Filter tiny stray dots (fixes the small detached strand in undercut!)
            cell = _filter_small_islands(cell, min_ratio=0.025 if name != "acc_extra_arms" else 0.05)
            # Fit cleanly to standardized transparent sizes
            sz = (384, 384) if r_idx == 0 else ((448, 384) if name == "acc_extra_arms" else (256, 192))
            fitted = trim_and_fit(cell, sz, padding_ratio=0.05, anchor="center")
            p = out_dir / f"{name}.png"
            fitted.save(p, "PNG")
            saved.append(p)

    build_contact_sheet(saved, QA_SHEETS / "qa_paperdoll_layers.png", cols=4, cell_size=180)
    print(f"[Paperdoll Layers] Saved {len(saved)} modular hair & accessory PNGs.")
    return saved


def _extract_card_portrait(card_rgb: Image.Image) -> Image.Image:
    """Extract crisp Neo-Anime bust from a locked style_e dark-navy portrait card via border flood-fill."""
    arr = np.array(card_rgb.convert("RGBA"), dtype=np.uint8)
    hh, ww, _ = arr.shape
    # Sample uniform card backdrop from top-left & top-right corners
    bg_samples = np.array([
        arr[8, 8, :3], arr[8, ww - 9, :3], arr[30, 8, :3], arr[30, ww - 9, :3],
    ], dtype=np.float32)
    bg_mean = bg_samples.mean(axis=0)

    rgb_f = arr[..., :3].astype(np.float32)
    dist = np.linalg.norm(rgb_f - bg_mean, axis=-1)
    # Dark slate-teal card bg has low luminance and stays within ~26 Euclidean distance of bg_mean
    is_bg = dist < 26.0

    bg_mask = np.zeros((hh, ww), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    # Seed from top, left, and right borders (NOT bottom where torso sits!)
    for x in range(ww):
        if is_bg[0, x]:
            bg_mask[0, x] = True
            q.append((0, x))
    for y in range(hh):
        if is_bg[y, 0] and not bg_mask[y, 0]:
            bg_mask[y, 0] = True
            q.append((y, 0))
        if is_bg[y, ww - 1] and not bg_mask[y, ww - 1]:
            bg_mask[y, ww - 1] = True
            q.append((y, ww - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < hh and 0 <= nx < ww and not bg_mask[ny, nx] and is_bg[ny, nx]:
                bg_mask[ny, nx] = True
                q.append((ny, nx))

    out = arr.copy()
    out[bg_mask] = [0, 0, 0, 0]

    # Soften 1px anti-aliased edge
    ring = np.zeros_like(bg_mask)
    ring[1:, :] |= bg_mask[:-1, :]
    ring[:-1, :] |= bg_mask[1:, :]
    ring[:, 1:] |= bg_mask[:, :-1]
    ring[:, :-1] |= bg_mask[:, 1:]
    edge = ring & (~bg_mask) & (dist < 38.0)
    out[edge, 3] = np.clip((dist[edge] - 18.0) / 20.0 * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def _make_bald_base(full_bust: Image.Image, hair_mode: str) -> Image.Image:
    """Create a clean bald-scalp modular base from an extracted style_e bust so ANY modular hairstyle
    can be layered on top without original hair peeking out from behind!
    Keeps the exact Neo-Anime face, eyes, ears, neck, and full jacket intact.
    """
    arr = np.array(full_bust.convert("RGBA"))
    hh, ww, _ = arr.shape
    rgb = arr[..., :3]
    a = arr[..., 3]
    h, s, v = _rgb_to_hsv_np(rgb)

    # Identify hair region ONLY in the upper head zone (y < 44% of height) so torso/jacket is 100% untouched!
    yy, xx = np.indices((hh, ww))
    head_zone = yy < int(hh * 0.44)
    # Keep inner face oval protected so eyes/nose/mouth/ears stay 100% crisp!
    cx, cy_face = ww * 0.50, hh * 0.255
    rx, ry = ww * 0.145, hh * 0.125
    in_face = (((xx - cx) / rx) ** 2 + ((yy - cy_face) / ry) ** 2) <= 1.0

    if hair_mode == "blue_hair":
        # Sky-blue hair (Capt. Nova)
        is_hair = head_zone & (~in_face) & (a > 20) & (h >= 175.0) & (h <= 238.0) & (s >= 0.28)
    elif hair_mode == "silver_hair":
        # Silver-white bob (Unit-09): only outside inner face & above neck (y < 38%)
        is_hair = (yy < int(hh * 0.39)) & (~in_face) & (a > 20) & (s < 0.22) & (v > 0.38)
    elif hair_mode == "dark_hair":
        # Dark obsidian swept hair (Silt/Fixer): above ears & outside face
        is_hair = (yy < int(hh * 0.35)) & (~in_face) & (a > 20) & (v < 0.36)
    else:
        return full_bust

    # Expand hair mask slightly (3px) to erase the hair's dark outer ink border cleanly too!
    expanded = is_hair.copy()
    for _ in range(4):
        n = expanded.copy()
        n[1:, :] |= expanded[:-1, :]
        n[:-1, :] |= expanded[1:, :]
        n[:, 1:] |= expanded[:, :-1]
        n[:, :-1] |= expanded[:, 1:]
        expanded = n & head_zone & (~in_face)

    out = arr.copy()
    out[expanded] = [0, 0, 0, 0]

    # Paint a subtle smooth skin/synth scalp dome behind the hairline so modular hair gaps never show empty sky
    pil = Image.fromarray(out, mode="RGBA")
    # Sample forehead skin tone from center of face
    sample_y, sample_x = int(hh * 0.24), int(ww * 0.50)
    skin_rgb = tuple(int(c) for c in arr[sample_y, sample_x, :3])
    scalp_layer = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scalp_layer)
    sd.ellipse(
        (int(cx - ww * 0.135), int(hh * 0.105), int(cx + ww * 0.135), int(hh * 0.315)),
        fill=(skin_rgb[0], skin_rgb[1], skin_rgb[2], 255),
        outline=(11, 18, 32, 255),
        width=3,
    )
    # Place scalp BEHIND remaining face/ears/torso so face features sit cleanly on top
    scalp_layer.alpha_composite(pil)
    return scalp_layer


def build_paperdoll_bases() -> list[Path]:
    src = Path("docs/references/vision_mockups/style_e_crew_portrait_to_wusel.jpg")
    out_dir = ASSETS / "portraits/bases"
    out_dir.mkdir(parents=True, exist_ok=True)

    im = Image.open(src).convert("RGB")
    # Exact inner boxes of the 4 portrait cards in style_e (1344x756)
    cards = [
        ("body_nova", (62, 184, 344, 492), "blue_hair"),
        ("body_unit09", (376, 184, 658, 492), "silver_hair"),
        ("body_keth4", (688, 184, 970, 492), "bald"),
        ("body_silt", (1000, 184, 1282, 492), "dark_hair"),
    ]
    saved: list[Path] = []
    for name, box, hair_mode in cards:
        crop = im.crop(box)
        extracted = _extract_card_portrait(crop)
        fitted = trim_and_fit(extracted, (384, 448), padding_ratio=0.03, anchor="bottom")
        p_full = out_dir / f"{name}_full.png"
        fitted.save(p_full, "PNG")
        saved.append(p_full)

        if hair_mode != "bald":
            bald = _make_bald_base(fitted, hair_mode)
            p_bald = out_dir / f"{name}_bald.png"
            bald.save(p_bald, "PNG")
            saved.append(p_bald)

    # Also build Industrial Bot portrait via interior generator
    generate_interior_tileset.generate_all()
    saved.append(out_dir / "body_industrial_bot.png")

    build_contact_sheet(saved, QA_SHEETS / "qa_paperdoll_bases.png", cols=4, cell_size=192)
    print(f"[Paperdoll Bases] Saved {len(saved)} base busts.")
    return saved


def build_interior_contact_sheet() -> None:
    tiles = sorted((ASSETS / "tilesets/interior").glob("*.png"))
    props = sorted((ASSETS / "sprites/props").glob("*.png"))
    build_contact_sheet(tiles, QA_SHEETS / "qa_interior_tileset.png", cols=5, cell_size=132)
    build_contact_sheet(props, QA_SHEETS / "qa_cargo_props.png", cols=4, cell_size=132)


def main() -> None:
    QA_SHEETS.mkdir(parents=True, exist_ok=True)
    build_wusel_sprites()
    build_sector_ships()
    build_hull_tileset()
    build_paperdoll_hair_and_accessories()
    build_paperdoll_bases()
    build_interior_contact_sheet()
    print("ALL M2 ASSETS PROCESSED & QA CONTACT SHEETS WRITTEN.")


if __name__ == "__main__":
    main()
