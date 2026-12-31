# HANDOFF.md – FREEPORT VECTOR (Kontext-Übergabe für künftige Chats & Agenten)

**Letzter Stand:** 2026-12-31  
**Aktuelle Phase:** **v0.1.2 FINAL (Godot) + `v0.2.0-blood-poc.1` Pure-Blood 0.0.23 Real-Time 3D PoC (`blood_project/`)** *(erster experimenteller Echtzeit-3D-PBR-PoC parallel zu `godot_project/`: einheitliche `wgpu-native v29`-3D-PBR-Engine auf Windows & Linux [~95 FPS auf GTX 1080], 19 neu generierte ComfyUI-3D-PBR-Textursets [57 PNG-Maps], 7-Shot-Echtzeit-3D-Intro, echte 3D-Quaternion-Kistenphysik, 4-Stufen-Zoom `SCHIFF → RAUM → SYSTEM → STERNENKARTE`, 11-Track Hi-Fi-`.mod`-Audioengine, `10/10` Pure-Blood-Tests + `65/65` `pytest` grün; 3D-Modelle aktuell noch stark vereinfachte Platzhalter — siehe [blood_project/LEARNINGS_AND_HANDOFF.md](blood_project/LEARNINGS_AND_HANDOFF.md))*.  
**Spielstand v0.1.2:** Prozedurale Seed-Galaxie & Geheimsektoren, Dynamische Crew-Geschichten, Save/Load (`F5`/`F9`), Raumkampf & Polizei-vs.-Piraten-Jagden, GTA-Nebel-Stealth & Volumetrische Nebel-Shader, nahtlos begehbare Luftschleuse + verriegelbare Schotts & Progressions-Beamen, bunte 3D-Freizeit-Decks (Arcade/Spa/Lounge/Mini-Disco) + Drag-&-Drop-Bau + Freeform-Lackierung, Specular & Transponder-Navigations-Strobes, echte 3D-Blender-Star-Wars-Landecutscene inkl. Doppler-Audio, 11 neu komponierte Amiga-MODs, MU/TH/UR-6000-CRT-Handbuch (`[H]`) + PDF-Handbuch & `AGENT_EXTENSION_GUIDE.md` (65/65 `pytest`, alle HD-Screenshots & Win/Linux-Smoke-Tests verifiziert).
**Git-Regel:** **Lokal-first arbeiten.** Release-Pushes nur explizit bei Meilensteinen auf das öffentliche Repo `Tretboot/FREEPORT-VECTOR` (die `.mod`-Sammlung in `mod/`, das 4.8-Doppelprojekt, `Research/` und `release/` sind gitignoret). Sauberer Commit-Workflow auf `main`; Tags: `v0.0.1`, `v0.0.1.2`, `v0.0.1.3`, `v0.1.0`, **`v0.1.2`**.
**Pflicht-Lektüre für jeden Agenten:** **[AGENTS.md](AGENTS.md)** (Verhaltensregeln, Release-Checkliste & Incident-Report), **[docs/architecture/AGENT_EXTENSION_GUIDE.md](docs/architecture/AGENT_EXTENSION_GUIDE.md)** sowie **[docs/architecture/LOCAL_COMFYUI_BLOODSHOT_3D_LOD_PIPELINE.md](docs/architecture/LOCAL_COMFYUI_BLOODSHOT_3D_LOD_PIPELINE.md)** (lokaler ComfyUI/PBR-Stack, Bloodshot↔Godot-GLB-Brücke, Voll-3D-LOD0/1/2-Schiffszielbild).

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
- `scripts/ship/ShipGridData.gd` & `ShipEntity.gd` — **Komplettes Raumschiff-Redesign & 2D+3D-FX-Lichtsystem:**
  - Alle 3 spielbaren Schiffe (*MV Kestrel-7* `24×14`, *FV Albatros-Mk.IV* `26×16`, *SC Dart-9* `22×12`) sowohl spielerisch/architektonisch (klare beleuchtete Mittelkorridore `CORRIDOR`, ruhige Raum-Decks ohne Schachbrett-Unruhe, 100 % luftdichte & erreichbare Räume per `pytest`-Topologie-Check abgesichert!) als auch optisch komplett neu entworfen!
  - **Blender-5.3 3D-zu-2D-Raumschiff-Pipeline (`blender_assets/scripts/render_player_hulls.py` + `tools/ink_blender_hulls.py`):** Custom-Polygon `bmesh`-Raumschiffe mit 45°-Fasen, mehrteiliger Panzerung, Multi-Pane-Cockpitglas, Geschütztürmen, Kühllamellen, Docking-Ringen, Triebwerksdüsen, **3D-Normal-Map-geführtem `#0B1220`-Neo-Anime-Ink** + echten **Tangent-Space Normal Maps** (`CanvasTexture`) für dynamische 3D-Beleuchtung im Weltraum (`DirectionalLight2D` + Stations-`PointLight2D` + `WorldEnvironment` HDR-Bloom) & schiffsweiten Cyan-Holo-Sweep!
  - **Halb-dicke (~11px) verbundene Innenwände**, schmale achsenausgerichtete Schiebetüren, **unterschiedliche Prop-Größen** (kompakte 21×21-Frachtkisten, schmale Wand-Konsolen, 1,32×-Hero-Reaktor, große 42×34-Außenpods) & **dynamisches Innenraum-Lichtsystem** (`CanvasModulate`, Korridor-Deckenlampen, pulsierender Reaktor, bewegliche Inspektoren-Taschenlampe, Tarn-Modus `LIGHTS_OFF` & pulsierend-durchlaufender **`RED_ALERT`-Enter-Alarm `[G]`**!).
  - **Strikte Raumdock-Sperre:** `[B]` Schiffs-Ausbau/Module, Hangar-Wechsel, Lackierung & Werft-Reparatur sind ausschließlich angedockt an einem Raumdock (`STATION: KESTREL-HUB` / `M.S. FORTUNA REX`, `[E]` An-/Abdocken) erlaubt.
