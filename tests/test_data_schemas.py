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
    "engines",
    "passengers",
    "interactables",
    "locations",
    "factions",
    "star_systems",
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
    from collections import deque

    items = {i["id"]: i for i in load_catalog("items")["items"]}
    liveries = {l["id"]: l for l in load_catalog("palette_clean")["liveries"]}
    ships = load_catalog("ships")["items"]
    assert len(ships) >= 3, "Expected at least 3 distinct playable ships"

    walkable = {
        "FLOOR", "CORRIDOR", "ENGINE_FLOOR", "DOOR", "HIDDEN_HATCH", "SECRET_FLOOR",
        "COCKPIT_HELM", "PASSENGER_SEAT", "AIRLOCK", "BOT_DOCK", "CONSOLE",
        "SECRET_WALL", "ANIMAL_CAGE",
    }

    for ship in ships:
        assert ship["default_livery"] in liveries
        w, h = ship["grid_width"], ship["grid_height"]
        layout = ship["layout"]
        assert len(layout) == h, f"Ship {ship['id']} height mismatch"
        grid = []
        for row in layout:
            assert len(row) == w, f"Ship {ship['id']} row width mismatch"
            grid.append([ship["legend"][ch] for ch in row])

        # Verify 100% airtight outer hull (no interior floor bordering VOID directly)
        for y in range(h):
            for x in range(w):
                t = grid[y][x]
                if t not in ("VOID", "WALL", "SECRET_WALL", "AIRLOCK", "THRUSTER"):
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        nt = grid[ny][nx] if (0 <= nx < w and 0 <= ny < h) else "VOID"
                        assert nt != "VOID", f"Ship {ship['id']} leak at ({x},{y}) type={t}"

        # Verify every walkable tile is reachable from captain_spawn
        sx, sy = ship["captain_spawn"]
        assert grid[sy][sx] in walkable, f"Ship {ship['id']} captain_spawn not walkable"
        seen = {(sx, sy)}
        q = deque([(sx, sy)])
        while q:
            cx, cy = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = cx + dx, cy + dy
                if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and grid[ny][nx] in walkable:
                    seen.add((nx, ny))
                    q.append((nx, ny))
        unreach = [(x, y, grid[y][x]) for y in range(h) for x in range(w) if grid[y][x] in walkable and (x, y) not in seen]
        assert not unreach, f"Ship {ship['id']} unreachable tiles: {unreach}"

        # Verify Blender hull_sprite & hull_normal assets exist
        for key in ("hull_sprite", "hull_normal"):
            rel = ship.get(key, "").replace("res://", "")
            assert rel and (DATA_DIR.parent / rel).exists(), f"Missing {key} for {ship['id']}: {rel}"

        for cargo in ship["initial_cargo"]:
            assert cargo["item_id"] in items, f"Unknown initial_cargo item {cargo['item_id']}"
            gx, gy = cargo["grid_pos"]
            assert grid[gy][gx] in walkable, f"Ship {ship['id']} cargo {cargo['item_id']} on non-walkable ({gx},{gy})={grid[gy][gx]}"
        for hp in ship["external_hardpoints"]:
            hx, hy = hp["grid_pos"]
            assert grid[hy][hx] == "VOID", f"Ship {ship['id']} hardpoint {hp['id']} must be on VOID, got {grid[hy][hx]}"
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


def test_locations_and_factions_cross_references() -> None:
    """M3: Sector-Kataloge (Andockziele, Fraktionen, Patrouillenrouten) gegenseitig prüfen."""
    locs = {l["id"]: l for l in load_catalog("locations")["items"]}
    assert {"vespera_iv", "kestrel_hub", "die_drift", "fortuna_rex"}.issubset(locs)

    assets_dir = DATA_DIR.parent / "assets" / "sprites" / "sector"
    for rel in [
        "station_kestrel_hub.png", "wreck_drift_04.png", "fortuna_rex.png",
        "patrol_corvette.png", "tugboat_drone.png", "docking_collar_ring.png",
        "cargo_pod_drift.png",
    ]:
        assert (assets_dir / rel).exists(), f"Missing sector/docking asset {rel}"

    dockable = [l for l in locs.values() if l.get("dockable")]
    assert len(dockable) >= 3, "Expected at least 3 dockable locations"
    for loc in dockable:
        d = loc["dock"]
        assert d["capture_dist"] > 0 and d["capture_lateral"] > 0
        assert 0 < d["max_safe_speed_ms"] < 200
        assert d["tug_fee_credits"] >= 0 and d["clean_bonus_credits"] >= 0
        assert len(d["collar_offset"]) == 2 and "approach_deg" in d
        assert d["pre_stage_dist"] >= 80
        sk = loc.get("sprite_key", "")
        if sk:
            assert (assets_dir / f"{sk}.png").exists(), f"Missing sprite for {loc['id']}: {sk}"

    facs = {f["id"]: f for f in load_catalog("factions")["items"]}
    assert len(facs) >= 3
    for f in facs.values():
        assert f["disposition"] in ("lawful", "friendly", "hostile")
        assert f["sensor_profile_m"] > 0 and f["scan_range_m"] > 0

    routes = load_catalog("factions")["patrol_routes"]
    assert len(routes) >= 3
    covered: set[str] = set()
    for r in routes:
        assert r["faction_id"] in facs, f"Route {r['id']} references unknown faction"
        assert len(r["waypoints"]) >= 2
        for wp in r["waypoints"]:
            assert len(wp) == 2 and all(isinstance(v, (int, float)) for v in wp)
        cone = r["cone"]
        assert 5.0 <= cone["half_angle_deg"] <= 60.0
        assert cone["range_m"] > 0 and 0 < cone["scan_strength"] <= 1.0
        assert float(r["speed_ms"]) > 0
        for cov in r.get("covers", []):
            assert cov in locs, f"Route {r['id']} covers unknown location {cov}"
            covered.add(cov)
    for loc in dockable:
        assert loc["id"] in covered, f"Dockable location {loc['id']} has no patrol coverage"


