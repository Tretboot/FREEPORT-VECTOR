# -*- coding: utf-8 -*-
"""FREEPORT VECTOR — Model Lab v2: refined + new ship hulls, interiors, GLB exports, turntables.

Builds (all NEW files; originals in assets/models/ships stay untouched):
  * sc_wren_1_v2        — refined SS Zaenkoenig-1 starter courier (+ interior w/ hidden double-floor hold)
  * npc_cpc_patrol      — NEW CPC customs patrol corvette with scan beam (intro film "Found on Vespera-IV")
  * mv_kestrel_7_v2     — refined iconic asymmetric courier-freighter
  * fv_albatross_heavy_v2 — refined heavy tug
  * sv_vanguard_gunship_v2 — refined antagonist boarding corvette (Kobal-Kartell)
  * sc_dart_viper_v2    — refined delta smuggler corvette
  * mv_leviathan_hauler_v2 — refined long-haul carrier
  * fg_bulk_hauler      — NEW Frachtfuehrer-Gilde bulk hauler with COLOR-CODED cargo decks
  * interiors: wren (hero, hidden hold), dart + kestrel (modular)

Run:
  G:\\Tools\\Blender\\blender.exe --background --python blender_assets\\scripts\\model_lab_v2\\build_ships_v2.py
"""
from __future__ import annotations

import math
import random
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from common import (  # noqa: E402
    OUT_GLB_SHIPS, OUT_GLB_INTERIORS, OUT_BLEND,
    bench, palette, box, cyl, cone, sphere, slab, greebles, pipe_run,
    engine_nozzle, antenna_mast, crate, hull_plating,
    render_turntable, save_blend, export_glb, clear_scene,
)

RNG = random.Random(20261230)


# ================================================================ hull helpers
def _stripe(name, x0, x1, y, z, mats, color="amber", w=0.18, h=0.05):
    box(name, ((x0 + x1) / 2, y, z), (x1 - x0, w, h), mats[color])


# ================================================================ 1) WREN v2
def build_wren_v2(m):
    """SS Zaenkoenig-1: compact diamond courier, cozy cockpit, hidden double-floor hold."""
    rng = random.Random(11)
    hull = [(8.2, 0), (5.2, 2.6), (1.0, 4.4), (-5.8, 4.0), (-8.0, 2.2),
            (-8.0, -2.2), (-5.8, -4.0), (1.0, -4.4), (5.2, -2.6)]
    slab("wren_hull", hull, 0.0, 1.4, m["titan"], cap_bevel=True)
    top = [(x * 0.74 + 0.6, y * 0.70) for x, y in hull]
    slab("wren_top", top, 1.4, 2.15, m["titan_cool"], cap_bevel=True)
    hull_plating("wren_plate", rng, hull, 2.15, m, density=0.14)

    # cockpit canopy (cozy, forward-top)
    box("wren_cockpit_frame", (4.9, 0, 2.1), (2.7, 2.2, 0.5), m["navy"])
    box("wren_canopy", (4.9, 0, 2.42), (2.3, 1.8, 0.55), m["glass"])
    box("wren_canopy_spine", (4.9, 0, 2.72), (2.4, 0.16, 0.1), m["gun"])

    # dorsal spine + greebles
    box("wren_spine", (-1.2, 0, 2.28), (6.4, 0.7, 0.28), m["steel"])
    greebles("wren", rng, -6.5, -2.6, 2.15, 5.0, 5.2, 22, m)
    greebles("wren_f", rng, 1.6, -1.4, 2.15, 2.4, 2.8, 6, m, hmax=0.35)

    # squadron stripes (asymmetric: port amber, stbd cyan)
    _stripe("wren_stripe_p", -5.4, 2.6, 3.1, 1.46, m, "amber")
    _stripe("wren_stripe_s", -4.2, 3.4, -3.1, 1.46, m, "cyan")

    # stern reactor block + 3 nozzles
    box("wren_reactor", (-8.4, 0, 1.0), (1.6, 4.6, 1.7), m["steel"])
    greebles("wren_reac", rng, -9.0, -1.9, 1.85, 1.4, 3.8, 8, m, hmax=0.4)
    engine_nozzle("wren_n_c", (-9.6, 0, 0.95), 0.85, 1.6, m)
    engine_nozzle("wren_n_p", (-9.3, 1.6, 1.35), 0.5, 1.1, m)
    engine_nozzle("wren_n_s", (-9.3, -1.6, 1.35), 0.5, 1.1, m)

    # external mag-clamp cargo pods (2 hardpoints per ships.json, asymmetric loads)
    crate("wren_clamp_p", (-1.0, 5.0, 0.9), (2.6, 1.5, 1.4), m, trim=m["amber"])
    box("wren_clamp_arm_p", (-1.0, 4.1, 0.9), (0.5, 1.2, 0.5), m["gun"])
    crate("wren_clamp_s", (1.4, -5.0, 0.9), (2.2, 1.3, 1.2), m, trim=m["cyan"])
    box("wren_clamp_arm_s", (1.4, -4.1, 0.9), (0.5, 1.1, 0.5), m["gun"])

    # HIDDEN double-floor hold: belly hatch with amber seam + counter-indicated bolts
    box("wren_belly", (0.6, 0, -0.06), (4.6, 2.7, 0.16), m["titan_cool"])
    _stripe("wren_hatch_a", -1.7, 2.9, 1.32, -0.10, m, "amber", w=0.10, h=0.10)
    _stripe("wren_hatch_b", -1.7, 2.9, -1.32, -0.10, m, "amber", w=0.10, h=0.10)
    box("wren_hatch_c", (-1.72, 0, -0.10), (0.10, 2.7, 0.10), m["amber"])
    box("wren_hatch_d", (2.92, 0, -0.10), (0.10, 2.7, 0.10), m["amber"])
    for i, (bx, by) in enumerate([(-1.4, 1.0), (2.6, 1.0), (-1.4, -1.0), (2.6, -1.0)]):
        cyl(f"wren_bolt{i}", (bx, by, -0.16), 0.09, 0.10, m["gun"], verts=8)

    # antennas, nav lights, docking collar lug
    antenna_mast("wren_ant_p", (-4.6, 2.4, 2.15), 1.6, m, "amber")
    antenna_mast("wren_ant_s", (-6.2, -1.8, 2.15), 1.1, m, "cyan")
    sphere("wren_nav_p", (2.0, 4.35, 1.5), 0.12, m["cyan"])
    sphere("wren_nav_s", (2.0, -4.35, 1.5), 0.12, m["magenta"])
    cyl("wren_lug", (7.4, 0, 1.1), 0.35, 0.5, m["steel"], rot=(0, math.pi / 2, 0), verts=12)
    pipe_run("wren_pipe1", (-7.5, 2.9, 1.6), (3.0, 3.4, 1.6), 0.07, m["gun"])
    pipe_run("wren_pipe2", (-7.5, -2.9, 1.6), (3.0, -3.4, 1.6), 0.07, m["gun"])


