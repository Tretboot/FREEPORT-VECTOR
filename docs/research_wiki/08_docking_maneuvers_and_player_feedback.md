# 08 – Andockmanöver, Code-Patterns & Spieler-Feedback aus Foren

**Recherche-Datum:** 2026-12-27 (via Firecrawl Search, Developer Search, Scrape & Alexandria Reddit/Steam-Thread-Auswertung)  
**Untersuchte Referenzspiele & Codebases:** *Ports of Call* (Amiga/PC), *Ostranauts*, *Heat Signature*, *Space Station 14* (`SharedDockingSystem.cs` / `MoverController.cs`), *Kerbal Space Program* (*Docking Port Alignment Indicator* / *Docking Alignment Display*), *Elite Dangerous*, *Starfield*, *Zendir* Aerospace ADCS Docs, *Godot 4 Physics2D*.

---

## 1. Zentrale Erkenntnisse aus echtem Spieler-Feedback (Reddit, Steam, Amiga-Foren)

Die Auswertung realer Community-Threads zeigt einen extrem klaren Konsens darüber, **warum Spieler Andockmanöver lieben – und wann sie deswegen Spiele sogar zurückgeben (Refund)**:

### A. Was Spieler lieben & sich ausdrücklich wünschen
1. **Haptisches „Einpark-Gefühl“ wie in *Ports of Call* & *Elite*:**
   - Auf `r/amiga` (*The story of Ports of Call*) heben Spieler genau dieses Moment hervor: *„Maneuvering your ships into Port is satisfying, in the same way lining up your ship with the spaceport in Elite.“*
   - Auf `r/ostranauts` (*Is there a better way to control it more accurately?*): *„I am reminded how anxiety-inducing docking is. It's also one of the best mechanics to ever be in a space sim game. One I wish other developers would learn from and adopt.“*
2. **Wahlfreiheit: Manuelles Manöver ODER Schlepper/Auto-Dock (keine Zwangs-Monotonie!):**
   - Auf Steam (*Ostranauts* – *PLEASE give an option for auto navigation and docking*): Ein Spieler gab das Spiel zurück, weil 40 Minuten Kampf mit dem ersten Andocken ihn vom eigentlichen Salvage-Loop fernhielten (*„computers can do navigation and docking in real life right now“*). Selbst erfahrene *Ostranauts*-Spieler stimmen zu: *„Something like docking can quickly become tedious when you have to dock with each salvageable ship and make trips back to the station.“*
   - Auf `r/Starfield` (*Am I crazy to want a Docking minigame?*): Klarer Konsens – **als Option** begeisternd (z. B. *Tap für Manuell / Hold oder Schlepper für Auto-Dock*), **als Zwang bei jedem 50. Halt** ein Frustfaktor, den Spieler wegmodden.
   - **Lösung für *Freeport Vector*:** Direkt aus *Ports of Call* übernommen:
     - **Manuell andocken (`[E]`):** `0 Cr` Schleppergebühr + **Sauber-Dock-Bonus** (Gebührenerlass / Credits-Prämie bei weichem Touchdown), spürbares Risiko (Kratzer/Hüllenschaden bei zu hartem Aufprall).
     - **Tug-Schlepper rufen (`[T]`):** Sichtbarer, animierter 3D-Schlepper mit Traktorstrahl zieht das Schiff gegen eine transparente Gebühr sauber an den Ring – inkl. **Schnell-Überspringen** und der Möglichkeit, während des Schlepps bereits ins Schiffsinnere zu zoomen und die Wusel-Crew zu steuern!
3. **Glasklare 3-Werte-Telemetrie & ein einziger intuitiver Ausrichtungs-Indikator:**
   - *Ostranauts*-Veteranen nennen exakt drei Zahlen als Schlüssel zum Erfolg: **Bearing/Winkel (`BRG`)**, **Quergeschwindigkeit (`VCRS`)** und **Annäherungsgeschwindigkeit (`VREL`)** plus eine dedizierte **Rotations-/Drift-Bremstaste (`R`)**.
   - Im *KSP*-Ökosystem hat *Docking Port Alignment Indicator* (über 691.000 Downloads) bewiesen, dass **ein einziges visuelles Instrument** (Ausrichtungs-Achse + Ziel-Relativgeschwindigkeits-Vektor direkt im Fadenkreuz) manuelles Andocken für Anfänger in 15 Sekunden intuitiv macht.
4. **Abschaltbarer Annäherungs-Alarm (Überraschend häufiger Spielerwunsch!):**
   - Sowohl auf `r/ostranauts` als auch im Steam-Forum nennen mehrere Spieler unabhängig denselben Tipp: *„Turn off the proximity alarm to reduce stress – the alarm gives me an anxiety attack.“*
   - **Lösung für *Freeport Vector*:** Expliziter **PROX-ALARM AN/AUS**-Schalter direkt im Docking-HUD + dezente, nicht schrille Radar-Pings.
