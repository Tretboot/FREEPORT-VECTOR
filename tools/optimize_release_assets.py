"""Lossless PNG & release footprint optimizer for FREEPORT VECTOR.

1. Re-compresses all PNGs in `godot_project/assets/` with `optimize=True, compress_level=9`
   and zeros out RGB values of fully transparent pixels (alpha == 0) so DEFLATE compresses
   transparent margins dramatically better without ANY visible difference!
2. Reports total asset size before & after.
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image

ASSETS_DIR = Path("godot_project/assets")


def optimize_png(path: Path) -> tuple[int, int]:
    before = path.stat().st_size
    im = Image.open(path)
    if im.mode == "RGBA":
        arr = np.asarray(im).copy()
        zero_a = arr[:, :, 3] == 0
        if np.any(zero_a):
            arr[zero_a, 0] = 0
            arr[zero_a, 1] = 0
            arr[zero_a, 2] = 0
        im = Image.fromarray(arr, mode="RGBA")
    tmp = path.with_suffix(".opt.png")
    im.save(tmp, "PNG", optimize=True, compress_level=9)
    after = tmp.stat().st_size
    if after < before:
        tmp.replace(path)
        return before, after
    tmp.unlink(missing_ok=True)
    return before, before


def main() -> None:
    tot_before = 0
    tot_after = 0
    improved = 0
    for p in sorted(ASSETS_DIR.rglob("*.png")):
        b, a = optimize_png(p)
        tot_before += b
        tot_after += a
        if a < b:
            improved += 1
    saved_mb = (tot_before - tot_after) / (1024 * 1024)
    print(
        f"[OptimizeAssets] Checked PNGs ({improved} shrunk): "
        f"{tot_before / (1024 * 1024):.2f} MB -> {tot_after / (1024 * 1024):.2f} MB "
        f"(saved {saved_mb:.2f} MB)"
    )


if __name__ == "__main__":
    main()
