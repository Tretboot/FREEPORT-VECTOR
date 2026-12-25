# 01 – Sensoren, Stealth, Schmuggel & Zoll-Inspektionen

**Referenzspiele:** *Starsector*, *Contraband Police*, *Prison Architect*  
**Ziel für Freeport Vector:** Spannender, physisch greifbarer Schmuggel mit 100 % nachvollziehbaren Regeln – **ohne** frustrierende Blackbox-Würfel.

---

## 1. Sensor- & Erkennungs-Mathematik (Vorbild: *Starsector*)

Laut [Starsector Wiki – Sensors](https://starsector.wiki.gg/wiki/Sensors) nutzt *Starsector* eines der elegantesten Sensor-Modelle im Genre, weil es **additiv, symmetrisch und direkt auf dem Bildschirm ablesbar** ist:

$$\text{DetectionRange}(A \to B) = \text{SensorStrength}_A + \text{SensorProfile}_B$$

* **Sensor Strength (`S`):** Wie weit *du* sehen kannst (skaliert mit Sensor-Upgrade & Schiffsgröße).
* **Sensor Profile (`P`):** Wie weit *andere* dich sehen können (skaliert mit Hüllengröße, Triebwerks-Hitze, aktivem Transponder).
* **Konkrete *Starsector*-Richtwerte als Balancing-Anker:**
  * **Transponder AN:** `+1000` Sensor-Profil (legal, aber weithin sichtbar wie ein Leuchtturm).
  * **Cold Running / „Go Dark“:** `-50 %` Profil (`-75 %` mit hohem `PILOTING`/`SUBTERFUGE`-Skill).
  * **Aktiver Sensor-Ping (Active Burst):** `+3000` eigene Reichweite, aber `+5000` eigenes Profil (Risk-Reward: du siehst alles, aber alle sehen dich!).
  * **Vollgas / Emergency Burn:** `+50 %` bis `+100 %` Profil, `-50 %` eigene Sensor-Klarheit.
  * **Umgebungs-Terrain (*Die Drift* / Nebel / Magnetfeld):** `-50 %` Erkennungsreichweite bzw. Profil; in dichten Wrack-Feldern noch stärker.

### Direkt-Übersetzung für *Freeport Vector*
1. **Einheitliches Meter-Raster:** `1 Grid-Tile = 1 m` im Schiff; im Sektor arbeiten wir in Metern (`500 m` bis `15.000 m`).
2. **Start-Frachter (*MV Kestrel-7*, Mk-I-Sensor):**
   * `sensor_strength = 900 m` (du siehst beim Herauszoomen nur dein nahes Umfeld scharf – genau passend zu „kleines Schiff / schwache Sensoren = kleiner Sichtbereich“).
   * `base_sensor_profile = 450 m` (Transponder AUS) bzw. `1450 m` (Transponder AN).
   * **Cold Running (Triebwerke & Transponder aus in *Der Drift*):** `450 m * 0.35 = 157 m` → Zoll-Korvette (`sensor_strength = 1200 m`) entdeckt dich erst unter `1357 m` (im dichten Trümmerfeld `× 0.5` = `~680 m`).
3. **UI-Feedback (übernommen von *Starsector*):** Beim Hovern über eine Patrouille zeichnen wir in der Sektor-Ansicht **live die exakte Erkennungslinie** (3 gebogene Bögen am Zielschiff), sodass der Spieler *sofort* sieht, ob er durch Einschalten von Cold Running oder Abtauchen hinter ein Wrack unsichtbar wird.

---

## 2. Warum *Starsector*-Spieler „Shielded Cargo Holds“ hassen – und wie wir es besser machen

Auf [Starsector Wiki – Shielded Cargo Holds](https://starsector.wiki.gg/wiki/Shielded_Cargo_Holds) und in [r/starsector](https://www.reddit.com/r/starsector/comments/1eblrke/anyone_know_in_2024_whats_the_deal_with_shielded/) zeigt sich eine klare Lektion:

* **Starsectors Formel:**
  $$P_{\text{caught}} = \frac{\text{illegalCargo}}{\text{totalCargo}} \cdot \left(0.25 + 0.75 \cdot \left(1 - \frac{\text{shieldedCap}}{\text{totalCap}}\right)\right) \cdot 2$$
* **Spieler-Feedback aus Reddit (`+41`, `+17`, `+5`):**
  * Weil immer noch ein Rest-RNG bleibt („they randomly decide not to work“), meiden erfahrene Spieler abgeschirmte Laderäume komplett und setzen nur auf maximale Geschwindigkeit oder Transponder-Ausweichen.
  * **Was Spieler sich stattdessen wünschen:** Verlässliche **100 %-Tarnung** bis zur echten physischen Kapazitätsgrenze gegen normale Vorbeiflug-Scans – Risiko entsteht nur, wenn man *überlädt* oder einen Fehler macht!

### Konsequenz für *Freeport Vector* (Deterministischer Physik-Schmuggel)
1. **Vorbeiflug-Scan (Außen-Scan):**
   * Ware im **Doppelboden** oder hinter einer **Geheimwand** hat **100 % Immunität** gegen flüchtige Vorbeiflug-Scans – **solange**:
     * a) kein unverdeckter **Volumen-Widerspruch** (`hidden_tiles / hull_tiles > 0.15`, es sei denn durch Dummy-Tanks/Kühlschächte erklärt) auffällt, **oder**
     * b) schwere legale **Außen-Container** einen physischen **Scan-Schatten** (Ray-Cast!) über die Geheimraum-Wand werfen.
