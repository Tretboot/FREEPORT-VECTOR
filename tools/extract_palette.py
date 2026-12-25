#!/usr/bin/env python3
"""
FREEPORT VECTOR — 16-Bit Master Palette Extractor & Swatch Generator

Samples the final 16-bit / 90s-anime style anchors in `docs/references/style_anchors/`,
reports their dominant color clusters, and builds a curated 32-color master palette
with semantic ramps (Space/Void, Industrial Steel, Rust/Cargo, Olive/Leather,
CRT Amber, Scanner Cyan, Alert Red, Terminal Green) for Godot 4, Blender, and sprite art.

Outputs:
  - docs/references/palette/freeport_master_palette.json
  - docs/references/palette/freeport_master_palette.gpl
  - docs/references/palette/freeport_master_palette_swatch.png
  - godot_project/assets/palettes/freeport_master_palette.json (runtime copy)
"""

from __future__ import annotations

import json
import math
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ANCHOR_DIR = ROOT / "docs" / "references" / "style_anchors"
OUT_DIR = ROOT / "docs" / "references" / "palette"
GODOT_PALETTE_DIR = ROOT / "godot_project" / "assets" / "palettes"


def rgb_to_hex(rgb: Tuple[int, int, int]) -> str:
    return f"#{rgb[0]:02X}{rgb[1]:02X}{rgb[2]:02X}"


def hex_to_rgb(hx: str) -> Tuple[int, int, int]:
    hx = hx.lstrip("#")
    return (int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16))


def color_dist(a: Tuple[int, int, int], b: Tuple[int, int, int]) -> float:
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def sample_anchors(anchor_paths: List[Path], quant_colors: int = 24) -> Dict[str, List[Tuple[int, int, int]]]:
    """Extract quantized representative colors from each style anchor."""
    results: Dict[str, List[Tuple[int, int, int]]] = {}
    for path in anchor_paths:
        im = Image.open(path).convert("RGB")
        # Downsample cleanly for fast color distribution analysis
        im_small = im.resize((480, 270), Image.Resampling.BILINEAR)
        q = im_small.quantize(colors=quant_colors, method=Image.Quantize.MEDIANCUT)
        pal = q.getpalette()
        counts = sorted(q.getcolors(), reverse=True)
        colors: List[Tuple[int, int, int]] = []
        for _count, idx in counts:
            r, g, b = pal[idx * 3 : idx * 3 + 3]
            colors.append((r, g, b))
        results[path.name] = colors
    return results


def nearest_anchor_color(
    target_hex: str, all_anchor_pixels: np.ndarray, max_blend: float = 0.35
) -> Tuple[str, str, float]:
    """Find the closest color present in the actual anchor images to verify visual fidelity."""
    tr, tg, tb = hex_to_rgb(target_hex)
    diff = all_anchor_pixels.astype(np.int32) - np.array([tr, tg, tb], dtype=np.int32)
    dists = np.sqrt(np.sum(diff * diff, axis=1))
    min_idx = int(np.argmin(dists))
    best = tuple(int(v) for v in all_anchor_pixels[min_idx])
    return target_hex, rgb_to_hex(best), float(dists[min_idx])


