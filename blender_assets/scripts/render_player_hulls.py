"""FREEPORT VECTOR — High-Craft 3D-to-2D Spacecraft Hull & Normal-Map Pipeline (Blender 5.3).

Redesigned from the ground up inspired by classic industrial deep-space tugs,
asymmetrical light freighters, diamond couriers, and ribbed twin-nacelle haulers,
translated into our locked Clean Neo-Anime palette (Titanium-White #CDD8E3, Cool
Mid-Titanium, Steel-Navy #1F3B6D, Dark Gunmetal Trenches, Restrained Cyan/Amber
Squadron Stripes — ZERO muddy brown tones!).

Ships built & rendered (Diffuse + Crisp Freestyle/Normal Ink + 3D Tangent-Space Normal Map):
  1. `sc_wren_1`          — SS Zaunkoenig-1 (16x10 Compact Wedge/Diamond Starter Courier)
  2. `sc_dart_viper`      — SC Dart-9 (22x12 Sleek Swept-Wing Recon & Smuggler Corvette)
  3. `mv_kestrel_7`       — MV Kestrel-7 (24x14 Iconic Asymmetrical Courier-Freighter!)
  4. `fv_albatross_heavy` — FV Albatros-Mk.IV (26x16 Heavy Industrial Twin-Nacelle Tug/Hauler)

Every exterior hull is engineered 1:1 against its interior deckplan in `data/ships.json`
so the Holo-Roof Sweep transition lines up seamlessly with corridors, cockpit, cargo bays,
airlocks, and thruster banks!

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_player_hulls.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
OUT_SPRITES = ROOT / "godot_project" / "assets" / "sprites" / "ships"
OUT_SCENES = ROOT / "blender_assets" / "scenes"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    metallic: float = 0.25,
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


def _ensure_ccw(pts: list[tuple[float, float]]) -> list[tuple[float, float]]:
    area = 0.0
    n = len(pts)
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        area += x1 * y2 - x2 * y1
    return list(reversed(pts)) if area < 0.0 else pts


def add_poly_slab(
    name: str,
    pts_2d: list[tuple[float, float]],
    z_bot: float,
    z_top: float,
    mat,
    top_inset: float = 0.12,
    bevel_w: float = 0.06,
    bevel_segs: int = 2,
) -> bpy.types.Object:
    """Custom-polygon 3D hull armor plate with true chamfered top slope & edge bevels."""
    pts_2d = _ensure_ccw(pts_2d)
    bm = bmesh.new()
    cx = sum(p[0] for p in pts_2d) / len(pts_2d)
    cy = sum(p[1] for p in pts_2d) / len(pts_2d)

    bot_verts = [bm.verts.new((x, y, z_bot)) for (x, y) in pts_2d]
    top_verts = []
    for (x, y) in pts_2d:
        vx, vy = x - cx, y - cy
        length = math.hypot(vx, vy)
        if length > 1e-4 and top_inset > 0.0:
            shrink = max(0.22, (length - top_inset) / length)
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


def add_box(
    name: str,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    z_bot: float,
    z_top: float,
    mat,
    top_inset: float = 0.06,
    bevel_w: float = 0.04,
) -> bpy.types.Object:
    return add_poly_slab(
        name,
        [(x0, y0), (x1, y0), (x1, y1), (x0, y1)],
        z_bot,
        z_top,
        mat,
        top_inset=top_inset,
        bevel_w=bevel_w,
        bevel_segs=1 if bevel_w < 0.04 else 2,
    )


def mirror_pts_y(pts: list[tuple[float, float]], y_center: float = 0.0) -> list[tuple[float, float]]:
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
    pts = list(half_pts_top)
    for (x, y) in reversed(half_pts_top):
        my = 2.0 * y_center - y
        if abs(y - y_center) > 1e-4:
            pts.append((x, my))
    return add_poly_slab(name, pts, z_bot, z_top, mat, top_inset=top_inset, bevel_w=bevel_w)


def add_cylinder_part(
    name: str,
    loc: tuple[float, float, float],
    r1: float,
    r2: float,
    depth: float,
    rot_euler: tuple[float, float, float],
    mat,
    segs: int = 24,
):
    bpy.ops.mesh.primitive_cone_add(
        vertices=segs, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot_euler
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_pipe(
    name: str,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    radius: float,
    mat,
    segs: int = 10,
):
    """Exposed structural conduit / coolant pipe spanning between two 3D points."""
    dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dist < 1e-4:
        return None
    mid = ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, (p0[2] + p1[2]) * 0.5)
    # Orient cylinder (default +Z) along vector (dx, dy, dz)
    phi = math.acos(max(-1.0, min(1.0, dz / dist)))
    theta = math.atan2(dy, dx)
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=dist, location=mid)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_mode = "XYZ"
    obj.rotation_euler = (0.0, phi, theta)
    obj.data.materials.append(mat)
    return obj


def add_panel_grid(
    prefix: str,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    nx: int,
    ny: int,
    z_bot: float,
    z_top: float,
    mats_cycle: list,
    gap: float = 0.09,
    bevel_w: float = 0.03,
) -> None:
    """Breaks a large flat hull zone into crisp interlocking beveled titanium armor plates!"""
    dx = (x1 - x0) / nx
    dy = (y1 - y0) / ny
    idx = 0
    for ix in range(nx):
        for iy in range(ny):
            px0 = x0 + ix * dx + gap * 0.5
            px1 = x0 + (ix + 1) * dx - gap * 0.5
            py0 = y0 + iy * dy + gap * 0.5
            py1 = y0 + (iy + 1) * dy - gap * 0.5
            z_var = ((ix * 3 + iy * 5) % 3) * 0.025
            mat = mats_cycle[(ix + iy * 2) % len(mats_cycle)]
            add_box(
                f"{prefix}_{idx}",
                px0, py0, px1, py1,
                z_bot, z_top + z_var,
                mat,
                top_inset=0.05,
                bevel_w=bevel_w,
            )
            idx += 1


def add_ribbed_armor(
    prefix: str,
    x0: float,
    x1: float,
    y0: float,
    y1: float,
    count: int,
    z_bot: float,
    z_top: float,
    mat,
    vertical: bool = True,
) -> None:
    """Galactica / Nostromo-style heavy structural hull ribs along nacelles & flight pods."""
    if vertical:
        step = (x1 - x0) / max(1, count)
        for i in range(count):
            cx = x0 + (i + 0.5) * step
            w = step * 0.42
            add_box(f"{prefix}_{i}", cx - w * 0.5, y0, cx + w * 0.5, y1, z_bot, z_top, mat, top_inset=0.03, bevel_w=0.02)
    else:
        step = (y1 - y0) / max(1, count)
        for i in range(count):
            cy = y0 + (i + 0.5) * step
            h = step * 0.42
            add_box(f"{prefix}_{i}", x0, cy - h * 0.5, x1, cy + h * 0.5, z_bot, z_top, mat, top_inset=0.03, bevel_w=0.02)


def add_thruster_assembly(name: str, loc: tuple[float, float, float], radius: float, mats: dict) -> None:
    """Multi-stage industrial thruster bell with armored shroud, cooling fins, and plasma throat."""
    x, y, z = loc
    rot = (0.0, math.radians(90.0), 0.0)
    add_cylinder_part(f"{name}_Collar", (x + radius * 0.72, y, z), radius * 1.18, radius * 1.05, radius * 0.95, rot, mats["sec"], 16)
    add_cylinder_part(f"{name}_Bell", (x - radius * 0.28, y, z), radius * 0.96, radius * 0.70, radius * 1.18, rot, mats["dark"], 20)
    add_cylinder_part(f"{name}_RingA", (x + radius * 0.16, y, z), radius * 1.04, radius * 1.04, radius * 0.20, rot, mats["mid"], 20)
    add_cylinder_part(f"{name}_RingB", (x - radius * 0.34, y, z), radius * 0.96, radius * 0.96, radius * 0.16, rot, mats["pri_alt"], 20)
    # 4 directional vectoring vanes on the exhaust lip
    for ang_deg in (0, 90, 180, 270):
        ang = math.radians(ang_deg)
        vy = y + math.sin(ang) * radius * 0.86
        vz = z + math.cos(ang) * radius * 0.86
        add_box(f"{name}_Vane_{ang_deg}", x - radius * 0.92, vy - 0.08, x - radius * 0.22, vy + 0.08, vz - 0.08, vz + 0.08, mats["mid"], top_inset=0.01, bevel_w=0.01)
    add_cylinder_part(f"{name}_Glow", (x - radius * 0.78, y, z), radius * 0.58, radius * 0.44, radius * 0.34, rot, mats["cyan"], 16)


def add_octagonal_docking_ring(name: str, loc: tuple[float, float, float], r_outer: float, height: float, mats: dict, accent_dot: bool = True) -> None:
    """Nostromo / Falcon-inspired octagonal armored dorsal docking collar & hatch."""
    x, y, z = loc
    add_cylinder_part(f"{name}_OctBase", (x, y, z), r_outer * 1.08, r_outer * 0.98, height * 0.75, (0, 0, math.radians(22.5)), mats["dark"], 8)
    add_cylinder_part(f"{name}_OctRim", (x, y, z + height * 0.32), r_outer * 0.90, r_outer * 0.82, height * 0.55, (0, 0, math.radians(22.5)), mats["pri"], 8)
    add_cylinder_part(f"{name}_InnerRing", (x, y, z + height * 0.56), r_outer * 0.62, r_outer * 0.56, height * 0.38, (0, 0, 0), mats["sec"], 18)
    add_cylinder_part(f"{name}_Hatch", (x, y, z + height * 0.72), r_outer * 0.40, r_outer * 0.36, height * 0.26, (0, 0, 0), mats["pri_alt"], 16)
    # 4 radial clamp lugs
    for i in range(4):
        ang = math.radians(i * 90 + 45)
        lx = x + math.cos(ang) * r_outer * 0.72
        ly = y + math.sin(ang) * r_outer * 0.72
        add_box(f"{name}_Lug_{i}", lx - 0.16, ly - 0.16, lx + 0.16, ly + 0.16, z + height * 0.45, z + height * 0.86, mats["mid"], top_inset=0.02, bevel_w=0.02)
    if accent_dot:
        add_cylinder_part(f"{name}_Core", (x, y, z + height * 0.88), r_outer * 0.18, r_outer * 0.14, height * 0.14, (0, 0, 0), mats["cyan"], 12)


def add_sensor_dish(name: str, loc: tuple[float, float, float], r: float, mats: dict) -> None:
    """Asymmetric recon radar dish & gimbal mount (classic freighter silhouette cue)."""
    x, y, z = loc
    add_cylinder_part(f"{name}_Pedestal", (x, y, z), r * 0.48, r * 0.38, 0.28, (0, 0, 0), mats["dark"], 12)
    add_cylinder_part(f"{name}_Dish", (x + 0.08, y, z + 0.24), r, r * 0.72, 0.22, (0, math.radians(14), math.radians(-18)), mats["pri"], 18)
    add_cylinder_part(f"{name}_Feed", (x + 0.14, y, z + 0.36), r * 0.18, r * 0.06, 0.32, (0, math.radians(14), math.radians(-18)), mats["cyan"], 10)


def add_turret_pod(name: str, loc: tuple[float, float, float], scale: float, mats: dict) -> None:
    """Compact armored point-defense blister with twin barrels."""
    x, y, z = loc
    add_cylinder_part(f"{name}_Base", (x, y, z), 0.76 * scale, 0.64 * scale, 0.38 * scale, (0, 0, 0), mats["sec"], 16)
    add_poly_slab(
        f"{name}_Housing",
        [
            (x - 0.48 * scale, y - 0.40 * scale),
            (x + 0.36 * scale, y - 0.34 * scale),
            (x + 0.52 * scale, y),
            (x + 0.36 * scale, y + 0.34 * scale),
            (x - 0.48 * scale, y + 0.40 * scale),
        ],
        z + 0.12 * scale,
        z + 0.54 * scale,
        mats["pri"],
        top_inset=0.06,
        bevel_w=0.04,
    )
    for sy in (-0.17, 0.17):
        add_cylinder_part(
            f"{name}_Barrel_{sy}",
            (x + 0.90 * scale, y + sy * scale, z + 0.34 * scale),
            0.08 * scale,
            0.065 * scale,
            1.10 * scale,
            (0.0, math.radians(90.0), 0.0),
            mats["dark"],
            10,
        )


def add_louvers(
    name: str, x0: float, y_center: float, z: float, count: int, step_x: float, w_x: float, w_y: float, mat
) -> None:
    for i in range(count):
        cx = x0 + i * step_x
        add_box(f"{name}_{i}", cx - w_x * 0.5, y_center - w_y * 0.5, cx + w_x * 0.5, y_center + w_y * 0.5, z, z + 0.15, mat, top_inset=0.015, bevel_w=0.012)


def add_framed_canopy(
    name: str,
    x_back: float,
    x_front: float,
    y_center: float,
    w_back: float,
    w_front: float,
    z_base: float,
    mats: dict,
) -> None:
    """Multi-pane framed armored cockpit bridge canopy with titanium struts."""
    cowl_pts = [
        (x_back - 0.42, y_center + w_back + 0.34),
        (x_front + 0.22, y_center + w_front + 0.24),
        (x_front + 0.62, y_center + w_front * 0.54),
        (x_front + 0.62, y_center - w_front * 0.54),
        (x_front + 0.22, y_center - w_front - 0.24),
        (x_back - 0.42, y_center - w_back - 0.34),
    ]
    add_poly_slab(f"{name}_Cowl", cowl_pts, z_base, z_base + 0.44, mats["sec"], top_inset=0.14, bevel_w=0.06)

    glass_pts = [
        (x_back, y_center + w_back),
        (x_front, y_center + w_front),
        (x_front + 0.32, y_center + w_front * 0.48),
        (x_front + 0.32, y_center - w_front * 0.48),
        (x_front, y_center - w_front),
        (x_back, y_center - w_back),
    ]
    add_poly_slab(f"{name}_Glass", glass_pts, z_base + 0.26, z_base + 0.64, mats["glass"], top_inset=0.11, bevel_w=0.04)

    xm = (x_back + x_front) * 0.52
    add_box(f"{name}_CrossMullion", xm - 0.10, y_center - w_back - 0.08, xm + 0.10, y_center + w_back + 0.08, z_base + 0.54, z_base + 0.72, mats["dark"], top_inset=0.015, bevel_w=0.01)
    for sign in (-1.0, 1.0):
        add_poly_slab(
            f"{name}_SideMullion_{sign}",
            [
                (x_back - 0.06, y_center + sign * w_back * 0.52 - 0.07),
                (x_front + 0.26, y_center + sign * w_front * 0.50 - 0.06),
                (x_front + 0.26, y_center + sign * w_front * 0.50 + 0.06),
                (x_back - 0.06, y_center + sign * w_back * 0.52 + 0.07),
            ],
            z_base + 0.54,
            z_base + 0.72,
            mats["dark"],
            top_inset=0.015,
            bevel_w=0.01,
        )


def add_nav_beacons(prefix: str, port_xy: tuple[float, float], stbd_xy: tuple[float, float], z: float, mats: dict) -> None:
    add_cylinder_part(f"{prefix}NavPort", (port_xy[0], port_xy[1], z), 0.14, 0.11, 0.14, (0, 0, 0), mats["nav_red"], 10)
    add_cylinder_part(f"{prefix}NavStbd", (stbd_xy[0], stbd_xy[1], z), 0.14, 0.11, 0.14, (0, 0, 0), mats["nav_green"], 10)


# ==============================================================================
# SHIP 1: SS ZAUNKOENIG-1 (`sc_wren_1`, 16x10) — Compact Diamond-Wedge Starter Ship!
# Inspired by compact sci-fi courier shuttles & diamond light freighters.
# ==============================================================================
def build_wren_1(mats: dict) -> tuple[float, float]:
    w, h = 16.0, 10.0
    m_pri, m_alt, m_mid, m_sec, m_dark, m_cyan = (
        mats["pri"], mats["pri_alt"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]
    )

    # 1. Compact faceted hexagonal/diamond under-chassis
    sub_half = [
        (-7.4, 2.2), (-5.8, 3.6), (-1.4, 4.7), (2.2, 4.7),
        (5.6, 2.9), (7.9, 1.8), (7.9, 0.0),
    ]
    add_sym_poly("WrenSub", sub_half, -0.32, 0.34, m_dark, top_inset=0.08, bevel_w=0.05)

    # 2. Mid-tier steel-navy armor frame
    mid_half = [
        (-7.0, 2.0), (-5.5, 3.35), (-1.2, 4.35), (2.0, 4.35),
        (5.2, 2.65), (7.3, 1.65), (7.3, 0.0),
    ]
    add_sym_poly("WrenMid", mid_half, 0.0, 0.72, m_sec, top_inset=0.18, bevel_w=0.08)

    # 3. Left & Right Diamond Cheek Armor Plates (with side airlock bay & vent louvers!)
    cheek_port = [(-5.1, 1.45), (-1.1, 4.05), (1.8, 4.05), (4.6, 2.35), (4.6, 1.45)]
    add_poly_slab("WrenCheekPort", cheek_port, 0.56, 1.06, m_pri, top_inset=0.14, bevel_w=0.06)
    add_poly_slab("WrenCheekStbd", mirror_pts_y(cheek_port), 0.56, 1.06, m_pri, top_inset=0.14, bevel_w=0.06)

    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        inlay = [(-3.0, sign * 2.25), (-0.8, sign * 3.50), (1.5, sign * 3.50), (2.6, sign * 2.25)]
        add_poly_slab(f"WrenInlay{nm}", inlay, 0.96, 1.14, m_alt, top_inset=0.06, bevel_w=0.03)
        add_louvers(f"WrenVent{nm}", -3.2, sign * 2.75, 1.02, 3, 0.64, 0.30, 0.42, m_dark)
        # Subtle diagonal squadron stripe
        st = [(1.8, sign * 3.45), (2.8, sign * 3.00), (2.4, sign * 2.55), (1.4, sign * 3.00)]
        add_poly_slab(f"WrenStripe{nm}", st, 1.02, 1.14, m_cyan, top_inset=0.015, bevel_w=0.015)

    # 4. Snub Twin Forward Cargo Bumper Prongs
    prong_port = [(3.8, 1.08), (7.8, 0.96), (8.2, 1.42), (7.4, 1.98), (4.6, 2.38)]
    add_poly_slab("WrenProngPort", prong_port, 0.44, 0.98, m_pri, top_inset=0.10, bevel_w=0.05)
    add_poly_slab("WrenProngStbd", mirror_pts_y(prong_port), 0.44, 0.98, m_pri, top_inset=0.10, bevel_w=0.05)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        add_box(f"WrenBumper{nm}", 6.5, sign * 1.15 - 0.14, 7.8, sign * 1.15 + 0.14, 0.90, 1.04, m_mid, top_inset=0.02, bevel_w=0.015)

    # 5. Segmented Central Spine Armor Panels + Exposed Mechanical Pipes
    add_panel_grid("WrenCenterGrid", -5.8, -1.25, 3.8, 1.25, 4, 2, 0.80, 1.28, [m_pri, m_alt], gap=0.10, bevel_w=0.04)
    add_pipe("WrenPipeP", (-5.4, 1.38, 0.96), (3.4, 1.38, 0.96), 0.08, m_mid)
    add_pipe("WrenPipeS", (-5.4, -1.38, 0.96), (3.4, -1.38, 0.96), 0.08, m_mid)
    add_box("WrenSpineLine", -5.0, -0.13, 2.8, 0.13, 1.24, 1.36, m_cyan, top_inset=0.015, bevel_w=0.01)

    # 6. Dorsal Docking Hatch, Compact Sensor Dish & Bubble Bridge Canopy!
    add_octagonal_docking_ring("WrenHatch", (-0.8, 0.0, 1.28), 0.96, 0.34, mats, accent_dot=True)
    add_sensor_dish("WrenDish", (-3.8, 1.8, 1.06), 0.56, mats)
    add_framed_canopy("WrenCockpit", x_back=3.8, x_front=6.5, y_center=0.0, w_back=0.86, w_front=0.56, z_base=0.92, mats=mats)

    # 7. Aft Armored Engine Shroud & Twin Main Ion Thrusters
    add_ribbed_armor("WrenAftRibs", -6.8, -5.6, -2.0, 2.0, 3, 0.72, 1.18, m_mid, vertical=True)
    add_thruster_assembly("WrenThrP", (-7.4, 1.35, 0.28), 0.72, mats)
    add_thruster_assembly("WrenThrS", (-7.4, -1.35, 0.28), 0.72, mats)

    add_nav_beacons("Wren", (7.6, 1.85), (7.6, -1.85), 0.98, mats)
    return (w + 3.0, h + 2.2)


# ==============================================================================
# SHIP 2: SC DART-9 (`sc_dart_viper`, 22x12) — Sleek Swept-Wing Recon Corvette!
# Inspired by BC-304 prow + swept recon corvettes + clean panel micro-greebling.
# ==============================================================================
def build_dart_viper(mats: dict) -> tuple[float, float]:
    w, h = 22.0, 12.0
    m_pri, m_alt, m_mid, m_sec, m_dark, m_cyan = (
        mats["pri"], mats["pri_alt"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]
    )

    sub_half = [
        (-10.0, 2.2), (-8.4, 3.2), (-5.8, 5.5), (-1.8, 5.5),
        (1.8, 3.0), (7.2, 2.3), (11.4, 1.35), (11.4, 0.0),
    ]
    add_sym_poly("DartSub", sub_half, -0.34, 0.32, m_dark, top_inset=0.08, bevel_w=0.05)

    mid_half = [
        (-9.6, 2.0), (-8.0, 2.95), (-5.4, 5.15), (-2.0, 5.15),
        (1.6, 2.75), (6.8, 2.10), (10.7, 1.25), (10.7, 0.0),
    ]
    add_sym_poly("DartMid", mid_half, 0.0, 0.70, m_sec, top_inset=0.18, bevel_w=0.08)

    # Swept Delta Wings with multi-panel armor inlays, cooling louvers & forward recon lances
    wing_port = [(-7.8, 1.70), (-5.2, 4.88), (-2.2, 4.88), (1.2, 2.55), (1.2, 1.50), (-7.2, 1.50)]
    add_poly_slab("DartWingPort", wing_port, 0.54, 1.02, m_pri, top_inset=0.14, bevel_w=0.06)
    add_poly_slab("DartWingStbd", mirror_pts_y(wing_port), 0.54, 1.02, m_pri, top_inset=0.14, bevel_w=0.06)

    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        # Sub-panel mechanical wing bay + cooling fins
        wpanel = [(-6.4, sign * 2.0), (-4.8, sign * 3.85), (-2.4, sign * 3.85), (-0.4, sign * 2.1)]
        add_poly_slab(f"DartWSub{nm}", wpanel, 0.94, 1.08, m_alt, top_inset=0.06, bevel_w=0.03)
        add_louvers(f"DartVent{nm}", -5.2, sign * 2.75, 1.00, 5, 0.62, 0.28, 0.72, m_dark)
        add_pipe(f"DartWPipe{nm}", (-6.6, sign * 1.85, 0.96), (-0.2, sign * 1.85, 0.96), 0.075, m_mid)
        # Sleek restrained wingtip stripe
        w_st = [(-4.8, sign * 4.35), (-2.4, sign * 4.35), (-1.9, sign * 3.98), (-5.0, sign * 3.98)]
        add_poly_slab(f"DartWingSt{nm}", w_st, 0.96, 1.08, m_cyan, top_inset=0.015, bevel_w=0.015)
        # Wingtip forward recon sensor lance
        add_cylinder_part(f"DartLance{nm}", (0.2, sign * 4.65, 0.60), 0.14, 0.05, 4.2, (0.0, math.radians(90.0), 0.0), m_dark, 10)
        add_cylinder_part(f"DartLanceTip{nm}", (2.1, sign * 4.65, 0.60), 0.08, 0.04, 0.5, (0.0, math.radians(90.0), 0.0), m_mid, 10)
        # Swept stabilizer tail winglets
        fin = [(-9.8, sign * 2.65), (-7.8, sign * 2.85), (-6.6, sign * 1.55), (-9.0, sign * 1.45)]
        add_poly_slab(f"DartFin{nm}", fin, 0.86, 1.28, m_sec, top_inset=0.08, bevel_w=0.04)

    # Forward stepped armored prow & needle sensor mandibles (Abydos/Daedalus prow inspiration!)
    prong_port = [(4.2, 1.02), (11.2, 0.72), (11.6, 1.05), (10.2, 1.62), (4.8, 2.15)]
    add_poly_slab("DartProngPort", prong_port, 0.44, 0.98, m_pri, top_inset=0.10, bevel_w=0.05)
    add_poly_slab("DartProngStbd", mirror_pts_y(prong_port), 0.44, 0.98, m_pri, top_inset=0.10, bevel_w=0.05)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        add_ribbed_armor(f"DartProwRib{nm}", 5.4, 9.4, sign * 1.35 - 0.18, sign * 1.35 + 0.18, 5, 0.92, 1.06, m_mid, vertical=True)
        ps = [(6.4, sign * 1.08), (9.6, sign * 0.90), (9.5, sign * 1.12), (6.3, sign * 1.32)]
        add_poly_slab(f"DartProngGlow{nm}", ps, 0.94, 1.04, m_cyan, top_inset=0.015, bevel_w=0.015)

    # Segmented Central Fuselage Spine with interlocking armor plates
    add_panel_grid("DartSpineAft", -8.4, -1.32, -2.4, 1.32, 3, 2, 0.74, 1.26, [m_pri, m_alt], gap=0.10, bevel_w=0.04)
    add_panel_grid("DartSpineFwd", -2.1, -1.24, 4.9, 1.24, 4, 2, 0.74, 1.24, [m_alt, m_pri], gap=0.10, bevel_w=0.04)
    add_box("DartCenterStripe", -7.4, -0.12, 3.8, 0.12, 1.24, 1.34, m_cyan, top_inset=0.015, bevel_w=0.01)

    add_octagonal_docking_ring("DartReconDock", (-5.0, 0.0, 1.26), 1.08, 0.36, mats, accent_dot=True)
    add_turret_pod("DartDefensePod", (1.2, 0.0, 1.22), 0.68, mats)
    add_sensor_dish("DartSideDish", (-2.6, -2.5, 1.02), 0.62, mats)
    add_framed_canopy("DartCockpit", x_back=5.0, x_front=8.9, y_center=0.0, w_back=0.82, w_front=0.46, z_base=0.92, mats=mats)

    add_thruster_assembly("DartThrPort", (-9.8, 1.72, 0.28), 0.64, mats)
    add_thruster_assembly("DartThrCenter", (-10.2, 0.0, 0.32), 0.78, mats)
    add_thruster_assembly("DartThrStbd", (-9.8, -1.72, 0.28), 0.64, mats)

    add_nav_beacons("Dart", (-2.6, 4.78), (-2.6, -4.78), 1.02, mats)
    return (w + 3.2, h + 2.2)


# ==============================================================================
# SHIP 3: MV KESTREL-7 (`mv_kestrel_7`, 24x14) — Iconic ASYMMETRICAL Freighter!
# Directly inspired by YT-series / YT-2400 deckplans & locked Style D asymmetric
# ship: cantilevered starboard cockpit wing, heavy port outrigger engine nacelle,
# staggered forward twin cargo mandibles, and octagonal dorsal turret/docking ring!
# Note: In Blender top-down (+X=Bow, +Y=Port/Top in image, -Y=Starboard/Bottom?
# Wait: Blender Ortho Cam looking down -Z has +Y UP on screen = Top/North = Port
# in Godot where -Y is Up! So Blender +Y == Godot -Y (North/Port), Blender -Y ==
# Godot +Y (South/Starboard)! Let's keep that exact mapping crisp!)
# ==============================================================================
def build_kestrel_7(mats: dict) -> tuple[float, float]:
    w, h = 24.0, 14.0
    m_pri, m_alt, m_mid, m_sec, m_dark, m_cyan = (
        mats["pri"], mats["pri_alt"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]
    )

    # 1. Asymmetrical Industrial Freighter Sub-Chassis (Matches interior 1:1!)
    # +Y = North/Port (heavy outrigger engine boom + main cargo hold + port mandible)
    # -Y = South/Starboard (cantilevered offset cockpit wing + lounge + airlock)
    sub_pts = [
        # Stern -> Port (North, +Y) heavy nacelle & hull belly -> Bow mandibles
        (-11.2, 1.8), (-10.8, 5.4), (-3.8, 5.4), (-2.2, 6.0), (4.6, 6.0),
        (7.2, 4.4), (11.6, 3.2), (12.0, 1.5), (7.6, 1.2), (7.6, -0.6),
        (11.4, -0.8), (11.8, -2.5), (8.4, -3.5),
        # Starboard (South, -Y) cantilevered offset cockpit wing!
        (9.2, -5.6), (6.4, -6.2), (2.2, -5.8), (-0.8, -4.9),
        (-6.2, -4.9), (-9.8, -4.1), (-11.0, -2.2),
    ]
    add_poly_slab("KesSub", sub_pts, -0.38, 0.36, m_dark, top_inset=0.08, bevel_w=0.05)

    # 2. Steel-Navy Structural Armor Hull
    mid_pts = [
        (-10.8, 1.6), (-10.4, 5.05), (-3.8, 5.05), (-2.0, 5.65), (4.4, 5.65),
        (6.8, 4.15), (11.0, 3.0), (11.3, 1.65), (7.2, 1.35), (7.2, -0.55),
        (10.8, -0.95), (11.1, -2.35), (7.8, -3.25),
        (8.6, -5.25), (6.2, -5.85), (2.2, -5.45), (-0.6, -4.55),
        (-6.0, -4.55), (-9.4, -3.8), (-10.6, -2.0),
    ]
    add_poly_slab("KesMid", mid_pts, 0.0, 0.76, m_sec, top_inset=0.18, bevel_w=0.09)

    # 3. Heavy Port (+Y) Outrigger Engine Nacelle & Exposed Cooling Conduits (Style D / Nostromo!)
    port_nacelle = [(-10.4, 2.55), (-10.4, 4.85), (-3.4, 4.85), (-2.6, 3.45), (-2.6, 2.55)]
    add_poly_slab("KesPortNacelle", port_nacelle, 0.62, 1.30, m_pri, top_inset=0.14, bevel_w=0.06)
    add_ribbed_armor("KesPortRibs", -9.8, -3.8, 2.95, 4.45, 7, 1.24, 1.38, m_mid, vertical=True)
    add_pipe("KesPortPipeA", (-9.8, 2.72, 1.20), (-2.8, 2.72, 1.20), 0.11, m_alt)
    add_pipe("KesPortPipeB", (-9.6, 4.65, 1.12), (-3.6, 4.65, 1.12), 0.09, m_mid)
    # Port outrigger forward intake scoop
    add_box("KesPortIntake", -3.2, 2.95, -2.2, 4.35, 0.72, 1.16, m_dark, top_inset=0.04, bevel_w=0.03)

    # 4. Port-Mid Cargo Bay Armored Sponson (Segmented titanium deck plates!)
    add_panel_grid("KesPortCargo", -2.0, 1.85, 5.2, 5.25, 3, 2, 0.60, 1.16, [m_pri, m_alt], gap=0.10, bevel_w=0.04)
    add_louvers("KesPortVents", 0.2, 4.78, 1.12, 4, 0.92, 0.45, 0.44, m_dark)

    # 5. Staggered Twin Forward Freighter Mandibles (with Recessed Loading Notch!)
    # Upper/Port longer cargo mandible
    mand_p = [(5.0, 1.48), (11.3, 1.65), (11.7, 2.35), (10.9, 3.05), (6.8, 4.05), (4.8, 3.65)]
    add_poly_slab("KesMandPort", mand_p, 0.46, 1.10, m_pri, top_inset=0.14, bevel_w=0.06)
    # Lower/Starboard stubbier armored mandible
    mand_s = [(5.0, -0.68), (10.8, -0.95), (11.2, -1.65), (10.5, -2.35), (6.6, -2.95), (4.8, -2.45)]
    add_poly_slab("KesMandStbd", mand_s, 0.46, 1.08, m_pri, top_inset=0.14, bevel_w=0.06)
    # Recessed dark loading bay notch plates between mandibles
    add_panel_grid("KesNotchBay", 5.2, -0.50, 7.2, 1.32, 2, 2, 0.48, 0.78, [m_mid, m_dark], gap=0.08, bevel_w=0.02)
    # Restrained squadron stripes on mandibles (recolorable via shader!)
    add_poly_slab("KesStripeP", [(6.2, 2.05), (9.4, 2.05), (9.2, 2.48), (6.0, 2.55)], 1.04, 1.16, m_cyan, top_inset=0.015, bevel_w=0.015)
    add_poly_slab("KesStripeS", [(6.2, -1.35), (9.1, -1.45), (8.9, -1.85), (6.0, -1.82)], 1.02, 1.14, m_cyan, top_inset=0.015, bevel_w=0.015)

    # 6. ICONIC OFFSET STARBOARD (-Y) CANTILEVERED COCKPIT WING + DIAGONAL ACCESS CORRIDOR!
    cockpit_wing = [(1.8, -2.65), (5.8, -3.20), (8.6, -3.65), (9.0, -4.85), (6.2, -5.55), (2.2, -5.15), (0.6, -3.65)]
    add_poly_slab("KesCockpitPod", cockpit_wing, 0.56, 1.18, m_pri, top_inset=0.14, bevel_w=0.06)
    # Diagonal armored access neck linking central core to offset cockpit pod!
    add_poly_slab("KesCockpitNeck", [(-0.4, -1.35), (3.4, -2.75), (2.6, -4.15), (-1.2, -2.75)], 0.76, 1.24, m_alt, top_inset=0.08, bevel_w=0.04)
    add_framed_canopy("KesOffsetBridge", x_back=5.0, x_front=8.2, y_center=-4.45, w_back=0.88, w_front=0.62, z_base=1.08, mats=mats)
    # Crisp starboard wing livery stripe
    add_poly_slab("KesWingStripe", [(2.2, -4.75), (4.6, -5.05), (4.8, -4.60), (2.4, -4.35)], 1.12, 1.23, m_cyan, top_inset=0.015, bevel_w=0.015)

    # 7. Aft-Starboard Lounge & Airlock Hull Sector (segmented armor plates)
    add_panel_grid("KesStbdHull", -9.0, -4.25, -0.8, -1.65, 3, 2, 0.58, 1.10, [m_alt, m_pri], gap=0.10, bevel_w=0.04)
    add_louvers("KesStbdVent", -7.8, -3.65, 1.06, 4, 0.85, 0.42, 0.52, m_dark)

    # 8. Sculpted Central Core Spine (with Octagonal Dorsal Docking/Turret Well & Recon Dish!)
    add_panel_grid("KesCoreAft", -9.2, -1.55, -2.4, 2.25, 3, 2, 0.74, 1.34, [m_pri, m_alt], gap=0.11, bevel_w=0.05)
    add_panel_grid("KesCoreFwd", -2.1, -1.55, 4.9, 1.65, 3, 2, 0.74, 1.36, [m_alt, m_pri], gap=0.11, bevel_w=0.05)
    add_box("KesSpineStripe", -8.4, 0.12, -3.2, 0.44, 1.30, 1.42, m_cyan, top_inset=0.015, bevel_w=0.015)

    # Central Octagonal Docking Ring + Quad/Twin Dorsal Defense Turret + Port Sensor Dish!
    add_octagonal_docking_ring("KesCenterRing", (1.2, 0.15, 1.36), 1.38, 0.40, mats, accent_dot=True)
    add_turret_pod("KesDorsalTurret", (-5.4, 0.35, 1.34), 0.82, mats)
    add_sensor_dish("KesRadarDish", (3.8, 3.65, 1.16), 0.82, mats)

    # 9. Asymmetrical Multi-Bank Thrusters (Massive Port Outrigger Booster + 3 Stern Sublights!)
    add_thruster_assembly("KesOutriggerMain", (-11.0, 3.70, 0.38), 0.96, mats)
    add_thruster_assembly("KesSubA", (-11.0, 1.05, 0.28), 0.68, mats)
    add_thruster_assembly("KesSubB", (-11.0, -0.85, 0.28), 0.68, mats)
    add_thruster_assembly("KesSubC", (-10.4, -2.85, 0.26), 0.60, mats)

    add_nav_beacons("Kes", (11.1, 2.95), (8.6, -5.20), 1.14, mats)
    return (w + 3.2, h + 2.4)


# ==============================================================================
# SHIP 4: FV ALBATROS-Mk.IV (`fv_albatross_heavy`, 26x16) — Heavy Industrial Tug!
# Inspired by USCSS Nostromo twin side nacelles + Battlestar Galactica twin pods
# on structural pylons + BC-304 Daedalus panel-seam grid & armored forward prow!
# ==============================================================================
def build_albatross_heavy(mats: dict) -> tuple[float, float]:
    w, h = 26.0, 16.0
    m_pri, m_alt, m_mid, m_sec, m_dark, m_cyan = (
        mats["pri"], mats["pri_alt"], mats["mid"], mats["sec"], mats["dark"], mats["cyan"]
    )

    # 1. Heavy Industrial Central Hull + Massive Twin Flanking Nacelles linked by Structural Pylons
    core_half = [
        (-11.4, 3.2), (-9.6, 3.8), (6.2, 3.8), (9.4, 3.1),
        (12.8, 2.3), (12.8, 0.0),
    ]
    add_sym_poly("AlbCoreSub", core_half, -0.40, 0.42, m_dark, top_inset=0.08, bevel_w=0.05)
    add_sym_poly("AlbCoreMid", [
        (-11.0, 2.95), (-9.4, 3.55), (6.0, 3.55), (9.0, 2.85),
        (12.2, 2.15), (12.2, 0.0),
    ], 0.0, 0.86, m_sec, top_inset=0.18, bevel_w=0.09)

    # 2. MASSIVE TWIN FLANKING ENGINE / FLIGHT NACELLES (Nostromo x Galactica Pods!)
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        # Structural cross-truss pylons linking main core to side nacelle
        for px in (-8.2, -3.2, 2.2, 6.2):
            add_box(f"AlbPylon_{nm}_{px}", px - 0.85, sign * 3.1, px + 0.85, sign * 4.5, 0.05, 0.84, m_dark, top_inset=0.04, bevel_w=0.03)
            add_pipe(f"AlbPylonPipe_{nm}_{px}", (px, sign * 3.0, 0.88), (px, sign * 4.6, 0.88), 0.11, m_mid)

        # Heavy chamfered outer nacelle pod
        nac_pts = [
            (-12.2, sign * 4.15), (-12.2, sign * 6.85), (-10.6, sign * 7.25),
            (6.8, sign * 7.25), (8.6, sign * 6.35), (8.6, sign * 4.45),
            (7.0, sign * 4.05), (-11.2, sign * 4.05),
        ]
        add_poly_slab(f"AlbNacelleSub{nm}", nac_pts, -0.34, 0.62, m_sec, top_inset=0.14, bevel_w=0.08)

        # Layered segmented titanium armor plates & Galactica ribs along each nacelle!
        y_lo = min(sign * 4.35, sign * 6.95)
        y_hi = max(sign * 4.35, sign * 6.95)
        add_panel_grid(f"AlbNacAft{nm}", -11.4, y_lo, -5.2, y_hi, 3, 2, 0.56, 1.24, [m_pri, m_alt], gap=0.11, bevel_w=0.04)
        add_panel_grid(f"AlbNacFwd{nm}", -4.8, y_lo, 6.4, y_hi, 4, 2, 0.56, 1.22, [m_alt, m_pri], gap=0.11, bevel_w=0.04)

        # Heavy industrial radiator ribs on aft nacelle + forward vectoring intake shroud (Nostromo!)
        add_ribbed_armor(f"AlbNacRibs{nm}", -11.0, -5.6, y_lo + 0.25, y_hi - 0.25, 6, 1.20, 1.38, m_mid, vertical=True)
        add_box(f"AlbIntakeCowl{nm}", 6.4, y_lo + 0.15, 8.2, y_hi - 0.15, 0.54, 1.26, m_sec, top_inset=0.08, bevel_w=0.04)
        add_louvers(f"AlbIntakeGrille{nm}", 6.9, sign * 5.65, 1.22, 3, 0.36, 0.18, 1.75, m_dark)

        # Restrained nacelle livery band + dorsal wing defense turret
        st_y0 = sign * 5.65 - 0.22
        st_y1 = sign * 5.65 + 0.22
        add_box(f"AlbNacStripe{nm}", -4.2, st_y0, 5.2, st_y1, 1.18, 1.30, m_cyan, top_inset=0.015, bevel_w=0.015)
        add_turret_pod(f"AlbNacTurret{nm}", (2.4, sign * 5.65, 1.24), 0.72, mats)

        # Twin massive heavy thruster bells per nacelle!
        add_thruster_assembly(f"AlbNacThrA{nm}", (-12.8, sign * 6.15, 0.36), 0.84, mats)
        add_thruster_assembly(f"AlbNacThrB{nm}", (-12.8, sign * 4.80, 0.36), 0.74, mats)

    # 3. Heavy Central Cargo Hall & Segmented Interlocking Deck Plating (Daedalus / Nostromo!)
    add_panel_grid("AlbMainAft", -10.2, -3.1, -3.6, 3.1, 3, 3, 0.76, 1.40, [m_pri, m_alt], gap=0.12, bevel_w=0.05)
    add_panel_grid("AlbMainMid", -3.2, -3.1, 4.4, 3.1, 3, 3, 0.76, 1.44, [m_alt, m_pri], gap=0.12, bevel_w=0.05)
    add_panel_grid("AlbMainFwd", 4.8, -2.55, 9.8, 2.55, 3, 2, 0.76, 1.36, [m_pri, m_alt], gap=0.11, bevel_w=0.05)

    # Exposed armored spine conduits running bow-to-stern
    for sy in (-1.45, 1.45):
        add_pipe(f"AlbSpinePipe_{sy}", (-9.8, sy, 1.42), (7.6, sy, 1.42), 0.10, m_mid)
    add_box("AlbSpineCyan", -9.2, -0.18, 7.2, 0.18, 1.42, 1.54, m_cyan, top_inset=0.015, bevel_w=0.015)

    # 4. Twin Heavy Blunt Industrial Towing-Bumper Bow Prongs
    for sign, nm in ((1.0, "Port"), (-1.0, "Stbd")):
        prong = [(8.6, sign * 1.15), (13.0, sign * 1.05), (13.4, sign * 1.78), (12.4, sign * 2.48), (9.2, sign * 2.85), (8.4, sign * 2.15)]
        add_poly_slab(f"AlbProng{nm}", prong, 0.52, 1.18, m_pri, top_inset=0.14, bevel_w=0.06)
        add_ribbed_armor(f"AlbProngRib{nm}", 9.6, 12.2, min(sign * 1.35, sign * 2.15), max(sign * 1.35, sign * 2.15), 4, 1.12, 1.24, m_mid, vertical=True)

    # 5. Hero Centerpiece: Colossal Nostromo Octagonal Dorsal Docking Ring + Aft Heavy Turret + Wide Bridge!
    add_octagonal_docking_ring("AlbHeroDock", (0.6, 0.0, 1.46), 1.62, 0.44, mats, accent_dot=True)
    add_turret_pod("AlbTurretAft", (-6.8, 0.0, 1.42), 1.00, mats)
    add_sensor_dish("AlbDish", (-3.8, 2.2, 1.44), 0.78, mats)
    add_framed_canopy("AlbBridge", x_back=8.2, x_front=11.6, y_center=0.0, w_back=1.42, w_front=0.96, z_base=1.18, mats=mats)

    # Core twin stern thrusters (6 huge thrusters total!)
    add_thruster_assembly("AlbCoreThrP", (-11.6, 1.35, 0.34), 0.78, mats)
    add_thruster_assembly("AlbCoreThrS", (-11.6, -1.35, 0.34), 0.78, mats)

    add_nav_beacons("Alb", (8.2, 6.45), (8.2, -6.45), 1.26, mats)
    return (w + 3.4, h + 2.4)


def setup_camera_and_lighting(ortho_w: float, ortho_h: float) -> bpy.types.Object:
    cam_data = bpy.data.cameras.new("TopDownOrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(ortho_w, ortho_h)
    cam_obj = bpy.data.objects.new("TopDownOrthoCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 26.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    bpy.context.scene.camera = cam_obj

    # Crisp 3-point cel/studio lighting to sculpt every 45-deg bevel, rib & conduit pipe!
    sun_d = bpy.data.lights.new("KeySun", type="SUN")
    sun_d.energy = 2.45
    sun_d.color = (1.0, 0.98, 0.96)
    sun_obj = bpy.data.objects.new("KeySun", sun_d)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = (math.radians(36.0), math.radians(-30.0), math.radians(-22.0))

    rim_d = bpy.data.lights.new("CoolFill", type="SUN")
    rim_d.energy = 0.85
    rim_d.color = (0.52, 0.80, 1.0)
    rim_obj = bpy.data.objects.new("CoolFill", rim_d)
    bpy.context.collection.objects.link(rim_obj)
    rim_obj.rotation_euler = (math.radians(-42.0), math.radians(34.0), 0.0)

    world = bpy.data.worlds.new("ShipStudio")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.20, 0.28, 0.42, 1.0)
        bg.inputs["Strength"].default_value = 0.48
    bpy.context.scene.world = world
    return cam_obj


def configure_render(res_x: int, res_y: int, use_freestyle: bool = True) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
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
        fs.crease_angle = math.radians(30.0)
        ls = fs.linesets[0] if fs.linesets else fs.linesets.new("NeoAnimeInk")
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("NeoAnimeStyle")
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        ls.select_external_contour = True
        ls.linestyle.color = (0.043, 0.071, 0.125)  # #0B1220 Clean Neo-Anime Ink
        ls.linestyle.thickness = 2.0


def render_ship(ship_id: str, builder_fn) -> None:
    clear_scene()
    mats = {
        "pri": make_mat("HullTitaniumWhite", (0.64, 0.72, 0.81, 1.0), metallic=0.24, roughness=0.32),
        "pri_alt": make_mat("HullTitaniumCool", (0.48, 0.57, 0.68, 1.0), metallic=0.28, roughness=0.36),
        "mid": make_mat("HullMidSteel", (0.27, 0.36, 0.48, 1.0), metallic=0.34, roughness=0.38),
        "sec": make_mat("HullSteelNavy", (0.11, 0.19, 0.34, 1.0), metallic=0.34, roughness=0.40),
        "dark": make_mat("HullDarkMechanical", (0.045, 0.082, 0.150, 1.0), metallic=0.40, roughness=0.45),
        "cyan": make_mat("HullCyanAccent", (0.04, 0.82, 1.0, 1.0), metallic=0.10, roughness=0.18, emit_strength=1.15),
        "glass": make_mat("HullCanopyGlass", (0.06, 0.84, 1.0, 1.0), metallic=0.16, roughness=0.08, emit_strength=1.35),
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

    diff_path = OUT_SPRITES / f"{ship_id}_hull.png"
    bpy.context.scene.render.filepath = str(diff_path)
    bpy.ops.render.render(write_still=True)

    norm_mat = make_normal_override_mat()
    bpy.context.scene.view_layers[0].material_override = norm_mat
    configure_render(res_x, res_y, use_freestyle=False)
    bpy.context.scene.cycles.samples = 8
    norm_path = OUT_SPRITES / f"{ship_id}_hull_normal.png"
    bpy.context.scene.render.filepath = str(norm_path)
    bpy.ops.render.render(write_still=True)
    print(f"[Blender 5.3] Rendered {ship_id}: diffuse={diff_path.name}, normal={norm_path.name} ({res_x}x{res_y})")


def main() -> None:
    render_ship("sc_wren_1", build_wren_1)
    render_ship("sc_dart_viper", build_dart_viper)
    render_ship("mv_kestrel_7", build_kestrel_7)
    render_ship("fv_albatross_heavy", build_albatross_heavy)
    print("ALL 4 REDESIGNED BLENDER 5.3 SPACECRAFT + NORMAL MAPS RENDERED.")


if __name__ == "__main__":
    main()
