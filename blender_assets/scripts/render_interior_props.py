"""FREEPORT VECTOR — High-Craft 3D-to-2D Zelda-3/4 Interior Props, Equipment, Crates & Modules (Blender 5.3).

Models & renders ALL interior ship furniture, hero machines, cargo containers, and
buildable modules in true 3D orthographic projection with subtle 15-degree Zelda-3/4
tilt + Clean Neo-Anime cel-lighting + 3D-normal-guided `#0B1220` ink outlines!

Produces optimized transparent RGBA PNGs in:
  - `godot_project/assets/tilesets/interior/`:
      reactor, cockpit_helm, console, passenger_seat, bot_dock, animal_cage, thruster, airlock
  - `godot_project/assets/sprites/props/`:
      legal_med_supplies, legal_reactor_coils, grey_unmarked_booze, contra_data_cores,
      contra_ai_shards, heavy_ore_pod, spare_bot_head
  - `godot_project/assets/sprites/modules/`:
      dummy_coolant_tank, aux_reactor_cell, sensor_array_pod, aux_thruster_pod,
      point_defense_turret, chaff_spoofer_pod

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_interior_props.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
OUT_INT = ROOT / "godot_project" / "assets" / "tilesets" / "interior"
OUT_PROPS = ROOT / "godot_project" / "assets" / "sprites" / "props"
OUT_MODS = ROOT / "godot_project" / "assets" / "sprites" / "modules"
TMP_NORM = ROOT / "blender_assets" / "tmp_prop_normals"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], metallic: float = 0.25, roughness: float = 0.36, emit: float = 0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emit
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_normal_override_mat():
    mat = bpy.data.materials.new(name="NormalMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    emit = nt.nodes.new("ShaderNodeEmission")

    def remap(sock, sc: float):
        m = nt.nodes.new("ShaderNodeMath")
        m.operation = "MULTIPLY_ADD"
        m.inputs[1].default_value = sc
        m.inputs[2].default_value = 0.5
        nt.links.new(sock, m.inputs[0])
        return m.outputs["Value"]

    nt.links.new(geom.outputs["Normal"], sep.inputs["Vector"])
    nt.links.new(remap(sep.outputs["X"], 0.5), comb.inputs["X"])
    nt.links.new(remap(sep.outputs["Y"], -0.5), comb.inputs["Y"])
    nt.links.new(remap(sep.outputs["Z"], 0.5), comb.inputs["Z"])
    nt.links.new(comb.outputs["Vector"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def _link(name: str, bm: bmesh.types.BMesh, mat) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def _ccw(pts: list[tuple[float, float]]) -> list[tuple[float, float]]:
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return list(reversed(pts)) if area < 0.0 else pts


def add_poly(name: str, pts: list[tuple[float, float]], z0: float, z1: float, mat, inset: float = 0.04, bevel: float = 0.03) -> bpy.types.Object:
    pts = _ccw(pts)
    bm = bmesh.new()
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    bv = [bm.verts.new((x, y, z0)) for x, y in pts]
    tv = []
    for x, y in pts:
        vx, vy = x - cx, y - cy
        d = math.hypot(vx, vy)
        if d > 1e-4 and inset > 0.0:
            s = max(0.25, (d - inset) / d)
            tv.append(bm.verts.new((cx + vx * s, cy + vy * s, z1)))
        else:
            tv.append(bm.verts.new((x, y, z1)))
    bm.faces.new(list(reversed(bv)))
    bm.faces.new(tv)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new([bv[i], bv[j], tv[j], tv[i]])
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, offset_type="OFFSET", segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
    return _link(name, bm, mat)


def add_box(name: str, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, mat, inset: float = 0.03, bevel: float = 0.025) -> bpy.types.Object:
    return add_poly(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, mat, inset=inset, bevel=bevel)


def add_cyl(name: str, cx: float, cy: float, r0: float, r1: float, z0: float, z1: float, mat, segs: int = 24, bevel: float = 0.02) -> bpy.types.Object:
    bm = bmesh.new()
    bv = [bm.verts.new((cx + r0 * math.cos(2 * math.pi * i / segs), cy + r0 * math.sin(2 * math.pi * i / segs), z0)) for i in range(segs)]
    tv = [bm.verts.new((cx + r1 * math.cos(2 * math.pi * i / segs), cy + r1 * math.sin(2 * math.pi * i / segs), z1)) for i in range(segs)]
    bm.faces.new(list(reversed(bv)))
    bm.faces.new(tv)
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([bv[i], bv[j], tv[j], tv[i]])
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, offset_type="OFFSET", segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
    return _link(name, bm, mat)


def add_hcyl_x(name: str, x0: float, x1: float, cy: float, cz: float, r: float, mat, segs: int = 20) -> bpy.types.Object:
    """Horizontal cylinder aligned along X axis (reactors, coolant tanks, coils, cannon barrels!)."""
    bm = bmesh.new()
    v0 = [bm.verts.new((x0, cy + r * math.cos(2 * math.pi * i / segs), cz + r * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    v1 = [bm.verts.new((x1, cy + r * math.cos(2 * math.pi * i / segs), cz + r * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    bm.faces.new(list(reversed(v0)))
    bm.faces.new(v1)
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([v0[i], v1[i], v1[j], v0[j]])
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(0.025, r * 0.14), offset_type="OFFSET", segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
    return _link(name, bm, mat)


def add_sphere(name: str, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, mat) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1.0)
    for v in bm.verts:
        v.co.x = cx + v.co.x * rx
        v.co.y = cy + v.co.y * ry
        v.co.z = cz + v.co.z * rz
    return _link(name, bm, mat)


def mats() -> dict[str, bpy.types.Material]:
    return {
        "ti_white": make_mat("TiWhite", (0.83, 0.88, 0.93, 1.0), metallic=0.22, roughness=0.34),
        "ti_mid": make_mat("TiMid", (0.58, 0.68, 0.78, 1.0), metallic=0.28, roughness=0.38),
        "steel_navy": make_mat("SteelNavy", (0.16, 0.28, 0.46, 1.0), metallic=0.30, roughness=0.36),
        "dark_slate": make_mat("DarkSlate", (0.10, 0.16, 0.25, 1.0), metallic=0.45, roughness=0.45),
        "gunmetal": make_mat("Gunmetal", (0.24, 0.32, 0.42, 1.0), metallic=0.48, roughness=0.40),
        "cushion": make_mat("Cushion", (0.28, 0.40, 0.56, 1.0), metallic=0.05, roughness=0.65),
        "amber_metal": make_mat("AmberMetal", (0.88, 0.62, 0.16, 1.0), metallic=0.32, roughness=0.34),
        "med_white": make_mat("MedWhite", (0.90, 0.94, 0.97, 1.0), metallic=0.14, roughness=0.30),
        "obsidian": make_mat("Obsidian", (0.09, 0.11, 0.18, 1.0), metallic=0.42, roughness=0.32),
        "violet_dark": make_mat("VioletDark", (0.14, 0.11, 0.26, 1.0), metallic=0.35, roughness=0.34),
        "cyan": make_mat("Cyan", (0.13, 0.89, 1.0, 1.0), metallic=0.05, roughness=0.15, emit=1.9),
        "cyan_soft": make_mat("CyanSoft", (0.18, 0.72, 0.90, 1.0), metallic=0.10, roughness=0.20, emit=0.9),
        "emerald": make_mat("Emerald", (0.22, 0.91, 0.62, 1.0), metallic=0.05, roughness=0.18, emit=1.7),
        "amber": make_mat("Amber", (0.96, 0.69, 0.20, 1.0), metallic=0.05, roughness=0.18, emit=1.6),
        "crimson": make_mat("Crimson", (0.92, 0.22, 0.34, 1.0), metallic=0.05, roughness=0.18, emit=1.7),
        "magenta": make_mat("Magenta", (1.0, 0.24, 0.56, 1.0), metallic=0.05, roughness=0.16, emit=1.9),
        "fur_silver": make_mat("FurSilver", (0.82, 0.87, 0.92, 1.0), metallic=0.04, roughness=0.65),
    }


def render_prop(out_path: Path, norm_name: str, ortho_scale: float = 2.6, res: int = 256, tilt_deg: float = 15.0) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 90
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.08
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 24
        if hasattr(scene.eevee, "use_gtao"):
            scene.eevee.use_gtao = True

    # Subtle Zelda-3/4 orthographic camera tilt (+15 deg pitch looking slightly north)
    cam_data = bpy.data.cameras.new("PropCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("PropCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    tilt = math.radians(tilt_deg)
    dist = 14.0
    cam_obj.location = (0.0, -dist * math.sin(tilt), dist * math.cos(tilt))
    cam_obj.rotation_euler = (tilt, 0.0, 0.0)
    scene.camera = cam_obj

    world = bpy.data.worlds.new("PropWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.34, 0.44, 0.58, 1.0)
        bg.inputs["Strength"].default_value = 0.85
    scene.world = world

    for name, en, col, rot in [
        ("Key", 2.8, (1.0, 0.99, 0.98), (30.0, -24.0, -35.0)),
        ("Fill", 1.15, (0.68, 0.84, 1.0), (-20.0, 26.0, 130.0)),
        ("Rim", 0.65, (0.90, 0.96, 1.0), (48.0, 0.0, 175.0)),
    ]:
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = en
        ld.color = col
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.rotation_euler = tuple(math.radians(a) for a in rot)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    TMP_NORM.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)

    # Normal pass for crisp ink post-processing
    nmat = make_normal_override_mat()
    for obj in list(bpy.data.objects):
        if obj.type == "MESH":
            obj.data.materials.clear()
            obj.data.materials.append(nmat)
    scene.view_settings.exposure = 0.0
    if bg:
        bg.inputs["Strength"].default_value = 0.0
    scene.render.filepath = str(TMP_NORM / f"{norm_name}.png")
    bpy.ops.render.render(write_still=True)


# =========================================================================
# HERO INTERIOR EQUIPMENT & FURNITURE (256x256, transparent background!)
# =========================================================================

def build_reactor() -> None:
    """Style-A inspired horizontal Fusion Core with glowing cyan plasma tube + magenta/cyan coolant pipes!"""
    clear_scene()
    m = mats()
    # Heavy octagonal mounting plinth
    oct_pts = [(1.12 * math.cos(math.radians(22.5 + 45 * i)), 0.92 * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
    add_poly("Plinth", oct_pts, 0.0, 0.16, m["dark_slate"], inset=0.05, bevel=0.025)
    # Central glowing cyan plasma containment tube
    add_hcyl_x("PlasmaCore", -0.78, 0.78, 0.0, 0.56, 0.34, m["cyan"], segs=24)
    # Armored titanium containment end-drums & rib rings
    for ex0, ex1 in [(-1.02, -0.62), (0.62, 1.02)]:
        add_hcyl_x(f"EndCap_{ex0}", ex0, ex1, 0.0, 0.56, 0.48, m["ti_white"], segs=16)
    for rx in (-0.36, 0.0, 0.36):
        add_hcyl_x(f"Rib_{rx}", rx - 0.07, rx + 0.07, 0.0, 0.56, 0.42, m["steel_navy"], segs=16)
    # Top armored stabilization bar
    add_box("TopBar", -0.72, -0.14, 0.72, 0.14, 0.88, 1.04, m["ti_mid"])
    # Side curved magenta & cyan coolant feeder pipes (direct Style-A tribute!)
    add_hcyl_x("PipeNorth", -0.88, 0.88, 0.62, 0.32, 0.11, m["magenta"], segs=14)
    add_hcyl_x("PipeSouth", -0.88, 0.88, -0.62, 0.32, 0.11, m["cyan_soft"], segs=14)
    for px in (-0.52, 0.52):
        add_box(f"ClampN_{px}", px - 0.10, 0.46, px + 0.10, 0.76, 0.16, 0.48, m["gunmetal"])
        add_box(f"ClampS_{px}", px - 0.10, -0.76, px + 0.10, -0.46, 0.16, 0.48, m["gunmetal"])
    render_prop(OUT_INT / "reactor.png", "reactor", ortho_scale=2.55, res=256)


def build_cockpit_helm() -> None:
    """Wrap-around curved Bridge Command Desk facing +X + ergonomic Pilot Swivel Chair!"""
    clear_scene()
    m = mats()
    # Curved wrap-around dark-slate command console desk facing +X (bow)
    desk_pts = [
        (0.10, -1.04), (0.68, -0.92), (1.06, -0.46), (1.06, 0.46), (0.68, 0.92), (0.10, 1.04),
        (-0.14, 0.76), (0.34, 0.56), (0.48, 0.0), (0.34, -0.56), (-0.14, -0.76),
    ]
    add_poly("HelmDesk", desk_pts, 0.0, 0.62, m["dark_slate"], inset=0.05, bevel=0.03)
    # Brushed titanium console hood
    hood_pts = [(0.34, -0.82), (0.72, -0.68), (0.94, -0.34), (0.94, 0.34), (0.72, 0.68), (0.34, 0.82), (0.20, 0.56), (0.56, 0.0), (0.20, -0.56)]
    add_poly("HelmHood", hood_pts, 0.58, 0.78, m["ti_mid"], inset=0.03, bevel=0.02)
    # 3 glowing angled holographic tactical screens!
    add_box("ScreenMid", 0.52, -0.26, 0.82, 0.26, 0.74, 0.96, m["cyan"], inset=0.02, bevel=0.01)
    add_box("ScreenL", 0.28, 0.38, 0.64, 0.76, 0.74, 0.92, m["cyan_soft"], inset=0.02, bevel=0.01)
    add_box("ScreenR", 0.28, -0.76, 0.64, -0.38, 0.74, 0.92, m["cyan_soft"], inset=0.02, bevel=0.01)
    # Amber throttle indicator & emerald nav-lock button
    add_box("Throttle", 0.16, -0.66, 0.30, -0.44, 0.62, 0.76, m["amber"], inset=0.01, bevel=0.01)
    add_box("NavLed", 0.16, 0.44, 0.30, 0.66, 0.62, 0.76, m["emerald"], inset=0.01, bevel=0.01)

    # Ergonomic Pilot Swivel Chair tucked behind the helm!
    add_cyl("ChairBase", -0.52, 0.0, 0.36, 0.32, 0.0, 0.14, m["gunmetal"], segs=16)
    add_box("SeatPad", -0.76, -0.34, -0.22, 0.34, 0.16, 0.38, m["cushion"], inset=0.04, bevel=0.03)
    add_box("ChairBack", -0.92, -0.38, -0.66, 0.38, 0.32, 0.92, m["steel_navy"], inset=0.03, bevel=0.03)
    add_box("Headrest", -0.90, -0.22, -0.72, 0.22, 0.86, 1.02, m["ti_white"], inset=0.02, bevel=0.02)
    add_box("ArmL", -0.78, 0.32, -0.24, 0.46, 0.34, 0.56, m["ti_white"], inset=0.02, bevel=0.02)
    add_box("ArmR", -0.78, -0.46, -0.24, -0.32, 0.34, 0.56, m["ti_white"], inset=0.02, bevel=0.02)
    render_prop(OUT_INT / "cockpit_helm.png", "cockpit_helm", ortho_scale=2.55, res=256)


def build_console() -> None:
    """Sleek wall-hugging Ship Terminal Workstation (sits neatly along top edge of tile)."""
    clear_scene()
    m = mats()
    add_box("BaseCab", -0.88, 0.08, 0.88, 0.96, 0.0, 0.58, m["dark_slate"])
    add_box("DeskTop", -0.92, -0.02, 0.92, 0.92, 0.54, 0.72, m["ti_mid"])
    # Main wide holographic cyan display
    add_box("ScreenFrame", -0.76, 0.34, 0.34, 0.88, 0.70, 1.06, m["steel_navy"])
    add_box("ScreenGlow", -0.68, 0.40, 0.26, 0.82, 0.98, 1.12, m["cyan"], inset=0.01, bevel=0.01)
    # Angled keyboard & side status keys
    add_box("Keyboard", -0.66, 0.04, 0.28, 0.28, 0.70, 0.80, m["gunmetal"], inset=0.01, bevel=0.01)
    add_box("SidePanel", 0.44, 0.14, 0.82, 0.84, 0.70, 0.92, m["gunmetal"])
    add_cyl("LedA", 0.63, 0.62, 0.10, 0.09, 0.90, 0.98, m["amber"], segs=12, bevel=0.01)
    add_cyl("LedB", 0.63, 0.34, 0.10, 0.09, 0.90, 0.98, m["emerald"], segs=12, bevel=0.01)
    render_prop(OUT_INT / "console.png", "console", ortho_scale=2.40, res=256)


def build_passenger_seat() -> None:
    """Plush Clean Neo-Anime Cabin Lounge Pod Chair."""
    clear_scene()
    m = mats()
    add_cyl("Pedestal", 0.0, 0.0, 0.44, 0.40, 0.0, 0.14, m["dark_slate"], segs=16)
    add_box("Shell", -0.64, -0.58, 0.64, 0.62, 0.12, 0.50, m["ti_white"], inset=0.05, bevel=0.04)
    add_box("Cushion", -0.46, -0.54, 0.46, 0.28, 0.42, 0.64, m["cushion"], inset=0.04, bevel=0.04)
    add_box("Backrest", -0.52, 0.26, 0.52, 0.66, 0.44, 1.02, m["steel_navy"], inset=0.04, bevel=0.04)
    add_box("HeadTrim", -0.34, 0.34, 0.34, 0.58, 0.96, 1.08, m["cyan_soft"], inset=0.01, bevel=0.01)
    add_box("ArmL", -0.68, -0.46, -0.46, 0.46, 0.44, 0.72, m["ti_white"], inset=0.02, bevel=0.025)
    add_box("ArmR", 0.46, -0.46, 0.68, 0.46, 0.44, 0.72, m["ti_white"], inset=0.02, bevel=0.025)
    render_prop(OUT_INT / "passenger_seat.png", "passenger_seat", ortho_scale=2.20, res=256)


def build_bot_dock() -> None:
    """Robotic Charging & Diagnostics Pad with glowing emerald docking ring."""
    clear_scene()
    m = mats()
    oct_pts = [(0.96 * math.cos(math.radians(22.5 + 45 * i)), 0.96 * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
    add_poly("DockBase", oct_pts, 0.0, 0.18, m["dark_slate"], inset=0.06, bevel=0.03)
    add_cyl("OuterRing", 0.0, 0.0, 0.72, 0.68, 0.16, 0.26, m["ti_mid"], segs=24)
    add_cyl("GlowRing", 0.0, 0.0, 0.56, 0.54, 0.22, 0.30, m["emerald"], segs=24, bevel=0.01)
    add_cyl("CenterPad", 0.0, 0.0, 0.40, 0.38, 0.26, 0.34, m["steel_navy"], segs=20)
    add_cyl("CenterDot", 0.0, 0.0, 0.14, 0.12, 0.32, 0.38, m["emerald"], segs=16, bevel=0.01)
    # Charging gantry pylon at north edge
    add_box("Pylon", -0.46, 0.62, 0.46, 0.98, 0.16, 0.86, m["ti_white"])
    add_box("PylonLed", -0.28, 0.56, 0.28, 0.70, 0.62, 0.78, m["cyan"], inset=0.01, bevel=0.01)
    render_prop(OUT_INT / "bot_dock.png", "bot_dock", ortho_scale=2.45, res=256)


def build_animal_cage() -> None:
    """Bio-Containment Carrier with cozy Rost-Marder critter visible inside!"""
    clear_scene()
    m = mats()
    add_box("CageFloor", -0.84, -0.78, 0.84, 0.78, 0.0, 0.20, m["dark_slate"])
    add_box("BedPad", -0.66, -0.58, 0.66, 0.58, 0.18, 0.28, m["cushion"])
    # Cute curled-up Rost-Marder critter inside!
    add_sphere("MarderBody", -0.05, 0.02, 0.46, 0.42, 0.32, 0.22, m["fur_silver"])
    add_sphere("MarderHead", 0.32, -0.10, 0.54, 0.20, 0.18, 0.16, m["fur_silver"])
    add_sphere("MarderRidge", -0.10, 0.04, 0.64, 0.26, 0.12, 0.08, m["amber"])
    add_sphere("MarderTail", -0.46, 0.18, 0.42, 0.18, 0.10, 0.09, m["amber_metal"])
    # Corner titanium posts + top frame + steel bars
    for sx in (-0.80, 0.80):
        for sy in (-0.74, 0.74):
            add_box(f"Post_{sx}_{sy}", sx - 0.08, sy - 0.08, sx + 0.08, sy + 0.08, 0.16, 0.92, m["ti_white"], inset=0.01, bevel=0.01)
    add_box("FrameN", -0.86, 0.66, 0.86, 0.82, 0.82, 0.96, m["steel_navy"], inset=0.01, bevel=0.015)
    add_box("FrameS", -0.86, -0.82, 0.86, -0.66, 0.82, 0.96, m["steel_navy"], inset=0.01, bevel=0.015)
    for bx in (-0.48, -0.16, 0.16, 0.48):
        add_box(f"Bar_{bx}", bx - 0.035, -0.74, bx + 0.035, 0.74, 0.88, 0.94, m["ti_white"], inset=0.0, bevel=0.01)
    # Amber lock latch on front
    add_box("Latch", -0.22, -0.88, 0.22, -0.66, 0.42, 0.72, m["amber"], inset=0.02, bevel=0.015)
    render_prop(OUT_INT / "animal_cage.png", "animal_cage", ortho_scale=2.45, res=256)


def build_thruster() -> None:
    """Internal Plasma Drive Injector Manifold (points left -X toward exhaust)."""
    clear_scene()
    m = mats()
    add_box("Housing", -0.58, -0.82, 0.92, 0.82, 0.0, 0.68, m["steel_navy"])
    add_box("ArmorCap", -0.36, -0.64, 0.82, 0.64, 0.64, 0.86, m["ti_white"])
    # Nozzle cone facing -X
    add_box("Nozzle", -1.04, -0.56, -0.52, 0.56, 0.08, 0.66, m["dark_slate"])
    add_box("NozzleGlow", -1.08, -0.38, -0.76, 0.38, 0.18, 0.56, m["cyan"], inset=0.0, bevel=0.01)
    for ry in (-0.40, 0.0, 0.40):
        add_box(f"CoolingFin_{ry}", -0.22, ry - 0.09, 0.68, ry + 0.09, 0.84, 0.96, m["gunmetal"], inset=0.01, bevel=0.01)
    render_prop(OUT_INT / "thruster.png", "thruster", ortho_scale=2.45, res=256, tilt_deg=10.0)


def build_airlock() -> None:
    """Recessed Mechanical Iris Airlock Pad with crisp amber safety chevrons."""
    clear_scene()
    m = mats()
    add_box("OuterFrame", -1.04, -1.04, 1.04, 1.04, 0.0, 0.18, m["dark_slate"], inset=0.02, bevel=0.02)
    # 4 clean amber safety corner brackets (NOT noisy full-tile stripes!)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            add_box(f"HazA_{sx}_{sy}", sx * 0.62 if sx > 0 else sx * 0.98, sy * 0.86 if sy > 0 else sy * 0.98, sx * 0.98 if sx > 0 else sx * 0.62, sy * 0.98 if sy > 0 else sy * 0.86, 0.16, 0.24, m["amber_metal"], inset=0.0, bevel=0.01)
            add_box(f"HazB_{sx}_{sy}", sx * 0.86 if sx > 0 else sx * 0.98, sy * 0.62 if sy > 0 else sy * 0.98, sx * 0.98 if sx > 0 else sx * 0.86, sy * 0.98 if sy > 0 else sy * 0.62, 0.16, 0.24, m["amber_metal"], inset=0.0, bevel=0.01)
    oct_pts = [(0.78 * math.cos(math.radians(22.5 + 45 * i)), 0.78 * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
    add_poly("HatchPlate", oct_pts, 0.14, 0.34, m["ti_mid"], inset=0.04, bevel=0.025)
    add_cyl("LockRing", 0.0, 0.0, 0.44, 0.40, 0.32, 0.44, m["steel_navy"], segs=16)
    add_cyl("LockHub", 0.0, 0.0, 0.18, 0.15, 0.42, 0.52, m["amber"], segs=16, bevel=0.01)
    render_prop(OUT_INT / "airlock.png", "airlock", ortho_scale=2.25, res=256, tilt_deg=8.0)


# =========================================================================
# ALL 7 3D CARGO CRATES (192x192, rich beveled 3/4 sci-fi containers!)
# =========================================================================

def _crate_shell(m, body_mat, trim_mat) -> None:
    add_box("Base", -0.82, -0.74, 0.82, 0.74, 0.0, 0.68, body_mat, inset=0.05, bevel=0.04)
    # Corner bumpers
    for sx in (-0.76, 0.76):
        for sy in (-0.68, 0.68):
            add_box(f"Bump_{sx}_{sy}", sx - 0.12, sy - 0.12, sx + 0.12, sy + 0.12, 0.02, 0.74, trim_mat, inset=0.01, bevel=0.015)
    add_box("LidRecess", -0.58, -0.50, 0.58, 0.50, 0.64, 0.74, m["dark_slate"], inset=0.02, bevel=0.015)


def build_cargo_crates() -> None:
    # 1. Medical Supplies
    clear_scene(); m = mats()
    _crate_shell(m, m["med_white"], m["ti_mid"])
    add_box("CrossV", -0.14, -0.38, 0.14, 0.38, 0.72, 0.84, m["emerald"], inset=0.01, bevel=0.01)
    add_box("CrossH", -0.38, -0.14, 0.38, 0.14, 0.72, 0.84, m["emerald"], inset=0.01, bevel=0.01)
    render_prop(OUT_PROPS / "legal_med_supplies.png", "legal_med_supplies", ortho_scale=2.25, res=192)

    # 2. Reactor Coils
    clear_scene(); m = mats()
    _crate_shell(m, m["steel_navy"], m["ti_white"])
    for cy in (-0.30, 0.0, 0.30):
        add_hcyl_x(f"Coil_{cy}", -0.48, 0.48, cy, 0.76, 0.11, m["cyan"], segs=14)
    render_prop(OUT_PROPS / "legal_reactor_coils.png", "legal_reactor_coils", ortho_scale=2.25, res=192)

    # 3. Unmarked Booze (Decoy Luxury Case)
    clear_scene(); m = mats()
    _crate_shell(m, m["gunmetal"], m["amber_metal"])
    for cx in (-0.32, 0.0, 0.32):
        for cy in (-0.20, 0.20):
            add_cyl(f"Bottle_{cx}_{cy}", cx, cy, 0.12, 0.10, 0.70, 0.88, m["amber"], segs=12, bevel=0.01)
    render_prop(OUT_PROPS / "grey_unmarked_booze.png", "grey_unmarked_booze", ortho_scale=2.25, res=192)

    # 4. Contraband Data Cores
    clear_scene(); m = mats()
    _crate_shell(m, m["obsidian"], m["gunmetal"])
    for cx in (-0.34, -0.11, 0.11, 0.34):
        add_box(f"Blade_{cx}", cx - 0.07, -0.38, cx + 0.07, 0.38, 0.72, 0.88, m["crimson"], inset=0.01, bevel=0.01)
    render_prop(OUT_PROPS / "contra_data_cores.png", "contra_data_cores", ortho_scale=2.25, res=192)

    # 5. Contraband AI Shards
    clear_scene(); m = mats()
    _crate_shell(m, m["violet_dark"], m["obsidian"])
    add_poly("Shard", [(0.0, -0.44), (0.44, 0.0), (0.0, 0.44), (-0.44, 0.0)], 0.72, 1.02, m["magenta"], inset=0.14, bevel=0.02)
    render_prop(OUT_PROPS / "contra_ai_shards.png", "contra_ai_shards", ortho_scale=2.25, res=192)

    # 6. Heavy External Mag-Clamp Ore Pod
    clear_scene(); m = mats()
    pod_pts = [(-0.98, -0.56), (-0.64, -0.78), (0.64, -0.78), (0.98, -0.56), (0.98, 0.56), (0.64, 0.78), (-0.64, 0.78), (-0.98, 0.56)]
    add_poly("PodHull", pod_pts, 0.0, 0.72, m["ti_white"], inset=0.08, bevel=0.04)
    add_box("PodCore", -0.62, -0.52, 0.62, 0.52, 0.68, 0.86, m["steel_navy"])
    add_box("StripeN", -0.52, 0.24, 0.52, 0.42, 0.84, 0.92, m["amber_metal"], inset=0.0, bevel=0.01)
    add_box("StripeS", -0.52, -0.42, 0.52, -0.24, 0.84, 0.92, m["amber_metal"], inset=0.0, bevel=0.01)
    add_box("ClampL", -1.10, -0.28, -0.92, 0.28, 0.16, 0.62, m["dark_slate"])
    add_box("ClampR", 0.92, -0.28, 1.10, 0.28, 0.16, 0.62, m["dark_slate"])
    render_prop(OUT_PROPS / "heavy_ore_pod.png", "heavy_ore_pod", ortho_scale=2.55, res=192)

    # 7. Spare Bot Head Case
    clear_scene(); m = mats()
    _crate_shell(m, m["steel_navy"], m["ti_mid"])
    add_sphere("Head", 0.0, 0.02, 0.82, 0.36, 0.32, 0.28, m["ti_white"])
    add_box("Visor", -0.26, -0.26, 0.26, -0.06, 0.78, 0.98, m["cyan"], inset=0.01, bevel=0.01)
    render_prop(OUT_PROPS / "spare_bot_head.png", "spare_bot_head", ortho_scale=2.25, res=192)


# =========================================================================
# ALL 6 BUILDABLE SHIP MODULES (192x192)
# =========================================================================

def build_ship_modules() -> None:
    # 1. Dummy Coolant Tank
    clear_scene(); m = mats()
    add_box("Rack", -0.84, -0.78, 0.84, 0.78, 0.0, 0.26, m["dark_slate"])
    for cy in (-0.36, 0.36):
        add_hcyl_x(f"Tank_{cy}", -0.78, 0.78, cy, 0.52, 0.28, m["ti_white"], segs=18)
        for bx in (-0.38, 0.38):
            add_hcyl_x(f"Band_{cy}_{bx}", bx - 0.08, bx + 0.08, cy, 0.52, 0.31, m["cyan"], segs=16)
    render_prop(OUT_MODS / "dummy_coolant_tank.png", "dummy_coolant_tank", ortho_scale=2.35, res=192)

    # 2. Aux Reactor Cell
    clear_scene(); m = mats()
    hex_pts = [(0.86 * math.cos(math.radians(60 * i)), 0.86 * math.sin(math.radians(60 * i))) for i in range(6)]
    add_poly("HexBase", hex_pts, 0.0, 0.52, m["steel_navy"], inset=0.06, bevel=0.03)
    add_cyl("OuterRing", 0.0, 0.0, 0.56, 0.52, 0.48, 0.68, m["magenta"], segs=20)
    add_cyl("Core", 0.0, 0.0, 0.34, 0.30, 0.64, 0.84, m["cyan"], segs=20)
    render_prop(OUT_MODS / "aux_reactor_cell.png", "aux_reactor_cell", ortho_scale=2.25, res=192)

    # 3. External Sensor Array Pod
    clear_scene(); m = mats()
    add_box("Mount", -0.72, -0.58, 0.72, 0.58, 0.0, 0.36, m["steel_navy"])
    add_cyl("Dish", 0.0, 0.0, 0.76, 0.64, 0.30, 0.62, m["ti_white"], segs=24)
    add_cyl("Emitter", 0.0, 0.0, 0.34, 0.28, 0.58, 0.82, m["cyan"], segs=18)
    add_box("FinL", -1.06, -0.18, -0.62, 0.18, 0.20, 0.46, m["amber_metal"])
    add_box("FinR", 0.62, -0.18, 1.06, 0.18, 0.20, 0.46, m["amber_metal"])
    render_prop(OUT_MODS / "sensor_array_pod.png", "sensor_array_pod", ortho_scale=2.55, res=192)

    # 4. External Aux Thruster Pod
    clear_scene(); m = mats()
    pts = [(-0.76, -0.62), (0.66, -0.48), (1.02, 0.0), (0.66, 0.48), (-0.76, 0.62)]
    add_poly("Pod", pts, 0.0, 0.64, m["ti_white"], inset=0.06, bevel=0.04)
    add_box("Deck", -0.44, -0.36, 0.56, 0.36, 0.60, 0.76, m["steel_navy"])
    add_box("Stripe", -0.34, -0.12, 0.52, 0.12, 0.74, 0.82, m["amber_metal"], inset=0.0, bevel=0.01)
    add_box("Noz", -1.04, -0.40, -0.70, 0.40, 0.12, 0.56, m["dark_slate"])
    add_box("NozGlow", -1.08, -0.26, -0.88, 0.26, 0.20, 0.48, m["cyan"], inset=0.0, bevel=0.01)
    render_prop(OUT_MODS / "aux_thruster_pod.png", "aux_thruster_pod", ortho_scale=2.55, res=192)

    # 5. External Point-Defense Turret
    clear_scene(); m = mats()
    add_cyl("Ring", -0.18, 0.0, 0.68, 0.62, 0.0, 0.44, m["steel_navy"], segs=16)
    add_cyl("Cupola", -0.18, 0.0, 0.50, 0.42, 0.40, 0.76, m["ti_white"], segs=16)
    add_hcyl_x("Gun1", 0.08, 1.06, 0.20, 0.56, 0.09, m["gunmetal"], segs=12)
    add_hcyl_x("Gun2", 0.08, 1.06, -0.20, 0.56, 0.09, m["gunmetal"], segs=12)
    add_cyl("Optic", -0.16, 0.0, 0.18, 0.14, 0.74, 0.90, m["crimson"], segs=14)
    render_prop(OUT_MODS / "point_defense_turret.png", "point_defense_turret", ortho_scale=2.55, res=192)

    # 6. External Chaff / Spoofer Pod
    clear_scene(); m = mats()
    add_box("Body", -0.84, -0.64, 0.84, 0.64, 0.0, 0.58, m["obsidian"])
    add_box("Plate", -0.64, -0.44, 0.64, 0.44, 0.54, 0.72, m["steel_navy"])
    for cx in (-0.36, 0.0, 0.36):
        add_cyl(f"Ew_{cx}", cx, 0.0, 0.13, 0.11, 0.70, 0.84, m["magenta"], segs=14)
    render_prop(OUT_MODS / "chaff_spoofer_pod.png", "chaff_spoofer_pod", ortho_scale=2.45, res=192)

    # 7. External Ship-to-Ship Docking Port Collar
    clear_scene(); m = mats()
    add_box("BaseMount", -0.82, -0.78, 0.82, 0.78, 0.0, 0.36, m["steel_navy"])
    add_cyl("CollarRing", 0.0, 0.0, 0.72, 0.66, 0.32, 0.74, m["ti_white"], segs=20)
    add_cyl("CollarInner", 0.0, 0.0, 0.52, 0.48, 0.68, 0.84, m["dark_slate"], segs=20)
    add_cyl("CollarSeal", 0.0, 0.0, 0.38, 0.35, 0.78, 0.90, m["cyan"], segs=20, bevel=0.01)
    for ang_deg in (0, 90, 180, 270):
        a = math.radians(ang_deg)
        cx, cy = 0.74 * math.cos(a), 0.74 * math.sin(a)
        add_box(f"Clamp_{ang_deg}", cx - 0.14, cy - 0.14, cx + 0.14, cy + 0.14, 0.36, 0.82, m["amber_metal"], inset=0.01, bevel=0.01)
    render_prop(OUT_MODS / "docking_port_ext.png", "docking_port_ext", ortho_scale=2.45, res=192)

    # 8. Hidden Stealth Boarding Clamp (disguised as flush hull vent panel!)
    clear_scene(); m = mats()
    add_box("VentCasing", -0.88, -0.72, 0.88, 0.72, 0.0, 0.44, m["obsidian"])
    add_box("CamoLid", -0.74, -0.58, 0.74, 0.58, 0.40, 0.58, m["gunmetal"])
    for ly in (-0.34, -0.11, 0.11, 0.34):
        add_box(f"Louver_{ly}", -0.56, ly - 0.05, 0.56, ly + 0.05, 0.56, 0.66, m["dark_slate"], inset=0.0, bevel=0.01)
    # Subtle concealed violet-magenta magnetic seal pins
    for sx in (-0.64, 0.64):
        add_cyl(f"StealthPin_{sx}", sx, 0.0, 0.12, 0.10, 0.52, 0.74, m["magenta"], segs=14, bevel=0.01)
    add_cyl("StealthCore", 0.0, 0.0, 0.22, 0.18, 0.62, 0.74, m["cyan_soft"], segs=16, bevel=0.01)
    render_prop(OUT_MODS / "stealth_dock_clamp.png", "stealth_dock_clamp", ortho_scale=2.45, res=192)


if __name__ == "__main__":
    build_reactor()
    build_cockpit_helm()
    build_console()
    build_passenger_seat()
    build_bot_dock()
    build_animal_cage()
    build_thruster()
    build_airlock()
    build_cargo_crates()
    build_ship_modules()
    print("[InteriorProps] All 21 3D Blender interior props, crates & modules rendered!")
