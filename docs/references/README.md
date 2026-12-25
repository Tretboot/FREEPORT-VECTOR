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

## 5. Neue Visions-Mockups – Form Follows Function & Char-Gen (`vision_mockups/`)

Per Nano Banana erzeugte Weiterentwicklungen (Low-End Tactical Cyberpunk × 90er-Anime, 1080p–4K-HUD & weites Strategic Zooming):

| Datei | Zweck & dargestellte Features |
| :--- | :--- |
| `vision_mockups/style_a_clean_neo_anime_roof_zoom.jpg` | **Stil-Option A (Clean Neo-Tokyo Cel-Anime):** Keine Brauntöne! Titan-Weiß-Hülle mit Cyan-Holo-Scanline-Dach-Übergang, kühle Schieferblau-Decks, farbcodierte Bots, Pilot-Bot-Kurslinie & Frosted-Indigo-HUD. |
| `vision_mockups/style_b_minimal_vector_tactical_zoom.jpg` | **Stil-Option B (Minimal Vector-Blueprint Tactical):** Maximal „Form Follows Function“ (*Mini Motorways* × *Heat Signature* × *FTL*): eisweiße Architektur-Decks, halbtransparente Dach-Silhouette beim Rauszoomen, minimalistische bunte Bots, gestochen scharfe 4K-Vektoren & rote Scan-Kegel. |
| `vision_mockups/style_c_clean_chargen_femboy_robot.jpg` | **Clean Neo-Anime Charakter-Generator:** Blauhaariger Femboy-Captain im cleanen Frosted-Navy/Cyan-UI, komplett entkoppelte BG3-Identität (`Body`, `Pronouns`, `Voice`, `Arms`), plus `AUTONOMOUS ROBOT`-Chassis-Toggle (`-3 CHARISMA / +20 MOD CAP`). |
| `vision_mockups/vision_01_tactical_zoom_cyberpunk_style.jpg` | *(Früherer Entwurf – brauner/dreckiger)* Tactical Zoom & Sensor-Blase im dunklen Rost-Cyberpunk-Stil. |
| `vision_mockups/vision_02_char_generator_multi_arm_cyberware.jpg` | *(Früherer Entwurf – brauner/dreckiger)* Charakter-Generator mit 4-Arm-Keth & Cyberware-Loadout. |