# ================================================================ 2) CPC PATROL (NEW)
def build_cpc_patrol(m):
    """CPC customs patrol corvette — scan-beam ship for 'Found on Vespera-IV'."""
    rng = random.Random(22)
    hull = [(10.2, 0.6), (4.0, 4.6), (-2.0, 5.4), (-8.6, 3.6), (-9.6, 0.4),
            (-8.6, -3.4), (-2.0, -5.0), (4.0, -4.4)]
    slab("cpc_hull", hull, 0.0, 1.8, m["white"], cap_bevel=True)
    top = [(x * 0.72 - 0.4, y * 0.66) for x, y in hull]
    slab("cpc_top", top, 1.8, 2.6, m["titan"], cap_bevel=True)
    hull_plating("cpc_plate", rng, hull, 2.6, m, density=0.12)

    # CPC livery: navy band + amber customs stripe
    _stripe("cpc_band", -6.5, 5.5, 3.6, 1.86, m, "navy", w=0.5, h=0.06)
    _stripe("cpc_stripe", -6.5, 5.5, 3.05, 1.86, m, "amber", w=0.16, h=0.06)
    _stripe("cpc_band_s", -6.5, 5.5, -3.5, 1.86, m, "navy", w=0.5, h=0.06)
    _stripe("cpc_stripe_s", -6.5, 5.5, -2.95, 1.86, m, "amber", w=0.16, h=0.06)

    # bow scanner housing + SCAN BEAM (amber, emissive cone)
    box("cpc_scanner_house", (6.8, 0.4, 1.0), (2.6, 1.8, 1.2), m["navy"])
    cone("cpc_scan_lens", (8.4, 0.4, 0.9), 0.55, 0.15, 1.2, m["amber"], rot=(0, math.pi / 2, 0))
    cone("cpc_scan_beam", (12.4, 0.4, 0.4), 0.25, 2.6, 7.0,
         m["amber"], rot=(0, math.pi / 2 + 0.10, 0))
    # ventral scan emitter
    cone("cpc_ventral_emitter", (3.2, 0, -0.5), 0.7, 0.2, 1.0, m["amber"], rot=(math.pi, 0, 0))

    # rotating dorsal scanner dish
    cyl("cpc_dish_base", (-1.0, 0.4, 2.75), 0.5, 0.5, m["steel"], verts=12)
    dish = cyl("cpc_dish", (-1.0, 0.4, 3.25), 1.0, 0.16, m["titan_cool"],
               rot=(math.radians(18), 0, 0), verts=16)
    sphere("cpc_dish_eye", (-1.0, 0.62, 3.42), 0.16, m["cyan"])

    # Frankenstein asymmetry: oversized port container block + mismatched starboard patch
    box("cpc_port_block", (-4.0, 5.2, 1.4), (4.6, 2.0, 2.2), m["titan_cool"])
    greebles("cpc_pb", rng, -6.1, 4.4, 2.5, 4.2, 1.6, 8, m, hmax=0.4)
    box("cpc_stbd_patch", (-3.0, -4.6, 1.9), (3.0, 1.4, 0.3), m["steel"], rot=(0, 0, math.radians(-6)))
    _stripe("cpc_port_stripe", -6.1, -1.9, 5.2, 2.56, m, "amber", w=0.3)

    # bridge pod, airlock, greebles
    box("cpc_bridge", (2.6, -0.8, 2.95), (2.4, 1.6, 0.8), m["navy"])
    box("cpc_bridge_glass", (3.4, -0.8, 3.05), (1.0, 1.3, 0.5), m["glass"])
    greebles("cpc", rng, -7.5, -2.2, 2.6, 6.5, 4.4, 20, m)
    cyl("cpc_airlock", (-6.5, -3.9, 1.4), 0.55, 0.3, m["amber"], rot=(math.radians(90), 0, math.radians(-35)), verts=12)

    # twin rectangular engine pods
    for sy, tag in ((2.6, "p"), (-2.6, "s")):
        box(f"cpc_pod_{tag}", (-9.8, sy, 1.1), (2.4, 1.5, 1.5), m["steel"])
        engine_nozzle(f"cpc_n_{tag}", (-11.2, sy, 1.1), 0.62, 1.2, m)
    antenna_mast("cpc_ant", (0.8, -1.6, 2.6), 1.4, m, "amber")
    sphere("cpc_nav_p", (0.0, 5.3, 2.2), 0.13, m["cyan"])
    sphere("cpc_nav_s", (0.0, -4.9, 2.2), 0.13, m["magenta"])


