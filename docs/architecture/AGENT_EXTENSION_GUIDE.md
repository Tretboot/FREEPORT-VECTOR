# FREEPORT VECTOR — Agent Architecture & Extension Guide (`v0.1.2`)

> **Zielgruppe:** Künftige KI-Agenten (auch kleinere/schnellere Modelle) und menschliche Mitentwickler.
> Dieses Dokument erklärt **alle Subsysteme, Daten-Kataloge, Signale und Erweiterungs-Rezepte** so klar,
> dass neue Quests, Spezies, Schiffe, Module, Sektoren oder Mechaniken **ohne Rätselraten und ohne
> Seiteneffekte** ergänzt werden können.
>
> **Pflicht vor jeder Änderung:** Lies [AGENTS.md](../../AGENTS.md) (Goldene Regeln & Godot-4.7-Fallen)
> und [ART_DECISION_LOG.md](../references/ART_DECISION_LOG.md) (Clean Neo-Anime, keine Matsch-Brauntöne).

---

## 1. System-Übersicht (Autoloads & Verantwortlichkeiten)

Alle globalen Singletons liegen in `godot_project/autoload/` und werden automatisch in dieser Reihenfolge geladen:

| Autoload | Datei | Verantwortlichkeit |
| :--- | :--- | :--- |
| **`EventBus`** | `autoload/EventBus.gd` | Zentraler typisierter Signal-Hub. **Keine direkten harten Abhängigkeiten** zwischen UI und Welt-Logik — sende/abonniere Signale über `EventBus`. |
| **`DataRegistry`** | `autoload/DataRegistry.gd` | Lädt alle **20 JSON-Kataloge** aus `godot_project/data/` + optionales Mod-Override aus `user://mods/`. Zugriff: `DataRegistry.get_list("catalog")` oder `DataRegistry.get_by_id("catalog", "id")`. |
| **`GameState`** | `autoload/GameState.gd` | Persistenter Spielerzustand: Credits, Captain-Profil, Schiffs- & Triebwerks-Besitz, `galaxy_seed`, `generated_galaxy`, `unlocked_secret_systems`, `crew_story_hooks`, `custom_paint`, `display_mode`, **Save/Load (`save_game`/`load_game`/`list_save_slots`)** und `freeport_settings.json`. |
| **`QaCapture`** | `autoload/QaCapture.gd` | Deterministische CLI-Flags (`--qa-scene=`, `--qa-screenshot=`, `--qa-audio-probe`, `--qa-gfx=clean`, `--qa-physical-board`, `--qa-system=`, `--qa-open-manual`, `--qa-quit`) & `F12`-Ingame-Screenshot. |
| **`AudioManager`** | `autoload/AudioManager.gd` | 37-Track-ProTracker-MOD-Engine (`ModSynthEngine`), Sample-SFX (`ModSampleSfx`), 6 wechselbare Triebwerk-Profile, 26s-Hysterese-Musik-Director, Nebel-Unterwasser-LFO, 2D-Positional-SFX & Ben-Burtt-Doppler-Überflug (`play_doppler_flyby`). |
| **`RetroFx`** | `autoload/RetroFx.gd` | Vollbild-/Welt-Retro-Shader (`clean`/`amiga`/`crt`/`pixel90s`); bei `world_only = true` auf CanvasLayer 2 (unter HUD Layer 10). |

---

## 2. Kern-Engines & Wie Sie Zusammenspielen

### 2.1 Prozeduraler Galaxie-Generator (`scripts/core/GalaxyGenerator.gd`)
- **Funktion:** `GalaxyGenerator.generate_galaxy(seed_str: String) -> Array[Dictionary]`
- **Mathematik:**
  1. Deterministischer PRNG aus `seed_str.hash()`.
  2. 4 Kern-Systeme + 4 äußere Systeme via **Poisson-Disc-Sampling** (`min_r = 0.16`, keine Überlappung!).
  3. **Prim's Minimum Spanning Tree (MST)** garantiert 100 % Erreichbarkeit aller öffentlichen Systeme.
  4. **Gabriel-Graph-Schleifen** (~55 % der gültigen Gabriel-Kanten mit Radius ≤ 0,24) erzeugen strategische Rundrouten und Engpässe ohne Linien-Salat.
  5. **3 versteckte Geheimsektoren** (`hidden: true`): `secret_battlefield` (*Das Eisen-Grab*), `secret_smuggler_haven` (*Schatten-Anker*) und `secret_research_rift` (*Stiller Sektor 9*). Werden erst nach Eintrag in `GameState.unlocked_secret_systems` auf der Galaxie-Karte sichtbar!
