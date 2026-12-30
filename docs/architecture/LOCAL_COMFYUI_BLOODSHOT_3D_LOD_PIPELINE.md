# Pipeline-Update: Lokale Asset-Toolchain, Bloodshot ↔ Godot 4.7.2 & Voll-3D-LOD-Schiffe (FREEPORT VECTOR)

Stand: 2026-12-30 · Verbindlicher Architektur- & Toolchain-Leitfaden (gespiegelt mit `G:\AgentHome\bloodshot\local-notes\LOCAL_ASSET_PIPELINE_COMFYUI_GODOT_BRIDGE.md` und `HANDOFF_NEXT_SESSION_2026-12-30.md`).

---

## Hardware-Rahmenbedingungen (Fixpunkte für alle Skripte & Wheels)
- **GPU:** NVIDIA GTX 1080 (8 GB VRAM, Pascal — **kein natives FP8** → immer **GGUF Q4_K_M / Q8_0** oder **FP16** nutzen).
- **CPU:** Intel Xeon X5670 (6C/12T, **kein AVX/AVX2**, nur bis SSE4.2) → keine AVX2-erzwingenden Python-Wheels; Bloodshot-Builds laufen über `BLOOD_CPU=generic` (oder lokal `x86-64-v2`).
- **RAM:** 24 GB DDR3 → bei CPU-Offloading knapp kalkulieren (Blender, Godot & Browser bei schweren ComfyUI-Runs schließen).
- **OS:** Windows 10 x64.

---

