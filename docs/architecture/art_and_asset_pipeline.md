# 16-Bit Art- & Asset-Pipeline – FREEPORT VECTOR

Dieses Dokument definiert die verbindlichen technischen Standards, damit alle 2D-Sprites, Tilesets, UI-Panels, Portraits und 3D-Cinematic-Sequenzen aus einem Guss im **16-Bit-Pixel-Art × 90er-Sci-Fi-Anime-Look** (*Cowboy Bebop* / *Ghost in the Shell*) wirken – **ohne Mixel**.

---

## 1. Virtuelle Auflösung, Pixelraster & Integer-Skalierung

* **Virtuelle Basis-Auflösung:** **`640 × 360` px** (16:9).
  * Exakte Ganzzahl-Skalierung auf allen Standard-Displays: `720p` (`2×`), `1080p` (`3×`), `1440p` (`4×`), `4K/2160p` (`6×`).
  * Bietet bei `16×16`-Tiles exakt **`40 × 22,5` Tiles** – genug Übersicht für mittlere/große Schiffe (20–30 Bots + 20 Passagiere), angedockte Doppel-Schiff-Begegnungen (`anchor_02`) und gut lesbare deutsche 16-Bit-HUD-/Funk-Texte.
* **Godot-4-Rendering-Einstellungen (`godot_project/project.godot`):**
  * `display/window/stretch/mode = "viewport"` (Rendert konsequent in den nativen `640×360`-Pixelpuffer → **keine Mixel**, auch nicht bei Kamera-Bewegungen).
  * `display/window/stretch/aspect = "keep"` + `scale_mode = "integer"` (optional im Spielmenü umschaltbar auf `fractional` für Sonder-Auflösungen).
  * `rendering/textures/canvas_textures/default_texture_filter = 0` (**Nearest-Neighbor** global erzwungen).
  * `rendering/2d/snap/snap_2d_transforms_to_pixel = true` & `snap_2d_vertices_to_pixel = true`.
* **Einheitliches Pixel-Verhältnis (`1 Tile = 16×16 px = 1×1 m`):**
  * **Schiffs- & Stations-Tiles:** `16×16` px (Boden, Wände, Schotts, Geheimwände, Doppelböden, Konsolen, Rohre).
  * **Bots & Crew / Passagiere:** `16×16` px (Standard-Bots, Passagiere, Kisten, *Rost-Marder*) bis `16×24` / `24×24` px (große Figuren/Security-Bots mit klarem Fußpunkt auf dem 16er-Grid).
  * **Außen-Container (Mag-Clamps):** `32×16` px oder `48×16` px (exakte Vielfache von 16 px).
  * **90er-Anime-Portraits:** `48×48` px (kompaktes HUD-Corner-Portrait wie *Capt. Rook* in `anchor_01`) und `64×64` bis `96×96` px (WC2-Funk- & Bar-Dialoge wie `anchor_03`).
  * **Kein willkürliches Sprite-Scaling:** Sprites werden in Godot **immer** mit `scale = Vector2(1, 1)` dargestellt.

---

## 2. Feste Master-Palette (32 Farben / 8 Ramps)

* **Quelle:** Direkt verifiziert gegen die drei finalen Stilanker in `docs/references/style_anchors/`.
* **Dateien:**
  * `docs/references/palette/freeport_master_palette.json` (und Runtime-Kopie `godot_project/assets/palettes/freeport_master_palette.json`)
  * `docs/references/palette/freeport_master_palette.gpl` (Import für Aseprite/GIMP/Krita)
  * `docs/references/palette/freeport_master_palette_swatch.png`
* **8 semantische 4-Ton-Ramps (Schatten → Basis → Mittelton → Highlight):**
  1. `space_void`: Tiefraum, Pixel-Outlines (`#0B1018` bis `#2F4156`)
  2. `industrial_steel`: Hüllen, Schotts, vernietetes HUD-Metall (`#3A4652` bis `#B4C2CC`)
  3. `rust_cargo`: Roststreifen, Außen-Container, Kisten, Bar-Leder (`#3F2117` bis `#D18D49`)
  4. `olive_util`: Militär-Surplus-Oliv, Crew-Uniformen, Bar-Wände (`#262B22` bis `#969C76`)
  5. `crt_amber`: Bernstein-CRTs, Warnstreifen, warme Lampen (`#6E4212` bis `#F9DE7E`)
  6. `scanner_cyan`: Patrouillen-Scan-Kegel, Reaktor-Kern, Schweißfunken (`#113A4B` bis `#A8F0F8`)
  7. `alert_red`: Gesperrte Luftschleusen, Wanted-Sterne, Schmuggel-Siegel (`#4A1418` bis `#FF7F6B`)
  8. `terminal_green`: CRT-Terminals, `[OK]`-Status, Bio-Scanner (`#132920` bis `#9CE894`)
* **Keller-7-Erweiterung (ab Meilenstein 5):** Für den Untergrundclub (*Privateer 2 × Matrix × Farscape*) wird ein gezieltes 4-Farben-Neon-Accent-Addon (`acid_magenta` / `club_violet`) auf Basis der `PointLight2D`-Beleuchtung ergänzt, ohne die Kernpalette der Schiffe zu verwässern.

---

## 3. Trim-Sheets, Auto-Tiling & Modulare UI-Panels

