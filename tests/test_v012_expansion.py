"""Automated regression & content guards for FREEPORT VECTOR v0.1.2 expansion."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot_project"
DATA = GODOT / "data"
ASSETS = GODOT / "assets"


def _load(name: str) -> dict:
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def test_v012_distinct_stations_and_ships_with_normal_maps() -> None:
    """All 4 distinct star-system stations, 6 playable ships, new NPCs & damage decals must exist with normal maps."""
    for st in ["station_kestrel_hub", "station_argus_foundry", "station_nyx_spire", "station_aegis_citadel"]:
        assert (ASSETS / "sprites" / "sector" / f"{st}.png").exists(), f"Missing station {st}"
        assert (ASSETS / "sprites" / "sector" / f"{st}_normal.png").exists(), f"Missing station normal {st}"

    ships = {s["id"]: s for s in _load("ships")["items"]}
    assert len(ships) >= 6
    assert {"sv_vanguard_gunship", "mv_leviathan_hauler"}.issubset(ships)
    for sid in ("sv_vanguard_gunship", "mv_leviathan_hauler"):
        assert (ASSETS / "sprites" / "ships" / f"{sid}_hull.png").exists()
        assert (ASSETS / "sprites" / "ships" / f"{sid}_hull_normal.png").exists()

    for npc in ["npc_customs_cutter", "npc_mining_rig", "npc_kobal_raider", "npc_guild_courier", "npc_heavy_barge", "patrol_corvette"]:
        assert (ASSETS / "sprites" / "sector" / f"{npc}.png").exists()
        assert (ASSETS / "sprites" / "sector" / f"{npc}_normal.png").exists()

    for dmg in ["scorch_crater", "hull_breach_crack", "plasma_burn"]:
        assert (ASSETS / "sprites" / "damage" / f"{dmg}.png").exists()
        assert (ASSETS / "sprites" / "damage" / f"{dmg}_normal.png").exists()
    assert (ASSETS / "sprites" / "damage" / "welded_seam.png").exists()
    assert (ASSETS / "sprites" / "modules" / "transporter_pad.png").exists()


def test_v012_quirky_species_portraits_and_wusels() -> None:
    species = {s["id"]: s for s in _load("species")["items"]}
    assert {"vrix_tinkerer", "goliath_bulwark", "solari_optic"}.issubset(species)
    for key in ["tiny_tinkerer", "giant_loader", "holo_mystic"]:
        assert (ASSETS / "portraits" / "bases" / f"body_{key}.png").exists()
        assert (ASSETS / "sprites" / "wusel" / f"{key}.png").exists()


def test_v012_new_catalogs_and_sector_themes() -> None:
    bl = _load("boarding_layouts")
    assert len(bl["items"]) >= 3
    for lay in bl["items"]:
        assert len(lay["layout"]) == lay["grid_height"]
        for row in lay["layout"]:
            assert len(row) == lay["grid_width"]

    enc = _load("npc_encounters")
    assert len(enc["items"]) >= 5
    for e in enc["items"]:
        assert e["greeting"].strip() != ""
        assert e["robbery_panic_line"].strip() != ""
        assert len(e["trade_offers"]) >= 2

    sl = _load("story_lore")
    assert len(sl["items"]) >= 5
    assert len(sl["lore_entries"]) >= 8

    systems = _load("star_systems")["items"]
    station_sprites = set()
    for sys in systems:
        assert "sector_theme" in sys, f"Missing sector_theme in {sys['id']}"
        for loc in sys.get("locations", []):
            if loc.get("kind") in ("station", "casino"):
                station_sprites.add(loc["sprite_key"])
    assert {"station_argus_foundry", "station_nyx_spire", "station_aegis_citadel"}.issubset(station_sprites)


def test_v012_core_mechanics_guards() -> None:
    gs = (GODOT / "autoload" / "GameState.gd").read_text(encoding="utf-8")
    assert "WINDOW_MODE_EXCLUSIVE_FULLSCREEN" in gs
    assert "apply_display_mode" in gs
    assert "KEY_F11" in gs

    am = (GODOT / "autoload" / "AudioManager.gd").read_text(encoding="utf-8")
    assert "MIN_MOOD_HOLD_MSEC" in am

    sm = (GODOT / "scripts" / "ui" / "StarMapOverlay.gd").read_text(encoding="utf-8")
    assert "_handle_map_right_click" in sm
    assert "_solar_screen_to_world" in sm
    assert "_zoom_out_gate" in sm

    pr = (GODOT / "scripts" / "ui" / "PortraitRenderer.gd").read_text(encoding="utf-8")
    assert "_sample_local_skin" in pr
    assert "_draw_soft_ellipse" in pr
    assert '"lex"' in pr and '"rex"' in pr and '"mx"' in pr

    for rel in [
        "scripts/ship/BoardedVesselEntity.gd",
        "scripts/ui/CommsHailOverlay.gd",
        "scripts/ui/CodexStoryOverlay.gd",
    ]:
        assert (GODOT / rel).exists(), f"Missing v0.1.2 script {rel}"
