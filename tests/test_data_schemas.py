"""Automated schema & cross-reference validation for FREEPORT VECTOR JSON catalogs."""

from __future__ import annotations

import json
from pathlib import Path
import pytest

DATA_DIR = Path(__file__).resolve().parents[1] / "godot_project" / "data"

EXPECTED_CATALOGS = [
    "palette_clean",
    "species",
    "morphology",
    "skills",
    "cyberware",
    "appearance_presets",
    "items",
    "bots",
    "bot_mishaps",
    "ships",
    "ship_modules",
    "passengers",
    "interactables",
]


def load_catalog(name: str) -> dict:
    p = DATA_DIR / f"{name}.json"
    assert p.exists(), f"Missing catalog: {p}"
    data = json.loads(p.read_text(encoding="utf-8"))
    assert isinstance(data, dict)
    assert "schema_version" in data
    return data


@pytest.mark.parametrize("name", EXPECTED_CATALOGS)
def test_catalog_valid_json(name: str) -> None:
    data = load_catalog(name)
    assert data["schema_version"] >= 1


def test_species_and_morphology_balance() -> None:
    species = {s["id"]: s for s in load_catalog("species")["items"]}
    morphs = {m["id"]: m for m in load_catalog("morphology")["items"]}

    assert "human" in species
    assert "keth_hauler" in species
    assert "autonomous_robot" in species
    assert species["autonomous_robot"]["starting_skill_bonuses"]["charisma"] < 0
    assert species["autonomous_robot"]["cyberware_cap_bonus"] >= 20

    assert morphs["arms_4"]["carry_multiplier"] == 2.0
    assert morphs["arms_4"]["base_skill_cost"] > morphs["arms_3"]["base_skill_cost"] > 0
    assert morphs["arms_4"]["customs_heat_add"] > 0


def test_ships_cross_references_and_layout() -> None:
    items = {i["id"]: i for i in load_catalog("items")["items"]}
    liveries = {l["id"]: l for l in load_catalog("palette_clean")["liveries"]}
    ships = load_catalog("ships")["items"]
    assert len(ships) >= 3, "Expected at least 3 distinct playable ships"

    for ship in ships:
        assert ship["default_livery"] in liveries
        w, h = ship["grid_width"], ship["grid_height"]
        layout = ship["layout"]
        assert len(layout) == h, f"Ship {ship['id']} height mismatch"
        for row in layout:
            assert len(row) == w, f"Ship {ship['id']} row width mismatch"
            for ch in row:
                assert ch in ship["legend"], f"Unknown legend char {ch!r} in {ship['id']}"

        for cargo in ship["initial_cargo"]:
            assert cargo["item_id"] in items, f"Unknown initial_cargo item {cargo['item_id']}"
        for hp in ship["external_hardpoints"]:
            init_id = hp.get("initial_item", "")
            if init_id:
                assert init_id in items, f"Unknown hardpoint item {init_id}"


def test_bots_and_mishaps_cross_references() -> None:
    bots_cat = load_catalog("bots")
    chassis_ids = {c["id"] for c in bots_cat["chassis_tiers"]}
    prog_ids = {p["id"] for p in bots_cat["programs"]}

    assert "PROTOCOL" in prog_ids
    assert len(bots_cat["starter_bots"]) >= 4

    for bot in bots_cat["starter_bots"]:
        assert bot["chassis"] in chassis_ids
        for p in bot["programs"]:
            assert p in prog_ids

    mishaps = load_catalog("bot_mishaps")["items"]
    specific = [m for m in mishaps if m["bot_program"] != "*"]
    assert len(specific) >= 3
    for m in specific:
        assert m["bot_program"] in prog_ids
        assert m["bubble"].strip() != ""


def test_cyberware_slots_valid() -> None:
    cw = load_catalog("cyberware")
    slots = set(cw["slots"])
    for item in cw["items"]:
        assert item["slot"] in slots
        assert item["capacity_cost"] > 0


