# FREEPORT VECTOR – Erweiterte Mechaniken & 16-Bit Art Direction (Addendum)

**Bezug:** Ergänzung & Art-Direction-Update zu `freeport_vector_gdd.md`  
**Zielgruppe:** Antigravity / Neon 4 (Coding-Agent) & Nano Banana (Asset-Pipeline)

---

## 🎨 1. Art-Direction-Update: 16-Bit Pixel-Art × 90er-Sci-Fi-Anime

**Abkehr vom runden Cartoon-/Ghibli-Look:**  
Keine weichen, niedlichen Cartoon-Proportionen. Stattdessen setzen wir auf einen **kantigen, erwachsenen 16-Bit-Retro-Look** (inspiriert von SNES/Mega-Drive-Klassikern, *FTL*, *Into the Breach* und *Space Station 13*) kombiniert mit der schmuddeligen, melancholischen 90er-Anime-Ästhetik von **Cowboy Bebop** und **Ghost in the Shell**.

* **Sprite-Größe (Wuselfaktor-Optimierung):** Kleine, knackige Pixel-Sprites (**16×16** bis **24×24 Pixel** für Figuren und Bots). Weniger Pixel pro Figur bedeuten:
  * Deutlich weniger Animations-Aufwand (2–4 Frames pro Aktion reichen völlig).
  * **Hohe Dichte auf dem Bildschirm:** 20–30 wuselnde Bots + 20 Passagiere bleiben auf größeren Schiffen sauber lesbar.
  * Klare Silhouetten und Farbcodierung statt überladener Details.
* **Farbpalette:** Gedämpfte Industrie-Töne (Stahlgrau, Rostbraun, Öl-Blau, schmutziges Oliv) mit harten Neon-/CRT-Akzenten (Bernstein, Cyan-Scanner, Warn-Rot).
* **Portraits (Cockpit / Funk / Bar):** Scharfe 90er-Anime-Pixel-Portraits (z. B. 64×64 oder 96×96 px) mit harten Schatten, Zigarettenrauch, Cyber-Implantaten, müden Augen – *Cowboy Bebop*-Vibe statt Cartoon.

---

## 🛸 2. Außenhülle, Volumen-Check & Außen-Container

Diese vier Mechaniken nutzen direkt das bestehende `ShipGrid` und erweitern das Schmuggel-Gameplay um echte Raum-Physik und Taktik.

### 2.1 Volumen-Abgleich beim Außen-Scan („Warum ist das Schiff innen so klein?“)
* **Ablauf:** Bevor Zöllner andocken, fliegt eine Patrouille an der Außenhülle entlang und misst die **äußere Silhouette (`hull_tile_count`)**.
* **Innen-Check:** Beim Betreten des Schiffs vergleicht der Zöllner-Scanner die sichtbaren Innen-Tiles (`visible_interior_tiles`) mit der Außengröße.
* **Konsequenz:** Überschreitet der unerklärte Hohlraum einen Grenzwert (z. B. `> 15 %`), steigt `suspicion` sofort stark an (*„Laut Bauplan fehlen hier 10 Quadratmeter – machen Sie die Wandverkleidung auf!“*).
* **Spieler-Konter:**
  * Geheimräume kompakt und geschickt zwischen Maschinenraum und Außenwand planen.
  * **Werft-Upgrade „Dummy-Tanks / Falsche Kühlschächte“:** Erklären den Hohlraum im Scan plausibel (kosten allerdings Masse und Credits).

### 2.2 Außen-Container & Scan-Schatten (Mag-Clamp-Hardpoints)
* **Hardpoints:** Außen an der Schiffshülle sitzen feste Andock-Klammern (z. B. 3 Backbord, 3 Steuerbord).
* **Scan-Schatten:** Außen angebrachte legale Container blockieren den Scan-Kegel vorbeifliegender Patrouillen entlang der Sichtlinie. Schwere legale Fracht (z. B. Erz, Maschinenteile) vor der Wand eines Geheimraums schirmt diesen effektiv ab.
* **Risiko:** Der Inhalt der Außen-Container selbst wird **sofort zu 100 % gescannt**.

### 2.3 Masse- & Schwerpunkt-Drift (`CoM`)
* Jeder Außen-Container addiert seine `mass` an seiner exakten Grid-Position.
* Asymmetrische Beladung (oder einseitiges Abwerfen im Flug) verschiebt den **Schwerpunkt (`center_of_mass`)** und erzeugt beim Beschleunigen einen realen `torque_drift`.
* **Crew-Synergie:** Ein **Pilot-Bot** oder ein **Nav-KI-Chip** steuert automatisch mit RCS-Düsen gegen (`RCS COMPENSATE`).

