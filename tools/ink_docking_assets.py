"""Ink pass for docking assets: normal-guided #0B1220 ink on 4x raw renders, downscale to final
sprites in godot_project/assets/sprites/sector/, and build the QA contact sheet.
Run after render_docking_assets.py:  python tools/ink_docking_assets.py
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAW = Path("blender_assets/_raw_docking")
OUT = Path("godot_project/assets/sprites/sector")
SHEET = Path("qa/asset_sheets/m3_docking_assets_sheet.png")
ASSETS = {"tugboat_drone": 256, "docking_collar_ring": 256, "cargo_pod_drift": 192}
INK = np.array([11, 18, 32], dtype=np.float32) / 255.0
SS = 4


def _dilate(a: np.ndarray, r: int) -> np.ndarray:
    im = Image.fromarray((a * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.MaxFilter(2 * r + 1)), dtype=np.float32) / 255.0


def _premul_down(rgba: np.ndarray, size: int) -> Image.Image:
    p = rgba.copy()
    p[..., :3] *= p[..., 3:4]
    ims = [Image.fromarray(p[..., i]).resize((size, size), Image.LANCZOS) for i in range(4)]
    q = np.stack([np.asarray(i, dtype=np.float32) for i in ims], -1)
    al = q[..., 3:4]
    q[..., :3] = np.where(al > 1e-4, q[..., :3] / np.maximum(al, 1e-4), 0.0)
    return Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def ink(aid: str, size: int) -> tuple[Image.Image, Image.Image]:
    diff = np.asarray(Image.open(RAW / f"{aid}.png").convert("RGBA"), dtype=np.float32) / 255.0
    norm = np.asarray(Image.open(RAW / f"{aid}_normal.png").convert("RGBA"), dtype=np.float32) / 255.0
    a = (diff[..., 3] > 0.5).astype(np.float32)
    rgb = diff[..., :3]
    # outer contour: ~1.5px at final res, drawn outside the silhouette
    outer = np.clip(_dilate(a, 5) - a, 0, 1)
    # inner creases from normal-map discontinuities + albedo luminance steps
    n = norm[..., :3]
    p = np.pad(n, ((1, 1), (1, 1), (0, 0)), mode="edge")
    gx = np.linalg.norm(p[1:-1, 2:] - p[1:-1, :-2], axis=-1)
    gy = np.linalg.norm(p[2:, 1:-1] - p[:-2, 1:-1], axis=-1)
    crease = np.clip((np.hypot(gx, gy) - 0.16) / 0.25, 0, 1) * a
    lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    lp = np.pad(lum, 1, mode="edge")
    lg = np.hypot(lp[1:-1, 2:] - lp[1:-1, :-2], lp[2:, 1:-1] - lp[:-2, 1:-1])
    mat = np.clip((lg - 0.12) / 0.2, 0, 1) * a * 0.8
    inner = np.maximum(crease * 0.85, mat)
    inner = np.clip(_dilate(inner, 1) * 0.0 + inner, 0, 1)
    # inner edge of silhouette ink too
    inner = np.maximum(inner, np.clip(a - (1 - _dilate(1 - a, 3)), 0, 1))
    ink_m = np.clip(np.maximum(outer, inner), 0, 1)
    rgb = np.clip((rgb - 0.45) * 1.06 + 0.47, 0, 1)
    out_rgb = rgb * (1 - ink_m[..., None]) + INK * ink_m[..., None]
    out_a = np.maximum(a, outer)
    out = np.dstack([out_rgb, out_a]).astype(np.float32)
    nrm = np.dstack([n, out_a]).astype(np.float32)
    nrm[..., :3] = np.where(outer[..., None] > 0, np.array([0.5, 0.5, 1.0], dtype=np.float32), nrm[..., :3])
    return _premul_down(out, size), _premul_down(nrm, size)


def sheet(items: list[tuple[str, Image.Image, Image.Image]]) -> None:
    cell = 288
    W, H = cell * 2 + 40, cell * len(items) + 20 * (len(items) + 1)
    sh = Image.new("RGBA", (W, H), (11, 18, 32, 255))
    d = ImageDraw.Draw(sh)
    for i, (name, df, nm) in enumerate(items):
        y = 20 + i * (cell + 20)
        for j, im in enumerate((df, nm)):
            x = 20 + j * cell
            sh.alpha_composite(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2))
        d.text((24, y + 2), f"{name} (diffuse | normal)", fill=(34, 227, 255, 255))
    SHEET.parent.mkdir(parents=True, exist_ok=True)
    sh.convert("RGB").save(SHEET)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    items = []
    for aid, size in ASSETS.items():
        d, n = ink(aid, size)
        d.save(OUT / f"{aid}.png")
        n.save(OUT / f"{aid}_normal.png")
        items.append((aid, d, n))
        print("inked", aid, d.size)
    sheet(items)


if __name__ == "__main__":
    main()
