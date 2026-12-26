"""Refined Paperdoll Base Extractor + Composite Alignment QA for FREEPORT VECTOR.

Cleanly extracts transparent Neo-Anime character busts from locked `style_e`
(Capt. Nova, Unit-09, Keth-4, Silt/Fixer) by cropping strictly inside the card frames,
using ink-boundary-aware dark-backdrop flood fill, creating clean bald-scalp modular
variants so ANY of the 4 Nano Banana neutral-silver hairstyles swaps cleanly without
old hair peeking out, and writing a live composite QA sheet to verify exact offsets.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

from process_assets import trim_and_fit, build_contact_sheet, _rgb_to_hsv_np

ASSETS = Path("godot_project/assets")
QA_SHEETS = Path("qa/asset_sheets")


def _crop_inside_card(im: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    """Crop strictly inside a style_e portrait frame (skipping the glowing border lines)."""
    x0, y0, x1, y1 = box
    return im.crop((x0 + 8, y0 + 8, x1 - 8, y1 - 8))


def _extract_transparent_bust(card_rgb: Image.Image) -> Image.Image:
    """Ink-boundary-aware flood fill removing the smooth teal-navy gradient backdrop inside style_e cards.

    Works because every Neo-Anime character in style_e is enclosed by a dark crisp ink outline
    (luminance < 0.14) OR high-contrast bright clothing/hair/skin, whereas the backdrop is a
    smooth low-contrast dark teal-slate gradient!
    """
    arr = np.array(card_rgb.convert("RGBA"), dtype=np.uint8)
    hh, ww, _ = arr.shape
    rgb = arr[..., :3].astype(np.float32)
    lum = (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0
    h, s, v = _rgb_to_hsv_np(arr[..., :3])

    # Compute local gradient magnitude so flood-fill NEVER crosses crisp ink outlines!
    gx = np.abs(np.diff(rgb, axis=1, prepend=rgb[:, :1, :])).mean(axis=-1)
    gy = np.abs(np.diff(rgb, axis=0, prepend=rgb[:1, :, :])).mean(axis=-1)
    grad = np.maximum(gx, gy)

    # Backdrop signature: dark slate/teal/indigo card background (never bright skin/white armor, never pure black ink outline)
    # Note: bottom-middle of card behind Silt/Nova has a faint purple/cyan glow (R 20..85, G 32..95, B 45..115)
    is_ink = lum < 0.12
    is_backdrop_color = (
        (~is_ink)
        & (rgb[..., 0] < 92.0)
        & (rgb[..., 1] < 105.0)
        & (rgb[..., 2] < 128.0)
        & (rgb[..., 2] >= rgb[..., 0] - 8.0)
        & (grad < 18.0)
    )

    bg_mask = np.zeros((hh, ww), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    # Seed from top, left, and right margins (avoiding bottom edge where jackets exit frame)
    for x in range(ww):
        for y in (0, 1, 2):
            if is_backdrop_color[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                q.append((y, x))
    for y in range(int(hh * 0.92)):
        for x in (0, 1, ww - 2, ww - 1):
            if is_backdrop_color[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                q.append((y, x))

    while q:
        cy, cx = q.popleft()
        cur_rgb = rgb[cy, cx]
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < hh and 0 <= nx < ww and not bg_mask[ny, nx]:
                if is_backdrop_color[ny, nx]:
                    # Local color smoothness check so flood stays strictly on smooth backdrop gradient
                    if np.abs(rgb[ny, nx] - cur_rgb).max() < 16.0:
                        bg_mask[ny, nx] = True
                        q.append((ny, nx))

    # Small enclosed background pockets ONLY in the outer arm-gap zone (never inside central torso/chest!)
    visited = bg_mask.copy()
    for y in range(int(hh * 0.50), hh - 8):
        for x in range(10, ww - 10):
            if abs(x - ww * 0.5) < ww * 0.22:
                continue
            if not visited[y, x] and is_backdrop_color[y, x] and lum[y, x] < 0.28 and grad[y, x] < 8.0:
                comp: list[tuple[int, int]] = []
                cq: deque[tuple[int, int]] = deque([(y, x)])
                visited[y, x] = True
                max_lum = float(lum[y, x])
                touches_bottom = False
                touches_center = False
                while cq:
                    cy, cx = cq.popleft()
                    comp.append((cy, cx))
                    if cy >= hh - 3:
                        touches_bottom = True
                    if abs(cx - ww * 0.5) < ww * 0.18:
                        touches_center = True
                    max_lum = max(max_lum, float(lum[cy, cx]))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < hh and 0 <= nx < ww and not visited[ny, nx] and is_backdrop_color[ny, nx] and np.abs(rgb[ny, nx] - rgb[cy, cx]).max() < 12.0:
                            visited[ny, nx] = True
                            cq.append((ny, nx))
                if 40 <= len(comp) <= 2200 and not touches_bottom and not touches_center and max_lum < 0.34:
                    ys_c = [p[0] for p in comp]
                    xs_c = [p[1] for p in comp]
                    mean_c = rgb[ys_c, xs_c].mean(axis=0)
                    if mean_c[2] > mean_c[0] + 6.0 and mean_c[1] >= mean_c[0] + 3.0 and mean_c[2] < 115.0:
                        for py, px in comp:
                            bg_mask[py, px] = True

    # Dilate bg_mask by 1px ONLY into soft teal anti-alias pixels (NOT dark ink lines!)
    ring = np.zeros_like(bg_mask)
    ring[1:, :] |= bg_mask[:-1, :]
    ring[:-1, :] |= bg_mask[1:, :]
    ring[:, 1:] |= bg_mask[:, :-1]
    ring[:, :-1] |= bg_mask[:, 1:]
    soft_edge = ring & (~bg_mask) & (~is_ink) & (rgb[..., 2] > rgb[..., 0] + 5.0) & (lum < 0.36)

    out = arr.copy()
    out[bg_mask] = [0, 0, 0, 0]
    out[soft_edge, 3] = (out[soft_edge, 3].astype(np.float32) * 0.25).astype(np.uint8)
    out[out[..., 3] < 10] = 0
    return Image.fromarray(out, mode="RGBA")


def _make_clean_bald_base(full_bust: Image.Image, mode: str) -> Image.Image:
    """Erase original hair outside the face/neck/collar cleanly so modular hairstyles sit perfectly on top!"""
    arr = np.array(full_bust.convert("RGBA"))
    hh, ww, _ = arr.shape
    rgb = arr[..., :3]
    a = arr[..., 3]
    h, s, v = _rgb_to_hsv_np(rgb)
    yy, xx = np.indices((hh, ww))

    # Each fitted bust is 384x448; Silt's head sits slightly right of center (cx=206)
    cx = ww * (0.538 if mode == "silt" else 0.50)
    cy = hh * 0.245
    # Inner face protection ellipse (eyes, nose, mouth, jaw)
    in_face = (((xx - cx) / (ww * 0.122)) ** 2 + ((yy - (hh * 0.272)) / (hh * 0.105)) ** 2) <= 1.0
    # Lower torso protection: everything below collar/neck (y >= 38% for Nova/Silt, y >= 37% for Unit-09) stays 100% intact!
    below_neck = yy >= int(hh * 0.365)
    # Shoulder/collar central V protection
    in_neck = (yy >= int(hh * 0.31)) & (np.abs(xx - cx) < ww * 0.08)

    if mode == "nova":
        # Sky-blue hair (wide hue band) + any hair pixels above the face oval
        is_hair = (a > 15) & (~below_neck) & (~in_face) & (~in_neck) & (
            ((h >= 170.0) & (h <= 245.0) & (s >= 0.20))
            | (yy < int(hh * 0.195))
            | ((yy < int(hh * 0.30)) & (np.abs(xx - cx) > ww * 0.105))
        )
        skin_col = (242, 206, 178, 255)
    elif mode == "unit09":
        # Silver-white bob hair around head (above y=0.355 and outside face oval!)
        is_hair = (a > 15) & (yy < int(hh * 0.355)) & (~in_face) & (~in_neck) & (
            (yy < int(hh * 0.19))
            | (np.abs(xx - cx) > ww * 0.098)
        )
        skin_col = (224, 234, 244, 255)
    elif mode == "silt":
        # Dark swept hair + original visor removed cleanly from upper head so player can choose face/visor freely!
        is_hair = (a > 15) & (yy < int(hh * 0.345)) & (~in_face) & (~in_neck) & (
            (yy < int(hh * 0.20))
            | (np.abs(xx - cx) > ww * 0.105)
        )
        skin_col = (232, 192, 166, 255)
    else:
        return full_bust

    # Expand by 2px to clean outer ink lines of erased hair
    exp = is_hair.copy()
    for _ in range(2):
        n = exp.copy()
        n[1:, :] |= exp[:-1, :]
        n[:-1, :] |= exp[1:, :]
        n[:, 1:] |= exp[:, :-1]
        n[:, :-1] |= exp[:, 1:]
        exp = n & (~below_neck) & (~in_face) & (~in_neck)

    out = arr.copy()
    out[exp] = [0, 0, 0, 0]
    cleaned = Image.fromarray(out, mode="RGBA")

    # Draw crisp smooth bald dome behind the face so switching to Chrome/Bald OR any hair looks seamless!
    scalp = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scalp)
    # Head dome centered neatly over face
    sd.ellipse(
        (int(cx - ww * 0.118), int(hh * 0.118), int(cx + ww * 0.118), int(hh * 0.328)),
        fill=skin_col,
        outline=(11, 18, 32, 255),
        width=3,
    )
    scalp.alpha_composite(cleaned)
    return scalp


def _tint_hair_pil(hair_img: Image.Image, hex_color: str) -> Image.Image:
    """Preview helper matching our Godot paperdoll_tint.gdshader for QA contact sheet verification."""
    h = hex_color.lstrip("#")
    tc = np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0
    arr = np.array(hair_img.convert("RGBA")).astype(np.float32)
    rgb = arr[..., :3] / 255.0
    lum = 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]
    ink = 1.0 - np.clip((lum - 0.06) / 0.12, 0.0, 1.0)
    shadow = tc * 0.52
    hi = tc * 0.37 + 0.63
    t_lo = np.clip((lum - 0.16) / 0.39, 0.0, 1.0)[..., None]
    t_hi = np.clip((lum - 0.55) / 0.40, 0.0, 1.0)[..., None]
    tinted = np.where((lum < 0.55)[..., None], shadow * (1.0 - t_lo) + tc * t_lo, tc * (1.0 - t_hi) + hi * t_hi)
    out = rgb * ink[..., None] + tinted * (1.0 - ink[..., None])
    res = np.zeros_like(arr, dtype=np.uint8)
    res[..., :3] = np.clip(out * 255.0, 0, 255).astype(np.uint8)
    res[..., 3] = arr[..., 3].astype(np.uint8)
    return Image.fromarray(res, mode="RGBA")


def run() -> None:
    src = Path("docs/references/vision_mockups/style_e_crew_portrait_to_wusel.jpg")
    out_dir = ASSETS / "portraits/bases"
    out_dir.mkdir(parents=True, exist_ok=True)
    im = Image.open(src).convert("RGB")

    cards = [
        ("body_nova", (62, 184, 344, 492), "nova"),
        ("body_unit09", (376, 184, 658, 492), "unit09"),
        ("body_keth4", (688, 184, 970, 492), "keth"),
        ("body_silt", (1000, 184, 1282, 492), "silt"),
    ]
    saved: list[Path] = []
    for name, box, mode in cards:
        inner = _crop_inside_card(im, box)
        extracted = _extract_transparent_bust(inner)
        fitted = trim_and_fit(extracted, (384, 448), padding_ratio=0.02, anchor="bottom")
        p_full = out_dir / f"{name}_full.png"
        fitted.save(p_full, "PNG")
        saved.append(p_full)
        if mode != "keth":
            bald = _make_clean_bald_base(fitted, mode)
            p_bald = out_dir / f"{name}_bald.png"
            bald.save(p_bald, "PNG")
            saved.append(p_bald)

    saved.append(out_dir / "body_industrial_bot.png")
    build_contact_sheet(saved, QA_SHEETS / "qa_paperdoll_bases.png", cols=4, cell_size=192)

    # Live composite QA using EXACT per-base head anchors (same anchor table we'll put in PortraitRenderer.gd!)
    anchors = {
        "body_nova_bald.png":   {"cx": 196, "eye_y": 100, "hair_y": 8,  "hair_s": 0.90, "arms_y": 140},
        "body_unit09_bald.png": {"cx": 194, "eye_y": 96,  "hair_y": 4,  "hair_s": 0.88, "arms_y": 146},
        "body_keth4_full.png":  {"cx": 190, "eye_y": 84,  "hair_y": 0,  "hair_s": 0.92, "arms_y": 146},
        "body_silt_bald.png":   {"cx": 208, "eye_y": 108, "hair_y": 14, "hair_s": 0.88, "arms_y": 152},
    }
    layers = ASSETS / "portraits/layers"
    combos = [
        ("body_nova_bald.png", "hair_tousled_anime.png", "#38C6FF", None, False),
        ("body_nova_bald.png", "hair_long_ponytail.png", "#FF4D94", "acc_visor_shades.png", True),
        ("body_unit09_bald.png", "hair_sleek_bob.png", "#E6F0FA", "acc_cyber_eye.png", False),
        ("body_unit09_bald.png", "hair_undercut_visor.png", "#3CE89E", "acc_headset.png", True),
        ("body_keth4_full.png", None, "#F2B134", "acc_visor_shades.png", False),
        ("body_silt_bald.png", "hair_tousled_anime.png", "#F2B134", "acc_headset.png", True),
    ]
    comp_paths: list[Path] = []
    tmp_dir = QA_SHEETS / "composites"
    tmp_dir.mkdir(parents=True, exist_ok=True)

    extra_arms_im = Image.open(layers / "acc_extra_arms.png").convert("RGBA").resize((368, 290), Image.Resampling.LANCZOS)

    for idx, (base_name, hair_name, hair_hex, acc_name, add_arms) in enumerate(combos):
        anc = anchors[base_name]
        cx = anc["cx"]
        eye_y = anc["eye_y"]
        canvas = Image.new("RGBA", (384, 448), (0, 0, 0, 0))
        if add_arms:
            canvas.alpha_composite(extra_arms_im, (8, anc["arms_y"]))
        base = Image.open(out_dir / base_name).convert("RGBA")
        canvas.alpha_composite(base, (0, 0))
        if hair_name:
            hair_raw = Image.open(layers / hair_name).convert("RGBA")
            hair_tinted = _tint_hair_pil(hair_raw, hair_hex)
            base_sz = 196 if "ponytail" in hair_name else 166
            h_sz = int(round(base_sz * anc["hair_s"]))
            hx = cx - h_sz // 2 + (14 if "ponytail" in hair_name else 0)
            hy = max(0, anc["hair_y"] - (8 if "ponytail" in hair_name else 0))
            canvas.alpha_composite(hair_tinted.resize((h_sz, h_sz), Image.Resampling.LANCZOS), (hx, hy))
        if acc_name:
            acc = Image.open(layers / acc_name).convert("RGBA")
            if acc_name == "acc_visor_shades.png":
                canvas.alpha_composite(acc.resize((88, 52), Image.Resampling.LANCZOS), (cx - 44, eye_y - 22))
            elif acc_name == "acc_cyber_eye.png":
                canvas.alpha_composite(acc.resize((30, 24), Image.Resampling.LANCZOS), (cx + 2, eye_y - 12))
            elif acc_name == "acc_headset.png":
                canvas.alpha_composite(acc.resize((58, 48), Image.Resampling.LANCZOS), (cx + 4, eye_y - 6))
        p = tmp_dir / f"comp_{idx}.png"
        canvas.save(p, "PNG")
        comp_paths.append(p)

    build_contact_sheet(comp_paths, QA_SHEETS / "qa_paperdoll_composites.png", cols=3, cell_size=220)
    print("Rebuilt transparent paperdoll bases and verified composite QA sheet.")


if __name__ == "__main__":
    run()
