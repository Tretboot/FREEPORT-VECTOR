# -*- coding: utf-8 -*-
"""FREEPORT VECTOR — Model Lab v2: shared greeble kit, materials, render & export helpers.

Locked palette (docs/references/ART_DECISION_LOG.md):
  Midnight blue hulls #0D1424 .. #222D44, Titanium #CDD8E3, Amber #F2B134,
  Cyan #22E3FF, Magenta #FF3E8A. Asymmetric "Frankenstein physics" silhouettes,
  M:Tron-style crate geometry. ZERO muddy browns.

Usage: import from build scripts run via
  G:\\Tools\\Blender\\blender.exe --background --python <script>
"""
from __future__ import annotations

import math
import random
import time
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT_GLB_SHIPS = ROOT / "godot_project" / "assets" / "models_v2" / "ships"
OUT_GLB_INTERIORS = ROOT / "godot_project" / "assets" / "models_v2" / "interiors"
OUT_GLB_PROPS = ROOT / "godot_project" / "assets" / "models_v2" / "props"
OUT_BLEND = ROOT / "blender_assets" / "scenes_v2"
OUT_RENDERS = ROOT / "renders" / "models_v2"
BENCH_LOG = ROOT / "BENCHMARKS.md"


def bench(msg: str):
    """Append a wall-clock benchmark line (for BENCHMARKS.md consolidation)."""
    stamp = time.strftime("%H:%M:%S")
    line = f"- [{stamp}] {msg}"
    print("[BENCH] " + msg, flush=True)
    try:
        with open(BENCH_LOG, "a", encoding="utf-8") as f:
            f.write(line + "\n")
    except OSError:
        pass


def hexc(h: str) -> tuple[float, float, float, float]:
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))

    def lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


# ---------------------------------------------------------------- materials
def make_mat(name, hex_color, metallic=0.3, roughness=0.38, emit=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    rgba = hexc(hex_color)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emit
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def palette() -> dict:
    """Standard ship palette for the v2 lab. Keys are used by builders."""
    return {
        "titan": make_mat("v2_Titanium", "#CDD8E3", 0.28, 0.32),
        "titan_cool": make_mat("v2_TitaniumCool", "#9FB0C4", 0.30, 0.36),
        "steel": make_mat("v2_SteelNavy", "#3A4E6E", 0.34, 0.40),
        "navy": make_mat("v2_MidnightBlue", "#222D44", 0.34, 0.42),
        "gun": make_mat("v2_Gunmetal", "#0D1424", 0.42, 0.46),
        "amber": make_mat("v2_Amber", "#F2B134", 0.15, 0.25, emit=1.4),
        "cyan": make_mat("v2_Cyan", "#22E3FF", 0.12, 0.20, emit=1.5),
        "magenta": make_mat("v2_Magenta", "#FF3E8A", 0.12, 0.22, emit=1.4),
        "glass": make_mat("v2_CanopyGlass", "#22E3FF", 0.15, 0.06, emit=0.9, alpha=0.55),
        "engine": make_mat("v2_EngineGlow", "#7FD8FF", 0.0, 0.2, emit=6.0),
        "ink": make_mat("v2_Ink", "#0B1220", 0.2, 0.5),
        "white": make_mat("v2_White", "#E8EEF5", 0.20, 0.30),
    }


# ---------------------------------------------------------------- primitives
def _link(obj):
    bpy.context.collection.objects.link(obj)
    return obj


def box(name, loc, dims, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (dims[0], dims[1], dims[2])
    ob.data.materials.append(mat)
    return ob


def cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius,
                                        depth=depth, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat)
    return ob


def cone(name, loc, r1, r2, depth, mat, rot=(0, 0, 0), verts=20):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2,
                                    depth=depth, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat)
    return ob


def sphere(name, loc, radius, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=radius, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat)
    return ob


