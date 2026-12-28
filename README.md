# FREEPORT VECTOR

**Genre:** 2D/2.5D Retro-Sci-Fi Smuggling Sim, Wusel-Crew-Management & Space-GTA  
**Look & Feel:** Low-End Tactical Cyberpunk × 90er-Sci-Fi-Anime (*Cowboy Bebop* / *Ghost in the Shell* / *Cyberpunk 2077* UI-DNA) – „Form Follows Function“ für hohen Wuselfaktor  
**Engine:** Godot Engine 4.7.2 (GDScript, native 1080p–4K via `canvas_items` + 3-Stufen Semantic Zoom & Nearest-Neighbor-Sprites)  
**Asset-Pipeline:** Nano Banana (Portraits, Planeten, Texturen, Mockups) + Blender 5.3.1 (Offizielles Blender Lab MCP v1.0.3 + CLI → `.glb`)

---

## Projektstruktur

```text
FREEPORT VECTOR/
├── docs/
│   ├── gdd/                        # Aktive Design-Dokumente (Haupt-GDD, Addendum, Char-Gen & Cyberware)
│   ├── research_wiki/              # Große Research-Datenbank (Formeln, Balancing, Anti-Patterns, Quellen)
│   ├── architecture/               # Art-/Zoom-/Asset-Pipeline & QA-/Selbst-Testing-Konzept
│   ├── references/
│   │   ├── style_anchors/          # Ursprüngliche 16-Bit-/90er-Anime-Stilanker
│   │   ├── vision_mockups/         # Neue Form-Follows-Function & Char-Gen Visions-Mockups (Nano Banana)
│   │   ├── archive_drafts/         # Ältere Entwürfe vor Stilwechsel (Mechanik-Referenz)
│   │   └── palette/                # Master-Palette (32 Farben: JSON, GPL, Swatch PNG)
│   └── archive/                    # Frühere Dokument-Entwürfe (vollständig erhalten)
├── godot_project/                  # Godot 4.7.2 Projekt (datengetrieben & modbar)
│   ├── autoload/                   # Zentrale Singletons (ab M1: EventBus, DataRegistry, GameState, QaCapture)
│   ├── data/                       # JSON-Kataloge (ships, items, bots, passengers, factions, ...)
│   ├── scenes/                     # 2D-Schiff, Sektorflug, UI-Panels, 3D-Cinematics
│   ├── scripts/                    # GDScript-Logik
│   └── assets/                     # Paletten, Sprites, Trim-Sheets, UI, Portraits, 3D-Exports
├── blender_assets/                 # Low-Poly-3D-Quellen, Generator-Skripte & .glb-Exports
├── tools/                          # Pipeline- & QA-Skripte (Palette, Smoke-Tests, Computer-Use-Driver)
├── qa/
│   └── screenshots/                # Ingame- & Window-Capture-Screenshots (gitignored)
├── PROJECT_STATUS.md               # Aktueller Stand, Toolchain-Verifikation & Meilenstein-Plan
└── README.md
```

---

## Wichtige Dokumente

* **Haupt-GDD:** [docs/gdd/freeport_vector_gdd.md](docs/gdd/freeport_vector_gdd.md)
* **Addendum (16-Bit & Erweiterte Mechaniken):** [docs/gdd/freeport_vector_addendum_16bit_mechanics.md](docs/gdd/freeport_vector_addendum_16bit_mechanics.md)
* **Charakter-Generator, Morphologie & Cyberware:** [docs/gdd/character_and_cyberware_spec.md](docs/gdd/character_and_cyberware_spec.md)
* **Research-Wiki & Balancing-Datenbank:** [docs/research_wiki/INDEX.md](docs/research_wiki/INDEX.md)
* **Art Direction & Mockup Decision Log:** [docs/references/ART_DECISION_LOG.md](docs/references/ART_DECISION_LOG.md)
* **Referenzen, Stilanker & Visions-Mockups:** [docs/references/README.md](docs/references/README.md)
* **Art-, Zoom- & Asset-Pipeline (Rev. 2):** [docs/architecture/art_and_asset_pipeline.md](docs/architecture/art_and_asset_pipeline.md)
* **Automatisches Selbst-Testing (QA):** [docs/architecture/qa_and_self_testing.md](docs/architecture/qa_and_self_testing.md)
* **Übergabe-Dokument (Kontext-Handoff für neue Chats/Agenten):** [HANDOFF.md](HANDOFF.md)
* **Projektstatus & Roadmap:** [PROJECT_STATUS.md](PROJECT_STATUS.md)