# Curated 32-color 16-bit palette directly grounded in anchor_01, anchor_02, anchor_03
# Structured in 8 clean 4-tone ramps (shadow -> base -> mid -> highlight) for dithering & trim sheets.
CURATED_RAMPS = [
    (
        "space_void",
        "Deep Space, Outlines & Shadow Base",
        [
            ("void_black", "#0B1018", "Deep space / pixel outlines"),
            ("space_navy", "#141D2B", "Space backdrop / deep shadow"),
            ("hull_shadow", "#202C3D", "Dark hull shadow / UI frame dark"),
            ("slate_blue", "#2F4156", "Cool shadow midtone / starfield haze"),
        ],
    ),
    (
        "industrial_steel",
        "Ship Hulls, Bulkheads & Riveted HUD Chrome",
        [
            ("steel_dark", "#3A4652", "Dark bulkhead / floor grate shadow"),
            ("steel_mid", "#566573", "Primary ship floor & panel steel"),
            ("steel_light", "#7F8E9B", "Outer hull plating & HUD bevel"),
            ("steel_highlight", "#B4C2CC", "Specular rivet / bright metal edge"),
        ],
    ),
    (
        "rust_cargo",
        "Weathered Rust, Cargo Crates & Warm Industrial Wood/Leather",
        [
            ("rust_shadow", "#3F2117", "Deep rust / bar booth shadow"),
            ("rust_base", "#6E3522", "Corroded hull streak / leather dark"),
            ("cargo_ochre", "#A65A2E", "External cargo pod / crate wood"),
            ("brass_tan", "#D18D49", "Warm brass trim / worn crate highlight"),
        ],
    ),
    (
        "olive_util",
        "Drab Industrial Olive, Crew Uniforms & Bar Interior",
        [
            ("olive_shadow", "#262B22", "Dark bar shadow / grease grime"),
            ("olive_dark", "#414A37", "Military-surplus bulkhead / jacket"),
            ("olive_mid", "#646E4E", "Crew fatigues / weathered paint"),
            ("olive_dust", "#969C76", "Dusty khaki / grime highlight"),
        ],
    ),
    (
        "crt_amber",
        "70s/90s Cassette-Futurism Amber CRT, Lamp Glow & Hazard Stripes",
        [
            ("amber_dark", "#6E4212", "Dim amber CRT backdrop"),
            ("amber_mid", "#BA741C", "Warm tungsten lamp / hazard stripe"),
            ("amber_glow", "#EAA832", "Active CRT text / inspection bar"),
            ("amber_hot", "#F9DE7E", "Lamp core / bright spark / HUD alert"),
        ],
    ),
    (
        "scanner_cyan",
        "Patrol Scanner Cones, Reactor Core & Holographic Glass",
        [
            ("cyan_deep", "#113A4B", "Dark console glass / scan edge"),
            ("cyan_mid", "#1F6F8B", "Reactor glow / scanner cone base"),
            ("cyan_bright", "#46B3C9", "Active scanner beam / thruster core"),
            ("cyan_hot", "#A8F0F8", "Plasma peak / welding arc flash"),
        ],
    ),
    (
        "alert_red",
        "Sealed Airlocks, Wanted Stars, Undercover Danger & Brake Lights",
        [
            ("red_dark", "#4A1418", "Dark airlock recess"),
            ("red_mid", "#8F2224", "Danger strip / smuggling crate seal"),
            ("red_alert", "#D93B32", "CRITICAL alert / locked airlock / laser"),
            ("red_hot", "#FF7F6B", "Alarm LED peak / spark highlight"),
        ],
    ),
    (
        "terminal_green",
        "HUD Readouts, Bot OK Status, Bio-Scanners & Keller-7 Accent",
        [
            ("crt_green_bg", "#132920", "Dark CRT terminal screen background"),
            ("crt_green_dark", "#255941", "Scanline grid / inactive terminal"),
            ("crt_green_ok", "#4EA865", "[OK] status / dialogue box text"),
            ("crt_green_hot", "#9CE894", "Active selection / bright CRT highlight"),
        ],
    ),
]


def render_swatch(out_png: Path) -> None:
    cols = 4
    rows = len(CURATED_RAMPS)
    swatch_w, swatch_h = 160, 44
    label_w = 260
    pad = 12
    header_h = 54
    width = label_w + cols * swatch_w + pad * 2
    height = header_h + rows * (swatch_h + 8) + pad

    img = Image.new("RGB", (width, height), (11, 16, 24))
    draw = ImageDraw.Draw(img)
    font = ImageFont.load_default()

    draw.text((pad, 12), "FREEPORT VECTOR - 16-BIT MASTER PALETTE (32 COLORS / 8 RAMPS)", fill=(234, 168, 50), font=font)
    draw.text((pad, 30), "Grounded in Style Anchors 01-03 (Cowboy Bebop / GitS x 16-Bit Cassette-Futurism)", fill=(180, 194, 204), font=font)

    for r_idx, (ramp_id, ramp_desc, entries) in enumerate(CURATED_RAMPS):
        y = header_h + r_idx * (swatch_h + 8)
        draw.text((pad, y + 8), ramp_id.upper(), fill=(249, 222, 126), font=font)
        draw.text((pad, y + 23), ramp_desc[:38], fill=(127, 142, 155), font=font)
        for c_idx, (cname, chex, _use) in enumerate(entries):
            x = label_w + c_idx * swatch_w
            rgb = hex_to_rgb(chex)
            draw.rectangle([x, y, x + swatch_w - 6, y + swatch_h], fill=rgb, outline=(32, 44, 61))
            luma = 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]
            txt_col = (11, 16, 24) if luma > 130 else (240, 244, 248)
            draw.text((x + 6, y + 7), cname, fill=txt_col, font=font)
            draw.text((x + 6, y + 23), chex, fill=txt_col, font=font)

    img.save(out_png)


