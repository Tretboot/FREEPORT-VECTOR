"""FREEPORT VECTOR — High-Craft 3D-to-2D Spacecraft Hull & Normal-Map Pipeline (Blender 5.3).

Redesigned from the ground up using custom multi-vertex `bmesh` chamfered polygon
spacecraft hulls (NO boxy stacked rectangles!) matching our locked Style A / Style D
Clean Neo-Anime & Sector Corvette quality bar:
  - Faceted 45-degree chamfered octagonal & swept-wing silhouettes
  - Layered multi-tier beveled Titanium-White / Steel-Navy armor plating over dark
    recessed mechanical sub-chassis trenches (so Cycles AO + Freestyle creases create
    authentic sci-fi panel seams and mechanical depth!)
  - Multi-pane framed cockpit canopies (dark titanium mullions over glowing cyan glass)
  - Multi-stage cylindrical thruster bells, recessed radiator louvers, dorsal docking
    collars, recon sensor domes, point-defense blisters, and port/starboard nav beacons
  - Crisp restrained cyan livery accent bands (for live Godot Shader livery recoloring!)
  - Outputs BOTH:
      1. `godot_project/assets/sprites/ships/<ship_id>_hull.png` (Diffuse + Freestyle Ink)
      2. `godot_project/assets/sprites/ships/<ship_id>_hull_normal.png` (Real 3D Tangent-Space Normal Map)
      3. `blender_assets/scenes/<ship_id>.blend` (Reusable 3D source asset)

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_player_hulls.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT_SPRITES = ROOT / "godot_project" / "assets" / "sprites" / "ships"
OUT_SCENES = ROOT / "blender_assets" / "scenes"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], metallic: float = 0.25, roughness: float = 0.38, emit_strength: float = 0.0):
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
    """Renders exact Godot 2D-compatible Tangent-Space Normal Map (R=+X, G=-Y, B=+Z)."""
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


def _link_bmesh_obj(name: str, bm: bmesh.types.BMesh, mat) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_poly_slab(
    name: str,
    pts_2d: list[tuple[float, float]],
    z_bot: float,
    z_top: float,
    mat,
    top_inset: float = 0.14,
    bevel_w: float = 0.08,
    bevel_segs: int = 2,
) -> bpy.types.Object:
    """Creates a sleek custom-polygon 3D hull armor plate with true chamfered top slope & edge bevels!"""
    bm = bmesh.new()
    # Compute centroid for smooth top-face slope/inset (gives real 3D faceted spaceship hull bevels!)
    cx = sum(p[0] for p in pts_2d) / len(pts_2d)
    cy = sum(p[1] for p in pts_2d) / len(pts_2d)

    bot_verts = [bm.verts.new((x, y, z_bot)) for (x, y) in pts_2d]
    top_verts = []
    for (x, y) in pts_2d:
        vx, vy = x - cx, y - cy
        length = math.hypot(vx, vy)
        if length > 1e-4 and top_inset > 0.0:
            shrink = max(0.20, (length - top_inset) / length)
            tx, ty = cx + vx * shrink, cy + vy * shrink
        else:
            tx, ty = x, y
        top_verts.append(bm.verts.new((tx, ty, z_top)))

    bm.faces.new(list(reversed(bot_verts)))
    bm.faces.new(top_verts)
    n = len(pts_2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([bot_verts[i], bot_verts[j], top_verts[j], top_verts[i]])

    if bevel_w > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel_w,
            offset_type="OFFSET",
            segments=bevel_segs,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )
    return _link_bmesh_obj(name, bm, mat)


def mirror_pts_y(pts: list[tuple[float, float]], y_center: float = 0.0) -> list[tuple[float, float]]:
    """Mirrors a 2D polygon cleanly across y_center while preserving CCW winding."""
    return [(x, 2.0 * y_center - y) for (x, y) in reversed(pts)]


def add_sym_poly(
    name: str,
    half_pts_top: list[tuple[float, float]],
    z_bot: float,
    z_top: float,
    mat,
    y_center: float = 0.0,
    top_inset: float = 0.14,
    bevel_w: float = 0.07,
) -> bpy.types.Object:
    """Builds one unified symmetric 2D polygon from its +Y upper half profile (from stern to bow)."""
    pts = list(half_pts_top)
    for (x, y) in reversed(half_pts_top):
        my = 2.0 * y_center - y
        if abs(y - y_center) > 1e-4:
            pts.append((x, my))
    return add_poly_slab(name, pts, z_bot, z_top, mat, top_inset=top_inset, bevel_w=bevel_w)


def add_cylinder_part(name: str, loc: tuple[float, float, float], r1: float, r2: float, depth: float, rot_euler: tuple[float, float, float], mat, segs: int = 24):
    bpy.ops.mesh.primitive_cone_add(vertices=segs, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot_euler)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_thruster_assembly(name: str, loc: tuple[float, float, float], radius: float, mats: dict) -> None:
    """Detailed multi-stage sci-fi rocket/ion thruster assembly with cowl, cooling rings & glowing plasma throat."""
    x, y, z = loc
    rot = (0.0, math.radians(90.0), 0.0)
    # Armored mounting collar
    add_cylinder_part(f"{name}_Collar", (x + radius * 0.65, y, z), radius * 1.15, radius * 1.05, radius * 0.9, rot, mats["sec"], 16)
    # Tapered dark gunmetal exhaust bell
    add_cylinder_part(f"{name}_Bell", (x - radius * 0.25, y, z), radius * 0.92, radius * 0.68, radius * 1.1, rot, mats["dark"], 20)
    # Outer metallic thrust ring
    add_cylinder_part(f"{name}_Ring", (x + radius * 0.12, y, z), radius * 1.02, radius * 1.02, radius * 0.24, rot, mats["mid"], 20)
    # Glowing cyan ion throat inside the nozzle
    add_cylinder_part(f"{name}_Glow", (x - radius * 0.68, y, z), radius * 0.56, radius * 0.42, radius * 0.36, rot, mats["cyan"], 16)


def add_dorsal_ring(name: str, loc: tuple[float, float, float], r_outer: float, height: float, mats: dict, accent_dot: bool = False) -> None:
    """Detailed cylindrical dorsal airlock/docking hatch or recon dome with radial ribs."""
    x, y, z = loc
    add_cylinder_part(f"{name}_Base", (x, y, z), r_outer, r_outer * 0.90, height, (0, 0, 0), mats["dark"], 20)
    add_cylinder_part(f"{name}_Rim", (x, y, z + height * 0.35), r_outer * 0.80, r_outer * 0.72, height * 0.55, (0, 0, 0), mats["pri"], 20)
    add_cylinder_part(f"{name}_Cap", (x, y, z + height * 0.62), r_outer * 0.48, r_outer * 0.40, height * 0.35, (0, 0, 0), mats["sec"], 16)
    if accent_dot:
        add_cylinder_part(f"{name}_Core", (x, y, z + height * 0.82), r_outer * 0.22, r_outer * 0.18, height * 0.16, (0, 0, 0), mats["cyan"], 14)


def add_turret_pod(name: str, loc: tuple[float, float, float], scale: float, mats: dict) -> None:
    """Sleek dorsal point-defense turret blister with twin forward barrels (like patrol_corvette!)."""
    x, y, z = loc
    add_cylinder_part(f"{name}_Base", (x, y, z), 0.72 * scale, 0.60 * scale, 0.42 * scale, (0, 0, 0), mats["sec"], 16)
    add_poly_slab(
        f"{name}_Housing",
        [(x - 0.45 * scale, y - 0.38 * scale), (x + 0.38 * scale, y - 0.32 * scale),
         (x + 0.50 * scale, y), (x + 0.38 * scale, y + 0.32 * scale), (x - 0.45 * scale, y + 0.38 * scale)],
        z + 0.14 * scale, z + 0.52 * scale, mats["pri"], top_inset=0.06, bevel_w=0.04,
    )
    for sy in (-0.16, 0.16):
        add_cylinder_part(
            f"{name}_Barrel_{sy}", (x + 0.86 * scale, y + sy * scale, z + 0.34 * scale),
            0.075 * scale, 0.065 * scale, 1.05 * scale, (0.0, math.radians(90.0), 0.0), mats["dark"], 10,
        )


def add_louvers(name: str, x0: float, y_center: float, z: float, count: int, step_x: float, w_x: float, w_y: float, mat) -> None:
    """Adds crisp recessed dark radiator vent gills along armor panels."""
    for i in range(count):
        cx = x0 + i * step_x
        pts = [(cx - w_x * 0.5, y_center - w_y * 0.5), (cx + w_x * 0.5, y_center - w_y * 0.5),
               (cx + w_x * 0.5, y_center + w_y * 0.5), (cx - w_x * 0.5, y_center + w_y * 0.5)]
        add_poly_slab(f"{name}_{i}", pts, z, z + 0.14, mat, top_inset=0.02, bevel_w=0.015, bevel_segs=1)


def add_framed_canopy(name: str, x_back: float, x_front: float, y_center: float, w_back: float, w_front: float, z_base: float, mats: dict) -> None:
    """Builds a sleek faceted multi-pane cockpit canopy with dark armored window mullions (Style A/Corvette!)."""
    # Outer beveled steel-navy windshield cowling
    cowl_pts = [
        (x_back - 0.45, y_center + w_back + 0.38),
        (x_front + 0.25, y_center + w_front + 0.28),
        (x_front + 0.65, y_center + w_front * 0.55),
        (x_front + 0.65, y_center - w_front * 0.55),
        (x_front + 0.25, y_center - w_front - 0.28),
        (x_back - 0.45, y_center - w_back - 0.38),
    ]
    add_poly_slab(f"{name}_Cowl", cowl_pts, z_base, z_base + 0.46, mats["sec"], top_inset=0.14, bevel_w=0.06)

    # Faceted glowing glass core
    glass_pts = [
        (x_back, y_center + w_back),
        (x_front, y_center + w_front),
        (x_front + 0.35, y_center + w_front * 0.48),
        (x_front + 0.35, y_center - w_front * 0.48),
        (x_front, y_center - w_front),
        (x_back, y_center - w_back),
    ]
    add_poly_slab(f"{name}_Glass", glass_pts, z_base + 0.28, z_base + 0.68, mats["glass"], top_inset=0.12, bevel_w=0.05)

    # Crisp dark cockpit window mullion struts (divides windshield into realistic multi-pane glass!)
    xm = (x_back + x_front) * 0.52
    add_poly_slab(
        f"{name}_CrossMullion",
        [(xm - 0.11, y_center - w_back - 0.10), (xm + 0.11, y_center - w_back - 0.10),
         (xm + 0.11, y_center + w_back + 0.10), (xm - 0.11, y_center + w_back + 0.10)],
        z_base + 0.55, z_base + 0.74, mats["dark"], top_inset=0.02, bevel_w=0.015, bevel_segs=1,
    )
    for sign in (-1.0, 1.0):
        add_poly_slab(
            f"{name}_SideMullion_{sign}",
            [(x_back - 0.08, y_center + sign * w_back * 0.54 - 0.08),
             (x_front + 0.28, y_center + sign * w_front * 0.52 - 0.07),
             (x_front + 0.28, y_center + sign * w_front * 0.52 + 0.07),
             (x_back - 0.08, y_center + sign * w_back * 0.54 + 0.08)],
            z_base + 0.55, z_base + 0.74, mats["dark"], top_inset=0.02, bevel_w=0.015, bevel_segs=1,
        )


# ==============================================================================
# SHIP 1: MV KESTREL-7 (24x14) — Iconic Clean Neo-Anime Courier-Freighter (Style A!)
# ==============================================================================
def build_kestrel_7(mats: dict) -> tuple[float, float]:
    w, h = 24.0, 14.0
    m_pri, m_mid, m_sec, m_dark, m_cyan = mats["pri"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]

    # 1. Dark recessed mechanical under-chassis (shows cleanly inside armor panel trenches!)
    sub_half = [
        (-10.8, 2.8), (-9.6, 5.1), (-5.2, 5.1), (-4.0, 3.8),
        (-1.4, 3.8), (0.0, 5.2), (5.2, 5.2), (7.6, 3.4),
        (11.4, 2.4), (11.4, 0.0),
    ]
    add_sym_poly("KesSubChassis", sub_half, -0.35, 0.35, m_dark, top_inset=0.08, bevel_w=0.05)

    # 2. Mid-Tier Steel-Navy Structural Armor Hull (45-deg chamfered Style A silhouette!)
    mid_half = [
        (-10.4, 2.5), (-9.2, 4.9), (-5.4, 4.9), (-4.2, 3.5),
        (-1.2, 3.5), (0.2, 4.9), (5.0, 4.9), (7.4, 3.2),
        (10.6, 2.5), (10.6, 0.0),
    ]
    add_sym_poly("KesMidHull", mid_half, 0.0, 0.72, m_sec, top_inset=0.22, bevel_w=0.10)

    # 3. Layered Primary Titanium-White Armor Plates (SEPARATED by crisp dark mechanical panel gaps!)
    # 3a. Aft Main Deck Plate
    aft_plate = [
        (-9.6, 2.1), (-8.6, 4.3), (-5.8, 4.3), (-4.7, 2.9),
        (-4.5, 2.1), (-4.5, 0.0),
    ]
    add_sym_poly("KesAftPlate", aft_plate, 0.56, 1.08, m_pri, top_inset=0.18, bevel_w=0.07)

    # 3b. Port & Starboard Wing-Shoulder Cargo Armor Plates (clean hexagonal Style A bulges!)
    shoulder_port = [
        (-3.9, 1.25), (-1.4, 1.25), (0.4, 4.45), (4.6, 4.45),
        (6.6, 2.85), (6.6, 1.25),
    ]
    add_poly_slab("KesShoulderPort", shoulder_port, 0.56, 1.12, m_pri, top_inset=0.16, bevel_w=0.07)
    add_poly_slab("KesShoulderStbd", mirror_pts_y(shoulder_port), 0.56, 1.12, m_pri, top_inset=0.16, bevel_w=0.07)

    # 3c. Recessed dark-titanium utility wing inlays on shoulders + cooling gills
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        inlay = [(0.7, sign * 3.1), (4.3, sign * 3.1), (5.2, sign * 2.2), (0.1, sign * 2.2)]
        if sign < 0:
            inlay = list(reversed(inlay))
        add_poly_slab(f"KesInlay{nm}", inlay, 0.96, 1.18, m_mid, top_inset=0.08, bevel_w=0.04)
        add_louvers(f"KesVent{nm}", 1.1, sign * 3.85, 1.04, 4, 0.72, 0.36, 0.42, m_dark)

    # 3d. Iconic Twin Forward Swept Mandibles flanking the bridge bow (Style A hero signature!)
    mandible_port = [
        (5.4, 1.38), (11.9, 1.22), (12.4, 1.72), (11.5, 2.45),
        (7.2, 3.25), (5.2, 2.85),
    ]
    add_poly_slab("KesMandiblePort", mandible_port, 0.42, 1.06, m_pri, top_inset=0.15, bevel_w=0.06)
    add_poly_slab("KesMandibleStbd", mirror_pts_y(mandible_port), 0.42, 1.06, m_pri, top_inset=0.15, bevel_w=0.06)

    # Mandible dark tip armor + subtle crisp cyan livery stripes (recolorable!)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        tip = [(9.4, sign * 1.48), (11.8, sign * 1.42), (11.3, sign * 2.15), (9.2, sign * 2.45)]
        if sign < 0:
            tip = list(reversed(tip))
        add_poly_slab(f"KesMandibleTip{nm}", tip, 0.96, 1.16, m_sec, top_inset=0.06, bevel_w=0.03)
        # Crisp restrained accent stripe (NOT a giant glowing bar!)
        stripe = [(6.2, sign * 1.72), (8.9, sign * 1.66), (8.8, sign * 2.04), (6.1, sign * 2.18)]
        if sign < 0:
            stripe = list(reversed(stripe))
        add_poly_slab(f"{name_fix('KesStripe', nm)}", stripe, 1.00, 1.14, m_cyan, top_inset=0.02, bevel_w=0.02)
        # Subtle chevron livery accent on shoulder
        sh_st = [(-0.2, sign * 3.55), (0.5, sign * 4.22), (1.3, sign * 4.22), (0.6, sign * 3.55)]
        if sign < 0:
            sh_st = list(reversed(sh_st))
        add_poly_slab(f"KesShStripe{nm}", sh_st, 1.06, 1.18, m_cyan, top_inset=0.02, bevel_w=0.02)

    # 4. Sculpted Central Dorsal Spine Ridge (tiered faceted plating with crisp breaks!)
    spine_aft = [(-8.6, 1.15), (-4.8, 1.15), (-4.4, 0.95), (-4.4, -0.95), (-4.8, -1.15), (-8.6, -1.15)]
    add_poly_slab("KesSpineAft", spine_aft, 0.96, 1.42, m_pri, top_inset=0.14, bevel_w=0.05)
    spine_mid = [(-4.1, 1.08), (1.8, 1.08), (2.2, 0.95), (2.2, -0.95), (1.8, -1.08), (-4.1, -1.08)]
    add_poly_slab("KesSpineMid", spine_mid, 0.96, 1.44, m_pri, top_inset=0.14, bevel_w=0.05)
    spine_fwd = [(2.5, 1.12), (7.6, 1.02), (7.6, -1.02), (2.5, -1.12)]
    add_poly_slab("KesSpineFwd", spine_fwd, 0.92, 1.38, m_pri, top_inset=0.14, bevel_w=0.05)

    # Restrained sleek central cyan racing accent line along the dorsal spine
    add_poly_slab("KesSpineStripeA", [(-7.8, -0.18), (-5.0, -0.18), (-5.0, 0.18), (-7.8, 0.18)], 1.36, 1.49, m_cyan, top_inset=0.02, bevel_w=0.015)
    add_poly_slab("KesSpineStripeB", [(3.1, -0.18), (6.5, -0.18), (6.5, 0.18), (3.1, 0.18)], 1.32, 1.45, m_cyan, top_inset=0.02, bevel_w=0.015)

    # 5. Hero Dorsal Details: Docking Collar Hatch, Compact Point-Defense Turret & Multi-Pane Cockpit!
    add_dorsal_ring("KesDockCollar", (-1.1, 0.0, 1.40), 1.02, 0.34, mats, accent_dot=True)
    add_turret_pod("KesDorsalTurret", (-6.2, 0.0, 1.34), 0.72, mats)
    add_framed_canopy("KesBridge", x_back=7.0, x_front=9.9, y_center=0.0, w_back=0.88, w_front=0.62, z_base=1.05, mats=mats)

    # 6. Aft Engine Cowlings & Triple Detailed Ion Thrusters (Asymmetric extra upper nacelle power!)
    add_thruster_assembly("KesMainPort", (-10.6, 3.45, 0.25), 0.76, mats)
    add_thruster_assembly("KesMainCenterPort", (-11.1, 1.05, 0.22), 0.68, mats)
    add_thruster_assembly("KesMainCenterStbd", (-11.1, -1.05, 0.22), 0.68, mats)
    add_thruster_assembly("KesMainStbd", (-10.6, -3.45, 0.25), 0.66, mats)

    # Port/Starboard subtle navigation beacon lamps
    add_cylinder_part("KesNavPort", (11.5, 2.38, 1.06), 0.13, 0.11, 0.14, (0, 0, 0), mats["nav_red"], 10)
    add_cylinder_part("KesNavStbd", (11.5, -2.38, 1.06), 0.13, 0.11, 0.14, (0, 0, 0), mats["nav_green"], 10)
    return (w + 3.0, h + 2.0)


def name_fix(prefix: str, suffix: str) -> str:
    return f"{prefix}{suffix}"


# ==============================================================================
# SHIP 2: FV ALBATROS-Mk.IV (26x16) — Heavy Twin-Boom Industrial Blockade-Runner!
# ==============================================================================
def build_albatross_heavy(mats: dict) -> tuple[float, float]:
    w, h = 26.0, 16.0
    m_pri, m_mid, m_sec, m_dark, m_cyan = mats["pri"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]

    # 1. Massive Armored Catamaran Sub-Chassis
    sub_half = [
        (-12.2, 6.2), (-6.2, 6.2), (-4.6, 4.3), (-1.2, 4.3),
        (0.8, 6.0), (8.2, 6.0), (10.4, 4.0), (12.8, 3.0),
        (12.8, 0.0),
    ]
    add_sym_poly("AlbSub", sub_half, -0.40, 0.36, m_dark, top_inset=0.10, bevel_w=0.06)

    # 2. Steel-Navy Heavy Armor Core
    mid_half = [
        (-11.8, 5.8), (-6.4, 5.8), (-4.8, 3.9), (-1.0, 3.9),
        (1.0, 5.6), (7.8, 5.6), (10.0, 3.6), (12.2, 2.7),
        (12.2, 0.0),
    ]
    add_sym_poly("AlbMid", mid_half, 0.0, 0.80, m_sec, top_inset=0.22, bevel_w=0.10)

    # 3. Sculpted Twin Heavy Aft Engine Booms (Port & Starboard!)
    boom_port = [(-11.4, 3.5), (-11.4, 5.55), (-6.6, 5.55), (-5.2, 3.8), (-5.2, 2.7), (-10.6, 2.7)]
    add_poly_slab("AlbBoomPort", boom_port, 0.62, 1.24, m_pri, top_inset=0.16, bevel_w=0.07)
    add_poly_slab("AlbBoomStbd", mirror_pts_y(boom_port), 0.62, 1.24, m_pri, top_inset=0.16, bevel_w=0.07)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        add_louvers(f"AlbBoomVent{nm}", -10.4, sign * 4.2, 1.18, 5, 0.92, 0.42, 1.45, m_dark)
        add_thruster_assembly(f"AlbBoomThrA{nm}", (-12.2, sign * 5.0, 0.35), 0.78, mats)
        add_thruster_assembly(f"AlbBoomThrB{nm}", (-12.2, sign * 3.35, 0.35), 0.68, mats)

    # 4. Broad Armored Cargo Bay Sponsons (Port & Starboard) with recessed crane tracks
    sponson_port = [(0.6, 2.6), (1.4, 5.25), (7.4, 5.25), (9.2, 3.5), (9.2, 2.6)]
    add_poly_slab("AlbSponsonPort", sponson_port, 0.62, 1.20, m_pri, top_inset=0.18, bevel_w=0.07)
    add_poly_slab("AlbSponsonStbd", mirror_pts_y(sponson_port), 0.62, 1.20, m_pri, top_inset=0.18, bevel_w=0.07)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        stripe = [(1.8, sign * 4.25), (7.0, sign * 4.25), (7.4, sign * 3.85), (1.5, sign * 3.85)]
        if sign < 0:
            stripe = list(reversed(stripe))
        add_poly_slab(f"AlbSponStripe{nm}", stripe, 1.12, 1.26, m_cyan, top_inset=0.02, bevel_w=0.02)
        add_louvers(f"AlbCargoHatch{nm}", 2.2, sign * 3.15, 1.12, 3, 1.9, 1.35, 0.85, m_mid)

    # 5. Twin Heavy Blunt Cargo-Fork Bow Prongs
    prong_port = [(8.4, 1.55), (12.8, 1.45), (13.3, 2.15), (12.2, 2.95), (9.2, 3.35), (8.2, 2.65)]
    add_poly_slab("AlbProngPort", prong_port, 0.50, 1.16, m_pri, top_inset=0.15, bevel_w=0.06)
    add_poly_slab("AlbProngStbd", mirror_pts_y(prong_port), 0.50, 1.16, m_pri, top_inset=0.15, bevel_w=0.06)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        st = [(9.2, sign * 2.05), (12.2, sign * 1.95), (12.0, sign * 2.38), (9.0, sign * 2.48)]
        if sign < 0:
            st = list(reversed(st))
        add_poly_slab(f"AlbProngSt{nm}", st, 1.08, 1.22, m_cyan, top_inset=0.02, bevel_w=0.02)

    # 6. Segmented Armored Central Superstructure Spine (3 heavy interlocking plates!)
    for idx, (x0, x1) in enumerate(((-9.2, -3.6), (-3.2, 3.0), (3.4, 8.8))):
        add_poly_slab(
            f"AlbCentralPlate_{idx}",
            [(x0, -2.25), (x1, -2.25), (x1, 2.25), (x0, 2.25)],
            0.70, 1.34, m_pri, top_inset=0.18, bevel_w=0.07,
        )
    # Recessed dark deck seams + raised central conduit rail
    add_poly_slab("AlbSpineRail", [(-8.6, -0.52), (8.0, -0.52), (8.0, 0.52), (-8.6, 0.52)], 1.26, 1.54, m_mid, top_inset=0.08, bevel_w=0.04)
    add_poly_slab("AlbSpineCyan", [(-7.8, -0.18), (6.4, -0.18), (6.4, 0.18), (-7.8, 0.18)], 1.48, 1.60, m_cyan, top_inset=0.02, bevel_w=0.015)

    # 7. Dorsal Twin Heavy Turrets, Central Cargo Airlock Ring & Wide Armored Bridge!
    add_dorsal_ring("AlbDockRing", (-0.2, 0.0, 1.52), 1.32, 0.38, mats, accent_dot=True)
    add_turret_pod("AlbTurretAft", (-6.4, 0.0, 1.48), 0.92, mats)
    add_turret_pod("AlbTurretPort", (4.6, 3.4, 1.18), 0.68, mats)
    add_turret_pod("AlbTurretStbd", (4.6, -3.4, 1.18), 0.68, mats)
    add_framed_canopy("AlbBridge", x_back=8.2, x_front=11.4, y_center=0.0, w_back=1.42, w_front=0.98, z_base=1.18, mats=mats)

    # Aft central twin thrusters
    add_thruster_assembly("AlbCoreThrPort", (-10.2, 1.15, 0.30), 0.72, mats)
    add_thruster_assembly("AlbCoreThrStbd", (-10.2, -1.15, 0.30), 0.72, mats)
    add_cylinder_part("AlbNavPort", (12.4, 2.85, 1.16), 0.15, 0.12, 0.16, (0, 0, 0), mats["nav_red"], 10)
    add_cylinder_part("AlbNavStbd", (12.4, -2.85, 1.16), 0.15, 0.12, 0.16, (0, 0, 0), mats["nav_green"], 10)
    return (w + 3.0, h + 2.0)


# ==============================================================================
# SHIP 3: SC DART-9 (22x12) — Swept-Wing Stealth Recon Corvette (Corvette Energy!)
# ==============================================================================
def build_dart_viper(mats: dict) -> tuple[float, float]:
    w, h = 22.0, 12.0
    m_pri, m_mid, m_sec, m_dark, m_cyan = mats["pri"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]

    # 1. Razor-Sleek Swept Delta Sub-Chassis (Matches patrol_corvette's aggressive arrowhead silhouette!)
    sub_half = [
        (-9.6, 2.0), (-8.2, 3.0), (-5.8, 5.4), (-2.0, 5.4),
        (1.6, 2.9), (6.8, 2.2), (11.2, 1.4), (11.2, 0.0),
    ]
    add_sym_poly("DartSub", sub_half, -0.32, 0.30, m_dark, top_inset=0.08, bevel_w=0.05)

    # 2. Faceted Steel-Navy Core Fuselage
    mid_half = [
        (-9.2, 1.8), (-7.8, 2.8), (-5.4, 5.0), (-2.2, 5.0),
        (1.4, 2.65), (6.4, 2.0), (10.4, 1.25), (10.4, 0.0),
    ]
    add_sym_poly("DartMid", mid_half, 0.0, 0.68, m_sec, top_inset=0.18, bevel_w=0.08)

    # 3. Swept Stealth Wing Armor Plates (Port & Starboard!)
    wing_port = [
        (-7.4, 1.65), (-5.2, 4.75), (-2.4, 4.75), (1.0, 2.45),
        (1.0, 1.45), (-6.8, 1.45),
    ]
    add_poly_slab("DartWingPort", wing_port, 0.52, 0.98, m_pri, top_inset=0.14, bevel_w=0.06)
    add_poly_slab("DartWingStbd", mirror_pts_y(wing_port), 0.52, 0.98, m_pri, top_inset=0.14, bevel_w=0.06)

    # Wing accent stripes, recessed radiator gills & forward wingtip sensor lances (ATTACHED cleanly!)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        w_st = [(-4.8, sign * 4.05), (-2.2, sign * 4.05), (-1.4, sign * 3.55), (-5.1, sign * 3.55)]
        if sign < 0:
            w_st = list(reversed(w_st))
        add_poly_slab(f"DartWingSt{nm}", w_st, 0.92, 1.04, m_cyan, top_inset=0.02, bevel_w=0.015)
        add_louvers(f"DartVent{nm}", -5.2, sign * 2.55, 0.92, 4, 0.72, 0.34, 0.62, m_dark)
        # Forward integrated wingtip recon lance (mounted solidly into leading edge!)
        add_cylinder_part(
            f"DartLance{nm}", (-0.6, sign * 4.55, 0.58),
            0.14, 0.06, 3.2, (0.0, math.radians(90.0), 0.0), m_dark, 10,
        )

    # 4. Forward Twin Needle-Prong Sensor Mandibles
    prong_port = [(4.4, 1.05), (11.2, 0.72), (11.6, 1.05), (10.4, 1.55), (5.0, 2.05)]
    add_poly_slab("DartProngPort", prong_port, 0.42, 0.94, m_pri, top_inset=0.10, bevel_w=0.05)
    add_poly_slab("DartProngStbd", mirror_pts_y(prong_port), 0.42, 0.94, m_pri, top_inset=0.10, bevel_w=0.05)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        ps = [(6.2, sign * 1.15), (9.8, sign * 0.92), (9.6, sign * 1.18), (6.0, sign * 1.45)]
        if sign < 0:
            ps = list(reversed(ps))
        add_poly_slab(f"DartProngGlow{nm}", ps, 0.88, 0.99, m_cyan, top_inset=0.02, bevel_w=0.015)

    # 5. Sleek Central Interceptor Spine (3 sculpted faceted plates!)
    add_poly_slab("DartCoreAft", [(-8.2, -1.28), (-2.6, -1.28), (-2.2, -1.05), (-2.2, 1.05), (-2.6, 1.28), (-8.2, 1.28)], 0.74, 1.24, m_pri, top_inset=0.14, bevel_w=0.06)
    add_poly_slab("DartCoreFwd", [(-1.9, -1.25), (5.2, -1.02), (5.2, 1.02), (-1.9, 1.25)], 0.74, 1.22, m_pri, top_inset=0.14, bevel_w=0.06)
    add_poly_slab("DartCenterStripe", [(-7.2, -0.15), (4.0, -0.15), (4.0, 0.15), (-7.2, 0.15)], 1.18, 1.30, m_cyan, top_inset=0.02, bevel_w=0.015)

    # 6. Dorsal Recon Sensor Dish, Aft Fin Flaps & Fighter-Jet Multi-Pane Canopy!
    add_dorsal_ring("DartReconDish", (-4.8, 0.0, 1.22), 1.05, 0.34, mats, accent_dot=True)
    add_turret_pod("DartDefensePod", (1.2, 0.0, 1.18), 0.65, mats)
    add_framed_canopy("DartCockpit", x_back=4.8, x_front=8.6, y_center=0.0, w_back=0.80, w_front=0.44, z_base=0.90, mats=mats)

    # Swept aft stabilizer winglets over engine nacelles
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        fin = [(-9.5, sign * 2.55), (-7.6, sign * 2.75), (-6.4, sign * 1.45), (-8.8, sign * 1.35)]
        if sign < 0:
            fin = list(reversed(fin))
        add_poly_slab(f"DartFin{nm}", fin, 0.85, 1.25, m_sec, top_inset=0.08, bevel_w=0.04)

    # Triple High-Output Vector Thrusters
    add_thruster_assembly("DartThrPort", (-9.6, 1.65, 0.28), 0.62, mats)
    add_thruster_assembly("DartThrCenter", (-10.0, 0.0, 0.32), 0.74, mats)
    add_thruster_assembly("DartThrStbd", (-9.6, -1.65, 0.28), 0.62, mats)

    add_cylinder_part("DartNavPort", (-2.6, 4.70, 0.98), 0.12, 0.10, 0.14, (0, 0, 0), mats["nav_red"], 10)
    add_cylinder_part("DartNavStbd", (-2.6, -4.70, 0.98), 0.12, 0.10, 0.14, (0, 0, 0), mats["nav_green"], 10)
    return (w + 3.0, h + 2.0)


def setup_camera_and_lighting(ortho_w: float, ortho_h: float) -> bpy.types.Object:
    cam_data = bpy.data.cameras.new("TopDownOrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(ortho_w, ortho_h)
    cam_obj = bpy.data.objects.new("TopDownOrthoCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 24.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    bpy.context.scene.camera = cam_obj

    # Crisp 3-point cel/studio lighting to sculpt every 45-deg bevel & mechanical recess!
    sun_d = bpy.data.lights.new("KeySun", type="SUN")
    sun_d.energy = 2.35
    sun_d.color = (1.0, 0.98, 0.95)
    sun_obj = bpy.data.objects.new("KeySun", sun_d)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = (math.radians(38.0), math.radians(-32.0), math.radians(-24.0))

    rim_d = bpy.data.lights.new("CoolFill", type="SUN")
    rim_d.energy = 0.80
    rim_d.color = (0.50, 0.78, 1.0)
    rim_obj = bpy.data.objects.new("CoolFill", rim_d)
    bpy.context.collection.objects.link(rim_obj)
    rim_obj.rotation_euler = (math.radians(-44.0), math.radians(34.0), 0.0)

    world = bpy.data.worlds.new("ShipStudio")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.22, 0.30, 0.44, 1.0)
        bg.inputs["Strength"].default_value = 0.46
    bpy.context.scene.world = world
    return cam_obj


def configure_render(res_x: int, res_y: int, use_freestyle: bool = True) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 28
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    scene.render.use_freestyle = use_freestyle
    if use_freestyle:
        vl = scene.view_layers[0]
        vl.use_freestyle = True
        fs = vl.freestyle_settings
        fs.crease_angle = math.radians(32.0)
        if not fs.linesets:
            ls = fs.linesets.new("NeoAnimeInk")
        else:
            ls = fs.linesets[0]
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("NeoAnimeStyle")
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        ls.select_external_contour = True
        ls.linestyle.color = (0.043, 0.071, 0.125)  # Crisp #0B1220 Clean Neo-Anime ink!
        ls.linestyle.thickness = 2.6


def render_ship(ship_id: str, builder_fn) -> None:
    clear_scene()
    mats = {
        "pri": make_mat("HullTitaniumWhite", (0.58, 0.66, 0.76, 1.0), metallic=0.22, roughness=0.34),
        "mid": make_mat("HullMidSteel", (0.28, 0.37, 0.48, 1.0), metallic=0.30, roughness=0.38),
        "sec": make_mat("HullSteelNavy", (0.11, 0.19, 0.34, 1.0), metallic=0.32, roughness=0.40),
        "dark": make_mat("HullDarkMechanical", (0.045, 0.085, 0.155, 1.0), metallic=0.38, roughness=0.46),
        "cyan": make_mat("HullCyanAccent", (0.04, 0.80, 1.0, 1.0), metallic=0.10, roughness=0.18, emit_strength=1.15),
        "glass": make_mat("HullCanopyGlass", (0.06, 0.84, 1.0, 1.0), metallic=0.16, roughness=0.08, emit_strength=1.40),
        "nav_red": make_mat("NavRed", (0.95, 0.14, 0.25, 1.0), metallic=0.0, roughness=0.2, emit_strength=2.2),
        "nav_green": make_mat("NavGreen", (0.12, 0.95, 0.56, 1.0), metallic=0.0, roughness=0.2, emit_strength=2.2),
    }
    ortho_w, ortho_h = builder_fn(mats)
    res_x = 1280
    res_y = int(round(1280.0 * (ortho_h / ortho_w)))
    setup_camera_and_lighting(ortho_w, ortho_h)
    configure_render(res_x, res_y, use_freestyle=True)

    OUT_SCENES.mkdir(parents=True, exist_ok=True)
    OUT_SPRITES.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_SCENES / f"{ship_id}.blend"))

    # Pass 1: Diffuse Cel-Shaded + Crisp Freestyle Ink Outlines
    diff_path = OUT_SPRITES / f"{ship_id}_hull.png"
    bpy.context.scene.render.filepath = str(diff_path)
    bpy.ops.render.render(write_still=True)

    # Pass 2: Real 3D Tangent-Space Normal Map for Godot 4 2D+3D-FX Dynamic Lighting!
    norm_mat = make_normal_override_mat()
    bpy.context.scene.view_layers[0].material_override = norm_mat
    configure_render(res_x, res_y, use_freestyle=False)
    bpy.context.scene.cycles.samples = 8
    norm_path = OUT_SPRITES / f"{ship_id}_hull_normal.png"
    bpy.context.scene.render.filepath = str(norm_path)
    bpy.ops.render.render(write_still=True)
    print(f"[Blender 5.3] Rendered {ship_id}: diffuse={diff_path.name}, normal={norm_path.name} ({res_x}x{res_y})")


def main() -> None:
    render_ship("mv_kestrel_7", build_kestrel_7)
    render_ship("fv_albatross_heavy", build_albatross_heavy)
    render_ship("sc_dart_viper", build_dart_viper)
    print("ALL 3 REDESIGNED BLENDER 5.3 SPACECRAFT + NORMAL MAPS RENDERED.")


if __name__ == "__main__":
    main()
