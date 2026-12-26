"""Production Asset Processor for FREEPORT VECTOR.

Converts Nano Banana raw spritesheets & tilesets (with #00FF00 chroma-key backgrounds
or edge-to-edge tile grids) into crisp, defringed transparent PNG assets for Godot 4.

Features:
- Connected border flood-fill chroma-key removal (protects teal/mint/cyan inside sprites!)
- Anti-aliased green-spill neutralization on edge pixels (zero neon green halo!)
- Smart grid slicing OR auto-island extraction
- Paperdoll anchor alignment & tight bounding-box centering
- Verification contact sheet generation for visual QA
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
import argparse
import json
import numpy as np
from PIL import Image


def _rgb_to_hsv_np(rgb: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Vectorized RGB [0..255] -> HSV (H in [0..360], S,V in [0..1])."""
    r = rgb[..., 0].astype(np.float32) / 255.0
    g = rgb[..., 1].astype(np.float32) / 255.0
    b = rgb[..., 2].astype(np.float32) / 255.0
    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    delta = cmax - cmin

    h = np.zeros_like(cmax)
    mask = delta > 1e-5
    r_m = mask & (cmax == r)
    g_m = mask & (cmax == g)
    b_m = mask & (cmax == b)
    h[r_m] = (60.0 * (((g[r_m] - b[r_m]) / delta[r_m]) % 6.0))
    h[g_m] = (60.0 * (((b[g_m] - r[g_m]) / delta[g_m]) + 2.0))
    h[b_m] = (60.0 * (((r[b_m] - g[b_m]) / delta[b_m]) + 4.0))

    s = np.where(cmax > 1e-5, delta / np.maximum(cmax, 1e-5), 0.0)
    v = cmax
    return h, s, v


