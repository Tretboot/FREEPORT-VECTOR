# HANDOFF.md – FREEPORT VECTOR (Kontext-Übergabe für künftige Chats & Agenten)

**Letzter Stand:** 2026-12-26  
**Aktuelle Phase:** **Meilenstein 1 implementiert & lokal verifiziert** (nächster Schritt: **Meilenstein 2 – Zoll-Inspektion, Passagier-Chaos & Taktile Konsolen-Panels**)  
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

## 2. Aktueller Code-Stand (Meilenstein 1)

### Autoloads (`godot_project/autoload/`)
- `EventBus.gd` — Zentrale typisierte Signale (Zoom, Dach, Flug, Fracht, Schäden, JobBoard, Mishaps, Squads, Log).
- `DataRegistry.gd` — Lädt alle 10 JSON-Kataloge aus `res://data/*.json` + fehlertoleranten Override-Layer aus `user://mods/<mod_name>/data/*.json`.
- `GameState.gd` — Captain-Profil (BG3-Pronomen, Spezies, Morphologie, Skills, Traglast-, Cyberware-Cap- & Zoll-Heat-Formeln), Livery, Transponder, Controls-Config.
- `QaCapture.gd` — Globales `F12`-Screenshot-Export-System + CLI-Flags (`--qa-scene=`, `--qa-screenshot=`, `--qa-zoom=`, `--qa-livery=`, `--qa-trigger-damage`, `--qa-wait-frames=`, `--qa-quit`).

### Daten-Kataloge (`godot_project/data/` — 100 % datengetrieben & modbar)
`palette_clean.json`, `species.json`, `morphology.json`, `skills.json`, `cyberware.json`, `appearance_presets.json`, `items.json`, `bots.json`, `bot_mishaps.json`, `ships.json` (*MV Kestrel-7*).

### Szenen & Kern-Skripte (`godot_project/scenes/` & `scripts/`)
- `scenes/ui/char_gen.tscn` + `scripts/ui/char_gen.gd` — Interaktiver Charakter-Generator (3-Spalten Frosted-Navy-UI, 4 Presets + Zufall, BG3-entkoppelte Pronomen/Körper/Stimme, Arme 2/3/4 Point-Buy, 6 Skills, Live-Portrait + 1×/3× Wusel-Vorschau).
- `scripts/ui/PortraitRenderer.gd` & `UiThemeFactory.gd` — Prozeduraler Neo-Anime-Portrait- & 4-Layer-Wusel-Renderer + Frosted-Navy-StyleBox-Factory.
- `scripts/core/NpcGenerator.gd` — Prozeduraler Generator für charmante, klar unterscheidbare NPCs/Passagiere.
- `scripts/ship/ShipGridData.gd` — `ShipGrid`, geteiltes `AStarGrid2D`, Cargo/Hardpoints, persistente Schäden, *Cosmoteer*-`T/m`-Formel, `CoM`-Drift, Volumen-Hohlraum-Check (`<= 15 %`).
- `scripts/ship/JobBoard.gd` — Event-getriebene, distanzgewichtete Pull-Job-Queue (`prio * comp / (1 + 0.18 * d)`) + datengetriebene Fehlbesetzungs-Mishaps (`competence = 0.25`).
- `scripts/ship/CrewUnit.gd` — Captain, Wusel-Bots (Program-Slots, defekter Zustand auf dem Boden, Sprechblasen, Sleep-When-Idle) & NPC-Passagiere.
- `scripts/ship/ShipEntity.gd` — Schiffs-lokaler Szenenbaum, Zelda-3/4-Top-Down-Deck, Live-Lackierung, persistente Schäden, Geheimfach-X-Ray, nahtloser Dach-Crossfade mit Cyan-Holo-Sweep, Pilot-Bot-Autopilot & manuelle Handsteuerung.
- `scenes/world/deck_and_flight.tscn` + `scripts/world/deck_and_flight.gd` — Spielbare M1-Sandbox inkl. Sensor-Blase & Fog-of-War, Fracht-Drag-&-Drop (mit Arm-Traglast-Check!), RTS-/Syndicate-Box-Select & Squad-HUD (`AUTO/GUARD/BREACH/OVERDRIVE`), Bot-Slot-Editor & `[F1]`-Steuerungs-/Controller-Menü.

---

## 3. Toolchain & Verifikations-Kommandos (Alle verifiziert!)

```powershell
# 1. Komplette M1-QA-Suite (pytest + Godot Class-Import + Headless + 4 Ingame-Screenshots):
powershell -ExecutionPolicy Bypass -File tools\run_m1_qa.ps1

# 2. Live Windows Computer-Use Test (steuert echtes Godot-Fenster via Win32 SendInput + Capture):
python tools\qa_window_driver.py --smoke-test

# 3. Nur Schema-Tests:
python -m pytest -v tests\test_data_schemas.py

# 4. Blender 5.3.1 CLI Check (offizielles Blender Lab MCP v1.0.3 ist ebenfalls in Antigravity aktiv!):
& "G:\Tools\Blender\blender.exe" --background --factory-startup --python blender_assets\scripts\check_blender_pipeline.py
```

