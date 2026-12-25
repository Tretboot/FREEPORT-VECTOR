# FREEPORT VECTOR – Game Design & Architecture Document

**Arbeitstitel:** Freeport Vector  
**Genre:** 2D/2.5D Retro-Sci-Fi Smuggling Sim, Wusel-Crew-Management & Space-GTA  
**Ziel-Engine:** Godot Engine 4.x (GDScript)  
**Asset-Pipeline:** Nano Banana (2D-Concept, Sprites, Portraits) → Antigravity / Neon 4 + Blender MCP (Low-Poly 3D) → Godot 4  
**Ziel-Umfang (Phase 1):** Vollständig spielbarer, stabiler Vertical Slice (1 Sternensystem, 4 Schauplätze, 1 Multi-Stage-Auftragskette, volle Kernmechaniken, zunächst mit Platzhaltern)

---

## 🤖 Hinweise für den Entwicklungs-Agenten (Antigravity / Neon 4)

> **Wichtige Leitlinie zur technischen Freiheit:**  
> Die in diesem Dokument beschriebenen technischen Spezifikationen, Ordnerstrukturen und Datenfelder sind als **starke Empfehlung und Leitplanke** gedacht – **nicht als starres Gesetz**. Wenn du beim Implementieren eine sauberere, stabilere, performantere oder besser zu Godot 4 passende Architektur findest, die dasselbe Gameplay-Ziel erreicht, **nutze ausdrücklich die bessere Lösung** und dokumentiere deine Entscheidung kurz im Code/README.

**Oberste Entwicklungsprinzipien:**
1. **Stabiler, erweiterbarer Kern vor Content-Masse:** Starte konsequent mit einfachen Platzhaltern (`ColorRect`, `Polygon2D`, einfache 3D-Primitive), bis alle Systeme fehlerfrei ineinandergreifen.
2. **Datengetrieben & Modbar von Tag 1:** Schiffe, Roboter, Programme, Items, Planeten, Systeme, Fraktionen, Dialoge und Missionen dürfen **nicht hartcodiert** werden. Alles liegt in sauber dokumentierten externen Daten-Dateien (z. B. JSON oder Godot Custom Resources mit JSON-Importer), sodass sowohl du als auch Spieler später über einen `mods/`-Ordner neue Inhalte hinzufügen oder überschreiben können.
3. **Saubere Dokumentation:** Jedes Kernsystem und jedes Daten-Schema erhält eine kurze, verständliche Dokumentation (`docs/` oder Kommentare am Dateikopf), damit das Projekt langfristig wartbar bleibt.
4. **Inkrementell testbar:** Jeder Meilenstein muss eigenständig startbar und spielbar sein.

---

## 🎯 1. Vision, Setting & Design-Säulen

### Weltbild (Copyright-frei, 70er–90er Cassette-Futurism)
*Freeport Vector* spielt in einem eigenen, seit Jahrzehnten laufenden Randsektor (*Kestrel-Rand*). Die Ästhetik orientiert sich am verlebten Retro-Sci-Fi der 70er bis 90er Jahre (*Alien*, *Outland*, *Wing Commander: Privateer*): dicke Kippschalter, bernsteinfarbene CRT-Monitore, verschraubte Stahlplatten, Kabelbäume an den Wänden, verrostete Frachtkähne und korrupte Bürokratie hinter gebügelten Zoll-Uniformen.

### Die 5 Kern-Säulen
1. **Physisch statt magisch:** Kein undurchsichtiges Prozent-Würfeln beim Schmuggel. Fracht liegt auf echten Kacheln, Geheimfächer sitzen hinter echten Wänden, Zöllner laufen reale Wege mit sichtbarem Scan-Fortschritt.
2. **Wuselfaktor & Droiden-Chaos:** Kleine Crew-Bots wuseln autonom durchs Schiff (*Die Siedler* / *Factorio*), erledigen programmierte Jobs und springen im Notfall auch fachfremd mit urkomischen Folgen ein.
3. **Risiko-Tarnung auf allen Ebenen:** Legale Deckfracht, 20 harmlose Passagiere als Tarnung für 1 gesuchte Person, Transponder-Bluffs im Funk und kreative Ablenkungs-Sabotage an Bord.
4. **Filmischer Kontrast:** Übersichtliche 2D-Retro-Steuerung im Alltag – kombiniert mit kurzen, atmosphärischen 3D-Anflug-Sequenzen und *Wing-Commander-2*-Cockpit-Funkdialogen.
5. **Stabil, modular & modbar:** Ein minimaler, grundsolider Kern, der später problemlos auf dutzende Schiffe, Systeme, Fraktionen, Roboter und Spieler-Mods skaliert.

