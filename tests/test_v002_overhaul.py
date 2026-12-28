"""Verification & regression guards for the Spaceship/CharGen/Engine/Docking/Career Overhaul."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot_project"
DATA = GODOT / "data"


def test_four_redesigned_ships_and_preserved_legacy_npc_sprites() -> None:
    ships = {s["id"]: s for s in json.loads((DATA / "ships.json").read_text(encoding="utf-8"))["items"]}
    assert {"sc_wren_1", "sc_dart_viper", "mv_kestrel_7", "fv_albatross_heavy"}.issubset(ships)
    assert ships["sc_wren_1"].get("starter_ship") is True
    assert ships["sc_wren_1"].get("price_credits") == 0
    assert ships["fv_albatross_heavy"].get("price_credits", 0) > ships["mv_kestrel_7"].get("price_credits", 0) > ships["sc_dart_viper"].get("price_credits", 0) > 0

    sector_dir = GODOT / "assets" / "sprites" / "sector"
    for rel in [
        "npc_guild_courier.png", "npc_guild_courier_wreck.png",
        "npc_heavy_barge.png", "npc_heavy_barge_wreck.png",
        "npc_raider_scout.png", "npc_raider_scout_wreck.png",
    ]:
        assert (sector_dir / rel).exists(), f"Missing preserved legacy ship sprite: {rel}"


def test_swappable_mod_sample_engines_catalog_and_wiring() -> None:
    engines = json.loads((DATA / "engines.json").read_text(encoding="utf-8"))["items"]
    assert len(engines) >= 6
    mod_dir = GODOT / "assets" / "audio" / "mod"
    for ed in engines:
        assert (mod_dir / ed["mod_source"]).exists(), f"Engine {ed['id']} references missing MOD {ed['mod_source']}"
        assert ed.get("exhaust_color", "").startswith("#")
    sfx = (GODOT / "scripts" / "audio" / "ModSampleSfx.gd").read_text(encoding="utf-8")
    assert "_harvest_engine_profiles" in sfx
    assert "_build_seamless_mod_engine_loop" in sfx
    assert "func set_engine_profile" in sfx
    assert "func preview_engine_profile" in sfx


def test_chargen_bodyshapes_masks_collapsible_pronouns_and_animation() -> None:
    ap = json.loads((DATA / "appearance_presets.json").read_text(encoding="utf-8"))
    bt_ids = {b["id"] for b in ap["body_types"]}
    assert {"athletic_m", "athletic_f", "androgynous", "corpulent"}.issubset(bt_ids)

    bases = GODOT / "assets" / "portraits" / "bases"
    for k in ["body_athletic_m", "body_athletic_f", "body_androgynous", "body_corpulent"]:
        assert (bases / f"{k}.png").exists(), f"Missing portrait base {k}.png"
        assert (bases / f"{k}_mask.png").exists(), f"Missing semantic mask {k}_mask.png"

    cg = (GODOT / "scripts" / "ui" / "char_gen.gd").read_text(encoding="utf-8")
    assert "_pronouns_expanded: bool = false" in cg, "Pronouns drawer must start collapsed"
    assert "_pronoun_drawer.visible = false" in cg

    pr = (GODOT / "scripts" / "ui" / "PortraitRenderer.gd").read_text(encoding="utf-8")
    for fn in ["func set_expression", "func set_talking", "func speak_for", "_draw_expression_and_lipsync"]:
        assert fn in pr, f"PortraitRenderer missing animation hook {fn}"


def test_credits_moved_from_start_intro_to_end_credits() -> None:
    intro = (GODOT / "scripts" / "ui" / "intro_sequence.gd").read_text(encoding="utf-8")
    assert "mod_credits.json" not in intro, "Start intro must NOT spoil all 37 soundtrack credits at launch"
    ec_scene = GODOT / "scenes" / "ui" / "end_credits.tscn"
    ec_script = GODOT / "scripts" / "ui" / "end_credits.gd"
    assert ec_scene.exists() and ec_scene.stat().st_size > 100
    assert ec_script.exists()
    assert "mod_credits.json" in ec_script.read_text(encoding="utf-8")


def test_normal_career_start_and_regression_fixes() -> None:
    gs = (GODOT / "autoload" / "GameState.gd").read_text(encoding="utf-8")
    assert 'active_ship_id: String = "sc_wren_1"' in gs
    assert "var credits: int = 1200" in gs
    assert "func start_new_career" in gs

    # Docking corridor must extend OUTWARD (-a), not backward (+a) into the station!
    dc = (GODOT / "scripts" / "world" / "DockingController.gd").read_text(encoding="utf-8")
    assert "base - a * 680.0" in dc, "Docking corridor rail direction regression"
    assert "_setup_docking_ambient_lights" in dc
    assert "SCHNELLDOK" not in dc and "Manoevr" not in dc

    # Engine stereo balance must split port/starboard by Y, not X!
    se = (GODOT / "scripts" / "ship" / "ShipEntity.gd").read_text(encoding="utf-8")
    assert "var mid_y := float(grid.height) * 0.5" in se, "Engine stereo layout mid_y regression"

    # PatrolCombat damaging bolts must pass non-zero damage!
    pc = (GODOT / "scripts" / "world" / "PatrolCombat.gd").read_text(encoding="utf-8")
    assert 'var dmg := 10.0 if bool(q.get("damaging", false)) else 0.0' in pc

    # No Turkish dotted I or stale [G] Rot-Alarm in deck_and_flight.gd
    df = (GODOT / "scripts" / "world" / "deck_and_flight.gd").read_text(encoding="utf-8")
    assert "GRAF\u0130K" not in df
    assert "[G] Rot-Alarm" not in df
    assert (GODOT / "scripts" / "ui" / "TutorialOverlay.gd").exists()


def test_giant_stations_planets_starmap_and_planet_bars() -> None:
    locs = {l["id"]: l for l in json.loads((DATA / "locations.json").read_text(encoding="utf-8"))["items"]}
    # Space stations & planets must tower over player ships (true monumental sector scale!)
    assert locs["kestrel_hub"]["sprite_size"] >= 2000.0
    assert locs["fortuna_rex"]["sprite_size"] >= 2400.0
    assert locs["die_drift"]["sprite_size"] >= 1200.0
    assert locs["vespera_iv"]["sprite_size"] >= 3500.0
    assert locs["vespera_iv"].get("landable") is True

    sector_dir = GODOT / "assets" / "sprites" / "sector"
    for rel in [
        "station_kestrel_hub_normal.png",
        "fortuna_rex_normal.png",
        "wreck_drift_04_normal.png",
        "planet_vespera_iv.png",
        "planet_ferrum_prime.png",
        "planet_sable_ix.png",
        "planet_aurelia_iii.png",
    ]:
        assert (sector_dir / rel).exists(), f"Missing sector megastructure/planet sprite: {rel}"

    systems = json.loads((DATA / "star_systems.json").read_text(encoding="utf-8"))["items"]
    sys_ids = {s["id"] for s in systems}
    assert {"kestrel_rand", "valkyr_guertel", "nyx_nebel", "solis_zentrum"}.issubset(sys_ids)
    for s in systems:
        assert len(s.get("jump_links", [])) >= 1
        for nb in s["jump_links"]:
            assert nb in sys_ids, f"System {s['id']} links to unknown system {nb}"
        assert s.get("planet_bar", {}).get("bar_name", "").strip() != ""
        assert len(s.get("quests", [])) >= 1

    assert (GODOT / "scripts" / "ui" / "StarMapOverlay.gd").exists()
    assert (GODOT / "scripts" / "ui" / "PlanetHubOverlay.gd").exists()


def test_exterior_docking_ports_boarding_nebulae_and_spatial_audio() -> None:
    mods = {m["id"]: m for m in json.loads((DATA / "ship_modules.json").read_text(encoding="utf-8"))["items"]}
    assert "ext_docking_collar" in mods
    assert "ext_stealth_dock_clamp" in mods
    assert float(mods["ext_stealth_dock_clamp"].get("stealth_boarding_bonus", 0.0)) >= 0.35
    for rel in ["sprites/modules/docking_port_ext.png", "sprites/modules/stealth_dock_clamp.png"]:
        assert (GODOT / "assets" / rel).exists(), f"Missing exterior docking port asset: {rel}"

    assert (GODOT / "scripts" / "ui" / "ShipBoardingOverlay.gd").exists()
    assert (GODOT / "scripts" / "world" / "SectorEventDirector.gd").exists()

    # Seamless opaque star map backdrop (no ship interior bleeding through!)
    sm = (GODOT / "scripts" / "ui" / "StarMapOverlay.gd").read_text(encoding="utf-8")
    assert "Color(0.015, 0.032, 0.072, 1.0)" in sm

    # Nebula underwater LFO on ModSynthEngine + Positional Spatial Audio + Zoom Reverb on ModSampleSfx
    syn = (GODOT / "scripts" / "audio" / "ModSynthEngine.gd").read_text(encoding="utf-8")
    assert "func set_nebula_depth" in syn and "_step_nebula_lfo" in syn
    sfx = (GODOT / "scripts" / "audio" / "ModSampleSfx.gd").read_text(encoding="utf-8")
    assert "func set_zoom_reverb" in sfx and "func play_spatial_sfx" in sfx and "AudioStreamPlayer2D" in sfx
