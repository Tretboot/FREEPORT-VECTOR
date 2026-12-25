# Blender Assets – FREEPORT VECTOR

Dieser Ordner verwaltet alle Low-Poly-3D-Quellen und Exports für die kurzen 3D-Cinematic-Sequenzen (Meilenstein 6: Hyperraum, Planeten-Anflug *Vespera-IV*, Tug-Schlepper, Side-by-Side-Abfang).

## Struktur
- `scenes/` – Versionierte `.blend`-Quelldateien (ohne `.blend1`-Backups, durch `.gitignore` gefiltert).
- `scripts/` – Reproduzierbare Blender-Python-Skripte für prozedurale Low-Poly-Schiffe, Container und Batch-Exports.
- `exports/` – Generierte `.glb`-Exports (Test-Dateien `_smoke_*` sind ignoriert; produktive Exports werden nach `godot_project/assets/models_3d/` übernommen).

## Minimal-Check ausführen
```powershell
& "G:\Tools\Blender\blender.exe" --background --factory-startup --python blender_assets\scripts\check_blender_pipeline.py
```