def test_passengers_and_interactables_schemas() -> None:
    pax = load_catalog("passengers")
    traits = {a["trait"] for a in pax["archetypes"]}
    assert {"calm", "curious", "drunk", "vip_wanted", "undercover_pirate"}.issubset(traits)

    inter = load_catalog("interactables")
    tile_types = {e["tile_type"] for e in inter["items"]}
    assert {"COCKPIT_HELM", "CONSOLE", "DOOR", "SECRET_WALL", "BOT_DOCK", "ANIMAL_CAGE"}.issubset(tile_types)
    for entry in inter["items"]:
        assert entry["display_name"].strip() != ""
        assert entry["hover_hint"].strip() != ""
        assert len(entry["actions"]) >= 1


def test_ship_modules_and_expanded_chargen_assets() -> None:
    mods = load_catalog("ship_modules")["items"]
    slot_types = {m["slot_type"] for m in mods}
    assert {"INTERIOR", "INTERIOR_OVERLAY", "EXTERNAL_HARDPOINT"}.issubset(slot_types)
    assert len(mods) >= 8

    ap = load_catalog("appearance_presets")
    assert len(ap["hairstyles"]) >= 9
    assert len(ap["skin_tones"]) >= 8
    assert len(ap["facial_hair"]) >= 5

    assets_dir = DATA_DIR.parent / "assets"
    for rel in [
        "sprites/modules/dummy_coolant_tank.png",
        "sprites/modules/sensor_array_pod.png",
        "sprites/modules/aux_thruster_pod.png",
        "sprites/modules/point_defense_turret.png",
        "portraits/bases/body_smuggler_bald.png",
        "portraits/layers/hair_smuggler_wave.png",
        "portraits/layers/beard_stubble.png",
        "portraits/layers/acc_pilot_glasses.png",
        "shaders/paperdoll_skin_outfit.gdshader",
    ]:
        assert (assets_dir / rel).exists(), f"Missing expansion asset {rel}"


def test_bundled_fonts_and_core_assets_exist() -> None:
    assets_dir = DATA_DIR.parent / "assets"
    for font_name in ["ChakraPetch-SemiBold.ttf", "Orbitron-Variable.ttf", "ShareTechMono-Regular.ttf"]:
        assert (assets_dir / "fonts" / font_name).exists(), f"Missing font {font_name}"
    for rel in [
        "sprites/wusel/nova.png",
        "sprites/wusel/inspector.png",
        "sprites/wusel/rost_marder.png",
        "sprites/sector/patrol_corvette.png",
        "sprites/sector/station_kestrel_hub.png",
        "sprites/sector/fortuna_rex.png",
        "tilesets/hull/flat.png",
        "tilesets/hull/nose_mandible.png",
        "tilesets/interior/floor_standard.png",
        "portraits/layers/hair_tousled_anime.png",
        "portraits/bases/body_nova_bald.png",
    ]:
        assert (assets_dir / rel).exists(), f"Missing asset {rel}"


def test_no_external_ip_names_in_game_data_or_ui() -> None:
    """Guardrail: never leak external franchise/reference names into game data or UI strings."""
    forbidden = [
        "futuron",
        "wing commander",
        "wc4",
        "m:tron",
        "space police",
        "syndicate",
        "gits",
        "ghost in the shell",
        "shadowrun",
        "starsector",
        "heatsig",
        "ostranauts",
        "bg3",
        "baldur",
        "cyberpunk 2077",
        "blade runner",
        "millennium falcon",
        "lego",
    ]
    godot_dir = DATA_DIR.parent
    checked_files = list(DATA_DIR.glob("*.json")) + list((godot_dir / "scripts").rglob("*.gd"))
    violations = []
    for path in checked_files:
        for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            stripped = line.strip()
            if stripped.startswith("#"):
                continue  # comments may note engineering references; UI strings & JSON must stay 100% clean
            low = stripped.lower()
            for term in forbidden:
                if term in low:
                    violations.append(f"{path.relative_to(godot_dir)}:{line_no} contains '{term}'")
    assert not violations, "External reference names found in game data/UI:\n" + "\n".join(violations)

