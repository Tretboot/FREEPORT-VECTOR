# FREEPORT VECTOR

**Genre:** 2D/2.5D Retro-Sci-Fi Smuggling Sim, Wusel-Crew-Management & Space-GTA  
**Look & Feel:** Low-End Tactical Cyberpunk × 90er-Sci-Fi-Anime (*Cowboy Bebop* / *Ghost in the Shell* / *Cyberpunk 2077* UI-DNA) – „Form Follows Function“ für hohen Wuselfaktor  
**Engine:** Godot Engine 4.7.2 (GDScript, native 1080p–4K via `canvas_items` + 3-Stufen Semantic Zoom) · **Blood (`0.0.23`) / Bloodshot** (Offline-3D-Path-Tracing-Intros, Shared `.glb`-Hero-Assets & laufender Blood-Port-Prototyp)  
**Asset-Pipeline:** Lokale ComfyUI-Toolchain (`FLUX.2 Klein 4B` / `Illustrious FP16` / `BiRefNet` / `ComfyUI-PBR-Material-Generator`) + Blender 5.3.1 (Blender Lab MCP + CLI → `.glb`) + Bloodshot (`--export-glb`)

---

## 🎬 Bloodshot 3D Cinema Intro Showcase & Roadmap-Update (Dezember 2026)

