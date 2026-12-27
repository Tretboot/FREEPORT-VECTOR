"""FREEPORT VECTOR - Docking asset renders (Blender 5.3): tugboat_drone, docking_collar_ring, cargo_pod_drift.

Renders raw 4x supersampled diffuse + tangent-space normal passes (Cycles, transparent film) into
`blender_assets/_raw_docking/`, and saves .blend sources. Then run `python tools/ink_docking_assets.py`
for the #0B1220 normal-guided ink pass, downscale into godot_project/assets/sprites/sector/ and QA sheet.

Usage:
    G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\render_docking_assets.py
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import render_player_hulls as H  # noqa: E402  (reuse chamfer slab / materials / camera / normal pass)

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "blender_assets" / "_raw_docking"
SCENES = ROOT / "blender_assets" / "scenes"
SS = 4  # supersampling factor


def slab(name, pts, z0, z1, mat, inset=0.10, bevel=0.06):
    return H.add_poly_slab(name, pts, z0, z1, mat, top_inset=inset, bevel_w=bevel, bevel_segs=2)


def rect(name, cx, cy, w, h, z0, z1, mat, cut=0.25, inset=0.10, bevel=0.06):
    """Chamfered-corner rectangle (octagonal outline) slab."""
    hw, hh = w / 2, h / 2
    c = min(cut, hw * 0.9, hh * 0.9)
    pts = [(-hw + c, -hh), (hw - c, -hh), (hw, -hh + c), (hw, hh - c),
           (hw - c, hh), (-hw + c, hh), (-hw, hh - c), (-hw, -hh + c)]
    return slab(name, [(cx + x, cy + y) for x, y in pts], z0, z1, mat, inset, bevel)


def rot(pts, ang, ox=0.0, oy=0.0):
    c, s = math.cos(ang), math.sin(ang)
    return [(ox + x * c - y * s, oy + x * s + y * c) for x, y in pts]


def sphere(name, loc, r, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return o


def cyl_x(name, loc, r1, r2, depth, mat, segs=20):
    # cone axis -> X ; r1 at -X end? rotation y=+90deg maps +Z to +X, so r2 (top) ends at +X.
    return H.add_cylinder_part(name, loc, r1, r2, depth, (0, math.pi / 2, 0), mat, segs)


def cyl_z(name, loc, r, h, mat, segs=32):
    return H.add_cylinder_part(name, loc, r, r, h, (0, 0, 0), mat, segs)


def build_tugboat(m):
    # chunky navy hull, octagonal, facing +X
    hull = [(-2.7, -1.2), (-2.2, -1.9), (1.2, -1.9), (2.1, -1.2), (2.1, 1.2), (1.2, 1.9), (-2.2, 1.9), (-2.7, 1.2)]
    slab("HullNavy", hull, 0.0, 0.5, m["sec"], 0.18, 0.08)
    # white upper armor
    arm = [(-2.2, -1.3), (-1.8, -1.6), (0.9, -1.6), (1.6, -1.0), (1.6, 1.0), (0.9, 1.6), (-1.8, 1.6), (-2.2, 1.3)]
    slab("ArmorWhite", arm, 0.5, 0.95, m["pri"], 0.22, 0.07)
    # amber safety stripes (stern band + side bars)
    rect("StripeA1", -1.55, 0, 0.32, 2.6, 0.95, 1.05, m["amber"], 0.1, 0.02, 0.02)
    rect("StripeA2", -0.95, 0, 0.32, 2.9, 0.95, 1.05, m["amber"], 0.1, 0.02, 0.02)
    # armored cockpit: navy frame + glass viewport
    rect("CockpitFrame", 0.75, 0, 1.3, 1.5, 0.95, 1.3, m["sec"], 0.35, 0.18, 0.06)
    rect("Viewport", 1.0, 0, 0.7, 1.0, 1.3, 1.38, m["glass"], 0.2, 0.05, 0.02)
    rect("Mullion", 1.0, 0, 0.08, 1.0, 1.38, 1.44, m["dark"], 0.02, 0.0, 0.0)
    # amber beacon domes
    sphere("BeaconL", (-0.5, 1.2, 1.05), 0.22, m["amber_e"])
    sphere("BeaconR", (-0.5, -1.2, 1.05), 0.22, m["amber_e"])
    # twin forward tractor prongs
    for s in (1, -1):
        y = s * 1.45
        arm_pts = [(1.6, y - 0.4), (3.5, y - 0.28), (3.5, y + 0.28), (1.6, y + 0.4)]
        slab(f"ProngArm{s}", arm_pts, 0.1, 0.65, m["pri"], 0.1, 0.05)
        rect(f"ProngBand{s}", 2.5, y, 0.3, 0.7, 0.65, 0.72, m["amber"], 0.08, 0.02, 0.02)
        rect(f"ProngMount{s}", 1.65, y, 0.5, 1.0, 0.1, 0.75, m["sec"], 0.15, 0.06, 0.04)
        cyl_x(f"ProngTip{s}", (3.62, y, 0.38), 0.34, 0.2, 0.34, m["cyan"], 20)
    # twin stubby stern thrusters
    for s in (1, -1):
        y = s * 0.85
        cyl_x(f"ThrusterBell{s}", (-3.05, y, 0.4), 0.5, 0.38, 0.7, m["dark"], 24)  # wide at -X? r1 at -X end
        cyl_x(f"ThrusterGlow{s}", (-3.4, y, 0.4), 0.28, 0.3, 0.1, m["cyan"], 20)
    return 8.0, 8.0

def build_collar(m):
    cyl_z("OuterRing", (0, 0, 0.2), 3.55, 0.4, m["sec"], 48)
    cyl_z("RingPlate", (0, 0, 0.5), 3.3, 0.2, m["pri"], 48)
    cyl_z("RingInnerStep", (0, 0, 0.62), 2.45, 0.1, m["mid"], 48)
    cyl_z("DarkCore", (0, 0, 0.7), 2.1, 0.1, m["core"], 48)
    bpy.ops.mesh.primitive_torus_add(major_radius=2.3, minor_radius=0.12, major_segments=48, minor_segments=10,
                                     location=(0, 0, 0.75))
    t = bpy.context.active_object
    t.data.materials.append(m["dark"])
    cyl_z("CoreHub", (0, 0, 0.78), 0.55, 0.12, m["sec"], 24)
    cyl_z("CoreHubGlow", (0, 0, 0.86), 0.22, 0.05, m["cyan"], 24)
    # 4 heavy chamfered mag-clamp jaws
    for k in range(4):
        a = math.radians(90 * k)
        base = [(1.5, -0.55), (2.6, -0.8), (3.2, -0.55), (3.2, 0.55), (2.6, 0.8), (1.5, 0.55)]
        slab(f"Jaw{k}", rot(base, a), 0.7, 1.25, m["pri"], 0.2, 0.07)
        tip = [(1.55, -0.3), (1.9, -0.4), (1.9, 0.4), (1.55, 0.3)]
        slab(f"JawTip{k}", rot(tip, a), 0.7, 1.4, m["sec"], 0.08, 0.05)
        stripe = [(2.45, -0.5), (2.65, -0.6), (2.65, 0.6), (2.45, 0.5)]
        slab(f"JawStripe{k}", rot(stripe, a), 1.25, 1.33, m["amber"], 0.0, 0.0)
    # cyan alignment chevrons (45deg offsets) pointing inward
    for k in range(4):
        a = math.radians(45 + 90 * k)
        for r in (2.75, 3.15):
            chev = [(r - 0.25, 0.0), (r + 0.1, -0.32), (r + 0.1, -0.1), (r - 0.05, 0.0), (r + 0.1, 0.1), (r + 0.1, 0.32)]
            chev = [(r + 0.15, -0.34), (r - 0.2, 0.0), (r + 0.15, 0.34), (r + 0.15, 0.14), (r - 0.0, 0.0), (r + 0.15, -0.14)]
            slab(f"Chev{k}_{r}", rot(chev, a), 0.7, 0.8, m["cyan"], 0.0, 0.01)
    # amber hazard chevrons flanking jaws on the outer lip
    for k in range(4):
        for d in (-26, 26):
            a = math.radians(90 * k + d)
            hz = [(3.2, -0.2), (3.42, 0.0), (3.2, 0.2), (3.2, 0.1), (3.3, 0.0), (3.2, -0.1)]
            hz = [(3.05, -0.22), (3.4, 0.0), (3.05, 0.22), (3.05, 0.1), (3.2, 0.0), (3.05, -0.1)]
            slab(f"Haz{k}_{d}", rot(hz, a), 0.7, 0.78, m["amber"], 0.0, 0.01)
    return 7.6, 7.6


def build_pod(m):
    o = 2.9
    c = 1.0
    octo = [(-o + c, -o), (o - c, -o), (o, -o + c), (o, o - c), (o - c, o), (-o + c, o), (-o, o - c), (-o, -o + c)]
    slab("PodBody", octo, 0.0, 0.7, m["sec"], 0.25, 0.1)
    o2 = 2.5
    c2 = 0.85
    oct2 = [(-o2 + c2, -o2), (o2 - c2, -o2), (o2, -o2 + c2), (o2, o2 - c2), (o2 - c2, o2), (-o2 + c2, o2), (-o2, o2 - c2), (-o2, -o2 + c2)]
    slab("PodPanel", oct2, 0.7, 1.1, m["mid"], 0.2, 0.07)
    # titanium reinforcement ribs (vertical bars)
    for x in (-1.5, 0.0, 1.5):
        rect(f"Rib{x}", x, 0, 0.36, 4.9, 1.1, 1.35, m["pri"], 0.12, 0.04, 0.04)
    # mag-clamp latch rails top & bottom
    for s in (1, -1):
        rect(f"Rail{s}", 0, s * 2.35, 4.4, 0.5, 1.1, 1.4, m["pri"], 0.15, 0.05, 0.05)
        for x in (-1.9, 1.9):
            rect(f"Latch{s}{x}", x, s * 2.35, 0.55, 0.62, 1.4, 1.55, m["sec"], 0.1, 0.04, 0.03)
        rect(f"RailStripe{s}", 0, s * 2.35, 1.4, 0.5, 1.4, 1.45, m["amber"], 0.05, 0.0, 0.0)
    # amber recovery transponder beacon
    cyl_z("BeaconBase", (0, 0, 1.45), 0.55, 0.2, m["dark"], 24)
    sphere("Beacon", (0, 0, 1.6), 0.38, m["amber_e"])
    return 6.3, 6.3


ASSETS = [("tugboat_drone", build_tugboat, 256), ("docking_collar_ring", build_collar, 256),
          ("cargo_pod_drift", build_pod, 192)]


def make_mats():
    mk = H.make_mat
    return {
        "pri": mk("TitaniumWhite", (0.62, 0.70, 0.78, 1), 0.22, 0.34),   # ~#CDD8E3 after lighting
        "mid": mk("MidSteel", (0.28, 0.37, 0.48, 1), 0.3, 0.38),
        "sec": mk("SteelNavy", (0.05, 0.11, 0.25, 1), 0.32, 0.40),       # #1F3B6D family
        "dark": mk("DarkMech", (0.03, 0.06, 0.12, 1), 0.38, 0.46),
        "core": mk("Core0D1628", (0.004, 0.012, 0.032, 1), 0.2, 0.6),
        "cyan": mk("Cyan22E3FF", (0.016, 0.76, 1.0, 1), 0.1, 0.18, 1.15),
        "glass": mk("Glass", (0.06, 0.84, 1.0, 1), 0.16, 0.08, 1.2),
        "amber": mk("AmberStripe", (0.89, 0.43, 0.04, 1), 0.1, 0.35),
        "amber_e": mk("AmberBeacon", (0.89, 0.43, 0.04, 1), 0.0, 0.2, 1.2),
    }


def render(asset_id, builder, size):
    H.clear_scene()
    m = make_mats()
    w, h = builder(m)
    H.setup_camera_and_lighting(w, h)
    px = size * SS
    H.configure_render(px, px, use_freestyle=False)
    bpy.context.scene.cycles.samples = 32
    SCENES.mkdir(parents=True, exist_ok=True)
    RAW.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SCENES / f"{asset_id}.blend"))
    bpy.context.scene.render.filepath = str(RAW / f"{asset_id}.png")
    bpy.ops.render.render(write_still=True)
    bpy.context.scene.view_layers[0].material_override = H.make_normal_override_mat()
    bpy.context.scene.cycles.samples = 8
    bpy.context.scene.render.filepath = str(RAW / f"{asset_id}_normal.png")
    bpy.ops.render.render(write_still=True)
    print(f"[Blender] {asset_id} raw {px}px done")


def main():
    for a, b, s in ASSETS:
        render(a, b, s)
    print("DOCKING ASSETS RAW RENDERED")


if __name__ == "__main__":
    main()


