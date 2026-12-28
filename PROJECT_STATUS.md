# PROJECT STATUS & TODO – FREEPORT VECTOR

**Stand:** 2026-12-28  
**Aktuelle Phase:** **v0.1.2 VERIFIZIERT (commit-bereit für Release) — Physische Enter-Brücke & Taktisches Beamen, FTL-Crew-Posten & 3 skurrile Spezies, 3 einzigartige Sektor-Stationen + 2 neue Spielerschiffe + Bump-Mapping/Schadens-Decals, interaktiver NPC-Funk, 5-Kapitel-Story & Lore-Codex, reparierte Mimik/Lip-Sync, abgestufter System-Zoom + RMB-Autopilot, ruhiger Musik-Director & Echtes Vollbild (`F11`); 60/60 `pytest` grün** (siehe auch [HANDOFF.md](HANDOFF.md) & [AGENTS.md](AGENTS.md))

---

## 1. Abgeschlossene Vorbereitung (Phase 0 & 0.5)

- [x] **Ordnerstruktur & Referenzen sortiert (nichts gelöscht):** Aktive GDDs (`docs/gdd/`), Archiv (`docs/archive/`), Stilanker (`docs/references/style_anchors/`), Alt-Entwürfe (`docs/references/archive_drafts/`), neue Visions-Mockups (`docs/references/vision_mockups/`).
- [x] **Lokales Git-Repository & Doku (strikt lokal, kein Push):** `.gitignore`, `.gitattributes`, `README.md`, `PROJECT_STATUS.md`, sauberer atomarer Commit-Verlauf.
- [x] **Toolchain vollständig verifiziert:**
  - Godot `4.7.2.stable` (Vulkan 1.4.312 / GTX 1080) + Ingame-Screenshot-Export (`F12` & CLI) + Computer-Use-Window-Driver (`tools/qa_window_driver.py`).
  - **Blender `5.3.1` + offizielles Blender Lab MCP v1.0.3 (26 Tools)** gefixt, konfliktfrei eingerichtet (altes Community-Addon deaktiviert, nicht gelöscht) und live verbunden.
  - **Firecrawl** & **Nano Banana (`image-generator`)** aktiv im Workflow.
