# 06 – Nahtloser Dach-Zoom, Dual-Steuerung (Innenraum ↔ Flug) & BG3-Identitäts-UX

**Referenzspiele:** *Heat Signature*, *Starsector*, *Cosmoteer*, *Baldur's Gate 3*, *Cyberpunk 2077*  
**Kernprinzip:** Ein flüssiges, frustfreies Spielgefühl beim Wechsel zwischen **Innenraum-Wusel** und **Weltraum-Flug** – sowie ein moderner, sauber entkoppelter Charakter-Generator.

---

## 1. Nahtloser Dach-Übergang („Reinzoomen = Innenraum, Rauszoomen = Dach drauf & Fliegen“)

### Visuelle & Technische Mechanik in Godot 4
1. **Schiffs-lokaler Szenenbaum:**
   * `ShipEntity (Node2D)` bewegt und dreht sich in Sektor-Koordinaten.
   * Darunter hängen zwei Geschwister-Layer:
     * `InteriorRoot (Node2D)`: `TileMapLayer`, Kisten, Bots, Passagiere, Konsolen, Captain – alles arbeitet ausschließlich in **lokalen Schiffs-Koordinaten** (`0..W, 0..H`), sodass Wusel-Bots und Drag-&-Drop problemlos funktionieren, *während* das Schiff fliegt!
     * `RoofHullLayer (Node2D)`: Saubere Außenhülle / Dach-Paneele + Navigationslichter + Triebwerks-Plumes.
2. **Stufenloser Dach-Crossfade über `Camera2D.zoom`:**
   * **`zoom >= 1.35` (Innenraum-Modus / Deck-View):** `RoofHullLayer.modulate.a = 0.0` (komplett ausgeblendet, voller Zugriff auf Räume, Bots, Kisten & Konsolen).
   * **`0.85 < zoom < 1.35` (Übergangszone):** Sanfter linearer Alpha-Blend (`0.0 → 1.0`) + optionaler kurzer Scanline-Wisch-Effekt beim Schließen/Öffnen des Dachs!
   * **`zoom <= 0.85` (Flug- & Sektor-Modus):** `RoofHullLayer.modulate.a = 1.0` (Dach geschlossen, Außenhülle sichtbar, Sensor-Blase & Sektor-Kontakte aktiv). Ab `zoom <= 0.35` blendet das Schiff zusätzlich in ein klares taktisches Sektor-Symbol über.
   * **Optionaler „Röntgen-Blick“ (`Tab`):** Hält das Dach bei mittlerem Zoom temporär halbtransparent (`alpha = 0.25`), falls der Spieler beim Fliegen gleichzeitig einen Blick in den Frachtraum werfen will.
3. **Anti-Motion-Sickness-Kamera:**
   * Im Innenraum (`zoom >= 1.35`) rotiert die `Camera2D` sanft mit `ShipEntity.rotation` mit → das Schiff liegt zum Kistenschieben **immer bequem waagerecht**, auch wenn der Pilot-Bot draußen Kurven fliegt!
   * Beim Rauszoomen (`zoom < 1.0`) richtet sich die Kamera sanft auf `rotation = 0` (Sektor-Nord) aus.

---

## 2. Beste Steuerungs-Ergonomie: Autopilot / Pilot-Bot vs. Handsteuerung