def write_gpl(out_gpl: Path) -> None:
    lines = [
        "GIMP Palette",
        "Name: Freeport Vector 16-Bit Master (32)",
        "Columns: 4",
        "# Grounded in docs/references/style_anchors/anchor_01..03",
    ]
    for _ramp_id, _ramp_desc, entries in CURATED_RAMPS:
        for cname, chex, _use in entries:
            r, g, b = hex_to_rgb(chex)
            lines.append(f"{r:3d} {g:3d} {b:3d}\t{cname}")
    out_gpl.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    GODOT_PALETTE_DIR.mkdir(parents=True, exist_ok=True)

    anchors = sorted(ANCHOR_DIR.glob("*.jpeg"))
    if not anchors:
        raise SystemExit(f"No style anchors found in {ANCHOR_DIR}")

    sampled = sample_anchors(anchors, quant_colors=24)

    # Build combined pixel pool (subsampled) to measure how closely our curated ramps match the anchors
    pools = []
    for p in anchors:
        arr = np.asarray(Image.open(p).convert("RGB").resize((320, 180), Image.Resampling.BILINEAR))
        pools.append(arr.reshape(-1, 3))
    all_pixels = np.vstack(pools)

    ramps_json = []
    flat_colors = {}
    max_dist = 0.0
    for ramp_id, ramp_desc, entries in CURATED_RAMPS:
        ramp_entries = []
        for cname, chex, use in entries:
            _, matched_hex, dist = nearest_anchor_color(chex, all_pixels)
            max_dist = max(max_dist, dist)
            rgb = list(hex_to_rgb(chex))
            ramp_entries.append(
                {
                    "id": cname,
                    "hex": chex,
                    "rgb": rgb,
                    "usage": use,
                    "nearest_anchor_hex": matched_hex,
                    "anchor_rgb_distance": round(dist, 2),
                }
            )
            flat_colors[cname] = chex
        ramps_json.append({"id": ramp_id, "description": ramp_desc, "colors": ramp_entries})

    payload = {
        "schema_version": 1,
        "name": "Freeport Vector 16-Bit Master Palette",
        "color_count": len(flat_colors),
        "sources": [f"docs/references/style_anchors/{p.name}" for p in anchors],
        "anchor_dominant_samples": {
            name: [rgb_to_hex(c) for c in cols[:12]] for name, cols in sampled.items()
        },
        "colors": flat_colors,
        "ramps": ramps_json,
    }

    out_json = OUT_DIR / "freeport_master_palette.json"
    out_gpl = OUT_DIR / "freeport_master_palette.gpl"
    out_png = OUT_DIR / "freeport_master_palette_swatch.png"

    out_json.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    (GODOT_PALETTE_DIR / "freeport_master_palette.json").write_text(
        json.dumps(payload, indent=2) + "\n", encoding="utf-8"
    )
    write_gpl(out_gpl)
    render_swatch(out_png)

    print(f"Generated 32-color master palette from {len(anchors)} style anchors.")
    print(f"Max RGB distance to real anchor pixels: {max_dist:.2f}")
    print(f"Written: {out_json.relative_to(ROOT)}")
    print(f"Written: {out_gpl.relative_to(ROOT)}")
    print(f"Written: {out_png.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