- **Zugriff im Code:** **Immer** `GameState.get_system_by_id(sys_id)` / `GameState.get_visible_galaxy_systems()` nutzen (NICHT direkt `DataRegistry.get_by_id("star_systems", ...)`, sonst fehlen prozedurale Systeme!).

### 2.2 Dynamische Quest- & Crew-Story-Engine (`scripts/core/DynamicQuestEngine.gd`)
- **Wenn ein Überlebender gerettet wird** → rufe `GameState.register_rescued_crew_story(crew_def)` auf.
- Erzeugt einen persistenten **Story-Hook** in `GameState.crew_story_hooks`:
  - `crew_id`, `crew_name`, `relative_name`, `relative_ship`, `relation` (`Bruder`, `Schwester`, `Ex-Co-Pilot`, `Ehemaliger Kapitän`),
  - `twist`: `"reunion_ally"` (freudiges Wiedersehen + Prämie + Geheimsektor-Koordinaten) **oder** `"betrayer_saboteur"` (der Verwandte hat das Schiff des Überlebenden sabotiert → Wahl zwischen **Raumkampf**, **Enter-Showdown an Bord** oder **Flucht**!),
  - `target_system_id`, `stage` (`0..3`).
- Beim Hyperraumsprung in ein System prüft `deck_and_flight.gd` via `DynamicQuestEngine.find_pending_hook_for_system(...)` und startet automatisch den Funk-Encounter!

### 2.3 Physisches Entern, Türen & Beamen (`scripts/ship/BoardedVesselEntity.gd`)
- Koppelt ein begehbares Deck aus `data/boarding_layouts.json` über eine 2-Segment-Winkel-Schleusenbrücke direkt neben `ShipEntity` (`ship.force_interior_open = true`, kein Holo-Sweep-Schnitt!).
- **Türen verriegeln/öffnen:** `ShipGridData.toggle_door_lock(gp)` (inkl. `AIRLOCK`!) und `BoardedVesselEntity.toggle_door_lock(gp)` — Taste `[O]` oder Rechtsklick auf Tür/Schleuse.
- **Laufen:** `BoardedVesselEntity.step_captain_wasd(mv, delta, ship)` erlaubt flüssiges Durchlaufen durch offene Luftschleusen per `WASD` (hin und zurück!) sowie Klick auf Brücke oder Zielraum.
- **Abkoppeln (Anti-Stuck-Garantie):** `[E]`, `[ESC]`, roter Button unten (`🔓 ABKOPPELN [E]`) oder Rauszoomen (`<= 0.72×`) rufen immer `_end_physical_boarding()` auf!
- **Beamen (Progression-Gate):** Erfordert `ship.metrics["has_teleporter"] == true` (Modul `mod_transporter_pad` für 4.200 Cr oder Schiff mit `has_builtin_teleporter: true`) **und** `boarded_vessel.shields <= 0`.

### 2.4 Raumkampf, Polizei-vs-Piraten & Nebel-Stealth (`DockingController.gd` + `PatrolCombat.gd` + `SectorEventDirector.gd`)
- **Volumetrische Nebel:** `assets/shaders/nebula_cloud.gdshader` (Domain-Warped FBM ohne Early-Return!).
- **Nebel-Flucht (GTA-Stil):** `DockingController.is_player_hidden_in_nebula()` = `current_nebula_depth >= 0.30 and not GameState.transponder_active`. Verfolger gehen in `searching = true`, suchen am `last_known_pos` und brechen nach 7 Sekunden ab (`-1` Fahndungsstern).
- **Polizei vs. Piraten:** Lawful Patrouillen verfolgen nahe Hostile Piraten (`hunting_pirate = true`) und liefern sich mit `PatrolCombat._step_npc_skirmishes()` echte Laser-Gefechte mit dynamischem `PointLight2D`-Licht und Trümmerteilen — dadurch ziehen Patrouillen auf dem Radar weg und öffnen Schleich-Fenster!
- **Spieler-Waffen & Schilde:** `PatrolCombat.fire_player_weapons()` (`SPACE`), `ShipEntity.update_shield_visual()` (`assets/shaders/energy_shield.gdshader`), `PatrolCombat.spawn_hull_debris()` (Bergungskisten beim Durchfliegen einsammelbar).

### 2.5 Save & Load (`GameState.gd` + `ShipGridData.gd`)
- Dateien unter `user://saves/{quicksave,slot_1,slot_2,slot_3}.json` (`SAVE_SCHEMA_VERSION = 1`).
- **Wichtig beim Hinzufügen neuer persistenter Felder:** Immer in **beiden** Funktionen ergänzen: `GameState.save_game()` UND `GameState.load_game()` (mit defensivem `.get("key", default)` für Abwärtskompatibilität!).