5. **„Cold-Coast“-Schleichanflug ohne Schub (*Heat Signature*-Vorbild):**
   - Auf `r/HeatSignature` schwärmen Spieler vom ballistischen Andocken durch Sensor-Ringe: *„It only tracks when your thrusters are active; you can cruise in unpropelled without an issue – like throwing a dart and hitting a bull's-eye.“*
   - **Lösung für *Freeport Vector*:** Mit **Transponder AUS** und ausgeschaltetem Hauptschub (**Ballistisches Gleiten / Cold Coast**) schrumpft die eigene Sensor-Signatur stark – perfekte Schmuggel-Technik, um an einer *CPC Zoll-Korvette* vorbei in eine Andockschleuse zu gleiten!
6. **Weiche Magnet-Fangzone („Soft Capture“) statt Pixel-Perfektion:**
   - Auf `r/ostranauts` & `r/Starfield` betonen Spieler: Niemand will bei 0,3° Abweichung ewig hin- und herwackeln. Sobald Abstand, Winkel (`≤ 15°`) und Relativgeschwindigkeit im grünen Fenster liegen, ziehen die **Mag-Clamp-Andockklammern** das Schiff haptisch und hörbar ins Schloss.

---

## 2. Bewährte Open-Source-Code-Patterns & Physik-Formeln

### A. Gegenseitige Port-Ausrichtung & Fang-Toleranz (*Space Station 14* & *Zendir*)
Aus `space-wizards/space-station-14` (`SharedDockingSystem.cs`) und *Zendir* (`Docking-Adapter`):
- **Anti-Parallele Ausrichtung:** Die Docking-Normalen beider Ports ($\hat{u}_A, \hat{u}_B$) müssen aufeinander zeigen:
  $$\theta_{\text{align}} = \arccos(-\hat{u}_A \cdot \hat{u}_B) \le \theta_{\max}\quad (\text{Standard: } 15^\circ)$$
- **Fang-Bedingungen (3-Achsen-Check in 2D):**
  1. `axial_dist <= capture_dist` (Distanz entlang der Dock-Achse)
  2. `abs(lateral_offset) <= capture_lateral` (seitlicher Versatz zur Mittelachse)
  3. `abs(angle_error) <= capture_angle` (Ausrichtungsfehler, skaliert leicht verzeihend mit `PILOTING`-Skill)
  4. `rel_speed <= max_safe_speed` (Relativgeschwindigkeit inkl. Ziel-Eigenbewegung/Rotation bei treibenden Wracks!)

### B. Zero-Overshoot-RCS-Bremse (*Space Station 14* `MoverController.cs`)
Häufigster Bug in naiven 2D-Space-Spielen: Ein einfacher Gegenimpuls schießt über `v = 0` hinaus und lässt das Schiff zittern. *SS14* löst das sauber durch **exaktes Impuls-Clamping**:
```gdscript
# Ziel-Relativgeschwindigkeit auf 0 abbremsen ohne Overshoot:
var rel_vel: Vector2 = ship_vel - target_vel
var max_brake_dv: float = rcs_accel * delta
if rel_vel.length() <= max_brake_dv:
    ship_vel = target_vel
else:
    ship_vel -= rel_vel.normalized() * max_brake_dv
```
Dasselbe gilt für die Winkelgeschwindigkeit (`angular_velocity` → `target_angular_velocity`).

### C. PD-Controller für Tugboat / Autopilot-Anflug (keine Oszillation!)
Reine P-Regler schwingen um den Andockpunkt herum. Ein **PD-Regler** (Proportional auf Positionsfehler + Derivativ auf Geschwindigkeitsfehler) liefert butterweiche, physikalisch glaubwürdige Schlepper-Kurven:
$$\vec{a}_{\text{cmd}} = \operatorname{clamp}\bigl(k_p \cdot (\vec{p}_{\text{target}} - \vec{p}) + k_d \cdot (\vec{v}_{\text{target}} - \vec{v}),\; a_{\max}\bigr)$$
Dabei steuert der Schlepper zuerst einen **Pre-Staging-Punkt** (`140 px` vor der Schleuse auf der Anflugachse) an und zieht das Schiff erst danach sauber axial in die Mag-Clamps – exakt wie reale Raumfahrt-RPO-Software (*opennav_docking* Staging Pose).

### D. Aufprall-Impuls & Hüllen-Schramme (*Zendir* `ImpactForce`)
Wenn der Spieler schneller als `max_safe_speed` aufsetzt oder seitlich die Dock-Leitplanken berührt:
$$F_{\text{impact}} = \frac{m_{\text{ship}} \cdot v_{\text{approach}}}{\Delta t_{\text{impact}}}$$
→ Erzeugt bei uns eine spürbare Abprall-Geschwindigkeit, Funken-Partikel, metallischen Aufprall-Sound (aus MOD-Sample!), realen persistenten Hüllenschaden (`scorch_mark` / `bullet_holes`) und eine kleine Hafenmeister-Strafgebühr.