### Explizite Anti-Features (STRICT SCOPE LOCK)
* **Keine** Raum-für-Raum-Atmosphären-, Gasdruck-, Temperatur- oder Sauerstoff-Simulation.
* **Keine** frei begehbare 3D-First-Person-Planeten-Open-World.
* **Keine** überladenen *Backpack-Battles*-Adjacency-Synergie-Tabellen für Fracht.
* **Keine** intransparenten RNG-Würfel ohne für den Spieler sichtbare Modifikatoren.

---

## 📚 2. Vorbilder, Referenzen & Inspirations-Matrix

*Hinweis für den Agenten: Diese Spiele und Werke dienen als aktive Design-Referenz. Bei Detailfragen zu Game-Feel, UI-Feedback oder System-Balancing können diese Vorbilder gezielt als Orientierung herangezogen werden.*

| Vorbild / Werk | Was wir übernehmen (Kern-Inspiration) | Was wir bewusst weglassen |
| :--- | :--- | :--- |
| **Ostranauts** | Einheitliches 2D-Tile-Grid für Schiffe, Wracks & Stationen; manuelles Andocken; Ausschlachten von Wracks (Salvage) gegen Lizenz oder Schwarzmarkt. | Komplexe Gas-/Druck-Physik pro Raum und dutzende Einzelwerkzeuge. |
| **Starsector** | Sensor-Profil über Transponder AN/AUS; legale Deckfracht als Tarnung; Patrouillen-Sichtkegel im All. | Undurchsichtige Prozent-Würfel für „Shielded Holds“ – stattdessen echte physische Verstecke. |
| **Heat Signature** | Nahtloser Wechsel zwischen Raumflug und betretbarem Top-Down-Schiffsinnerem; fremde Schiffe entern und komplett kapern. | Komplexe Gadget-Ketten und Zeitlupen-Stealth-Puzzles. |
| **Contraband Police / Prison Architect** | Physische Verstecke hinter Verkleidungen; Zöllner mit realen Laufwegen, festem Suchmuster und sichtbarem Inspektions-Fortschritt (0–100 %). | Tägliche Papierkram-Bürokratie und detaillierte Fahrzeug-Schadensberichte. |
| **Grand Theft Auto (GTA)** | Klares 1–4-Sterne-Fahndungssystem (im Orbit wie am Raumhafen), Verfolgungsjagden, Schiffs-Diebstahl und „Umlackieren“ / Transponder-Wäsche. | Riesige Open-World-Städte zu Fuß. |
| **Ports of Call** | Haptisches, manuelles Einparken/Andocken über Schub und Winkel – oder gegen Gebühr einen Schlepper (Tug) rufen. | Langatmige Echtzeit-Schifffahrts-Wirtschaftssimulation. |
| **Die Siedler / Factorio** | Lebendiger „Wuselfaktor“ an Bord: 20–30 kleine Bots mit eigenen Aufgaben, Laufwegen und sichtbarem Transport von Kisten/Ersatzteilen. | Tiefgreifende Förderband-Logistik oder komplexe Produktionsketten. |
| **Star Wars Galaxies (SWG)** | Leichtes Droiden-Engineering: Chassis-Klassen mit begrenzten Programm-Slots, modulare Chips (Pilot, Medizin, Reparatur, Sicherheit) und einfaches Ressourcen-Looting aus Wracks. | Extrem tiefes Ressourcen-Qualitäts-Crafting und MMO-Grind. |
| **Wing Commander: Privateer & WC II** | Multi-Stage-Aufträge aus schummrigen Raumhafen-Bars; ikonische Cockpit-Funkdialoge mit Side-by-Side-Schiffs-Ansicht und animierten CRT-Portraits. | Riesige Galaxie mit 60 austauschbaren Systemen. |
| **Duskers / Cosmoteer** | Roboter als verlängerter Arm in gefährlichen Wracks; modulare Schiffe mit Schwerpunkt und asymmetrischen Schubvektoren („Frankenstein“-Schiffe). | Reine Kommandozeilen-Steuerung oder 50-Mann-Crew-Mikromanagement. |
| **The Mandalorian / Alien / Outland** | Atmosphärische Planeten-Anflüge, bei denen man sofort den Charakter des Ortes spürt; verlebte 70er/80er-Industrie-Ästhetik. | Aufwendige Cutscene-Regie oder Charakter-Story-Kampagne. |
| **Star Wars EU (Booster Terrik / *Errant Venture*)** | Ein gigantisches, entmilitarisiertes altes Großkampfschiff als mobiles, halb-rechtsfreies Casino & Luxus-Basar im All (bei uns: *M.S. Fortuna Rex* unter Lebemann *Marek Vance*). | Copyright-geschützte Namen, Sternenzerstörer-Design oder Jedi/Imperium-Lore. |

