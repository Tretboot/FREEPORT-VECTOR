"""FREEPORT VECTOR v0.2.0 — Distinct Station Megastructures, New Playable Ships, NPC Fleet & Transporter Pad (Blender 5.3).

Renders high-craft 3D-to-2D albedo + Godot-compatible 3D Tangent-Space Normal Maps (`_normal.png`):
  1. Distinct Station Megastructures (`assets/sprites/sector/`):
     - `station_argus_foundry` — Valkyr-Gürtel Heavy Hexagonal Ore Refinery & Molten Smelter Dock (1536x1536)
     - `station_nyx_spire`     — Nyx-Nebel Asymmetrical Cyberpunk Smuggler Spire & Neon Bio-Domes (1536x1536)
     - `station_aegis_citadel` — Solis-Zentrum Ivory-Gold & Emerald-Cyan Core-World Star-Citadel (1536x1536)
  2. New Playable Ships (`assets/sprites/ships/`):
     - `sv_vanguard_gunship_hull` — SV Korsar-Mk.II (22x14 Tactical Diamond Boarding Corvette w/ Transporter Dome)
     - `mv_leviathan_hauler_hull` — MV Mastodon-8 (26x14 Industrial Modular Container-Carrier Spine)
  3. New NPC Ships (`assets/sprites/sector/`):
     - `npc_customs_cutter`    — Sleek CPC Customs Interceptor Cutter (with normal map!)
     - `npc_mining_rig`        — Heavy Industrial Ore Excavator Rig (with normal map!)
     - `npc_kobal_raider`  — Asymmetrical Pirate Boarding Raider (with normal map!)
  4. New Interior Module (`assets/sprites/modules/`):
     - `transporter_pad.png`   — Tactical Crew Teleporter Pad (15-deg Zelda-3/4 angle!)

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_v020_expansion.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
SECTOR_DIR = ROOT / "godot_project" / "assets" / "sprites" / "sector"
SHIPS_DIR = ROOT / "godot_project" / "assets" / "sprites" / "ships"
MODS_DIR = ROOT / "godot_project" / "assets" / "sprites" / "modules"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], metallic: float = 0.28, roughness: float = 0.36, emit: float = 0.0):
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
    mat = bpy.data.materials.new(name="Godot2DNormalOverride")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    emit = nt.nodes.new("ShaderNodeEmission")

    def remap(sock, scale: float, bias: float = 0.5):
        m = nt.nodes.new("ShaderNodeMath")
        m.operation = "MULTIPLY_ADD"
        m.inputs[1].default_value = scale
        m.inputs[2].default_value = bias
        nt.links.new(sock, m.inputs[0])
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
            s = max(0.22, (d - inset) / d)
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


def add_sym_poly(name: str, half_top: list[tuple[float, float]], z0: float, z1: float, mat, inset: float = 0.10, bevel: float = 0.05) -> bpy.types.Object:
    pts = list(half_top)
    for x, y in reversed(half_top):
        if abs(y) > 1e-4:
            pts.append((x, -y))
    return add_poly(name, pts, z0, z1, mat, inset=inset, bevel=bevel)


def add_box(name: str, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, mat, inset: float = 0.04, bevel: float = 0.03) -> bpy.types.Object:
    return add_poly(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, mat, inset=inset, bevel=bevel)


def add_rot_box(name: str, cx: float, cy: float, w: float, h: float, ang: float, z0: float, z1: float, mat, inset: float = 0.03, bevel: float = 0.03) -> bpy.types.Object:
    ca, sa = math.cos(ang), math.sin(ang)
    hw, hh = w * 0.5, h * 0.5
    pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]]
    return add_poly(name, pts, z0, z1, mat, inset=inset, bevel=bevel)


def add_cyl(name: str, cx: float, cy: float, r0: float, r1: float, z0: float, z1: float, mat, segs: int = 24, bevel: float = 0.03) -> bpy.types.Object:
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


def mats_palette() -> dict[str, bpy.types.Material]:
    return {
        # Exact hue values matching roof_holo_sweep.gdshader for player hulls!
        "pri": make_mat("HullPri", (0.76, 0.81, 0.86, 1.0), metallic=0.22, roughness=0.38),
        "pri_alt": make_mat("HullPriAlt", (0.64, 0.71, 0.79, 1.0), metallic=0.26, roughness=0.40),
        "mid": make_mat("HullMid", (0.44, 0.53, 0.64, 1.0), metallic=0.34, roughness=0.42),
        "sec": make_mat("HullSec", (0.14, 0.26, 0.46, 1.0), metallic=0.34, roughness=0.36),
        "dark": make_mat("HullDark", (0.09, 0.14, 0.22, 1.0), metallic=0.48, roughness=0.46),
        "obsidian": make_mat("Obsidian", (0.08, 0.09, 0.16, 1.0), metallic=0.46, roughness=0.34),
        "foundry_slate": make_mat("FoundrySlate", (0.18, 0.21, 0.28, 1.0), metallic=0.52, roughness=0.44),
        "ivory": make_mat("IvoryArmor", (0.80, 0.84, 0.88, 1.0), metallic=0.20, roughness=0.30),
        "gold": make_mat("GoldTrim", (0.86, 0.66, 0.22, 1.0), metallic=0.62, roughness=0.26),
        "crimson": make_mat("CrimsonArmor", (0.72, 0.14, 0.22, 1.0), metallic=0.30, roughness=0.36),
        "cyan": make_mat("CyanGlow", (0.13, 0.88, 1.0, 1.0), metallic=0.05, roughness=0.16, emit=1.55),
        "amber": make_mat("AmberGlow", (0.98, 0.62, 0.14, 1.0), metallic=0.05, roughness=0.18, emit=1.65),
        "molten": make_mat("MoltenForge", (1.0, 0.42, 0.08, 1.0), metallic=0.02, roughness=0.20, emit=2.1),
        "magenta": make_mat("MagentaGlow", (0.98, 0.22, 0.56, 1.0), metallic=0.05, roughness=0.16, emit=1.7),
        "violet": make_mat("VioletGlow", (0.64, 0.28, 0.98, 1.0), metallic=0.05, roughness=0.16, emit=1.55),
        "emerald": make_mat("EmeraldGlow", (0.20, 0.92, 0.62, 1.0), metallic=0.05, roughness=0.16, emit=1.55),
        "glass": make_mat("GlassCanopy", (0.14, 0.58, 0.80, 1.0), metallic=0.15, roughness=0.14, emit=0.50),
    }


def setup_rig(ortho_scale: float, res_x: int, res_y: int, tilt_deg: float = 0.0, exposure: float = -0.18) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 90
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = exposure
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 24
        if hasattr(scene.eevee, "use_gtao"):
            scene.eevee.use_gtao = True

    cam_d = bpy.data.cameras.new("OrthoCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = ortho_scale
    cam_d.clip_start = 0.1
    cam_d.clip_end = 100.0
    cam_o = bpy.data.objects.new("OrthoCam", cam_d)
    bpy.context.collection.objects.link(cam_o)
    tilt = math.radians(tilt_deg)
    cam_o.location = (0.0, -math.sin(tilt) * 26.0, math.cos(tilt) * 26.0)
    cam_o.rotation_euler = (tilt, 0.0, 0.0)
    scene.camera = cam_o

    world = bpy.data.worlds.new("CleanSpace")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.28, 0.38, 0.52, 1.0)
        bg.inputs["Strength"].default_value = 0.76
    scene.world = world

    def sun(nm: str, en: float, col: tuple[float, float, float], rot: tuple[float, float, float]):
        ld = bpy.data.lights.new(nm, type="SUN")
        ld.energy = en
        ld.color = col
        lo = bpy.data.objects.new(nm, ld)
        bpy.context.collection.objects.link(lo)
        lo.rotation_euler = tuple(math.radians(a) for a in rot)

    sun("KeySun", 1.95, (0.98, 0.99, 1.0), (26.0, -22.0, -34.0))
    sun("FillSun", 0.72, (0.64, 0.80, 1.0), (-20.0, 26.0, 130.0))
    sun("RimSun", 0.45, (0.88, 0.96, 1.0), (42.0, 0.0, 180.0))


def render_pair(out_dir: Path, stem: str, ortho_scale: float, res_x: int, res_y: int, with_normal: bool = True, tilt_deg: float = 0.0) -> None:
    setup_rig(ortho_scale, res_x, res_y, tilt_deg=tilt_deg)
    out_dir.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.filepath = str(out_dir / f"{stem}.png")
    bpy.ops.render.render(write_still=True)

    if with_normal:
        nmat = make_normal_override_mat()
        for obj in list(bpy.data.objects):
            if obj.type == "MESH":
                obj.data.materials.clear()
                obj.data.materials.append(nmat)
        scene.view_settings.exposure = 0.0
        if scene.world and scene.world.use_nodes:
            bg = scene.world.node_tree.nodes.get("Background")
            if bg:
                bg.inputs["Strength"].default_value = 0.0
        scene.render.filepath = str(out_dir / f"{stem}_normal.png")
        bpy.ops.render.render(write_still=True)


# =========================================================================
# 1. STATION: ARGUS-9 FOUNDRY (Valkyr-Gürtel Heavy Hexagonal Ore Refinery!)
# =========================================================================
def build_argus_foundry() -> None:
    clear_scene()
    m = mats_palette()

    # Heavy Hexagonal Forged Steel Ring (6 chunky faceted ore-processing bastions)
    hex_pts = [(8.4 * math.cos(math.radians(i * 60 + 30)), 8.4 * math.sin(math.radians(i * 60 + 30))) for i in range(6)]
    add_poly("HexBase", hex_pts, 0.0, 0.75, m["dark"], inset=0.2, bevel=0.06)

    for i in range(6):
        ang = math.radians(i * 60 + 30)
        ang_next = math.radians((i + 1) * 60 + 30)
        mx = 6.9 * (math.cos(ang) + math.cos(ang_next)) * 0.5
        my = 6.9 * (math.sin(ang) + math.sin(ang_next)) * 0.5
        edge_ang = math.atan2(math.sin(ang_next) - math.sin(ang), math.cos(ang_next) - math.cos(ang))
        # Armored smelter wing bridge along each hex edge
        add_rot_box(f"EdgeArm_{i}", mx, my, 7.2, 2.35, edge_ang, 0.55, 1.45, m["foundry_slate"])
        add_rot_box(f"EdgeCap_{i}", mx, my, 6.2, 1.50, edge_ang, 1.38, 1.72, m["mid"])
        add_rot_box(f"EdgeAmber_{i}", mx, my, 5.4, 0.30, edge_ang, 1.68, 1.82, m["amber"], inset=0.0, bevel=0.01)

        # Massive Corner Blast-Furnace Crucible Towers!
        vx, vy = 7.6 * math.cos(ang), 7.6 * math.sin(ang)
        add_cyl(f"TowerBase_{i}", vx, vy, 2.1, 1.9, 0.4, 1.85, m["dark"], segs=8)
        add_cyl(f"TowerCap_{i}", vx, vy, 1.55, 1.35, 1.8, 2.25, m["foundry_slate"], segs=8)
        add_cyl(f"Crucible_{i}", vx, vy, 0.85, 0.75, 2.18, 2.42, m["molten"], segs=12, bevel=0.02)
        # External Radiator / Ore-Crane Boom jutting outward
        bx, by = 9.8 * math.cos(ang), 9.8 * math.sin(ang)
        add_rot_box(f"CraneBoom_{i}", bx, by, 2.6, 0.65, ang, 0.6, 1.25, m["gold"])
        add_rot_box(f"CraneTip_{i}", 10.9 * math.cos(ang), 10.9 * math.sin(ang), 0.7, 1.45, ang, 0.7, 1.4, m["dark"])

    # 3 Heavy Industrial Spokes linking Hex Towers to Central Molten Smelter Core
    for i in range(3):
        ang = math.radians(i * 120 + 30)
        add_rot_box(f"SmelterSpoke_{i}", 0.0, 0.0, 14.2, 1.75, ang, 0.5, 1.55, m["foundry_slate"])
        add_rot_box(f"SmelterRail_{i}", 0.0, 0.0, 13.0, 0.42, ang, 1.50, 1.72, m["gold"])

    # Central Colossal Blast Furnace Core
    add_cyl("FurnaceCore", 0.0, 0.0, 3.6, 3.2, 0.2, 1.85, m["dark"], segs=12)
    add_cyl("FurnaceRing", 0.0, 0.0, 2.9, 2.6, 1.75, 2.35, m["foundry_slate"], segs=12)
    add_cyl("FurnaceGold", 0.0, 0.0, 2.2, 2.0, 2.30, 2.55, m["gold"], segs=12)
    add_cyl("FurnaceLava", 0.0, 0.0, 1.45, 1.25, 2.45, 2.75, m["molten"], segs=16, bevel=0.02)

    # Massive Southern Industrial Freighter Docking Pier (Blender -Y == Godot +Y South!)
    add_box("DockBase", -1.8, -10.8, 1.8, -7.2, 0.4, 1.65, m["dark"])
    add_box("DockDeck", -1.25, -10.5, 1.25, -7.4, 1.58, 1.92, m["foundry_slate"])
    for sx in (-1.0, 1.0):
        add_box(f"DockClamp_{int(sx)}", sx * 1.45 - 0.35, -11.0, sx * 1.45 + 0.35, -8.2, 0.6, 1.75, m["gold"])
        add_box(f"DockStrip_{int(sx)}", sx * 1.45 - 0.12, -10.8, sx * 1.45 + 0.12, -8.6, 1.72, 1.88, m["amber"], inset=0.0, bevel=0.01)
    add_cyl("DockCollar", 0.0, -10.45, 0.85, 0.78, 0.8, 2.05, m["mid"], segs=12)
    add_cyl("DockGlow", 0.0, -10.45, 0.56, 0.52, 1.98, 2.14, m["amber"], segs=12, bevel=0.01)

    render_pair(SECTOR_DIR, "station_argus_foundry", ortho_scale=24.0, res_x=1536, res_y=1536)


# =========================================================================
# 2. STATION: NYX BLACK-MARKET SPIRE (Asymmetrical Neon Smuggler Outpost!)
# =========================================================================
def build_nyx_spire() -> None:
    clear_scene()
    m = mats_palette()

    # Jagged Asymmetrical Obsidian Asteroid-Merged Smuggler Hull
    base_pts = [
        (-9.2, -1.8), (-6.4, -5.6), (-1.2, -6.4), (3.8, -7.2), (8.6, -3.4),
        (9.6, 2.2), (5.2, 7.6), (-0.8, 6.2), (-6.8, 7.8), (-9.8, 3.0),
    ]
    add_poly("NyxBase", base_pts, 0.0, 0.85, m["obsidian"], inset=0.25, bevel=0.06)
    add_poly("NyxMid", [(x * 0.82, y * 0.82) for x, y in base_pts], 0.78, 1.50, m["dark"], inset=0.18, bevel=0.05)

    # 3 Asymmetrical Glowing Neon Bio-/Club-Domes + Crooked Smuggler Docking Fingers!
    domes = [(-3.4, 2.2, 2.35, m["magenta"]), (3.8, 1.6, 1.95, m["cyan"]), (1.2, -2.8, 2.15, m["violet"])]
    for idx, (dx, dy, r, gmat) in enumerate(domes):
        add_cyl(f"DomeBase_{idx}", dx, dy, r * 1.12, r * 1.0, 1.35, 2.05, m["sec"], segs=18)
        add_cyl(f"DomeRim_{idx}", dx, dy, r * 0.96, r * 0.92, 2.00, 2.20, gmat, segs=18, bevel=0.01)
        add_cyl(f"DomeGlass_{idx}", dx, dy, r * 0.84, r * 0.52, 2.12, 2.75, m["glass"], segs=18)

    # Crooked jagged market piers radiating asymmetrically with bright magenta/cyan neon strips
    for idx, (ang_d, dist, w_len, col_m) in enumerate([
        (25, 7.4, 5.2, m["magenta"]), (145, 7.8, 5.6, m["cyan"]),
        (215, 7.2, 4.8, m["violet"]), (330, 7.5, 5.4, m["magenta"]),
    ]):
        ang = math.radians(ang_d)
        add_rot_box(f"Finger_{idx}", dist * math.cos(ang), dist * math.sin(ang), w_len, 1.65, ang, 0.45, 1.38, m["obsidian"])
        add_rot_box(f"FingerDeck_{idx}", dist * math.cos(ang), dist * math.sin(ang), w_len - 0.5, 1.05, ang, 1.32, 1.62, m["sec"])
        add_rot_box(f"FingerNeon_{idx}", dist * math.cos(ang), dist * math.sin(ang), w_len - 0.8, 0.24, ang, 1.58, 1.72, col_m, inset=0.0, bevel=0.01)

    # Central Holographic Spire Antenna Tower
    add_cyl("SpireTower", -0.4, 0.2, 1.8, 1.2, 1.4, 2.95, m["obsidian"], segs=10)
    add_cyl("SpireNeonA", -0.4, 0.2, 2.2, 2.1, 2.25, 2.40, m["magenta"], segs=24, bevel=0.01)
    add_cyl("SpireNeonB", -0.4, 0.2, 1.35, 1.25, 2.75, 2.92, m["cyan"], segs=20, bevel=0.01)
    add_cyl("SpireTip", -0.4, 0.2, 0.55, 0.35, 2.90, 3.35, m["magenta"], segs=12)

    # Southern Hidden Smuggler Bay Pier (Blender -Y == Godot +Y South!)
    add_box("NyxDock", -1.4, -10.2, 1.4, -6.2, 0.4, 1.52, m["obsidian"])
    add_box("NyxDockTop", -0.95, -9.9, 0.95, -6.4, 1.48, 1.76, m["sec"])
    for sx in (-1.0, 1.0):
        add_box(f"NyxNeonRail_{int(sx)}", sx * 1.15 - 0.14, -10.1, sx * 1.15 + 0.14, -6.8, 1.55, 1.75, m["magenta"], inset=0.0, bevel=0.01)
    add_cyl("NyxCollar", 0.0, -9.95, 0.78, 0.72, 0.9, 1.92, m["dark"], segs=14)
    add_cyl("NyxCollarGlow", 0.0, -9.95, 0.54, 0.50, 1.88, 2.04, m["magenta"], segs=14, bevel=0.01)

    render_pair(SECTOR_DIR, "station_nyx_spire", ortho_scale=23.5, res_x=1536, res_y=1536)


# =========================================================================
# 3. STATION: AEGIS STAR-CITADEL (Solis-Zentrum Ivory-Gold Core Fortress!)
# =========================================================================
def build_aegis_citadel() -> None:
    clear_scene()
    m = mats_palette()

    # 8-Pointed Monumental Ivory-White Star-Bastion!
    star_pts = []
    for i in range(16):
        ang = math.radians(i * 22.5)
        r = 9.4 if i % 2 == 0 else 6.6
        star_pts.append((r * math.cos(ang), r * math.sin(ang)))
    add_poly("AegisBase", star_pts, 0.0, 0.85, m["sec"], inset=0.22, bevel=0.06)
    add_poly("AegisIvory", [(x * 0.92, y * 0.92) for x, y in star_pts], 0.80, 1.65, m["ivory"], inset=0.20, bevel=0.06)

    # 8 Gold Ceremonial Rays & Emerald-Cyan Shield Emitters at Star Tips!
    for i in range(8):
        ang = math.radians(i * 45.0)
        add_rot_box(f"GoldRay_{i}", 5.4 * math.cos(ang), 5.4 * math.sin(ang), 5.8, 0.65, ang, 1.60, 1.88, m["gold"])
        add_cyl(f"ShieldTip_{i}", 8.4 * math.cos(ang), 8.4 * math.sin(ang), 0.75, 0.60, 1.55, 2.15, m["sec"], segs=12)
        add_cyl(f"ShieldOrb_{i}", 8.4 * math.cos(ang), 8.4 * math.sin(ang), 0.45, 0.38, 2.10, 2.32, m["emerald"], segs=12, bevel=0.01)

    # Grand Layered Octagonal Core Palace & Twin Launch Runways
    oct_pts = [(4.4 * math.cos(math.radians(i * 45 + 22.5)), 4.4 * math.sin(math.radians(i * 45 + 22.5))) for i in range(8)]
    add_poly("CitadelMid", oct_pts, 1.60, 2.35, m["sec"], inset=0.16, bevel=0.05)
    add_poly("CitadelTop", [(x * 0.78, y * 0.78) for x, y in oct_pts], 2.30, 2.85, m["ivory"], inset=0.14, bevel=0.05)
    add_cyl("CitadelGoldRing", 0.0, 0.0, 2.45, 2.30, 2.80, 3.02, m["gold"], segs=24)
    add_cyl("CitadelDome", 0.0, 0.0, 1.90, 1.35, 2.95, 3.55, m["glass"], segs=24)
    add_cyl("CitadelBeacon", 0.0, 0.0, 0.70, 0.55, 3.48, 3.72, m["emerald"], segs=18, bevel=0.01)

    # Grand Southern Diplomatic Docking Bay (Blender -Y == Godot +Y South!)
    add_box("AegisDockBase", -1.75, -10.8, 1.75, -8.2, 0.45, 1.65, m["sec"])
    add_box("AegisDockTop", -1.25, -10.6, 1.25, -8.4, 1.60, 1.95, m["ivory"])
    for sx in (-1.0, 1.0):
        add_box(f"AegisRunway_{int(sx)}", sx * 1.45 - 0.16, -10.7, sx * 1.45 + 0.16, -8.5, 1.75, 1.95, m["emerald"], inset=0.0, bevel=0.01)
    add_cyl("AegisCollar", 0.0, -10.55, 0.80, 0.74, 0.9, 2.08, m["gold"], segs=16)
    add_cyl("AegisCollarGlow", 0.0, -10.55, 0.54, 0.50, 2.04, 2.18, m["emerald"], segs=16, bevel=0.01)

    render_pair(SECTOR_DIR, "station_aegis_citadel", ortho_scale=23.6, res_x=1536, res_y=1536)


# =========================================================================
# 4. PLAYABLE SHIP #5: SV KORSAR-MK.II (Tactical Diamond Boarding Corvette!)
# =========================================================================
def build_sv_vanguard_gunship() -> None:
    clear_scene()
    m = mats_palette()
    # Grid 22x14 -> aspect ~1.57, nose points +X!
    # Diamond tactical silhouette with twin forward boarding mandibles & transporter dome!
    under = [(-7.8, 2.4), (-3.8, 5.2), (1.4, 5.0), (5.8, 3.1), (8.2, 2.2), (8.2, 1.0), (5.6, 0.8), (5.6, -0.8)]
    add_sym_poly("Chassis", [(-7.8, 2.4), (-3.8, 5.2), (1.4, 5.0), (5.8, 3.1), (8.4, 2.0), (8.4, 0.85), (5.2, 0.75), (4.6, 0.0)], 0.0, 0.55, m["dark"], inset=0.14, bevel=0.06)
    add_sym_poly("MainHull", [(-7.3, 2.1), (-3.5, 4.7), (1.2, 4.5), (5.2, 2.7), (7.9, 1.8), (7.9, 1.05), (4.8, 0.95), (4.2, 0.0)], 0.50, 1.25, m["pri"], inset=0.18, bevel=0.06)

    # Armor Shoulder Stripes & Forward Mandible Boarding Clamps
    for sy in (-1.0, 1.0):
        add_box(f"Mandible_{int(sy)}", 4.4, sy * 1.45 - 0.52, 8.2, sy * 1.45 + 0.52, 1.15, 1.52, m["sec"])
        add_box(f"MandibleGlow_{int(sy)}", 6.8, sy * 1.45 - 0.16, 8.1, sy * 1.45 + 0.16, 1.48, 1.62, m["cyan"], inset=0.0, bevel=0.01)
        # Wing armor plates & turret sponsons
        add_poly(f"WingPlate_{int(sy)}", [(-3.4, sy * 2.5), (1.2, sy * 2.4), (0.8, sy * 4.2), (-3.0, sy * 4.3)], 1.20, 1.55, m["pri_alt"])
        add_box(f"WingStripe_{int(sy)}", -2.8, sy * 3.15 - 0.22, 0.8, sy * 3.15 + 0.22, 1.50, 1.62, m["cyan"], inset=0.0, bevel=0.01)
        add_cyl(f"Turret_{int(sy)}", -1.2, sy * 3.85, 0.65, 0.52, 1.45, 1.88, m["mid"], segs=12)
        add_box(f"Barrel_{int(sy)}", -1.0, sy * 3.85 - 0.14, 0.45, sy * 3.85 + 0.14, 1.62, 1.80, m["dark"], inset=0.01, bevel=0.01)

    # Central Raised Command Spine & Forward Armored Canopy
    add_sym_poly("Spine", [(-6.2, 1.35), (2.8, 1.50), (4.8, 0.85), (4.8, 0.0)], 1.20, 1.72, m["sec"], inset=0.10, bevel=0.05)
    add_sym_poly("Canopy", [(1.6, 1.05), (4.2, 0.68), (4.7, 0.0)], 1.65, 2.02, m["glass"], inset=0.08, bevel=0.04)
    # Glowing Dorsal Transporter Pad Dome!
    add_cyl("TransporterBase", -1.4, 0.0, 1.45, 1.30, 1.65, 2.05, m["pri"], segs=16)
    add_cyl("TransporterRing", -1.4, 0.0, 1.05, 0.98, 2.00, 2.16, m["cyan"], segs=20, bevel=0.01)
    add_cyl("TransporterCore", -1.4, 0.0, 0.62, 0.50, 2.05, 2.22, m["amber"], segs=16, bevel=0.01)

    # Triple Heavy Aft Thruster Bells
    for ty in (-1.55, 0.0, 1.55):
        add_box(f"EngCowl_{ty}", -8.6, ty - 0.56, -7.0, ty + 0.56, 0.35, 1.22, m["dark"])
        add_box(f"EngGlow_{ty}", -8.85, ty - 0.36, -8.5, ty + 0.36, 0.50, 1.08, m["cyan"], inset=0.0, bevel=0.01)

    render_pair(SHIPS_DIR, "sv_vanguard_gunship_hull", ortho_scale=18.2, res_x=1024, res_y=704)


# =========================================================================
# 5. PLAYABLE SHIP #6: MV MASTODON-8 (Modular Container-Carrier Spine!)
# =========================================================================
def build_mv_leviathan_hauler() -> None:
    clear_scene()
    m = mats_palette()
    # Grid 26x14 -> boxy industrial deep-space freight spine (inspired by Research/Spaceships!)
    add_sym_poly("HullBase", [(-9.4, 3.6), (6.4, 3.6), (9.2, 2.4), (9.6, 0.0)], 0.0, 0.60, m["dark"], inset=0.14, bevel=0.06)
    add_sym_poly("MainDeck", [(-8.8, 3.2), (6.0, 3.2), (8.6, 2.1), (9.0, 0.0)], 0.55, 1.25, m["pri"], inset=0.14, bevel=0.06)

    # Modular Ribbed Cargo Container Bays along Port & Starboard Flanks!
    for ix, x0 in enumerate([-5.2, -2.2, 0.8, 3.8]):
        for sy in (-1.0, 1.0):
            y0, y1 = (1.15, 3.05) if sy > 0 else (-3.05, -1.15)
            mat_b = m["pri_alt"] if (ix % 2 == 0) else m["sec"]
            add_box(f"Bay_{ix}_{int(sy)}", x0, y0, x0 + 2.55, y1, 1.20, 1.72, mat_b, inset=0.05, bevel=0.04)
            add_box(f"BayRib_{ix}_{int(sy)}", x0 + 1.15, y0 - 0.05, x0 + 1.40, y1 + 0.05, 1.68, 1.84, m["dark"], inset=0.0, bevel=0.01)

    # Reinforced Central Spine Corridor & High Armored Aft-Forward Bridge Superstructure!
    add_box("CentralSpine", -7.8, -0.95, 7.6, 0.95, 1.20, 1.88, m["pri"])
    add_box("SpineStripe", -7.2, -0.22, 7.0, 0.22, 1.84, 1.96, m["cyan"], inset=0.0, bevel=0.01)
    # Forward Heavy Armored Bridge Tower
    add_box("BridgeTower", 5.8, -1.85, 8.2, 1.85, 1.25, 2.15, m["sec"])
    add_box("BridgeRoof", 6.1, -1.45, 7.9, 1.45, 2.10, 2.38, m["pri"])
    add_box("BridgeGlass", 7.5, -1.25, 8.35, 1.25, 1.85, 2.28, m["glass"], inset=0.03, bevel=0.02)

    # Quad Massive Aft Industrial Engine Nacelles
    for ty in (-2.45, -1.05, 1.05, 2.45):
        add_box(f"MegaEng_{ty}", -10.2, ty - 0.56, -8.2, ty + 0.56, 0.35, 1.45, m["mid"])
        add_box(f"MegaEngCap_{ty}", -9.9, ty - 0.38, -8.5, ty + 0.38, 1.40, 1.62, m["sec"])
        add_box(f"MegaGlow_{ty}", -10.45, ty - 0.36, -10.1, ty + 0.36, 0.52, 1.25, m["cyan"], inset=0.0, bevel=0.01)

    render_pair(SHIPS_DIR, "mv_leviathan_hauler_hull", ortho_scale=21.2, res_x=1152, res_y=640)


# =========================================================================
# 6. THREE NEW NPC SHIPS WITH NORMAL MAPS (`assets/sprites/sector/`)
# =========================================================================
def build_npc_customs_cutter() -> None:
    clear_scene()
    m = mats_palette()
    add_sym_poly("CutterBase", [(-5.4, 2.0), (-1.5, 3.6), (3.8, 1.6), (6.8, 0.0)], 0.0, 0.55, m["dark"], inset=0.10, bevel=0.05)
    add_sym_poly("CutterHull", [(-4.9, 1.7), (-1.4, 3.2), (3.4, 1.3), (6.2, 0.0)], 0.50, 1.15, m["ivory"], inset=0.12, bevel=0.05)
    for sy in (-1.0, 1.0):
        add_poly(f"RedWing_{int(sy)}", [(-3.6, sy * 1.4), (-0.8, sy * 2.9), (1.8, sy * 1.9), (-0.5, sy * 1.1)], 1.10, 1.38, m["crimson"])
    add_sym_poly("Canopy", [(1.0, 0.72), (3.8, 0.36), (4.4, 0.0)], 1.12, 1.55, m["glass"])
    add_box("BeaconBar", -0.6, -0.95, 0.2, 0.95, 1.22, 1.48, m["crimson"], inset=0.0, bevel=0.01)
    for ty in (-0.85, 0.85):
        add_box(f"Eng_{ty}", -6.0, ty - 0.42, -5.0, ty + 0.42, 0.3, 1.05, m["mid"])
        add_box(f"Glow_{ty}", -6.2, ty - 0.26, -5.9, ty + 0.26, 0.45, 0.9, m["cyan"], inset=0.0, bevel=0.01)
    render_pair(SECTOR_DIR, "npc_customs_cutter", ortho_scale=14.0, res_x=640, res_y=640)


def build_npc_mining_rig() -> None:
    clear_scene()
    m = mats_palette()
    add_sym_poly("RigBase", [(-5.8, 3.2), (3.2, 3.4), (6.0, 2.2), (6.0, 0.9), (3.2, 0.9), (3.2, 0.0)], 0.0, 0.65, m["dark"])
    add_sym_poly("RigBody", [(-5.4, 2.8), (2.8, 3.0), (5.5, 1.9), (5.5, 1.1), (2.8, 1.1), (2.8, 0.0)], 0.60, 1.35, m["foundry_slate"])
    for cy in (-1.65, 0.0, 1.65):
        add_cyl(f"OreDrum_{cy}", -1.8, cy, 0.92, 0.84, 1.25, 1.92, m["gold"], segs=12)
    for sy in (-1.0, 1.0):
        add_box(f"DrillArm_{int(sy)}", 2.8, sy * 1.55 - 0.42, 6.2, sy * 1.55 + 0.42, 0.85, 1.50, m["gold"])
        add_box(f"LaserTip_{int(sy)}", 5.8, sy * 1.55 - 0.18, 6.4, sy * 1.55 + 0.18, 1.05, 1.42, m["amber"], inset=0.0, bevel=0.01)
    add_box("Cab", 0.6, -1.15, 2.8, 1.15, 1.30, 1.95, m["mid"])
    add_box("CabGlass", 2.2, -0.85, 2.9, 0.85, 1.65, 1.92, m["glass"])
    render_pair(SECTOR_DIR, "npc_mining_rig", ortho_scale=14.4, res_x=640, res_y=640)


def build_npc_kobal_raider() -> None:
    clear_scene()
    m = mats_palette()
    # Wicked asymmetrical dark-obsidian & neon-magenta pirate boarding raider!
    pts = [(-5.6, -2.2), (-2.2, -4.6), (3.8, -1.8), (6.6, -0.4), (4.8, 1.6), (0.6, 3.6), (-3.8, 3.2), (-5.8, 1.4)]
    add_poly("RaiderBase", pts, 0.0, 0.55, m["obsidian"], inset=0.12, bevel=0.05)
    add_poly("RaiderTop", [(x * 0.88, y * 0.88) for x, y in pts], 0.50, 1.20, m["dark"], inset=0.10, bevel=0.05)
    add_poly("RaiderWing", [(-2.4, -4.2), (2.4, -1.8), (0.4, -1.1), (-2.8, -2.4)], 1.15, 1.52, m["sec"])
    add_box("RaiderNeon", -3.4, -2.4, 3.2, -2.05, 1.48, 1.64, m["magenta"], inset=0.0, bevel=0.01)
    add_box("RaiderCanopy", 1.2, -0.85, 4.2, 0.45, 1.15, 1.65, m["magenta"], inset=0.08, bevel=0.03)
    add_cyl("RaiderTurret", -1.4, 1.4, 0.78, 0.62, 1.15, 1.68, m["mid"], segs=12)
    render_pair(SECTOR_DIR, "npc_kobal_raider", ortho_scale=14.0, res_x=640, res_y=640)


# =========================================================================
# 7. NEW 3D INTERIOR MODULE: TACTICAL TRANSPORTER PAD (15-deg Zelda-3/4!)
# =========================================================================
def build_transporter_pad() -> None:
    clear_scene()
    m = mats_palette()
    add_cyl("PadBase", 0.0, 0.0, 2.35, 2.15, 0.0, 0.35, m["dark"], segs=8)
    add_cyl("PadRim", 0.0, 0.0, 1.95, 1.85, 0.32, 0.55, m["pri"], segs=16)
    add_cyl("PadGold", 0.0, 0.0, 1.52, 1.44, 0.52, 0.66, m["gold"], segs=24)
    add_cyl("PadCore", 0.0, 0.0, 1.20, 1.12, 0.60, 0.72, m["cyan"], segs=24, bevel=0.01)
    for i in range(4):
        ang = math.radians(i * 90 + 45)
        add_cyl(f"Emitter_{i}", 1.82 * math.cos(ang), 1.82 * math.sin(ang), 0.32, 0.24, 0.35, 1.05, m["sec"], segs=10)
        add_cyl(f"EmitGlow_{i}", 1.82 * math.cos(ang), 1.82 * math.sin(ang), 0.18, 0.14, 1.00, 1.18, m["cyan"], segs=10, bevel=0.01)
    render_pair(MODS_DIR, "transporter_pad", ortho_scale=5.4, res_x=256, res_y=256, with_normal=False, tilt_deg=15.0)


if __name__ == "__main__":
    build_argus_foundry()
    build_nyx_spire()
    build_aegis_citadel()
    build_sv_vanguard_gunship()
    build_mv_leviathan_hauler()
    build_npc_customs_cutter()
    build_npc_mining_rig()
    build_npc_kobal_raider()
    build_transporter_pad()
    print("[v0.2.0 Blender] Rendered 3 stations, 2 player ships, 3 NPC ships (+ normal maps) & transporter pad!")
