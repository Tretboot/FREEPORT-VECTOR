# Automatisches Selbst-Testing (Screenshots & Computer Use) – FREEPORT VECTOR

Damit jeder Meilenstein automatisiert, reproduzierbar und **visuell überprüfbar** getestet werden kann, kombinieren wir drei Ebenen:

---

## Ebene 1: Headless Logic & Daten-Tests (CI-fähig, < 2 Sek.)
* **JSON-Schema- & Mod-Validierung (`pytest` / GDScript-Testrunner):** Prüft alle Kataloge in `godot_project/data/` auf gültige Referenzen (Items, Schiffe, Bots, Hardpoints, Dialoge, Missionen) sowie fehlertolerantes Mod-Override-Verhalten.
* **Godot Headless Check:** `godot --headless --path godot_project --quit` prüft in Sekunden auf GDScript-Parse-/Compile-Fehler und fehlerhafte Autoloads.

---

## Ebene 2: Ingame-Screenshot-Export aus Godot (`qa/screenshots/`)
Ein leichtgewichtiger, wiederverwendbarer QA-Hook (ab Meilenstein 1 als Autoload `QaCapture` oder per CLI-Argumenten aktivierbar) unterstützt zwei Modi:
1. **Automatischer CLI-Capture-Modus (ohne manuelles Klicken):**
   ```powershell
   godot --path godot_project -- --qa-screenshot="qa/screenshots/m1_ship_grid.png" --qa-wait-frames=10 --qa-quit
   ```
   * Wartet `N` gerenderte Frames (damit `TileMapLayer`, `Light2D` und UI-Layout stabil sind),
   * speichert den exakten Framebuffer via `get_viewport().get_texture().get_image().save_png(...)` nach `qa/screenshots/`,
   * beendet sich optional sauber mit Exit-Code `0`.
   * Unterstützt zudem `--qa-scene=res://scenes/...` und spätere deterministische Szenario-Hooks (z. B. `--qa-scenario=customs_inspection`).
2. **Interaktiver Hotkey im Spiel (`F12`):**
   * Exportiert jederzeit einen Zeitstempel-Screenshot nach `qa/screenshots/capture_YYYYMMDD_HHMMSS.png` (für manuelle und Computer-Use-Tests).

---

## Ebene 3: Live-Bedienung & Visuelle Prüfung per Computer Use (`tools/qa_window_driver.py`)
Um das **laufende Spiel als echtes Windows-Fenster** (Mausklicks, Drag-&-Drop, Tastatureingaben, UI-Interaktionen) eigenständig zu bedienen und das Ergebnis visuell mit dem eigenen Vision-Modell zu prüfen:

* **Technischer Stack (bereits lokal vorhanden, keine Zusatzpakete nötig):**
  * `C:\Python315\python.exe` + `pywin32` (`win32gui`, `win32api`, `win32con`) + `ctypes` (`SendInput` mit Scan-Codes für zuverlässige Godot-Input-Verarbeitung) + `Pillow` (`ImageGrab`).
* **Ablauf eines automatischen Computer-Use-Testlaufs:**
  1. Godot-Fenster starten (`godot --path godot_project --position 80,80`), warten bis das Fenster `FREEPORT VECTOR` sichtbar ist.
  2. Fenster per `win32gui` gezielt lokalisieren und fokussieren (kein blindes Klicken auf den gesamten Desktop!).
  3. Interaktionen relativ zur Client-Area senden (z. B. Tastendruck `Space`, `F12`, `W/A/S/D`, Mausklick auf Koordinaten in der `640×360`-Logik automatisch umgerechnet auf die aktuelle Fenstergröße, inkl. Drag-&-Drop für Frachtkisten!).
  4. Vorher-/Nachher-Screenshots (sowohl via Godot-Ingame-Export als auch per OS-Window-Capture nach `qa/screenshots/`) erzeugen.
  5. **Visuelle Abnahme:** Der Agent liest die exportierten PNGs per `read_file` ein und prüft konkret Layout, Pixel-Schärfe (keine Mixel/Überlappungen), Lesbarkeit der HUD-Balken und sichtbare Zustandsänderungen nach den Eingaben.

> **Wichtiger Praxis-Hinweis für Computer Use:** Echte OS-Maus/Tastatur-Events über `SendInput` setzen voraus, dass das Godot-Fenster im Vordergrund liegt (bei laufendem Benutzer-Desktop nur gezielt für kurze QA-Runs von 2–5 Sekunden nutzen). Für rein automatisierte Regressionen ohne Fokus-Klau nutzen wir bevorzugt Ebene 1 + Ebene 2 (Godot-interner Szenario-Treiber + Ingame-Screenshot-Export).