# ================================================================ 3) KESTREL v2
def build_kestrel_v2(m):
    """MV Kestrel-7: iconic asymmetric courier-freighter, offset container spine."""
    rng = random.Random(33)
    hull = [(11.5, 1.2), (6.0, 4.8), (-1.0, 6.2), (-9.0, 5.0), (-11.8, 2.0),
            (-11.2, -2.6), (-4.0, -5.6), (3.0, -5.0), (8.5, -2.4)]
    slab("kes_hull", hull, 0.0, 1.6, m["titan"], cap_bevel=True)
    top = [(x * 0.7 - 0.5, y * 0.62 + 0.6) for x, y in hull]
    slab("kes_top", top, 1.6, 2.3, m["titan_cool"], cap_bevel=True)
    hull_plating("kes_plate", rng, hull, 2.3, m, density=0.11)

    # OFFSET port container spine (3 mismatched containers)
    spine_y = 3.4
    for i, (cx, ln, trimc) in enumerate([(-6.5, 4.5, "amber"), (-1.2, 5.5, "cyan"), (4.0, 4.0, "steel")]):
        c = crate(f"kes_box{i}", (cx, spine_y, 3.1), (ln, 2.6, 1.7), m, trim=m[trimc])
        greebles(f"kes_box{i}g", rng, cx - ln / 2 + 0.3, spine_y - 0.9, 3.95, ln - 0.6, 1.8, 4, m, hmax=0.3)
    pipe_run("kes_spine_rail", (-9.2, spine_y, 2.35), (6.4, spine_y, 2.35), 0.09, m["gun"])

    # starboard mismatched armor patches (frankenstein look)
    for i, (px, py, rot) in enumerate([(-5.5, -3.6, -14), (0.5, -4.4, -8), (5.0, -2.8, 5)]):
        box(f"kes_patch{i}", (px, py, 1.72), (3.4, 1.8, 0.24),
            m[("steel", "navy", "titan_cool")[i]], rot=(0, 0, math.radians(rot)))

    # cockpit pod offset STARBOARD (asymmetry!)
    box("kes_cockpit", (7.6, -2.0, 2.1), (2.6, 1.9, 0.9), m["navy"])
    box("kes_canopy", (7.9, -2.0, 2.45), (1.9, 1.5, 0.5), m["glass"])

    # stern: one BIG + two small drives
    box("kes_stern", (-11.4, 0.6, 1.2), (1.8, 5.6, 2.0), m["steel"])
    engine_nozzle("kes_n_big", (-12.6, 0.6, 1.2), 1.05, 1.8, m)
    engine_nozzle("kes_n_p", (-12.2, 3.2, 1.8), 0.45, 0.9, m)
    engine_nozzle("kes_n_s", (-12.2, -1.8, 1.8), 0.45, 0.9, m)

    greebles("kes", rng, -8.0, -2.4, 2.3, 9.0, 4.4, 22, m)
    _stripe("kes_stripe", -7.0, 4.0, -1.4, 2.36, m, "amber", w=0.22)
    antenna_mast("kes_ant1", (2.0, 0.5, 2.3), 1.7, m, "cyan")
    antenna_mast("kes_ant2", (-9.5, -1.0, 2.3), 1.0, m, "amber")
    sphere("kes_nav_p", (0.0, 6.1, 1.8), 0.13, m["cyan"])
    sphere("kes_nav_s", (0.0, -5.5, 1.8), 0.13, m["magenta"])
    cyl("kes_docklug", (10.6, 1.0, 1.2), 0.4, 0.6, m["steel"], rot=(0, math.pi / 2, 0), verts=12)


