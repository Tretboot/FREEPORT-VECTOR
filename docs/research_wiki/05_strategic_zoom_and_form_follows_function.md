# 05 – Strategic Zoom (1080p–4K), Sensor-Fog-of-War & „Form Follows Function“-Stil

**Referenzspiele:** *Supreme Commander*, *Cosmoteer*, *Factorio*, *Heat Signature*, *Cyberpunk 2077 (Low-End UI/Vibe)*  
**Kernanforderung:** Nahtloses, **sehr weites Herauszoomen** auf **1080p bis 4K** (und allem dazwischen), wobei Sichtweite und Detailgrad im All direkt von **Schiffsgröße & Sensor-Qualität** abhängen – kombiniert mit einem **rechen- und code-sparenden Grafikstil** für maximalen Wuselfaktor.

---

## 1. Warum ein festes `640×360`-Viewport für weites Herauszoomen NICHT reicht

In Phase 0 hatten wir vorläufig `640×360` mit `stretch/mode="viewport"` eingerichtet. Für ein reines Ein-Raum-SNES-Spiel ist das ideal – **aber sobald man sehr weit herauszoomen will (von einer einzelnen Frachtkiste bis zum halben Sternensystem!)**, stößt ein fixer `640×360`-Puffer hart an Grenzen:
* Bei `Zoom = 0.25×` schrumpft ein 16-px-Schiff auf `4×4` Pixel → unleserlicher Pixelbrei, selbst auf einem 4K-Monitor!
* Taktische Linien, Sensor-Ringe, Zielvektoren (`CoM`-Drift, Jettison-Flugbahn) und deutsche HUD-Texte werden bei niedriger Basis-Auflösung grobpixelig oder überladen den Bildschirm.

### Die sauberste Godot-4-Lösung: **Native Auflösung (`canvas_items`) + Semantic Zoom LOD**
* **Projekt-Einstellung (`godot_project/project.godot`):**
  * `viewport_width = 1920`, `viewport_height = 1080` (Referenz-Design-Auflösung)
  * `stretch/mode = "canvas_items"` + `stretch/aspect = "expand"`
  * **Ergebnis:** Auf **1080p, 1440p, Ultrawide und 4K** rendert Godot **nativ in voller Monitor-Schärfe**! Kein Blackbar-Letterboxing, gestochen scharfe HUD-Panels, saubere Vektor-Sensorringe und gleichzeitig knackscharfe `Nearest-Neighbor`-Pixel-Texturen für Schiffs-Tiles und Bots!

---

## 2. Drei-Stufen Semantic Zoom (*Supreme Commander* × *Cosmoteer* × *Heat Signature*)