---

## 🎨 3. Visuelle Richtung & Hybrid-Pipeline

Das Spiel kombiniert **2D-Übersichtlichkeit** (für große Schiffe mit 20–30 Bots & Passagieren) mit **kurzen 3D-Atmosphäre-Sequenzen**.

| Ebene | Perspektive & Stil | Technische Umsetzung in Godot 4 | Asset-Quelle |
| :--- | :--- | :--- | :--- |
| **Schiffsinneres, Station & Sektorflug** | **2D Top-Down Cutaway** (Retro-Sci-Fi, klare Konturen, „cute“ Mini-Sprites für Bots, Crew, Passagiere & Kisten). | `Node2D`, `TileMapLayer`, `PointLight2D` für Scanner-Kegel, Funken & CRT-Schein. | Erst Platzhalter, später 2D-Spritesheets aus Nano Banana (oder top-down gerenderte Blender-Module). |
| **Hyperraum, Planeten-Anflug, Tug & Abfang** | **Stylized Low-Poly 3D** (80er-Industrie-Look, Nebel, Staub, Lichtkegel, Patrouillen-Eskorte). | Separater `SubViewport` / 3D-Übergangs-Szene (`Node3D`) mit fester Kamerafahrt (5–8 Sek., per Taste abbrechbar). | Modulare Low-Poly-Meshes via Blender MCP. |
| **Funk- & Cockpit-Dialoge** | **Wing Commander II / 90er-CRT-Look:** Side-by-Side-Außenansicht der beiden Schiffe + animierte 2D-Portraits im Cockpit-Rahmen. | `Control`-Overlay mit optionalem Scanline-Shader, Portrait-Frames und transparenter Erfolgschancen-Anzeige. | 2D-Portraits aus Nano Banana. |

---

## 🔄 4. Kern-Gameloop

1. **Hub-Phase (Bar / Werft / Underground-Club / Casino):** Aufträge annehmen (inkl. Multi-Stage-Ketten), Gerüchte & Sicherheitscodes kaufen, legale Deckfracht & Passagiere laden, Bots kaufen/programmieren, Schiff umbauen oder zusammenschweißen.
2. **Start & Sektorflug (2D-Top-Down-Space):** Flug zwischen Orbit, Station, Trümmerfeld und Casino-Kreuzer. Wahl zwischen **Transponder AN** (legal) oder **Transponder AUS** (kleineres Sensor-Profil, aber hochverdächtig bei Sichtkontakt).
3. **Abfang & Funkschleife (3D-Side-by-Side + WC2-Comms):** Bei Planeten-Anflug oder Patrouillen-Kontakt setzt sich ein Zollschiff neben dein Schiff. Funk-Dialog entscheidet über Weiterflug, Bußgeld, Inspektion oder Verfolgung.
4. **Andocken (Manuell oder Schlepper):**
   * **Manuell (*Ports of Call*-Stil):** Schub, Winkel und Relativgeschwindigkeit an die Luftschleuse angleichen (kostenlos, Pflicht an Wracks & im zollfreien Raum).
   * **Tug-Service (Bezahlt):** Gegen Gebühr dockt ein Industrie-Schlepper an und schiebt dein Schiff filmisch inszeniert in die Bucht.
