# FREEPORT VECTOR

**Genre:** 2D/2.5D Retro-Sci-Fi Smuggling Sim, Wusel-Crew-Management & Space-GTA  
**Look & Feel:** 16-Bit Pixel-Art × 90er-Sci-Fi-Anime (*Cowboy Bebop* / *Ghost in the Shell* / Cassette-Futurism)  
**Engine:** Godot Engine 4.7.2 (GDScript, `640×360` Nearest-Neighbor Pixel-Grid)  
**3D-Cinematics-Pipeline:** Blender 5.3.1 CLI → `.glb` → Godot `SubViewport` (ab Meilenstein 6)

---

## Projektstruktur

```text
FREEPORT VECTOR/
├── docs/
│   ├── gdd/                        # Aktive Design-Dokumente (Haupt-GDD & 16-Bit-Addendum)
│   ├── architecture/               # Art-/Asset-Pipeline & QA-/Selbst-Testing-Konzept
│   ├── references/
│   │   ├── style_anchors/          # Finale 16-Bit-/90er-Anime-Stilanker (verbindlich)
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
* **Referenzen & Stilanker-Index:** [docs/references/README.md](docs/references/README.md)
* **16-Bit Art- & Asset-Pipeline:** [docs/architecture/art_and_asset_pipeline.md](docs/architecture/art_and_asset_pipeline.md)
* **Automatisches Selbst-Testing (QA):** [docs/architecture/qa_and_self_testing.md](docs/architecture/qa_and_self_testing.md)
* **Projektstatus & Roadmap:** [PROJECT_STATUS.md](PROJECT_STATUS.md)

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
2. **Kein Mixel-Kompromiss:** Feste `640×360`-Pixel-Auflösung, `16×16`-Grid, Nearest-Neighbor-Filterung und kuratierte 32-Farben-Master-Palette.
3. **Strikt lokal versioniert:** Sauberer lokaler Git-Commit-Workflow ohne Online-Push.
4. **Inkrementell & visuell verifiziert:** Jeder Meilenstein ist eigenständig spielbar und wird über Ingame-Screenshots (`qa/screenshots/`) geprüft.