---

## Release v0.1.2 (aktuell — Physisches Entern & Beamen, Crew-Posten, Sektor-Stile, NPC-Funk, Story-Codex & Echtes Vollbild)

Fertige Builds: **[GitHub Release v0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.1.2)** · älter: [v0.1.0](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.1.0) · [v0.0.1.3](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.3) · [v0.0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2)

- **Windows (x86_64):** `FREEPORT_VECTOR_v0.1.2_windows_x86_64.zip` (kompakt gezippt + `.sha256` & `SHA256SUMS.txt` — entpacken und starten, nichts zu installieren).
- **Linux (x86_64):** `FREEPORT_VECTOR_v0.1.2_linux_x86_64.tar.gz` (+ `.sha256` — Vulkan-fähige GPU-Treiber nötig; unter NixOS `hardware.graphics` + `nix-ld` aktivieren).

**Highlights in v0.1.2:**
- **Echtes Exklusives Vollbild (`F11` / `Alt+Enter`):** Blendet die Windows-Taskleiste komplett aus; auch im `[F1]`-Menü und CharGen umschaltbar.
- **Abgestufter System-Zoom + Rechtsklick-Autopilot:** Sanfte Zoom-Stufen vom Deck → weitem Sektorflug (`0.13×`) → **Sonnensystem-Karte** (stufenlos zoombar, **Rechtsklick irgendwo setzt direkt Autopilot!**) → **Galaxie-Karte**; alle 4 Sternensysteme erweitert & mit fahrendem NPC-Verkehr belebt.
- **Physisch begehbare Schleusenbrücke & Taktisches Beamen:** Kopple fremde Schiffe & Wracks direkt per beleuchteter Schleusenbrücke an dein offenes Deck, schick Crew physisch rüber, schweiße eingestürzte Schotts mit Funkenflug auf, übertrage Notstrom-Kabel, sabotiere Schildgeneratoren & beame deine Crew bei `0%` Schilden punktgenau in jeden Raum (`⚡ BEAMEN`).
- **Einzigartige Raumstationen, neue Schiffe, Sektor-Licht & Bump-Mapping:** 3 neue Blender-5.3-Stationen (`ARGUS-9` Erzschmelze, `NACHTWACHE` Obsidian-Neon-Spire, `AEGIS-STERN` Elfenbein-Gold-Zitadelle) mit eigenem System-Licht, 2 neue spielbare Schiffe (**SV Korsar-Mk.II**, **MV Mastodon-8**), 3 neue NPC-Schiffe, 3D-Normal-Maps für alle NPC-Schiffe & Bump-Mapped Schadens-Decals.
- **FTL-Crew-Posten, Autonomes Crew-Chaos & 3 skurrile Alien-Spezies:** Klickbare Stations-Posten (`BRÜCKE`, `REAKTOR`, `SENSOR`, `SCHLEUSE`) mit Live-Boni, autonomes Eigenleben/kleine Pannen an Bord & 3 neue Nano-Banana-Spezies mit eigenen Deck-Größen (**Vrix-Mini-Tüftler** `0.68×`, **Koloss-Schwerlaster** `1.34×`, **Solari-Holo-Navigator**).
- **Interaktiver NPC-Funk, 5-Kapitel-Story & Lore-Codex (`[L]`):** Klicke NPC-Schiffe im Flug an (*„Hallo“*, *„Handeln“*, *„DAS IST EIN ÜBERFALL!“*, *„Hilfe“* oder physisch entern), verfolge *„Das Kestrel-Vektor-Protokoll“*, sammle Fraktions-Ruf & Lore-Einträge.
- **Reparierte Mimik/Lip-Sync & ruhiger Musik-Director:** Pixelgenaue Gesichts-Anker + 5-Visem-Lip-Sync ohne harte Kanten; 26-Sekunden-Musik-Hysterese verhindert hektische Track-Wechsel im Nebel.

### Galerie v0.1.2

![Physische Schleusenbrücke & Beamen](docs/screenshots/v012_01_boarding_bridge.png)
![Interaktiver NPC-Schiffs-Funk](docs/screenshots/v012_02_npc_hail.png)
![Story-Kampagne & Lore-Codex](docs/screenshots/v012_03_story_codex.png)
![Valkyr-Gürtel & ARGUS-9 Erzschmelze](docs/screenshots/v012_04_valkyr_foundry.png)
![Nyx-Nebel & NACHTWACHE Spire](docs/screenshots/v012_05_nyx_spire.png)
![Belebte Sonnensystem-Karte mit RMB-Autopilot](docs/screenshots/v012_06_starmap_lively.png)