# ================================================================ 4) ALBATROSS v2
def build_albatross_v2(m):
    """FV Albatros-Mk.IV: heavy industrial twin-nacelle tug."""
    rng = random.Random(44)
    hull = [(10.0, 0), (6.0, 5.0), (-2.0, 7.0), (-9.5, 5.6), (-12.0, 2.4),
            (-12.0, -2.4), (-9.5, -5.6), (-2.0, -7.0), (6.0, -5.0)]
    slab("alb_hull", hull, 0.0, 2.0, m["titan"], cap_bevel=True)
    top = [(x * 0.66 - 0.6, y * 0.58) for x, y in hull]
    slab("alb_top", top, 2.0, 2.9, m["titan_cool"], cap_bevel=True)
    hull_plating("alb_plate", rng, hull, 2.9, m, density=0.10)

    # twin nacelles on pylons
    for sy, tag in ((6.4, "p"), (-6.4, "s")):
        box(f"alb_pylon_{tag}", (-3.0, sy * 0.72, 1.6), (7.0, 1.2, 1.2), m["steel"])
        cyl(f"alb_nac_{tag}", (-4.5, sy, 1.4), 1.7, 9.0, m["titan_cool"], rot=(0, math.pi / 2, 0), verts=18)
        cyl(f"alb_nac_ring{tag}a", (-1.5, sy, 1.4), 1.85, 0.4, m["amber"], rot=(0, math.pi / 2, 0), verts=18)
        cyl(f"alb_nac_ring{tag}b", (-7.5, sy, 1.4), 1.85, 0.4, m["navy"], rot=(0, math.pi / 2, 0), verts=18)
        engine_nozzle(f"alb_n_{tag}", (-9.4, sy, 1.4), 1.15, 1.8, m)
        greebles(f"alb_nacg{tag}", rng, -8.5, sy - 1.2, 3.05, 8.0, 2.4, 6, m, hmax=0.3)

    # forward cargo deck (heavy greeble yard) + tow hardpoint
    greebles("alb", rng, -8.0, -3.4, 2.9, 9.0, 6.8, 28, m)
    box("alb_tow_base", (7.5, 0, 2.6), (2.6, 2.2, 1.2), m["steel"])
    cyl("alb_tow_magnet", (9.4, 0, 2.2), 1.0, 0.7, m["gun"], rot=(0, math.pi / 2, 0), verts=16)
    cyl("alb_tow_ring", (9.8, 0, 2.2), 1.1, 0.2, m["amber"], rot=(0, math.pi / 2, 0), verts=16)

    # cockpit band high-forward
    box("alb_bridge", (4.8, 1.2, 3.3), (2.6, 2.4, 1.0), m["navy"])
    box("alb_bridge_glass", (5.9, 1.2, 3.35), (0.8, 2.0, 0.6), m["glass"])
    # stern work-light bar (amber)
    box("alb_worklight", (-11.6, 0, 2.4), (0.3, 3.6, 0.25), m["amber"])
    antenna_mast("alb_ant", (0.0, -2.0, 2.9), 1.5, m, "cyan")
    sphere("alb_nav_p", (-2.0, 7.0, 2.2), 0.14, m["cyan"])
    sphere("alb_nav_s", (-2.0, -7.0, 2.2), 0.14, m["magenta"])
    pipe_run("alb_pipe1", (-10.0, 4.2, 2.2), (4.0, 5.2, 2.2), 0.09, m["gun"])
    pipe_run("alb_pipe2", (-10.0, -4.2, 2.2), (4.0, -5.2, 2.2), 0.09, m["gun"])


# ================================================================ 5) VANGUARD v2
def build_vanguard_v2(m):
    """SV Korsar-Mk.II: Kobal-Kartell boarding corvette — magenta accents, boarding claws."""
    rng = random.Random(55)
    hull = [(11.0, 0), (5.0, 3.8), (-3.0, 5.2), (-10.0, 3.4), (-11.5, 0),
            (-10.0, -3.4), (-3.0, -5.2), (5.0, -3.8)]
    slab("van_hull", hull, 0.0, 1.7, m["navy"], cap_bevel=True)
    top = [(x * 0.7 - 0.5, y * 0.64) for x, y in hull]
    slab("van_top", top, 1.7, 2.5, m["gun"], cap_bevel=True)
    hull_plating("van_plate", rng, hull, 2.5, m, density=0.12)

    # ram prow with boarding clamps (two articulated arms)
    cone("van_prow", (11.6, 0, 0.9), 0.9, 0.05, 3.0, m["steel"], rot=(0, math.pi / 2, 0), verts=4)
    for sy, tag in ((2.2, "p"), (-2.2, "s")):
        box(f"van_claw_upper_{tag}", (8.2, sy, 1.6), (2.6, 0.5, 0.5), m["steel"], rot=(0, math.radians(-18), 0))
        box(f"van_claw_lower_{tag}", (9.4, sy, 0.7), (1.8, 0.4, 0.4), m["gun"], rot=(0, math.radians(24), 0))
        sphere(f"van_claw_pivot_{tag}", (7.0, sy, 1.9), 0.28, m["magenta"])

    # magenta cartel accents + hull scars (dark patch plates)
    _stripe("van_stripe_p", -8.0, 6.0, 2.4, 2.56, m, "magenta", w=0.2)
    _stripe("van_stripe_s", -8.0, 6.0, -2.4, 2.56, m, "magenta", w=0.2)
    for i, (px, py) in enumerate([(-4.0, 3.0), (1.0, -3.4), (5.5, 1.8)]):
        box(f"van_scar{i}", (px, py, 2.52), (1.6, 0.9, 0.05), m["ink"], rot=(0, 0, rng.uniform(-0.5, 0.5)))

    # dorsal boarding turret
    cyl("van_turret_base", (-1.5, 0, 2.65), 0.8, 0.5, m["steel"], verts=12)
    box("van_turret", (-1.5, 0, 3.15), (1.6, 1.0, 0.7), m["gun"])
    cyl("van_turret_barl", (0.1, 0.25, 3.15), 0.09, 2.4, m["ink"], rot=(0, math.pi / 2, 0), verts=8)
    cyl("van_turret_barr", (0.1, -0.25, 3.15), 0.09, 2.4, m["ink"], rot=(0, math.pi / 2, 0), verts=8)

    # bridge + greebles + drives
    box("van_bridge", (4.6, 0.6, 2.85), (2.2, 1.6, 0.7), m["gun"])
    box("van_bridge_glass", (5.4, 0.6, 2.9), (0.7, 1.3, 0.4), m["magenta"])
    greebles("van", rng, -9.0, -2.0, 2.5, 7.0, 4.0, 20, m)
    engine_nozzle("van_n_p", (-12.0, 1.5, 1.0), 0.8, 1.5, m)
    engine_nozzle("van_n_s", (-12.0, -1.5, 1.0), 0.8, 1.5, m)
    antenna_mast("van_ant", (-6.0, -1.4, 2.5), 1.3, m, "magenta")
    sphere("van_nav_p", (-3.0, 5.1, 1.9), 0.13, m["magenta"])
    sphere("van_nav_s", (-3.0, -5.1, 1.9), 0.13, m["magenta"])