5. **Inspektion, Salvage oder Überfall (2D-Schiffs-Grid):** Zöllner betreten das Schiff (Ablenkungs-Minispiel), Bots plündern ein Wrack, oder beim Freiraum-Deal eskaliert die Lage zum Enterkampf / Schiffs-Diebstahl.
6. **Flucht & Abkühlung (GTA-Sterne):** Entkommen über Cold Running im Trümmerfeld oder Flucht in die Hoheitszone des Casino-Kreuzers; Transponder-Reset im Graumarkt.

---

## ⚙️ 5. Spielsysteme im Detail

### 5.1 Einheitliches Schiffs-Grid & „Frankenstein“-Kitbashing
Jedes Schiff, Wrack und jede Station nutzt dieselbe `ShipGrid`-Datenstruktur (1 Tile = 1x1 m):
* **Struktur-Layer:** Boden, Wand, Luftschleuse, Triebwerk, Reaktor, Cockpit, **Geheimwand** (sieht für Zöllner normal aus), **Doppelboden** (begehbar, speichert 1 verstecktes Item).
* **Objekt-Layer:** Legale Kiste, Schmuggel-Kiste, Passagier-Sitz/Koje, Bot-Ladestation, Tierkäfig, Geschütz, Ersatzteil-Kiste.
* **Asymmetrische Physik & Nav-KI:** Jedes Tile hat `mass` und optional `thrust_vector`. Das Schiff berechnet `center_of_mass` und `torque_drift`.
* **Schiffe zusammenschweißen:** Zwei angedockte Schiffe oder abgetrennte Wrack-Module können an einer Piraten-Werft zu einem gemeinsamen `ShipGrid` verschmolzen werden. Ein schiefes Schiff driftet beim Gasgeben – ein installiertes **Nav-KI-Modul** oder ein **Pilot-Bot** kompensiert diesen Drift prozentual (Stufe 1: 40 %, Stufe 2: 75 %, Stufe 3: 100 %).

### 5.2 Transponder, Funkschleife & Transparente Skillchecks
Fliegt der Spieler mit `transponder_active = false` in den Sensorradius einer Patrouille, startet die **Funkschleife**:
* *„Unbekannter Frachter, Ihr Transponder sendet nicht. Identifizieren Sie sich sofort.“*
* **Antwort-Archetypen:**
  * *„Oh, gar nicht bemerkt – schalte ihn sofort ein!“* → Aktiviert Transponder; Erfolg hängt von **Charisma** ab (sinkt bei vorhandenen Fahndungssternen).
  * *„Wir wurden angegriffen, Transponder ist defekt!“* → Gute Chance auf Weiterflug, setzt aber Flag `curiosity_high = true` (erhöhte Aufmerksamkeit/Eskorte als potenzieller Pirat).
  * *„Hier ist Sicherheits-Code Delta-9.“* → 100 % Erfolg, verbraucht einen zuvor erworbenen Code.
  * *„Kleine Aufwandsentschädigung?“* → Bestechung (klappt bei korrupten Rand-Patrouillen, gibt bei Elite-Zöllnern +1 Stern).
  * *Funk ignorieren & Vollgas* → Sofortige Flucht mit 2 Sternen.
* **UI-Transparenz:** Jede Chance wird im Tooltip klar aufgeschlüsselt (z. B. `Basis 35 % + Charisma 25 % + Spoofer 15 % - Verdacht 10 % = 65 %`).

### 5.3 Crew-Bots, Wuselfaktor & SWG-Light-Engineering
Bots sind autonome Agenten auf dem `ShipGrid` mit Pfadfindung und gemeinsamer Job-Queue:
* **Chassis-Tiers:** Schrott (1 Slot), Industrie (2 Slots), Militär/Luxus (3–4 Slots).
* **Programme (Module):** `LOGISTIK`, `REPARATUR`, `PILOT`, `SICHERHEIT`, `MEDIZIN`, `SERVICE`, `SABOTAGE`.
* **Emergentes Fehlbesetzungs-Chaos:** Fehlt für eine dringende Aufgabe der passende Spezialist, springt ein freier Bot fachfremd ein (`competence = 0.25`) – mit witzigen Effekten:
  * *Pilot-Bot macht Medizin:* Klebt Panzertape auf die Wunde (minimale Heilung, lustige Sprechblase).
  * *Service-Bot macht Reparatur:* Sprüht Reiniger auf den Konverter (hält kurz, funkt dann).
  * *Logistik-Bot macht Sicherheit:* Bewirft Eindringlinge mit leeren Kisten (wenig Schaden, aber Rückstoß).