Inspiriert von *Supreme Commander* und dem [r/godot Strategic-Zoom-Ansatz](https://www.reddit.com/r/godot/comments/1542n8k/one_of_the_things_i_like_the_most_in_my_game_is/) ersetzt stufenloses Herauszoomen überladene Minimaps und skaliert automatisch die Darstellung (**LOD = spart GPU & verbessert Lesbarkeit!**):

| Zoom-Stufe | `Camera2D.zoom` (bei 1080p) | Was gerendert wird | Rechenzeit-Vorteil („Form Follows Function“) |
| :--- | :---: | :--- | :--- |
| **Stufe 1: Innenraum / Wusel-Nah** | `2.0×` bis `4.5×` | Volle `16×16` Cutaway-Tiles, Bots, Kisten, Passagiere, Sprechblasen, Funken, `PointLight2D`-Konsolen. | Sichtfeld klein → Frustum-Culling blendet den fernen Sektor komplett aus. |
| **Stufe 2: Schiff & Nahbereich (Andocken / Abfang)** | `0.65×` bis `2.0×` | Ganzes Schiff inkl. Außen-Container, `CoM`-Vektor, RCS-Strahlen, angedockte Wracks/Kreuzer, Zoll-Scan-Kegel. | Mini-Sprechblasen & Kleindetails blenden aus (`alpha`-Fade); Bot-Farbpunkte bleiben klar lesbar. |
| **Stufe 3: Taktischer Sektor (Strategic Zoom)** | `0.12×` bis `0.65×` | Schiffsinneres blendet sauber auf **taktische Außenhülle + NATO/Sci-Fi-Vektor-Symbol** um; Sensor-Ring, Patrouillen-Kegel, Kurslinien, Wrack-Signale, Stationen & Planeten werden sichtbar! | **Massiver Performance-Boost:** Bei weitem Zoom muss das Innere fremder Schiffe gar nicht gerendert werden – nur leichte Vektor-Symbole & Radar-Ringe! |

---

## 3. Sensor-gebundene Sichtbarkeit beim Herauszoomen („Je besser die Sensoren, desto mehr sieht man“)

Herauszoomen darf sich **nie** künstlich gesperrt anfühlen (Kamera-Zoom ist immer frei!), **aber der Informationsgehalt draußen skaliert direkt mit Schiff & Sensoren**:

1. **Innen-Sicht (immer 100 %):** Dein eigenes Schiff + angedockte Schiffe (soweit nicht verriegelt/gescannt).
2. **Scharfe Sensor-Blase (`dist <= ship.sensor_strength`):**
   * Exakte Schiffsklasse, Transponder-ID, exakter Scan-Kegel, Geschwindigkeit, identifizierte Container & Wracks.
   * *Kleines Startschiff (Mk-I-Sensor, `900 m`):* Beim weiten Rauszoomen ist die scharfe Blase eng um dein Schiff; alles dahinter liegt im dunklen taktischen Radar-Nebel!
3. **Unklare Langstrecken-Pings (`sensor_strength < dist <= sensor_strength * 2.2`):**
   * Nur noch **rauschende Bernstein-Radar-Blips** („UNBEKANNTER KONTAKT – GROSSE SIGNATUR“) mit leichtem Positions-Jitter, abhängig vom gegnerischen `sensor_profile` (Transponder AN ist weiter sichtbar als Cold Running!).
4. **Dunkler Sektor-Nebel (`dist > ...`):**
   * Nur statische Navigations-Bojen / bekannte Planeten-Orbits auf dem dunklen Taktik-Gitter.
5. **Progression-Belohnung:** Größere Schiffe, **Sensor-Array-Upgrades**, ein **Pilot-/Sensor-Bot** oder das **Kiroshi-Optik-Implantat** vergrößern diese Blase dramatisch – herauszoomen wird so selbst zu einer fühlbaren Macht- und Upgrade-Fantasie!

---

## 4. Neuer Stil-Vorschlag: „Low-End Tactical Cyberpunk × 90er-Anime“ (Form Follows Function)

Warum dieser Stil **gleichzeitig geiler aussieht, weniger Code/Rechenzeit kostet und mehr Wusel erlaubt**:

* **Statt teurer, überdetaillierter Vollbild-Pixel-Malerei auf jedem Objekt:**
  * **Klare Funktions-Silhouetten:** Schiffs-Innenräume in gedämpftem Anthrazit-Stahl, Rost und dunklem Schiefer (`low visual noise` im Hintergrund), damit **aktive Elemente knallen**:
    * **Thermal-Bernstein (`#EAA832`)** = CRT-Terminals, Fracht-Hotspots, Warnungen, Radar-Pings.
    * **Cyber-Cyan (`#46B3C9`)** = Sensor-Ringe, Reaktor, Scanner-Kegel, Cyberware-UI.
    * **Cyberpunk-Karmesin/Neon-Rot (`#D93B32` / `#FF3B5C`)** = Sperr-Schotts, Wanted-Sterne, Undercover-Piraten, Overclock-Limit.
    * **Acid-Grün (`#4EA865` / `#9CE894`)** = Bot-OK, sichere Pfade, *Keller 7*-Akzente.
  * **Cyberpunk-2077-UI-DNA (abgeschrägte 45°-Ecken / Chamfered Panels):** In Godot 4 mit winzigen `StyleBoxFlat` / `Polygon2D` + 1-px-Scanline-Overlay **prozedural in Code** renderbar → **null** riesige UI-Texturen, 100 % scharf von 720p bis 4K!
  * **Nano Banana + Blender gezielt dort, wo es maximal wirkt:**
    * **Nano Banana:** Charakter-/NPC-Portraits (90er-Anime-Cyberpunk!), Planeten-Oberflächen/Sphären-Texturen, Hub-Hintergründe (*Rostige Düse*, *Keller 7*, *Fortuna Rex*) und Konzept-Mockups.
    * **Blender 5.3 (MCP + CLI):** Low-Poly-3D-Schiffe & Stationen für kurze Anflug-/Abfang-Sequenzen – **und** optional als Top-Down-Render-Pipeline für gestochen scharfe Außenhüllen-Sprites mit einheitlicher Beleuchtung!