# ================================================================ 6) DART VIPER v2
def build_dart_v2(m):
    """SC Dart-9: sleek delta-wing smuggler corvette."""
    rng = random.Random(66)
    hull = [(11.5, 0), (2.0, 1.8), (-3.0, 6.2), (-6.5, 6.4), (-5.0, 2.0),
            (-8.5, 1.2), (-8.5, -1.2), (-5.0, -2.0), (-6.5, -6.4), (-3.0, -6.2), (2.0, -1.8)]
    slab("dart_hull", hull, 0.2, 1.3, m["navy"], cap_bevel=True)
    core = [(8.0, 0), (3.0, 1.6), (-6.0, 1.4), (-7.5, 0), (-6.0, -1.4), (3.0, -1.6)]
    slab("dart_core", core, 1.3, 2.0, m["titan_cool"], cap_bevel=True)
    hull_plating("dart_plate", rng, hull, 1.3, m, density=0.09)

    # wingtip pods + stripes
    for sy, tag, acc in ((6.3, "p", "cyan"), (-6.3, "s", "amber")):
        cyl(f"dart_pod_{tag}", (-4.8, sy, 1.0), 0.5, 3.2, m["steel"], rot=(0, math.pi / 2, 0), verts=12)
        sphere(f"dart_podtip_{tag}", (-3.2, sy, 1.0), 0.42, m[acc])
        _stripe(f"dart_edge_{tag}", -5.6, -3.2, sy * 0.72, 1.36, m, acc, w=0.16)

    # slim canopy
    box("dart_canopy", (4.6, 0, 1.9), (2.6, 1.1, 0.5), m["glass"])
    box("dart_canopy_frame", (4.6, 0, 1.65), (3.0, 1.5, 0.3), m["gun"])

    # stealth underside panels + secret-hold seam (starboard wing, per ships.json K tiles)
    for i, (px, py) in enumerate([(-1.0, 2.8), (0.5, -2.8), (-2.5, 0)]):
        box(f"dart_belly{i}", (px, py, 0.16), (2.2, 1.4, 0.06), m["gun"])
    _stripe("dart_secret", -3.4, -0.4, -3.6, 1.36, m, "amber", w=0.08, h=0.04)

    greebles("dart", rng, -4.5, -1.0, 2.0, 5.5, 2.0, 10, m, hmax=0.35)
    engine_nozzle("dart_n", (-9.0, 0, 0.8), 0.85, 1.6, m)
    antenna_mast("dart_ant", (-1.0, 0.8, 2.0), 1.0, m, "cyan")
    sphere("dart_nav_p", (-3.0, 6.2, 1.4), 0.11, m["cyan"])
    sphere("dart_nav_s", (-3.0, -6.2, 1.4), 0.11, m["magenta"])


# ================================================================ 7) LEVIATHAN v2
def build_leviathan_v2(m):
    """MV Mastodon-8: long-haul carrier — keel + deck crate rows + 4-drive cluster."""
    rng = random.Random(77)
    hull = [(15.0, 0), (10.0, 4.2), (0.0, 5.6), (-11.0, 5.2), (-15.5, 2.6),
            (-15.5, -2.6), (-11.0, -5.2), (0.0, -5.6), (10.0, -4.2)]
    slab("lev_keel", hull, 0.0, 1.8, m["titan"], cap_bevel=True)
    box("lev_spine", (0.0, 0, 2.15), (22.0, 2.0, 0.7), m["steel"])
    hull_plating("lev_plate", rng, hull, 1.8, m, density=0.08)

    # deck crate rows — mixed cargo colors (Gilde-standard)
    deck_colors = ["amber", "cyan", "steel", "amber", "navy", "cyan", "amber"]
    x = -9.5
    for i, col in enumerate(deck_colors):
        ln = rng.uniform(2.2, 3.4)
        c = crate(f"lev_c{i}", (x + ln / 2, 0, 3.1), (ln, 3.4, 1.3), m, trim=m[col])
        # side marker lamps
        box(f"lev_lamp{i}", (x + ln / 2, 1.9, 3.3), (0.3, 0.12, 0.3), m[col])
        x += ln + 0.7
        if x > 9.0:
            break

    # forward command tower (offset starboard — asymmetry)
    box("lev_tower", (11.5, -1.6, 2.9), (3.4, 2.6, 2.2), m["titan_cool"])
    box("lev_tower_glass", (12.9, -1.6, 3.2), (0.7, 2.0, 0.7), m["glass"])
    antenna_mast("lev_ant", (11.0, -1.6, 4.0), 1.8, m, "cyan")

    # stern engine block: 2x2 cluster
    box("lev_engine_block", (-15.8, 0, 1.4), (1.4, 6.4, 2.4), m["steel"])
    for sy in (2.2, -2.2):
        for sz in (2.0, 0.7):
            engine_nozzle(f"lev_n_{sy}_{sz}", (-16.9, sy, sz), 0.62, 1.2, m)
    greebles("lev", rng, -13.0, -2.6, 1.8, 4.0, 5.2, 12, m)
    _stripe("lev_stripe", -12.0, 8.0, 3.6, 1.86, m, "amber", w=0.24)
    sphere("lev_nav_p", (0.0, 5.5, 2.0), 0.15, m["cyan"])
    sphere("lev_nav_s", (0.0, -5.5, 2.0), 0.15, m["magenta"])


