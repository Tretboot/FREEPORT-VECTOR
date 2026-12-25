# PROJECT STATUS & TODO – FREEPORT VECTOR

**Stand:** 2026-12-25  
**Aktuelle Phase:** Phase 0 – Projekt-Setup, Strukturierung & Pipeline-Check (**Abgeschlossen – wartet auf „Go“ für Meilenstein 1**)

---

## 1. Abgeschlossene Vorbereitung (Phase 0)

- [x] **Design-Dokumente & Referenzen einsortiert (nichts gelöscht):**
  - Aktive GDDs unter `docs/gdd/` (`freeport_vector_gdd.md`, `freeport_vector_addendum_16bit_mechanics.md`).
  - Älterer Addendum-Entwurf unter `docs/archive/` erhalten (inkl. älterer Sprite-Sheet- & WC2-CRT-Prompts).
  - 3 finale 16-Bit-/90er-Anime-Stilanker klar unter `docs/references/style_anchors/` einsortiert (`anchor_01`..`anchor_03`).
  - Älterer Illustrations-Entwurf (`draft_01_space_com_drift_jettison.jpeg`) separat unter `docs/references/archive_drafts/` als Mechanik-Referenz abgelegt.
  - Vollständiges Originalnamen-Mapping in `docs/references/README.md`.
- [x] **Lokales Git-Repository & Doku eingerichtet (strikt lokal, kein Remote/Push):**
  - `.gitignore` (Godot 4, Blender, Python, QA-Captures, OS) & `.gitattributes`.
  - Atomare Commits ab Schritt 1.
  - `README.md`, `PROJECT_STATUS.md`, `docs/architecture/art_and_asset_pipeline.md`, `docs/architecture/qa_and_self_testing.md`.
- [x] **16-Bit-Pipeline verankert:**
  - 32-Farben-Master-Palette (8 × 4-Ton-Ramps) aus den 3 Stilankern generiert (`docs/references/palette/` + `godot_project/assets/palettes/`).
  - Godot-Projekt auf striktes `640×360` Pixel-Viewport (`16×16` Tile-Grid, Nearest-Neighbor, Integer-Scaling, Pixel-Snapping) konfiguriert.

---

## 2. Toolchain-Verifikation (Live-Ergebnisse)

| Komponente | Status | Version / Pfad | Verifizierter Minimal-Check |
| :--- | :---: | :--- | :--- |
| **Git** | OK | `2.56.0.windows.2` (`C:\Program Files\Git\cmd\git.exe`) | Lokales Repo `main`, sauberer Commit-Verlauf, kein Remote. |
| **Godot 4.x** | OK | `4.7.2.stable.official` (`C:\Godot\godot.cmd`) | Headless-Boot, Vulkan 1.4.312 (GTX 1080), `640×360` Nearest-Neighbor, JSON-Paletten-Load. |
| **Ingame-Screenshot-Export** | OK | `godot_project/scripts/dev/toolchain_smoke.gd` | CLI (`--qa-screenshot=... --qa-quit`) & Hotkey (`F12`) schreiben `640×360` PNG nach `qa/screenshots/`. |
| **Computer Use & Window-Capture** | OK | `tools/qa_window_driver.py` (Python 3.15 + `pywin32` + `Pillow` + `SendInput`) | Live-Test: Godot-Fenster gezielt per Win32-Klasse `Engine` gefunden, `SPACE` & `F12` gesendet, Vorher-/Nachher-PNGs visuell geprüft. |
| **Blender CLI** | OK | `Blender 5.3.1` (`G:\Tools\Blender\blender.exe`) | Headless Python-Skript `check_blender_pipeline.py` exportiert `_smoke_crate.glb` (glTF 2.0 + Draco/MeshOpt) in `0,02 s` ohne Warnungen. |
| **Blender MCP** | OK | Offizielles **Blender Lab MCP** v1.0.3 (Extension `bl_ext.user_default.mcp` + Venv `~/.blender-mcp`) | End-to-End verifiziert: Auto-Start in Blender 5.3.1, 26 MCP-Tools geladen, Live-Roundtrip (`get_objects_summary`) erfolgreich. Altes Community-Addon (`MCP for Blender` v2.11) konfliktfrei deaktiviert (Datei erhalten). |
| **Python / Bild- & Test-Tools** | OK | `Python 3.15.2` (`Pillow 13.0`, `numpy 2.5.4`, `pywin32`, `pytest 9.2.0`) | Paletten-Extraktion, Swatch-Generator und Computer-Use-Driver laufen ohne Zusatz-Installs. |
| **Nano Banana (2D-Konzepte/Sprites)** | OK | Eingebauter `image-generator`-Subagent | Freigegeben für Portraits, Sprite-Sheets, Planeten, Texturen und gelegentliche Visions-Mockups. |
| **ImageMagick / FFmpeg / Aseprite** | Nicht im PATH | — | Nicht zwingend nötig (Pillow + NumPy decken Palette-Quantizing, Sprite-Packing und Trim-Sheets vollständig ab). |

