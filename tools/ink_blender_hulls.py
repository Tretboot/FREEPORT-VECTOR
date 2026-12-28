"""Post-processes Blender 5.3 diffuse renders using their matching 3D Tangent-Space Normal Maps
to synthesize razor-sharp Clean Neo-Anime `#0B1220` ink outlines along every 3D silhouette,
bevel crease, panel seam, turret, and louver — matching `patrol_corvette.png` & `style_a`!
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

SPRITES = Path("godot_project/assets/sprites/ships")
SHIPS = ["sc_wren_1", "mv_kestrel_7", "fv_albatross_heavy", "sc_dart_viper"]


def ink_ship(ship_id: str) -> None:
    diff_path = SPRITES / f"{ship_id}_hull.png"
    norm_path = SPRITES / f"{ship_id}_hull_normal.png"
    diff_im = Image.open(diff_path).convert("RGBA")
    norm_im = Image.open(norm_path).convert("RGBA")

    diff = np.asarray(diff_im, dtype=np.float32)
    norm = np.asarray(norm_im, dtype=np.float32)
    alpha = diff[:, :, 3] / 255.0

    # 1. Outer silhouette ink border from alpha gradient
    a_pad = np.pad(alpha, 2, mode="edge")
    # Dilate slightly inside & outside alpha boundary for crisp outer comic contour
    a_max = np.maximum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
        a_pad[1:-3, 1:-3], a_pad[3:-1, 3:-1], a_pad[1:-3, 3:-1], a_pad[3:-1, 1:-3],
        a_pad[0:-4, 2:-2], a_pad[4:, 2:-2], a_pad[2:-2, 0:-4], a_pad[2:-2, 4:],
    ])
    a_min = np.minimum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
        a_pad[1:-3, 1:-3], a_pad[3:-1, 3:-1], a_pad[1:-3, 3:-1], a_pad[3:-1, 1:-3],
    ])
    sil_edge = np.clip((a_max - a_min) * 1.4, 0.0, 1.0)

    # 2. 3D Normal-Map & Luminance discontinuity -> crisp interior armor panel & crease ink!
    n_rgb = norm[:, :, :3] / 255.0
    n_pad = np.pad(n_rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")
    gx_n = np.linalg.norm(n_pad[1:-1, 2:, :] - n_pad[1:-1, :-2, :], axis=-1)
    gy_n = np.linalg.norm(n_pad[2:, 1:-1, :] - n_pad[:-2, 1:-1, :], axis=-1)
    norm_edge = np.hypot(gx_n, gy_n)
    # Threshold so smooth curved bevels stay clean while sharp panel seams & turrets ink crisply!
    crease_ink = np.clip((norm_edge - 0.14) / 0.24, 0.0, 1.0) * alpha

    # Also catch subtle albedo material transitions (e.g. titanium plate vs dark vent / cyan stripe)
    lum = (diff[:, :, 0] * 0.299 + diff[:, :, 1] * 0.587 + diff[:, :, 2] * 0.114) / 255.0
    l_pad = np.pad(lum, 1, mode="edge")
    l_grad = np.hypot(l_pad[1:-1, 2:] - l_pad[1:-1, :-2], l_pad[2:, 1:-1] - l_pad[:-2, 1:-1])
    mat_ink = np.clip((l_grad - 0.10) / 0.20, 0.0, 1.0) * alpha * 0.85

    # Combine crisp ink mask (#0B1220)
    ink = np.clip(np.maximum(sil_edge * 0.96, np.maximum(crease_ink * 0.86, mat_ink)), 0.0, 1.0)

    # Subtle micro-contrast boost on titanium plates so hulls pop sharply against dark space
    rgb = diff[:, :, :3] / 255.0
    rgb = np.clip((rgb - 0.45) * 1.08 + 0.48, 0.0, 1.0)

    # Subtle crisp specular rim-catch on top-left facing bevels (norm_x < 0.45 or norm_y < 0.45)
    top_left_catch = np.clip(((0.46 - n_rgb[:, :, 0]) + (0.46 - n_rgb[:, :, 1])) * 0.55, 0.0, 0.18) * alpha
    rgb = np.clip(rgb + top_left_catch[:, :, None], 0.0, 1.0)

    ink_col = np.array([11.0 / 255.0, 18.0 / 255.0, 32.0 / 255.0], dtype=np.float32)
    out_rgb = rgb * (1.0 - ink[:, :, None]) + ink_col[None, None, :] * ink[:, :, None]
    out_alpha = np.clip(np.maximum(alpha, sil_edge * 0.95), 0.0, 1.0)

    out = np.zeros_like(diff, dtype=np.uint8)
    out[:, :, :3] = np.clip(out_rgb * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(out_alpha * 255.0, 0, 255).astype(np.uint8)

    Image.fromarray(out, mode="RGBA").save(diff_path, "PNG")
    print(f"[InkPass] Enhanced {diff_path.name} with crisp 3D-normal Clean Neo-Anime ink lines.")


if __name__ == "__main__":
    for sid in SHIPS:
        ink_ship(sid)
