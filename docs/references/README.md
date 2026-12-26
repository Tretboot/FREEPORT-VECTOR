# Visuelle Referenzen & Stilanker – FREEPORT VECTOR

Alle ursprünglichen Dateien aus dem Projektstart wurden vollständig erhalten und nach ihrer Funktion getrennt:

## 1. Finale 16-Bit- / 90er-Anime-Stilanker (`style_anchors/`)

Diese drei Bilder sind die verbindliche visuelle Referenz für Palette, Pixel-Proportionen, Beleuchtung, UI-Rahmen und Charakter-Portraits (*Cowboy Bebop* / *Ghost in the Shell* × 16-Bit-Pixel-Art):

| Datei | Originalname | Rolle & Kerninhalte |
| :--- | :--- | :--- |
| `style_anchors/anchor_01_ship_cutaway_wusel_scan.jpeg` | `Gemini_Generated_Image_43191181babb8044.jpeg` | **Schiffsinneres & Wuselfaktor + Außen-Scan:** 2D-Top-Down-Cutaway (Maschinenraum, Frachtraum, Passagierkabine, Cockpit, Geheimraum hinter Falschwand), kleine Bots, Protokolldroide + Undercover-Pirat, Außen-Container mit Scan-Schatten vor Patrouillen-Kegel, Captain-Rook-90er-Anime-Portrait & 16-Bit-Bottom-HUD. |
| `style_anchors/anchor_02_docking_collar_exchange.jpeg` | `Gemini_Generated_Image_43191181babb8044 (1).jpeg` | **Freiraum-Docking & Enter-/Deal-Szene:** *MV Kestrel-7* über Docking-Collar gekoppelt an *Black-Market Cruiser*, versiegelte Schotts, bewaffnete Wachen/Sicherheits-Bots, Top- und Bottom-HUD-Leisten, Trümmerfeld-Kontrast. |
| `style_anchors/anchor_03_spaceport_bar_dialogue.jpeg` | `Gemini_Generated_Image_43191181babb8044 (2).jpeg` | **Raumhafen-Bar & Dialog-UI (*Rostige Düse*):** 90er-Anime-16-Bit-Interieur, Captain & Fixer mit Zigarette, Barkeeper-Droide, CRT-Bounty-Boards, vernieteter Metall-Dialograhmen mit 90er-Anime-Portrait und nummerierten Dialogoptionen. |

## 2. Ältere Entwürfe / Mechanik-Konzepte (`archive_drafts/`)

Diese Bilder stammen aus der Phase vor dem finalen 16-Bit-Pixel-Art-Stilwechsel. Sie sind **nicht** stilprägend für Pixel-Art/Rendering, bleiben aber als klare Gameplay- und HUD-Funktionsreferenz erhalten:

| Datei | Originalname | Rolle & Nutzwert |
| :--- | :--- | :--- |
| `archive_drafts/draft_01_space_com_drift_jettison.jpeg` | `Gemini_Generated_Image_39df65dabad252ba.jpeg` | **Mechanik-Referenz (Vektor-/Illustrations-Entwurf):** Zeigt Schwerpunkt-Drift (`CoM DRIFT +4.2° STARBOARD`), automatische RCS-Kompensation (`RCS COMPENSATE: 68%`), Mag-Clamp-Jettison im Vorbeiflug (`CARGO POD 01/02`) Richtung Kurierschiff und Patrouillen-Scan-Kegel im Trümmerfeld. |

## 3. Dokument-Archiv (`../archive/`)

| Datei | Originalname | Hinweis |
| :--- | :--- | :--- |
| `../archive/freeport_vector_addendum_16bit_mechanics_v1_draft.md` | `freeport_vector_erweiterte_mechaniken_16_bit_art_direction.md` | Frühere Version des Addendums. Durch `../gdd/freeport_vector_addendum_16bit_mechanics.md` (ursprünglich `... (1).md`) erweitert um Konsolen-Detail-Panels, Trägheitsdämpfer-Sabotage und Untergrundclub *Keller 7*. Bewahrt zusätzlich die älteren Nano-Banana-Prompts für Sprite-Sheet & WC2-CRT-Funkdialog. |

## 4. Kuratierte Master-Palette (`palette/`)

Die feste 16-Bit-Farbpalette wurde direkt aus den drei Stilankern (`style_anchors/`) abgeleitet und liegt unter `palette/` als JSON, GIMP/Aseprite `.gpl` und visuelle Swatch-PNG vor (siehe `tools/extract_palette.py` und `docs/architecture/art_and_asset_pipeline.md`).

## 5. Visions-Mockups & Stil-Exploration (`vision_mockups/`)

> **Vollständiges Bewertungs- & Lock-Protokoll:** Siehe [ART_DECISION_LOG.md](ART_DECISION_LOG.md) (dokumentiert exakt, was eingelockt, verworfen oder noch in Abstimmung ist).

| Datei | Zweck & Status |
| :--- | :--- |
| `vision_mockups/style_c_clean_chargen_femboy_robot.jpg` | **EINGELOCKT (Charakter- & UI-Vorlage):** Clean Neo-Anime Charakter-Generator mit blauhaarigem Femboy-Captain, BG3-entkoppelter Identität & `AUTONOMOUS ROBOT`-Switch. |
| `vision_mockups/style_d_asymmetric_wc4_lego_syndicate_ship.jpg` | **NEU (2026-12-26) – Asymmetrisches WC3/4 × LEGO-Space × Syndicate-RTS-Schiff:** Süßer A+B-Hybrid, seitliches Cockpit, vordere Mandibles, *Wing-Commander-4*-Streifen, *Syndicate*-4er-Squad-HUD, RTS-Box-Select & `[GRP 1]/[GRP 2]`. |
| `vision_mockups/style_e_crew_portrait_to_wusel.jpg` | **NEU (2026-12-26) – Crew-Roster Portrait → Wusel-Lesbarkeit:** Zeigt 4 charmante Crew-Archetypen (Blauhaariger Femboy, *Ghost-in-the-Shell*-Synthetik-Android, 4-Arm-Keth, *Shadowrun*-Fixer) inkl. sofort erkennbarer `1×/3×`-Top-Down-Wusel-Sprites. |
| `vision_mockups/style_a_clean_neo_anime_roof_zoom.jpg` | **Gute Teil-Basis (Stil A):** Clean Neo-Tokyo Cel-Anime, Titan-Dach mit Cyan-Holo-Scanline-Übergang. |
| `vision_mockups/style_b_minimal_vector_tactical_zoom.jpg` | **Allein zu abstrakt (Stil B):** Minimal Vector-Blueprint – liefert Taktik-Overlay & Performance-DNA für unseren A+B-Hybrid. |
| `vision_mockups/vision_01_tactical_zoom_cyberpunk_style.jpg` | **Verworfen (zu braun/illustriert):** Früherer Rost-Cyberpunk-Entwurf; nur Sensor-Blasen-Idee übernommen. |
| `vision_mockups/vision_02_char_generator_multi_arm_cyberware.jpg` | **Verworfen (zu braun/illustriert):** Früherer Char-Gen-Entwurf; nur 4-Arm-Tradeoff- & Overclock-Ideen übernommen. |