# ================================================================ 8) BULK HAULER (NEW, color decks)
def build_bulk_hauler(m):
    """FG 'Chromatic' bulk hauler — Frachtfuehrer-Gilde color-coded cargo decks."""
    rng = random.Random(88)
    # central spine hull
    hull = [(12.5, 0), (8.0, 2.8), (-9.5, 3.2), (-12.5, 1.4),
            (-12.5, -1.4), (-9.5, -3.2), (8.0, -2.8)]
    slab("bh_spine", hull, 0.6, 2.4, m["titan"], cap_bevel=True)

    # 5 color-coded cargo decks flanking the spine (port/starboard alternating)
    decks = [
        # (x_center, y, length, width, color-key, label)
        (-8.0, 5.6, 4.6, 4.4, "cyan", "KUEHL"),      # refrigerated — cyan
        (-2.6, 5.6, 4.6, 4.4, "amber", "ERZ"),       # ore — amber
        (2.8, 5.6, 4.6, 4.4, "magenta", "GEFAHR"),   # hazardous — magenta
        (8.0, 5.6, 4.4, 4.4, "titan_cool", "NEUTRAL"),
        (-5.4, -5.6, 5.6, 4.4, "amber", "ERZ"),
        (0.6, -5.6, 5.2, 4.4, "navy", "LEER"),       # empty slot — dark navy
        (6.4, -5.6, 4.4, 4.4, "cyan", "KUEHL"),
    ]
    for i, (cx, cy, ln, wd, col, label) in enumerate(decks):
        # dock frame (gunmetal) + colored cargo block + colored trim rails + label lamp
        box(f"bh_frame{i}", (cx, cy, 1.7), (ln + 0.5, wd + 0.5, 0.5), m["gun"])
        box(f"bh_deck{i}", (cx, cy, 2.6), (ln, wd, 1.6), m[col])
        box(f"bh_railA{i}", (cx, cy + wd / 2, 3.45), (ln, 0.18, 0.14), m[col])
        box(f"bh_railB{i}", (cx, cy - wd / 2, 3.45), (ln, 0.18, 0.14), m[col])
        box(f"bh_lamp{i}", (cx, cy + (wd / 2 + 0.2) * (1 if cy > 0 else -1), 3.0),
            (0.7, 0.12, 0.5), m[col])
        greebles(f"bh_dg{i}", rng, cx - ln / 2 + 0.4, cy - wd / 2 + 0.4, 3.4,
                 ln - 0.8, wd - 0.8, 3, m, hmax=0.3)
        # connector strut to spine
        box(f"bh_strut{i}", (cx, (3.0 if cy > 0 else -3.0), 1.7), (1.0, 1.6, 0.5), m["steel"])

    # gantry crane along the spine
    for gx in (-6.0, 4.0):
        box(f"bh_crane_leg{gx}", (gx, 0, 3.6), (0.5, 5.6, 2.4), m["steel"])
    box("bh_crane_beam", (-1.0, 0, 4.9), (11.0, 0.7, 0.5), m["amber"])
    box("bh_crane_trolley", (1.5, 0, 4.5), (1.2, 1.0, 0.5), m["gun"])
    cyl("bh_crane_cable", (1.5, 0, 3.7), 0.05, 1.2, m["ink"], verts=6)

    # offset cockpit (Frankenstein): high starboard-forward pod
    box("bh_cockpit", (10.2, -2.0, 3.0), (2.6, 2.0, 1.2), m["navy"])
    box("bh_canopy", (10.9, -2.0, 3.2), (1.2, 1.6, 0.6), m["glass"])
    cyl("bh_docklug", (12.6, 0, 1.6), 0.5, 0.8, m["steel"], rot=(0, math.pi / 2, 0), verts=12)

    # engine bank
    box("bh_engine_block", (-12.8, 0, 1.6), (1.2, 4.6, 2.0), m["steel"])
    for sy in (1.4, -1.4):
        engine_nozzle(f"bh_n_{sy}", (-13.8, sy, 1.6), 0.75, 1.4, m)
    greebles("bh_spineg", rng, -11.5, -1.8, 2.4, 6.0, 3.6, 10, m, hmax=0.35)
    antenna_mast("bh_ant", (7.0, 1.2, 2.4), 1.4, m, "amber")
    sphere("bh_nav_p", (-9.0, 3.2, 2.6), 0.13, m["cyan"])
    sphere("bh_nav_s", (-9.0, -3.2, 2.6), 0.13, m["magenta"])