def slab(name, pts, z0, z1, mat, cap_bevel=False):
    """Prism from a 2D outline [(x,y)...] extruded z0->z1."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z0)) for x, y in pts]
    try:
        face = bm.faces.new(vs)
    except ValueError:
        bm.free()
        return None
    res = bmesh.ops.extrude_face_region(bm, geom=[face])
    up = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=up, vec=(0, 0, z1 - z0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if cap_bevel:
        edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6]
        try:
            bmesh.ops.bevel(bm, geom=edges, offset=min(0.10, abs(z1 - z0) * 0.3),
                            segments=1, affect="EDGES")
        except Exception:
            pass
    mesh = bpy.data.meshes.new(name + "Mesh")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    ob.data.materials.append(mat)
    return _link(ob)


# ---------------------------------------------------------------- greeble kit
def greebles(name, rng, x0, y0, z, w, d, count, mats, hmin=0.12, hmax=0.55,
             kind_mix=(0.5, 0.85, 1.0)):
    """Scatter deterministic greeble clutter on a flat deck area (x0..x0+w, y0..y0+d) at height z."""
    made = 0
    for i in range(count):
        x = x0 + rng.uniform(0.15, max(0.16, w - 0.15))
        y = y0 + rng.uniform(0.15, max(0.16, d - 0.15))
        k = rng.random()
        m = mats[rng.choice(("titan", "titan_cool", "steel", "navy", "gun"))]
        if k < kind_mix[0]:  # boxes / equipment blocks
            sx = rng.uniform(0.25, 0.9)
            sy = rng.uniform(0.25, 0.9)
            sz = rng.uniform(hmin, hmax)
            box(f"{name}_g{i}", (x, y, z + sz / 2), (sx, sy, sz), m)
            if rng.random() < 0.3:  # tiny accent light on some blocks
                box(f"{name}_g{i}l", (x, y, z + sz + 0.03),
                    (sx * 0.4, sy * 0.4, 0.06),
                    mats[rng.choice(("cyan", "amber"))])
        elif k < kind_mix[1]:  # tanks / cylinders
            r = rng.uniform(0.15, 0.4)
            h = rng.uniform(0.3, 0.8)
            cyl(f"{name}_g{i}", (x, y, z + h / 2), r, h, m, verts=12)
        else:  # radiator fins / vent strips
            sx = rng.uniform(0.6, 1.4)
            sy = rng.uniform(0.12, 0.3)
            rot = (0, 0, rng.choice((0, math.pi / 2)))
            box(f"{name}_g{i}", (x, y, z + 0.09), (sx, sy, 0.18), mats["gun"], rot=rot)
        made += 1
    return made


def pipe_run(name, p0, p1, radius, mat):
    """Straight pipe between two points."""
    p0, p1 = Vector(p0), Vector(p1)
    mid = (p0 + p1) / 2
    d = p1 - p0
    length = d.length
    if length < 1e-6:
        return None
    ob = cyl(name, mid, radius, length, mat, verts=10)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("Z", "Y")
    return ob


def engine_nozzle(name, loc, r, depth, mats, axis="X"):
    """Nozzle with glow disc; beam axis along `axis`, glow on the -axis (aft) side."""
    rot = {"X": (0, math.pi / 2, 0), "Y": (math.pi / 2, 0, 0), "Z": (0, 0, 0)}[axis]
    body = cone(name + "_body", loc, r * 0.55, r, depth, mats["gun"], rot=rot, verts=16)
    glow_loc = list(loc)
    idx = {"X": 0, "Y": 1, "Z": 2}[axis]
    glow_loc[idx] -= depth * 0.55
    glow = cyl(name + "_glow", glow_loc, r * 0.62, 0.12, mats["engine"], rot=rot, verts=16)
    return body, glow


def antenna_mast(name, loc, h, mats, tip="cyan"):
    cyl(name + "_pole", (loc[0], loc[1], loc[2] + h / 2), 0.045, h, mats["gun"], verts=8)
    sphere(name + "_tip", (loc[0], loc[1], loc[2] + h), 0.09, mats[tip])


def crate(name, loc, size, mats, trim=None):
    """M:Tron-style crate: chunky box with edge trim strips and a lid panel."""
    sx, sy, sz = size
    trim = trim or mats["titan"]
    body = box(name, loc, (sx, sy, sz), mats["navy"])
    t = 0.06
    for zoff in (-sz / 2 + t, sz / 2 - t):
        box(name + "_trimA", (loc[0], loc[1], loc[2] + zoff), (sx + 0.04, sy * 0.9, t * 1.6), trim)
        box(name + "_trimB", (loc[0], loc[1], loc[2] + zoff), (sx * 0.9, sy + 0.04, t * 1.6), trim)
    box(name + "_lid", (loc[0], loc[1], loc[2] + sz / 2 + 0.03), (sx * 0.6, sy * 0.6, 0.06), mats["gun"])
    return body


def hull_plating(name, rng, outline_pts, z, mats, density=0.10):
    """Thin panel plates scattered inside a hull outline bounding box (visual paneling)."""
    xs = [p[0] for p in outline_pts]
    ys = [p[1] for p in outline_pts]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    count = max(3, int((x1 - x0) * (y1 - y0) * density))
    for i in range(count):
        w = rng.uniform(0.8, 2.4)
        d = rng.uniform(0.6, 1.6)
        x = rng.uniform(x0 + w / 2, x1 - w / 2)
        y = rng.uniform(y0 + d / 2, y1 - d / 2)
        box(f"{name}_p{i}", (x, y, z + 0.015), (w, d, 0.03),
            mats[rng.choice(("titan", "titan_cool", "steel"))])


# ---------------------------------------------------------------- studio / render / export
def setup_studio():
    world = bpy.data.worlds.new("LabWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = hexc("#101A2E")
        bg.inputs["Strength"].default_value = 0.55
    bpy.context.scene.world = world

    key = bpy.data.lights.new("KeySun", type="SUN")
    key.energy = 2.6
    key.color = (1.0, 0.97, 0.92)
    ko = bpy.data.objects.new("KeySun", key)
    _link(ko)
    ko.rotation_euler = (math.radians(38), math.radians(-32), math.radians(-24))

    fill = bpy.data.lights.new("CoolFill", type="SUN")
    fill.energy = 0.9
    fill.color = (0.52, 0.80, 1.0)
    fo = bpy.data.objects.new("CoolFill", fill)
    _link(fo)
    fo.rotation_euler = (math.radians(-40), math.radians(35), 0)

    rim = bpy.data.lights.new("MagentaRim", type="SUN")
    rim.energy = 0.5
    rim.color = (1.0, 0.35, 0.6)
    ro = bpy.data.objects.new("MagentaRim", rim)
    _link(ro)
    ro.rotation_euler = (math.radians(65), math.radians(20), math.radians(150))


def configure_render(res=640, samples=16, ink=True):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.render.use_freestyle = ink
    if ink:
        vl = scene.view_layers[0]
        vl.use_freestyle = True
        fs = vl.freestyle_settings
        fs.crease_angle = math.radians(30.0)
        ls = fs.linesets[0] if fs.linesets else fs.linesets.new("Ink")
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("LabInk")
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        ls.linestyle.color = (0.043, 0.071, 0.125)
        ls.linestyle.thickness = 1.6


def _orbit_camera(dist, elev_deg, azim_deg, ortho_scale, target=(0, 0, 0)):
    el = math.radians(elev_deg)
    az = math.radians(azim_deg)
    x = target[0] + dist * math.cos(el) * math.cos(az)
    y = target[1] + dist * math.cos(el) * math.sin(az)
    z = target[2] + dist * math.sin(el)
    cam_data = bpy.data.cameras.new("LabCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam = bpy.data.objects.new("LabCam", cam_data)
    _link(cam)
    cam.location = (x, y, z)
    direction = Vector(target) - Vector((x, y, z))
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = direction.to_track_quat("-Z", "Y")
    bpy.context.scene.camera = cam
    return cam


def scene_bounds():
    xs, ys, zs = [], [], []
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        for corner in ob.bound_box:
            wc = ob.matrix_world @ Vector(corner)
            xs.append(wc.x); ys.append(wc.y); zs.append(wc.z)
    if not xs:
        return (0.0, 1.0, 0.0, 1.0, 0.0, 1.0)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def render_turntable(tag, views=4, res=640, samples=14):
    """Render a turntable proof set for the current scene (orthographic orbit views)."""
    OUT_RENDERS.mkdir(parents=True, exist_ok=True)
    x0, x1, y0, y1, z0, z1 = scene_bounds()
    cx, cy, cz = (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2
    span = max(x1 - x0, y1 - y0, z1 - z0)
    dist = span * 2.2
    ortho = span * 1.12
    setup_studio()
    configure_render(res=res, samples=samples, ink=True)
    paths = []
    view_specs = [("front34", 34, 42), ("side", 8, 90), ("rear34", 30, 225), ("top", 72, 90)]
    for name, elev, azim in view_specs[:views]:
        _orbit_camera(dist, elev, azim, ortho, target=(cx, cy, cz))
        p = OUT_RENDERS / f"{tag}_{name}.png"
        t0 = time.time()
        bpy.context.scene.render.filepath = str(p)
        bpy.ops.render.render(write_still=True)
        bench(f"render {tag}_{name}.png {res}x{res} {samples}spp: {time.time()-t0:.1f}s")
        paths.append(p)
    return paths


def save_blend(tag):
    OUT_BLEND.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BLEND / f"{tag}.blend"))


def export_glb(path: Path):
    path.parent.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                              export_apply=True, use_selection=False)
    kb = path.stat().st_size / 1024.0
    bench(f"glb export {path.name}: {kb:.0f} KB in {time.time()-t0:.1f}s")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)