- `scripts/ui/PortraitRenderer.gd` + `tools/fix_smuggler_bust.py` + `paperdoll_skin_outfit.gdshader` — Morph-Doppelbild- & Haar-/Stirn-Artifakte bei *Silt* / *Typ A* / *Schmuggler* restlos behoben (symmetrische saubere Front-Büsten, weicher Morph-Übergang, fehlerhaftes Cheek-Headset entfernt).
- `scripts/ship/CrewUnit.gd` — Echte Nano-Banana-Wusel-Sprites für Crew, Bots, 6 Passagiere (**Zustandsmaschine:** `SEATED`, `WANDERING`, `TAMPERING`, `PANICKING`, `HOSTILE`, `DETAINED`; Protokolldroiden-Eskorte; Undercover-Pirat + Kopfgeld; Crowd-Cover-VIP) & **Rost-Marder**-Critter.
- `scripts/ship/InspectorUnit.gd` — Vollständige `InspectorAI` (Außen-Volumen-Check `> 15 %`, A*-Laufwege, Sichtkegel `-45 %` bei Licht aus, Fortschritt/Verdacht 0–100 %, Deckfracht-Zeitverdünnung, Köder-Geständnis, 7-Sekunden-Bestechungs-/Notfall-Fenster, Reaktion auf alle 3 Chaos-Ablenkungen & Trägheitsdämpfer-Ruckler 1×/2×/3×).
- `scripts/ui/TactilePanelOverlay.gd` — Zentrierte Taktile Detail-Panels mit **Taktik-Zeitstopp** (Schott-Keypad mit 0-9-PIN & Subterfuge-Bypass, Raum-/Licht-Terminal, Cockpit-Konsole inkl. Trägheitsdämpfer-Schub-Trick, Bot-Werkbank inkl. Explosionskopf-Zündung, Rost-Marder-Käfig) sowie Köder-, Trinkgeld- & 7-Sekunden-Notfall-Dialoge.
- `scenes/world/deck_and_flight.tscn` + `scripts/world/deck_and_flight.gd` — Aufgeräumtes HUD (Lackierung, Bot-Slots & M2-Szenarien im aufklappbaren `☰ MENÜ / VERWALTUNG`-Drawer), schwebende Mouseover-Tooltips auf allen interaktiven Objekten, dynamisches Zoll-Inspektions-Banner & Sektor-Sternenfeld mit echten Sektor-Schiff-Sprites.

### Meilenstein 3 (neu): Sector-Docking-Kern, Jettison, Patrouillen & MOD-Audio (v0.0.1)
- **Daten-Kataloge (15 total, `pytest`-abgesichert):** `data/locations.json` (Sektor *Kestrel-Rand*: *Vespera-IV* (Planet, nicht andockbar), *Kestrel-Hub* (Station), *Die Drift* (driftendes & rotierendes Wrack, high-danger), *M.S. Fortuna Rex* (rotierender Casino-Riese) — je Andock-Kragen-Geometrie (`collar_offset`, `approach_deg`, Fangfenster, Schleppergebühr, Sauber-Dock-Bonus)) & `data/factions.json` (Zoll-Schutzkommando CPC / Frachtführer-Gilde / Kobal-Kartell + 4 Patrouillen-Routen mit Sichtkegeln).
- **`scripts/world/DockingController.gd`:** Manuelles *Ports-of-Call*-Andocken mit **BRG/VCRS/VREL-Telemetrie**, **Zero-Overshoot-RCS-Bremse** (`[R]`, exaktes Impuls-Clamping), **weicher Mag-Clamp-Fangzone** (Winkel ≤ 15° + PILOTING-Skalierung, lateral & Relativgeschwindigkeit im grünen Fenster → Magnet-Einzug), **Cold-Coast-Schleichanflug** (Transponder AUS + kein Schub = 35 % Sensor-Signatur), **Tug-Schlepper `[T]`** mit PD-Regler (Pre-Staging-Punkt → axialer Einzug, manuelle Übersteuerung bricht ab mit 50 % Erstattung), **Schnelldock `[X]`** (Express-Pass zu 150 % Gebühr), Kragen-Geschwindigkeit selbst berechnet (umgeht den Godot-4.7-`get_velocity_at_local_position`-CoM-Bug), Aufprall-Impuls → Hüllenschaden + Hafenmeister-Strafe, Sauber-Dock-Credit-Bonus, Prox-Alarm (im HUD abschaltbar) & Zonen-Danger für den Musik-Director.
- **`scripts/world/DockingHudOverlay.gd`:** Andock-HUD mit Ein-Instrument-Anzeige (Anflugachse + Relativgeschwindigkeits-Vektor), 3-Werte-Ampel, Fangzellen-Status, Transponder-/Cold-Coast-Badges & allen Manöver-Buttons.
- **`scripts/world/DriftCargoPod.gd` + `[J]`-Jettison:** Im Flug abgeworfene Außen-Pods driften ballistisch mit eigenem Impuls weiter, werfen **Scan-Schatten** auf Patrouillen-Sichtlinien (Dead Drops), illegaleware-Pods dienen als **Köder** (Patrouille bleibt hängen), Bergung < 95 px bei ≤ 30 m/s → landet wieder an freiem Mag-Clamp oder im Frachtraum (`ShipGridData.stow_retrieved_pod`).
- **Patrouillen-Verfolgung:** Transponder AUS im Sichtkegel → Scan-Aufbau (Cold-Coast/Pod-Schatten/Sensor-Profil modifizieren) → **Abfang** → bei < 150 px fließender Übergang zur Zoll-Inspektion (M4-Vorbereitung); Transponder AN → ID-Freigabe-Log.
- **MOD-Audio verdrahtet (v0.0.1):** `AudioManager` jetzt als **Autoload registriert** (fand vorher nie statt!), **FREEPORT-FM-`RadioWidget`** im Welt-HUD unten rechts, 12 neue **EventBus-M3-Signale** (`docking_*`, `thruster_state_changed`, `patrol_pursuit_changed`, `sector_zone_changed`, `prox_alarm_ping`, `ui_click`, `external_pod_jettisoned`, `drift_pod_retrieved`, `tug_called`, `weapon_fired`) — genau die Signale, an die `AudioManager` defensiv bindet. `project.godot` wurde durch einen Godot-4.8-Editor-Re-Save beschädigt (Header ersetzt, `default_texture_filter=1` entfernt) und auf den verifizierten 4.7-Stand zurückgesetzt.
- **Neue QA-Flags:** `--qa-docking-demo` (Andock-Manöver-HUD auf Anflugachse) & `--qa-jettison-demo` (Zwei-Pods-Jettison im Flug); Screenshots `qa/screenshots/m3_*.png`.
- **Wichtig:** Die lokale `.mod`-Sammlung in `mod/` ist urheberrechtlich geschützt und wird per `.gitignore` **nie** committiert (laut `mod/README.md`); das Godot-4.8-Doppelprojekt `freeport-vector-(4.7)/` likewise.