Aus `r/starsector` ([Autopilot-Diskussion](https://www.reddit.com/r/starsector/comments/1ke7ybh/how_do_you_feel_about_autopilot/)) und *Cosmoteer*/*Heat Signature* ergibt sich ein klares Ideal: **Beide Spielstile müssen erstklassig sein** – Autopilot/Pilot-Bot für entspanntes Crew-Management (verlässlich & kompetent), Handsteuerung für Manöver-Vorteile (enge Verfolgungen, manuelles Andocken, Panik-Ausweichen).

### Kontextsensitive Standard-Belegung („Zero-Friction Seam“)

| Eingabe | **Nah-Zoom: Innenraum (Dach offen)** | **Weit-Zoom: Flug / Sektor (Dach zu)** |
| :--- | :--- | :--- |
| **Mausrad** | Zoom rein/raus (öffnet/schließt Dach nahtlos) | Zoom rein/raus (öffnet/schließt Dach nahtlos) |
| **`W / A / S / D`** | Captain im Schiff bewegen *(oder Kamera pannen, umschaltbar in Optionen)* | **Sofortige Handsteuerung (Manual Helm):** Schub vor/zurück + Drehen *(bricht Autopilot automatisch ab, sobald gedrückt!)* |
| **`Q / E`** | Quick-Slot / Interagieren | **Seitliches RCS-Strafen** (perfekt für manuelles *Ports-of-Call*-Docking!) |
| **Linksklick (`LMB`)** | Einzel-Auswahl, Kisten Drag-&-Drop, Konsolen-Panel; **`LMB`-Ziehen = RTS-Auswahlrahmen (Box-Select)** für Crew & Bots! | Kontakte/Stationen/Patrouillen inspizieren (zeigt *Starsector*-Sensor-Ring & Scan-Reichweite!) |
| **`Strg+1..4` / `1..4`** | **RTS-/Syndicate-Squad-Gruppen** speichern & anwählen (mit Kopf-Badge `[1]`–`[4]` + Squad-Haltung `AUTO / WACHE / ENTERN / OVERDRIVE`) | Direktzugriff auf Squad-Status im HUD (Doppelklick zoomt direkt ins Schiff zum Squad!) |
| **Rechtsklick (`RMB`)** | Geh-/Formations-/Trage-/Arbeitsbefehl an ausgewählten Captain oder kompletten RTS-Squad | **Pilot-Bot- / Autopilot-Kurs setzen:** Zeichnet cyanfarbene Flugroute zum Zielpunkt/Ort → Pilot-Bot fliegt selbstständig los! |
| **`Leertaste`** | Taktische Pause (wie *FTL* / *Cosmoteer*) | Taktische Pause / Befehle in Ruhe planen |
| **`Tab`** | Kurz rausspähen (Sensor-HUD) | Dach-Röntgenblick ein/aus |
| **`R`** | — | **Autopilot / Pilot-Bot wieder aufnehmen** (zurück auf aktive Kurslinie) |

### Zwei wählbare Handsteuerungs-Profile (in Optionen umschaltbar)
1. **Standard – „Cursor-Steer“ (*Starsector* / *Heat Signature*):** Schiff dreht sanft Richtung Mauszeiger, `W` = Hauptschub, `S` = Bremsen, `A/D` = Strafen. Extrem einsteigerfreundlich!
2. **Simulation – „Direct RCS“ (*Ostranauts* / *Ports of Call*):** `W/S` = Schub, `A/D` = Rotation, `Q/E` = Seitenschub, echter Trägheitsdrift (mit optionalem Flug-Assistenten). Ideal für Andock-Puristen!

> **Pilot-Bot-Regel:** Sitzt ein **Pilot-Bot** am Steuer (oder ist eine Nav-KI installiert), fliegt das Schiff gesetzte `RMB`-Kurse selbstständig ab – inkl. `CoM`-Drift-Ausgleich und Kollisions-Ausweichen. Du kannst entspannt zuschauen **oder** reinzoomen, Kisten verstecken und Passagiere bändigen, während das Schiff weiterfliegt! Sitzt *niemand* am Steuer (z. B. weil der Pilot-Bot gerade ein Feuer löscht!), treibt das Schiff träge weiter und warnt im HUD (`[HELM UNMANNED – DRIFTING]`).

---

## 3. Charakter-Generator UX: Lehren aus *Baldur's Gate 3* vs. *Cyberpunk 2077*

Aus [r/cyberpunkgame](https://www.reddit.com/r/cyberpunkgame/comments/1vxedqi/really_wish_your_voice_didnt_determine_what/) und [r/BaldursGate3](https://www.reddit.com/r/BaldursGate3/comments/1kmwz9a/how_do_you_think_other_character_creators_stack/) ist die wichtigste UX-Regel eindeutig:

* **Was *Cyberpunk 2077* falsch gemacht hat:** Die Stimmenwahl hat heimlich die Pronomen festgelegt – Spieler mit androgynem/femininem/maskulinem Mix waren sofort frustriert.
* **Was *Baldur's Gate 3* vorbildlich gelöst hat:** **Vollständige Entkopplung** aller Ausdrucks-Dimensionen:
  1. **Spezies / Chassis** (`Mensch`, `Keth`, `Veylan`, `Silt`, **`Voll-Roboter / Autonome Einheit`**)
  2. **Körpertyp / Silhouette** (`Typ A`, `Typ B`, `Androgyn / Femboy`, `Alien-Schwer`, `Robotisch`)
  3. **Aussehen / Stil-Preset & Haar-/Akzentfarben** (z. B. Blauhaariger Femboy, Neo-Punk, Sleek Cyborg, Blank-Chrome-Android – keine Zwangsbindung an Körpertyp!)
  4. **Stimme / Klangprofil** (`Weich`, `Neutral`, `Tief`, `Synth-Vocoder`, `Stumm/Text-Beep`)
  5. **Pronomen / Anrede** (`er/ihm`, `sie/ihr`, `dey/deren`, `neutral (nur Name/Rang)`, **`Frei anpassbar`**) – sauber als Grammatik-Tokens im Dialog-System implementiert (`{nom}`, `{acc}`, `{dat}`, `{poss}`, `{title}`), komplett unabhängig von Körper & Stimme!