---

## Release v0.1.0 (Großes Schiffs-, Scale-, Interior-, Sternenkarten-, Boarding- & Audio-Overhaul)

Fertige Builds: **[GitHub Release v0.1.0](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.1.0)** · älter: [v0.0.1.3](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.3) · [v0.0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2)

- **Windows (x86_64):** `FREEPORT_VECTOR_v0.1.0_windows_x86_64.zip` (kompakt gezippt + `.sha256` & `SHA256SUMS.txt` — entpacken und starten, nichts zu installieren).
- **Linux (x86_64):** `FREEPORT_VECTOR_v0.1.0_linux_x86_64.tar.gz` (+ `.sha256` — Vulkan-fähige GPU-Treiber nötig; unter NixOS `hardware.graphics` + `nix-ld` aktivieren).

**Highlights in v0.1.0:**
- **4 neue Blender-5.3-Raumschiffe + monumentaler Sektor-Scale:** Kompaktes Startschiff **SS Zaunkönig-1**, Aufklärer **SC Dart-9**, ikonischer asymmetrischer Frachter **MV Kestrel-7** und Schwerfrachter **FV Albatros-Mk.IV**; alte Schiffsmodelle fliegen als NPC-Frachter & SOS-Wracks weiter. Riesige 3D-normal-mapped Raumstationen (`Kestrel-Hub` 2200 px, `Fortuna Rex` 2600 px, `Wrack Drift-04` 1380 px) & 4 Planeten (bis 4200 px).
- **3D-Interior-Props & klare Decks:** Alle 23 Innenraum-Möbel, Konsolen, Frachtkisten & Module neu in Blender 5.3 gerendert, ruhige matte Stahl-Decks & ausgewogene Innenraum-Beleuchtung.
- **Charakter-Generator-Rebuild + Sprach-/Mimik-Animation:** 4 neue Clean-Neo-Anime-Portraits (`Typ A/B/C/D` inkl. massigem Magnaten) mit RGB-Farbmasken, eingeklapptem Pronomen-Menü sowie Live-Mimik, Blinzeln & 4-Visem-Lip-Sync für Dialoge & Bars.
- **6 wechselbare MOD-Sample-Triebwerke & End-Credits:** Triebwerke mit eigenen 16-Bit-MOD-Sample-Loops & `🔊`-Hörprobe im Dock; vollständige 37-Track-Credits spoilerfrei in eigene End-Credits verschoben.
- **Nahtlose Sternenkarte, Hyperraumsprünge & Planeten-Bars:** Stufenlos rauszoomen (oder `[M]`) von Deck → Flug → **Sonnensystem-Karte** → **Galaxie-Hyperraumkarte** (4 Sternensysteme mit Warp-Cutscene) + **Planeten-Landungen** mit atmosphärischer Cutscene, animierten Barkeepern, Gerüchten & systemübergreifenden Aufträgen.
- **Baubare Außen-/Tarn-Dockingports & Schleich-Enter:** Montiere sichtbare oder getarnte Außen-Dockingports, hefte dich an fremde Schiffe (sogar während laufender CPC-Zoll-Inspektionen!) und stiehl Fracht & Safe-Credits.
- **Signature-Avionik-UI, Nebel, Random Events & Positional Audio:** Überarbeitetes RTS-Squad-Kommando, leuchtende Ionen-Nebel mit **Unterwasser-LFO-Soundtrack-Filter**, 2D-Positional-Audio & zoom-/nebel-abhängigem Raumhall.

### Galerie v0.1.0

![CharGen v0.1.0](docs/screenshots/v010_01_chargen.png)
![Innenraum & 3D-Props](docs/screenshots/v010_02_interior_wren.png)
![Asymmetrische Kestrel-7](docs/screenshots/v010_03_interior_kestrel.png)
![Monumentale Station & Docking](docs/screenshots/v010_04_docking_hub.png)
![Nebel & Live-Zoll-Inspektion](docs/screenshots/v010_05_nebula_inspection.png)
![Schleich-Enter-Raubzug](docs/screenshots/v010_06_boarding_heist.png)
![Sonnensystem-Karte](docs/screenshots/v010_07_starmap_solar.png)
![Galaxie-Hyperraumkarte](docs/screenshots/v010_08_starmap_galaxy.png)
![Planeten-Bar Zur Rostigen Düse](docs/screenshots/v010_09_planet_bar.png)
![Triebwerke & Crew-Werft](docs/screenshots/v010_10_shipyard_engines.png)