def test_m3_wiring_guards() -> None:
    """M3: AudioManager-Autoload, EventBus-M3-Signale & Katalog-Registrierung dürfen nie fehlen."""
    godot_dir = DATA_DIR.parent
    # EventBus muss die M3-Signale definieren, an die AudioManager defensiv bindet.
    eb = (godot_dir / "autoload" / "EventBus.gd").read_text(encoding="utf-8")
    for sig in [
        "docking_state_changed", "docking_clamp_locked", "docking_impact",
        "thruster_state_changed", "weapon_fired", "patrol_pursuit_changed",
        "sector_zone_changed", "prox_alarm_ping", "ui_click",
        "external_pod_jettisoned", "drift_pod_retrieved", "tug_called",
    ]:
        assert f"signal {sig}" in eb, f"EventBus missing M3 signal {sig}"
    # AudioManager muss als Autoload registriert sein (RadioWidget sucht /root/AudioManager).
    pg = (godot_dir / "project.godot").read_text(encoding="utf-8")
    assert "AudioManager=" in pg and "autoload/AudioManager.gd" in pg
    # Scharfe-Textur-Lock (M2) muss Editor-Re-Saves überleben.
    assert "default_texture_filter=1" in pg
    # DataRegistry muss die neuen Kataloge laden.
    dr = (godot_dir / "autoload" / "DataRegistry.gd").read_text(encoding="utf-8")
    assert '"locations"' in dr and '"factions"' in dr
    # Die M3-Runtime-Skripte müssen existieren.
    for rel in [
        "scripts/world/DockingController.gd",
        "scripts/world/DockingHudOverlay.gd",
        "scripts/world/DriftCargoPod.gd",
    ]:
        assert (godot_dir / rel).exists(), f"Missing M3 script {rel}"


def test_no_debug_scenario_ui_in_world() -> None:
    """M3.5: Debug-/Szenario-Trigger duerfen nicht zurueckkehren — Playstates spielerisch erreichbar."""
    godot_dir = DATA_DIR.parent
    deck = (godot_dir / "scripts" / "world" / "deck_and_flight.gd").read_text(encoding="utf-8")
    for forbidden in ["ZOLL-INSPEKTION STARTEN", "UNDERCOVER-PIRAT ENTTARNEN", "TEST: EXPLOSION", "BOT-FEHLBESETZUNG", "KEY_G"]:
        assert forbidden not in deck, f"Debug trigger '{forbidden}' found in deck_and_flight.gd"
    assert "SCHIFFSVERWALTUNG" in deck, "Drawer muss als SCHIFFSVERWALTUNG laufen (kein Debug-Menue)"
    # Combat-Light-Pass (M3.5) vorhanden & verdrahtet?
    world = godot_dir / "scripts" / "world"
    for rel in ["SectorLaser.gd", "SparkBurst.gd", "PatrolCombat.gd"]:
        assert (world / rel).exists(), f"Missing M3.5 combat script {rel}"
    ctrl = (world / "DockingController.gd").read_text(encoding="utf-8")
    assert "PatrolCombat" in ctrl and "begin_intercept" in ctrl, "DockingController must run intercept combat sequences"
    ship = (godot_dir / "scripts" / "ship" / "ShipEntity.gd").read_text(encoding="utf-8")
    assert "pulse_graze" in ship, "ShipEntity must expose the grazing-glow pulse"
    eb = (godot_dir / "autoload" / "EventBus.gd").read_text(encoding="utf-8")
    assert "surrender_offer" in eb, "EventBus must carry the surrender_offer hook (M4 bridge)"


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