### E. Godot-4.7-Praxishinweis (`godotengine/godot#121086`)
In Godot 4.7 hat `PhysicsDirectBodyState2D.get_velocity_at_local_position()` einen bekannten Bug bei benutzerdefiniertem `center_of_mass`. Da *Freeport Vector* die 2D-Schiffs- und Schwerpunktphysik (`CoM`-Offset, `T/m`-Kurve, Drehmoment-Drift) direkt und deterministisch in `ShipEntity.gd` berechnet, umgehen wir diesen Engine-Bug vollständig und berechnen die exakte Dock-Kragen-Geschwindigkeit selbst:
```gdscript
var r_collar: Vector2 = collar_world_pos - ship_com_world_pos
var collar_vel: Vector2 = ship_velocity + Vector2(-angular_velocity * r_collar.y, angular_velocity * r_collar.x)
```

---

## 3. Quellen-Ledger (Firecrawl-Verifiziert)

| # | Quelle | Typ | Kern-Beitrag |
| :--- | :--- | :--- | :--- |
| D1 | [r/ostranauts – So... Docking....](https://www.reddit.com/r/ostranauts/comments/1jd1rmp/so_docking/) | Reddit-Forum | Diskussion Fun vs. Realismus; warum ewiges Umrunden langweilt, aber sanftes Andocken Spaß macht. |
| D2 | [r/ostranauts – Control accuracy](https://www.reddit.com/r/ostranauts/comments/1bczvf9/is_there_a_better_way_to_control_it_more/) | Reddit-Forum | `BRG`/`VCRS`-Telemetrie, `R`-Spin-Stopp, Prox-Alarm abschalten, fühlbares Stottern bei beschädigten Düsen. |
| D3 | [Steam – Ostranauts Auto-Docking](https://steamcommunity.com/app/1022980/discussions/1/4290314417251731153/) | Steam-Forum | Refund-Gefahr ohne Auto-Dock/Tug-Option; Konsens für optionale Automatisierung bei wiederholten Trips. |
| D4 | [r/Starfield – Docking minigame?](https://www.reddit.com/r/Starfield/comments/1dksc88/am_i_crazy_to_want_a_docking_minigame/) | Reddit-Forum | Wunsch nach optionalem Andock-Minispiel + weicher Magnet-Fangzone („hardware twists ship into lock“). |
| D5 | [r/HeatSignature – Stealth Pod Docking](https://www.reddit.com/r/HeatSignature/comments/em2q0c/how_do_i_board_a_ship_with_this_spherical_shield/) | Reddit-Forum | Ballistisches „Cold-Coast“-Andocken ohne aktiven Schub durch Sensor-Ringe. |
| D6 | [r/amiga – Story of Ports of Call](https://www.reddit.com/r/amiga/comments/1lhy1mt/the_story_of_ports_of_call/) & [Amiga.org Forum](https://forum.amiga.org/index.php?topic=25662.0) | Forum / Retro | Befriedigung beim manuellen Hafen-Einparken vs. Schlepper-Komfort; Anti-Tedium-Warnung im Lategame. |
| D7 | [Space Station 14 – SharedDockingSystem.cs](https://github.com/space-wizards/space-station-14/blob/71da0ae102b41d154a2b7e67662bf3cedce644c5/Content.Shared/Shuttles/Systems/SharedDockingSystem.cs) & [MoverController.cs](https://github.com/space-wizards/space-station-14/blob/71da0ae102b41d154a2b7e67662bf3cedce644c5/Content.Server/Physics/Controllers/MoverController.cs) | Open-Source C# | 15°-Toleranz, gegenseitige Port-Ausrichtung & Zero-Overshoot-RCS-Bremsimpuls. |
| D8 | [KSP – Docking Port Alignment Indicator](https://spacedock.info/mod/543/Docking%20Port%20Alignment%20Indicator) & [Docking Alignment Display](https://spacedock.info/mod/4512/Docking%20Alignment%20Display) | Mod / UX | Ein-Instrument-Anzeige mit Ziel-Relativgeschwindigkeits-Indikator. |
| D9 | [Zendir – Docking Adapter & Alignment Software](https://docs.zendir.io/API/Components/Docking-Adapter) | Aerospace-Doku | Exakte Formeln für `AxisAngle`, `LateralOffset`, `AxialRange` und `ImpactForce`. |
| D10 | [Godot Issue #121086](https://github.com/godotengine/godot/issues/121086) | Engine-Issue | Bestätigter Godot-4.7-Bug bei `get_velocity_at_local_position()` mit benutzerdefiniertem `center_of_mass`. |
