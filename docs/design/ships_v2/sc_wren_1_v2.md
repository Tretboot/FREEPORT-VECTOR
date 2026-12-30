# SS Zaunkönig-1 — v2 (Model Lab)

- **Rolle:** Kompakt-Kurier, kanonisches Starter-Schiff (siehe `godot_project/data/ships.json`, Grid 16×10).
- **Dateien:** `godot_project/assets/models_v2/ships/sc_wren_1_v2.glb`,
  Interieur `godot_project/assets/models_v2/interiors/sc_wren_1_v2_interior.glb`,
  Quelle `blender_assets/scenes_v2/sc_wren_1_v2.blend`.

## Greeble-/Feature-Liste (v2 gegen v1)

- Gestufte Rauten-Hülle (zwei Slabs, Phase-Bevel) statt einfacher Prismen-Form.
- **Gemütliches Cockpit**: erhöhter Rahmen + gläserne Kanzel mit Spine-Leiste.
- Dorsaler Rückgrat-Schnauze + 22 Greebles (Blöcke, Tanks, Kühlrippen) + Front-Greebles.
- **Asymmetrische Squadron-Streifen**: Backbord Bernstein, Bordbording Cyan.
- Heck-Reaktorblock mit **3 Düsen** (1 große + 2 seitliche), Greeble-Umfeld.
- **2 Außen-Mag-Clamp-Kisten** (ungleiche Größe/Ladefarbe: Bernstein backbord, Cyan bordbording)
  mit Klemmarmen — entspricht `external_hardpoints` in ships.json.
- **Versteckter Doppelboden** (Schmuggel-Bauch): Bauchluke mit **bernstein-farbenen
  Nahtlinien** + 4 Bolzen — unauffällig von oben, nur von unten lesbar.
- Antennen (Bernstein/Cyan-Spitzen), Nav-Lights (Cyan/Magenta), Dockingschellen-Lücke,
  zwei Leitungsverläufe über den Rumpf.

## Farblegende (Rumpf)

| Farbe | Bedeutung |
| --- | --- |
| Bernstein `#F2B134` | Backbord-Streifen, Clamp-Ladung, **Doppelboden-Naht** (versteckter Halt!) |
| Cyan `#22E3FF` | Bordbording-Streifen, Nav, Antennenspitze, Clamp-Ladung |
| Magenta | Bordbording-Nav-Light |