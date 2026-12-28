"""FREEPORT VECTOR — Giant High-Res 3D-to-2D Sector Megastructures (Blender 5.3).

Renders true-scale Clean Neo-Anime space stations, luxury super-liners, and broken
capital wrecks (+ matching 3D Tangent-Space Normal Maps + crisp #0B1220 ink outlines)
so space stations tower monumentally over player & NPC ships!

Assets produced in `godot_project/assets/sprites/sector/`:
  - `station_kestrel_hub.png` (+ `_normal.png`)  — 1536x1536 Orbital Ring & Drydock Hub
  - `fortuna_rex.png`         (+ `_normal.png`)  — 1536x1536 Colossal Luxury Casino Super-Liner
  - `wreck_drift_04.png`      (+ `_normal.png`)  — 1280x1280 Broken Capital Freighter Hulk

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_sector_megastructures.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "godot_project" / "assets" / "sprites" / "sector"
OUT_SCENES = ROOT / "blender_assets" / "scenes"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    metallic: float = 0.28,
    roughness: float = 0.36,
    emit_strength: float = 0.0,
):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_normal_override_mat():
    mat = bpy.data.materials.new(name="Godot2DNormalOverride")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    emit = nt.nodes.new("ShaderNodeEmission")

    def remap(in_sock, scale: float, bias: float = 0.5):
        m = nt.nodes.new("ShaderNodeMath")
        m.operation = "MULTIPLY_ADD"
        m.inputs[1].default_value = scale
        m.inputs[2].default_value = bias
        nt.links.new(in_sock, m.inputs[0])
        return m.outputs["Value"]

    nt.links.new(geom.outputs["Normal"], sep.inputs["Vector"])
    nt.links.new(remap(sep.outputs["X"], 0.5, 0.5), comb.inputs["X"])
    nt.links.new(remap(sep.outputs["Y"], -0.5, 0.5), comb.inputs["Y"])
    nt.links.new(remap(sep.outputs["Z"], 0.5, 0.5), comb.inputs["Z"])
    nt.links.new(comb.outputs["Vector"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def _link_bm(name: str, bm: bmesh.types.BMesh, mat) -> bpy.types.Object:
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


def add_poly(name: str, pts: list[tuple[float, float]], z0: float, z1: float, mat, inset: float = 0.08, bevel: float = 0.04) -> bpy.types.Object:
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
            s = max(0.2, (d - inset) / d)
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
    return _link_bm(name, bm, mat)


def add_box(name: str, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, mat, inset: float = 0.05, bevel: float = 0.03) -> bpy.types.Object:
    return add_poly(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, mat, inset=inset, bevel=bevel)


def add_rot_box(name: str, cx: float, cy: float, w: float, h: float, ang: float, z0: float, z1: float, mat, inset: float = 0.04, bevel: float = 0.03) -> bpy.types.Object:
    ca, sa = math.cos(ang), math.sin(ang)
    hw, hh = w * 0.5, h * 0.5
    raw = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
    pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in raw]
    return add_poly(name, pts, z0, z1, mat, inset=inset, bevel=bevel)


def add_cyl(name: str, cx: float, cy: float, r0: float, r1: float, z0: float, z1: float, mat, segs: int = 36, bevel: float = 0.03) -> bpy.types.Object:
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
    return _link_bm(name, bm, mat)


def add_ring_sector(name: str, r_in: float, r_out: float, a0: float, a1: float, z0: float, z1: float, mat, steps: int = 10, bevel: float = 0.03) -> bpy.types.Object:
    pts = []
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * (i / steps)
        pts.append((r_out * math.cos(a), r_out * math.sin(a)))
    for i in range(steps, -1, -1):
        a = a0 + (a1 - a0) * (i / steps)
        pts.append((r_in * math.cos(a), r_in * math.sin(a)))
    return add_poly(name, pts, z0, z1, mat, inset=0.05, bevel=bevel)


def palette_mats() -> dict[str, bpy.types.Material]:
    return {
        "ti_white": make_mat("TiWhite", (0.68, 0.75, 0.83, 1.0), metallic=0.22, roughness=0.38),
        "ti_mid": make_mat("TiMid", (0.48, 0.58, 0.69, 1.0), metallic=0.30, roughness=0.42),
        "steel_navy": make_mat("SteelNavy", (0.14, 0.25, 0.43, 1.0), metallic=0.32, roughness=0.38),
        "dark_frame": make_mat("DarkFrame", (0.09, 0.14, 0.22, 1.0), metallic=0.48, roughness=0.46),
        "gunmetal": make_mat("Gunmetal", (0.20, 0.27, 0.36, 1.0), metallic=0.50, roughness=0.42),
        "solar_blue": make_mat("SolarBlue", (0.08, 0.24, 0.46, 1.0), metallic=0.45, roughness=0.22),
        "gold_trim": make_mat("GoldTrim", (0.82, 0.62, 0.20, 1.0), metallic=0.58, roughness=0.28),
        "cyan_glow": make_mat("CyanGlow", (0.13, 0.86, 1.0, 1.0), metallic=0.05, roughness=0.16, emit_strength=1.45),
        "amber_glow": make_mat("AmberGlow", (0.96, 0.65, 0.16, 1.0), metallic=0.05, roughness=0.18, emit_strength=1.45),
        "magenta_glow": make_mat("MagentaGlow", (0.96, 0.20, 0.52, 1.0), metallic=0.05, roughness=0.16, emit_strength=1.55),
        "glass_dome": make_mat("GlassDome", (0.14, 0.56, 0.78, 1.0), metallic=0.15, roughness=0.14, emit_strength=0.45),
        "scorch": make_mat("Scorch", (0.06, 0.08, 0.12, 1.0), metallic=0.20, roughness=0.80),
        "wreck_hull": make_mat("WreckHull", (0.30, 0.38, 0.48, 1.0), metallic=0.42, roughness=0.56),
    }


def setup_ortho_rig(ortho_scale: float, res: int) -> None:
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
    scene.view_settings.exposure = -0.22

    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 24
        if hasattr(scene.eevee, "use_gtao"):
            scene.eevee.use_gtao = True

    cam_data = bpy.data.cameras.new("TopCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("TopCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 26.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    scene.camera = cam_obj

    world = bpy.data.worlds.new("CleanSpaceWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.30, 0.40, 0.54, 1.0)
        bg.inputs["Strength"].default_value = 0.78
    scene.world = world

    def add_sun(name: str, energy: float, col: tuple[float, float, float], rot_deg: tuple[float, float, float]):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = col
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)

    add_sun("KeySun", 1.85, (0.98, 0.99, 1.0), (26.0, -20.0, -34.0))
    add_sun("FillSun", 0.75, (0.64, 0.80, 1.0), (-22.0, 28.0, 130.0))
    add_sun("RimSun", 0.45, (0.88, 0.96, 1.0), (42.0, 0.0, 180.0))


def render_pair(stem: str, ortho_scale: float, res: int) -> None:
    setup_ortho_rig(ortho_scale, res)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    OUT_SCENES.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_SCENES / f"{stem}.blend"))
    scene = bpy.context.scene
    scene.render.filepath = str(OUT_DIR / f"{stem}.png")
    bpy.ops.render.render(write_still=True)

    # Normal map pass
    norm_mat = make_normal_override_mat()
    for obj in list(bpy.data.objects):
        if obj.type == "MESH":
            obj.data.materials.clear()
            obj.data.materials.append(norm_mat)
    scene.view_settings.exposure = 0.0
    if scene.world and scene.world.use_nodes:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs["Strength"].default_value = 0.0
    scene.render.filepath = str(OUT_DIR / f"{stem}_normal.png")
    bpy.ops.render.render(write_still=True)


# =========================================================================
# 1. STATION: KESTREL-HUB (Colossal Orbital Habitat Ring & Shipyard Drydock)
#    In-world size: 2200 px | Southern Docking Pier at Y = -9.8 -> collar_offset [0, +1080] in Godot (+Y down!)
# =========================================================================
def build_kestrel_hub() -> None:
    clear_scene()
    m = palette_mats()

    # 1. Outer Dark Structural Chassis Ring (16 segments)
    add_ring_sector("SubRingA", 6.2, 8.75, 0.0, math.pi, 0.0, 0.55, m["dark_frame"], steps=28, bevel=0.04)
    add_ring_sector("SubRingB", 6.2, 8.75, math.pi, 2.0 * math.pi, 0.0, 0.55, m["dark_frame"], steps=28, bevel=0.04)

    # 2. Inner Service Ring (smaller concentric transit loop)
    add_ring_sector("InnerRingA", 3.55, 4.35, 0.0, math.pi, 0.1, 0.60, m["gunmetal"], steps=20, bevel=0.03)
    add_ring_sector("InnerRingB", 3.55, 4.35, math.pi, 2.0 * math.pi, 0.1, 0.60, m["gunmetal"], steps=20, bevel=0.03)

    # 3. 12 Monumental Beveled Titanium Habitat Ring Modules around the torus!
    n_seg = 12
    for i in range(n_seg):
        a0 = (2.0 * math.pi * i / n_seg) + 0.04
        a1 = (2.0 * math.pi * (i + 1) / n_seg) - 0.04
        am = 0.5 * (a0 + a1)
        # Main armored titanium habitat block
        add_ring_sector(f"HabMod_{i}", 6.45, 8.55, a0, a1, 0.45, 1.25, m["ti_white"], steps=6, bevel=0.05)
        # Raised promenade roof cap
        add_ring_sector(f"HabCap_{i}", 6.90, 8.10, a0 + 0.04, a1 - 0.04, 1.15, 1.50, m["ti_mid"], steps=5, bevel=0.04)
        # Navy structural collar accents
        add_ring_sector(f"HabNavy_{i}", 6.30, 6.72, a0 + 0.06, a1 - 0.06, 1.10, 1.38, m["steel_navy"], steps=4, bevel=0.02)
        # Glowing habitat deck window / boulevard light strip!
        glow_m = m["cyan_glow"] if i % 2 == 0 else m["amber_glow"]
        add_ring_sector(f"HabGlow_{i}", 7.42, 7.62, a0 + 0.08, a1 - 0.08, 1.46, 1.56, glow_m, steps=4, bevel=0.01)
        # External cargo pads / sensor ribs on outer rim
        if i % 3 == 1:
            add_rot_box(f"RimPad_{i}", 8.95 * math.cos(am), 8.95 * math.sin(am), 1.1, 1.55, am, 0.25, 0.95, m["steel_navy"])
            add_rot_box(f"RimPadTop_{i}", 8.95 * math.cos(am), 8.95 * math.sin(am), 0.72, 1.15, am, 0.90, 1.12, m["ti_white"])
            add_rot_box(f"RimPadGlow_{i}", 9.25 * math.cos(am), 9.25 * math.sin(am), 0.22, 0.82, am, 1.05, 1.18, m["amber_glow"], inset=0.0, bevel=0.01)

    # 4. 4 Heavy Cardinal Spokes (N/E/W/S) + 4 Diagonal Truss Struts
    for idx, ang_deg in enumerate([0, 90, 180, 270]):
        ang = math.radians(ang_deg)
        # Heavy main spoke corridor
        add_rot_box(f"SpokeBase_{idx}", 4.2 * math.cos(ang), 4.2 * math.sin(ang), 5.6, 1.55, ang, 0.20, 0.95, m["dark_frame"])
        add_rot_box(f"SpokeDeck_{idx}", 4.2 * math.cos(ang), 4.2 * math.sin(ang), 5.3, 1.10, ang, 0.90, 1.35, m["ti_white"])
        add_rot_box(f"SpokeStripe_{idx}", 4.2 * math.cos(ang), 4.2 * math.sin(ang), 4.8, 0.22, ang, 1.32, 1.44, m["cyan_glow"], inset=0.0, bevel=0.01)
        # Cardinal Ring Node Bastion (huge armored junction hub at ring intersection!)
        nx, ny = 7.6 * math.cos(ang), 7.6 * math.sin(ang)
        add_rot_box(f"Bastion_{idx}", nx, ny, 2.9, 2.5, ang, 0.40, 1.65, m["ti_white"])
        add_rot_box(f"BastionCap_{idx}", nx, ny, 2.1, 1.7, ang, 1.55, 1.92, m["steel_navy"])
        add_rot_box(f"BastionDeck_{idx}", nx, ny, 1.4, 1.1, ang, 1.88, 2.08, m["ti_mid"])

    for idx, ang_deg in enumerate([45, 135, 225, 315]):
        ang = math.radians(ang_deg)
        # Diagonal transit tube
        add_rot_box(f"DiagStrut_{idx}", 4.4 * math.cos(ang), 4.4 * math.sin(ang), 5.4, 0.65, ang, 0.25, 0.78, m["gunmetal"])
        # Giant Solar / Radiator Wings outside the torus!
        bx, by = 9.7 * math.cos(ang), 9.7 * math.sin(ang)
        add_rot_box(f"SolarBoom_{idx}", bx, by, 2.8, 0.38, ang, 0.35, 0.72, m["gunmetal"])
        for side in (-1.0, 1.0):
            px = (9.9 * math.cos(ang)) + (-math.sin(ang) * side * 1.45)
            py = (9.9 * math.sin(ang)) + (math.cos(ang) * side * 1.45)
            add_rot_box(f"SolarFrame_{idx}_{int(side)}", px, py, 2.15, 2.05, ang, 0.35, 0.62, m["dark_frame"], inset=0.02, bevel=0.02)
            add_rot_box(f"SolarCell_{idx}_{int(side)}", px, py, 1.92, 1.80, ang, 0.58, 0.68, m["solar_blue"], inset=0.01, bevel=0.01)

    # 5. Monumental Central Core Spire & Fusion Reactor Dome
    add_cyl("CoreBase", 0.0, 0.0, 2.85, 2.55, 0.10, 1.15, m["dark_frame"], segs=24)
    add_cyl("CoreArmor", 0.0, 0.0, 2.45, 2.15, 1.05, 1.75, m["ti_white"], segs=16)
    add_cyl("CoreNavyRing", 0.0, 0.0, 1.85, 1.72, 1.70, 2.05, m["steel_navy"], segs=16)
    add_cyl("CoreGlowRing", 0.0, 0.0, 1.48, 1.42, 2.00, 2.16, m["cyan_glow"], segs=24, bevel=0.01)
    add_cyl("CoreDome", 0.0, 0.0, 1.18, 0.85, 2.05, 2.48, m["ti_white"], segs=20)
    add_cyl("CoreEye", 0.0, 0.0, 0.62, 0.50, 2.42, 2.60, m["cyan_glow"], segs=20, bevel=0.01)

    # 6. MASSIVE SOUTHERN SHIPYARD DOCKING PIER (Blender -Y == Godot +Y South!)
    # Extends cleanly from Y = -8.2 down to Y = -10.9 so ships visibly dock into a real gantry!
    add_box("DockPierCore", -1.45, -10.55, 1.45, -8.0, 0.35, 1.45, m["dark_frame"])
    add_box("DockPierDeck", -1.05, -10.35, 1.05, -8.1, 1.38, 1.72, m["ti_white"])
    # Twin projecting docking guide arms + amber runway guide strips
    for sx in (-1.0, 1.0):
        x0 = sx * 1.15 if sx > 0 else sx * 2.05
        x1 = sx * 2.05 if sx > 0 else sx * 1.15
        add_box(f"GantryArm_{int(sx)}", x0, -10.85, x1, -8.25, 0.45, 1.35, m["steel_navy"])
        add_box(f"GantryCap_{int(sx)}", x0 + 0.14, -10.72, x1 - 0.14, -8.40, 1.30, 1.56, m["ti_mid"])
        add_box(f"GantryLight_{int(sx)}", sx * 1.45 - 0.10, -10.65, sx * 1.45 + 0.10, -8.80, 1.54, 1.66, m["amber_glow"], inset=0.0, bevel=0.01)
    # Illuminated Docking Airlock Collar Socket at tip (Y = -10.45)
    add_cyl("DockSocket", 0.0, -10.45, 0.78, 0.72, 0.60, 1.78, m["gunmetal"], segs=16)
    add_cyl("DockSocketGlow", 0.0, -10.45, 0.56, 0.52, 1.72, 1.86, m["cyan_glow"], segs=16, bevel=0.01)

    # 7. Northern Orbital Drydock / Crane Berth (visual richness!)
    for sx in (-1.0, 1.0):
        x0 = sx * 1.25 if sx > 0 else sx * 1.90
        x1 = sx * 1.90 if sx > 0 else sx * 1.25
        add_box(f"NorthDock_{int(sx)}", x0, 8.3, x1, 10.4, 0.35, 1.20, m["gunmetal"])
        add_box(f"NorthDockTip_{int(sx)}", x0 + 0.12, 9.8, x1 - 0.12, 10.3, 1.15, 1.42, m["amber_glow"], inset=0.0, bevel=0.01)

    render_pair("station_kestrel_hub", ortho_scale=23.2, res=1536)


# =========================================================================
# 2. M.S. FORTUNA REX (Colossal Luxury Casino Super-Liner, 2600 px in-world)
#    Points +X (East), VIP Southern Docking Pier at Y = -3.4 -> collar_offset [0, 760]
# =========================================================================
def build_fortuna_rex() -> None:
    clear_scene()
    m = palette_mats()

    # 1. Colossal Stepped Yacht Superstructure Base
    base_pts = [
        (-10.5, -2.5), (-6.8, -3.6), (-3.5, -4.8), (1.0, -4.6), (4.6, -2.9),
        (8.8, -1.9), (11.2, -0.55), (11.2, 0.55), (8.8, 1.9), (4.6, 2.9),
        (1.0, 4.6), (-3.5, 4.8), (-6.8, 3.6), (-10.5, 2.5),
    ]
    add_poly("RexChassis", base_pts, 0.0, 0.85, m["dark_frame"], inset=0.18, bevel=0.06)

    # 2. Gleaming Pearl-Titanium Main Promenade Hull
    deck1_pts = [
        (-9.9, -2.15), (-6.4, -3.15), (-3.2, -4.3), (0.8, -4.1), (4.4, -2.5),
        (8.4, -1.55), (10.7, -0.35), (10.7, 0.35), (8.4, 1.55), (4.4, 2.5),
        (0.8, 4.1), (-3.2, 4.3), (-6.4, 3.15), (-9.9, 2.15),
    ]
    add_poly("RexMainDeck", deck1_pts, 0.78, 1.65, m["ti_white"], inset=0.22, bevel=0.07)

    # 3. Champagne-Gold Wing & Bow Trim Strips
    for sy in (-1.0, 1.0):
        wing_pts = [(-3.0, sy * 3.1), (0.5, sy * 3.0), (0.3, sy * 3.95), (-2.8, sy * 4.05)]
        add_poly(f"GoldWing_{int(sy)}", wing_pts, 1.55, 1.86, m["gold_trim"], inset=0.08, bevel=0.04)
        # Side glass casino sky-lounges
        add_box(f"SideAtrium_{int(sy)}", -2.4, sy * 2.55 if sy > 0 else sy * 3.45, 0.1, sy * 3.45 if sy > 0 else sy * 2.55, 1.65, 2.02, m["glass_dome"], inset=0.05, bevel=0.03)
        # Sleek Magenta & Cyan Neon Promenade Boulevards!
        y_mag = sy * 1.98
        y_cyn = sy * 1.55
        add_box(f"MagStrip_{int(sy)}", -4.8, y_mag - 0.14, 6.2, y_mag + 0.14, 1.62, 1.78, m["magenta_glow"], inset=0.0, bevel=0.01)
        add_box(f"CynStrip_{int(sy)}", -3.2, y_cyn - 0.11, 7.6, y_cyn + 0.11, 1.66, 1.80, m["cyan_glow"], inset=0.0, bevel=0.01)

    # 4. Upper Stepped Grand Casino Deck & Glass Grand Atrium Dome
    deck2_pts = [
        (-7.6, -1.65), (-4.0, -2.25), (1.8, -2.0), (6.5, -1.05),
        (8.8, -0.30), (8.8, 0.30), (6.5, 1.05), (1.8, 2.0), (-4.0, 2.25), (-7.6, 1.65),
    ]
    add_poly("RexUpperDeck", deck2_pts, 1.55, 2.28, m["steel_navy"], inset=0.18, bevel=0.06)
    add_poly("RexUpperInlay", [(-6.8, -1.25), (-3.8, -1.75), (1.4, -1.55), (5.8, -0.82), (7.6, -0.22), (7.6, 0.22), (5.8, 0.82), (1.4, 1.55), (-3.8, 1.75), (-6.8, 1.25)], 2.24, 2.42, m["ti_mid"], inset=0.12, bevel=0.04)
    # Bold raised Magenta & Gold Casino Light Boulevards on upper deck!
    for sy in (-1.0, 1.0):
        add_box(f"UpperMag_{int(sy)}", -6.2, sy * 1.48 - 0.16, 4.6, sy * 1.48 + 0.16, 2.38, 2.54, m["magenta_glow"], inset=0.0, bevel=0.01)
    # Hull panel seam ribs across main titanium promenade
    for rx in (-7.2, -5.2, 2.4, 5.2, 7.4):
        add_box(f"HullRib_{rx}", rx - 0.10, -2.0, rx + 0.10, 2.0, 1.58, 1.72, m["steel_navy"], inset=0.0, bevel=0.01)
    # Central Crystal Promenade Atrium Spine
    add_box("GrandAtrium", 1.2, -0.78, 6.6, 0.78, 2.15, 2.75, m["glass_dome"], inset=0.14, bevel=0.05)
    for rx in (2.2, 3.6, 5.0):
        add_box(f"AtriumRib_{rx}", rx - 0.12, -0.84, rx + 0.12, 0.84, 2.68, 2.86, m["gold_trim"], inset=0.01, bevel=0.01)

    # 5. Aft Command Tower & Panoramic Sky-Casino Rotunda
    add_cyl("CasinoRotunda", -3.4, 0.0, 2.05, 1.72, 2.15, 2.95, m["ti_white"], segs=24)
    add_cyl("CasinoGoldRim", -3.4, 0.0, 1.62, 1.52, 2.88, 3.12, m["gold_trim"], segs=24)
    add_cyl("CasinoDome", -3.4, 0.0, 1.38, 0.95, 3.05, 3.55, m["glass_dome"], segs=24)
    add_cyl("CasinoCrown", -3.4, 0.0, 0.55, 0.45, 3.48, 3.70, m["magenta_glow"], segs=20, bevel=0.01)

    # 6. Quad Colossal Aft Plasma Drive Nacelles
    for ny in (-2.05, -0.85, 0.85, 2.05):
        add_box(f"EnginePod_{ny}", -11.4, ny - 0.48, -9.4, ny + 0.48, 0.35, 1.45, m["gunmetal"])
        add_box(f"EngineGlow_{ny}", -11.65, ny - 0.30, -11.2, ny + 0.30, 0.55, 1.25, m["cyan_glow"], inset=0.0, bevel=0.01)

    # 7. Southern VIP Shuttle & Freighter Docking Pier (Blender -Y == Godot +Y South!)
    add_box("VipPierBase", -1.45, -6.55, 1.45, -4.1, 0.40, 1.45, m["steel_navy"])
    add_box("VipPierCap", -1.10, -6.35, 1.10, -4.3, 1.38, 1.72, m["ti_white"])
    add_box("VipGoldTrimL", -1.35, -6.45, -1.05, -4.45, 1.55, 1.80, m["gold_trim"], inset=0.0, bevel=0.02)
    add_box("VipGoldTrimR", 1.05, -6.45, 1.35, -4.45, 1.55, 1.80, m["gold_trim"], inset=0.0, bevel=0.02)
    add_cyl("VipCollar", 0.0, -6.45, 0.72, 0.65, 0.80, 1.88, m["gunmetal"], segs=16)
    add_cyl("VipCollarGlow", 0.0, -6.45, 0.50, 0.46, 1.82, 1.96, m["magenta_glow"], segs=16, bevel=0.01)

    render_pair("fortuna_rex", ortho_scale=24.8, res=1536)


# =========================================================================
# 3. WRACK: DRIFT-04 (Broken Capital Freighter Hulk, 1350 px in-world)
#    Split industrial hull with exposed cargo ribs + glowing salvage collar!
# =========================================================================
def build_wreck_drift() -> None:
    clear_scene()
    m = palette_mats()

    # 1. Rear Intact-ish Industrial Cargo Hulk Section (slightly tilted)
    rear_pts = [
        (-8.6, -3.4), (-1.2, -4.0), (0.6, -2.2), (-0.8, 0.4), (1.1, 2.8),
        (-1.4, 4.1), (-8.6, 3.5), (-9.4, 1.6), (-9.4, -1.6),
    ]
    add_poly("WreckRear", rear_pts, 0.0, 1.10, m["dark_frame"], inset=0.14, bevel=0.05)
    add_poly("WreckRearArmor", [(-8.0, -2.9), (-1.8, -3.4), (-0.4, -1.8), (-1.6, 0.3), (-0.2, 2.4), (-1.8, 3.4), (-8.0, 2.9)], 1.02, 1.62, m["wreck_hull"], inset=0.14, bevel=0.05)

    # Scorched breach holes & exposed structural ribs across the tear!
    add_box("BreachPit", -2.2, -2.0, 1.8, 2.1, 0.15, 0.55, m["scorch"], inset=0.0, bevel=0.02)
    for ry in (-2.4, -1.2, 0.0, 1.2, 2.4):
        add_box(f"Girder_{ry}", -2.6, ry - 0.16, 3.6, ry + 0.16, 0.45, 0.92, m["gunmetal"], inset=0.01, bevel=0.01)
    for rx in (-0.8, 0.8, 2.2):
        add_box(f"CrossRib_{rx}", rx - 0.16, -2.8, rx + 0.16, 2.8, 0.40, 0.82, m["dark_frame"], inset=0.01, bevel=0.01)

    # 2. Detached Forward Bow Section (drifted + angled away by ~14 deg!)
    bow_raw = [(2.6, -3.3), (7.6, -2.6), (9.4, -1.0), (9.4, 1.1), (7.5, 2.7), (2.4, 3.2), (1.5, 0.8), (3.1, -0.9)]
    ang = math.radians(-11.0)
    ca, sa = math.cos(ang), math.sin(ang)
    bow_pts = [(x * ca - y * sa + 0.5, x * sa + y * ca + 0.35) for x, y in bow_raw]
    add_poly("WreckBow", bow_pts, 0.0, 1.15, m["dark_frame"], inset=0.14, bevel=0.05)
    add_poly("WreckBowTop", [(p[0] * 0.92 + 0.45, p[1] * 0.86) for p in bow_pts], 1.05, 1.60, m["wreck_hull"], inset=0.12, bevel=0.04)
    # Industrial structural ribs & dark scorch scars across both hull halves
    for rx in (-7.2, -3.4, 4.4, 6.6):
        add_box(f"WreckRib_{rx}", rx - 0.14, -2.3, rx + 0.14, 2.3, 1.56, 1.74, m["dark_frame"], inset=0.01, bevel=0.01)
    add_box("BowScorch", 3.6, -1.1, 6.2, 1.2, 1.54, 1.66, m["scorch"], inset=0.05, bevel=0.02)

    # 3. Exposed Industrial Cargo Silos & Broken Engine Nozzles
    for cy in (-2.1, 0.0, 2.1):
        add_cyl(f"Silo_{cy}", -5.2, cy, 0.92, 0.84, 1.45, 2.05, m["steel_navy"], segs=16)
        add_cyl(f"SiloCap_{cy}", -5.2, cy, 0.58, 0.52, 2.00, 2.18, m["wreck_hull"], segs=16)
    for ey in (-2.2, -0.8, 0.8, 2.2):
        add_box(f"DeadEngine_{ey}", -10.2, ey - 0.42, -8.8, ey + 0.42, 0.25, 1.20, m["scorch"])

    # 4. Salvageable Emergency Docking Collar on Starboard-South side + Amber SOS Lights!
    add_box("SalvageAirlock", 4.6, -4.4, 6.8, -2.6, 0.45, 1.55, m["steel_navy"])
    add_cyl("SalvageCollar", 5.8, -3.6, 0.72, 0.65, 1.35, 1.88, m["gunmetal"], segs=16)
    add_cyl("SalvageGlow", 5.8, -3.6, 0.46, 0.42, 1.82, 1.98, m["amber_glow"], segs=16, bevel=0.01)
    # Distress beacons along the hull
    for bx, by in [(-6.8, -2.8), (-6.8, 2.8), (7.2, 1.8), (0.8, -2.5)]:
        add_cyl(f"Sos_{bx}_{by}", bx, by, 0.28, 0.22, 1.55, 1.85, m["amber_glow"], segs=12, bevel=0.01)

    # 5. Drifting Hull Shards around the tear
    for idx, (dx, dy, dw, dh, da) in enumerate([
        (1.0, 4.6, 1.4, 0.8, 0.4), (0.4, -4.8, 1.6, 0.7, -0.5), (-3.4, 4.9, 1.2, 0.65, 0.25),
        (4.2, 4.3, 1.0, 0.6, -0.8), (-4.0, -4.7, 1.1, 0.55, 0.6),
    ]):
        add_rot_box(f"Debris_{idx}", dx, dy, dw, dh, da, 0.15, 0.62, m["wreck_hull"])

    render_pair("wreck_drift_04", ortho_scale=22.4, res=1280)


if __name__ == "__main__":
    build_kestrel_hub()
    build_fortuna_rex()
    build_wreck_drift()
    print("[Megastructures] All 3 Blender 5.3 giant sector megastructures rendered successfully!")