### 2.4 Zero-Docking-Abwurf & Dead Drops
* **Übergabe im Vorbeiflug:** Statt wehrlos anzudocken, fliegt der Spieler im Trümmerfeld dicht am Kurier vorbei und klinkt die Mag-Clamps aus. Die Container driften mit dem eigenen Impuls in die Greifarme des Partners.
* **Panik-Jettison bei Verfolgung:** Bei 3+ Fahndungssternen können heiße Außen-Container abgeworfen werden – das Schiff wird sofort leichter/wendiger, oder man wirft einen **Köder-/Schrott-Container** in die Flugbahn der Verfolger.
* **Dead Drops:** Container mit Peilsender versteckt hinter einem Wrack abwerfen und nach der Zollkontrolle wieder einsammeln.

---

## 🕺 3. Chaos an Bord: Passagiere, Protokolldroiden & Undercover-Piraten

Passagiere sind nicht nur statische Einnahmequellen oder „Crowd-Cover“, sondern ein aktives, lebendiges Chaos-System auf dem `ShipGrid`.

### 3.1 Unruhige Passagiere & „Knöpfe drücken“
Jeder Passagier hat ein simples Zustandsmodell (`SEATED`, `WANDERING`, `TAMPERING`, `PANICKING`, `HOSTILE`) und ein verstecktes Profil (`brav`, `neugierig`, `betrunken`, `undercover_pirat`).
* **Abschnallen & Herumlaufen:** Während des Flugs oder beim Warten schnallen sich einzelne Passagiere einfach ab und spazieren aus der Kabine in den Frachtraum, Maschinenraum oder sogar Richtung Cockpit.
* **Zufällige Knöpfe drücken (`TAMPERING`):** Erreicht ein neugieriger oder betrunkener Passagier eine Konsole, Luftschleuse, einen Tierkäfig oder ein Schiffs-Panel, drückt er zufällig Knöpfe! Mögliche Folgen:
  * Schaltet versehentlich den **Transponder AN oder AUS**.
  * Öffnet den Käfig des *Rost-Marders*.
  * Löscht oder startet ein Triebwerk kurzzeitig (Drift-Ruckler).
  * Öffnet eine interne Schott-Tür (Gefahr bei aktiver Zoll-Inspektion!).

### 3.2 Protokolldroiden & System-Wachbots
Um nicht permanent selbst durch das halbe Schiff rennen zu müssen:
* **Spieler-Eingriff:** Der Spieler kann direkt zum Passagier laufen und ihn ansprechen (*„Zurück auf Ihren Platz!“*) → Passagier kehrt beschämt zum Sitz zurück.
* **Neues Bot-Programm: `PROTOKOLL` (Steward-Droide):**
  * Patrouilliert zwischen Passagierkabine und sensiblen Bereichen.
  * Fängt abgeschnallte Passagiere automatisch ab, eskortiert sie höflich zurück zu ihren Sitzen und hält sie mit Getränken/Smalltalk bei Laune.
* **System-Wachfunktion für andere Bots:**
  * Bots, die an einem System stationiert sind (z. B. Reparatur-Bot im Maschinenraum, Pilot-Bot im Cockpit), erkennen eindringende Passagiere im Radius von 2 Tiles und **verscheuchen** sie (bei fehlbesetzten Bots teils ruppig – z. B. droht der Schweiß-Bot mit dem Brenner).

### 3.3 Undercover-Piraten (Schiffs-Entführung von innen)
* **Verstecktes Risiko:** Mit einer kleinen, konfigurierbaren Wahrscheinlichkeit (höher bei schlecht bezahlten Last-Minute-Passagieren oder Starts aus Grauzonen) befindet sich ein **Undercover-Pirat** (oder eine kleine 2er-Zelle) unter den Passagieren.
* **Verhalten:** Verhält sich zunächst normal, schleicht sich aber gezielt Richtung **Cockpit** oder **Waffenkammer/Luftschleuse**, sobald der Spieler im freien Raum ist.
* **Eskalation:** Zieht eine Waffe (`state = HOSTILE`) und versucht, das Cockpit zu übernehmen oder die Luftschleuse für ein wartendes Piraten-Enterkommando zu öffnen.
* **Gegenmaßnahmen:**
  * Protokolldroiden schlagen Alarm, sobald jemand versucht, gesperrte Cockpit-Türen zu knacken.
  * **Sicherheits-Bots** rücken automatisch aus, um den Entführer auszuschalten oder festzusetzen.
  * Überwältigte Piraten können in der Zelle/Koje festgesetzt und bei der nächsten Station gegen ein **Kopfgeld** abgegeben werden.

