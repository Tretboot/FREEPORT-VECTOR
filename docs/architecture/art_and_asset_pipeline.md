# Art-, Zoom- & Asset-Pipeline – FREEPORT VECTOR (Rev. 2 – Form Follows Function)

Dieses Dokument vereint unsere visuelle Leitlinie (**Low-End Tactical Cyberpunk × 90er-Sci-Fi-Anime**) mit einer **rechen- und code-sparenden Godot-4-Architektur** für maximalen **Wuselfaktor** und stufenloses **Strategic Zooming von 1080p bis 4K**.

> **Wichtiges Architektur-Update (Rev. 2):** Die ursprüngliche `640×360`-Pixel-Viewport-Festlegung aus Phase 0 wurde nach tiefer Analyse ([Research Wiki 05](../research_wiki/05_strategic_zoom_and_form_follows_function.md)) auf **native 1080p–4K-Auflösung (`canvas_items`) + 3-Stufen-Semantic-Zoom** umgestellt. Nur so bleibt das Spiel beim weiten Herauszoomen in den Sektor messerscharf und lesbar.

---

## 1. Auflösung, Skalierung & 3-Stufen Semantic Zoom (1080p bis 4K)

* **Godot-4-Basis-Konfiguration (Ziel für Meilenstein 1):**
  * `display/window/size/viewport_width = 1920`
  * `display/window/size/viewport_height = 1080`
  * `display/window/stretch/mode = "canvas_items"`
  * `display/window/stretch/aspect = "expand"` *(unterstützt 1080p, 1440p, Ultrawide & 4K nativ ohne schwarze Balken!)*
  * `rendering/textures/canvas_textures/default_texture_filter = 0` (**Nearest-Neighbor** für knackige 16×16/24×24-Schiffs-Sprites/Tiles, während UI-Rahmen, Sensor-Ringe, Vektoren & Fonts gestochen scharf in nativer Display-Auflösung rendern!).
* **3-Stufen Semantic Zoom (`Camera2D.zoom`):**
  1. **Nah (Innenraum / Wusel, `2.0×–4.5×`):** Volle `16×16`-Cutaway-Tiles, Bots, Kisten, Passagiere, Sprechblasen, `PointLight2D`-Konsolen.
  2. **Mittel (Schiff & Andocken, `0.65×–2.0×`):** Ganzes Schiff, Außen-Container, `CoM`-Vektor, RCS-Düsen, Zoll-Scanner-Kegel, angedockte Wracks/Kreuzer.
  3. **Weit (Taktischer Sektor / Strategic Zoom, `0.12×–0.65×`):** Innenraum fadet auf klare Außenhülle + taktisches Vektor-Symbol um; **Sensor-Ring, Patrouillen-Sichtkegel, Kurslinien und Radar-Fog-of-War** übernehmen – ersetzt eine klobige Minimap und spart massiv Render-Zeit!
* **Sensor-gebundene Sichtbarkeit beim Rauszoomen:**
  * Zoomen ist jederzeit frei, **aber** scharfe Kontakte, Transponder-IDs und Scan-Kegel erscheinen nur innerhalb von `ship.sensor_strength` (kleines Startschiff = kleiner scharfer Radius; Sensor-Upgrades & größere Schiffe erweitern die taktische Sicht massiv!). Außerhalb liegen nur rauschende Bernstein-Radar-Pings im Sektor-Nebel.

---

## 2. Stilrichtung: „Form Follows Function“ – Low-End Tactical Cyberpunk × 90er-Anime

Die bisherigen 16-Bit-Referenzen in `docs/references/style_anchors/` bleiben unsere **Atmosphäre- und Kompositions-Grundlage**; die neue Ausrichtung schärft sie gezielt für **Wuselfaktor, Lesbarkeit bei jedem Zoom und niedrige Asset-/GPU-Kosten**:

* **Ruhiger Industrie-Hintergrund, knallige Funktions-Akzente:**
  * Schiffs-Böden/Wände in gedämpftem Anthrazit-Stahl, Rost und Schiefer (`low visual noise`), damit 50+ wuselnde Bots, Kisten, Warn-Schotts und Scanner-Kegel sofort ins Auge springen.
  * **Cyberpunk-2077-inspirierte Low-End-UI-DNA:** Abgeschrägte 45°-Rahmen (`Chamfered Panels`), harte Kontraste in **Thermal-Bernstein (`#EAA832`)**, **Cyber-Cyan (`#46B3C9`)**, **Karmesin-Rot (`#D93B32`)** und **Terminal-Grün (`#4EA865`)** – rein prozedural über Godot `StyleBoxFlat`/`Polygon2D` + dezenten Scanline-Shader gerendert (**0 MB UI-Textur-Ballast, 100 % 4K-scharf!**).
* **Master-Palette (32 Kernfarben + Cyberpunk-Neon-Akzente):**
  * Basis weiterhin [freeport_master_palette.json](../../docs/references/palette/freeport_master_palette.json) (8 × 4-Ton-Ramps), erweitert um 2 optionale High-Contrast-Cyberpunk-Akzenttöne (`cyber_crimson #FF3B5C`, `neon_magenta #E040FB`) für Cyberware-Overclock und Untergrundclub *Keller 7*.

---

## 3. Rechen- & Code-sparende Wusel- & Asset-Pipeline

1. **Modulare 16×16-Trim-Sheets + Fraktions-Palette-Swap (`TileMapLayer`):**
   * Ein kompaktes Trim-Sheet deckt Böden, Wände, Schotts, Geheimwände, Doppelböden und Konsolen ab. Fraktionen (Zoll, Piraten, *Fortuna Rex*) nutzen dasselbe Sheet per Palette-Swap-Shader.
2. **Ultra-schlanke Agenten-Animationen (50–200+ Bots bei 60+ FPS):**
   * 2–4 Frames pro Bot/Passagier + prozeduraler `bob`-Walk-Offset und klare Funktions-Silhouetten (gelbe Gabel, blauer Schweißbogen, Schild-Icon, roter Pirat).
   * Kein `CharacterBody2D` für Fußgänger → reines geteiltes `AStarGrid2D` + Event-getriebene Pull-Job-Queue + Sleep-When-Idle (Details in [Research Wiki 03](../research_wiki/03_wuselfaktor_ai_performance.md)).
3. **Nano Banana (`image-generator`) gezielt für High-Impact-Art:**
   * 90er-Anime-Cyberpunk-**Portraits** (Captain-Generator, Fixer, Zöllner, *Marek Vance*), **Planeten- & Raum-Texturen**, Hub-Szenen (*Rostige Düse*, *Keller 7*, *Fortuna Rex*) und **Visions-Mockups** (`docs/references/vision_mockups/`).
4. **Blender 5.3.1 (Offizielles Blender Lab MCP v1.0.3 + CLI Batch):**
   * **Interaktiv über Blender Lab MCP (26 Tools):** Low-Poly-3D-Schiffe, Stationen, Container und kurze 3D-Anflug-/Abfang-Sequenzen (Meilenstein 6) – oder optional konsistente Top-Down-Render-Sprites.
   * **Batch-Export via CLI (`blender_assets/scripts/`):** Deterministischer `.glb`-Export nach `godot_project/assets/models_3d/`.