* **Godot:** `C:\Godot\godot.cmd` (`4.7.2.stable.official`, Vulkan 1.4.312 / GTX 1080).
* **Blender Lab MCP (`blender_blender`, 26 Tools) & CLI:** `G:\Tools\Blender\blender.exe` (`5.3.1`, Auto-Start aktiv). **Aktiv nutzen** für 3D-Schiffe, Stationen, Container, Low-Poly-Cinematics und konsistente Top-Down-Hüllen-Renders!
* **Nano Banana (`image-generator`-Subagent):** **Aktiv nutzen** für echte Spiel-Assets & Texturen (90er-Anime-Portraits im eingelockten Clean-Stil, Planeten-/Nebel-Texturen, Hub-Hintergründe, nahtlose Deck-/Hüllen-Texturen & gelegentliche Visions-Mockups — danach ggf. per Python/Pillow auf unsere saubere Farbpalette & Godot-Grid zuschneiden!).

---

## 4. Playtest-Feedback zu Meilenstein 1 (User-Test 2026-12-26)

* **Was richtig gut funktioniert (unbedingt bewahren!):**
  * Der Kern-Loop **Rauszoomen → Dach schließt → Fliegen** und **Reinzoomen → Dach öffnet → Im Schiff herumlaufen & interagieren** funktioniert bereits super und macht Spaß.
* **Konkrete UX- & UI-Verbesserungen für Meilenstein 2 (hohe Priorität):**
  1. **Klares Mouseover-Hover-Feedback auf allen interaktiven Objekten:** Überall dort, wo man per **Linksklick** interagieren kann (Konsolen, Terminals, Tür-Panels, Frachtkisten, Hardpoints, Crew/Bots), muss ein deutliches **Mouseover-Highlight + kurzer Tooltip** (z. B. `[LMB] Konsole öffnen`) erscheinen, sodass direkt beim Klick das zugehörige Konsolen-/Detail-Panel aufgeht.
  2. **Aufgeräumteres HUD – Lackieren & Verwaltung in Untermenüs auslagern:**
     * Die **Schiffs-Lackierung** darf **nicht** dauerhaft rechts am Bildschirmrand im Flug-/Alltags-HUD stehen!
     * Ziel-Design (ab Hub-/Stationen-Ausbau in M5): Lackieren erfolgt im **Raumdock**, an speziellen Stationen oder ggf. selbst, wenn man irgendwo gelandet ist (genaues Konzept später ausarbeiten).
     * **Sofort für M2:** Alle Nicht-Echtzeit-Verwaltungs- und Dev-/Test-Funktionen (Lackierung, Bot-Slot-Verwaltung, Test-Buttons) in **aufklappbare Untermenüs / Menüleiste** packen, damit im normalen Spiel möglichst viel freie Sicht auf Schiff & Weltraum bleibt.

---

## 5. Direkter Einstiegspunkt für den nächsten Chat (Meilenstein 2)

Sobald der nächste Chat startet, direkt hier ansetzen (**Meilenstein 2 – Playtest-UX-Polish, Zoll-Inspektion, Passagier-Chaos & Taktile Konsolen-Panels**):
0. **Playtest-UX-Fixes aus Abschnitt 4 direkt zuerst umsetzen:** Mouseover-Highlights + Tooltips auf allen klickbaren Konsolen/Türen/Kisten + rechtes HUD entschlacken (Lackierung & Verwaltungsfunktionen in kompaktes Untermenü verschieben).
1. `data/passengers.json` & `data/interactables.json` anlegen (`DataRegistry` erweitern + `pytest`-Tests ergänzen, IP-Hygiene-Guard beibehalten!).
2. **Taktile Konsolen- & Tür-Detail-Panels (mit Taktik-Zeitstopp, direkt über Mouseover + Linksklick erreichbar!):** Tür-Keypad, Raum-/Licht-Terminal (`LICHT AUS`, `SCHOTT SPERREN`, `FEHLALARM`), Cockpit-Konsole inkl. **„Kaputte Trägheitsdämpfer“-Schub-Trick** (`dampener_abuse_count` 1×/2×/3× Eskalation!).
3. **`InspectorAI`** implementieren: Außen-Volumen-Check (`void_ratio > 15 %` -> Verdacht-Spike), physische Laufwege mit Sichtkegel, `Inspektions-Fortschritt (0–100 %)` & `Verdacht (0–100 %)`, Deckfracht-Zeitverdünnung, Köder-Fach („Reumütiges Geständnis“-Dialog) und 7-Sekunden-Bestechungs-/Notfall-Fenster.
4. **Passagier-Chaos:** Zustandsmaschine (`SEATED`, `WANDERING`, `TAMPERING`, `PANICKING`, `HOSTILE`), Knöpfe drücken (Transponder umschalten, Käfig öffnen, Schott öffnen), **Protokolldroide** eskortiert zurück, **Undercover-Pirat** schleicht zum Cockpit (Security-Bots rücken aus + Festsetzen gegen Kopfgeld) & Crowd-Cover für gesuchte VIPs.
5. **3 Aktive Chaos-Ablenkungen:** Explosionskopf-Bot (verbraucht `spare_bot_head`), Kleinstfeuer/Kurzschluss (nutzt direkt unser persistentes Damage-System!) und *Rost-Marder* im Käfig (inkl. Trinkgeld-Dialog `-25 % Verdacht / +20 % Fortschritt`).
6. **Echte Assets & Texturen parallel mitdenken:** Ab M2+ aktiv **Nano Banana** (cleane Portraits, Deck-/Hüllen-Texturen, Planeten) & **Blender Lab MCP** (3D-Props, Schiffe, konsistente Top-Down-Hüllen-Renders) nutzen; optional `/swarm` für klar getrennte parallele Module einsetzen.
