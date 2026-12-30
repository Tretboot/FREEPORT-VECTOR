# Animations-Template-System — Takeoff/Landing/Formation/FTL/Comms

Parametrisierte Bewegungsvorlagen für FREEPORT-VECTOR, abgeleitet aus der
Post-SW-Kino-Grammatik (Referenz: „Star Wars VI — Space Battle of Endor Supercut"
in `G:\AgentHome\Referenz\yt-downloads\`, zweites Video yFZd43ASyYM). Grundregel
des Nutzers: **„Nicht alles 1:1 kopieren, aber viele Bewegungen schon anwenden
auf unsere Modelle."**

Alle Templates sind **Konfig + Anchor-Nodes**, kein One-off. Neues Schiff oder
neuer Planet = Eintrag in der Config, kein neuer Work.

## 1. Anchor-Nodes (Vertrag zwischen Modell und Template)

Jede `.blend` in `blender_assets/scenes_v2/` und jedes exportierte GLB trägt
Empty-Nodes (`Node3D` in Godot) mit festen Namen. Das Template liest NUR diese
Anker, nie Geometrienamen:

| Anker | Bedeutung |
| --- | --- |
| `anchor_root` | Schiffsmittelpunkt (Pirot für Banks/Pitch) |
| `anchor_engine_*` | Jede Triebwerksdüse (Position + Richtung -Y = Schubvektor) |
| `anchor_gear_*` | Fahrwerk-Achse (Landing) |
| `anchor_dock` | Docking-Kollar-Anbindung |
| `anchor_comms_*` | Antennen/Scan-Scheiben für Hailing-Präsentation |

Generator: `blender_assets/scripts/model_lab_v2/add_anchors.py` (öffnet jede
`.blend`, ergänzt fehlende Anker, speichert).

## 2. Config-Schema (ein JSON pro Schiff/Planet)

```json
{
  "ship": "sc_wren_1_v2",
  "mass_class": "S",              // S/M/L — skaliert Burn-Zeiten & Trägheit
  "engine_anchors": ["anchor_engine_0", "anchor_engine_1", "anchor_engine_2"],
  "gear_anchors": ["anchor_gear_port", "anchor_gear_star"],
  "gear_up_delay_s": 4.0,         // nach Clearance
  "burn_ramp_s": {"idle": 0.0, "cruise": 1.5, "max": 3.0},
  "planet": {"radius_km": 6200, "atmo_alt_km": 80, "gravity": 0.9}
}
```

Neues Schiff: eine Datei in `blender_assets/templates/configs/` (Muster:
Zelle aus Schiffsdoku). Neuer Planet: `planet`-Block neu — der Rest bleibt.

## 3. Templates (Motion-Setups, wiederverwendbar)

### T-TAKEOFF (Planet→Orbit, das „perfekte" Referenz-Manöver)
Phasen: `idle→burn_ramp (Engine-Glow + Camera-Hold)→lift→clearance→gear_up→camera_arc_pullback→orbit_cut`.
Kamera: bleibt am Pad, Schiff verlässt Frame oben; Arc+Dolly-out; Hard-Cut auf
Planeten-Overview, Schiff wird Punkt. Shot-Details: `cinematic_camera_grammar.md` §Takeoff.

### T-LANDING (Orbit→Planet)
Phasen: `approach_pose→decel_burn (Nacken-Triebwerk zuerst)→terrain_visible→gear_down→touchdown→dust`.
Der Decel-Burn startet mit dem Bug leicht nach unten geneigt — Gewicht folgt
(Traction-Easing: Rotation EASE_IN, Translation EASE_OUT).

### T-FORMATION (Zweitbesatzung folgt Spieler)
Wingman-Slot = Anker-Offset relativ zum Leader (`slot_offset: [x,y,z]` in Config).
Motion: Leader-Pfad + zeitversetzter Follow (Delay ≈ 0.4 s), Bank-Kopplung:
Wingman banket 0.7× Leader-Bank. Formation brechen/nehmen als separate Clips.

### T-FTL-JUMP (gemeinsamer Sprung)
Beide Schiffe identische Rampe: `hover_hold→engines_flash (Emission-Peak cyan)→scale_stretch (0.3 s)→exit`.
Zwei Schiffe springen zeitgleich mit 0.1 s-Versatz („joint jump" visuell lesbar).

### T-COMMS (Hailing zwischen Schiffen)
Visuelle Sprache: Absender schwenkt `anchor_comms_*` Richtung Empfänger +
Emission-Puls in Fraktionsfarbe (CPC=Bernstein, Gilde=Cyan, Kobal=Magenta),
drei Pulse = angedocktes Protokoll, ein Puls = offener Ruf. Empfänger nickt
klein (±3° Pitch) als Ack.

## 4. Godot-Rückführung — was exportiert wird, was bleibt

| Artefakt | Export | Warum |
| --- | --- | --- |
| Statische Schiffs-Geometrie + Anker-Empties | GLB ✅ | Anker müssen im Spiel benennbar sein |
| Template-Motion (Kurven/Easing) | **bleibt Blender-/Godot-seitig** als Parameter-Config + Godot-`AnimationPlayer`/Tween-Beschreibung | Kurven-Backback im GLB macht Assets wartungsfeindlich; Godot seither prozedural (Config→Pfade) |
| Films-Sequenzen (Endor-Look) | Bloodshot-Render (MP4), keine GLB-Animation | Film = Render-Pipeline, nicht Spiel-Runtime |
| Engine-Glow | Emission-Material (GLB) + Godot-OmniLight/Particles getrieben von Burn-Intensität | eine Quelle (Config), zwei Ziele |

Faustregel: **GLB trägt Anatomie (Geometrie + Anker), Config trägt Physik der
Bewegung, Godot spielt.** Bloodshot übernimmt nur die kinoreifen Renders.

## 5. Status

- Anker: `add_anchors.py` läuft über alle `scenes_v2/*.blend` (siehe `BENCHMARKS.md`).
- Configs: Muster in `blender_assets/templates/configs/sc_wren_1_v2.json`.
- Referenz-Videos: `G:\AgentHome\Referenz\yt-downloads\` (read-only, Shot-Breakdowns
  bei Bedarf — noch nicht computervisioniert, manuell gesichtet bei Gelegenheit).