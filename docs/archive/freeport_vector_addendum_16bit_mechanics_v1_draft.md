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

##  Chaos an Bord: Passagiere, Protokolldroiden & Undercover-Piraten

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

## 🛠️ 4. Daten-Schema-Erweiterung (für Antigravity / Neon 4)

*Hinweis: Wie im Haupt-GDD gilt auch hier – wenn du eine sauberere Godot-4-Struktur findest, nutze sie.*

* **Passagier-Archetypen (`data/passengers.json`):**
  * `trait`: `"calm" | "curious" | "drunk" | "vip_wanted" | "undercover_pirate"`
  * `unbuckle_chance`: `float` (z. B. `0.0` bis `0.35`)
  * `target_priority`: `["ANY_CONSOLE", "COCKPIT", "AIRLOCK", "BAR"]`
* **Bot-Programme (`data/bots.json`):**
  * Neues Modul `PROTOCOL`: Priorisiert `ESCORT_PASSENGER` und `GUARD_DOOR`.
* **Außen-Hardpoints (`data/ships.json`):**
  * `external_hardpoints`: Array aus `{ "grid_pos": [x, y], "side": "port|starboard", "max_mass": 50 }`

---

## 🖼️ 5. Fertige Nano-Banana-Prompts (16-Bit × Cowboy Bebop / GitS)

Kopiere diese Prompts direkt in **Nano Banana**, um konsistente Referenzbilder für deine Pipeline zu erzeugen:

### Prompt 1: 16-Bit Top-Down Schiffs-Mockup (Wuselfaktor + Außen-Scan)
> `16-bit pixel art top-down cutaway spaceship game screenshot, gritty 1990s anime sci-fi aesthetic like Cowboy Bebop and Ghost in the Shell, NO chibi, NO Ghibli style, sharp crisp pixels, muted industrial steel and rust palette with amber CRT glows. A medium weathered freighter with 4 rooms (cockpit, engine room, cramped passenger cabin with 10 tiny pixel passengers, central cargo bay) plus 1 secret hidden smuggling room behind a false bulkhead. Tiny 16x16 pixel robots bustling around hauling crates, welding pipes, a protocol droid escorting a wandering passenger back to their seat. External cargo containers clamped to the outer hull casting a dark scan shadow against a blue patrol ship scanner beam outside in space. Retro 16-bit HUD bar at top and bottom.`

### Prompt 2: 16-Bit Sprite-Sheet (Figuren & Bots – Cowboy Bebop / GitS Stil)
> `16-bit pixel art character and droid sprite sheet on a dark blue grid background, gritty 90s sci-fi anime style like Cowboy Bebop and Ghost in the Shell, crisp small 24x24 pixel sprites, sharp silhouettes, NOT cute, NOT cartoon, NOT Ghibli. Top row: scruffy space smuggler captain in trenchcoat, strict cybernetic customs officer with scanner, shady informant, tired passengers, hooded wanted fugitive, undercover space pirate with blaster. Middle row: 6 utilitarian industrial robots (cargo forklift bot, welding repair bot, heavy riot-shield security bot, sleek protocol steward droid, cockpit pilot bot, malfunctioning bot with exploding sparking head). Bottom row: feral alien ferret critter, external hull cargo pods, hidden floor hatches, crate of spare robot heads.`

### Prompt 3: 90er-Anime CRT-Funkdialog (Wing Commander II × Cowboy Bebop)
> `16-bit retro sci-fi game UI screen, 90s anime pixel art style like Cowboy Bebop and Wing Commander 2. Split cockpit comm screen with amber CRT scanlines. Left portrait: tired smuggler pilot with cigarette in dimly lit cockpit. Right portrait: stern customs patrol officer with cybernetic visor. Center small tactical window showing two weathered spaceships flying side by side in a dusty asteroid drift. Dialogue choices at bottom with clear percentage skillcheck tags.`