Parallel zum spielbaren Godot-4.7.2-Release (**v0.1.2**) entsteht unser deterministisches, in **Blood (`0.0.23`)** programmiertes **46,4-Sekunden-3D-Path-Tracing-Intro** in unserem Fork **[`Tretboot/bloodshot`](https://github.com/Tretboot/bloodshot)** — komplett auf lokaler Hardware gerendert (Xeon X5670 pre-AVX + NVIDIA GTX 1080), inklusive wiederverwendbarer `--export-glb`-Raumschiffe für Godot & Blender:

- 🎥 **46,4-s Hero-MP4 + Storyboard + `.glb`-Schiffsmodelle herunterladen:** **[Bloodshot Fork Release `v0.1.2-win-legacy.1`](https://github.com/Tretboot/bloodshot/releases/tag/v0.1.2-win-legacy.1)**
- 🧠 **Neue Architektur- & Gameloop-Specs (nächste Ausbaustufe):**
  - **[Lokale ComfyUI-PBR-Toolchain, Bloodshot↔Godot-GLB-Brücke & Voll-3D-LOD-Schiffe](docs/architecture/LOCAL_COMFYUI_BLOODSHOT_3D_LOD_PIPELINE.md)** (`LOD0/LOD1/LOD2` Innenraum-Culling, einheitlicher Fast-Render-Path + dynamischer Super-Zeitlupen-Hero-Boost, `src/sim/fluid/`-Hangar-Dampf)
  - **[Neuer Kern-Gameloop „Cargo Barricade“ (GDD & Blood-Port)](docs/gdd/CARGO_TD_BLOOD_PROTOTYPE_SPEC.md)** (3-hoch-Merge-Stacking × `CoM`-Schiffsbalance × Indoor-Tower-Defense mit Plasma-Fass-Kettenreaktionen, freier Reaktor-Platzierung, mobiler Skill-Crew, Side-by-Side-Docking mit Hüllen-Durchschweißen & Dekompression sowie stufenlosem Universal-Zoom mit Beobachtungs-Lounge-Fenstern!)

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_hero_sheet.png" alt="FREEPORT VECTOR Bloodshot 6-Shot Hero Sheet" width="420"/><br/><sub><b>46,4 s Director's Cut</b> · 6-Shot Hero Sheet (Path Tracing auf GTX 1080)</sub></td>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_storyboard.png" alt="FREEPORT VECTOR 30-Frame Storyboard" width="420"/><br/><sub><b>6-Akt Storyboard</b> · 30 Beats von Blockade bis Re-Entry</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_cockpit_hud.png" alt="Regulus Cockpit HUD Face Projection" width="420"/><br/><sub><b>FV Regulus-1 Cockpit</b> · <code>split_glass</code>, HD-2D Nova &amp; Sci-Fi-HUD-Projektion</sub></td>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_cpc_fleet_pom.png" alt="CPC Blockade Fleet POM Armor" width="420"/><br/><sub><b>CPC-Blockadeflotte</b> · Tiefes POM/Normal/AO-Relief, Bloom-Laser &amp; Flak</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_wren_tinkerer.png" alt="Wren Curved Canopy & Waving Tinkerer" width="420"/><br/><sub><b>SS Zaunkönig-1 (Wren)</b> · Gerundetes Coaming, Leitungen &amp; winkender Tinkerer</sub></td>
    <td align="center"><img src="docs/screenshots/intro_bloodshot_reentry_nova.png" alt="Regulus Atmospheric Re-Entry Side Profile" width="420"/><br/><sub><b>Atmosphären-Eintritt</b> · Gerundeter Rücken-Spine, Plasma-Rim &amp; 90°-Seitenprofil</sub></td>
  </tr>
</table>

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
* **Art-, Zoom- & Asset-Pipeline (Rev. 2 + Rev. 3 Addendum):** [docs/architecture/art_and_asset_pipeline.md](docs/architecture/art_and_asset_pipeline.md)
* **Lokale ComfyUI-Toolchain, Bloodshot-GLB-Brücke & Voll-3D-LOD-Schiffe:** [docs/architecture/LOCAL_COMFYUI_BLOODSHOT_3D_LOD_PIPELINE.md](docs/architecture/LOCAL_COMFYUI_BLOODSHOT_3D_LOD_PIPELINE.md)
* **Neuer Gameloop „Cargo Barricade“ (Stacking × CoM × Tower Defense & Blood-Port):** [docs/gdd/CARGO_TD_BLOOD_PROTOTYPE_SPEC.md](docs/gdd/CARGO_TD_BLOOD_PROTOTYPE_SPEC.md)
* **Automatisches Selbst-Testing (QA):** [docs/architecture/qa_and_self_testing.md](docs/architecture/qa_and_self_testing.md)
* **Agenten-Erweiterungs-Guide (Quests, Galaxie, Module, 3D & Audio):** [docs/architecture/AGENT_EXTENSION_GUIDE.md](docs/architecture/AGENT_EXTENSION_GUIDE.md)
* **Piloten-Handbuch (4-Seiten A4 PDF):** [docs/FREEPORT_VECTOR_Handbuch_v0.1.2.pdf](docs/FREEPORT_VECTOR_Handbuch_v0.1.2.pdf)
* **Übergabe-Dokument (Kontext-Handoff für neue Chats/Agenten):** [HANDOFF.md](HANDOFF.md)
* **Projektstatus & Roadmap:** [PROJECT_STATUS.md](PROJECT_STATUS.md)

---

## Release v0.1.2 (aktuell — Prozedurale Galaxie, Raumkampf, 3D-Landung, Nebel-Stealth, Freizeit-Decks, Save/Load, MU/TH/UR-Handbuch & Physisches Entern)

Fertige Builds: **[GitHub Release v0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.1.2)** · älter: [v0.1.0](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.1.0) · [v0.0.1.3](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.3) · [v0.0.1.2](https://github.com/Tretboot/FREEPORT-VECTOR/releases/tag/v0.0.1.2)

- **Windows (x86_64):** `FREEPORT_VECTOR_v0.1.2_windows_x86_64.zip` (inkl. **4-Seiten-PDF-Handbuch** + `.sha256` & `SHA256SUMS.txt` — entpacken und starten, nichts zu installieren).
- **Linux (x86_64):** `FREEPORT_VECTOR_v0.1.2_linux_x86_64.tar.gz` (inkl. **4-Seiten-PDF-Handbuch** + `.sha256` — Vulkan-fähige GPU-Treiber nötig; unter NixOS `hardware.graphics` + `nix-ld` aktivieren).

**Highlights in v0.1.2:**
- **Prozedurale Seed-Galaxie & Geheimsektoren:** Jedes neue Spiel kann einen eigenen Galaxie-Seed erzeugen (Poisson-Disc + Prim-MST + Gabriel-Graph) inkl. 3 über Bar-Gerüchte freischaltbaren Geheimsektoren (z. B. das uralte Schlachtfeld *„DAS EISEN-GRAB“*).
- **Dynamische Crew-Geschichten & Save/Load (`[F5]` / `[F9]`):** Gerettete Wrack-Überlebende bringen versteckte Verwandten-Storylines mit (Wiedersehen + Geheimkoordinaten ODER Verrat → Raumkampf / Enter-Showdown!). Vollständiges Speichern & Laden über `[F5]`/`[F9]`, 3 Slots in `[F1]` und `▶ SPIEL FORTSETZEN` im CharGen.
- **Raumkampf, Polizei-vs.-Piraten & GTA-Nebel-Stealth:** Aktive Plasma-Bordgeschütze (`LEERTASTE` / `Shift+LMB`), Energieschild-Ripple-Shader, fliegende Trümmerteile + Bergungs-Kisten, dynamische Feuergefechts-Lichter, lebendige Polizei-vs.-Piraten-Verfolgungsjagden auf dem Radar sowie volumetrische FBM-Nebel, in denen du Verfolger mit ausgeschaltetem Transponder abschüttelst (`? SUCHE IM NEBEL...`).
- **Echte 3D-Blender-Star-Wars-Landecutscene & 11 neu komponierte Amiga-MODs:** Alle 6 Spielerschiffe fliegen als echte 3D-`.glb`-Modelle in einer 3-Shot-Kamera-Sequenz (Anflug → Low-Angle-Shake-Überflug mit Ben-Burtt-Doppler-Audio → Touchdown) inkl. Live-Lackierung, Schäden & externen Anbauten; alle 11 Original-MODs mit echten Amiga-Instrumenten neu komponiert.
- **Bunte Freizeit-Decks, Drag-&-Drop-Bau, Freeform-Lackierung & Transponder-Strobes:** 4 bunte 3D-Freizeit-Räume (**Retro-Arcade**, **Thermal-Badewanne**, **Chillout-Lounge**, **RGB Mini-Disco**) mit autonomer Crew-Nutzung, 4–8 farbcodierte Außen-Hardpoints, Drag-&-Drop-Bauen (`[B]`), Freeform-Lackierung, schlanker neuer Nova-Wusel-Sprite, Specular-Reflexionen, blinkende Backbord-/Steuerbord-Transponder-Strobes & Monitor-Ambientlicht.
- **Physisch begehbare Schleusenbrücke, verriegelbare Schotts & Progressions-Beamen:** Nahtlos per `WASD` durch die Luftschleuse laufen, Türen verriegeln (`[O]`), Schotts aufschweißen, Notstrom legen, nie mehr steckenbleiben (`🔓 ABKOPPELN [E]`), Teleporter als verdientes Upgrade (`4.200 Cr` / `SV Korsar-Mk.II`).
- **MU/TH/UR-6000-CRT-Handbuch (`[H]`) + PDF-Handbuch:** Grünes Retro-Terminal im Spiel mit animierten Vektor-Wireframe-Skizzen + druckbares 4-Seiten-A4-PDF-Handbuch direkt im Release-Archiv.
- **Vollbild, Sektor-Stile, Crew-Posten, NPC-Funk & Story-Codex:** Echtes Vollbild (`F11`/`Alt+Enter`), 3 einzigartige Stationen (`ARGUS-9`, `NACHTWACHE`, `AEGIS-STERN`), 6 Spielerschiffe, FTL-Crew-Posten + 3 skurrile Spezies (`Vrix`, `Koloss`, `Solari`), interaktiver NPC-Funk, 5-Kapitel-Story (`[L]`), reparierte Mimik/Lip-Sync & ruhiger Musik-Director.

### Galerie v0.1.2

![MU/TH/UR 6000 In-Game CRT-Handbuch](docs/screenshots/v012_muther_manual.png)
![3D-Blender Star-Wars-Landecutscene](docs/screenshots/v012_3d_landing.png)
![Volumetrischer Ionen-Nebel & Live-Zoll-Inspektion](docs/screenshots/v012_volumetric_nebula.png)
![Bunte 3D-Freizeit-Decks auf der MV Mastodon-8](docs/screenshots/v012_leisure_deck.png)
![Physische Schleusenbrücke, Tür-Lock & Abkoppeln](docs/screenshots/v012_physical_boarding.png)
![Prozedurale Seed-Galaxie & Geheimsektoren](docs/screenshots/v012_galaxy_map.png)
![Charakter-Generator: Neuer Nova-Sprite & Galaxie-Seed](docs/screenshots/v012_chargen_nova.png)
![Interaktiver NPC-Schiffs-Funk](docs/screenshots/v012_02_npc_hail.png)
![Valkyr-Gürtel & ARGUS-9 Erzschmelze](docs/screenshots/v012_04_valkyr_foundry.png)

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