- [x] **Große Research-Datenbank / Wiki angelegt (`docs/research_wiki/`):**
  - Empirische Formeln, Balancing-Kurven, Performance-Patterns und Anti-Patterns aus *Starsector*, *Ostranauts*, *Contraband Police*, *Prison Architect*, *Cosmoteer*, *Factorio (FFF #421)*, *Caves of Qud*, *Cyberpunk 2077 (2.0/2.1)* und *Supreme Commander*.
- [x] **Erweiterte Design-, Art- & Architektur-Specs erstellt:**
  - [ART_DECISION_LOG.md](docs/references/ART_DECISION_LOG.md) (Vollständige Mockup-Bewertungs-Historie; **Charakter-/Portrait-Stil `style_c` EINGELOCKT**; keine Brauntöne; Ziel-Mix Stil A+B mit *Wing Commander 3/4* × *Blade Runner* × *Syndicate* × *LEGO Space*).
  - [character_and_cyberware_spec.md](docs/gdd/character_and_cyberware_spec.md) (BG3-entkoppelte Identität, volle Frisur-/Haar-/Gesichts-/Körper-Anpassung, *Ghost-in-the-Shell*-Voll-Roboter-Hülle, charmante Crew mit 4-Layer-Wusel-Wiedererkennbarkeit & prozeduraler `NpcGenerator`).
  - [06_dual_control_roof_zoom_and_identity_ux.md](docs/research_wiki/06_dual_control_roof_zoom_and_identity_ux.md) & [07_scifi_aesthetics_syndicate_rts_and_modular_ships.md](docs/research_wiki/07_scifi_aesthetics_syndicate_rts_and_modular_ships.md) (Dach-Zoom-Steuerung, **RTS-/Syndicate-Squad-Markieren & Gruppieren (`Strg+1..4`, Overdrive)**, *Blade Runner*/*Shadowrun*/*WC3-4*/*LEGO Space* Deep Research).

---

## 2. Toolchain-Verifikation (Aktueller Stand)

| Komponente | Status | Version / Pfad | Stand |
| :--- | :---: | :--- | :--- |
| **Git** | OK | `2.56.0.windows.2` | Lokales Repo `main`, kein Remote. |
| **Godot 4.x** | OK | `4.7.2.stable.official` (`C:\Godot\godot.cmd`) | Vulkan 1.4.312, Screenshot-Export & Computer-Use verifiziert. |
| **Blender Lab MCP + CLI** | OK | `Blender 5.3.1` + `v1.0.3` (26 Tools) | In Antigravity verbunden (`blender_blender`), Auto-Start aktiv, CLI-Export getestet. |
| **Firecrawl Research** | OK | MCP (`firecrawl_firecrawl`) | Wikis, Reviews, Dev-Blogs & Reddit-Threads über Search/Scrape/Alexandria ausgewertet. |
| **Nano Banana** | OK | `image-generator`-Subagent | Aktiv für Portraits, Planeten, Texturen & Visions-Mockups. |
| **Python / QA** | OK | `Python 3.15.2` (`Pillow`, `numpy`, `pywin32`, `pytest`) | Palette-Tools, Smoke-Tests & Window-Driver bereit. |

---

## 3. Aktualisierte Roadmap & Todo-Liste

- [x] **Phase 0 & 0.5:** Setup, Git, Toolchain/Blender-MCP-Fix, Research-Wiki, Zoom-/Charakter-/Cyberware-Specs & Visions-Mockups
- [x] **Meilenstein 1 – Daten-Kern, 1080p–4K Dach-Zoom, Charakter-Start, Asymmetrisches `ShipGrid` & RTS-/Syndicate-Wusel-Crew (ABGESCHLOSSEN):**
  - `project.godot` auf `1920×1080` (`canvas_items`, `expand`) + vollständiges Tastatur-/Maus- & **Controller-/Gamepad-InputMap** + `[F1]`-Steuerungsmenü.
  - Autoloads: `EventBus`, `DataRegistry` (10 JSON-Kataloge + `user://mods/` Override + 14/14 `pytest`-Tests grün), `GameState`, `QaCapture`.
  - **Interaktiver Charakter-Generator** (eingelockter Clean-Neo-Anime-Look: Frisur/Haarfarbe/Gesicht/Körperbau, BG3-entkoppelte Pronomen, 6 Spezies inkl. Aliens & *GitS*-Voll-Roboter, 2–4 Arme Point-Buy, 6 Kernskills, Live-Portrait + 1×/3× Wusel-Vorschau) + prozeduraler `NpcGenerator`.
  - Asymmetrisches 2D-Top-Down-Startschiff (*MV Kestrel-7* mit Zelda-3/4-Nordwand-Tiefe, 5 Live-Lackierungen *Futuron / WC4 / M:Tron / Space Police / Keller-7*, persistente Schäden inkl. Einschusslöcher/Brandflecken/defekte Bots, Geheimwand, Doppelböden, Außen-Hardpoints, Live-Masse/`CoM`/Volumen, Fracht-Drag-&-Drop mit Arm-Traglast-Check).
  - Nahtloser **Dach-Zoom** (Innenraum ↔ geschlossene Außenhülle + Cyan-Sensor-Blase & Fog-of-War, Pilot-Bot-Autopilot `RMB` vs. Handsteuerung `WASD`/Controller) + **RTS-/Syndicate-Squad-Steuerung** (Box-Select, `Strg+1..4`, Stances, `IPA-Overdrive`, Bot-Slot-Editor & datengetriebene Fehlbesetzungs-Ereignisse).
- [x] **Meilenstein 2 – Grafik-/Font-/Tileset-Sprung, Playtest-UX-Polish, Zoll-Inspektion, Passagier-Chaos & Taktile Konsolen-Panels (ABGESCHLOSSEN):**
  - **Visueller, Schiffs-Redesign- & Licht-FX-Sprung:** Gebündelte SIL-OFL-Sci-Fi-Fonts (`Orbitron`, `Chakra Petch`, `Rajdhani`, `Share Tech Mono`), `default_texture_filter=1`, Chroma-Key-Slicer (`tools/process_assets.py`), echte Nano-Banana-Wusel-Sprites (12), Sektor-Schiffe, **neu designte 3D-zu-2D-Spielerschiffe via Blender 5.3 + 3D-Normal-Map-Ink-Pass & echte Tangent-Space Normal Maps** (*MV Kestrel-7*, *FV Albatros-Mk.IV*, *SC Dart-9*), ruhige Raum-Decks + beleuchtete Mittelkorridore, **halb-dicke (~11px) Innenwände**, schmale Schiebetüren, **variierende Prop-Größen**, **2D+3D-FX-Lichtsystem** (`WorldEnvironment` HDR-Bloom, `CanvasModulate`, Korridor-`PointLight2D`s, Inspektoren-Taschenlampe, `LIGHTS_OFF`, durchlaufender **`RED_ALERT`-Enter-Alarm `[G]`**), **strikte Raumdock-Sperre** für Schiffs-Upgrades/Umbau/Lackierung (`[E]` Dock/Undock), sowie der überarbeitete `style_c`-Charakter-Generator v2 (Morph-Doppelbild & Haar-Fix verifiziert!).
  - **Playtest-UX-Fixes:** Live-Mouseover-Highlights + schwebende Tooltips auf allen klickbaren Konsolen, Türen, Kisten, Hardpoints & Units; rechtes HUD komplett entschlackt (Lackierung, Bot-Slots & M2-Szenarien im kompakten `☰ MENÜ / VERWALTUNG`-Drawer).
  - **Vollständiges M2-Gameplay:** `data/passengers.json` & `data/interactables.json` (19/19 `pytest`-Tests grün), `InspectorUnit` (Volumen-Check `> 15 %`, Sichtkegel `-45 %` bei Licht aus, Fortschritt-/Verdacht-Banner, Deckfracht-Zeitverdünnung, Köder-Geständnis, 7-Sekunden-Bestechungs-/Notfall-Fenster), Passagier-Chaos (`SEATED/WANDERING/TAMPERING/PANICKING/HOSTILE/DETAINED`, Protokolldroiden, Undercover-Pirat + Kopfgeld, Crowd-Cover), zentrierte Taktile Detail-Panels mit Zeitstopp (inkl. Trägheitsdämpfer-Schub-Trick 1×/2×/3×) & alle 3 Chaos-Ablenkungen (Explosionskopf-Bot, Kleinstfeuer, *Rost-Marder* inkl. Trinkgeld-Dialog).
- [x] **Meilenstein 3 – 2D-Sektorflug, Sensor-Fog-of-War, CoM-Physik & Docking (ABGESCHLOSSEN, v0.0.1):**
  - Sektor *Kestrel-Rand* datengetrieben (`data/locations.json` + `data/factions.json`, 15 Kataloge, 29/29 `pytest`): weite **Strategic Zoom** + sensor-gebundene Sichtbarkeit, *Cosmoteer*-`T/m`-Kurve, `CoM`-Drift + RCS-Ausgleich, Transponder AN/AUS mit Konsequenzen.
  - **Manuelles *Ports-of-Call*-Docking** (`DockingController.gd`): BRG/VCRS/VREL-HUD, Zero-Overshoot-RCS-Bremse `[R]`, weiche Mag-Clamp-Fangzone, Cold-Coast-Schleichen (35 % Signatur), Tug-Schlepper `[T]` mit PD-Regler + Quick-Skip `[X]`, Sauber-Dock-Bonus, Kragen-Schrammen mit Hafengeld.
  - **Zero-Docking-Jettison** (`DriftCargoPod.gd`, `[J]`): Drift-Pods mit eigenem Impuls, Scan-Schatten, Köder-Mechanik & Bergung; **Patrouillen-Abfang** bei Transponder AUS im Kegel → fließender Inspektions-Übergang.
  - **MOD-Audio (v0.0.1):** ProTracker-Engine + FREEPORT-FM-Radio-Widget verdrahtet (AudioManager-Autoload, 12 EventBus-M3-Signale, `mod/`-Sammlung gitignore-konform lokal).
- [x] **v0.0.1-Release (2026-12-28, öffentlich auf GitHub):** `Tretboot/FREEPORT-VECTOR` + Release-Assets: **Windows-.exe (114 MB, embedded PCK)** & **Linux-x86_64 (80 MB / tar.gz 37 MB — Docker-Headless-Smoke-Test bestanden)**, 13 Screenshots, `README_RELEASE.md` (inkl. NixOS-Hinweisen: Vulkan-Treiber + `nix-ld`). Enthält zusätzlich den **M3.5-Combat-Light-Pass** (Warnschüsse/Grazing-Glow/Funken/Turrets), den **bundled-only FREEPORT-FM-Soundtrack (11 Originaltracks)** und den **Debug-Menü-Rauswurf** (Playstates spielerisch erreichbar).
- [x] **v0.0.1.2-Release (2026-12-28, öffentlich auf GitHub — Repair-Release):** Defekter lokaler v0.0.2-Aufbau (leere Intro-.tscn als Main Scene + GDScript-Parse-Fehler im Audio-Autoload + gelöschte Raw-Assets) vollständig repariert — **kein Datenverlust** (alles via Git zurückgewonnen). Neu: **Tretboot-Intro** (Präsentation → Title-Fly-in → **Musik-Credits** der 37 Tracks, skipbar), **eigenes Boot-Splash** (`tools/make_splash.py`, Godot-Credit enthalten), `data/mod_credits.json` + `tools/generate_mod_credits.py` (Credits aus MOD-Headern), Fair-Rotation-Audio-Fixes, `exclude_filter` für schlankere PCKs (Raw-JPGs bleiben im Repo), `AGENTS.md` (Verhaltensregeln + Incident-Report), 35/35 pytest + 14 frische Screenshots + Win/EXE- & Linux/Docker-Smoke-Tests.
- [x] **v0.1.0-Release (2026-12-28, öffentlich auf GitHub — Großes Overhaul):** 4 neue Blender-5.3-Spielerschiffe (alte Designs als NPCs/Wracks erhalten), monumentale 2200–2600px Raumstationen & 4000px Planeten inkl. 3D-Normal-Maps, 23 neue 3D-Blender-Interior-Props & ruhige Style-A-Decks, rebuilt Nano-Banana-CharGen (Typ A/B/C/D, eingeklappte Pronomen, Mimik + Blinzeln + 4-Visem-Lip-Sync), 6 wechselbare MOD-Sample-Triebwerke, eigene End-Credits (37 Tracks), normaler Karrierestart + Tutorial + Crew-Rettungen, nahtlose Sonnensystem- & Galaxie-Hyperraumkarte (4 Sternensysteme + Warp-Cutscene), Planeten-Landungen mit Cutscene & Bars/Quests, baubare Außen-/Tarn-Dockingports + Schleich-Enter auf Schiffe unter laufender Zoll-Inspektion, Signature-Avionik-UI + RTS-Squad-Kommando, leuchtende Ionen-Nebel mit Unterwasser-LFO-Filter, 2D-Positional-Audio & Zoom-Hall, Random Events, 56/56 `pytest` + kompakte `.zip`/`.tar.gz`-Archive + `.sha256` Checksummen.
- [x] **v0.1.2-Meilenstein (2026-12-28 — Physisches Entern/Beamen, Crew-Posten, Sektor-Stile, Story/NPC-Funk & Playtest-Polish):** Echtes Exklusives Vollbild (`F11` / `Alt+Enter`, ohne Taskleiste), abgestufter Zoom + Rechtsklick-Autopilot in der belebten Sonnensystem-Karte, reparierte Gesichts-Mimik & 5-Visem-Lip-Sync (`PortraitRenderer.gd` v4), ruhiger Musik-Director mit 26s-Hysterese, physisch begehbare Schleusenbrücke + Schweißbrenner + Notstrom-Kabel + raumgezieltes Teleporter-Beamen (`BoardedVesselEntity.gd`), 3 neue einzigartige Sektor-Stationen (`Argus-9`, `Nachtwache`, `Aegis-Stern`) + Per-System-Licht/Sterne + 2 neue Spielerschiffe (`SV Korsar-Mk.II`, `MV Mastodon-8`) + 3 neue NPC-Schiffe + Normal Maps & Bump-Mapped Schadens-Decals, FTL-Crew-Posten + autonomes Crew-Chaos + 3 skurrile Alien-Spezies (`Vrix`, `Koloss`, `Solari`) mit Nano-Banana-Portraits & 0,68×–1,34× Wusel-Skalierung, interaktiver NPC-Funk (`CommsHailOverlay.gd`) + 5-Kapitel-Story & Lore-Codex (`[L]`, `CodexStoryOverlay.gd`), **60/60 `pytest` grün** & 9 HD-Screenshots verifiziert.
- [ ] **Meilenstein 4 – Wing-Commander-Comms, GTA-Sterne & Kaperei:**
  - WC2-Funk-Overlay mit transparenter Skillcheck-Aufschlüsselung (`CHARISMA`, `SUBTERFUGE`, Spezies/Arm-Auffälligkeit!), GTA-Fahndungsstufen 1–4 (inkl. Cold Running), Enterkampf durch die Luftschleuse, Schiffs-Übernahme & Frankenstein-Zusammenschweißen.
- [ ] **Meilenstein 5 – Hubs, Ripperdoc-/Cyberware-Upgrades, Multi-Stage-Mission & Modding-Guide:**
  - Alle 4 Orte (*Vespera-IV* Bar *Rostige Düse*, Werft, Untergrundclub *Keller 7* mit dynamischem `PointLight2D`, *Kestrel-Hub*, *Die Drift*, *M.S. Fortuna Rex*).
  - **TODO (Cyberpunk-2077-inspiriert):** Ripperdoc-Kliniken in *Keller 7* (Schwarzmarkt-Chrom & Overclock-Zone) und *M.S. Fortuna Rex* (High-End-Implantate: Optik, Nervensystem, Hydraulik-/Extra-Arme, Schmuggel-Torso, Trägheits-Skelett, Cyberdeck/Bot-Uplink).
  - Vollständige 5-stufige Vertical-Slice-Mission & `docs/modding_guide.md`.
- [ ] **Meilenstein 6 – 3D-Cinematic- & Art-Polish (Blender Lab MCP + Nano Banana) + Post-VS-Erweiterungen:**
  - 3D-`SubViewport`-Anflüge, Tug & Side-by-Side-Abfang via Blender 5.3 MCP/CLI; finale Nano-Banana-Portraits, Planeten-Texturen, Hub-Artworks & CRT-/Scanline-Shader.
  - **Langfrist-Roadmap (Post-VS Todo):** Vielfältige *Futuron / Classic Space / M:Tron / Space Police*-Schiffsklassen, startbare Mini-Jäger (Hangar-Bay), eigene Trägerschiffe & Landen auf stark verteidigten Militär-Trägern (anfangs nicht kaperbar!).