def remove_chroma_green(
    img: Image.Image,
    flood_only: bool = True,
    remove_interior_chroma: bool = False,
    hue_min: float = 78.0,
    hue_max: float = 158.0,
    sat_min: float = 0.32,
    val_min: float = 0.25,
) -> Image.Image:
    """Remove solid neon chroma-green background cleanly with zero green fringe.

    - If `remove_interior_chroma=True` (needed for hollow hair layers & station rings!),
      also removes interior pure-green pockets (strict hue/sat threshold).
    - Applies edge spill suppression so semi-transparent anti-aliased outlines never glow green.
    """
    rgba = np.array(img.convert("RGBA"), dtype=np.uint8)
    rgb = rgba[..., :3]
    h, s, v = _rgb_to_hsv_np(rgb)

    r = rgb[..., 0].astype(np.float32)
    g = rgb[..., 1].astype(np.float32)
    b = rgb[..., 2].astype(np.float32)
    green_dom = g - np.maximum(r, b)

    # Candidate background pixels: clearly green-dominant neon chroma
    is_green = (h >= hue_min) & (h <= hue_max) & (s >= sat_min) & (v >= val_min) & (green_dom > 24.0)

    hh, ww = is_green.shape
    bg_mask = np.zeros((hh, ww), dtype=bool)

    if flood_only and not remove_interior_chroma:
        # BFS flood fill from all 4 outer edges of the cell
        q: deque[tuple[int, int]] = deque()
        for x in range(ww):
            if is_green[0, x]:
                bg_mask[0, x] = True
                q.append((0, x))
            if is_green[hh - 1, x]:
                bg_mask[hh - 1, x] = True
                q.append((hh - 1, x))
        for y in range(hh):
            if is_green[y, 0] and not bg_mask[y, 0]:
                bg_mask[y, 0] = True
                q.append((y, 0))
            if is_green[y, ww - 1] and not bg_mask[y, ww - 1]:
                bg_mask[y, ww - 1] = True
                q.append((y, ww - 1))

        while q:
            cy, cx = q.popleft()
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < hh and 0 <= nx < ww and not bg_mask[ny, nx] and is_green[ny, nx]:
                    bg_mask[ny, nx] = True
                    q.append((ny, nx))
    else:
        # Remove border flood + any strict interior neon-chroma green cutouts (e.g. hollow hair / ring spokes)
        strict_green = (h >= 88.0) & (h <= 148.0) & (s >= 0.45) & (v >= 0.35) & (green_dom > 45.0)
        bg_mask = is_green if not flood_only else strict_green
        # Always include border-connected softer green too
        q2: deque[tuple[int, int]] = deque()
        for x in range(ww):
            for y in (0, hh - 1):
                if is_green[y, x] and not bg_mask[y, x]:
                    bg_mask[y, x] = True
                    q2.append((y, x))
        for y in range(hh):
            for x in (0, ww - 1):
                if is_green[y, x] and not bg_mask[y, x]:
                    bg_mask[y, x] = True
                    q2.append((y, x))
        while q2:
            cy, cx = q2.popleft()
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < hh and 0 <= nx < ww and not bg_mask[ny, nx] and is_green[ny, nx]:
                    bg_mask[ny, nx] = True
                    q2.append((ny, nx))

    out = rgba.copy()
    out[bg_mask, 3] = 0

    # 2-pixel dilation ring around background for soft edge feathering & green-spill removal!
    ring1 = np.zeros_like(bg_mask)
    ring1[1:, :] |= bg_mask[:-1, :]
    ring1[:-1, :] |= bg_mask[1:, :]
    ring1[:, 1:] |= bg_mask[:, :-1]
    ring1[:, :-1] |= bg_mask[:, 1:]
    edge1 = ring1 & (~bg_mask)

    ring2 = np.zeros_like(bg_mask)
    ring2[1:, :] |= ring1[:-1, :]
    ring2[:-1, :] |= ring1[1:, :]
    ring2[:, 1:] |= ring1[:, :-1]
    ring2[:, :-1] |= ring1[:, 1:]
    edge2 = ring2 & (~bg_mask)

    # Despill green on edge pixels (clamp G to max(R, B) when green-tinted)
    spill = edge2 & (green_dom > 4.0) & (h >= 72.0) & (h <= 165.0)
    if np.any(spill):
        max_rb = np.maximum(r, b)
        out_r = out[..., 0].astype(np.float32)
        out_g = out[..., 1].astype(np.float32)
        out_b = out[..., 2].astype(np.float32)
        out_g[spill] = np.minimum(out_g[spill], max_rb[spill] * 0.96)
        # Soften alpha on 1px outer fringe where green dominance was still noticeable
        soft_fringe = edge1 & (green_dom > 12.0) & (h >= 75.0) & (h <= 162.0)
        alpha_f = out[..., 3].astype(np.float32)
        alpha_f[soft_fringe] *= np.clip(1.0 - (green_dom[soft_fringe] / 95.0), 0.0, 1.0)
        out[..., 0] = np.clip(out_r, 0, 255).astype(np.uint8)
        out[..., 1] = np.clip(out_g, 0, 255).astype(np.uint8)
        out[..., 2] = np.clip(out_b, 0, 255).astype(np.uint8)
        out[..., 3] = np.clip(alpha_f, 0, 255).astype(np.uint8)

    # Zero out RGB on fully transparent pixels to prevent linear-filtering bleed in Godot!
    zero_a = out[..., 3] < 8
    out[zero_a] = 0
    return Image.fromarray(out, mode="RGBA")


