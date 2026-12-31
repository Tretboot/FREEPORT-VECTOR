# FREEPORT VECTOR — GemCraft UX Research, Intro-Style PBR Art Pass & Physics/Flight Vertical Slice Spec

Stand: 2026-12-31 · Erarbeitet per `/firecrawl` Recherche zur *GemCraft*-Reihe (*Chasing Shadows*, *Frostborn Wrath*) + abgestimmt auf das Pure-Blood-Spiel in `blood_project/` und das bestehende Godot-Design.

---

## 1. Firecrawl-Auswertung: Was *GemCraft* zum Goldstandard macht (und was wir besser machen)

### Quellen
- [The Stack — GemCraft: UI Analysis](https://wurb.com/stack/archives/6195)
- [Steam — GemCraft: Frostborn Wrath Keyboard Shortcuts](https://steamcommunity.com/app/1106530/discussions/0/1746771454426371192)
- [GemCraft Wiki — Chasing Shadows Loading Tips & Mechanics](https://gemcraft.fandom.com/wiki/Loading_Tips_(Gemcraft_Chapter_2))
- [CheatBook — Frostborn Wrath Synergies & Amplifier/Trap Meta](https://cheatbook.de/files/gemcraftfrostbornwrath.htm)
- [r/Gemcraft — QoL Suggestions](https://reddit.com/r/Gemcraft/comments/exemms/some_small_qol_suggestions) & [Unnamed Utility Mod (1-Key Combine & Cost Previews)](https://reddit.com/r/Gemcraft/comments/neyf1p/gccs_unnamed_utility_mod)
- [r/Gemcraft — Chasing Shadows Opinions](https://reddit.com/r/Gemcraft/comments/65wr8h/gemcraft_chasing_shadows_opinions_and_suggestions) & [Frostborn Wrath Discussion](https://reddit.com/r/Gemcraft/comments/emuc6p/gemcraft_frostborn_wrath_discussion_spoilers)
- [PlannedAllAlong — GemCraft: Frostborn Wrath Review](http://plannedallalong.blogspot.com/2024/12/gemcraft-frostborn-wrath.html)

### A. Bewährte *GemCraft*-Standards, die wir übernehmen (Sci-Fi-eigenständig übersetzt)
1. **Klare 3-Zonen-Raumaufteilung (sofortige Orientierung für TD-Veteranen):**
   - **Links — Vertikale Wellen-Steine (`Wave Timeline Rail`):** Aufsteigende Wellen-Karten mit Gegner-Archetyp, Anzahl, Schild/Panzerungs-Icon, Live-Countdown-Balken, **Klick / `[N]` = Welle früh rufen (+Credits-Bonus)** und **Provoke/Overcharge-Button** (Welle gezielt verstärken für mehr Beute/Credits!).
   - **Mitte — Maximale taktische Arena (`12×8` Frachtdeck ↔ nahtloser Raumflug):** Ruhiges, einheitliches 3D-PBR-Frachtdeck (Intro-Stil!) mit taktilen abgeschrägten Metall-Rahmen (*beveled frames*), Live-Reichweitenkreisen bei Hover und klarer Bau-Vorschau.
   - **Rechts — Kompaktes Kommando- & Modul-Dock:**
     - **Zeitsteuerung ganz oben:** `[SPACE]` Taktische Pause · `[Q]` `1× / 2× / 3×` Geschwindigkeit!
     - **Struktur-Palette (1-Klick + vertraute Hotkeys):** `[W]` Alloy-Barrikade · `[T]` Turret-Pod · `[R]` Boden-Falle (`Deck Trap`) · `[A]` Energie-Verstärker (`Amplifier`) · `[B]` Plasma-Fass/Ladung!
     - **Kompaktes 6-Slot-Modul-Rack** (statt leerem 12×3-Raster) für **4 optisch eindeutig unterscheidbare Waffen-Kerne** (Farbe **und** Geometrie!):
       - **Kryo-Kern (Eisblau, Hexagon):** Starke Verlangsamung (`-45 %` Speed) — brillant in Boden-Fallen am Airlock!
       - **Ketten-Lichtbogen-Kern (Elektrisch-Cyan, Blitz-Raute):** **Chain-Hit** springt auf 2–4 Gegner über (von Fans in *Frostborn Wrath* schmerzlich vermisst!).
       - **Panzerbrecher-Kern (Karmesin-Orange, Chevron):** Zerreißt schwere Panzerung (`HeavyGunner`) & hohes Crit-Potenzial!
       - **Bergungs-Siphon-Kern (Gold-Amber, Oktagon):** Generiert Bonus-Credits pro Treffer (Sci-Fi-Äquivalent zum beliebten *Mana-Leech*!).
     - **Ein-Tasten-QoL:** `[U]` Upgrade unter Cursor (inkl. Kosten-Vorschau!) · `[G]` Kombinieren/Mergen · `[C]` Ziel-Priorität zyklisch wechseln (`NAH` / `STARK` / `GEPANZERT` / `SCHNELL`) · `[X]` Verschrotten.
2. **Synergien zwischen Strukturen & Kernen:**
   - **Boden-Fallen (`Deck Trap`):** Gegner laufen *darüber* → weniger Roh-Schaden, aber **2,2× stärkere Spezial-Effekte** (Kryo-Slow am Eingang → Bergungs-Siphon dahinter → erhöhter Turret + Amplifier dahinter!).
   - **Verstärker (`Amplifier`):** Schießt nicht selbst, boostet aber Schaden, Reichweite & Spezial-Effekt **aller 8 angrenzenden Nachbarfelder** (und wiegt `1,4 t` im Schiffs-`CoM`!).

### B. Was *GemCraft*-Fans kritisieren — und wie wir es von Tag 1 lösen
| Kritikpunkt der Fans | Unsere Lösung in FREEPORT VECTOR |
|---|---|
| **Klick-Müdigkeit beim Kombinieren** (bis hin zu Pflicht-QoL-Mods) | **1-Klick-`[U]`-Upgrade** mit transparenter Kostenanzeige + kompaktes 6-Slot-Rack statt 36 leerer Felder. |
| **Undurchsichtige Kombinations-Reihenfolge-Mathe** | **100 % kommutatives, transparentes Kern-Merging** (A+B = B+A) + Live-Inspektor-Karte mit exaktem DPS, Reichweite, Effekt, Masse (t) & CoM-Delta. |
| **Unruhige/matschige Optik & Stilbruch** | Einheitliche **ComfyUI 3D-PBR Top-Down Assets im gerenderten Bloodshot-Intro-Look** (alle Kisten, Turrets, Fallen, Verstärker, Reaktor, Fässer im selben harten 90er-Sci-Fi-PBR-Stil über abgedunkeltem Deck-Boden). |
| **Flash-/Endgame-Lags** | Natives **Pure Blood 0.0.23** (`~1,5 MB`, 0 GC, deterministisch, Windows D3D12 + Linux `wgpu`). |
| **Immer dieselbe 1-Turm-Meta auf jeder Karte** | Kopplung an **Schiffsschwerpunkt (`CoM`)**, **Newtonschen Raumflug**, **Rigid-Body-Physik** (Explosionen & harte Landungen verschieben ungesicherte Fracht!) und **Druck-Schotten / Dekompression**. |

---

## 2. Einheitlicher Intro-PBR-Look, Physik & Godot-artiger Raumflug im Blood-Slice

1. **Cohesive 3D-PBR-Asset-Pass (lokales ComfyUI `FLUX.2 Klein 4B` + `BiRefNet V2`):**
   - Statt gemischtem PBR + flachem Cel-Shading rendern wir für `blood_project/assets/` fehlende Deck-Objekte (**Turret-Pod, Boden-Falle, Energie-Verstärker, Schmuggel-Tresor, Ballast-Block, Reaktor-Kern**) im exakt gleichen harten industriellen 3D-PBR-Stil wie `deck_dirty.png` & `crate_alloy.png` — plus eine leicht abgedunkelte, kontrastberuhigte Deck-Variante, damit Kisten, leuchtende Kerne, Laser und Gegner sofort hervorstechen!
2. **Echte 2D/2.5D-Rigid-Body-Physik im Frachtraum (`fv_sim/physics.blood`):**
   - **Physik-Partikel & Trümmer (`DebrisBody`):** Explosionen, Laser-Treffer und Hüllen-Schweißen schleudern funkende Metall-Trümmer mit Geschwindigkeit, Reibung, Spin und Wand-Abprall über das Deck!
   - **Kisten-Impuls & G-Kraft-Ruckler (`CrateJolt`):** Harte Flug-Manöver, unbalancierte Starts oder nahe Plasma-Detonationen geben losen Kisten echten Impuls (sichtbares Rutschen/Wackeln + physikalisches Verschieben ins Nachbarfeld bei Überlast)!
3. **Godot-artiger Sektorflug + nahtloser Zoom (`fv_sim/flight.blood` + `app/render_flight.blood`):**
   - Stufenloser Zoom (`Mausrad` / `[Z]`):
     - **`0.00..0.55` (`Interior_LOD0`):** Offenes 12×8-Frachtdeck + Panoramafenster + GemCraft-UI.
     - **`0.55..1.15` (`SectorFlight_LOD1`):** Dach schließt mit **Cyan-Holo-Sweep** → **echter 2D/2.5D Newtongscher Raumflug wie im Godot-Build!** `WASD` Schub & Drehung (beeinflusst von deinem Live-`CoM`!), `[R]` Zero-Overshoot-RCS-Bremse, dynamischer Triebwerksstrahl, Kestrel Station mit Andock-Kragen + `VREL / VCRS / BRG`-Andock-Telemetrie, patrouillierende Schiffe & Andocken `[E]`!
     - **`1.15..1.60` (`PlanetGlobe_LOD1b`):** 3D-Planeten-Globus (*Vespera-IV*) mit drehbarem Landepunkt.
     - **`1.60..2.00` (`StarSystem_LOD2`):** Sonnensystem-Karte mit Autopilot-Kurs (und während des Flugs jederzeit zurück in `LOD0` zoomen!).
4. **Deployable Linux x86-64 Paket (`freeport-vector-linux-x86_64.tar.gz`):**
   - Cross-Emit / Container-Build der Linux-x86-64-Binary (`pkg/ui` Wayland/X11 + `libwgpu_native.so` gebündelt + `assets/` + `run.sh`), direkt versandfertig für Linux-Tester!