---

## 🎛️ 4. Taktile Konsolen-Panels & Trägheitsdämpfer-Sabotage

### 4.1 Amiga-/Comic-Detail-Panels (Another World × Flashback × 90er-Anime)
Klickt der Spieler auf eine **Konsole, ein Terminal oder ein Tür-Panel** im Schiff (in Reichweite des Spielers oder per Direktzugriff), klappt ein **aufgezoomtes Detail-Panel** (Comic-/Anime-Cut-in oder Retro-Vollbild-Overlay) auf:
* **Taktischer Zeitstopp:** Solange das Detail-Panel geöffnet ist, **pausiert die Spielzeit** (optional konfigurierbar auf starke Zeitlupe), damit der Spieler in Ruhe eingeben, schalten oder hacken kann. Sobald die Aktion abgeschlossen ist, schnappt das Panel zu und die Echtzeit läuft nahtlos weiter.
* **Interaktive Hotspots im Schiff (inkl. Übersichts-/Tutorial-Screen):**
  1. **Schott- & Geheimtür-Panels:** Physisches **Zahlen-Tastenfeld (Keypad)** für Sicherheitscodes, **Fingerabdruck-/Biometrie-Scanner** oder mechanischer **Notriegel** (Türen verriegeln, Geheimschott blockieren).
  2. **Raum- & Licht-Terminals:** **Licht ausschalten** (Zöllner muss Taschenlampe/Scanner nutzen, Sichtweite sinkt), **Fehlalarm auslösen** (lenkt Wachen/Zöllner ab), Kamera-Feed loopen.
  3. **Cockpit- & Antriebs-Konsole:** Transponder-Kippschalter, Mag-Clamp-Abwurf, **Trägheitsdämpfer-Schalter** (siehe 4.2) und Notsprengung der Andockklammern.
  4. **Bot-Ladestation / Werkbank:** Programm-Chips einstecken, Ersatzköpfe nachladen, Bot-Prioritäten umschalten.

### 4.2 Der „Kaputte Trägheitsdämpfer“-Schub-Trick
Über die Cockpit- oder Maschinenraum-Konsole kann der Spieler bewusst die **Trägheitsdämpfer kurz deaktivieren** und einen **kurzen Schub-Impuls** geben:
* **Effekt an Bord:** Alle stehenden Personen (Zöllner, ungesicherte Passagiere, Eindringlinge) **stolpern, fallen hin oder rutschen 1–2 Tiles zurück** (`STUMBLED`-Zustand für 3–4 Sekunden). Aktive Scans werden sofort abgebrochen, der Spieler gewinnt wertvolle Sekunden zum Verstecken oder Umladen.
* **Ausrede-Mechanik:** Beim ersten Mal kann der Spieler per Funk/Dialog abwiegeln (*„Tut mir leid, Officer – die alten Dämpfer spinnen mal wieder!“*).
* **Eskalations-Zähler (`dampener_abuse_count`):**
  * **1× pro Inspektion:** Meist akzeptiert (+10 % Verdacht, Zöllner flucht nur).
  * **2× pro Inspektion:** Zöllner wird extrem misstrauisch (+35 % Verdacht, prüft gezielt das Cockpit/Antrieb).
  * **3× oder mehr:** Zöllner wird **aggro**, bricht die Routine ab, zieht die Waffe und löst sofort **+1 bis +2 Fahndungssterne** aus.

---

## 🪩 5. Schauplatz-Erweiterung: Der Untergrundclub („Keller 7“)

Als Kontrast zur staubigen, rostigen Spelunken-Bar (*Rostige Düse*) bietet der **Untergrundclub „Keller 7“** (auf *Vespera-IV*, ab Ruf 20 erreichbar) eine völlig andere, schrille Energie:
* **Stil-Mashup:** **Privateer 2: The Darkening** (düsterer 90er-Sci-Fi-Underground) × **The Matrix** (Leder, Sonnenbrillen, pulsierende Beats, grüne/violette Lichtkegel) × **Farscape** (wild, bunt, exzentrische Aliens, bunte Cyber-Prothesen, skurrile Outfits).
* **Lebendige 16-Bit-Atmosphäre:**
  * Kleine, geloopte **Sprite-Animationen** (tanzende Gäste, DJ an holografischen Decks, flackernde Neon-Röhren, aufsteigender Nebel).
  * **Dynamische 2D-Beleuchtung (`PointLight2D`):** Pulsierende Farbwechsel (Magenta, Cyan, Giftgrün), wandernde Scheinwerferkegel und Bass-Lichteffekte im Takt.