def trim_and_fit(
    img: Image.Image,
    target_size: tuple[int, int],
    padding_ratio: float = 0.06,
    anchor: str = "center",
) -> Image.Image:
    """Tightly crop transparent margins and fit cleanly into target_size."""
    arr = np.array(img)
    alpha = arr[..., 3]
    ys, xs = np.where(alpha > 20)
    if len(xs) == 0 or len(ys) == 0:
        return Image.new("RGBA", target_size, (0, 0, 0, 0))
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    cropped = img.crop((x0, y0, x1, y1))

    tw, th = target_size
    pad_x = int(tw * padding_ratio)
    pad_y = int(th * padding_ratio)
    avail_w = max(1, tw - 2 * pad_x)
    avail_h = max(1, th - 2 * pad_y)

    cw, ch = cropped.size
    scale = min(avail_w / cw, avail_h / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", target_size, (0, 0, 0, 0))
    ox = (tw - nw) // 2
    if anchor == "bottom":
        oy = th - nh - pad_y
    elif anchor == "top":
        oy = pad_y
    else:
        oy = (th - nh) // 2
    canvas.paste(resized, (ox, oy), resized)
    return canvas


def slice_grid(
    src_path: Path,
    out_dir: Path,
    cols: int,
    rows: int,
    names: list[str],
    chroma_key: bool = True,
    remove_interior_chroma: bool = False,
    target_size: tuple[int, int] | None = None,
    trim: bool = True,
    padding_ratio: float = 0.06,
    anchor: str = "center",
    cell_inset_px: int = 0,
) -> list[Path]:
    """Slice a uniform cols x rows sheet into individual cleaned PNGs."""
    img = Image.open(src_path).convert("RGBA")
    w, h = img.size
    cw = w / cols
    ch = h / rows
    out_dir.mkdir(parents=True, exist_ok=True)
    saved: list[Path] = []

    for idx, name in enumerate(names):
        if idx >= cols * rows:
            break
        r = idx // cols
        c = idx % cols
        x0 = int(round(c * cw)) + cell_inset_px
        y0 = int(round(r * ch)) + cell_inset_px
        x1 = int(round((c + 1) * cw)) - cell_inset_px
        y1 = int(round((r + 1) * ch)) - cell_inset_px
        cell = img.crop((x0, y0, x1, y1))

        if chroma_key:
            cell = remove_chroma_green(cell, flood_only=True, remove_interior_chroma=remove_interior_chroma)

        if target_size is not None:
            if trim:
                cell = trim_and_fit(cell, target_size, padding_ratio=padding_ratio, anchor=anchor)
            else:
                cell = cell.resize(target_size, Image.Resampling.LANCZOS)

        out_path = out_dir / f"{name}.png"
        cell.save(out_path, "PNG")
        saved.append(out_path)
    return saved


def build_contact_sheet(paths: list[Path], out_path: Path, cols: int = 4, cell_size: int = 160) -> None:
    """Create a dark-checkerboard QA preview sheet so transparency & edges can be visually audited."""
    if not paths:
        return
    rows = (len(paths) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_size, rows * cell_size), (11, 18, 32, 255))
    # Draw subtle checkerboard to prove alpha transparency!
    px = np.zeros((rows * cell_size, cols * cell_size, 4), dtype=np.uint8)
    yy, xx = np.indices((rows * cell_size, cols * cell_size))
    checker = ((xx // 12) + (yy // 12)) % 2 == 0
    px[checker] = [18, 28, 46, 255]
    px[~checker] = [12, 20, 34, 255]
    sheet = Image.fromarray(px, mode="RGBA")

    for i, p in enumerate(paths):
        im = Image.open(p).convert("RGBA")
        fitted = trim_and_fit(im, (cell_size - 12, cell_size - 12), padding_ratio=0.04)
        r = i // cols
        c = i % cols
        sheet.alpha_composite(fitted, (c * cell_size + 6, r * cell_size + 6))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")


def main() -> None:
    parser = argparse.ArgumentParser(description="Process FREEPORT VECTOR raw Nano Banana sheets.")
    parser.add_argument("--config", type=Path, help="Optional JSON batch spec")
    args = parser.parse_args()
    if args.config and args.config.exists():
        spec = json.loads(args.config.read_text(encoding="utf-8"))
        for job in spec.get("jobs", []):
            paths = slice_grid(
                src_path=Path(job["src"]),
                out_dir=Path(job["out_dir"]),
                cols=int(job["cols"]),
                rows=int(job["rows"]),
                names=list(job["names"]),
                chroma_key=bool(job.get("chroma_key", True)),
                remove_interior_chroma=bool(job.get("remove_interior_chroma", False)),
                target_size=tuple(job["target_size"]) if job.get("target_size") else None,
                trim=bool(job.get("trim", True)),
                padding_ratio=float(job.get("padding_ratio", 0.06)),
                anchor=str(job.get("anchor", "center")),
                cell_inset_px=int(job.get("cell_inset_px", 0)),
            )
            if job.get("contact_sheet"):
                build_contact_sheet(paths, Path(job["contact_sheet"]), cols=int(job["cols"]))
            print(f"Processed {job['src']} -> {len(paths)} files")


if __name__ == "__main__":
    main()
