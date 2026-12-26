# HANDOFF.md – FREEPORT VECTOR (Kontext-Übergabe für künftige Chats & Agenten)

**Letzter Stand:** 2026-12-26  
**Aktuelle Phase:** **Meilenstein 2 + Großer Grafik-/Font-/Tileset-/Paperdoll-Sprung abgeschlossen & lokal verifiziert** (nächster Schritt: **Meilenstein 3 – 2D-Sektorflug, CoM-Physik, Scan-Schatten, Zero-Docking-Jettison & Manuelles/Tug-Docking**)  
**Git-Regel:** **STRIKT LOKAL arbeiten – NIEMALS online pushen!** (Kein Remote konfiguriert; sauberer lokaler Commit-Workflow auf `main`.)

---

## 1. Schnell-Orientierung (Was ein neuer Agent in 60 Sek. wissen muss)

1. **Pflicht-Dokumente zuerst lesen:**
   - [docs/references/ART_DECISION_LOG.md](docs/references/ART_DECISION_LOG.md) — **Kritisch!** Enthält alle Bewertungen & Locks des Projektleiters (was eingelockt ist, was verworfen wurde — z. B. **KEINE Matsch-Brauntöne**, **KEIN schräges Iso**, **Charakter-Stil C + E EINGELOCKT**!).
   - [docs/gdd/freeport_vector_gdd.md](docs/gdd/freeport_vector_gdd.md) & [docs/gdd/freeport_vector_addendum_16bit_mechanics.md](docs/gdd/freeport_vector_addendum_16bit_mechanics.md) — Gesamtvision, 5 Säulen, Anti-Features (keine Gas-/O₂-Sim, keine 3D-FP-Planeten, kein Backpack-Battles-Adjacency, kein undurchsichtiges RNG!).
   - [docs/gdd/character_and_cyberware_spec.md](docs/gdd/character_and_cyberware_spec.md) — BG3-entkoppelte Identität, Aliens, 2–4 Arme, *Ghost-in-the-Shell*-Voll-Roboter, 6 Kernskills, Cyberware-Cap & Overclock.
   - [docs/research_wiki/INDEX.md](docs/research_wiki/INDEX.md) — 7 tief recherchierte Wiki-Artikel mit Formeln & Anti-Patterns (*Starsector*, *Ostranauts*, *Contraband Police*, *Cosmoteer*, *Factorio FFF #421*, *Caves of Qud*, *Cyberpunk 2077*, *Syndicate*, *Blade Runner*, *Shadowrun*, *Wing Commander 3/4*, *LEGO Futuron/M:Tron*).
   - [PROJECT_STATUS.md](PROJECT_STATUS.md) — Roadmap & Toolchain-Status.

2. **Verbindliche Design- & Art-Locks (NIEMALS brechen!):**
   - **Perspektive:** **2D Top-Down mit leichtem Zelda-3/4-Nordwand-Fake** (saubere Raumtiefe, aber **keine** Türen verdeckt und perfektes nahtloses Rauszoomen auf das 2D-Raumschiff im Sektor!).
   - **Farbstil:** Clean Neo-Anime × **LEGO Futuron** (Weiß-Blau) / *Classic Space* / *M:Tron* / *Space Police* × **Wing Commander III & IV** (Titan-Grau, tiefes Nachtblau, Gold-Bernstein/Cyan/Karmesin-Akzente) × **Blade Runner / Shadowrun** Neo-Noir-Lichtpools. **Keine Matsch-Brauntöne!**
   - **Auflösung & Zoom:** `1920×1080` Referenz, `stretch/mode="canvas_items"`, `stretch/aspect="expand"` (nativ scharf von 1080p bis 4K). Stufenloser Zoom (`0.22×` Sektor ↔ `1.0×` Dach-Sweep ↔ `2.8×` Innenraum):
     - **Nah = Dach offen** (Innenraum-Wusel, Fracht Drag-&-Drop, RTS-Squad-Steuerung),
     - **Fern = Dach zu** (Fliegen per Pilot-Bot-Wegpunkt `RMB` oder direkte Handsteuerung `WASD` / Controller, **Sensor-gebundene Sichtbarkeit**: scharf innerhalb `sensor_strength_m`, rauschende Bernstein-Blips draußen).
   - **Schiffs-Lackierung & Persistente Schäden:** Live-Lackierungen (`palette_clean.json` -> `liveries`), persistente Schäden (Einschusslöcher, Brandflecken, funkende Konsolen, liegengebliebene defekte Bots bleiben sichtbar bis repariert!).
   - **Crew & NPCs:** Charmante, stilvolle Crew im eingelockten Clean-Neo-Anime-Look (`style_c` & `style_e`), inklusive blauhaarigem Femboy, *Ghost-in-the-Shell*-Synthetik-Androiden, 4-Arm-Aliens, 4-Layer-Wusel-Wiedererkennbarkeit & prozeduralem `NpcGenerator`.
   - **Steuerung:** Maus/Tastatur + **Controller (Gamepad)** im `InputMap` (`WASD`/Left Stick, `Q/E`/Right Stick, `LB/RB` Zoom, `D-Pad` Squad 1–4, `F1` Steuerungs-Einstellungen), RTS-Box-Select + `Strg+1..4` + `Stim-Overdrive`.
   - **IP-Hygiene-Regel (STRIKT, per `pytest` abgesichert!):** Niemals externe Franchise-/Referenznamen (*Futuron*, *Wing Commander*, *Syndicate*, *GitS*, *Shadowrun*, *Starsector*, *BG3*, *LEGO* usw.) in `godot_project/data/*.json` oder im sichtbaren Spiel-UI verwenden! Referenzen gehören ausschließlich nach `docs/`. `tests/test_data_schemas.py::test_no_external_ip_names_in_game_data_or_ui` prüft das automatisch.
   - **Spätere Roadmap-Wünsche (im Hinterkopf / Todo):** Startbare kleine Jäger, eigene Trägerschiffe, Landen auf stark verteidigten Militär-Trägern (am Anfang nicht kaperbar!), Ripperdoc-Cyberware in *Keller 7* & *M.S. Fortuna Rex* (M5).

---

## 2. Aktueller Code- & Asset-Stand (Meilenstein 2 abgeschlossen!)

### Typografie, Shader & Asset-Pipeline (`godot_project/assets/` + `tools/`)
- **SIL-OFL Sci-Fi-Fonts (`assets/fonts/`):** `Orbitron-Variable.ttf`, `ChakraPetch-Regular/SemiBold/Bold.ttf`, `Rajdhani-SemiBold/Bold.ttf`, `ShareTechMono-Regular.ttf` + OFL-Lizenzen; Linear-Texture-Filter (`default_texture_filter=1`) für messerscharfe 1080p–4K-UI & Clean Neo-Anime-Art.
- **Godot-2D-Shader (`assets/shaders/`):**
  - `roof_holo_sweep.gdshader` — Echtzeit-Livery-Recoloring + schiffsweiter elektrischer Cyan-Holo-Scanline-Dach-Übergang (exakter `style_a`-Look!).
  - `paperdoll_tint.gdshader` — 3-Ton-Cel-Shading-Umfärbung für modulare Frisuren (erhält scharfe `#0B1220`-Outlines!).
- **Wiederverwendbare Asset-Pipeline (`tools/process_assets.py`, `tools/build_all_m2_assets.py`, `tools/extract_paperdoll_bases.py`, `tools/generate_interior_tileset.py`):**
  - Automatische Border-Flood-Fill Chroma-Key-Freistellung (`#00FF00`) inkl. Green-Spill-Entfernung & QA-Kontaktbögen (`qa/asset_sheets/`).
  - **Echte freigestellte Nano-Banana-Assets integriert:** 12 Top-Down-Wusel-Sprites (`assets/sprites/wusel/`), 4 Sektor-Schiffe/-Stationen (`assets/sprites/sector/`: Korvette, Station Kestrel-Hub, Wrack Drift-04, M.S. Fortuna Rex), 15 modulare Außenhüllen-Panzerplatten (`assets/tilesets/hull/`), 4 modulare färbbare Frisuren + 4 Accessoires (`assets/portraits/layers/`: Visier, Cyber-Auge, Headset, Extra-Arme) + transparente Neo-Anime-Paperdoll-Basen (`assets/portraits/bases/`).
  - **4×-Supersampled Innenraum-Tileset & Fracht-Props (`assets/tilesets/interior/` & `assets/sprites/props/`):** 20 Deck-/Wand-/Konsolen-/Käfig-Tiles + 7 Fracht-Sprites (1:1 drop-in austauschbar durch optionale Nano-Banana-Sheets nach Quota-Reset!).

### Autoloads & Daten-Kataloge (`godot_project/autoload/` & `data/`)
- `EventBus.gd` — Typisierte Signale inkl. M2 (`inspection_*`, `tactile_panel_*`, `dampener_jolt_triggered`, `distraction_triggered`, `passenger_event`).
- `DataRegistry.gd` — Lädt alle **13 JSON-Kataloge** (`palette_clean`, `species`, `morphology`, `skills`, `cyberware`, `appearance_presets`, `items`, `bots`, `bot_mishaps`, `ships` [3 spielbare Schiffe: *MV Kestrel-7*, *FV Albatros-Mk.IV*, *SC Dart-9*], **`ship_modules`** [10 platzierbare Innen- & Außen-Module], `passengers`, `interactables`) + fehlertoleranten `user://mods/`-Override-Layer (21/21 `pytest`-Tests inkl. strengem IP-Hygiene-Guard grün!).
- `GameState.gd` & `QaCapture.gd` — Erweitert um `--qa-start-inspection`, `--qa-open-panel=`, `--qa-preset=`, `--qa-ship=`, `--qa-build-demo`.

### Szenen & Kern-Skripte (`godot_project/scenes/` & `scripts/`)
- `scenes/ui/char_gen.tscn` + `scripts/ui/char_gen.gd` + `PortraitRenderer.gd` + `SegmentedMeter.gd` + `UiThemeFactory.gd` — **Vollständig überarbeiteter `style_c`-Charakter-Generator v2:** Modularer Paperdoll-Compositor mit Live-Proportionen-Slidern (**Gesichtsbreite, Gesichtslänge, Schulterbreite** via `paperdoll_skin_outfit.gdshader`), 8 Hauttönen, 9 Frisuren, 10 Natur- & Neo-Anime-Haarfarben, 5 Bart-Stilen, 7 Gesichtsdetails (Piloten-Brille, Narbe, Sommersprossen, AR-Visier, Cyber-Auge), klassischem Schmuggler-Preset, schwebendem `SWITCH TO: AUTONOMOUS ROBOT`-Toggle, 10-Segment-LED-Skillbalken, echter 1×/3× Wusel-Vorschau & **3-Schiffe-Startauswahl**.
- `scripts/ship/ShipGridData.gd` & `ShipEntity.gd` — Texturierte Zelda-3/4-Innenwände (Lüftungsschlitze, Kühlrohre, Cyan-Statusleisten, Floor-Ambient-Occlusion) + dicke durchgehende Außenhüllen-Fasen, 2×2-Großpanzerplatten-Autotiling auf dem Dach + Cyan-Holo-Sweep, **Live-Schiffs-Ausbau (`[B]`-Modus)** für Innen-Module (Doppelboden, Dummy-Kühlschacht `-4,5%` Hohlraum, Hilfs-Reaktor, Terminal, Passagier-Platz, Bot-Dock) & Außen-Hardpoints (Sensor-Array `+480m`, Booster-Triebwerk `+1500kN`, Zwillingsgeschütz, Tarn-Spoofer `-180m` Profil), sichtbare Außen-Pod-Scan-Schatten & Live-Schiffswechsel zwischen allen 3 Schiffen!
- `scripts/ship/CrewUnit.gd` — Echte Nano-Banana-Wusel-Sprites für Crew, Bots, 6 Passagiere (**Zustandsmaschine:** `SEATED`, `WANDERING`, `TAMPERING`, `PANICKING`, `HOSTILE`, `DETAINED`; Protokolldroiden-Eskorte; Undercover-Pirat + Kopfgeld; Crowd-Cover-VIP) & **Rost-Marder**-Critter.
- `scripts/ship/InspectorUnit.gd` — Vollständige `InspectorAI` (Außen-Volumen-Check `> 15 %`, A*-Laufwege, Sichtkegel `-45 %` bei Licht aus, Fortschritt/Verdacht 0–100 %, Deckfracht-Zeitverdünnung, Köder-Geständnis, 7-Sekunden-Bestechungs-/Notfall-Fenster, Reaktion auf alle 3 Chaos-Ablenkungen & Trägheitsdämpfer-Ruckler 1×/2×/3×).
- `scripts/ui/TactilePanelOverlay.gd` — Zentrierte Taktile Detail-Panels mit **Taktik-Zeitstopp** (Schott-Keypad mit 0-9-PIN & Subterfuge-Bypass, Raum-/Licht-Terminal, Cockpit-Konsole inkl. Trägheitsdämpfer-Schub-Trick, Bot-Werkbank inkl. Explosionskopf-Zündung, Rost-Marder-Käfig) sowie Köder-, Trinkgeld- & 7-Sekunden-Notfall-Dialoge.
- `scenes/world/deck_and_flight.tscn` + `scripts/world/deck_and_flight.gd` — Aufgeräumtes HUD (Lackierung, Bot-Slots & M2-Szenarien im aufklappbaren `☰ MENÜ / VERWALTUNG`-Drawer), schwebende Mouseover-Tooltips auf allen interaktiven Objekten, dynamisches Zoll-Inspektions-Banner & Sektor-Sternenfeld mit echten Sektor-Schiff-Sprites.

---

## 3. Toolchain & Verifikations-Kommandos (Alle verifiziert!)

```powershell
# 1. Komplette M2-QA-Suite (19/19 pytest + Godot Import + Headless + 7 Ingame-Screenshots):
powershell -ExecutionPolicy Bypass -File tools\run_m2_qa.ps1

# 2. Asset-Slicer / Contact-Sheets neu generieren:
python tools\build_all_m2_assets.py
python tools\extract_paperdoll_bases.py

# 3. Nur Schema- & Asset-Tests:
python -m pytest -v tests\test_data_schemas.py
```

---

## 4. Direkter Einstiegspunkt für den nächsten Chat (Meilenstein 3)

**Meilenstein 2 + großer Visual-Upgrade-Pass sind abgeschlossen.** Im nächsten Chat direkt mit **Meilenstein 3 – 2D-Sektorflug, CoM-Physik, Außen-Container-Scan-Schatten & Manuelles/Tug-Docking** starten:
1. `data/locations.json` & `data/factions.json` anlegen (alle 4 Orte im Sektor *Kestrel-Rand*: *Vespera-IV*, *Kestrel-Hub*, *Die Drift*, *M.S. Fortuna Rex* + Fraktionen & Patrouillen-Routen).
2. **Echte 2D-Sektor-Interaktion:** Beim Annähern an Stationen/Wracks Andock-Prompt öffnen → **Manuelles *Ports-of-Call*-Docking** (Schub, Winkel & Relativgeschwindigkeit angleichen) ODER bezahlter **Tug-Schlepper**!
3. **Außen-Container-Scan-Schatten & Zero-Docking-Jettison:** Patrouillen-Scanner prüft Sichtlinie durch angebrachte Außen-Pods; im Flug abgeworfene Container driften physisch mit eigenem Impuls weiter (Dead Drops / Kurier-Übergabe / Verfolger-Köder).
4. **Patrouillen-Abfang:** Wenn Transponder AUS im Patrouillen-Sichtkegel → fließender Übergang zu Abfang / Inspektion (Vorbereitung auf WC2-Comms in M4).
5. *(Optional, sobald Nano-Banana-Quota wieder frei ist)*: Zusätzliche Paperdoll-Körperbasen (Typ A/B/Veylan) oder noch detailliertere Innenraum-Tiles direkt über `tools/process_assets.py` drop-in ergänzen.
