# FREEPORT VECTOR – Research Wiki & Balancing-Datenbank

> **Zweck:** Zentrale Wissensdatenbank für Entwickler und zukünftige Coding-/Design-Agenten. Enthält empirisch recherchierte Formeln, Balancing-Kurven, Community-Erfahrungen (Wikis, Reddit, Reviews, Dev-Blogs) und explizite **Anti-Patterns** aus unseren Referenzspielen – direkt übersetzt in umsetzbare Architektur- und Formel-Empfehlungen für *Freeport Vector*.

**Letzte Recherche-Runde:** 2026-12-25 (via Firecrawl Search, Scrape & Alexandria Reddit-Analysen)

---

## Inhaltsverzeichnis

| Datei | Schwerpunkt | Ausgewertete Referenzspiele |
| :--- | :--- | :--- |
| [01_sensors_stealth_smuggling.md](01_sensors_stealth_smuggling.md) | Sensor-Reichweiten-Formeln, Transponder, Schmuggel-Mathematik, Verstecke & Inspektions-Pacing | **Starsector**, **Contraband Police**, **Prison Architect** |
| [02_ship_physics_salvage_docking.md](02_ship_physics_salvage_docking.md) | Schub/Masse-Kurven, Schwerpunkt-Drift (`CoM`), Salvage-Ökonomie & UI-Frust-Fallen | **Cosmoteer**, **Ostranauts**, **Ports of Call** |
| [03_wuselfaktor_ai_performance.md](03_wuselfaktor_ai_performance.md) | Wuselfaktor-Skalierung (50–200+ Bots), Job-Prioritäten, Sleep-When-Idle, Godot-4-Performance | **Factorio (FFF #421)**, **Cosmoteer**, **RimWorld**, **Die Siedler** |
| [04_character_morphology_cyberware.md](04_character_morphology_cyberware.md) | Point-Buy-Balance für Extra-Arme/Aliens, Cyberware-Kapazitäts-Formeln & Overclock-Risiko | **Caves of Qud**, **Cyberpunk 2077 (2.0/2.1)** |
| [05_strategic_zoom_and_form_follows_function.md](05_strategic_zoom_and_form_follows_function.md) | Weites Herauszoomen (1080p–4K), Sensor-Fog-of-War, Semantic Zoom LOD & kostensparender Stil | **Supreme Commander**, **Cosmoteer**, **Heat Signature**, **Godot 4** |
| [06_dual_control_roof_zoom_and_identity_ux.md](06_dual_control_roof_zoom_and_identity_ux.md) | Nahtloser Dach-Übergang (Innenraum ↔ Flug), Pilot-Bot vs. Handsteuerung & entkoppelte BG3-Identität/Pronomen | **Heat Signature**, **Starsector**, **Cosmoteer**, **Baldur's Gate 3**, **Cyberpunk 2077** |
| [07_scifi_aesthetics_syndicate_rts_and_modular_ships.md](07_scifi_aesthetics_syndicate_rts_and_modular_ships.md) | Neo-Noir-Farbtheorie ohne Braun, *Wing Commander 3/4* × *LEGO Space* asymmetrische Schiffe, *Syndicate*-RTS-Squads, *Shadowrun*-Fixer & *GitS*-Androiden | **Blade Runner**, **Wing Commander 3/4**, **Syndicate**, **Shadowrun**, **Ghost in the Shell**, **LEGO Space** |
| [08_docking_maneuvers_and_player_feedback.md](08_docking_maneuvers_and_player_feedback.md) | Manuelles vs. Schlepper-Andocken, Zero-Overshoot-RCS, PD-Controller, 3-Werte-Telemetrie (`VREL`/`VCRS`/`BRG`), Cold-Coast & Spieler-Feedback aus Foren | **Ports of Call**, **Ostranauts**, **Heat Signature**, **Space Station 14**, **KSP (DPAI)**, **Elite Dangerous**, **Starfield** |

---

## Schnell-Cheatsheet: Bewährte Kernformeln für *Freeport Vector*

| System | Empfohlene Formel | Herkunft & Begründung |
| :--- | :--- | :--- |
| **Sensor-Erkennung** | `detect_dist = observer.sensor_strength + target.sensor_profile` | *Starsector*-Wiki: einfach, additiv, sofort im HUD visualisierbar (3 gebogene Warnlinien / Sensor-Ring). |
| **Schiffs-Topspeed (`T/m`)** | Linear bis `v_knee` (`v = k * T/m`), darüber gedämpft (`v = c * (T/m)^0.24`) | *Cosmoteer* (empirisch): Abwurf schwerer Außen-Container bringt sofort fühlbaren Speed-Schub, aber Triebwerk-Spam sprengt nicht das Spiel. |
| **Schmuggel-Tarnung** | **Deterministisch** (100 % Schutz vor Vorbeiflug-Scans) solange `hidden_void_ratio <= 0.15` oder Scan-Schatten aktiv; bei Boarding: Scan-Zeit skaliert mit `1 + legal_cover_crates * k` | Behebt *Starsector*-Spielerkritik („random RNG-Fails sind inexistent-wertlos“) + übernimmt *Starsector*-Deckfracht-Verdünnung physisch. |
| **Bot-Job-Auswahl** | `score = job.priority_weight / (1.0 + dist_tiles * 0.18)` + Event-getriebenes Pull-System | Behebt *Cosmoteer*-Cross-Ship-Task-Stealing & Global-Order-Cap. |
| **Cyberware-Kapazität** | `cap = base_cap + species_mod + engineering * 3 + shards`; Overclock erlaubt `+max_over` mit `-0.5 %` Ausdauer/HP & `+0.8 %` EM-Zoll-Signatur pro Punkt | Adaptiert aus *Cyberpunk 2077* (2.0/2.1 `24 + 3/Lvl` + *Edgerunner* `-0.5 % HP`). |
| **Extra-Arme-Balance** | `4 Arme = -4 Skillpunkte` am Start, `+100 %` Traglast (schwere 2-Mann-Container solo!), `+15 %` Zoll-Auffälligkeit, höhere Schutzanzug-Kosten | Adaptiert aus *Caves of Qud* (`Multiple Arms` = 4 MP + Ausrüstungs-Verdünnung). |

---

## Anti-Pattern-Blacklist (aus echten Spieler-Beschwerden in Foren/Reviews)

1. **Keine undurchsichtigen RNG-Schmuggelwürfel (*Starsector*-Kritik):** Wenn ein Spieler Geld und Schiffsplatz in ein Geheimfach investiert und es „zufällig trotzdem versagt“, ignorieren Spieler das Feature komplett und fliegen einfach weg. → **Bei uns:** 100 % deterministische Regeln + sichtbare Modifikatoren!
2. **Keine „Progress-Bar-Hölle“ (*Ostranauts*-Review 2026):** Minutenlang auf Balken für jedes Kabel, jede Tür und jedes Gespräch zu starren, tötet den Spielfluss. → **Bei uns:** Bots erledigen Routine-Arbeit autonom (Wuselfaktor); Spieler-Aktionen dauern 0,5–2 s oder nutzen knackige taktische Detail-Panels.
3. **Keine verschachtelten Sub-Inventare (*Ostranauts*-Review):** Kisten in Rucksäcken in Schränken sind Klick-Folter. → **Bei uns:** Flaches, physisches Tile-Grid mit 1-Klick-Drag-&-Drop und automatischer Bot-Logistik.
4. **Keine „unbemerkte“ Zerstörung oder unerreichbare Defekte (*Ostranauts*):** Reparatur-Ziele müssen immer erreichbar geprüft und destruktive Umbauten klar bestätigt werden.
5. **Kein Cross-Ship-Task-Stealing (*Cosmoteer*-Reddit):** Bots dürfen nicht quer durchs ganze Schiff für einen unwichtigen Job laufen, während neben ihnen ein Notfall brennt. → Distanz-Gewichtung + optionale Raum-Zonen.
6. **Kein ständiges Pro-Frame-Polling bei großen Crews (*Factorio FFF #421*):** Inaktive Geräte, sitzende Passagiere und schlafende Bots müssen ruhen (`process = false`) und eventbasiert aufwachen.

---

## Quellen-Verzeichnis (Zitations-Ledger)

| # | Quelle | Typ | Haupt-Erkenntnisse |
| :--- | :--- | :--- | :--- |
| S1 | [Starsector Wiki – Sensors](https://starsector.wiki.gg/wiki/Sensors) | Offizielles Wiki | Exakte Erkennungs-Formel (`strength + profile`), Transponder `+1000`, Go Dark `-50%/-75%`, Terrain-Modifikatoren. |
| S2 | [Starsector Wiki – Shielded Cargo Holds](https://starsector.wiki.gg/wiki/Shielded_Cargo_Holds) | Offizielles Wiki | Alte RNG-Scan-Formel & Konfiszierungs-Ratio (`illegal/total`). |
| S3 | [r/starsector – Shielded Cargo Holds Diskussion](https://www.reddit.com/r/starsector/comments/1eblrke/anyone_know_in_2024_whats_the_deal_with_shielded/) | Reddit-Forum | Spielerkonsens gegen RNG-Schmuggel; Wunsch nach 100 % verlässlicher Kapazitäts-Tarnung. |
| S4 | [r/starsector – How to be the sector's Ghost](https://www.reddit.com/r/starsector/comments/14qv4mt/how_to_be_the_sectors_ghost/) | Reddit-Forum | Kleine Schiffsklassen + niedriges Profil + Fluchtgeschwindigkeit als Kern-Schmuggel-Meta. |
| S5 | [Gamecritics – Ostranauts Review (Juli 2026)](https://gamecritics.com/gc-staff/ostranauts-review/) | Fach-Review | Stärken (Schrott→Schiff, 80er-Cockpit, Schulden-Druck) vs. Killer-Schwächen (Progress-Bars, Sub-Inventare, NPC-Bugs). |
| S6 | [Contraband Police Wiki – Contraband](https://contraband-police.fandom.com/wiki/Contraband) | Wiki | Versteck-Tiers (lose vs. verkleidet vs. Fracht), Hinweise/Tells, Strafe bei falschem Aufbrechen, 7-Sekunden-Bestechungsfenster. |
| S7 | [Prison Architect Wiki – Contraband](https://prisonarchitect.paradoxwikis.com/Contraband) | Wiki | Begrenzte Detektor-Abdeckung, Ärger/Widerstand bei Über-Durchsuchung, Informanten-Hinweise. |
| S8 | [r/Cosmoteer – Thrust, mass, speed](https://www.reddit.com/r/Cosmoteer/comments/1mqv4l1/thrust_mass_speed/) | Reddit-Benchmark | Empirische Stückweise-Formel (`v = 2.5*T/m` unter 80 m/s, darüber `35*(T/m)^0.24`). |
| S9 | [r/Cosmoteer – Crew Optimization](https://www.reddit.com/r/Cosmoteer/comments/1fzofqp/crew_optimization/) | Reddit-Forum | Cross-Ship-Task-Stealing durch zentrale Reaktor-Zuweisungen; Global-Orders/s-Cap auf Riesenschiffen. |
| S10 | [Factorio Friday Facts #421 – Optimizations 2.0](https://www.factorio.com/blog/post/fff-421) | Dev-Blog | Sleep-when-idle (`1.0 ms -> 0.025 ms`), Ref-Counted Radar-Buckets, gestaffelte Roboter-Updates. |
| S11 | [Caves of Qud Wiki – Multiple Arms](https://wiki.cavesofqud.com/wiki/Multiple_Arms) | Offizielles Wiki | Point-Buy-Kosten (`4`), lineare Aufwertungsformel (`7 + 3*lvl %`), Rüstungs-Verdünnung als natürlicher Tradeoff. |
| S12 | [Cyberpunk Wiki – Stats / Cyberware Capacity](https://cyberpunk.fandom.com/wiki/Cyberpunk_2077_Stats) & [Edgerunner Perk](https://cyberpunk.fandom.com/wiki/Edgerunner_(perk)) | Wiki | Kapazitäts-Formel (`24 + 3/Lvl` + Shards + Perks, Cap 450) & Overclock-Tradeoff (`-0.5 % HP`, `+0.1 % Fury` pro Punkt). |
| S13 | [r/godot – Strategic Zoom Showcase](https://www.reddit.com/r/godot/comments/1542n8k/one_of_the_things_i_like_the_most_in_my_game_is/) | Reddit-Dev | Supreme-Commander-Strategic-Zoom in Godot als Ersatz für überladene Minimaps. |