---

## 3. Roadmap & Meilenstein-Status

- [x] **Phase 0:** Projektstruktur, Referenzen, Lokales Git, Palette, Toolchain- & QA-Smoke-Check
- [ ] **Meilenstein 1 (Nächster Schritt – wartet auf „Go“):** Daten-Kern (`DataRegistry` + Mod-Override + `EventBus` + `GameState` + `QaCapture`), `ShipGrid` (inkl. Geheimwand, Doppelboden, Außen-Hardpoints, Volumen-Metrik), Fracht-Drag-&-Drop, 4 autonome Wusel-Bots mit Job-Queue, Programm-Slots (inkl. `PROTOCOL`) & mindestens 2 witzige Fehlbesetzungs-Ereignisse + 16-Bit-Placeholder-Trim-Sheet & Pixel-Font
- [ ] **Meilenstein 2:** Zoll-Inspektion (`InspectorAI`, Volumen-Abgleich, Scan-Balken & Verdacht), Passagiere (Crowd-Cover, Abschnallen/Knöpfe drücken, Protokolldroiden, Undercover-Piraten), Köder-Fach, Chaos-Ablenkungen (Explosionskopf-Bot, Kleinstfeuer, *Rost-Marder*) & erste Amiga-/Comic-Detail-Panels (inkl. Trägheitsdämpfer-Schub-Trick)
- [ ] **Meilenstein 3:** 2D-Sektorflug (*Kestrel-Rand*, 4 Orte), Masse-/Schwerpunkt-Drift (`CoM`) + RCS/Nav-KI-Ausgleich, Außen-Container mit Scan-Schatten & Zero-Docking-Jettison, Transponder AN/AUS, Patrouillen-Sichtkegel, manuelles *Ports-of-Call*-Docking & Tug-Schlepper
- [ ] **Meilenstein 4:** WC2-Funk-Overlay mit transparenter Skillcheck-Aufschlüsselung, GTA-Fahndungsstufen 1–4 (inkl. Cold Running), Enterkampf durch die Luftschleuse, Schiffs-Kaperei & Frankenstein-Zusammenschweißen
- [ ] **Meilenstein 5:** Alle 4 Hubs spielbar (*Vespera-IV* Bar *Rostige Düse*, Schrott-Werft, Untergrundclub *Keller 7* mit dynamischem `PointLight2D`, *Kestrel-Hub*, *Die Drift* Wrack-Salvage, *M.S. Fortuna Rex*), 5-stufige Vertical-Slice-Mission & `docs/modding_guide.md`
- [ ] **Meilenstein 6:** 3D-`SubViewport`-Cinematics via Blender CLI (Hyperraum, *Vespera-IV*-Anflug, Tug, Side-by-Side-Abfang im retro-quantisierten 16-Bit-Look) + finaler Sprite-/Portrait-/CRT-Shader-Pass