2. **Deckfracht-Verdünnung beim Boarding (physisch statt RNG):**
   * Wir übernehmen das geniale Verhältnis `illegal / total` aus *Starsector*, aber **als physische Inspektions-Zeit**:
   * Jede sichtbare legale Deckfracht-Kiste im Frachtraum kostet den Zöllner `2.5 s` Prüfzeit (Scanner-Sweep). Bei `45 s` Zeitbudget und 12 legalen Kisten + 20 Passagieren bleibt dem Zöllner kaum Zeit, jede Wand abzuklopfen!

---

## 3. Inspektions-Pacing, Hinweise & Druck-Fenster (Vorbild: *Contraband Police* & *Prison Architect*)

Aus [Contraband Police Wiki – Contraband](https://contraband-police.fandom.com/wiki/Contraband) und [Prison Architect Wiki – Contraband](https://prisonarchitect.paradoxwikis.com/Contraband) ergeben sich 4 starke Design-Regeln für unsere **Zoll-Inspektion an Bord**:

1. **Versteck-Tiers mit klarer Risiko-Leiter:**
   * **Tier 0 (Offen / Lose):** Sofort erkannt, sobald Sichtkegel des Zöllners das Tile trifft.
   * **Tier 1 (Getarnt in legaler Fracht / Doppelboden):** Wird nur gefunden, wenn der Zöllner das konkrete Tile inspiziert (Dauer abhängig von `concealment_rating` und Spieler-`SUBTERFUGE`).
   * **Tier 2 (Geheimraum hinter Falschwand):** Zöllner ignoriert die Wand komplett, **außer** `suspicion >= 60 %` ODER Außen-Volumen-Check schlägt Alarm (`void_ratio > 15 %`).
2. **Zöllner haben ein „Übergriff-Limit“ (gespiegelte *Contraband-Police*-Strafe):**
   * In *Contraband Police* zahlt der Beamte Strafe, wenn er unschuldige Fahrzeuge aufbricht.
   * In *Freeport Vector* bedeutet das: Ein Zöllner bricht Verkleidungen erst ab `suspicion >= 60 %` auf – darunter läuft er nach Ablauf seines Zeitbudgets (`45–60 s`) ab und erteilt Freigabe!
3. **Kurze, adrenalinhaltige Entscheidungsfenster (7-Sekunden-Regel):**
   * Wird ein Köder-Fach oder Schmuggelgut entdeckt, öffnet sich ein kurzes, dramatisches Reaktionsfenster (Bestechen / „Reumütiges Geständnis“ beim Köder-Fusel / Trägheitsdämpfer-Schub-Trick / Explosionskopf-Bot auslösen / Flucht).
4. **Spuren & „Tells“ (für beide Seiten lesbar):**
   * Unruhige Passagiere, falsch platzierte Geheimwände, unruhige Bots oder zu hohe Cyberware-EM-Signaturen liefern sichtbare Hinweise (`+10 % Verdacht: Verdächtiger Hohlraum` / `+15 % Verdacht: Passagier fummelt an Schott`). So weiß der Spieler **immer**, *warum* der Zöllner misstrauisch wurde.