### 2.6 3D-Planetenlandung (`PlanetHubOverlay.gd` + `blender_assets/scripts/render_v012_leisure_and_glb.py`)
- Lädt `res://assets/models/ships/<active_ship_id>.glb` in einen echten 3D-`SubViewport` (`Node3D` + `Camera3D`).
- Material-Namen im `.glb` sind semantisch gebunden: `HullPrimary`, `HullSecondary`, `HullAccent`, `CockpitGlass`, `EngineGlow`.
- **Neue Schiffe:** Immer gleich eine `<ship_id>.glb` mit diesen 5 Materialnamen exportieren — dann funktionieren Lackierung, Freeform-Paint, Triebwerksfarbe, Anbauten & Schadensfunken in der 3D-Landeszene automatisch!

---

## 3. Schritt-für-Schritt-Erweiterungs-Rezepte (Copy-Paste-Sicher)

### Rezept A: Neues Schiffs-Modul (Innenraum, Freizeit oder Außen-Hardpoint)
1. **Asset:** 128×128 RGBA PNG nach `godot_project/assets/sprites/modules/<name>.png` (mit `#0B1220`-Outline).
2. **Katalog:** Eintrag in `godot_project/data/ship_modules.json` hinzufügen:
   ```json
   {
     "id": "mod_mein_modul",
     "name": "Anzeigename",
     "slot_type": "INTERIOR_OVERLAY",
     "target_tile_type": "FLOOR",
     "category": "LEISURE",
     "category_color": "#3CE89E",
     "cost_credits": 600,
     "mass_t": 1.5,
     "icon_path": "res://assets/sprites/modules/mein_modul.png",
     "desc": "Kurze Beschreibung für Tooltip & Bauleiste."
   }
   ```
   (`slot_type`: `"INTERIOR"`, `"INTERIOR_OVERLAY"` oder `"EXTERNAL_HARDPOINT"`).
3. **Optional Licht:** In `ShipEntity.gd -> _rebuild_interior_lights()` ein `PointLight2D` für `mid == "mod_mein_modul"` ergänzen.
4. **Testen:** `python -m pytest -q tests/` (prüft automatisch Icon-Pfad, Schema & IP-Hygiene!).

### Rezept B: Neuer NPC-Funk-Encounter
1. Eintrag in `godot_project/data/npc_encounters.json` ergänzen (`id`, `captain_name`, `faction_id`, `body_type`, `greeting`, `lore_tip`, `trade_offers`, `robbery_power`, `boarding_layout`, `initial_shields`).
2. `encounter_id` bei einem Kontakt in `deck_and_flight.gd -> _build_distress_events()` referenzieren.

### Rezept C: Neues Story-Kapitel oder Lore-Eintrag
1. In `godot_project/data/story_lore.json` unter `chapters` oder `lore_entries` ergänzen.
2. Freischaltung im Spiel über `GameState.unlock_lore("id")` oder `GameState.advance_story(next_stage)`.

### Rezept D: Neuer Original-MOD-Track
1. In `tools/generate_fallback_mods.py` einen neuen `_compose_song(...)`-Aufruf anlegen (nutzt echte Amiga-Samples aus `_load_amiga_palette()`).
2. `python tools/generate_fallback_mods.py` & `python tools/generate_mod_credits.py` ausführen.
3. Dateinamen in `AudioManager.gd -> BUNDLED_TRACK_FILES` eintragen (Pflicht für PCK-Exporte!).
4. `python -m pytest -q tests/test_audio_quality_guards.py` ausführen.

---

## 4. Pflicht-Checkliste vor jedem Commit (NIEMALS überspringen!)

1. **IP-Hygiene:** Niemals externe Franchise-Namen (z. B. *Star Wars*, *Syndicate*, *RimWorld*, *FTL*, *Futuron*, *Alien*) in `godot_project/data/*.json` oder nicht-kommentierten `.gd`-Zeilen verwenden! (`tests/test_data_schemas.py` prüft das automatisch!)
2. **GDScript 4.7 Fallen vermeiden:**
   - Kein `for k, v in dict:` → immer `for k in dict:` + `var v = dict[k]`.
   - Kein `var x := ["a", "b"][i]` → immer `var x: String = str(["a", "b"][i])`.
   - Kein `return` in `fragment()` eines `.gdshader`!
3. **Automatische Verifikation:**
   ```powershell
   $env:TMP = "C:\Users\tretboot\AppData\Local\Temp"; $env:TEMP = $env:TMP
   python -m pytest -q tests/
   godot --headless --path godot_project --import
   godot --headless --path godot_project -- --qa-audio-probe --qa-quit
   ```
