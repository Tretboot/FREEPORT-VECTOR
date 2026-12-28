"""Blender 5.3 Batch Pipeline for FREEPORT VECTOR v0.1.2:
1. Renders 4 vibrant, colorful 3D Crew Leisure Interior Props (15-deg Zelda-3/4 top-down
   + #0B1220 Clean Neo-Anime ink pass) into `godot_project/assets/sprites/modules/`:
     - arcade_cabinet.png  (Glowing Retro Neon Arcade / Game Console)
     - hydro_tub.png       (Turquoise Thermal Spa Bathtub with warm rim & bubbles)
     - chill_lounge.png    (Curved Vibrant Chillout Lounge Sofa + Holo-Table)
     - disco_floor.png     (Colorful Neon Mini-Disco Floor + Mirror-Ball Glint)
2. Exports real compact 3D `.glb` meshes for ALL 6 playable spacecraft into
   `godot_project/assets/models/ships/<ship_id>.glb` with semantic material slots:
     - `HullPrimary`, `HullSecondary`, `HullAccent`, `CockpitGlass`, `EngineGlow`
   so Godot's 3D Star Wars Landing Cutscene dynamically reflects custom paint,
   hull damage, installed external modules & engine exhaust color!
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix

ROOT = r"G:\AgentHome\FREEPORT VECTOR"
MOD_OUT = os.path.join(ROOT, "godot_project", "assets", "sprites", "modules")
GLB_OUT = os.path.join(ROOT, "godot_project", "assets", "models", "ships")
os.makedirs(MOD_OUT, exist_ok=True)
os.makedirs(GLB_OUT, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_rgba, metallic=0.25, roughness=0.42, emission_rgba=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = base_rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission_rgba is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission_rgba
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name, loc, scale, mat, bevel=0.04, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    return obj


def add_cyl(name, loc, radius, depth, mat, verts=20, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def setup_prop_render(size=256):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.45
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    # 15-degree Zelda-3/4 top-down tilt matching our interior props
    cam.location = (0.0, -1.6, 5.8)
    cam.rotation_euler = (math.radians(15.0), 0.0, 0.0)
    scene.camera = cam

    for lname, loc, energy, col in [
        ("Key", (2.5, -2.5, 5.0), 180.0, (1.0, 0.98, 0.96)),
        ("Fill", (-3.0, 2.0, 3.5), 90.0, (0.72, 0.88, 1.0)),
        ("Rim", (0.0, 3.2, 2.8), 70.0, (1.0, 0.85, 0.95)),
    ]:
        ld = bpy.data.lights.new(lname, "POINT")
        ld.energy = energy
        ld.color = col
        lo = bpy.data.objects.new(lname, ld)
        lo.location = loc
        scene.collection.objects.link(lo)


def render_leisure_props():
    # 1. ARCADE CABINET (Retro Neon Game Console)
    clear_scene()
    setup_prop_render(256)
    m_body = make_mat("ArcBody", (0.14, 0.16, 0.28, 1.0), 0.35, 0.35)
    m_pink = make_mat("ArcPink", (1.0, 0.20, 0.55, 1.0), 0.1, 0.25, (1.0, 0.22, 0.58, 1.0), 2.4)
    m_cyan = make_mat("ArcCyan", (0.12, 0.90, 1.0, 1.0), 0.05, 0.15, (0.14, 0.92, 1.0, 1.0), 3.0)
    m_gold = make_mat("ArcGold", (1.0, 0.78, 0.18, 1.0), 0.2, 0.3, (1.0, 0.78, 0.20, 1.0), 1.6)
    add_box("CabMain", (0.0, 0.12, 0.55), (1.18, 0.92, 1.10), m_body, 0.05)
    add_box("SideTrimL", (-0.58, 0.12, 0.58), (0.10, 0.96, 1.12), m_pink, 0.02)
    add_box("SideTrimR", (0.58, 0.12, 0.58), (0.10, 0.96, 1.12), m_pink, 0.02)
    add_box("Marquee", (0.0, 0.28, 1.15), (1.12, 0.42, 0.22), m_gold, 0.03)
    add_box("Screen", (0.0, -0.05, 0.88), (0.86, 0.56, 0.16), m_cyan, 0.02, rot=(math.radians(-24), 0, 0))
    add_box("Deck", (0.0, -0.42, 0.56), (1.14, 0.48, 0.16), m_body, 0.03)
    add_cyl("Joy1", (-0.28, -0.44, 0.72), 0.06, 0.18, m_pink, 14)
    add_cyl("Joy2", (0.18, -0.44, 0.72), 0.06, 0.18, m_cyan, 14)
    add_cyl("Btn1", (-0.08, -0.46, 0.67), 0.06, 0.08, m_gold, 12)
    add_cyl("Btn2", (0.38, -0.46, 0.67), 0.06, 0.08, m_gold, 12)
    bpy.context.scene.render.filepath = os.path.join(MOD_OUT, "arcade_cabinet.png")
    bpy.ops.render.render(write_still=True)

    # 2. HYDRO TUB (Turquoise Thermal Spa Bathtub)
    clear_scene()
    setup_prop_render(256)
    m_rim = make_mat("SpaRim", (0.86, 0.91, 0.96, 1.0), 0.25, 0.28)
    m_wood = make_mat("SpaTrim", (0.95, 0.69, 0.22, 1.0), 0.35, 0.32)
    m_water = make_mat("SpaWater", (0.12, 0.92, 0.88, 1.0), 0.05, 0.10, (0.15, 0.94, 0.90, 1.0), 2.2)
    m_foam = make_mat("SpaFoam", (0.90, 0.99, 1.0, 1.0), 0.0, 0.2, (0.85, 0.98, 1.0, 1.0), 1.4)
    add_box("TubOuter", (0.0, 0.0, 0.30), (1.76, 1.38, 0.58), m_rim, 0.18)
    add_box("TubGold", (0.0, 0.0, 0.60), (1.68, 1.30, 0.08), m_wood, 0.14)
    add_box("Water", (0.0, 0.0, 0.56), (1.42, 1.04, 0.14), m_water, 0.12)
    for bx, by, br in [(-0.42, 0.20, 0.16), (-0.18, 0.32, 0.12), (0.35, -0.18, 0.18), (0.16, 0.06, 0.11), (-0.30, -0.24, 0.13)]:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=br, location=(bx, by, 0.64))
        bpy.context.active_object.data.materials.append(m_foam)
    bpy.context.scene.render.filepath = os.path.join(MOD_OUT, "hydro_tub.png")
    bpy.ops.render.render(write_still=True)

    # 3. CHILLOUT LOUNGE (Vibrant Curved Sofa + Glowing Holo-Table)
    clear_scene()
    setup_prop_render(256)
    m_sofa = make_mat("SofaCoral", (0.95, 0.32, 0.52, 1.0), 0.05, 0.62)
    m_cush = make_mat("SofaIndigo", (0.34, 0.26, 0.78, 1.0), 0.05, 0.55)
    m_frame = make_mat("SofaFrame", (0.82, 0.88, 0.94, 1.0), 0.45, 0.28)
    m_holo = make_mat("HoloTbl", (0.18, 0.92, 0.72, 1.0), 0.1, 0.15, (0.20, 0.95, 0.74, 1.0), 2.5)
    add_box("SofaBack", (0.0, 0.52, 0.45), (1.72, 0.38, 0.72), m_sofa, 0.10)
    add_box("SofaSeat", (0.0, 0.18, 0.24), (1.68, 0.74, 0.34), m_sofa, 0.09)
    add_box("ArmL", (-0.78, 0.16, 0.38), (0.26, 0.94, 0.52), m_frame, 0.06)
    add_box("ArmR", (0.78, 0.16, 0.38), (0.26, 0.94, 0.52), m_frame, 0.06)
    add_box("Cush1", (-0.42, 0.32, 0.48), (0.44, 0.26, 0.34), m_cush, 0.08, rot=(0.2, 0, 0.15))
    add_box("Cush2", (0.42, 0.32, 0.48), (0.44, 0.26, 0.34), m_cush, 0.08, rot=(0.2, 0, -0.15))
    add_cyl("TableBase", (0.0, -0.52, 0.20), 0.44, 0.24, m_frame, 20)
    add_cyl("TableHolo", (0.0, -0.52, 0.35), 0.38, 0.08, m_holo, 20)
    bpy.context.scene.render.filepath = os.path.join(MOD_OUT, "chill_lounge.png")
    bpy.ops.render.render(write_still=True)

    # 4. MINI-DISCO FLOOR (Vibrant Rainbow Neon Tiles + Mirror Ball)
    clear_scene()
    setup_prop_render(256)
    m_dark = make_mat("DiscoBase", (0.08, 0.10, 0.18, 1.0), 0.5, 0.25)
    add_box("DiscoFrame", (0.0, 0.0, 0.08), (1.84, 1.84, 0.16), m_dark, 0.04)
    tile_cols = [
        (1.0, 0.22, 0.56, 1.0),
        (0.13, 0.89, 1.0, 1.0),
        (0.98, 0.76, 0.18, 1.0),
        (0.24, 0.94, 0.62, 1.0),
        (0.68, 0.32, 1.0, 1.0),
    ]
    mats = [make_mat(f"DT_{i}", c, 0.1, 0.2, c, 2.6) for i, c in enumerate(tile_cols)]
    for gx in range(4):
        for gy in range(4):
            tx = -0.63 + gx * 0.42
            ty = -0.63 + gy * 0.42
            add_box(f"Tile_{gx}_{gy}", (tx, ty, 0.18), (0.36, 0.36, 0.08), mats[(gx * 2 + gy) % len(mats)], 0.02)
    m_ball = make_mat("MirrorBall", (0.96, 0.98, 1.0, 1.0), 0.95, 0.08, (0.85, 0.95, 1.0, 1.0), 1.8)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.28, location=(0.0, 0.0, 0.72))
    bpy.context.active_object.data.materials.append(m_ball)
    bpy.context.scene.render.filepath = os.path.join(MOD_OUT, "disco_floor.png")
    bpy.ops.render.render(write_still=True)


def build_and_export_ship_glb(ship_id: str):
    """Builds a sleek, recognizable 3D low-poly Neo-Anime spacecraft mesh oriented along -Z forward
    (Godot standard forward) with semantic material slots:
      HullPrimary, HullSecondary, HullAccent, CockpitGlass, EngineGlow
    """
    clear_scene()
    m_pri = make_mat("HullPrimary", (0.84, 0.89, 0.94, 1.0), 0.32, 0.32)
    m_sec = make_mat("HullSecondary", (0.20, 0.28, 0.40, 1.0), 0.45, 0.40)
    m_acc = make_mat("HullAccent", (0.13, 0.89, 1.0, 1.0), 0.25, 0.28, (0.13, 0.89, 1.0, 1.0), 0.8)
    m_gls = make_mat("CockpitGlass", (0.08, 0.18, 0.30, 1.0), 0.85, 0.08, (0.14, 0.72, 0.95, 1.0), 0.45)
    m_eng = make_mat("EngineGlow", (0.15, 0.92, 1.0, 1.0), 0.1, 0.2, (0.15, 0.92, 1.0, 1.0), 4.5)

    # All ships point forward along -Z, +Y up, +X starboard (standard glTF/Godot 3D forward!)
    if ship_id == "sc_wren_1":
        # Compact diamond courier with dual aft thrusters & sleek dorsal canopy
        add_box("Core", (0, 0, 0.0), (1.75, 0.56, 2.75), m_pri, 0.12)
        add_box("Nose", (0, -0.04, -1.70), (1.05, 0.38, 1.20), m_pri, 0.10)
        add_box("WingL", (-1.18, -0.06, 0.28), (1.10, 0.22, 1.55), m_sec, 0.05, rot=(0, 0, math.radians(-8)))
        add_box("WingR", (1.18, -0.06, 0.28), (1.10, 0.22, 1.55), m_sec, 0.05, rot=(0, 0, math.radians(8)))
        add_box("StripeL", (-0.52, 0.29, -0.15), (0.16, 0.05, 2.40), m_acc, 0.01)
        add_box("StripeR", (0.52, 0.29, -0.15), (0.16, 0.05, 2.40), m_acc, 0.01)
        add_box("Canopy", (0, 0.34, -0.92), (0.72, 0.26, 0.95), m_gls, 0.07)
        for ex in (-0.48, 0.48):
            add_cyl(f"Eng_{ex}", (ex, 0.0, 1.50), 0.28, 0.46, m_sec, 16, rot=(math.radians(90), 0, 0))
            add_cyl(f"Glow_{ex}", (ex, 0.0, 1.72), 0.21, 0.12, m_eng, 16, rot=(math.radians(90), 0, 0))
    elif ship_id == "sc_dart_viper":
        # Swept delta stealth scout corvette
        add_box("Spine", (0, 0, -0.2), (1.20, 0.48, 4.20), m_pri, 0.10)
        add_box("NoseTip", (0, -0.03, -2.55), (0.64, 0.28, 1.10), m_sec, 0.07)
        add_box("DeltaL", (-1.55, -0.05, 0.65), (2.20, 0.18, 2.20), m_pri, 0.05, rot=(0, math.radians(18), math.radians(-10)))
        add_box("DeltaR", (1.55, -0.05, 0.65), (2.20, 0.18, 2.20), m_pri, 0.05, rot=(0, math.radians(-18), math.radians(10)))
        add_box("Stripe", (0, 0.26, -0.35), (0.28, 0.06, 3.60), m_acc, 0.01)
        add_box("Canopy", (0, 0.32, -1.25), (0.62, 0.24, 1.15), m_gls, 0.07)
        for ex in (-0.42, 0.0, 0.42):
            add_cyl(f"Eng_{ex}", (ex, 0.0, 2.0), 0.22, 0.42, m_sec, 14, rot=(math.radians(90), 0, 0))
            add_cyl(f"Glow_{ex}", (ex, 0.0, 2.20), 0.17, 0.10, m_eng, 14, rot=(math.radians(90), 0, 0))
    elif ship_id == "mv_kestrel_7":
        # Iconic ASYMMETRIC smuggler freighter (starboard offset cockpit + port engine outrigger!)
        add_box("MainHull", (0.0, 0.0, 0.0), (2.30, 0.72, 3.60), m_pri, 0.12)
        add_box("MandibleL", (-0.68, -0.04, -2.35), (0.62, 0.44, 1.55), m_pri, 0.08)
        add_box("MandibleR", (0.68, -0.04, -2.35), (0.62, 0.44, 1.55), m_pri, 0.08)
        add_box("CockpitBoom", (1.42, 0.08, -0.90), (0.76, 0.48, 2.10), m_sec, 0.08)
        add_box("Canopy", (1.42, 0.24, -1.85), (0.58, 0.30, 0.78), m_gls, 0.06)
        add_box("PortNacelle", (-1.58, 0.0, 0.65), (0.74, 0.54, 2.45), m_sec, 0.08)
        add_box("Stripe", (-0.12, 0.38, -0.15), (0.34, 0.06, 3.30), m_acc, 0.01)
        for ex, ez, r in [(-1.58, 1.92, 0.28), (-0.45, 1.88, 0.30), (0.45, 1.88, 0.30)]:
            add_cyl(f"Glow_{ex}", (ex, 0.0, ez), r, 0.16, m_eng, 16, rot=(math.radians(90), 0, 0))
    elif ship_id == "sv_vanguard_gunship":
        # Aggressive diamond boarding corvette with dorsal teleporter dome
        add_box("Core", (0, 0, 0.0), (2.25, 0.68, 3.55), m_sec, 0.11)
        add_box("ArmorPlate", (0, 0.12, -0.25), (1.75, 0.56, 2.85), m_pri, 0.08)
        add_box("BladeL", (-1.45, -0.04, 0.15), (1.25, 0.26, 2.30), m_pri, 0.05)
        add_box("BladeR", (1.45, -0.04, 0.15), (1.25, 0.26, 2.30), m_pri, 0.05)
        add_box("Canopy", (0, 0.38, -1.22), (0.78, 0.28, 0.96), m_gls, 0.06)
        add_cyl("TeleDome", (0, 0.44, 0.25), 0.44, 0.26, m_acc, 20)
        for ex in (-0.82, 0.0, 0.82):
            add_cyl(f"Glow_{ex}", (ex, 0.0, 1.86), 0.26, 0.16, m_eng, 16, rot=(math.radians(90), 0, 0))
    else:
        # Heavy twin-nacelle freighter / modular Leviathan container carrier
        is_lev = (ship_id == "mv_leviathan_hauler")
        add_box("Spine", (0, 0, 0.0), (1.95 if is_lev else 2.50, 0.86, 4.70 if is_lev else 4.20), m_sec, 0.10)
        for cz in (-1.15, 0.15, 1.35):
            add_box(f"PodL_{cz}", (-1.38, 0.02, cz), (0.86, 0.68, 1.05), m_pri, 0.06)
            add_box(f"PodR_{cz}", (1.38, 0.02, cz), (0.86, 0.68, 1.05), m_pri, 0.06)
        add_box("Bridge", (0, 0.52, -1.75 if is_lev else 1.20), (1.36, 0.46, 1.15), m_pri, 0.08)
        add_box("Canopy", (0, 0.62, -2.18 if is_lev else 0.75), (1.02, 0.28, 0.54), m_gls, 0.05)
        add_box("Stripe", (0, 0.45, 0.0), (0.34, 0.06, 4.20), m_acc, 0.01)
        for ex in (-1.38, -0.46, 0.46, 1.38):
            add_cyl(f"Glow_{ex}", (ex, 0.0, 2.42 if is_lev else 2.18), 0.28, 0.16, m_eng, 16, rot=(math.radians(90), 0, 0))

    out_path = os.path.join(GLB_OUT, f"{ship_id}.glb")
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_apply=True)
    print(f"[ExportGLB] {out_path}")


if __name__ == "__main__":
    render_leisure_props()
    for sid in ["sc_wren_1", "sc_dart_viper", "mv_kestrel_7", "fv_albatross_heavy", "sv_vanguard_gunship", "mv_leviathan_hauler"]:
        build_and_export_ship_glb(sid)
    print("[v0.1.2 Blender Pipeline] ALL leisure props + 6 3D ship GLBs done!")
