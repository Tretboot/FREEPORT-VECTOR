# FREEPORT VECTOR – Charakter-Generator, Skills, Morphologie & Cyberware (Spec)

**Status:** Design-Spezifikation (100 % datengetrieben & modbar über `res://data/` + `user://mods/`)  
**Research-Grundlage:** [Research Wiki – 04 Character, Morphology & Cyberware](../research_wiki/04_character_morphology_cyberware.md)  
**Umsetzung:** Basis-Charakter-Generator & 6 Kernskills ab **Meilenstein 1/2** (schema-ready ab M1), vollständiges Ripperdoc-/Cyberware-Upgrade-System im **Todo für Meilenstein 5** (Keller 7 & *M.S. Fortuna Rex*).

---

## 1. Identität & Ausdruck (Inklusiv & Datengetrieben)

Spieler erstellen zum Spielstart ihren eigenen Captain (statt fixem Charakter) – alle Optionen liegen in externen JSON-Katalogen, sodass Mods jederzeit neue Spezies, Portraits, Hintergründe oder Implantate hinzufügen können:

* **Vollständig entkoppelte Identität (*Baldur's Gate 3*-Vorbild – KEINE Zwangsbindung wie in *Cyberpunk 2077*!):**
  * **Name & Rufzeichen (Callsign):** Frei wählbar (z. B. *Capt. Nova*, *Kestrel-Actual*, *Unit-7*) + Zufallsgenerator.
  * **Aussehen & Anpassung (Modular im Char-Gen & für `NpcGenerator`):**
    * Frei kombinierbare **Frisuren**, **Haarfarben** (inkl. kräftiger Neo-Anime-Töne wie Himmelblau, Silberweiß, Magenta, Naturtöne), **Gesichts-Presets**, **Augen-/Visier-Akzente**, **Körperbau/Silhouette** (`Typ A`, `Typ B`, `Androgyn / Femboy`, `Schwer/Alien`, `Robotisch`) und **Outfit-Farbschemata**.
    * **Charmante, stilvolle Crew & Wusel-Wiedererkennbarkeit:** Alle Crewmitglieder dürfen Charme und Ausstrahlung haben. Damit man im **Top-Down-Wusel-Modus** jederzeit sofort erkennt, *wer wer ist*, teilen Portrait und Top-Down-Sprite dieselben Daten-Tokens (4-Layer-Sprite: Körper + Arm-Silhouette + Jacken-/Akzentfarbe + markante Haarfarbe/Visier/Spine-Port).
    * **Prozeduraler `NpcGenerator`:** Erzeugt automatisch charmante, vielfältige & unterscheidbare Passagiere, Bar-Gäste, anwerbbare Crew-Mitglieder, Fixer, Piraten & Zöllner aus denselben JSON-Baukästen.
  * **Stimme / Audio-Profil:** `Weich`, `Neutral`, `Tief`, `Synth-Vocoder`, `Terminal-Beep` (100 % unabhängig von Pronomen & Körper!).
  * **Pronomen / Anrede (`pronoun_profile`):** `er/ihm`, `sie/ihr`, `dey/deren`, `neutral (nur Name/Rang)` sowie **komplett frei definierbar** (`{nom}`, `{acc}`, `{dat}`, `{poss}`, `{title}`) für alle Funk-, Bar- und Fahndungstexte.
* **Spezies / Chassis (`data/species.json`, copyright-frei):**
  1. **Mensch (Randsektor-Siedler):** Ausgewogen, `+1` Bonus-Skillpunkt, niedrigste Basis-Zoll-Auffälligkeit (`0 %`), Standard-Cyberware-Kapazität (`24`).
  2. **Keth (Industrie-Schwerlaster-Alien):** Biologisch stämmig, von Natur aus kompatibel mit **4-Arm-Morphologie** (rabattierte Arm-Kosten `-2` statt `-4`!), `+20 kg` Grund-Traglast, leicht erhöhte Zoll-Auffälligkeit (`+5 %`), etwas weniger Basis-Charisma-Startbonus.
  3. **Veylan (Sensoren-Nomade):** Hochspezialisierte Bio-Wahrnehmung (`+15 %` eigene Sensor-Klarheit beim Rauszoomen, `+1` Start-`PILOTING`/`ENGINEERING`), geringere Basis-HP (`-10 %`).
  4. **Silt (Chamäleon-Schmuggler):** Meister der Mimikry (`+1` Start-`SUBTERFUGE`, `-10 %` Verdachts-Aufbau bei Zöllner-Sichtkontakt), geringere Grund-Traglast (`-15 kg`).
  5. **Synth-Hybride (Alt-Konzern-Umbau):** Höhere Start-Cyberware-Kapazität (`+10` Cap, Start-Optik-Slot frei), immun gegen Gift/Betrunkenheit, aber **`+12 %` EM-Zoll-Signatur** bei Körper-Scans.
  6. **Voll-Roboter / Autonome Einheit (`autonomous_robot`):** Spieler spielt komplett als freier Droide – wahlweise im **Industrie-Chassis** oder als elegante **Synthetik-Hülle (*Ghost-in-the-Shell*-Stil:** glatte synthetische „Haut“ mit technischen Segment-Nähten, Anschlüssen, taktischem Gurtzeug & modularen Werkzeug-/Chassis-Platten, die sensible Bereiche stilvoll abdecken)!
     * **Stärken:** **`+20` Modul-/Cyberware-Kapazität**, direkte Schiff-Terminal-Schnittstelle (`+1` Start-`ENGINEERING`, schnelleres Konsole-Bedienen), **immun gegen Trägheitsdämpfer-Stolpern** (Magnetfüße!) und biologische Effekte, kann eigene Programm-Chips an der Bot-Werkbank tauschen.
     * **Tradeoffs:** **`-3 CHARISMA`** (sozialer Charme deutlich eingeschränkt – menschliche Zöllner, Bar-Gäste & Bürokraten misstrauen unregistrierten freien Droiden; höhere Funk-Bluff-Hürden, außer mit speziellem *Empathie-/Stimm-Modul*!), heilt über **Reparatur-Kits / Schweiß-Bots** statt Medizin, höhere Basis-EM-Signatur (`+15 %`).

---

## 2. Morphologie & Arm-Anzahl (Point-Buy-Tradeoff)

Inspiriert von *Caves of Qud* (`Multiple Arms`) zahlt der Spieler Extra-Arme direkt aus seinem Start-Skillpunkte-Budget (`18` Basis-Punkte) und trägt echte physische & soziale Konsequenzen:

| Option (`morphology_id`) | Skillpunkt-Kosten | Physischer Vorteil an Bord | Echte Tradeoffs |
| :--- | :---: | :--- | :--- |
| **`arms_2` (2 Arme, Standard)** | `0` | Volles Start-Skillbudget; unauffällig in Menschenmengen & beim Zoll. | Schwere 2-Mann-/Außen-Container benötigen Logistik-Bot oder Hydraulik-Cyberware. |
| **`arms_3` (3 Arme – Mutation / Servo-Sockel)** | `-2` *(Keth: `-1`)* | **`+40 %` Traglast**; kann eine 1-Hand-Kiste tragen **und** gleichzeitig eine Tür/Konsole bedienen. | `+5 %` Zoll-Auffälligkeit, `+15 %` Anzug-/Ausrüstungskosten. |
| **`arms_4` (4 Arme – Alien-Paar / Dual-Harness)** | `-4` *(Keth: `-2`)* | **`+100 %` Traglast** (schleppt schwere Kisten & Außen-Pods **allein** ohne Bot!), **Kiste + Waffe** oder **2 Werkzeuge gleichzeitig** (`+25 %` manuelles Reparatur-/Umladetempo). | **`+15 %` Zoll-Auffälligkeit** (leichter auf Fahndungs-Feeds identifizierbar!), `+30 %` Anzug-/Arm-Cyberware-Kosten. |

> **Gameplay-Tiefe:** Extra-Arme können später im Spiel auch über einen Ripperdoc als **Cyber-Servo-Harness** nachgerüstet werden (verbraucht dann allerdings massiv Cyberware-Kapazität!).

---

## 3. Die 6 Kernskills (100 % transparenter Gameplay-Einfluss)

Kein einziger „toter“ Stat – jeder Skill (`1` bis `10`, Start-Verteilung aus Point-Buy-Pool) greift direkt und sichtbar in mindestens 2 Kernmechaniken ein:

| Skill | Direkter Einfluss im Spiel (immer im Tooltip sichtbar!) |
| :--- | :--- |
| **1. `CHARISMA`** | `+5 %` pro Punkt auf WC2-Funk-Bluffs & Ausreden; `-4 %` Bestechungskosten; höhere Trinkgeld-Wirkung beim *Rost-Marder*; günstigere Bar-Gerüchte; schnelleres Beruhigen wandernder Passagiere. |
| **2. `PILOTING`** | `+4 %` manuelle Drift-Kompensation bei asymmetrischer Beladung (`CoM`); breiteres Toleranzfenster beim manuellen *Ports-of-Call*-Docking; `-3 %` Sensor-Profil bei Cold Running; präzisere Zero-Docking-Jettison-Würfe. |
| **3. `ENGINEERING`** | `+3` maximale **Cyberware-Kapazität** pro Punkt; `+8 %` Bot-Arbeitstempo & halbiert negative Nebeneffekte bei Bot-Fehlbesetzungen; `+10 %` Wrack-Salvage-Ausbeute (`Servos`, `Chips`, `Platten`); besseres `concealment_rating` beim Einbau eigener Geheimfächer. |
| **4. `PHYSIQUE`** | `+10 kg` Basis-Traglast pro Punkt (multipliziert mit Arm-Faktor: `×1.0 / ×1.4 / ×2.0`!); schnellere Gehgeschwindigkeit mit schwerer Kiste; `+10` Captain-HP im Enterkampf; höhere Resistenz gegen eigenen Trägheitsdämpfer-Ruckler. |
| **5. `SUBTERFUGE`** | Verlängert Zöllner-Scan-Zeit an Doppelböden (`+8 %` pro Punkt); schaltet schnelleres Keypad-/Biometrie-Bypass-Hacken in Detail-Panels frei; `+5 %` Transponder-Spoofer-Wirkung; senkt Start-Verdacht bei Zollkontrollen. |
| **6. `TACTICS`** | Verbessert Kampfkraft & Zielpriorität eigener Sicherheits-Bots (`+6 %`); schnellere Erkennung von Undercover-Piraten-Verhalten an Bord; `+6 %` Sensor-Auflösung beim Herauszoomen im Sektor (schnellere Kontakt-ID). |

---

## 4. Cyberpunk-2077-inspirierte Cyberware & Ripperdoc-Upgrades (Todo / Spätere Meilensteine)

Das Daten-Schema (`data/cyberware.json`) wird von Anfang an sauber vorgesehen; die spielbare Ripperdoc-Integration folgt im Hub-Ausbau (**Meilenstein 5: *Keller 7* & *M.S. Fortuna Rex***).

### Kapazitäts- & Overclock-Formel (transparent im UI!)
$$\text{CyberwareCap} = 20 + \text{SpeciesBonus} + (\text{ENGINEERING} \times 3) + \text{CapacityShards}$$

* **6 Slots:** `OPTICS`, `NERVOUS_SYSTEM`, `ARMS`, `TORSO`, `SKELETON`, `OS_DECK`
* **Overclocking („Keller-7-Schwarzmarkt-Chrom“):**
  * Kapazität darf um bis zu **`+20` Punkte** überschritten werden.
  * **Preis pro Überpunkt:** `-1 %` max. HP/Ausdauer, **`+1.2 %` Zoll-EM-Scan-Signatur** (Body-Scanner schlagen Alarm!) + dezente visuelle CRT-Glitches unter Stress.
* **Beispiel-Implantate (Tiers I–III):**
  * *Optik:* **Kestrel-Optik Mk.I–III** (zeigt Zöllner-Sichtkegel, Geheimwand-Hohlraum-Heatmap & ab Mk.II nervöse Undercover-Piraten).
  * *Nervensystem:* **Synapsen-Puffer** (verlängert 7-Sekunden-Bestechungs-/Notfall-Fenster & gibt Zeitlupe beim Boarding-Gefecht).
  * *Arme:* **Hydraulik-Greifer** (`+40 %` Traglast) / **Schock-Klemmen** (Piraten lebend für Kopfgeld betäuben) / **Zusatz-Servo-Arm** (rüstet `+1` funktionalen Arm nach!).
  * *Torso:* **Blei-Unterhaut-Tresor** (versteckt 1 kleines Hochwert-Schmuggel-Item wie Datenkerne/Codes direkt am Körper, nur durch Tiefen-Body-Scan auffindbar).
  * *Skelett:* **Trägheits-Stabilisator** (Captain stolpert beim eigenen „Kaputte-Trägheitsdämpfer“-Schub-Trick **nicht**!).
  * *OS / Deck:* **Keller-Cyberdeck** (schaltet Türen/Licht/Transponder per Remote-Panel statt vor Ort), **Droid-Swarm-Uplink** (`+2` gleichzeitige Direktbefehle für Bots), oder **Chrome-Kompressor** (`+25` Extra-Kapazität ohne Deck-Funktion).

---

## 5. Daten-Schema-Vorschau (`godot_project/data/`)

```json
{
  "species_id": "keth_hauler",
  "display_name": "Keth (Schwerlaster)",
  "base_carry_kg": 70,
  "cyberware_cap_bonus": 0,
  "customs_heat_base": 0.05,
  "arm_cost_discount": 2,
  "starting_skill_bonuses": { "physique": 1 }
}
```
Alle Spezies, Morphologien, Skills und Implantate werden wie Schiffe/Bots über `DataRegistry` geladen und sind vollständig über `user://mods/<mod_name>/data/` erweiterbar.