### M3.5 (v0.0.1-Release-Pass): Combat-Light, Bundled-Audio & Debug-Rauswurf
- **Combat-Light-Pass:** `SectorLaser.gd` (fraktionsfarbige Bolzen — Cyan Gilde / Rot Zoll / Amber Kobal / Magenta Rex — mit Beam-Trail + angebundenem `PointLight2D`, der die normal-mapped Hülle von allen Seiten beleuchtet), `PatrolCombat.gd` (Zoll-Abfang → **4 Warnschüsse knapp vorbei** → dann Inspektion; Piraten-**Unterdrückungsfeuer** mit schlagenden Salven + `surrender_offer`-Signal als M4-Brücke; **Point-Defense-Turret** engageet automatisch via `weapon_fired`), `SparkBurst.gd` (Zero-G-Funkenregen + Blitzlicht), `ShipEntity.pulse_graze()` (**Grazing-Glow:** Pulslicht in Laserfarbe an der gestreiften Seite + abklingender Phosphor-Sheen), Motor-Glow wird bei Vollschub warm-amber, Wrack-amber-Beacon + Planet-Blauhalo.
- **Bundled-only Audio:** Der Generator komponiert 11 eigene FREEPORT-FM-Originaltracks; **v0.0.2 bündelt zusätzlich die 26 autorisierten Demoszene-Titel (intern umbenannt: `freeport_fm_<stimmung>_<nn>.mod`) → 37 Tracks total** inkl. neuer **MENU-Stimmung** (Oldfield-style C64-Opener = Start-/Menümusik via `play_menu_music()` in CharGen) + Interaktions-SFX-Slots (`pod_release`, `comms_blip`) für Jettison/Bergung/Surrender. Externe `.mod`-Sammlungen liest das Spiel nur noch per verstecktem `--audio-external-mods`-Flag; Radio-Widget mit In-Fiction-Tooltips + Gefahr-Reaktivität (Rahmen rot/amber, A500-LPF auto in POLICE/TENSE). Danksagung an die Amiga-Demoszene + Platzhalter-Hinweis in mod/README, README_RELEASE & Release-Notes. `.gitattributes`: `*.mod binary` (Line-Ending-Korruptionsschutz!).
- **Debug raus:** Szenario-Buttons (Inspektion/Pirat/Rot-Alarm/Explosion/Mishap) + `[G]` entfernt — **Regression-Guard in `pytest`**; Drawer = „SCHIFFSVERWALTUNG (NUR IM DOCK)"; CharGen-Return dezent im F1-Modal. Alle Playstates spielerisch erreichbar (Abfang→Inspektion, Piraten→Rot-Alarm).
- **Engine-Fallbacks (Godot 4.7.2):** `light_mode`/`LIGHT_MODE_ADD` existiert in diesem Build **nicht** (2D-Lichter sind per default additiv — nur `PointLight2D` nutzen); `PackedVector2Array` hat kein `push_front` (→ `Array[Vector2]` mit `insert`/`remove_at`).
- **Release v0.0.1:** Öffentliches Repo `Tretboot/FREEPORT-VECTOR`; Export-Presets (lokal, gitignoret) für Windows Desktop + Linux x86_64 (embedded PCK); Smoke-Tests bestanden (exe-eigener Screenshot + Linux-Headless-Lauf im Docker-Container); `release/` gitignoret — EXE/TARZ/Screenshots laufen nur als GitHub-Release-Assets.
- **Music-Bugfix (v0.0.1-Relaunch):** Zwei Fehlergaben Combined: (1) `ModSynthEngine._ready()` deaktiverte sich dauerhaft, wenn `get_stream_playback()` im ersten Frame null liefert (bekannter Generator-Pitfall) → Symptom „SFX ja, Musik nein" — Fix: lazy Akquise in `_process`. (2) Im Export fehlten die `.mod`-Dateien im PCK (include_filter) bzw. waren per DirAccess nicht enumerierbar — Fix: `include_filter="*.mod"` in den Presets + feste `BUNDLED_TRACK_FILES`-Liste mit `FileAccess.file_exists` (PCK-sicher wie die JSON-Kataloge). Verifiziert per `--qa-audio-probe` direkt aus der .exe: playlist=11, loaded, playback_ready, row 12, VU ≈ 0.57. Frischer 10er-Screenshot-Satz in `docs/screenshots/` (Release-Galerie inline im README & in den Release-Notes).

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

## 4. Direkter Einstiegspunkt für den nächsten Chat (Meilenstein 4)

