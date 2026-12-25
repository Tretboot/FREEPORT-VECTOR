# 04 – Charakter-Generator, Morphologie (Extra-Arme / Aliens) & Cyberware-Mathematik

**Referenzspiele:** *Caves of Qud*, *Cyberpunk 2077 (Update 2.0/2.1)*  
**Ziel für Freeport Vector:** Ein ausdrucksstarker, inklusiver Charakter-Start (Geschlecht/Divers, Aliens, 2–4 Arme) mit **echten mechanischen Tradeoffs** und einem motivierenden Ripperdoc-/Cyberware-Upgrade-Pfad.

---

## 1. Point-Buy-Balance für Extra-Arme & Morphologie (Vorbild: *Caves of Qud*)

Laut [Caves of Qud Wiki – Multiple Arms](https://wiki.cavesofqud.com/wiki/Multiple_Arms) ist *Multiple Arms* eines der beliebtesten, aber auch am stärksten ausbalancierten Morphologie-Features in RPGs. Warum es dort **nicht** übermächtig ist:

1. **Spürbare Charakter-Erstellungskosten:** Kostet **4 Mutationspunkte** beim Start (also signifikante Opportunitätskosten gegenüber anderen Skills/Stärken).
2. **Natürliche Equipment- & Logistik-Tradeoffs:** Weil Schutzwerte (`AV`/`DV`) über alle Gliedmaßen gemittelt werden, braucht ein 4-armiger Charakter **mehr/speziellere Ausrüstung** (teurere Raumanzüge/Panzerung), um denselben Schutz zu erreichen.
3. **Klare lineare Skalierung:** Zusätzliche Offhand-Chance startet moderat (`10 %` auf Lvl 1, `+3 %` pro Level) statt sofort alles zu verdoppeln.

### Direkt-Übersetzung für *Freeport Vector*
Ein Captain mit 3 oder 4 Armen (per Alien-Spezies oder Cyber-Rig) ist im Schmuggel-Alltag **sofort haptisch spürbar**, aber fair bezahlt:

| Arm-Option | Start-Kosten (Skillpunkte) | Physische Vorteile an Bord | Echte Nachteile / Tradeoffs |
| :--- | :---: | :--- | :--- |
| **2 Arme (Standard)** | `0` | Normaler Start-Skillpool (`18 Pkt`), Standard-Ausrüstungspreise. | Schwere 2-Mann-/Außen-Container benötigen Logistik-Bot oder Exoskelett. |
| **3 Arme (Asymmetrisch / Servo-Mount)** | `-2` | **`+40 %` Traglast**; kann 1-Hand-Kiste tragen **und** gleichzeitig Konsole bedienen / Tür verriegeln. | **`+5 %` Basis-Zoll-Auffälligkeit** (merkliche Silhouette auf Fahndungslisten), `+15 %` Anzug-/Rüstungskosten. |
| **4 Arme (Schwerlast-Alien / Dual-Harness)** | `-4` | **`+100 %` Traglast** (schleppt schwere Fracht-Pods & 2-Mann-Kisten **komplett allein** ohne Bot!), kann **Waffe + Kiste** oder **2 Tools parallel** nutzen (`+25 %` manuelles Reparatur-/Umladetempo). | **`+15 %` Basis-Zoll-Auffälligkeit** (schwerer in der Menge unterzutauchen!), `+30 %` Anzug-/Cyber-Arm-Upgrade-Kosten, braucht 20 % mehr Ausdauer bei Dauersprint. |

> **Design-Vorteil:** Wer einen 4-armigen Schwerlast-Alien spielt, spart sich am Anfang einen Logistik-Bot und lädt Schmuggelware blitzschnell um – hat dafür weniger Startpunkte in `CHARISMA`/`SUBTERFUGE` und fällt Zöllnern schneller auf!

---

## 2. Cyberware-Kapazität & Overclock-Risiko (Vorbild: *Cyberpunk 2077* 2.0/2.1)

Aus [Cyberpunk Wiki – Cyberware Capacity](https://cyberpunk.fandom.com/wiki/Cyberpunk_2077_Stats) und [Edgerunner (Perk)](https://cyberpunk.fandom.com/wiki/Edgerunner_(perk)) übernehmen wir das **sauberste Implantat-Balancing-System moderner RPGs**:

### *Cyberpunk 2077* Original-Formeln (Referenzwerte)
* **Basis-Kapazität:** `24` auf Level 1, **`+3` pro Level** (Basis-Cap `201` auf Level 60).
* **Zusätzliche Quellen:** Kapazitäts-Shards (Loot/Wracks, max. `+74`), Engineering-Skill (`+15`), Perks (`+20`), optionaler *Chrome Compressor* im OS-Slot (`+70`, opfert dafür Cyberdeck/Sandevistan).
* **Overclock-Mechanik (*Edgerunner*):** Erlaubt Überschreitung des Limits um bis zu `+50` Punkte, kostet aber **`-0.5 %` max. HP pro Überpunkt** und erzeugt eine **`0.1 %` Fury/Glitch-Chance pro Überpunkt** bei Stress/Kampf.

### Direkt-Übersetzung für *Freeport Vector* (kompakt & schmuggel-spezifisch)
Wir skalieren die Zahlen schlank und transparent (ohne 60-Level-MMO-Grind):

$$\text{CyberwareCap} = 20 + \text{SpeciesBonus} + (\text{ENGINEERING} \times 3) + \text{InstalledCapacityShards}$$

* **Startwert (typisch):** `26–35` Kapazität (reicht für 1–2 kleine Start- oder Früh-Implantate).
* **Late-Game (mit Wrack-Shards & Ripperdoc-Upgrades):** `~80–110` Kapazität.
* **Overclock-Zone („Schwarzmarkt-Chrom“ in *Keller 7*):**
  * Spieler dürfen ihre Kapazität bewusst um bis zu **`+20` Punkte überziehen**!
  * **Preis pro Überpunkt:**
    * `-1 %` maximale Captain-HP / Ausdauer,
    * **`+1.2 %` EM-Signatur bei Zoll-Body-Scans** (Zoll-Scanner schlagen bei hochverchromten Schmugglern schneller Alarm – perfekt thematisch passend!),
    * bei Stress/Treffern kleine **CRT-Optik-Glitches** (kurzer visueller Cyber-Flacker-Effekt, kein unkontrollierbarer Kontrollverlust!).
* **6 klare Implantat-Slots (statt 11+ wie in AAA):**
  1. **Optik** (z. B. *Kestrel-Kiroshi Mk.I*: zeigt Zöllner-Sichtkegel & versteckte Schmuggel-Hotspots schärfer; Mk.II: erkennt Undercover-Piraten-Tells!)
  2. **Nervensystem** (z. B. *Reflex-Buffer*: verlangsamt die Zeit in Detail-Panels auf 10 % statt Vollpause bzw. gibt Extra-Sekunden im 7-Sekunden-Bestechungs-/Notfallfenster!)
  3. **Arme / Greifer** (z. B. *Hydraulik-Greifer* für `+40 %` Traglast oder *Schock-Klemmen* für nicht-tödliches Festsetzen von Piraten)
  4. **Torso / Schmuggel-Kavität** (z. B. *Blei-Unterhaut-Tresor*: schmuggelt 1 kleines Hochwert-Item wie Datenchips/Codes **im eigenen Körper**!)
  5. **Skelett** (z. B. *Stabilisations-Wirbelsäule*: Immun gegen den eigenen „Kaputte-Trägheitsdämpfer“-Schub-Trick!)
  6. **OS / Deck-Link** (Wahl zwischen *Cyberdeck* für Remote-Tür-/Licht-/Transponder-Hacks, *Bot-Uplink* für `+2` gleichzeitige Bot-Befehle, oder *Chrome-Kompressor* für `+25` Extra-Kapazität).
