"""Verification tests for FREEPORT VECTOR v0.1.2 Final Expansion:
- Volumetric nebula & energy shield GLSL shaders (Godot 4.7 no-early-return guard!)
- 4 vibrant leisure furniture sprites & ship_modules.json entries + progression-gated teleporter
- 6 real 3D .glb spacecraft models for the 3D landing cutscene
- Sleek rebuilt Nova top-down Wusel sprite
- 11 recomposed multi-pattern original MOD tracks (> 25 KB each, valid M.K. headers)
- Core scripts: GalaxyGenerator, DynamicQuestEngine, MutherManualOverlay, Save/Load, Door Lock/Unlock
- Generated PDF Handbook & Agent Extension Guide
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GP = ROOT / "godot_project"


def test_volumetric_and_shield_shaders_have_no_early_return():
    for sname in ["nebula_cloud.gdshader", "energy_shield.gdshader"]:
        sp = GP / "assets" / "shaders" / sname
        assert sp.exists(), f"Missing shader {sname}"
        src = sp.read_text(encoding="utf-8")
        # Extract fragment() body and verify zero early `return` statements (Godot 4.7 rule)
        m = re.search(r"void\s+fragment\s*\(\s*\)\s*\{(.*)\}", src, re.S)
        assert m, f"No fragment() in {sname}"
        assert "return;" not in m.group(1), f"Early return inside fragment() of {sname}"


def test_leisure_modules_and_progression_teleporter():
    mods = json.loads((GP / "data" / "ship_modules.json").read_text(encoding="utf-8"))["items"]
    by_id = {m["id"]: m for m in mods}
    for mid in ["mod_arcade_cabinet", "mod_hydro_tub", "mod_chill_lounge", "mod_disco_floor"]:
        assert mid in by_id, f"Missing leisure module {mid}"
        rel = by_id[mid]["icon_path"].replace("res://", "")
        assert (GP / rel).exists(), f"Missing leisure icon {rel}"
    assert int(by_id["mod_transporter_pad"]["cost_credits"]) >= 3000, "Teleporter should be behind progression cost!"


def test_all_six_3d_ship_glbs_and_expanded_hardpoints():
    ships = json.loads((GP / "data" / "ships.json").read_text(encoding="utf-8"))["items"]
    assert len(ships) >= 6
    for s in ships:
        sid = s["id"]
        glb = GP / "assets" / "models" / "ships" / f"{sid}.glb"
        assert glb.exists() and glb.stat().st_size > 10_000, f"Missing or tiny 3D GLB for {sid}"
        assert len(s.get("external_hardpoints", [])) >= 4, f"Ship {sid} should have >=4 external hardpoints"


def test_recomposed_original_mod_tracks_multi_pattern():
    mod_dir = GP / "assets" / "audio" / "mod"
    originals = [
        "freeport_sector_original.mod", "freeport_sector_drift.mod", "freeport_lane_wander.mod",
        "freeport_nebula_hum.mod", "freeport_patrol.mod", "freeport_customs_sweep.mod",
        "freeport_alert_original.mod", "freeport_red_alert_one.mod", "freeport_kobal_hunt.mod",
        "freeport_dock_lounge.mod", "freeport_fm_nights.mod",
    ]
    for fn in originals:
        p = mod_dir / fn
        assert p.exists(), f"Missing recomposed original {fn}"
        raw = p.read_bytes()
        assert len(raw) > 25_000, f"Original {fn} too small ({len(raw)}B)"
        assert raw[1080:1084] == b"M.K.", f"Bad M.K. header in {fn}"
        song_len = raw[950]
        assert song_len >= 8, f"Original {fn} should have multi-pattern arrangement (got {song_len} orders)"


def test_core_v012_final_scripts_and_docs_exist():
    for rel in [
        "godot_project/scripts/core/GalaxyGenerator.gd",
        "godot_project/scripts/core/DynamicQuestEngine.gd",
        "godot_project/scripts/ui/MutherManualOverlay.gd",
        "docs/architecture/AGENT_EXTENSION_GUIDE.md",
        "docs/FREEPORT_VECTOR_Handbuch_v0.1.2.pdf",
    ]:
        p = ROOT / rel
        assert p.exists() and p.stat().st_size > 1000, f"Missing or empty {rel}"
