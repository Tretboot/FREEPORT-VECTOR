# GLB → Godot Pipeline-Notizen (Blender/Bloodshot → FREEPORT-VECTOR)

Research-Notiz: Wie kommen kinoreife GLB-Assets (Model Lab v2, Bloodshot-Renders)
sauber zurück ins Godot-Projekt? Stand: Godot 4.7.2, glTF-Importer.

## 1. Nodes, Namen, Hierarchie

- **Ein Root-Node pro Asset** (wie in Model Lab v2: ein Parent `*_root`, alle Teile
  darunter). Godot importiert die GLB-Hierarchie 1:1 in die Node-Struktur —
  Namen mit `^[A-Za-z0-9_]+$` verwenden (kein Leerzeichen, kein Punkt, Umlaute meiden).
- **Anker-Nodes für Anbindung:** feste Leer-Nodes (in Blender `Empty`, heißt in
  Godot `Node3D`) nach Konvention: `anchor_engine_*`, `anchor_gun_*`,
  `anchor_cockpit`, `anchor_dock` — das Spiel hängt Mündungsfeuer, Cockpit-Cams
  und Docking-Punkte daran, ohne Geometrie-Namen anzufassen.
- **Interieurs: eigene GLB pro Modul** (Cockpit, Korridor, Frachtraum) —
  bereits so in `models_v2/interiors/`. Gründe: getrennte Belichtung/LODs,
  Andock-Barrieren (Außenmodell + Innenmodell nie gleichzeitig voll Detail),
  und Innenräume nur laden, wenn Boarder an Bord.

## 2. Scale/Axis

- Godot rechnet **Y-up** aus dem glTF-Standard (Z-up in Blender) automatisch um:
  +X(Bug) bleibt +X bzw. -Z je nach Import; praktisch: Modell in Godot einmal drehen,
  wenn Vorzeigeargument `ship_front` in `ships.json` nicht passt — nicht im Blender fixen.
- **Einheiten: 1 Blender-Unit = 1 m** (Model-Lab-Konvention). In Godot 1:1 übernehmen;
  Grid-Längen aus `ships.json` (z. B. Zaunkönig L≈7 m) decken sich.
- `export_apply=True` (Transforms anwenden) verwenden — sonst doppelte Translationen.

## 3. Materialien/Texturen — was Godot gut wegsteckt

| Blender-Feature | Godot 4.7-Verhalten | Empfehlung |
| --- | --- | --- |
| Principled BSDF (Base Color, Metallic, Roughness) | direkt on import | Standard nutzen |
| Emission Color/Strength | wird zu OmniLight-Surrogate? Nein — Standard-Material mit Emission | für Nav-/Deck-Lampen ok, Bloom per WorldEnvironment |
| Emission via Node-Gruppen | unsupported | **nicht** verwenden (Model Lab nutzt das bewusst nicht) |
| Freestyle Line Art | exportiert nicht | nur Render-Feature, kein GLB-Effekt |
| Cycles Material-Nodes (Mix, Noise) | werden zu Textur-Bakery nötig | für Spiel-GLBs bei principled bleiben; für Films nur render-relevant |
| Texturen | importiert, wird zu CompressedTexture3D/STD | ≤ 2K pro Atlasspalte; v2-Schiffe sind flat-shaded ohne Texturen = ideal für Godot |
| Mesh-Anzahl | jedes Objekt = eigener MeshInstance3D | < ~100 Objekte pro Schiff halten; Model Lab v2: 40–120 → ok, bei Leviathan ggf. joinen |
| Vertex-Farb-Livery | via Color-Attribute-Material | Palette als Material-Varianten ist Godot-freundlicher (Model Lab macht es so) |

## 4. Was NICHT durchrutscht

- **Nur-Blender-Modi** (Freestyle, Cycles-Settings, Camera-Setups, Light-Probes) —
  alles Render-Seite; GLB trägt nur Mesh+PBR-Material.
- Rig/Skin ohne Godot-kompatibles Skelett-Setup; v2-Schiffe sind statisch by design.
- Sehr große Einzel-Meshes (> ~500k Tris) ohne LOD — Godot-Editor wird langsam;
  für Film-Rendern ist das egal (Getrennte Pipeline: Films GLB ≠ Game GLB,
  aber gleiche Quelle).

## 5. Praktischer Workflow (empfohlen)

1. Modell in Model Lab v2 (Skripte) bauen → `.blend` in `blender_assets/scenes_v2/`.
2. **Zwei Exporte:** `*_film.glb` (hohe Dichte für Bloodshot) und `*.glb`
   (Spiel-Dichte) — Skript-Flag reicht, Geometrie ist prozedural.
3. Godot: GLB nach `godot_project/assets/models_v2/` legen, Editor reimportiert
   automatisch; Anchor-Nodes im Spiel per `get_node_or_null` anbinden.
4. Im Spiel nur Palette-Materialien + Emission → keine Texture-Backlogs.

**Fazit:** Die Model-Lab-v2-Konventionen (Root-Node, +X Bug, Meter-Maßstab,
Principled-only, Anchor-Empty) sind exakt die Voraussetzungen, unter denen der
Godot-4.7-glTF-Importer verlustfrei importiert. Interieurs gehören als separate
Modul-GLBs in den Spiel-Loop.