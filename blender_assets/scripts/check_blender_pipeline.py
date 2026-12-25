"""
Minimal Blender 5.x headless pipeline check for FREEPORT VECTOR.

Generates a tiny low-poly reference crate mesh with flat shading and a simple
rust-colored Principled BSDF material, then exports it to glTF binary (.glb)
to verify automated Blender CLI -> Godot 4 asset export works end-to-end.

Usage:
  blender --background --factory-startup --python blender_assets/scripts/check_blender_pipeline.py
"""

from pathlib import Path
import sys
import bpy

ROOT = Path(__file__).resolve().parents[2]
OUT_GLB = ROOT / "blender_assets" / "exports" / "_smoke_crate.glb"
OUT_GLB.parent.mkdir(parents=True, exist_ok=True)

# Clean default scene
bpy.ops.wm.read_factory_settings(use_empty=True)

# Build minimal low-poly cargo crate (1.0 x 0.8 x 0.8 m)
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.4))
crate = bpy.context.active_object
crate.name = "FV_Smoke_Crate"
crate.scale = (1.0, 0.8, 0.8)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

# Assign master-palette cargo_ochre (#A65A2E) material (Blender 5.x uses nodes by default)
mat = bpy.data.materials.new(name="Mat_CargoOchre")
if mat.node_tree is None:
    mat.use_nodes = True
bsdf = mat.node_tree.nodes.get("Principled BSDF")
if bsdf is not None:
    # sRGB #A65A2E -> approximate linear RGB
    bsdf.inputs["Base Color"].default_value = (0.38, 0.10, 0.03, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
crate.data.materials.append(mat)

# Export .glb for Godot 4
bpy.ops.export_scene.gltf(
    filepath=str(OUT_GLB),
    export_format="GLB",
    use_selection=False,
    export_apply=True,
)

if not OUT_GLB.exists() or OUT_GLB.stat().st_size == 0:
    print("BLENDER_PIPELINE_FAIL: output .glb missing or empty", file=sys.stderr)
    sys.exit(1)

print(f"BLENDER_PIPELINE_OK: exported {OUT_GLB.name} ({OUT_GLB.stat().st_size} bytes)")
