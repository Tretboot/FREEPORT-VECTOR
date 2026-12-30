# -*- coding: utf-8 -*-
"""FREEPORT VECTOR — Model Lab v2: export pre-existing .blend scenes (never exported before)
to GLB + render proof shots. Targets: wreck_drift_04, cargo_pod_drift, fortuna_rex.

Run:
  G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\model_lab_v2\\export_existing_scenes.py
"""
from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from common import OUT_GLB_PROPS, bench, export_glb, render_turntable, clear_scene  # noqa: E402

SCENES = Path(__file__).resolve().parents[2] / "scenes"
TARGETS = ["wreck_drift_04", "cargo_pod_drift", "fortuna_rex"]


def main():
    bench("=== export_existing_scenes START ===")
    for tag in TARGETS:
        src = SCENES / f"{tag}.blend"
        if not src.exists():
            bench(f"SKIP {tag}: source missing")
            continue
        t0 = time.time()
        clear_scene()
        bpy.ops.wm.open_mainfile(filepath=str(src))
        bench(f"open {tag}.blend: {time.time()-t0:.1f}s")
        export_glb(OUT_GLB_PROPS / f"{tag}.glb")
        render_turntable(tag, views=2, res=560, samples=12)
    bench("=== export_existing_scenes DONE ===")


if __name__ == "__main__":
    main()