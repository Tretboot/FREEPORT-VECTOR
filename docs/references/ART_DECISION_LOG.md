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
| `style_d_asymmetric_wc4_lego_syndicate_ship.jpg` | `docs/references/vision_mockups/` | **EINGELOCKT (Design & HUD-Komposition, NICHT schräge Iso-Kamera):** Asymmetrische Schiffs-Architektur, Squadron-Lackierung & linksseitige Squad-Karten übernommen – gerendert in sauberer **2D-Top-Down-Perspektive wie Stil A**. | Verbindliche Form- & HUD-Referenz für asymmetrische Schiffe & RTS-Squad-Karten im Top-Down-Mix A+D. |
| `style_e_crew_portrait_to_wusel.jpg` | `docs/references/vision_mockups/` | **EINGELOCKT!** Exakte 1:1-Wiedererkennbarkeit zwischen Clean-Neo-Anime-Portraits und 1×/3×-Top-Down-Wusel-Sprites bestätigt. | Verbindliche Vorlage für unser modulares Paperdoll-Portrait- & Wusel-Sprite-System ab Meilenstein 2. |

---

## 3. Verbindliche Asset- & Technik-Locks (ab Meilenstein 2, 2026-12-26)

| Bereich | Status | Verbindliche Pipeline |
| :--- | :---: | :--- |
| **Typografie / Fonts** | **EINGELOCKT** | SIL-OFL Geometrische Sci-Fi-Fonts (`Chakra Petch` Display/UI + `Rajdhani` Condensed + `JetBrains Mono` Telemetrie) gebündelt in `godot_project/assets/fonts/` mit sauberem Linear/Antialiased-Rendering (`default_texture_filter=1`). |
| **Schiffe & Tilesets** | **EINGELOCKT** | **Hybrid-Tileset + Hero-Sektor-Sprites:** Modulare Nano-Banana-Tiles (Deck, Zelda-3/4-Wände, 45°-Außenhüllen-Panzerplatten, Triebwerke, Props) + Echtzeit-Livery-Shader & Cyan-Holo-Roof-Sweep-Shader für beliebige/Frankenstein-Schiffe + freigestellte Sektor-Sprites (Korvette, Station, Wrack, Fortuna Rex). |
| **Charakter-Portraits** | **EINGELOCKT** | **Modulares Paperdoll-Layering:** Freigestellte transparente Nano-Banana-Layer (Körper/Spezies + austauschbare neutral-schattierte Frisuren + Visiere/Cyber-Augen/Extra-Arme) mit Echtzeit-Cel-Tint-Shader für Haar- & Outfit-Farben + echte Top-Down-Wusel-Sprites. |

---

## 4. Art- & Scale-Erweiterung (2026-12-28 — Raumschiff-/Stations-Scale, 3D-Interior-Props & Animierte Portraits)

| Bereich | Status | Verbindliche Pipeline |
| :--- | :---: | :--- |
| **Spielerschiffe & Legacy-NPCs** | **EINGELOCKT** | 4 neue Blender-5.3-Hüllen (`sc_wren_1`, `sc_dart_viper`, `mv_kestrel_7` asymmetrisch, `fv_albatross_heavy`) mit 3D-Normal-Map-Ink + Normal Maps. Frühere Schiffs-Modelle bleiben als NPC-Frachter & SOS-Wracks (`npc_*`) im Sektor erhalten. |
| **Monumentale Raumstationen & Planeten** | **EINGELOCKT** | Echter Sektor-Scale: Stationen (`2200–2650 px`), Kapital-Wracks (`1380 px`) & Planeten (`3600–4200 px`) überragen Spielerschiffe deutlich; Blender-5.3-Megastrukturen inkl. 3D-Normal-Maps (`render_sector_megastructures.py`) + 4 System-Planeten (`generate_planets.py`). |
| **3D-Interior-Props & Ruhige Decks** | **EINGELOCKT** | Alle 21 Interior-Hero-Props, Frachtkisten & Schiffsmodule werden in Blender 5.3 mit 15°-Zelda-3/4-Kameraneigung + `#0B1220`-Ink + Kontaktschatten gerendert (`render_interior_props.py`); ruhige matte Stahl-Decks ohne Streifen-/LED-Unruhe, plus dezente Boden-Zonenbeschriftungen. |
| **Animierte Portraits & Pronomen-UX** | **EINGELOCKT** | 4 neue Nano-Banana-Basen (`Typ A/B/C/D` inkl. massigem Magnaten) mit RGB-Tint-Masken (`R`=Haar, `G`=Haut, `B`=Trim), eingeklapptem Pronomen-Drawer als Default & Live-Mimik/Blinzeln/4-Visem-Lip-Sync (`PortraitRenderer.gd`) für Dialoge, Rettungen & Planeten-Bars. |

---

## 5. v0.1.2-Erweiterung (2026-12-28 — Sektor-Identität, Bump-Mapping, Skurrile Crew-Spezies & Mimik v4)

| Bereich | Status | Verbindliche Pipeline |
| :--- | :---: | :--- |
| **Stations-Architektur & Sektor-Licht** | **EINGELOCKT** | Jedes Sternensystem erhält einen eigenen Stations-Stil + 3D-Normal-Map (`station_argus_foundry`, `station_nyx_spire`, `station_aegis_citadel`, `station_kestrel_hub`) sowie eigene `sector_theme`-Beleuchtung (Sonnenfarbe, Winkel, Hintergrundtönung, Sternpalette). |
| **Bump-Mapping & Schadens-Decals** | **EINGELOCKT** | Alle Spielerschiffe (`sc_wren_1`, `sc_dart_viper`, `mv_kestrel_7`, `fv_albatross_heavy`, `sv_vanguard_gunship`, `mv_leviathan_hauler`), Stationen und NPC-Schiffe nutzen `CanvasTexture` mit Tangent-Space-Normal-Maps; Hüllen- & Deck-Schäden nutzen normal-mapped Decals (`assets/sprites/damage/*{,_normal}.png`). |
| **Skurrile Crew-Spezies & Mimik v4** | **EINGELOCKT** | 3 neue Nano-Banana-Clean-Neo-Anime-Portraits (`body_tiny_tinkerer`, `body_giant_loader`, `body_holo_mystic`) mit unterschiedlich skalierten Deck-Wuseln (`0.68×` / `1.34×` / `1.04×`); `PortraitRenderer.gd` v4 nutzt pixelgenaue asymmetrische Gesichts-Anker + Live-Hautton-Sampling + weich gefiederte 3-Schicht-Masken + 5-Visem-Lip-Sync. |