---

## Release v0.0.1.2 (spielbar)

Fertige Builds: **[GitHub Release v0.0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2)** · älter: [v0.0.1](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1)

- **Windows:** `FREEPORT_VECTOR_v0.0.1.2_windows_x86_64.exe` — einfach doppelklicken (114 MB, nichts zu installieren).
- **Linux (x86_64):** `FREEPORT_VECTOR_v0.0.1.2_linux_x86_64.tar.gz` — Vulkan-fähige GPU-Treiber nötig; unter NixOS `hardware.graphics` + `nix-ld` aktivieren (Details im `README_RELEASE` der Release-Assets).

v0.0.1.2 ist das **Reparatur-Release** nach dem defekten lokalen v0.0.2-Aufbau (Details in [AGENTS.md](AGENTS.md)): es bringt das **Tretboot-Intro** („TRETBOOT PRÄSENTIERT“ → Title-Fly-in → **Musik-Credits** der 37 FREEPORT-FM-Tracks, per Taste/Klick skipbar), ein **eigenes Boot-Splash** (Godot-Engine-Credit darin & in den Credits) und Audio-Fixes. Alle **37 FREEPORT-FM-Musiktracks** sind mitgeliefert (11 eigene Originalkompositionen + 26 autorisierte, intern umbenannte Amiga-/Demoszene-Titel) — das Spiel ist autark, keine externen Mods oder Zusatzdateien nötig. Der Oldfield-style C64-Opener läuft als Start-/Menümusik; Einiges sind Platzhalter, die Stimmung & Stil vorgeben (Danksagung an die Demoszene — Details im Release-README).

---

## Release v0.0.1.3 (aktuell — inkl. Sound-Fix)

Fertige Builds: **[GitHub Release v0.0.1.3](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.3)** · älter: [v0.0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2)

- **Windows:** `FREEPORT_VECTOR_v0.0.1.3_windows_x86_64.exe` — einfach doppelklicken (114 MB, nichts zu installieren).
- **Linux (x86_64):** `FREEPORT_VECTOR_v0.0.1.3_linux_x86_64.tar.gz` — Vulkan-fähige GPU-Treiber nötig; unter NixOS `hardware.graphics` + `nix-ld` aktivieren (Details im `README_RELEASE` der Release-Assets).

**Sound-Fix (nachgezogen, v0.0.1.4 zurückgezogen):** Der Playtest reportete übersteuert/kaputten Sound. Ursachen & Fixes: alle Sample-WAVs jetzt **16-bit signed** (Godot dekodiert 8-bit als unsigned → Krach/DC-Versatz), **Master-Limiter** als Clipping-Schutznetz, MOD-Harvest mit **Hint-Gate** (keine Vokal-Samples mehr in Rausch-Slots), Motor-Drone rein prozedural (kein pulsierendes Loop-Sample), Musik-Bus zurück auf die bewährte v0.0.1.2-Kette. Guards in `tests/test_audio_quality_guards.py`.

**GFX-Feinschliff (Playtest-Screenshot):** Der CRT-Look (Scanlines STRK, Vignette, Chroma sanft, Krümmung subtil) ist jetzt **Default-Start — inkl. 2x-Downscale**; die Dither-Presets (AMIGA 500 / PIXEL 90S) überarbeitet (weniger Dither/Raster, sauberere Quantisierung). **Einstellungen werden persistent gespeichert** (`user://freeport_settings.json`) — Steuerung & Retro-FX überleben den Neustart; QA-Flags überschreiben sie nicht.

- **Pitchbare Instrument-Samples aus dem eigenen Soundtrack** (Gitarre aus dem Machine-Head-Track, Bass aus „bass madness“, Synth-Lead) mit dynamischen Event-Stings.
- **Dynamisierter Sound-Engine:** Triebwerk-Stack mit Spool-up & Stereo-Scheren-Pan, Innenraum-Wummen, Strategic-View-Fern-Hall, Radio-Ident-Jingles.
- **Grafik-Einstellungen mit 80er/90er-Retro-FX:** F1 → „GRAFİK & RETRO-FX“ — Downscale, Scanlines, Dithering, CRT-Krümmung; 4 Presets (CLEAN / AMIGA 500 / CRT 80S / PIXEL 90S).
- **Kein Boot-Splash mehr:** direkter Start ins Tretboot-Intro.