* **Leichtes Looting/Crafting:** Wracks liefern 3 simple Komponenten (`Servos`, `Prozessor-Chips`, `Panzerplatten`) für Reparaturen und Slot-Upgrades.

### 5.4 Passagiere & Crowd-Cover-Tarnung
* **Normale Passagiere:** Zahlen Ticketpreise zwischen Orten (z. B. *Vespera-IV* ↔ *M.S. Fortuna Rex*), laufen im Schiff herum und nutzen Service-Bots.
* **Gesuchte Zielperson (VIP):** Äußerlich unauffällig, aber `wanted = true`.
* **Inspektions-Logik:** Zöllner haben ein begrenztes Zeitbudget (z. B. 45 Sek.) und prüfen stichprobenartig Ausweise. Bei 2 Passagieren fliegt der VIP fast sicher auf; bei **20 Passagieren an Bord** sinkt die Chance drastisch, dass genau sein Ausweis geprüft wird.

### 5.5 Zoll-Inspektion, Köder & Aktive Chaos-Ablenkungen
* **Sichtbare HUD-Balken:** `Inspektions-Fortschritt (0–100 %)` und `Verdacht (0–100 %)`.
* **Verstecke & Köder:** Doppelböden/Geheimwände haben ein `concealment_rating`; legale Deckfracht davor verlängert die Scan-Dauer. Ein **Köder-Fach** mit harmloser Grauzonen-Ware (z. B. unversteuerter Fusel) kann im Dialog „reumütig“ gestanden werden → kleines Bußgeld, aber Inspektion springt sofort auf 100 % (erledigt).
* **Aktive Chaos-Ablenkungen:**
  * **Explosionskopf-Bot:** Verbraucht 1 billigen `Ersatzkopf`. Der Kopf platzt spektakulär mit Funken/Rauch; Zöllner im Umkreis sind 10 Sek. geschockt abgelenkt, während der Inspektions-Timer weiterläuft.
  * **Kleinstfeuer / Kurzschluss:** Lenkt Zöllner ab, eigene Reparatur-Bots löschen es danach.
  * **Wildtier (*Rost-Marder*):** Aus dem Käfig freigelassen, rennt es panisch durch den Frachtraum. Der Zöllner hilft reflexartig beim Einfangen; danach kann der Spieler sich mit einem kleinen Trinkgeld bedanken → **-25 % Verdacht**, **+20 % Inspektions-Fortschritt**.

### 5.6 GTA-Fahndung (1–4 Sterne) & Schiffs-Kaperei
* **⭐ 1 Stern:** Ordnungswidrigkeit / Bußgeld.
* **⭐⭐ 2 Sterne:** Andockklammern verriegeln in 10 Sek. – Notsprengung & Flucht unter leichtem Beschuss möglich.
* **⭐⭐⭐ 3 Sterne:** Sektor-Fahndung durch Patrouillen-Jäger. Entkommen via **Cold Running** (Triebwerke & Transponder im Trümmerfeld aus) oder Flucht zur *M.S. Fortuna Rex*.
* **⭐⭐⭐⭐ 4 Sterne:** Schiffskennung verbrannt – legale Häfen gesperrt bis zum Transponder-Reset im Underground-Club oder Casino.
* **Schiffs-Kaperei:** Beim Freiraum-Docking können Sicherheits-Bots durch die Luftschleuse ins fremde Schiff stürmen und es übernehmen (inkl. Fraktions-Kopfgeld).

---

## 🌌 6. Vertical Slice: Der Sektor „Kestrel-Rand“