# ================================================================ INTERIORS
def _interior_shell(m, L, W, wall_h=2.4):
    """Floor + perimeter walls with a doorway gap; returns nothing."""
    box("int_floor", (0, 0, 0.1), (L, W, 0.2), m["navy"])
    # floor deck plates
    rng = random.Random(7)
    for i in range(int(L * W / 14)):
        px = rng.uniform(-L / 2 + 1, L / 2 - 1)
        py = rng.uniform(-W / 2 + 1, W / 2 - 1)
        box(f"int_plate{i}", (px, py, 0.22), (rng.uniform(1.0, 2.2), rng.uniform(0.8, 1.6), 0.04),
            m[rng.choice(("steel", "gun", "navy"))])
    # walls (front wall has cockpit gap handled by builder)
    box("int_wall_p", (0, W / 2, wall_h / 2), (L, 0.25, wall_h), m["steel"])
    box("int_wall_s", (0, -W / 2, wall_h / 2), (L, 0.25, wall_h), m["steel"])
    box("int_wall_aft", (-L / 2, 0, wall_h / 2), (0.25, W, wall_h), m["steel"])
    # ceiling light strips
    for ly in (-W / 4, W / 4):
        box(f"int_light_{ly}", (0, ly, wall_h - 0.1), (L * 0.85, 0.14, 0.06), m["amber"])


def _cockpit_module(m, x, W):
    """Helm console + 2 seats + canopy frame at forward end (x is the bulkhead)."""
    box("int_cockpit_floor", (x + 1.6, 0, 0.22), (3.2, W * 0.8, 0.06), m["gun"])
    # helm console with cyan screens
    box("int_helm", (x + 2.4, 0, 0.75), (0.7, W * 0.55, 0.7), m["steel"])
    for sy in (-W * 0.16, 0, W * 0.16):
        box(f"int_screen_{sy}", (x + 2.05, sy, 1.0), (0.06, W * 0.12, 0.4), m["cyan"])
    # pilot + copilot seats
    for sy in (-0.9, 0.9):
        box(f"int_seat_{sy}", (x + 0.9, sy, 0.55), (0.6, 0.6, 0.7), m["navy"])
        box(f"int_seatback_{sy}", (x + 0.55, sy, 0.95), (0.18, 0.6, 0.75), m["navy"])
    # canopy frame + glass roof
    box("int_canopy_frame", (x + 2.2, 0, 2.1), (2.6, W * 0.7, 0.15), m["gun"])
    box("int_canopy_glass", (x + 2.2, 0, 2.0), (2.2, W * 0.6, 0.1), m["glass"])
    # forward bulkhead with door gap
    box("int_bulk_l", (x, W / 4 + W / 8, 1.2), (0.2, W / 4, 2.4), m["steel"])
    box("int_bulk_r", (x, -(W / 4 + W / 8), 1.2), (0.2, W / 4, 2.4), m["steel"])
    box("int_bulk_top", (x, 0, 2.15), (0.2, W / 2, 0.5), m["steel"])
    box("int_door_frame", (x, 0, 1.9), (0.24, W / 4, 0.12), m["amber"])


def _corridor(m, x0, x1, W):
    """Central corridor with floor guide lights + wall pipes/consoles."""
    box("int_corr_carpet", ((x0 + x1) / 2, 0, 0.24), (x1 - x0, 1.2, 0.05), m["gun"])
    n = int((x1 - x0) / 1.6)
    for i in range(n):
        lx = x0 + 0.8 + i * 1.6
        box(f"int_guide_l{i}", (lx, 0.7, 0.26), (0.22, 0.1, 0.05), m["cyan"])
        box(f"int_guide_r{i}", (lx, -0.7, 0.26), (0.22, 0.1, 0.05), m["cyan"])
    rng = random.Random(int(x1 * 10))
    for i in range(int((x1 - x0) / 2.4)):
        wx = x0 + 1.2 + i * 2.4
        side = 1 if i % 2 == 0 else -1
        if rng.random() < 0.6:  # wall console
            box(f"int_wc{i}", (wx, side * (W / 2 - 0.25), 1.2), (0.8, 0.12, 0.6), m["gun"])
            box(f"int_wcs{i}", (wx, side * (W / 2 - 0.32), 1.25), (0.5, 0.05, 0.35), m["cyan"])
        else:  # pipe cluster
            pipe_run(f"int_pipe{i}", (wx - 0.9, side * (W / 2 - 0.2), 1.9),
                     (wx + 0.9, side * (W / 2 - 0.2), 1.9), 0.06, m["gun"])