### 3.1 Schiffs-Tileset als Trim-Sheet (`godot_project/assets/tilesets/`)
Statt jede Raumvariante einzeln zu malen, nutzt jedes Schiff ein modulares **16×16-Trim-Sheet** im `TileMapLayer`:
* **Layer 0 (`hull_exterior`):** Außenhüllen-Abschrägungen, Triebwerksdüsen, Mag-Clamp-Hardpoints.
* **Layer 1 (`floor_base`):** Metallgitter, Frachtraum-Markierungen (gelb-schwarze Warnstreifen), Passagierkabinen-Boden, Maschinenraum-Gitter, Doppelboden-Lukenkachel.
* **Layer 2 (`walls_and_bulkheads`):** 9-Slice/Bitmask-Wände, Schotts (offen/geschlossen/versiegelt), **Geheimwand** (identische Außentextur für Zöllner, subtile Kante/Overlay für Spieler).
* **Layer 3 (`props_and_consoles`):** Konsolen, Reaktor, Sitze, Ladestationen, Tierkäfig, Kisten.
* **Farbcodierung/Fraktionen via Palette-Swap-Shader:** Schiffe unterschiedlicher Fraktionen (Zoll, Piraten, Kurier, *Fortuna Rex*) teilen dasselbe Trim-Sheet und tauschen nur Akzent-Ramps per kleinem Godot-Shader.

### 3.2 Modulare Terminal- & Comic-Cut-In-UI-Panels (`NinePatchRect`)
Alle HUD-Leisten, Dialog-Fenster (`anchor_03`), WC2-Funkscreens und taktilen Konsolen-Detail-Panels (Keypad, Biometrie, Trägheitsdämpfer-Schalter) bestehen aus:
* **Wiederverwendbaren `NinePatchRect`-Rahmen** (vernieteter Industriestahl aus der `industrial_steel`-Ramp, Pixel-exakte 8×8- oder 12×12-Ecken).
* **CRT-Innenflächen** (`crt_green_bg` / `amber_dark`) mit optionalem, dezenten Scanline-Shader (auf nativer `640×360`-Basis oder Bildschirm-Scanlines ohne Text-Unschärfe).
* **Klare 8-px-Bitmap-Typografie:** Einheitliche Pixel-Font ohne Subpixel-Blur für alle HUD-, Dialog- und Terminal-Texte.

---

## 4. 2D-Asset- & 3D-Blender-Pipeline

### 4.1 2D-Konzepte, Portraits & Sprite-Vorlagen (Nano Banana → Quantizer → Godot)
1. **Platzhalter zuerst (Meilenstein 1–4):** Programmatisch in der 32-Farben-Master-Palette generierte `16×16`-Placeholder-Sprites/Tiles (via Python/Pillow in `tools/`), damit das Spiel ab Tag 1 visuell sauber und im echten 16-Bit-Raster lesbar ist.
2. **Finale Sprites & Portraits:** Generierung über Nano Banana (hier als eingebauter `image-generator`-Subagent verfügbar) mit den Prompts aus dem Addendum → Nachbearbeitung via Python-Script (`tools/`): Pixel-Grid-Downscale (`Nearest`), Quantisierung auf die 32-Farben-Master-Palette + Sprite-Sheet-Packing.

### 4.2 Low-Poly-3D-Cinematic-Pipeline (Blender 5.3.1 MCP & CLI → glTF/GLB → Godot 4 `SubViewport`)
* **Einsatzbereich (Meilenstein 6 & frühe 3D-Prototypen):** Kurze 5–8-Sekunden-Sequenzen (Hyperraum, Planeten-Anflug *Vespera-IV*, Tug-Schlepper, Side-by-Side-Abfang) sowie optional top-down gerenderte 3D-Schiffs-/Prop-Basis-Sprites.
* **Zwei ergänzende Blender-Workflows (beide verifiziert):**
  * **Offizielles Blender Lab MCP (v1.0.3):** Interaktives Modellieren, Beleuchten, Material-Setup und direkte Viewport-Prüfung bei geöffnetem Blender 5.3.1 (Auto-Start aktiv, 26 Tools).
  * **Deterministischer Blender-CLI-Batch-Workflow (`blender --background --python ...`):** Reproduzierbare Python-Skripte in `blender_assets/scripts/` erzeugen/aktualisieren `.blend`-Quellen (`blender_assets/scenes/`) und exportieren automatisch saubere `.glb`-Meshes nach `blender_assets/exports/` (und bei Freigabe nach `godot_project/assets/models_3d/`).
* **Nano Banana Synergie:** Nano Banana (`image-generator`) wird gezielt für 90er-Anime-Portraits, Planeten-/Hintergrund-Texturen, 16-Bit-Sprite-Vorlagen und optionale Visions-Mockups eingesetzt und anschließend auf unsere 32-Farben-Master-Palette normalisiert.
* **Nahtloser 16-Bit-3D-Look in Godot 4:** Der 3D-`SubViewport` rendert bewusst auf **`320×180` oder `640×360` ohne MSAA**, mit Nearest-Neighbor-Skalierung und optionalem Post-Process-Dithering/Palette-Shader auf die Master-Palette – so fügen sich 3D-Anflüge stilistisch nahtlos an die 2D-Pixel-Art an.
