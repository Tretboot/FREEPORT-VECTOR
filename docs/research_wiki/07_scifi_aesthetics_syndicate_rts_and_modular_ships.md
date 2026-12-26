# 07 – Sci-Fi-Ästhetik (Blade Runner, Wing Commander 3/4, Shadowrun, LEGO Space) & Syndicate-RTS-Crew-Steuerung

**Recherchiert via:** `/firecrawl-deep-research` (Quellen-Ledger unten)  
**Ziel:** Übersetzt unsere kulturellen und visuellen Sci-Fi-Leitsterne in eine **kohärente, unverwechselbare, nicht-braune Ästhetik** und eine **knackige RTS-/Syndicate-Crew-Steuerung** in Godot 4.

---

## 1. *Blade Runner* & Neo-Noir-Farbtheorie (Warum wir KEIN Braun brauchen)

Aus der Neo-Noir-/Cyberpunk-Farbanalyse ([ColorArchive – Cinematic Neon Noir](https://colorarchive.org/collections/cinematic-neon-noir/), [Paradigm Press – Cyberpunk Color Aesthetics](https://www.paradigmpress.org/as/article/view/126/113)) ergibt sich das Geheimrezept für atmosphärisches Sci-Fi **ohne dreckiges Rost-Braun**:

* **Regel der 3 gezielten Lichtpools auf kühlem Schatten:**
  * **Basis-Hintergrund (70 % der Fläche):** Sehr tiefe, entsättigte **kühle Blau-Schwarz- & Schiefer-Töne** (`#0D1424`, `#1B263B`, `#222D44`, `#303336`) – beruhigt das Auge und lässt Wusel-Agenten sofort herausstechen.
  * **3 bewusste Funktions-Lichtquellen (30 % Akzente):**
    1. **Aqua / Cyber-Cyan (`#20D5D5` / `#22E3FF`):** Sensoren, Reaktor, Hologramme, ausgewählte RTS-Einheiten, Autopilot-Kurs.
    2. **Klares Natrium-Gold / *Wing-Commander*-Bernstein (`#F2B134` / `#D0BE62`):** Warme Raumbeleuchtung, Bar-Stimmung, Fracht-Markierungen, Geschwader-Streifen, unidentifizierte Radar-Pings.
    3. **Neo-Noir-Violett / Neon-Magenta (`#FF3E8A` / `#7B2CBF`):** Untergrundclub *Keller 7*, Cyberware-Overclock, Fixer/Hacker-Visiere, Gefahrenzonen.
* **Symbolische Wirkung:** Kühle Schatten geben Sauberkeit & Modernität; warme Gold-/Bernstein-Pools verhindern, dass das Spiel steril wie ein Krankenhaus wirkt!

---

## 2. *Wing Commander III & IV* + 80er/90er *LEGO Space* (Schiffsdesign & Modularität)

Aus der historischen Design-Analyse zu [*Wing Commander III/IV*](https://www.filfre.net/2021/03/wing-commander-iii/) und [1990s LEGO Space (*M:Tron*, *Blacktron II*, *Ice Planet*)](https://ancworlds.wordpress.com/2017/05/30/imagining-the-future-in-bricks-the-designs-of-lego-space-part-2-the-90s/):

1. ***Wing Commander III & IV* Farb- & Hüllen-DNA:**
   * Statt eintönigem Grau oder Rost: **sauberes Militär-/Grenzland-Titan-Hellgrau & dunkles Stahlblau** mit **prägnanten, funktionalen Farbstreifen** (Gold-Gelb, Tiefrot, Cyan), sichtbaren Wartungsluken, klaren Cockpit-Glaskuppeln und charaktervollen, charismatischen Crew-Gesprächen zwischen Einsätzen (*Border Worlds*/*Price of Freedom*-Stimmung: korrupte Bürokratie vs. Freiheits-Schmuggler!).
2. **80er/90er *LEGO Space* als Geheimwaffe für modulares Kitbashing:**
   * **M:Tron (1990):** Pionier der *industriellen Arbeiter-Sci-Fi* im Spielzeugdesign – standardisierte **Magnet-Frachtboxen** (1:1 Vorbild für unsere **Mag-Clamp-Außen-Container**!) und sofort lesbare Kontrastfarben!
   * **Ice Planet (1993) & Classic Space:** Kühles **Weiß + Blau + leuchtendes Neon-Akzent-Cockpitglas** (exakt unsere nicht-braune Farb-Richtung!).
   * **Standardisierte Modul-Buchten (*Blacktron II*):** Austauschbare Cockpit-Pods, Seiten-Container und Antriebs-Blöcke machen unsere **asymmetrischen Frankenstein-Schiffe** sofort visuell logisch: Man *sieht*, wo ein Modul angeschweißt wurde!
3. **Asymmetrische Frachter-Silhouette (Funktionale *Millennium-Falcon*-DNA ohne Kopie):**
   * Versetztes Steuerbord-/Backbord-Cockpit (freie Sicht auf die eigene Fracht-Andockzange!),
   * Zwei vordere Utility-Ausleger/Andock-Prongs für Außen-Container,
   * Seitlich ausladende Maschinen-/Sensor-Sektion → erzeugt **sofort eine ikonische Silhouette**, die beim Herauszoomen aus 2 km Entfernung unverwechselbar ist und unsere `CoM`-Schwerpunkt-Physik direkt sichtbar macht!

---

## 3. *Syndicate (1993)* & *Syndicate Wars*: RTS-Squad-Steuerung, IPA-Boost & Konzern-Lore

Aus [Wikipedia – Syndicate (1993)](https://en.wikipedia.org/wiki/Syndicate_(1993_video_game)), [Syndicate Wiki – Agents](https://syndicate.fandom.com/wiki/Agents_(Syndicate)) und [CRPG Addict – Syndicate (1993)](http://crpgaddict.blogspot.com/2024/08/brief-syndicate-1993.html):

### Was wir für *Freeport Vector* direkt übernehmen:
1. **4-Agenten-Squad-Leiste + RTS-Gruppierung (`1`–`4`):**
   * Im Innenraum (und beim Entern fremder Schiffe!) funktioniert die Crew-Steuerung wie eine knackige Mischung aus **RTS und *Syndicate***:
   * **Box-Select (`LMB`-Ziehen)** oder Klick + `Shift`-Klick markiert beliebige Crewmitglieder & Bots.
   * **`Strg+1..4`** speichert Squad-Gruppen; **`1..4`** wählt sie blitzschnell an (inkl. schwebender Mini-Gruppennummer über den Köpfen wie in *Syndicate*!).
   * **`RMB`** schickt die ganze Gruppe in Formation (geteilte Pfad-Vorberechnung auf `AStarGrid2D`) zu einer Tür, Luftschleuse, Frachtbucht oder einem Eindringling!
2. **Modernisiertes *Syndicate*-IPA-System → „Taktik-Stance & Overdrive“:**
   * In *Syndicate* steuerten 3 Echtzeit-Regler (*Intelligence*, *Perception*, *Adrenaline*) das Agenten-Verhalten (hochgedreht = extrem schnell/reaktionsstark, aber danach Erschöpfung/Abklingzeit).
   * **Schlanke *Freeport-Vector*-Version (kein Mikromanagement-Overkill!):**
     * **4 klare Squad-Haltungen (1 Klick):** `AUTO-WUSEL` (normale Job-Queue) · `WACHE / SCHOTT HALTEN` · `ENTERN / FESTSETZEN` · `VERSTECKEN / ALARM` (sofort Schmuggelware umladen & Geheimwand schließen!).
     * **Overdrive / Adrenalin-Schub (`Boost`-Button):** Gibt dem ausgewählten Squad für `12 s` `+45 %` Lauf- & Arbeitstempo (perfekt in den letzten 10 Sekunden vor einer Zoll-Inspektion oder beim Enterkampf!), danach `20 s` Cooldown / Ausdauer-Erholung.
3. **Konzern-Dystopie & *Persuadertron*-Inspiration:**
   * Konzern-Syndikate kämpfen im *Kestrel-Rand* um Monopole, Handelsrouten und Chips → perfekter Nährboden für unsere Grauzonen-Fraktionen (*Kestrel-Zoll*, *Keller-7-Fixer*, *M.S. Fortuna Rex*).
   * Ein spätes High-Tech-Cyberdeck / Gadget („**Override-Pulse**“) kann sogar feindliche Sicherheits-Bots auf fremden Schiffen temporär umdrehen – eine augenzwinkernde Hommage an das *Persuadertron*!

---

## 4. *Shadowrun* & *Ghost in the Shell*: Fixer-Aufträge, Charme & Synthetik-Hüllen

Aus [Shadowrun Wiki – Essence](https://shadowrun-series.fandom.com/wiki/Essence) und [r/Shadowrun – Fixer & Mr. Johnson](https://www.reddit.com/r/Shadowrun/comments/snehz9/question_about_johnson/):

* **Zweistufiges *Shadowrun*-Auftragsmodell (Fixer ↔ Auftraggeber):**
  * Der **Fixer** in der Bar (*Rostige Düse*) oder im Club (*Keller 7*) vermittelt und prüft anonyme Auftraggeber („Johnsons“) – Spieler können vor Annahme **Legwork/Infos** zukaufen (Sicherheitscodes, Patrouillen-Routen, Verrats-Risiko prüfen!).
* ***Essence* → Soziale Wärme vs. Chrom/Roboter:**
  * Wie in *Shadowrun* kostet starkes Verchromen (oder das Spielen eines **Voll-Roboters**) soziale Wärme (`CHARISMA`-Malus bei biologischen Zöllnern & Bürokraten), während man enorme technische/physische Stärke gewinnt.
* ***Ghost-in-the-Shell*-Synthetik-Ästhetik für Roboter & charmante Crew:**
  * Voll-Roboter müssen keine klobigen Blechkisten sein: Spieler können zwischen **Industrie-Chassis** und eleganter **Synthetik-Hülle** (*Ghost in the Shell*-Thermoptik-/Chassis-Stil: glatte synthetische Haut mit technischen Nähten, Anschlüssen, taktischem Gurtzeug & modularen Tool-Platten, die sensible Bereiche geschmackvoll abdecken) wählen.
  * **Prozeduraler NPC-Random-Generator (`NpcGenerator`):** Generiert vielfältige, charmante Crew-Kandidaten, Passagiere, Fixer & Piraten aus modularen Daten-Tabellen (Spezies, Frisur, Haarfarbe, Gesichts-Preset, Outfit-Farbschema, Persönlichkeits-Trait), wobei **Portrait und 4-Layer-Wusel-Sprite immer 100 % synchron sind**!

---

## Quellen-Ledger (Deep Research Runde 2)

| Quelle | URL | Kernaussage |
| :--- | :--- | :--- |
| ColorArchive | [Cinematic Neon Noir Palette](https://colorarchive.org/collections/cinematic-neon-noir/) | 3 gezielte Neon-/Natrium-Lichtpools (`#20D5D5`, `#D0BE62`, `#24137C`) auf kühlem Blau-Schwarz statt Braun. |
| Paradigm Press | [Color Aesthetics of Cyberpunk Movies](https://www.paradigmpress.org/as/article/view/126/113) | Farbsymbolik künstlicher Lichtquellen auf dunklem Grund (*Blade Runner 2049*). |
| Ancient Worlds | [Designs of LEGO Space Part 2 – the 90s](https://ancworlds.wordpress.com/2017/05/30/imagining-the-future-in-bricks-the-designs-of-lego-space-part-2-the-90s/) | Industrielle *M:Tron*-Magnet-Fracht, standardisierte Modul-Pods (*Blacktron II*) & blau-weiß-neon *Ice Planet*-Kontrast. |
| The Digital Antiquarian | [Wing Commander III](https://www.filfre.net/2021/03/wing-commander-iii/) | Kino-Inszenierung, charismatische Crew-Interaktionen & Übergang zur düstereren *Wing Commander IV*-Grenzland-Ästhetik. |
| Wikipedia / CRPG Addict / Syndicate Wiki | [Syndicate (1993)](https://en.wikipedia.org/wiki/Syndicate_(1993_video_game)) · [CRPG Addict Review](http://crpgaddict.blogspot.com/2024/08/brief-syndicate-1993.html) · [Agents IPA](https://syndicate.fandom.com/wiki/Agents_(Syndicate)) | 4-Agenten-Squad-Steuerung mit Kopfnummern, Gruppen-Klick-Steuerung, Echtzeit-IPA-Regler, Persuadertron & Konzern-Lore. |
| Shadowrun Wiki / r/Shadowrun | [Essence](https://shadowrun-series.fandom.com/wiki/Essence) · [Fixer & Johnson](https://www.reddit.com/r/Shadowrun/comments/snehz9/question_about_johnson/) | Fixer-Vetting vor Aufträgen & Essence/Cyberware-Tradeoff. |
