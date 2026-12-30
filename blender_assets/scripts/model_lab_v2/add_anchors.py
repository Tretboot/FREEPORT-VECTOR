# -*- coding: utf-8 -*-
"""Add animation-template anchor empties to all ship .blend files (scenes_v2).

Anchor contract (docs/design/ships_v2/animation_templates.md):
  anchor_root       - ship centre (pivot for banks/pitch)
  anchor_engine_N   - one per engine glow disc ("*_glow" objects)
  anchor_comms_N    - one per antenna tip ("*_tip" objects)
Empties are parented to anchor_root so the GLB carries them into Godot as Node3Ds.
Idempotent: existing anchors are reused, not duplicated. Run:
  & "G:\\Tools\\Blender\\blender.exe" --background --factory-startup --python add_anchors.py
"""
import bpy, os, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402  (bench logging + paths)

SKIP = ("_interior",)


def empty(name, loc):
    ob = bpy.data.objects.new(name, None)
    ob.empty_display_type = "PLAIN_AXES"
    ob.empty_display_size = 0.6
    ob.location = loc
    bpy.context.collection.objects.link(ob)
    return ob


def process(path):
    bpy.ops.wm.open_mainfile(filepath=path)
    tag = os.path.splitext(os.path.basename(path))[0]
    existing = {o.name for o in bpy.data.objects}

    # engine + comms anchors from naming convention
    targets = []
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        if o.name.endswith("_glow"):
            targets.append(("anchor_engine", o))
        elif o.name.endswith("_tip"):
            targets.append(("anchor_comms", o))
    counts = {"anchor_engine": 0, "anchor_comms": 0}
    for prefix, o in sorted(targets, key=lambda t: t[1].name):
        counts[prefix] += 1
        name = f"{prefix}_{counts[prefix]}"
        if name in existing:
            continue
        empty(name, tuple(o.matrix_world.translation))

    # root anchor at bounds centre of all meshes
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        print(f"[anchors] {tag}: no meshes, skipped")
        return
    xs = [o.matrix_world.translation.x for o in meshes]
    ys = [o.matrix_world.translation.y for o in meshes]
    zs = [o.matrix_world.translation.z for o in meshes]
    centre = (sum(xs) / len(xs), sum(ys) / len(ys), sum(zs) / len(zs))
    root = bpy.data.objects.get("anchor_root")
    if root is None:
        root = empty("anchor_root", centre)
    # parent all anchors to root (keep transform)
    for ob in bpy.data.objects:
        if ob.name.startswith("anchor_") and ob is not root and ob.parent is None:
            mw = ob.matrix_world.copy()
            ob.parent = root
            ob.matrix_world = mw
    bpy.ops.wm.save_mainfile()
    print(f"[anchors] {tag}: root + {counts['anchor_engine']} engine + "
          f"{counts['anchor_comms']} comms anchors saved")


def main():
    t0 = time.time()
    for fn in sorted(os.listdir(common.OUT_BLEND)):
        if not fn.endswith(".blend") or any(s in fn for s in SKIP):
            continue
        process(os.path.join(common.OUT_BLEND, fn))
    common.bench(f"add_anchors.py all ships: {time.time() - t0:.1f}s")
    print("[anchors] ALL DONE")


main()