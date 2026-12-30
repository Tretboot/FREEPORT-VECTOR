# Schiffs-Design-Dokumente — Model Lab v2

Design-Notizen zu den verfeinerten/neuen 3D-Modellen aus dem **Model Lab v2**
(`blender_assets/scripts/model_lab_v2/`). Alle Modelle sind **neue Dateien** —
die Original-Assets unter `godot_project/assets/models/ships/` und
`godot_project/assets/sprites/ships/` bleiben unverändert (Test-Bett für die
Film-Pipeline „Found on Vespera-IV").

## Pipeline

```powershell
# Neuen Build + GLB-Export + Turntable-Render (8 Schiffe + 3 Interieurs):
& "G:\Tools\Blender\blender.exe" --background --factory-startup --python blender_assets\scripts\model_lab_v2\build_ships_v2.py
# Bestehende .blend-Szenen (Wracks/Pods/Fortuna Rex) exportieren:
& "G:\Tools\Blender\blender.exe" --background --factory-startup --python blender_assets\scripts\model_lab_v2\export_existing_scenes.py
```

Ausgabepfade:

| Artefakt | Pfad |
| --- | --- |
| Schiffs-GLBs | `godot_project/assets/models_v2/ships/` |
| Innenraum-GLBs | `godot_project/assets/models_v2/interiors/` |
| Props-GLBs (Wracks/Pods/Fortuna) | `godot_project/assets/models_v2/props/` |
| `.blend`-Quellen | `blender_assets/scenes_v2/` |
| Turntable-Proofs (PNG) | `renders/models_v2/` |
| Bauzeiten-Benchmark | `BENCHMARKS.md` (passiv geloggt, Xeon X5670 ohne AVX, Cycles CPU) |

## Stil-Grundlage (verlinkt: `docs/references/ART_DECISION_LOG.md`)

- Palette: Mitternachtsblau `#0D1424`–`#222D44`, Titan `#CDD8E3`, Bernstein `#F2B134`,
  Cyan `#22E3FF`, Magenta `#FF3E8A`. **Keine Brauntöne.**
- Asymmetrische „Frankenstein-Physik"-Silhouetten (Style-D-Lock), M:Tron-KistenGeometrie,
  Freestyle-Ink `#0B1220` für den Clean-Neo-Anime-Look.
- Fraktions-Akzente: CPC-Zoll = Titan/Weiß + Bernstein-Streifen; Kobal-Kartell = Gunmetal + Magenta;
  Frachtführer-Gilde = Titan + Cyan/Bernstein-Frachtablen.

## Dokument-Index

| Schiff | Rolle | Doku |
| --- | --- | --- |
| SS Zaunkönig-1 (v2) | Starter-Kurier | [sc_wren_1_v2.md](sc_wren_1_v2.md) |
| CPC-Patrouillen-Korvette (NEU) | Zoll-Abfangjäger (Film!) | [npc_cpc_patrol.md](npc_cpc_patrol.md) |
| MV Kestrel-7 (v2) | Asymmetrischer Kurier-Frachter | [mv_kestrel_7_v2.md](mv_kestrel_7_v2.md) |
| FV Albatros-Mk.IV (v2) | Schwerer Schlepper | [fv_albatross_heavy_v2.md](fv_albatross_heavy_v2.md) |
| SV Korsar-Mk.II (v2) | Entermannen-Korvette (Antagonist) | [sv_vanguard_gunship_v2.md](sv_vanguard_gunship_v2.md) |
| SC Dart-9 (v2) | Aufklärer/Schmuggler-Korvette | [sc_dart_viper_v2.md](sc_dart_viper_v2.md) |
| MV Mastodon-8 (v2) | Langstrecken-Frachter | [mv_leviathan_hauler_v2.md](mv_leviathan_hauler_v2.md) |
| FG „Chromatica" (NEU) | Farb-codierter Bulk-Hauler | [fg_bulk_hauler.md](fg_bulk_hauler.md) |
| Interieur-Module | Cockpit/Gang/Laderaum | [interiors.md](interiors.md) |
| Kinokamera-Grammatik | Landing/Takeoff/Planet-Approach Shot-Template | [cinematic_camera_grammar.md](cinematic_camera_grammar.md) |
| GLB→Godot-Pipeline | Import-Konventionen, Limiten, Workflow | [godot_pipeline_notes.md](godot_pipeline_notes.md) |