| Ort | Rechtsstatus | Schauplätze & Funktion | Besonderheit |
| :--- | :--- | :--- | :--- |
| **1. Planet *Vespera-IV*** | Mittel (bestechlich) | 3D-Anflug, Raumhafen, **Bar „Rostige Düse“**, Schrott-Werft, **Underground-Club „Keller 7“** (ab Ruf 20). | Startpunkt, Bar-Aufträge, Geheimfächer, Bot-Markt, Geheimcodes im Club. |
| **2. Station *Kestrel-Hub*** | Hoch (streng) | Tug-Docking, offizieller Markt, Passagier-Terminal. | Günstige legale Deckfracht & viele Casino-Passagiere; strenger Zoll-Härtetest. |
| **3. Trümmerfeld *Die Drift*** | Zollfrei | 1 plünderbares Wrack (Salvage) + Treffpunkt-Nav-Punkt. | Manuelles Freiraum-Docking, Cold-Running-Versteck, Wrack-Teile. |
| **4. Casino-Kreuzer *M.S. Fortuna Rex*** | Souveräne Grauzone | Entmilitarisierter Riesen-Kreuzer als 70er-Kasino & Luxus-Basar unter Lebemann *Marek Vance*. | Rechtsfreier Hafen, Passagier-Ziel, Glücksspiel, exotische Bots (*Rost-Marder*, Ersatzköpfe), Transponder-Wäsche. |

**Vertical-Slice-Referenzmission (Multi-Stage):**
1. Auftrag in der Bar auf *Vespera-IV*: Eine gesuchte Kurierin **und** 2 Kisten verbotener Datenkerne müssen zur *M.S. Fortuna Rex*.
2. *Optional:* Auf *Kestrel-Hub* legale Ersatzteile als Deckfracht und 15 Casino-Touristen als Crowd-Cover laden.
3. Manuelles Docking am Kurierschiff in *Der Drift*: Ehrliche Übergabe **oder** Verrat (entern & Schiff klauen).
4. Abfang durch Zoll-Korvette (3D-Side-by-Side + WC2-Funk) und ggf. Inspektion an Bord (Einsatz von Verstecken, Crowd-Cover, Explosionskopf-Bot oder *Rost-Marder*).
5. Anflug auf die *M.S. Fortuna Rex*, optionales Tug-Docking, Belohnung & VIP-Zugang.

---

## 🏗️ 7. Architektur, Erweiterbarkeit & Modding-Konzept

*Hinweis: Dies ist die empfohlene Ziel-Architektur. Der Agent darf interne Details in Godot 4 frei optimieren, solange die **Daten-Entkopplung** und **Modbarkeit** erhalten bleiben.*

### 7.1 Modding- & Erweiterungs-Design
Damit das Spiel später mühelos um neue Schiffe, Roboter, Items, Planeten, Sternensysteme und Fraktionen wachsen kann:
* **Daten-Registry (`DataRegistry`):** Alle Spielinhalte werden beim Start aus `res://data/` geladen.
* **Mod-Override-Layer:** Anschließend scannt das Spiel automatisch `user://mods/<mod_name>/data/` (und optional `assets/`). Existiert eine ID bereits, wird sie überschrieben (Patching); neue IDs werden nahtlos hinzugefügt.
* **Fehlertoleranz:** Ungültige Mod-Einträge loggen eine klare Warnung, bringen das Spiel aber nicht zum Absturz.
* **Dokumentierte Schemas:** Für jeden Datentyp (`items`, `bots`, `ships`, `factions`, `locations`, `systems`, `dialogues`, `missions`) liegt eine kurze Beispiel-Datei / Schema-Doku in `docs/modding_guide.md`.