def _cargo_hold(m, x0, x1, W, color_trim, hidden=False):
    """Cargo hold with crate stacks; optional hidden double-floor (amber seam + hatch)."""
    rng = random.Random(99)
    n_stacks = max(2, int((x1 - x0) / 2.2))
    for i in range(n_stacks):
        cx = x0 + 1.1 + i * 2.2
        cy = rng.choice((-W / 4 - 0.6, W / 4 + 0.6))
        h = rng.choice((0.8, 1.2, 1.6))
        crate(f"int_crate{i}", (cx, cy, 0.2 + h / 2), (1.4, 1.4, h), m, trim=color_trim)
        if rng.random() < 0.4:
            crate(f"int_crateT{i}", (cx, cy, 0.2 + h + 0.5), (1.0, 1.0, 1.0), m, trim=color_trim)
    if hidden:
        # hidden double-floor: recessed amber-seamed panels mid-hold
        box("int_hidden_floor", ((x0 + x1) / 2, 0, 0.23), ((x1 - x0) * 0.6, 1.6, 0.06), m["steel"])
        hl = (x1 - x0) * 0.3
        box("int_hseam_a", ((x0 + x1) / 2, 0.82, 0.27), (hl * 2, 0.08, 0.03), m["amber"])
        box("int_hseam_b", ((x0 + x1) / 2, -0.82, 0.27), (hl * 2, 0.08, 0.03), m["amber"])
        cyl("int_hhandle", ((x0 + x1) / 2, 0, 0.28), 0.16, 0.05, m["gun"], verts=10)


def _reactor(m, x, W):
    cyl("int_reactor", (x, 0, 1.2), 0.9, 2.2, m["steel"], verts=16)
    for rz in (0.5, 1.2, 1.9):
        cyl(f"int_reactor_ring{rz}", (x, 0, rz), 0.98, 0.14, m["cyan"], verts=16)
    greebles("int_reactorg", random.Random(5), x - 1.4, -W / 4, 0.2, 2.8, W / 2, 6, m, hmax=0.5)


def build_interior_wren(m):
    """Hero interior: cockpit + corridor + hidden double-floor hold + reactor (16x10 grid spirit)."""
    L, W = 14.0, 7.0
    _interior_shell(m, L, W)
    _cockpit_module(m, L / 2 - 3.6, W)
    _corridor(m, -L / 2 + 3.0, L / 2 - 3.8, W)
    _cargo_hold(m, -L / 2 + 0.6, -L / 2 + 5.4, W, color_trim=m["amber"], hidden=True)
    _reactor(m, -L / 2 + 1.2, W)
    # animal cage (ships.json legend M) + bot dock (B)
    box("int_cage", (1.2, W / 2 - 0.9, 0.7), (1.2, 0.9, 1.0), m["gun"])
    box("int_cage_bars", (1.2, W / 2 - 0.9, 0.7), (1.24, 0.94, 0.9), m["glass"])
    box("int_botdock", (-1.5, -W / 2 + 0.8, 0.5), (1.0, 0.7, 0.6), m["steel"])
    box("int_botdock_lamp", (-1.5, -W / 2 + 0.8, 0.85), (0.4, 0.3, 0.08), m["cyan"])


def build_interior_generic(m, tag_seed, trim):
    """Simplified modular interior (dart/kestrel): cockpit + corridor + cargo."""
    L, W = 12.0, 6.0
    _interior_shell(m, L, W)
    _cockpit_module(m, L / 2 - 3.2, W)
    _corridor(m, -L / 2 + 2.6, L / 2 - 3.4, W)
    _cargo_hold(m, -L / 2 + 0.5, -L / 2 + 4.0, W, color_trim=trim)
    _reactor(m, -L / 2 + 1.0, W)


# ================================================================ main pipeline
SHIP_JOBS = [
    ("sc_wren_1_v2", build_wren_v2),
    ("npc_cpc_patrol", build_cpc_patrol),
    ("mv_kestrel_7_v2", build_kestrel_v2),
    ("fv_albatross_heavy_v2", build_albatross_v2),
    ("sv_vanguard_gunship_v2", build_vanguard_v2),
    ("sc_dart_viper_v2", build_dart_v2),
    ("mv_leviathan_hauler_v2", build_leviathan_v2),
    ("fg_bulk_hauler", build_bulk_hauler),
]

INTERIOR_JOBS = [
    ("sc_wren_1_v2_interior", lambda m: build_interior_wren(m)),
    ("sc_dart_viper_v2_interior", lambda m: build_interior_generic(m, 1, m["cyan"])),
    ("mv_kestrel_7_v2_interior", lambda m: build_interior_generic(m, 2, m["steel"])),
]


def run_jobs(jobs, out_dir):
    total_t0 = time.time()
    for tag, builder in jobs:
        t0 = time.time()
        clear_scene()
        m = palette()
        builder(m)
        n_obj = sum(1 for o in bpy.context.scene.objects if o.type == "MESH")
        bench(f"build {tag}: {n_obj} objects in {time.time()-t0:.1f}s")
        save_blend(tag)
        export_glb(out_dir / f"{tag}.glb")
        render_turntable(tag)
    bench(f"ALL {len(jobs)} jobs finished in {time.time()-total_t0:.1f}s total")


def main():
    bench("=== model_lab_v2 ship build START ===")
    run_jobs(SHIP_JOBS, OUT_GLB_SHIPS)
    bench("=== model_lab_v2 ship builds DONE, interiors START ===")
    run_jobs(INTERIOR_JOBS, OUT_GLB_INTERIORS)
    bench("=== model_lab_v2 ALL DONE ===")


if __name__ == "__main__":
    main()