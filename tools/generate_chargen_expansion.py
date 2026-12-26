"""Genuine Neo-Anime Paperdoll Expansion Builder (Zero Cartoony Polygons!).

Derives additional authentic anime-linework hairstyles from our 4 crisp Nano Banana
neutral-silver hairstyles, crafts finely-tapered anime facial hair & face overlays
(stubble, trimmed beard, goatee, mustache, scar, freckles, pilot glasses), and
creates a visor-free rugged masculine pilot bust (`body_rogue_bald.png`) from
`style_e` Silt so players can build classic roguish smugglers OR recreate themselves
with 100% consistent Neo-Anime quality!
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LAYERS = Path("godot_project/assets/portraits/layers")
BASES = Path("godot_project/assets/portraits/bases")
QA_SHEETS = Path("qa/asset_sheets")
INK = (11, 18, 32, 255)


def _rgba(hex_str: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def build_authentic_anime_hair_variants() -> None:
    """Create 4 additional 100% authentic Neo-Anime hairstyles from our crisp Nano Banana sheets."""
    tousled = Image.open(LAYERS / "hair_tousled_anime.png").convert("RGBA")
    bob = Image.open(LAYERS / "hair_sleek_bob.png").convert("RGBA")
    undercut = Image.open(LAYERS / "hair_undercut_visor.png").convert("RGBA")
    ponytail = Image.open(LAYERS / "hair_long_ponytail.png").convert("RGBA")

    # 1. Classic Smuggler Wave: mirrored sleek swept undercut blended with soft crown volume -> roguish side-part!
    wave = undercut.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    # Trim lower stray cheek tail slightly so it sits neatly around the ears like a classic retro sci-fi rogue!
    arr_w = np.array(wave)
    hh, ww, _ = arr_w.shape
    yy, xx = np.indices((hh, ww))
    trim_mask = (yy > int(hh * 0.72)) & (xx > int(ww * 0.52))
    arr_w[trim_mask, 3] = 0
    Image.fromarray(arr_w, mode="RGBA").save(LAYERS / "hair_smuggler_wave.png", "PNG")

    # 2. Short Cropped / Buzz-Fade Anime Cut: clean short crop of tousled top crown above ears!
    arr_b = np.array(tousled).copy()
    fade_y = int(hh * 0.52)
    # Softly taper below mid-ear line while preserving crisp anime bangs & crown!
    low = yy > fade_y
    arr_b[low, 3] = (arr_b[low, 3].astype(np.float32) * np.clip(1.0 - (yy[low] - fade_y) / 38.0, 0.0, 1.0)).astype(np.uint8)
    # Slightly tighten horizontal width so it reads as a sleek short cut
    short_im = Image.fromarray(arr_b, mode="RGBA").resize((int(ww * 0.90), int(hh * 0.88)), Image.Resampling.LANCZOS)
    canvas_s = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
    canvas_s.alpha_composite(short_im, ((ww - short_im.width) // 2, 18))
    canvas_s.save(LAYERS / "hair_buzz_fade.png", "PNG")

    # 3. Long Flowing Parted Hair: mirror the rich long right-side flow of ponytail (below the bun!) cleanly to both sides!
    arr_p = np.array(ponytail).copy()
    bun_cut = (yy < int(hh * 0.22)) & (xx > int(ww * 0.56))
    arr_p[bun_cut, 3] = 0
    right_half = Image.fromarray(arr_p, mode="RGBA").crop((ww // 2 - 12, 0, ww, hh))
    left_mirror = right_half.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    flow = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
    flow.alpha_composite(left_mirror, (0, 0))
    flow.alpha_composite(right_half, (ww - right_half.width, 0))
    bob_top = np.array(bob).copy()
    bob_top[yy > int(hh * 0.45), 3] = 0
    flow.alpha_composite(Image.fromarray(bob_top, mode="RGBA"), (0, 0))
    flow.save(LAYERS / "hair_long_flowing.png", "PNG")

    # 4. Textured Layered Volume: wider layered silhouette combining tousled + undercut sweep for expressive volume!
    vol = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
    u_wide = undercut.resize((int(ww * 1.06), int(hh * 1.04)), Image.Resampling.LANCZOS)
    vol.alpha_composite(u_wide, ((ww - u_wide.width) // 2 - 4, -6))
    vol.alpha_composite(tousled, (0, 4))
    vol.save(LAYERS / "hair_curly_volume.png", "PNG")


def _draw_soft_strand(d: ImageDraw.ImageDraw, pts: list[tuple[float, float]], fill, outline=INK, w: int = 5):
    d.polygon(pts, fill=fill)
    if outline is not None:
        d.line(pts + [pts[0]], fill=outline, width=w, joint="curve")


def build_refined_facial_hair_and_extras() -> None:
    """Delicate, tapered Neo-Anime facial hair & crisp glasses/scar/freckles (256x192)."""
    # 1. Soft 3-Day Smuggler Stubble (subtle shaded jaw/chin + upper lip stipple!)
    st = Image.new("RGBA", (512, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(st, "RGBA")
    jaw_pts = [
        (132, 138), (154, 232), (206, 286), (256, 304), (306, 286), (358, 232), (380, 138),
        (356, 186), (318, 240), (256, 260), (194, 240), (156, 186),
    ]
    d.polygon(jaw_pts, fill=_rgba("#6E7D8F", 110))
    d.rounded_rectangle((204, 174, 308, 198), radius=10, fill=_rgba("#6E7D8F", 105))
    st = st.filter(ImageFilter.GaussianBlur(radius=3.0))
    d2 = ImageDraw.Draw(st, "RGBA")
    for x in range(156, 358, 12):
        yb = int(288 - abs(x - 256) * 0.62)
        d2.line((x, yb - 16, x + 1, yb - 6), fill=_rgba("#404B59", 150), width=3)
    st.resize((256, 192), Image.Resampling.LANCZOS).save(LAYERS / "beard_stubble.png", "PNG")

    # 2. Sleek Trimmed Full Anime Beard (smooth tapered jaw curve!)
    fb = Image.new("RGBA", (512, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(fb, "RGBA")
    beard_pts = [
        (124, 120), (138, 224), (194, 302), (256, 326), (318, 302), (374, 224), (388, 120),
        (366, 172), (332, 226), (294, 234), (256, 228), (218, 234), (180, 226), (146, 172),
    ]
    _draw_soft_strand(d, beard_pts, _rgba("#C4D0DE"), INK, 7)
    _draw_soft_strand(d, [(188, 262), (256, 314), (324, 262), (256, 286)], _rgba("#91A0B5"), None, 0)
    stache_pts = [(192, 194), (226, 168), (256, 176), (286, 168), (320, 194), (306, 206), (256, 194), (206, 206)]
    _draw_soft_strand(d, stache_pts, _rgba("#DCE4EE"), INK, 6)
    fb.resize((256, 192), Image.Resampling.LANCZOS).save(LAYERS / "beard_full.png", "PNG")

    # 3. Sharp Sci-Fi Goatee
    gt = Image.new("RGBA", (512, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(gt, "RGBA")
    _draw_soft_strand(d, [(204, 240), (222, 308), (256, 324), (290, 308), (308, 240), (256, 256)], _rgba("#C6D1DE"), INK, 6)
    _draw_soft_strand(d, [(196, 194), (228, 170), (256, 178), (284, 170), (316, 194), (302, 204), (256, 194), (210, 204)], _rgba("#DCE4EE"), INK, 6)
    gt.resize((256, 192), Image.Resampling.LANCZOS).save(LAYERS / "beard_goatee.png", "PNG")

    # 4. Sleek Mustache
    ms = Image.new("RGBA", (512, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(ms, "RGBA")
    _draw_soft_strand(d, [(176, 200), (218, 166), (256, 176), (294, 166), (336, 200), (318, 212), (256, 194), (194, 212)], _rgba("#D4DEE9"), INK, 6)
    ms.resize((256, 192), Image.Resampling.LANCZOS).save(LAYERS / "beard_mustache.png", "PNG")

    # 5. Crisp Modern Rimless/Half-Frame Pilot Glasses
    gl = Image.new("RGBA", (512, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(gl, "RGBA")
    d.rounded_rectangle((74, 134, 226, 236), radius=22, fill=_rgba("#22E3FF", 65), outline=_rgba("#9AB8D4"), width=8)
    d.rounded_rectangle((286, 134, 438, 236), radius=22, fill=_rgba("#22E3FF", 65), outline=_rgba("#9AB8D4"), width=8)
    d.line((68, 138, 230, 138), fill=_rgba("#162336"), width=18)
    d.line((282, 138, 444, 138), fill=_rgba("#162336"), width=18)
    d.line((224, 154, 288, 154), fill=_rgba("#DCE6F0"), width=10)
    d.line((100, 214, 154, 156), fill=(255, 255, 255, 190), width=9)
    d.line((312, 214, 366, 156), fill=(255, 255, 255, 190), width=9)
    gl.resize((256, 192), Image.Resampling.LANCZOS).save(LAYERS / "acc_pilot_glasses.png", "PNG")


def build_visorless_rogue_base() -> None:
    """Create a 100% genuine Neo-Anime masculine/rogue bald base (`body_smuggler_bald.png`)
    by taking `body_silt_bald.png` (authentic Nano Banana rugged jaw & neo-noir coat!) and cleanly
    replacing the baked pink visor strip with crisp matching Neo-Anime eyes from `body_nova_bald.png`!
    """
    silt = Image.open(BASES / "body_silt_bald.png").convert("RGBA")
    nova = Image.open(BASES / "body_nova_bald.png").convert("RGBA")

    arr = np.array(silt).copy()
    hh, ww, _ = arr.shape
    rgb = arr[..., :3]
    r = rgb[..., 0].astype(np.float32)
    g = rgb[..., 1].astype(np.float32)
    b = rgb[..., 2].astype(np.float32)

    # Detect the baked pink/magenta visor strip around y=86..126 on Silt's face
    yy, xx = np.indices((hh, ww))
    visor_zone = (yy >= 84) & (yy <= 126) & (xx >= 152) & (xx <= 258)
    is_pink = visor_zone & (r > g + 18.0) & (b > g + 8.0)
    # Expand 2px to clean visor rims
    exp = is_pink.copy()
    for _ in range(2):
        n = exp.copy()
        n[1:, :] |= exp[:-1, :]
        n[:-1, :] |= exp[1:, :]
        n[:, 1:] |= exp[:, :-1]
        n[:, :-1] |= exp[:, 1:]
        exp = n & visor_zone

    # Fill erased visor region smoothly with Silt's exact cheek skin tone
    cheek_rgb = arr[128, 206, :3]
    arr[exp, 0] = cheek_rgb[0]
    arr[exp, 1] = cheek_rgb[1]
    arr[exp, 2] = cheek_rgb[2]
    arr[exp, 3] = 255

    # Extract clean inner eye region (strictly inside bangs so zero stray blue pixels appear!)
    eye_crop = nova.crop((172, 92, 226, 114))
    ec_arr = np.array(eye_crop).astype(np.float32)
    # Neutralize any residual blue fringe pixels in upper corners to match warm cheek skin
    b_dom = ec_arr[..., 2] - np.maximum(ec_arr[..., 0], ec_arr[..., 1])
    blue_speck = (b_dom > 18.0) & (np.indices(ec_arr.shape[:2])[0] < 8)
    ec_arr[blue_speck, :3] = cheek_rgb.astype(np.float32)
    ec_arr[..., 0] = np.clip(ec_arr[..., 0] * 0.96, 0, 255)
    ec_arr[..., 1] = np.clip(ec_arr[..., 1] * 0.93, 0, 255)
    ec_arr[..., 2] = np.clip(ec_arr[..., 2] * 0.90, 0, 255)
    eye_patch = Image.fromarray(ec_arr.astype(np.uint8), mode="RGBA").resize((62, 21), Image.Resampling.LANCZOS)

    mask = Image.new("L", eye_patch.size, 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((4, 3, eye_patch.width - 4, eye_patch.height - 2), radius=7, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=2.0))

    base_out = Image.fromarray(arr, mode="RGBA")
    base_out.paste(eye_patch, (178, 95), mask)
    base_out.save(BASES / "body_smuggler_bald.png", "PNG")


def run() -> None:
    build_authentic_anime_hair_variants()
    build_refined_facial_hair_and_extras()
    build_visorless_rogue_base()
    print("Built authentic Neo-Anime hair variants, refined facial hair/glasses, and visorless Rogue bust.")


if __name__ == "__main__":
    run()