**Meilenstein 3 + M3.5 sind abgeschlossen & released** (v0.0.1 auf GitHub; 31/31 `pytest`, Godot-4.7-Headless-Exit 0, M2-QA-Suite grün, Combat-Demo 500 Frames fehlerfrei, Win/Linux-Smoke-Tests bestanden). Im nächsten Chat direkt mit **Meilenstein 4 – Funk-Comms, Fahndungssterne & Kaperei** starten:
1. **WC2-Funk-Overlay** mit transparenter Skillcheck-Aufschlüsselung (`CHARISMA`, `SUBTERFUGE`, Spezies/Arm-Auffälligkeit!) — Anknüpfen an den bestehenden Abfang→Inspektion-Übergang des `DockingController` (Patrouillen rufen bei Abfang bereits `start_customs_inspection()`).
2. **GTA-Fahndungssterne 1–4** (inkl. Cold Running) — `GameState.wanted_stars` existiert bereits; Sterne-Stufen an `patrol_pursuit_changed` & Inspektionsergebnisse koppeln.
3. **Enterkampf durch die Luftschleuse**, Schiffs-Übernahme & Frankenstein-Zusammenschweißen.
4. *(Offene M3-Feinschliff-Punkte, wenn gewünscht):* Strategic-Zoom-Fog-of-War ausbauen (Sensor-Blase existiert schon), Kurier-Übergaben im Vorbeiflug (Pod-Handoff an NPC-Kurierschiffe), `weapon_fired`-Signal an ein erstes Außen-Modul (Point-Defense-Turret) binden.
5. *(Optional, sobald Nano-Banana-Quota wieder frei ist)*: Zusätzliche Paperdoll-Körperbasen (Typ A/B/Veylan) oder noch detailliertere Innenraum-Tiles direkt über `tools/process_assets.py` drop-in ergänzen.

---

## 5. v0.0.1.2 — Reparatur-Release & Intro/Credits (2026-12-28)

**Was war schiefgelaufen (v0.0.2-Lokalaufbau startete nicht):**
1. `run/main_scene` zeigte auf `scenes/ui/intro_sequence.tscn` — eine **leere (0-Byte)-Datei** (Write war abgebrochen). Godot bricht beim Laden der Main Scene ab.
2. `AudioManager.gd` (Working-Tree, nie committed) enthielt `for track_file, data in TRACK_BINDINGS:` — **Tuple-Unpacking in For-Loops ist in GDScript 4.x ein Parse-Error** → der Audio-Autoload konnte nicht instantiiert werden.
3. Vier Raw-JPGs (`assets/{portraits,sprites,tilesets}/raw/*_raw.jpg`) waren aus dem Working-Tree **gelöscht** (Release-Schlankheits-Versuch); das `backup_raw/`-Verzeichnis war leer. → **Nichts verloren: alles via `git restore` zurückgeholt** (war im letzten Commit enthalten).
4. Der erste v0.0.1.2-Export produzierte zusätzlich eine **korrupte EXE** (`Couldn't load project.binary, error 16`), weil die maschinenweite `TMP`/`TEMP`-Env auf ein **nicht existierendes Profil** (`C:\Users\Tret\...`) zeigt → Godot konnte das Temp-`project.binary` nicht schreiben. Fix: `TMP`/`TEMP` auf `C:\Users\tretboot\AppData\Local\Temp` setzen vor jedem Export.
→ Vollständiger Incident-Report + Verhaltensregeln: **[AGENTS.md](AGENTS.md)**.

**Was v0.0.1.2 enthält:**
- **Tretboot-Intro** (`intro_sequence.tscn/gd`, Main Scene): „TRETBOOT PRÄSENTIERT“ (Fade) → „FREEPORT VECTOR“ (Retro-Fly-in-Zoom, mittiger Pivot) → **Musik-Credits** (37 Tracks, 2-spaltig, aus `data/mod_credits.json`) → CharGen. **Skip per beliebiger Taste/Klick/Gamepad/Touch.**
- **`data/mod_credits.json`** + `tools/generate_mod_credits.py`: Credits aus den **ProTracker-Headern** (Modultitel/Pattern-Names) + Original-Dateinamen der lokalen `mod/`-Sammlung (Byte-Größen-Match) extrahiert; 11 Originals → TRETBOOT. Guarded-Test in `tests/test_mod_credits.py` (35/35 pytest).
- **Boot-Splash ersetzt:** `[display] splash/*` in `project.godot` + `assets/ui/splash.png` (via `tools/make_splash.py`) — eigene FREEPORT-VECTOR-Card (1,2 s) statt Godot-Logo; **Godot-Credit in Card & Intro-Credits** (MIT).
- **Audio-Logik (Fair-Rotation-Fixes):** Same-Mood-Guard in `_play_mood()` (DOCKED-Events wiederholen den Track nicht), `play_menu_music()`-No-Restart-Guard (C64-Opener läuft Intro→CharGen durch), `play_bound_track()` Parse-Fix. **TRACK_BINDINGS bleiben M4-Brücke** (Pirat→Machine-Head etc., noch nicht verdrahtet).
- **Kleinere Exporte:** Raw-JPGs bleiben im Repo (Editor/Tools brauchen sie) aber **außerhalb des PCK** (`exclude_filter` im Export-Preset) — Linux-Build 80 MB (v0.0.2: 83 MB), Windows 114 MB **mit 37 Tracks** (v0.0.1: 114 MB mit 11 Tracks).
- **Verifiziert:** 35/35 pytest, Godot-4.7-Headless (Import + Boot + Intro-Durchlauf) fehlerfrei, `--qa-audio-probe` aus der Release-EXE (playback_ready, 37 Tracks, MENU) & im Docker-Container (Debian), 14 Screenshots (deterministisch via `--max-fps 60` + QaCapture-CLI, inkl. 3 Intro-Shots).

**Neue QA-Flags in `QaCapture`:** keine — aber bewährt: `--max-fps 60` vor `--` für frame-exakte Captures, **absolute Pfade** bei `--qa-screenshot=` (relativ = relativ zu `godot_project/`!).

---

## 6. v0.0.1.3 — Playtest-Welle: Soundtrack-Samples als Instrumente, dynamischer Sound, GFX-Einstellungen (2026-12-28, Working-Tree, noch NICHT committed)

**Warum der Vorläufer gescheitert ist:** Der vorherige Agent hinterließ einen **ungetesteten, kaputten Working-Tree**: `EffectReverb` in `ModSynthEngine.gd` existiert in Godot 4.7.2 nicht (Parse-Error → der komplette `AudioManager`-Autoload starb — exakt das v0.0.2-Muster). Zusätzlich fielen erst im **Fensterlauf mit echtem Audiotreiber** Runtime-Fehler auf, die headless unsichtbar blieben (`_enabled=false` überspringt die Pfade): `AudioStreamPlayer` hat in 4.7 **weder `pan` noch `set_effect`/`get_effect`**, und `AudioEffectReverb` heißt in 4.7 `damping`/`wet`/`dry` (nicht `dampening`/`wet_level_db`/`dry_level_db`). Alles repariert + **Regression-Guards in `tests/test_retro_fx.py`**.