* **Gameplay-Funktion:** Kontakt zu hochkarätigen Schwarzmarkt-Fixern, Kauf von **Sektor-Sicherheitscodes**, Anheuern exotischer Bots, **Transponder-Wäsche** bei 4 Fahndungssternen und geheime Informationen über Patrouillen-Routen.

---

## 🛠️ 6. Daten-Schema-Erweiterung (für Antigravity / Neon 4)

*Hinweis: Wie im Haupt-GDD gilt auch hier – wenn du eine sauberere Godot-4-Struktur findest, nutze sie.*

* **Passagier-Archetypen (`data/passengers.json`):**
  * `trait`: `"calm" | "curious" | "drunk" | "vip_wanted" | "undercover_pirate"`
  * `unbuckle_chance`: `float` (z. B. `0.0` bis `0.35`)
  * `target_priority`: `["ANY_CONSOLE", "COCKPIT", "AIRLOCK", "BAR"]`
* **Bot-Programme (`data/bots.json`):**
  * Neues Modul `PROTOCOL`: Priorisiert `ESCORT_PASSENGER` und `GUARD_DOOR`.
* **Außen-Hardpoints (`data/ships.json`):**
  * `external_hardpoints`: Array aus `{ "grid_pos": [x, y], "side": "port|starboard", "max_mass": 50 }`
* **Interaktive Detail-Panels (`data/interactables.json`):**
  * `panel_type`: `"KEYPAD" | "BIOMETRIC" | "TERMINAL" | "DAMPENER_SWITCH" | "BOT_BENCH"`
  * `pauses_game`: `true`
  * `actions`: Array aus möglichen Befehlen (`LOCK_DOOR`, `TOGGLE_LIGHTS`, `TRIGGER_FALSE_ALARM`, `PULSE_THRUSTERS_NO_DAMPENERS`).

---

## 🖼️ 7. Fertige Nano-Banana-Prompts (16-Bit × 90er-Anime)

Kopiere diese Prompts direkt in **Nano Banana**, um die neuen Referenzbilder konsistent im 16-Bit-Look zu erzeugen:

### Prompt 1: Untergrundclub „Keller 7“ (Privateer 2 × Matrix × Farscape)
> `16-bit pixel art sci-fi underground nightclub scene, vibrant wild mashup of Privateer 2 The Darkening, The Matrix, and Farscape, 90s anime cyberpunk aesthetic, NO Ghibli, crisp pixels. Packed dimly lit club with pulsing neon magenta, cyan, and acid green spotlights cutting through smoke. Diverse wild crowd of eccentric alien patrons, leather-clad cyberpunk hackers with sunglasses, colorful prosthetic mercenaries, a robotic DJ booth, glowing holographic drinks at the bar, and a shady contact waiting in a neon-lit VIP corner. Retro DOS/16-bit dialogue UI bar at the bottom.`

### Prompt 2: Interaktive Konsolen- & Tür-Panels (Another World / Flashback / Comic Cut-In)
> `16-bit pixel art sci-fi game UI mockup, 90s Amiga classic style like Another World and Flashback mixed with 90s anime comic panels, gritty Cowboy Bebop aesthetic. Background shows a darkened paused top-down spaceship interior with highlighted interactive hotspots (door, console, engine). Foreground features three crisp zoomed-in comic-style pop-up interface panels: (1) a weathered metallic door keypad with glowing amber numbers and a green biometric fingerprint scanner pad, (2) a retro CRT ship terminal screen with switches for LIGHTS OFF, LOCK BULKHEAD, FALSE ALARM, and INERTIAL DAMPENERS OFF, (3) a small red warning switch for EMERGENCY THRUST PULSE.`

### Prompt 3: 16-Bit Top-Down Schiffs-Mockup (Wuselfaktor + Außen-Scan)
> `16-bit pixel art top-down cutaway spaceship game screenshot, gritty 1990s anime sci-fi aesthetic like Cowboy Bebop and Ghost in the Shell, NO chibi, NO Ghibli style, sharp crisp pixels, muted industrial steel and rust palette with amber CRT glows. A medium weathered freighter with 4 rooms (cockpit, engine room, cramped passenger cabin with 10 tiny pixel passengers, central cargo bay) plus 1 secret hidden smuggling room behind a false bulkhead. Tiny 16x16 pixel robots bustling around hauling crates, welding pipes, a protocol droid escorting a wandering passenger back to their seat. External cargo containers clamped to the outer hull casting a dark scan shadow against a blue patrol ship scanner beam outside in space. Retro 16-bit HUD bar at top and bottom.`