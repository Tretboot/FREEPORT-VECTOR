"""Generates crisp, atmospheric Clean Neo-Anime planets for all 4 Star Systems
AND runs the 3D-normal Clean Neo-Anime ink pass over the giant Blender megastructures!

Produces optimized RGBA PNGs in `godot_project/assets/sprites/sector/`:
  - `planet_vespera_iv.png`    (Nitrogen-Ocean Rim World with Cyan/Navy Seas & Orbital Starport Lights)
  - `planet_ferrum_prime.png`  (Heavy Industrial Slate-Titanium World with Amber Foundry Grids)
  - `planet_sable_ix.png`      (Shadow Nebula Moon with Deep Indigo Craters & Neon-Magenta Outposts)
  - `planet_aurelia_iii.png`   (Core Metropolis World with Turquoise Oceans & Golden City Webs)
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

SECTOR_DIR = Path("godot_project/assets/sprites/sector")


def ink_megastructure(stem: str) -> None:
    diff_path = SECTOR_DIR / f"{stem}.png"
    norm_path = SECTOR_DIR / f"{stem}_normal.png"
    if not diff_path.exists() or not norm_path.exists():
        return
    diff = np.asarray(Image.open(diff_path).convert("RGBA"), dtype=np.float32)
    norm = np.asarray(Image.open(norm_path).convert("RGBA"), dtype=np.float32)
    alpha = diff[:, :, 3] / 255.0

    # Crisp outer silhouette ink border
    a_pad = np.pad(alpha, 2, mode="edge")
    a_max = np.maximum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
        a_pad[1:-3, 1:-3], a_pad[3:-1, 3:-1], a_pad[1:-3, 3:-1], a_pad[3:-1, 1:-3],
    ])
    a_min = np.minimum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
    ])
    sil_edge = np.clip((a_max - a_min) * 1.45, 0.0, 1.0)

    # 3D Normal-Map bevel & module seam ink
    n_rgb = norm[:, :, :3] / 255.0
    n_pad = np.pad(n_rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")
    gx_n = np.linalg.norm(n_pad[1:-1, 2:, :] - n_pad[1:-1, :-2, :], axis=-1)
    gy_n = np.linalg.norm(n_pad[2:, 1:-1, :] - n_pad[:-2, 1:-1, :], axis=-1)
    crease_ink = np.clip((np.hypot(gx_n, gy_n) - 0.15) / 0.24, 0.0, 1.0) * alpha

    lum = (diff[:, :, 0] * 0.299 + diff[:, :, 1] * 0.587 + diff[:, :, 2] * 0.114) / 255.0
    l_pad = np.pad(lum, 1, mode="edge")
    l_grad = np.hypot(l_pad[1:-1, 2:] - l_pad[1:-1, :-2], l_pad[2:, 1:-1] - l_pad[:-2, 1:-1])
    mat_ink = np.clip((l_grad - 0.11) / 0.20, 0.0, 1.0) * alpha * 0.78

    ink = np.clip(np.maximum(sil_edge * 0.94, np.maximum(crease_ink * 0.82, mat_ink)), 0.0, 1.0)
    rgb = np.clip((diff[:, :, :3] / 255.0 - 0.45) * 1.07 + 0.48, 0.0, 1.0)
    top_catch = np.clip(((0.46 - n_rgb[:, :, 0]) + (0.46 - n_rgb[:, :, 1])) * 0.50, 0.0, 0.16) * alpha
    rgb = np.clip(rgb + top_catch[:, :, None], 0.0, 1.0)

    ink_col = np.array([11.0 / 255.0, 18.0 / 255.0, 32.0 / 255.0], dtype=np.float32)
    out_rgb = rgb * (1.0 - ink[:, :, None]) + ink_col[None, None, :] * ink[:, :, None]
    out_alpha = np.clip(np.maximum(alpha, sil_edge * 0.92), 0.0, 1.0)

    out = np.zeros_like(diff, dtype=np.uint8)
    out[:, :, :3] = np.clip(out_rgb * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(out_alpha * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(out, mode="RGBA").save(diff_path, "PNG", optimize=True, compress_level=9)
    # Also optimize normal PNG
    Image.open(norm_path).convert("RGBA").save(norm_path, "PNG", optimize=True, compress_level=9)
    print(f"[MegaInk] Enhanced & compressed {diff_path.name} ({diff_path.stat().st_size // 1024} KB)")


def _fbm_sphere(nx: np.ndarray, ny: np.ndarray, nz: np.ndarray, seed: float) -> np.ndarray:
    """Smooth multi-octave deterministic spherical noise for continents & cloud bands."""
    val = np.zeros_like(nx)
    amp = 0.52
    freq = 2.4
    for oct_i in range(5):
        ph = seed * 1.7 + oct_i * 2.31
        w = (
            np.sin(nx * freq + ph) * np.cos(ny * freq * 1.15 - ph * 0.7)
            + np.cos(nz * freq * 0.9 + ny * freq * 0.6 + ph * 1.3) * 0.65
            + np.sin((nx + nz) * freq * 1.35 - ph * 0.4) * 0.45
        )
        val += w * amp
        freq *= 2.05
        amp *= 0.50
    return val


def generate_planet(
    filename: str,
    ocean_col: tuple[float, float, float],
    land_col: tuple[float, float, float],
    cloud_col: tuple[float, float, float],
    atmo_col: tuple[float, float, float],
    city_col: tuple[float, float, float],
    seed: float,
    res: int = 1024,
) -> None:
    yy, xx = np.mgrid[0:res, 0:res].astype(np.float32)
    u = (xx / (res - 1)) * 2.0 - 1.0
    v = (yy / (res - 1)) * 2.0 - 1.0
    r_planet = 0.82
    r = np.hypot(u, v)
    rn = r / r_planet
    inside = rn <= 1.0

    # Sphere normals
    nx = np.where(inside, u / r_planet, 0.0)
    ny = np.where(inside, v / r_planet, 0.0)
    nz = np.where(inside, np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.0, 1.0)), 0.0)

    # Sunlight from top-left (-0.58, -0.46, 0.67)
    lx, ly, lz = -0.58, -0.46, 0.67
    ndotl = nx * lx + ny * ly + nz * lz
    day = np.clip((ndotl + 0.14) / 0.85, 0.0, 1.0)
    day_smooth = day * day * (3.0 - 2.0 * day)

    # Continents & swirling weather bands
    h_map = _fbm_sphere(nx, ny, nz, seed)
    land_mask = np.clip((h_map - 0.18) * 5.0, 0.0, 1.0)

    # Cloud bands stretched slightly along latitude (y)
    c_map = _fbm_sphere(nx * 0.85, ny * 2.4 + np.sin(nx * 3.0) * 0.25, nz * 0.85, seed + 17.4)
    cloud_mask = np.clip((c_map - 0.22) * 2.4, 0.0, 0.78)

    ocean = np.array(ocean_col, dtype=np.float32)
    land = np.array(land_col, dtype=np.float32)
    cloud = np.array(cloud_col, dtype=np.float32)
    atmo = np.array(atmo_col, dtype=np.float32)
    city = np.array(city_col, dtype=np.float32)

    # Base planetary albedo
    albedo = ocean[None, None, :] * (1.0 - land_mask[:, :, None]) + land[None, None, :] * land_mask[:, :, None]
    # Subtle depth variation
    albedo = np.clip(albedo * (0.86 + 0.22 * np.clip(h_map * 0.5 + 0.5, 0.0, 1.0))[:, :, None], 0.0, 1.0)
    # Mix clouds on top
    albedo = albedo * (1.0 - cloud_mask[:, :, None]) + cloud[None, None, :] * cloud_mask[:, :, None]

    # Ocean specular glint
    hx, hy, hz = lx, ly, lz + 1.0
    hl = math.sqrt(hx * hx + hy * hy + hz * hz)
    spec = np.power(np.clip(nx * (hx / hl) + ny * (hy / hl) + nz * (hz / hl), 0.0, 1.0), 22.0)
    spec *= (1.0 - land_mask) * (1.0 - cloud_mask) * 0.35

    # Night-side glowing orbital starports & city clusters (only on land in night shadow!)
    night = np.clip((-ndotl + 0.04) * 3.0, 0.0, 1.0)
    city_noise = _fbm_sphere(nx * 5.5, ny * 5.5, nz * 5.5, seed + 51.0)
    city_lights = np.clip((city_noise - 0.58) * 7.5, 0.0, 1.0) * land_mask * (1.0 - cloud_mask * 0.7) * night

    # Fresnel atmospheric rim glow
    fresnel = np.power(np.clip(1.0 - nz, 0.0, 1.0), 2.8) * (0.30 + 0.70 * day_smooth)

    lit = albedo * (0.09 + 0.95 * day_smooth)[:, :, None]
    lit += spec[:, :, None] * np.array([0.85, 0.96, 1.0], dtype=np.float32)
    lit += fresnel[:, :, None] * atmo[None, None, :] * 0.85
    lit += city_lights[:, :, None] * city[None, None, :] * 1.15

    # Soft outer atmospheric halo beyond planet edge (rn in [1.0, 1.20])
    halo_t = np.clip(1.0 - (rn - 0.985) / 0.21, 0.0, 1.0)
    halo_alpha = np.where(inside, 1.0, np.power(halo_t, 2.6) * 0.65)
    # Fade halo gently on far night side
    ang_light = np.clip((u * lx + v * ly) / np.maximum(r, 1e-4) * 0.5 + 0.65, 0.22, 1.0)
    halo_alpha = np.where(inside, 1.0, halo_alpha * ang_light)

    # Anti-aliased limb transition
    edge_aa = np.clip((1.0 - rn) * (res * 0.25), 0.0, 1.0)
    rgb = lit * edge_aa[:, :, None] + atmo[None, None, :] * (1.0 - edge_aa[:, :, None]) * 0.92
    alpha = np.where(rn <= 1.0, 1.0, halo_alpha)
    alpha = np.where(rn > 1.20, 0.0, alpha)

    out = np.zeros((res, res, 4), dtype=np.uint8)
    out[:, :, :3] = np.clip(rgb * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    out_path = SECTOR_DIR / filename
    Image.fromarray(out, mode="RGBA").save(out_path, "PNG", optimize=True, compress_level=9)
    print(f"[Planet] Generated {filename} ({out_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    for stem in ["station_kestrel_hub", "fortuna_rex", "wreck_drift_04"]:
        ink_megastructure(stem)

    generate_planet(
        "planet_vespera_iv.png",
        ocean_col=(0.07, 0.22, 0.42),
        land_col=(0.24, 0.41, 0.56),
        cloud_col=(0.82, 0.92, 0.98),
        atmo_col=(0.18, 0.80, 1.0),
        city_col=(0.98, 0.74, 0.28),
        seed=3.2,
    )
    generate_planet(
        "planet_ferrum_prime.png",
        ocean_col=(0.11, 0.16, 0.25),
        land_col=(0.34, 0.40, 0.48),
        cloud_col=(0.68, 0.74, 0.82),
        atmo_col=(0.92, 0.66, 0.28),
        city_col=(1.0, 0.68, 0.18),
        seed=8.7,
    )
    generate_planet(
        "planet_sable_ix.png",
        ocean_col=(0.09, 0.08, 0.20),
        land_col=(0.24, 0.22, 0.38),
        cloud_col=(0.62, 0.52, 0.78),
        atmo_col=(0.95, 0.28, 0.60),
        city_col=(0.20, 0.92, 1.0),
        seed=14.1,
    )
    generate_planet(
        "planet_aurelia_iii.png",
        ocean_col=(0.08, 0.34, 0.50),
        land_col=(0.38, 0.54, 0.62),
        cloud_col=(0.92, 0.96, 1.0),
        atmo_col=(0.35, 0.88, 1.0),
        city_col=(1.0, 0.84, 0.42),
        seed=21.5,
    )
