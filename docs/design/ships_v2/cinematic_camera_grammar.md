# Kinokamera-Grammatik — Landing/Takeoff-Sequenzen

Art-Direction-Notiz für künftige Landing-/Takeoff-Cinematics in Bloodshot
(Referenz-Look: klassische Post-Star-Wars-Raumkinos — Privateer-Feeling).
Wiederverwendbare Shot-Template für jeden Filmemacher der Pipeline.

## Grundregeln

1. **Maßstab ernst nehmen:** Kamera nie mit dem Schiff mitfliegen — das Schiff ist
   der ruhige Anker im Bild, die Kamera arbeitet (Pull-Ahead, Arc, Track).
2. **Eine Bewegung pro Shot.** Wide etabliert, dann Close auf einen Accent
   (Triebwerke, Fahrwerk, Ladeklappen). Nothing frantic.
3. **Längen-Regression:** etablierende Wide (3–5 s) → Action-Close (1–2 s) →
   Reaction-Wide. Kein Shot länger als ~5 s ohne inneren Grund.

## Shot-Liste: LANDING (Anflug)

| # | Shot | Kamera | Länge |
|---|---|---|---|
| L1 | Establishing: Planet/Mond im Frame, Punktlicht am Horizont (Schiff) | statisch, weit | 3–4 s |
| L2 | Descent: Schiff fällt durch die Atmosphäre/Scan-Beam-Layer, Follow-Pull | Kamera zieht vor dem Schiff zurück | 3 s |
| L3 | Banking-Turn: Schiff kippt, Triebwerks-Gimbal korrigiert | Arc um Bug-Seite | 2 s |
| L4 | Approach: Landezone/Landeplatz im Focus, Fahrwerk fährt aus | Low-Angle, statisch, Schiff fährt über Frame | 2 s |
| L5 | Touchdown: Dust/Ignition nur aus Triebwerks-Layout lesbar (Mod-Nachhallen via Sound) | Seitenansicht auf Bodenhöhe | 1–2 s |

## Shot-Liste: TAKEOFF (Start)

| # | Shot | Kamera | Länge |
|---|---|---|---|
| T1 | Ready: Ship on pad, Engine-Glow ramped | Close auf Antrieb | 1–2 s |
| T2 | Climb: Schiff hebt, Kamera bleibt, Schiff verlässt Frame oben | statisch low | 2 s |
| T3 | Arc-Pullback: Kamera umschleicht und zieht weg, Silhouette wird klein | Arc + Dolly-out | 3 s |
| T4 | Orbital-Cut: Schnitt auf Planeten-View von oben, Schiff als kleiner Punkt | statisch weit | 2–3 s |

## Shot-Liste: PLANET-APPROACH (Übergang im Film)

Establishing-Oberweite → Schiff im Vordergrund unscharf/Charakter im Mittelgrund →
Hard-Cut auf Cockpit-POV (nutzt die Interieur-GLBs!) → Cut zurück zur Außen-Ansicht
mit Docking-Kollern als Landemarke.

## Technische Hinweise Bloodshot/Godot

- Alle v2-Schiffe: **+X = Bug, Z hoch, ~Meter-Maßstab** — Kameras in Bloodshot
  auf diese Achsen mappen (Godot rechnet beim Import Y-up um, s. `godot_pipeline_notes.md`).
- Freestyle-Ink-Lines sind **render-only** und exportieren nicht nach GLB — für
  den Film im Renderer zuschalten, im Spiel wird ohne Tinten-Stroke gerendert.
- Scan-Beam (CPC-Patrouille) und Farb-Decks (Chromatica) sind Emission-Materialien —
  in Godot als Emission mit Bloom wirken, im Film direkt im Cycles-Render.