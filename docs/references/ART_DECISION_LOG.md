# FREEPORT VECTOR – Art Direction & Mockup Decision Log

> **Pflichtlektüre für alle künftigen Agenten & Artists:** Diese Datei dokumentiert exakt, wie jedes Referenzbild und Mockup vom Projektleiter bewertet wurde, **was verbindlich eingelockt ist** und **welche Stilrichtungen bewusst verworfen wurden**. Nichts aus dieser Historie wird gelöscht – neue Entscheidungen werden chronologisch ergänzt.

---

## 1. Verbindliche Stil-Locks (Aktueller Stand: 2026-12-26)

| Bereich | Status | Verbindliche Leitlinie |
| :--- | :---: | :--- |
| **Charakter- & Portrait-Stil** | **EINGELOCKT** | **Clean Neo-Anime** (`style_c_clean_chargen_femboy_robot.jpg` & `style_e_crew_portrait_to_wusel.jpg`): Klare Cel-Linework, kühles Frosted-Navy-UI, charmante/attraktive Figuren mit Persönlichkeit (inkl. blauhaariger Femboy, *Ghost-in-the-Shell*-Synthetik-Android, 4-Arm-Aliens, Neo-Noir-Fixer), volle Haar-/Gesichts-/Körper-Anpassung + BG3-entkoppelte Pronomen. |
| **Wusel-Wiedererkennbarkeit** | **EINGELOCKT** | Jedes Crewmitglied & jeder NPC muss im Top-Down-Wusel-Sprite **sofort erkennbar** bleiben (4-Layer-Modulsystem: Körper + Arm-Typ + Outfit-Akzent + markante Haarfarbe/Visier/Spine-Port) + prozeduraler **NPC-Random-Generator** für Passagiere, Bar-Gäste, Zöllner & Piraten. |
| **Farb- & Licht-DNA** | **EINGELOCKT** | **Keine dreckigen Brauntöne / kein Matsch-Rost!** Tiefe kühle *Blade-Runner*-/*Syndicate*-Schatten (Mitternachtsblau/Anthrazit-Schiefer `#0D1424`–`#222D44`), sauberes Titan-Hellgrau/Stahlblau für Hüllen (`#CDD8E3`), gekoppelt mit **Farb- & Lichtakzenten im Geiste von *Wing Commander III & IV*, *Blade Runner* & *Shadowrun*** (warmes Gold-Bernstein `#F2B134`, elektrisches Cyan `#22E3FF`, Neo-Noir-Magenta/Karmesin `#FF3E8A` / `#E63956`). |
| **Perspektive & Zoom** | **EINGELOCKT** | **2D Top-Down mit leichtem Zelda-3/4-Wand-Fake** (wie Stil A/E, NICHT das schräge Iso von Stil D, das Türen/Räume verdeckt!). Perfekt für nahtloses Rauszoomen auf das 2D-Raumschiff im All (WASD / Maus / Controller). |
| **Schiffs-Architektur & Lackierung** | **EINGELOCKT** | Asymmetrische & vielfältige Schiffstypen inspiriert von **LEGO Futuron** (Weiß-Blau), **Classic Space**, **M:Tron**, **Space Police** & **Wing Commander 3/4** – inkl. **Schiff-Lackier-System** (eigene Farbstile) und **persistent sichtbaren Schäden** (Einschusslöcher, Brandflecken, kaputte Bots bleiben sichtbar bis repariert!). Spätere Roadmap: startbare Jäger & Trägerschiffe (inkl. Landen auf stark verteidigten Militär-Trägern). |

---

## 2. Bewertungs-Protokoll aller bisherigen Mockups & Referenzen

| Datei | Ordner | Bewertung durch Projektleiter | Konkrete Konsequenz fürs Projekt |
| :--- | :--- | :--- | :--- |
| `anchor_01..03` (16-Bit Pixel-Art) | `docs/references/style_anchors/` | **Grobe Grundlage / Start-Inspiration.** Gute Komposition & Gameplay-Ideen (Cutaway, Docking-Collar, Bar), aber als finaler Look nicht fixiert. | Bleiben als **Gameplay- & Szenen-Kompositions-Referenz** erhalten; Farbpalette wird cleaner & moderner weiterentwickelt. |
| `draft_01_space_com_drift_jettison.jpeg` | `docs/references/archive_drafts/` | **Mechanik-Referenz** (CoM-Drift, RCS-Düsen, Pod-Jettison). | Bleibt als reine **UI-/Physik-Referenz**. |
| `vision_01_tactical_zoom_cyberpunk_style.jpg` & `vision_02_char_generator_multi_arm_cyberware.jpg` | `docs/references/vision_mockups/` | **Verworfen (zu braun / schwer umsetzbar):** Zu viel Brauntöne/Rost, zu stark illustriert → Risiko, dass wir diesen Detailgrad im echten Godot-Spiel nicht konsistent halten können. | **Nicht als Art-Stil verfolgen.** Gute Ideen daraus (Sensor-Blase, 4-Arm-Tradeoff-Box, Cyberware-Cap-Balken) werden in den cleanen Stil übernommen. |
| `style_a_clean_neo_anime_roof_zoom.jpg` | `docs/references/vision_mockups/` | **Gute Richtung (Teil 1 des Ziel-Mixes):** Viel cleaner, keine Brauntöne, toller Holo-Scanline-Dach-Übergang & klares Titan-Dach. | Bildet die **Detail- & Material-Basis** für unseren A+B-Hybrid. |
| `style_b_minimal_vector_tactical_zoom.jpg` | `docs/references/vision_mockups/` | **Etwas zu abstrakt allein (Teil 2 des Ziel-Mixes):** Super sauber, extrem 4K-lesbar & performant, aber pur zu minimalistisch/kühl. | Bildet die **Taktik-Overlay-, Sensor-Ring- & Performance-Basis**; im Innenraum aber mehr greifbare Struktur wie in Stil A. |
| `style_c_clean_chargen_femboy_robot.jpg` | `docs/references/vision_mockups/` | **SEHR GUT – EINGELOCKT!** Charakter (blauhaariger Femboy), cleaner Look & BG3-entkoppelte Optionen überzeugen voll. | **Verbindliche Vorlage** für Charakter-Generator, Portraits & UI-Rahmen (erweitert um volle Frisur-/Haar-/Gesichts-/Körper-Anpassung & *Ghost-in-the-Shell*-Androiden). |
| `style_d_asymmetric_wc4_lego_syndicate_ship.jpg` | `docs/references/vision_mockups/` | *Neu erstellt (2026-12-26) – wartet auf Bewertung.* | Testet den **A+B-Hybrid** auf einem **asymmetrischen LEGO-Space × Wing-Commander-3/4-Schiff** inkl. **RTS/Syndicate-Squad-Auswahl**. |
| `style_e_crew_portrait_to_wusel.jpg` | `docs/references/vision_mockups/` | *Neu erstellt (2026-12-26) – wartet auf Bewertung.* | Zeigt den 1:1-Übergang von **charmanten Neo-Anime-Portraits** (Femboy, *GitS*-Android, 4-Arm-Keth, *Shadowrun*-Fixer) zu sofort erkennbaren **Top-Down-Wusel-Sprites**. |