## 1. Architektur-Entscheidung: Bloodshot ↔ Godot 4.7.2 & Voll-3D-LOD-Schiffe
- **Klare Rollenteilung:** Bloodshot (`Tretboot/bloodshot`, Branch `dev`) ist ein deterministischer Offline-Filmrenderer (Code → ~5 MB Native Binary, Vulkan-`wgpu`-Path-Tracer), keine Echtzeit-Game-Engine mit Input-Loop. Aktives Gameplay bleibt in **Godot 4.7.2** (die längerfristige modulare Blood-Game-Engine/HOTAS-Spec liegt ergänzend in `G:\AgentHome\bloodshot\local-notes\FREEPORT_VECTOR_BLOOD_SPEC.md`).
- **Shared-Asset-Pipeline (Single Source of Truth):**
  - 3D-Hero-Assets (Schiffe, Stationen, Props, Kestrel-Station-Schlachtfeld-Wracks) inkl. prozedural gebackener 16-Bit-PBR-Texturen werden in **Blender 5.3.1** oder direkt in **Bloodshot** gebaut und via `--export-glb` (glTF 2.0, z. B. `regulus_pom_glass_cockpit.glb`, `wren_curved_canopy_toolbelt_tinkerer.glb`, `fv_regulus_1.glb` unter `G:\AgentHome\bloodshot\local-notes\renders\intro_optionB\`) in den gemeinsamen Asset-Pool für Godot + Bloodshot exportiert.
  - Godot 4.7.2 nutzt die `.glb`-Assets für Gameplay & In-Game-3D-Landecutscenes; Bloodshot nutzt exakt dieselbe Geometrie für Intros, Trailer und gerenderte Cutscenes (`--backend nvenc`).

### Zielbild: Voll-3D-Schiffe als EIN Modell (Innen- & Außenraum mit LOD-Culling)
Nach erfolgreichem Test der lokalen Textur-/PBR-Kette sollen alle Schiffe perspektivisch als **einheitliche Voll-3D-Modelle (Innenraum + Außenhülle = 1 kohärentes Modell)** aufgebaut werden — mit sauberem **Zoom-/Distanz-LOD-Culling**:
- **`LOD0` (Nah / Cutaway / Dock / Boarding):** Vollständiges 3D-Schiff mit aktivem Innenraum (Korridore, Konsolen, Frachtraum, Cockpit-Wanne, abnehmbarem/ausblendbarem Dach-Cutaway).
- **`LOD1` (Mittel / Andocken / Cutscenes):** Geschlossene Außenhülle + klares/getöntes Cockpitglas (nur Cockpit-Wanne + Pilot aktiv; restlicher Innenraum vollständig ausgeblendet).
- **`LOD2` (Sektor-Flug / Strategic Zoom):** Reine Low-Poly-Außenhülle **komplett ohne Innenraum-Geometrie** (opakes spiegelndes Cockpitglas, 1 kombinierter Material-Atlas) — hohe Performance auch bei Flotten & Raumschlachten!
- **Einheitliche `.glb`-Node-Hierarchie (Godot & Bloodshot):** `ShipRoot` → `Exterior_LOD0`, `Exterior_LOD1`, `Exterior_LOD2`, `Roof_Cutaway`, `Cockpit_Canopy`, `Interior_LOD0`.

---

## 2. Lokaler Nano-Banana-Ersatz (8 GB VRAM, ComfyUI)
Stack-Basis: **ComfyUI** mit `--lowvram` und dem **leejet-Fork von `ComfyUI-GGUF`** (nicht der alte city96-Fork). Zeitnah lokal zu testen für Texturen, PBR-Materialien, 3D-Work & 2D-Expressions!

| Einsatzbereich | Modell | Quant / Setup | Lizenz | Hinweise |
| :--- | :--- | :--- | :--- | :--- |
| **Primär: Planeten, Texturen, UI-Mockups, Edits & Multi-Ref** | **FLUX.2 [klein] 4B** | GGUF `Q4_K_M` (~2,6 GB) oder `Q8_0` (~4,3 GB), Text-Encoder im RAM | **Apache 2.0** | 4 Steps, schnellster & vielseitigster lokaler Nano-Banana-Ersatz. |
| **Schnelle Entwürfe, Decals & sauberer Text** | **Z-Image-Turbo (6B)** | GGUF (~6 GB VRAM), 8 Steps, CFG 1.0 | **Apache 2.0** | Sehr hohe Iterationsgeschwindigkeit für Schiff-Decals & Logos. |
| **90er-Sci-Fi-Anime-Portraits (Cowboy Bebop / GitS Look)** | **SDXL / Illustrious / NoobAI** | FP16 (~5,1 GB) nativ im VRAM | Offen / Community | Kein RAM-Offload nötig, volles ControlNet- & LoRA-Ökosystem (ideal für Nova-Cockpit-Expressions & 2D-Rig-Layer!). |
| **Optional: Natives RGBA-Alpha direkt aus dem VAE** | **Qwen-Image 2.1 (7B)** | GGUF `Q4_K_M` (~4,2 GB) + `qwen3vl_8b_w4a8`, `--lowvram` | **Non-Commercial (Qwen Research)** | Nur für interne Tests/Prototypen nutzen (Lizenz!). 2–4+ Min/Bild auf GTX 1080; Prompt nur aufs Objekt beschränken, keine Szene. |

### Explizit verworfen (nicht lokal einplanen)
- **Qwen-Image 3.5:** Nur Cloud (nicht Open Source; ~1 ct/Bild als optionaler externer Fallback für mehrstufige Edits, schwaches Deutsch).
- **LFM3-Omni-2B:** Multimodaler Input, aber **keine Bildausgabe** (nur Text/Audio — höchstens später für leichtgewichtige lokale NPC-Funk-Sprachausgabe relevant).
- **MiniCPM-o 5.5:** Benötigt ~12 GB VRAM → zu groß für GTX 1080.
- **Große Omni-Bildmodelle:** Benötigen 16–24+ GB VRAM → out of scope für aktuelle Hardware.

---

## 3. Alpha-Maps, PBR-Maps & Retro-Post-Processing
Keine großen Bild-KIs Normal-Maps raten lassen — stattdessen deterministische/spezialisierte Kette:
1. **Alpha-Freistellung (kommerziell frei):** **BiRefNet** oder **RMBG-2.0** als ComfyUI-Node direkt hinter FLUX.2 Klein / Illustrious.
2. **PBR-Maps aus 2D-Albedo (Normal, Roughness, Metalness, AO, Height, De-Lit Albedo):**
   - **Primär:** `ComfyUI-PBR-Material-Generator` (reine GPU-Shader-Mathematik, Echtzeit, kaum Zusatz-VRAM, inkl. GLB-Export) oder Standalone **Materialize**.
   - **Alternative (nur non-commercial):** Ubisoft CHORD Node in ComfyUI.
3. **16-Bit-/Pixel-Ausrichtung:** Für 1x-Sprites optional **GridLock** (CPU-only Grid-Downscaling) vor Nearest-Neighbor, gefolgt von Quantisierung auf die 32-Farben-Master-Palette (`docs/references/palette/` / `tools/extract_palette.py`).

---

## 4. Konkrete TODOs (nächster Arbeitsblock)
- [ ] Lokale Bild- & PBR-Modelle (`ComfyUI --lowvram` + leejet `ComfyUI-GGUF` + `FLUX.2 Klein 4B` + `Illustrious FP16` + `BiRefNet/RMBG-2.0` + `ComfyUI-PBR-Material-Generator`) auf GTX 1080 / Xeon X5670 einrichten & End-to-End für Schiffs-Texturen/3D-Work testen.
- [ ] Shared-Asset-Vertrag zwischen `Tretboot/bloodshot` (`--export-glb`) und `FREEPORT-VECTOR` (`blender_assets/` bzw. `godot_project/assets/models_3d/`) inkl. **Unified Full-3D LOD0/LOD1/LOD2 Node-Hierarchie** (`Interior_LOD0` ausgeblendet ab `LOD1`/`LOD2`) festzurren und ersten Prototyp (z. B. *FV Regulus-1* / *Wren*) in Godot 4.7.2 testen.
- [ ] ComfyUI-Setup-Check für Xeon (no AVX2) + GTX 1080 (Pascal, `--lowvram`, leejet `ComfyUI-GGUF`) als reproduzierbares Setup-Skript/Checkliste in `tools/` anlegen.
- [ ] 3 Referenz-Workflows (ComfyUI JSON) in `tools/comfy_workflows/` anlegen und einmal end-to-end testen:
  1. `planet_and_trim_pbr.json` (FLUX.2 Klein 4B GGUF → Shader-PBR-Maps für 3D-Schiffshüllen & Innenraum-Trim-Sheets)
  2. `sprite_rgba_cutout.json` (FLUX.2 Klein 4B / Z-Image-Turbo → BiRefNet Alpha → 32-Color-Palette-Check)
  3. `portrait_anime_90s.json` (Illustrious FP16 → RGB-Farbmasken-kompatibles Portrait & Nova-/Spezies-Cockpit-Expressions)
- [ ] Kestrel-Station-Schlachtfeld-Wracks aus dem Bloodshot-Intro per `--export-glb` mit dem In-Game-Schlachtfeld-Sprungpunkt in `FREEPORT-VECTOR` verknüpfen.

---

## 5. Übernommene Blood-Ecosystem-Workflows (aus `youtu.be/jtrrvh7QEBQ`)
Vollständige Übersicht inkl. aller Projekt-Links liegt unter `G:\AgentHome\bloodshot\local-notes\BLOOD_ECOSYSTEM_WORKFLOWS_TODO.md` — die wichtigsten TODOs für unsere Pipeline:
- [ ] **`BloodGrip`-Kamera-Rig-Pattern (`03:01`):** Wiederverwendbare Bloodshot-Kamera-Presets (`handheld`, `hull_mount`, `cockpit_rig`, `orbital_crane`) für schnelle Trailer- & Cutscene-Iteration ohne Szenen-Umbau.
- [ ] **Interaktives 3D-Shot-Scouting (`3D Car Studio`, `00:00`):** Echtzeit-Kamerawinkel-Preview vor langen Path-Tracing-Hero-Rendern etablieren.
- [ ] **Dynamisches Chunk-/Interior-Streaming (`Bloodboat`, `07:57`):** Direktes Vorbild für unser **Unified Full-3D `LOD0/LOD1/LOD2`-Culling** (Innenräume & Sektor-Details nur aktiv laden, wenn im Fokus/Zoom).
- [ ] **Wiederverwendbare Game-Trailer-Pipeline (`03:33`):** Bloodshot-Intro-Architektur + In-Game-Musik/SFX + `--export-glb`-Assets als reproduzierbare Steam-Trailer-Vorlage ausbauen.
- [ ] **Prozedurale Blood-Audio-Samples & UI-/Partikel-Bausteine (`BloodHeroUI` 69 Komponenten, `Black Hole` 250k Partikel, `Launch Video` Code-Drums):** Für lizenzfreie Eigen-Samples in `.mod` v2, dichte Schlachtfeld-Trümmer/Funken und spätere Studio-Tools bzw. modulare Blood-Engine-Module evaluieren.

---

## 6. Nächster Meilenstein: Physik-Frachtraum-Intro → Mission 1 (`CoM`-Balance) & Blood-Projekt-Migration
- **Intro-Physik-Shot (Bruchlandung / Re-Entry-Turbulenz):** Mit Bloodshots nativem Rigid-Body-Solver (`src/sim/`) einen Cut in den Frachtraum zeigen, in dem Kisten & Fracht beim harten Aufprall real durchgewürfelt werden.
- **Erste spielbare Mission (nahtlose Übergabe):** Spieler startet genau in diesem verwüsteten Frachtraum und muss die Fracht neu sortieren & sichern, damit **Schwerpunkt (`CoM`) & Schiffs-Balance** vor dem nächsten Start stimmen (sonst kippt/verzieht das Schiff und lose Fracht purzelt erneut).
- **Beginn der echten Blood-Projekt-Migration:** Auf Basis des Godot-4.7.2-Spielstands schrittweise ein **eigenes Blood-Projekt / modulare Blood-Engine-Basis** aufsetzen und die visuellen & technischen Errungenschaften aus dem Intro (**POM/AO-Schiffshüllen, `split_glass`-Cockpits, Unified Full-3D `LOD0/LOD1/LOD2` Innen-/Außenraum-Schiffe, 2D-in-3D-Crew-Sprites, 90er-Sci-Fi-Licht/Bloom, Gamepad/HOTAS, lokale ComfyUI-Texturen**) direkt als Echtzeit-Look & Gameplay-Fundament wiederverwenden.
- **Einheitlicher Fast-Path + Dynamischer Super-Zeitlupen-„Hero-Boost“:** Der schnelle Ingame-Renderpfad dient direkt als einheitliche Basis auch für Zwischensequenzen (konsistenter Artstil + schnelle Renderzeiten); nur für kurze, ikonische **Bullet-Time-/Chaos-Highlights** (große Raumschlacht, Druckwellen, Frachtraum-Trümmer) werden pro Shot dynamisch **> 2 Light-Bounces, volle Volumetrik & hohe `spp`** zugeschaltet.
- **Flüssigkeits-, Rauch- & Dampf-Simulation (`src/sim/fluid/`):** Zischendes Hangar-Kühlrohr + Bodennebel, der beim Triebwerksstart physikalisch per Downwash über den Hangarboden aufgewirbelt wird; dieselbe Fluid-Sim perspektivisch für Lecks/Kühlmittel-Pfützen im Frachtraum, Rauch und Dekompressions-Jets beim Hüllen-Durchschweißen.