### 7.2 Vorgeschlagene Projektstruktur
```text
res://
├── autoload/
│   ├── GameState.gd         # Spielstand, Credits, Fraktions-Ruf, Fahndungssterne, Missions-Status
│   ├── EventBus.gd          # Zentrale Signale für lose Kopplung aller Systeme
│   └── DataRegistry.gd      # Lädt res://data/ + user://mods/ und validiert Schemas
├── data/                    # Vollständig datengetriebene JSON-Kataloge
│   ├── items.json
│   ├── bots.json
│   ├── ships.json
│   ├── factions.json
│   ├── locations.json
│   ├── systems.json
│   ├── dialogues.json
│   └── missions.json
├── docs/
│   └── modding_guide.md     # Kurze Doku für Erweiterungen & Spieler-Mods
├── scenes/
│   ├── space/               # 2D-Sektorflug, Patrouillen, Transponder, Manuelles Docking, Tug
│   ├── ship/                # ShipGrid, BotAgent, PassengerAgent, InspectorAI, Distractions
│   ├── cinematics/          # 3D-SubViewport (Hyperraum, Planeten-Anflug, Side-by-Side-Abfang)
│   └── ui/                  # WC2-Comms, HUD-Balken, Bar/Werft/Club/Casino-Menüs
└── assets/                  # Platzhalter -> später Nano Banana & Blender MCP Exports
```

---

## 🗺️ 8. Inkrementeller Bauplan (6 Meilensteine)

1. **Meilenstein 1 – Daten-Kern, Schiffs-Grid & Wusel-Bots (Platzhalter-Grafik):**  
   `DataRegistry` (inkl. Mod-Ordner-Support) + `EventBus` aufsetzen. `ShipGrid` aus `ships.json` laden, Fracht-Drag-&-Drop inkl. Doppelböden, 4 autonome Bots mit Job-Queue, Programm-Slots und mindestens 2 witzigen Fehlbesetzungs-Ereignissen.
2. **Meilenstein 2 – Zoll-Inspektion, Passagiere & Chaos-Ablenkungen:**  
   `InspectorAI` mit Laufweg, Sichtkegel, 0–100 %-Scan-Balken und Verdachts-Meter. Passagiere + gesuchter VIP (Crowd-Cover), Köder-Fach sowie die 3 aktiven Ablenkungen (Explosionskopf-Bot, Kleinstfeuer, *Rost-Marder* inkl. Trinkgeld-Dialog).
3. **Meilenstein 3 – 2D-Sektorflug, Transponder, Docking & Asymmetrie:**  
   Sektor *Kestrel-Rand* mit allen 4 Orten. Flugphysik inkl. Masse/Schub-Drift + Nav-KI-Ausgleich, Transponder AN/AUS, Patrouillen-Sichtkegel, manuelles *Ports-of-Call*-Docking und bezahlter Tug-Schlepper.
4. **Meilenstein 4 – Wing-Commander-Comms, GTA-Sterne & Kaperei:**  
   WC2-Funk-Overlay mit transparenter Skillcheck-Anzeige, alle 4 Fahndungsstufen (inkl. Cold Running), Enterkampf durch die Luftschleuse, Schiffs-Übernahme und Frankenstein-Zusammenschweißen.
5. **Meilenstein 5 – Hubs, Multi-Stage-Mission & Casino-Kreuzer:**  
   Alle 4 Orte funktional verbinden (*Vespera-IV* Bar/Werft/Club, *Kestrel-Hub*, *Die Drift* Wrack-Salvage, *M.S. Fortuna Rex* Casino/Graumarkt/Transponder-Reset) + vollständige 5-stufige Referenzmission + `docs/modding_guide.md`.
6. **Meilenstein 6 – 3D-Cinematic-Polish (Blender MCP & Nano Banana):**  
   3D-`SubViewport` für Hyperraum, *Vespera-IV*-Anflug, Tug-Sequenz und Side-by-Side-Abfang integrieren; Platzhalter durch Retro-Sprites, Portraits und CRT-Shader ersetzen.

---

## 🏆 9. Inspirations-Credits

*Freeport Vector* ist ein eigenständiges, copyright-freies Indie-Projekt, das sich liebevoll von großen Klassikern und modernen System-Simulatoren inspirieren lässt:  
**Ostranauts** · **Starsector** · **Heat Signature** · **Contraband Police** · **Prison Architect** · **Grand Theft Auto** · **Ports of Call** · **Die Siedler** · **Factorio** · **Star Wars Galaxies** · **Wing Commander: Privateer & II** · **Duskers** · **Cosmoteer** · sowie der Retro-Sci-Fi-Ästhetik von **Alien**, **Outland**, **The Mandalorian** und klassischen Sci-Fi-Schmuggler-Geschichten.