v0.0.1.3 ist die **Playtest-Welle**: das Spiel **erntet pitchbare Instrument-Samples aus seinem eigenen Soundtrack** (Gitarre aus dem Machine-Head-Track, Bass aus „bass madness“, Synth-Lead) und spielt damit dynamische Event-Stings; der Sound-Engine wurde dynamisiert (Triebwerk-Stack mit Spool-up & Stereo-Scheren-Pan, Innenraum-Wummen, Strategic-View-Fern-Hall, Radio-Ident-Jingles). Neu sind außerdem **Grafik-Einstellungen mit 80er/90er-Retro-FX** (F1 → „GRAFİK & RETRO-FX“: Downscale, Scanlines, Dithering, CRT-Krümmung — 4 Presets) und **kein Boot-Splash mehr** (direkter Start ins Intro). Details: [Release-Notes](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.3).

---

## Screenshots

**Retro-FX (v0.0.1.3)** — der gleiche Spiel-Moment in vier Looks: CLEAN (unten im v0.0.1.2-Satz), CRT, PIXEL 90S & das Einstell-Modal:
![CRT-Welt](docs/screenshots/v0013_04_world_crt.png)
![Pixel-90s-Welt](docs/screenshots/v0013_05_world_pixel90s.png)
![Amiga-Intro](docs/screenshots/v0013_01_intro_amiga.png)
![GFX-Modal](docs/screenshots/v0013_06_gfx_modal.png)

**Intro-Sequence** — „TRETBOOT PRÄSENTIERT“ & der FREEPORT-VECTOR-Title (v0.0.1.2):
![Intro](docs/screenshots/02_intro_title.png)

**Musik-Credits** — alle 37 FREEPORT-FM-Tracks, aus den MOD-Headern extrahiert:
![Credits](docs/screenshots/03_intro_credits.png)

**Charakter-Generator** — Spezies, Morphologie, Skills & Cyberware:
![CharGen](docs/screenshots/04_chargen.png)

**Innenraum angedockt** — Wusel-Crew, Konsolen & Schiffsverwaltung:
![Innenraum](docs/screenshots/05_interior_hub.png)

**Sektor-Flug** — Patrouillen, Sensoren & FREEPORT-FM-Radio:
![Sektorflug](docs/screenshots/08_sector_flight.png)

**Manuelles Andocken** — BRG/VCRS/VREL-Telemetrie & Fangkorridor:
![Andocken](docs/screenshots/09_docking_hud.png)

**Warnschüsse** — Laser illuminiert die normal-mapped Hülle:
![Kampf](docs/screenshots/12_warning_shots.png)

**Zoll-Inspektion** — Sichtkegel, Verdacht & Taktik-Panels:
![Inspektion](docs/screenshots/13_inspection.png)

Der komplette Satz (14 Aufnahmen) liegt in [`docs/screenshots/`](docs/screenshots/) und als Asset-Sammlung im [Release](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2).

---

## Schnellstart & Smoke-Checks (Lokal)

```powershell
# 1. Gesamten Toolchain-Check (Godot Headless, Ingame-Screenshot, Blender CLI) ausführen:
powershell -ExecutionPolicy Bypass -File tools\run_smoke_test.ps1

# 2. Live Computer-Use-Test (Godot-Fenster starten, SPACE & F12 senden, Vorher/Nachher-Screenshots):
python tools\qa_window_driver.py --smoke-test

# 3. Master-Palette aus den 3 Stilankern neu generieren:
python tools\extract_palette.py
```

---

## Entwicklungsprinzipien

1. **Datengetrieben & modbar ab Tag 1:** Alle Spielinhalte liegen in JSON-Katalogen (`res://data/`) mit automatischem Override-Layer aus `user://mods/<mod_name>/data/`.
2. **Form Follows Function & 1080p–4K Semantic Zoom:** Native Schärfe von 1080p bis 4K (`canvas_items`, `expand`), klare Silhouetten, Sleep-When-Idle für maximalen Wuselfaktor und sensor-gebundene Sektor-Sichtbarkeit beim Herauszoomen.
3. **Strikt lokal versioniert:** Sauberer lokaler Git-Commit-Workflow ohne Online-Push.
4. **Inkrementell & visuell verifiziert:** Jeder Meilenstein ist eigenständig spielbar und wird über Ingame-Screenshots (`qa/screenshots/`) geprüft.