- **Pitchbare Instrumenten-Bank (`ModSampleSfx.gd`):** `guitar_stab` (Machine Head „davidian.1994" = `freeport_fm_alert_03.mod`, Sample „gitarowe uzyte" — die Credits des Moduls sagen wörtlich, die Gitarren-Samples stammen von Machine Head), `bass_pluck` (bass madness „the judge" = `freeport_fm_dock_04.mod`, `ST-16:franbass1`), `synth_lead` (doctor who = `freeport_fm_sector_01.mod`, `ST-11:R8-B-MONDO`). Harvesting über Präferenz-Quellen + Original-Namen-Hints + akustische Traits (ZCR/Attack/Länge); API: `play_instrument()`, `play_note(id, semitone)`, `play_motif(id, [semitones])`; Bericht sichtbar in `--qa-audio-probe` (`instruments`).
- **Dynamischer Sound-Engine:** Triebwerk-Layer L/R/Sub auf neuem **`ModEngine`-Bus** (Innenraum-Lowpass 3400→210 Hz je Zoom), **Amplituden-Pan** (konstante Leistung cos/sin) + Detune-Spread für Breite, Sustain-Spool-up beim Gashalten, Strafen-Scheren-Pan (`thruster_strafe_changed`), `space_hum`-Ambience-Bett bei Strategic-View; Musik-Bus bekommt Zoom-LPF + Reverb („Fern-Hall" rausgezoomt); **Radio-Ident-Jingle** (weiches Gitarren-Sting) bei jedem echten Track-Start; Andock-/Inspektions-Motive auf den geernteten Instrumenten.
- **Kein Boot-Splash mehr:** `splash/visible=false` in `project.godot` — das Spiel startet direkt mit dem Tretboot-Intro (weder Godot-Logo noch eigene Card).
- **GFX-Einstellungen (80er/90er-Look):** `assets/shaders/retro_screen.gdshader` (Downscale/Pixel-Grid, Scanlines, Farbtiefe-Quantisierung + geordnetes Bayer-4x4-Dithering, Vignette, Chroma-Versatz, CRT-Ballung) + neuer **`RetroFx`-Autoload** (CanvasLayer 50 über allen Szenen; bei „clean" ausgeblendet = null Overhead) + `GameState.gfx_config`/`GFX_PRESETS` (**clean / amiga / crt / pixel90s**) + `EventBus.gfx_config_changed` + **F1-Modal „GRAFİK & RETRO-FX"** (4 Presets + 7 Feinschleif-Zyklen) + QA-Flags `--qa-gfx=<preset>` & `--qa-open-gfx`.
- **Verifiziert:** 42/42 pytest; Headless- & Fensterlauf (echter Audiotreiber) fehlerfrei; `--qa-audio-probe` fensterweise: `playback_ready:true`, `render_peak≈0.26`, alle 3 Instrumente mit `source:"mod"`; Screenshots `qa/screenshots/gfx_{intro_amiga,world_crt,world_pixel90s,world_clean,modal}.png`.
- **Noch offen:** Commit/Tag/Export/Publish — der Tree ist verifiziert und nach AGENTS-Regel 3 commit-bereit (erst commit, dann export).
- **Release-Stand FINAL:** v0.0.1.3 wurde **komplett neu aufgesetzt** (der erste öffentliche v0.0.1.3-Release trug noch den kaputten Sound-Build): alter Tag & Release gelöscht, finaler Commit neu getaggt, GitHub-Release v0.0.1.3 mit den **Clean-Builds** (EXE + TAR.GZ aus Commit-Stand `e9dd49f`+docs; **ohne Zip-Asset** — Screenshots laufen als Repo-Gallery `docs/screenshots/v0013_*` & inline im Release-Body). Smoke: EXE `playback_ready:true`/37 Tracks/Instrumente `source:"mod"`, Docker/Debian `render_peak>0`.
- **v0.0.1.3 CLEAN (Sound-Fix; v0.0.1.4 wurde released & wieder zurückgezogen):** Playtest-Reports „überdröhnt/kaputt" + „Dr.-Who-Theme mit Störknacken". Echte Ursachen: (1) **Godot dekodiert `AudioStreamWAV.FORMAT_8_BITS` als UNSIGNED** — alle Synth-/MOD-Sample-Streams wurden als signed Bytes geschrieben → +128-Versatz, DC & Krach auf JEDEM Sample-SFX/Motor/Sting seit v0.0.1 (Musik unaffected: der Generator rendert Floats); (2) der Harvest legte Vokal-Samples in Rausch-Slots („You know what?" als rcs_puff — „whAT?" enthält den Hint „hat") → Stimmen-Salven 7×/s; (3) Motor-Stack auf Vollpegel ohne Innenraum-Dämpfung; (4) meine Musik-Bus-Zusätze (Zoom-LPF + Reverb) wurden als dröhnd/undurchsichtig wahrgenommen. Fixes: alle WAVs **16-bit signed**, **Master-Limiter** (ceiling −1 dBFS) als Clipping-Schutznetz, **Hint-Gate** (`HINT_REQUIRED_SLOTS`) für Noise-/Blip-Slots, Motor-Drone rein prozedural, Musik-Bus = exakt die v0.0.1.2-Kette, Level/Dämpfung korrigiert. Guards: `tests/test_audio_quality_guards.py` (46/46 pytest). Dev-Werkzeug: `godot_project/scripts/dev/audio_diag.gd` (offline: Harvest/Musik-Render/Mix-Summe messen). **Lehren:** niemals signed Bytes in 8-bit-WAVs schreiben; Noise-Slots brauchen Namens-Hints; neue Bus-Effekte brauchen einen Hör-Test vor Release; Releases erst nach „ja" des Maintaines (EXE-Test zuerst), Screenshots ohne Zip-Asset.
- **GFX-Feinschliff + Persistenz (nach Playtest-Screenshot):** Default-Start = CRT 80S-Look (Scanlines STRK / Vignette / Chroma sanft / Krümmung subtil) **mit 2x-Downscale**; Dither-Presets amiga/pixel90s überarbeitet (Dither 0.40/0.55 → 0.30/0.35, Steps 6/5 → 7/6, Downscale pixel90s 3 → 2); Controls- & GFX-Einstellungen persistiert in `user://freeport_settings.json` (GameState.load/save_settings, Write bei jeder Änderung; `apply_gfx_preset(persist=false)` für QA-Flags).

---

## 7. Release v0.1.0 — Das große Scale-, Interior-, CharGen-, Sternenkarten-, Boarding- & Nebel-Overhaul (2026-12-28)

**Auslöser & Ziel:** Komplettes Raumschiff-, Stations-Scale-, 3D-Interior-, Charakter-Generator-, Triebwerks-, Karriere-, Sternenkarten-, Planeten-Bar-, Außen-Dockingport-, Nebel-, Random-Event- & Positional-Audio-Overhaul inkl. Audit früherer Passes & `G:\AgentHоme`-Bereinigung.

- **4 neu designte Blender-5.3-Spielerschiffe + 1:1-Innenräume (`blender_assets/scripts/render_player_hulls.py` + `data/ships.json` v4):**
  - `sc_wren_1` (**SS Zaunkönig-1**, 16×10 kompakter Kurier-Starter, 0 Cr), `sc_dart_viper` (**SC Dart-9**, 22×12 Aufklärer, 14.000 Cr), `mv_kestrel_7` (**MV Kestrel-7**, 24×14 ikonischer asymmetrischer Frachter mit versetztem Steuerbord-Cockpit & Backbord-Triebwerksausleger, 26.000 Cr), `fv_albatross_heavy` (**FV Albatros-Mk.IV**, 26×16 schwerer Doppelnacellen-Industriefrachter, 48.000 Cr).
  - Die 3 alten Blender-Schiffsdesigns bleiben erhalten und fliegen als NPC-Schiffe & SOS-Wracks (`assets/sprites/sector/npc_{guild_courier,heavy_barge,raider_scout}{,_wreck}.png`).
- **Monumentaler Sektor-Scale + Giant-Blender-Raumstationen & Planeten (`blender_assets/scripts/render_sector_megastructures.py` + `tools/generate_planets.py`):**
  - Raumstationen überragen jetzt selbst Großfrachter: `STATION: KESTREL-HUB` (`2200 px`), `M.S. FORTUNA REX` (`2600 px`), `WRACK: DRIFT-04` (`1380 px`) inkl. echter 3D-Normal-Maps (`CanvasTexture`) + 4 atmosphärische Planeten (`3600–4200 px`: `Vespera-IV`, `Ferrum-Prime`, `Sable-IX`, `Aurelia-III`).
  - NPC-Schiffe & Patrouillen im echten 1:1-Schiffsmaßstab (`430–780 px`); Kragen-relatives Docking (`_collar_world_for`, `get_nose_half_length()` für millimetergenaues Nase-an-Kragen-Andocken ohne Überlappung) + dynamisches Ambient-Light-Docking-Rig (`PointLight2D`-Kragen-Beacon + 6 sequenzierte Runway-Lichter + Fangzonen-Box + Chevrons).
- **3D-Blender-Interior-Props & ruhiger Style-A-Innenraum (`blender_assets/scripts/render_interior_props.py` + `tools/generate_interior_tileset.py`):**
  - Alle 21 Innenraum-Hero-Props (Reaktor mit Cyan-/Magenta-Leitungen, geschwungene Brücke + Pilotensessel, Wandkonsolen, Kabinen-Sitze, Bot-Dock, Rost-Marder-Käfig, Triebwerks-Injektoren, Schleuse, alle 7 Frachtkisten & 6 Schiffsmodule) in Blender 5.3 mit 15°-Zelda-3/4-Neigung + `#0B1220`-Neo-Anime-Ink & Kontaktschatten gerendert.
  - Ruhige, klare matte Stahl-Decks & Korridore (keine grellen Streifen/Punkt-Überladung), ausgewogene Innenraum-Beleuchtung & dezente Raum-Bodenbeschriftungen (`BRÜCKE`, `REAKTOR`, `FRACHTDECK`, `SCHLEUSE`).
- **Charakter-Generator-Rebuild + Gesichts-/Sprachanimation (`char_gen.gd` + `PortraitRenderer.gd` + `tools/build_portrait_studio.py`):**
  - 4 neue Nano-Banana-Clean-Neo-Anime-Portraits mit semantischen RGB-Masken (`R`=Haar, `G`=Haut, `B`=Outfit-Akzent): **Typ A** (sportlich M), **Typ B** (sportlich W), **Typ C** (androgyn), **Typ D** (sehr massig/unförmig) + passende Top-Down-Wusel-Sprites.
  - **Pronomen-Auswahl standardmäßig eingeklappt** (`_pronouns_expanded = false`).
  - Live-**Gesichtsausdrücke** (`neutral/happy/angry/surprised/worried`), automatisches **Blinzeln**, **4-Visem-Lip-Sync-Sprechanimation** (`set_expression`/`set_talking`/`speak_for`) & Atem-Motion — getestet im CharGen & live in Rettungs-/Bar-Dialogen!
- **Wechselbare MOD-Sample-Triebwerke & End-Credits-Umzug (`data/engines.json`, `ModSampleSfx.gd`, `end_credits.tscn/gd`):**
  - 6 kauf- & wechselbare Triebwerke mit nahtlos überlappenden 16-Bit-MOD-Sample-Loops, live `🔊`-Hörprobe im Dock & individueller Triebwerksstrahl-Farbe.
  - Alle 37 Soundtrack-Credits aus dem Start-Intro (`intro_sequence.gd`) entfernt und in eigene **End-Credits** (`end_credits.tscn/gd`, auch über F1 erreichbar) verlagert.
- **Normaler Karrierestart, Crew-Aufbau, Tutorial, Sternenkarten & Planeten-Landungen:**
  - Start mit 1 kleinem Kurier (`SS Zaunkönig-1`), 1 Start-Crew (`Kira`), 1.200 Cr, einklappbarem 6-Schritte-Piloten-Tutorial (`TutorialOverlay.gd`), Stations-Crew-Markt & SOS-/Wrack-Rettungen mit sprechenden Portraits.
  - **Nahtloses Rauszoomen bis zur Sonnensystem-Karte & Galaxie-Hyperraumkarte (`StarMapOverlay.gd` + `data/star_systems.json`):** 4 spielbare Sternensysteme (`Kestrel-Rand`, `Valkyr-Gürtel`, `Nyx-Nebel`, `Solis-Zentrum`) mit Sprungrouten, animierter Hyperraum-Sprung-Zwischensequenz & System-übergreifenden Quests.
  - **Planeten-Landung mit Zwischensequenz & Raumhafen-Bar (`PlanetHubOverlay.gd`):** Atmosphären-Landeanflug-Cutscene → Bar (*Zur Rostigen Düse*, *Schmelztiegel*, *Neon-Spiegel*, *Goldener Horizont*) mit animiertem Barkeeper, Drinks, Gerüchten, Quest-Annahme/-Abgabe, lokaler Crew & Reparatur.
- **Regressions-Fixes & Release-Optimierung:**
  - Default-Grafik wieder auf `clean` HD + `world_only = true` (`RetroFx` auf Layer 2 unter HUD Layer 10, `SETTINGS_VERSION = 2` Migration); Docking-Korridor-Leitschienen (`base - a * 680.0`), Triebwerk-Stereo-Pan (`mid_y`), `PatrolCombat`-Schaden (`10.0`), `RadioWidget`-Tooltip-Newlines & Tippfehler gefixt.
  - Verlustfreier PNG-Optimizer (`tools/optimize_release_assets.py`, sparte 1,81 MB) + verschärfte `exclude_filter` in `export_presets.cfg`.
- **Außen-Dockingports (baubar & getarnt) + Schiff-zu-Schiff-Schleich-Enter (`ship_modules.json`, `ShipBoardingOverlay.gd`):**
  - 2 neue 3D-Blender-Außenmodule: `ext_docking_collar` (**Außen-Dockingport**, −15 % Enter-Lärm) & `ext_stealth_dock_clamp` (**Versteckter Tarn-Dock-Port**, als Wartungsluke getarnt, −42 % Entdeckungsrisiko).
  - Im Sektor treiben andockbare Fremdschiffe inkl. Live-Szenario **„ZOLL-INSPEKTION LÄUFT!“** (CPC-Zollkreuzer bereits seitlich an `FRACHTER 'VEGA-4'` angedockt → unbewachter Frachtraum am Heck, `[F]` Schleich-Dock & Beutezug mit Live-Lärm-Balken!).
- **Signature-UI-Overhaul & Squad-Kommando (`UiThemeFactory.gd`, `deck_and_flight.gd`):**
  - Eigener FREEPORT-VECTOR-Avionik-Stil (asymmetrisch gefaste Ecken, taktische linke Neon-Leiste), Squad-Gruppen-Tabs `[ALLE | 1 | 2 | 3 | 4]`, 1-Klick-Schnellbefehle (`FOLGEN`, `BRÜCKE`, `SCHLEUSE`, `REP`), farbige HP-Balken, Skill-Chips & Live-Sektor-/Nebel-/Quest-Telemetrie.
- **100 % nahtlose Sternenkarten + Nebel + Random Events + Positional Audio & Unterwasser-LFO:**
  - `StarMapOverlay.gd` nutzt jetzt einen 100 % blickdichten Deep-Space-Sternenhimmel mit weicher Zoom-Transition, echten Mini-Planeten & Nebel-Zonen (kein durchscheinendes Schiff mehr!).
  - `SectorEventDirector.gd` steuert mehrschichtige leuchtende Ionen-Nebel mit Lichtpools & Sporen sowie dynamische Sektor-Zufallsereignisse (Schmuggel-Cache, Daten-Sonde, Ionen-Sturm, Konvoi-Boje).
  - **Nebel-Unterwasser-LFO & Positional Audio:** Im Nebel moduliert ein sanfter 0,26-Hz-LFO den bestehenden Paula-LPF auf `ModMusic` (620–1140 Hz, glasklar ohne Dröhnen); neuer `ModSfxSpatial`-Bus mit 6× `AudioStreamPlayer2D` + zoom-/nebel-abhängigem Raumhall (`AudioEffectReverb`).
- **Verifiziert:** 56/56 `pytest` grün, Godot-4.7-Headless-Import & Boot fehlerfrei über alle Szenen, frische QA-Galerie + kompakte `.zip`/`.tar.gz`-Release-Archive mit SHA-256-Checksummen.

---

## 8. Meilenstein v0.1.2 — Physisches Entern & Beamen, Crew-Posten & Skurrile Spezies, Sektor-Stile, NPC-Funk, Story-Codex & Playtest-Polish (2026-12-28)

**Auslöser & Ziel:** Direktes Playtest-Feedback aus `v0.1.0` plus großes Kreativ- & Content-Update (inspiriert via `/firecrawl`-Design-Research zu FTL/Ostranauts/Heat Signature/Escape Velocity Nova).

- **Echtes Exklusives Vollbild (`GameState.gd`, `deck_and_flight.gd`, `char_gen.gd`):**
  - Neuer `display_mode` (`windowed` / `borderless` / `exclusive_fullscreen` via `WINDOW_MODE_EXCLUSIVE_FULLSCREEN` — blendet die Windows-Taskleiste komplett aus!), jederzeit per **`F11`** oder **`Alt+Enter`**, sowie im `[F1]`-Menü und CharGen-Header umschaltbar & in `user://freeport_settings.json` persistiert.
- **Abgestufter System-Zoom, Rechtsklick-Autopilot & Belebte Systeme (`StarMapOverlay.gd`, `deck_and_flight.gd`, `star_systems.json`):**
  - Kein abrupter Sprung mehr direkt vom Flug in die Galaxie: Flug-Zoom reicht bis `0.13×` mit 3-Tick-Wechsel-Gate in die Sonnensystem-Karte; in der Sonnensystem-Karte stufenloser Zoom (`2.0× ↔ 0.58×`) + 3-Tick-Gate in die Galaxie-Karte.
  - **Rechtsklick irgendwo in der Sonnensystem-Karte** setzt sofort den Sektor-Autopilot (und dockt automatisch ab!).
  - Alle 4 Sternensysteme erweitert & mit fahrenden NPC-Konvois, Erz-Schürfern, Tüftler-Shuttles und Kobal-Kaperern bevölkert.
- **Reparierte Mimik & Lip-Sync-Sprachanimation (`PortraitRenderer.gd` v4):**
  - Pixelgenaue, asymmetrische Augen-, Brauen- & Mund-Anker für alle 11 Portraits, Live-Hautton-Sampling (`_sample_local_skin`), weich gefiederte 3-Schicht-Maskierung (keine harten Kästen mehr!), gekrümmte 5-Visem-Anime-Münder & Stimm-Beeps.
- **Ruhiger Musik-Director (`AudioManager.gd`):**
  - 26-Sekunden-Hold-Hysterese (`MIN_MOOD_HOLD_MSEC = 26000`) + `danger`-Deadband (`>= 0.82` / `<= 0.42`) und weiche 1,9-s-Crossfades: Nebel steuern nur noch den sanften Unterwasser-LFO und lösen keine hektischen Track-Wechsel mehr aus!
- **Physisch begehbare Schleusenbrücke, Schweißen, Notstrom & Taktisches Beamen (`BoardedVesselEntity.gd`, `data/boarding_layouts.json`, `ShipEntity.gd`):**
  - Physische Luftschleusen-Kopplung über eine beleuchtete Winkel-Schleusenbrücke direkt neben das Spielerschiff (beide offenen Decks ohne Holo-Sweep-Schnitt gleichzeitig sichtbar!).
  - Crew läuft physisch rüber, schneidet **eingestürzte Schotts** mit Funkenflug-**Schweißbrenner** auf (Vrix-Mini-Tüftler +65 % Tempo!), legt **Notstrom-Kabel** auf tote Wrack-Verteiler (live pulsierendes Cyan-Kabel + Deck-Beleuchtung springt an!), sabotiert **Schildgeneratoren**, überwältigt Bord-Wachen, räumt Tresore/Fracht und befreit eingeschlossene Überlebende.
  - **Taktisches Beamen (`mod_transporter_pad`):** Bei deaktivierten Ziel-Schilden (`0%`) kann jeder begehbare Raum im fremden Schiff direkt als Teleporter-Ziel angeklickt werden (`⚡ BEAMEN` / `↩ RÜCK-BEAM`).
- **3 neue einzigartige Sektor-Stationen, 2 neue Spielerschiffe, 3 neue NPC-Schiffe, Sektor-Licht & Bump-Mapping (`render_v020_expansion.py`, `generate_damage_decals.py`):**
  - **Jede Station mit eigenem Architektur-Stil + 3D-Normal-Map:** `station_argus_foundry` (Valkyr-Gürtel Hexagonal-Erzschmelze), `station_nyx_spire` (Nyx-Nebel Obsidian-Neon-Schwarzmarkt-Spire), `station_aegis_citadel` (Solis-Zentrum 8-zackige Elfenbein-Gold-Zitadelle) — jedes System mit eigenem `sector_theme` (Sonnenfarbe, Winkel, Hintergrundtönung, Sternpalette).
  - **2 neue spielbare Schiffe (+ Normal Maps):** `sv_vanguard_gunship` (**SV Korsar-Mk.II**, Enter-Korvette mit eingebautem Teleporter) & `mv_leviathan_hauler` (**MV Mastodon-8**, modularer Container-Riese).
  - **3 neue NPC-Schiffe + Normal Maps für alle NPC-Schiffe** (`npc_customs_cutter`, `npc_mining_rig`, `npc_kobal_raider`) sowie **Bump-Mapped Schadens-Decals** (`assets/sprites/damage/*{,_normal}.png`) für Hülle & Innenraum.
- **FTL-Crew-Posten, Autonomes Crew-Chaos & 3 skurrile Alien-Spezies (`CrewUnit.gd`, `species.json`, `tools/build_quirky_portraits.py`):**
  - Klickbare Stations-Zuweisung (`FREI` / `BRÜCKE` +18 % Speed / `REAKTOR` +22 % Schub / `SENSOR` +30 % Reichweite / `SCHLEUSE`) mit Deck-Status-Ringen & Live-Anzeige im linken Squad-Panel.
  - Autonomes Crew-Leben (Kaffee-Pause, Werkbank-Bastelei, kleine Pannen/Funkenflug, eigene Spezies-Sprüche) + **3 neue Nano-Banana-Portraits & unterschiedlich skalierte Deck-Wusel:** `vrix_tinkerer` (winziger 0,68×-Mini-Tüftler), `goliath_bulwark` (riesiger 1,34×-Schwerlaster) & `solari_optic` (Drei-Augen-Holo-Navigator).
- **Interaktiver NPC-Schiffs-Funk, 5-Kapitel-Story & Lore-Codex (`CommsHailOverlay.gd`, `CodexStoryOverlay.gd`, `data/npc_encounters.json`, `data/story_lore.json`):**
  - Jedes NPC-Schiff im Sektor anklickbar (oder `[F]`): **„Hallo“** (Sektor-Infos/Lore), **„Handeln“**, **„DAS IST EIN ÜBERFALL!“** (Einschüchterung / Frachtabwurf), **„Hilfe anbieten“** (Ruf/Credits/Rekruten) oder direkt **physische Schleusenbrücke koppeln / Beamen**!
  - 5-Kapitel-Hauptstory (**„Das Kestrel-Vektor-Protokoll“**), 9 freischaltbare Lore-Einträge & 3 Fraktions-Ruf-Balken jederzeit unter **`[L]`**.
- **Verifiziert:** **60/60 `pytest`** grün (`tests/test_v012_expansion.py` + Schema-/IP-Hygiene-/Audio-Guards), Godot-4.7-Headless-Import & Boot mit **20 Katalogen / 0 Warnungen**, 9 saubere HD-Screenshots visuell geprüft.


