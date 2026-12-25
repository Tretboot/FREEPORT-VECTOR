# 02 – Schiffsphysik, Schwerpunkt-Drift, Salvage & UI-Anti-Patterns

**Referenzspiele:** *Cosmoteer*, *Ostranauts*, *Ports of Call*  
**Ziel für Freeport Vector:** Griffige, spürbare Masse-/Schub-Physik und spannende Schrott-Ökonomie – **ohne** zähe Balken-Warterei oder Inventar-Mikromanagement.

---

## 1. Empirische Schub-Masse-Kurve (Vorbild: *Cosmoteer*)

In [r/Cosmoteer – Thrust, mass, speed](https://www.reddit.com/r/Cosmoteer/comments/1mqv4l1/thrust_mass_speed/) wurde *Cosmoteers* exakte Geschwindigkeitskurve empirisch über 8 kN bis 708 kN Schub vermessen:

* **Unterhalb der Knick-Geschwindigkeit ($v < v_{\text{knee}} = 80\text{ m/s}$):**
  $$v_{\max} = 2.5 \cdot \frac{T}{m}$$
  *(vollständig linear – jede eingesparte Tonne Masse oder jedes abgeworfene Frachtmodul liefert sofort einen fühlbaren Geschwindigkeitsgewinn!)*
* **Oberhalb der Knick-Geschwindigkeit ($v \ge v_{\text{knee}}$):**
  $$v_{\max} = 35 \cdot \left(\frac{T}{m}\right)^{0.24}$$
  *(starker abnehmender Grenznutzen – verhindert, dass reine Triebwerks-Monster die Spielbalance brechen).*

### Direkt-Übersetzung für *Freeport Vector*
* Wir übernehmen exakt dieses **zweistufige Soft-Cap-Modell** (parameterisiert in `data/physics_config.json`):
  * Ein voll beladener Frachter mit 6 schweren Außen-Containern fliegt im linearen Bereich spürbar schwerfälliger (~45–60 m/s).
  * **Panik-Jettison bei 3 Fahndungssternen:** Klinkt der Spieler 2 Erz-Container aus, sinkt `m` abrupt → `T/m` springt nach oben → sofort spürbarer Flucht-Boost!
  * **Frankenstein-Kitbashing:** Wer 8 Triebwerke an ein Mini-Cockpit schweißt, rennt in das `^0.24`-Soft-Cap (plus massiven Sensor-Signatur-Anstieg!).

---

## 2. Asymmetrischer Schwerpunkt (`CoM`) & Drehmoment-Drift

Jedes Tile und jeder Außen-Container im `ShipGrid` besitzt `mass` ($m_i$) an Grid-Position $\vec{r}_i = (x_i, y_i)$ und optional einen Schubvektor $\vec{F}_j$ an Position $\vec{r}_j$:

1. **Schwerpunkt (Center of Mass):**
   $$\vec{r}_{\text{CoM}} = \frac{\sum_i m_i \vec{r}_i}{\sum_i m_i}$$
2. **Netto-Drehmoment beim Beschleunigen:**
   $$\tau_{\text{raw}} = \sum_j (\vec{r}_j - \vec{r}_{\text{CoM}}) \times \vec{F}_j$$
3. **Kompensation durch Pilot-Bot / Nav-KI / Spieler-Skill (`PILOTING`):**
   $$\tau_{\text{effective}} = \tau_{\text{raw}} \cdot \max\bigl(0,\; 1 - (\text{nav\_ai\_comp} + \text{pilot\_bot\_comp} + \text{piloting\_skill} \cdot 0.04)\bigr)$$
   * **Nav-KI Stufe 1 / 2 / 3:** `0.40` / `0.75` / `1.00` (verbraucht im Flug sichtbar RCS-Dampf-Partikel an der Gegenseite wie in `draft_01_space_com_drift_jettison.jpeg`!).
   * **Manuelles *Ports-of-Call*-Andocken:** Bei langsamen Andock-Manövern (`< 10 m/s`) bleibt die Winkel-Korrektur haptisch und verzeihend (Toleranzfenster skaliert transparent mit `PILOTING`).

---

## 3. Kritische Design-Lehren aus *Ostranauts* (Was wir übernehmen vs. strikt vermeiden)

Die aktuelle Analyse aus [Gamecritics – Ostranauts Review (Juli 2026)](https://gamecritics.com/gc-staff/ostranauts-review/) und `r/ostranauts` liefert eine glasklare Grenzziehung:

### Was funktioniert hervorragend (übernehmen!):
1. **Schrott-zu-Schiff-Fantasie:** Ein altes Wrack in *Der Drift* ausschlachten und echte Module an den eigenen Kahn schweißen.
2. **Taktile 80er-Cockpit-Konsolen:** Haptische Kippschalter, Anflug-Freigabe, greifbare Bedien-Panels (unser Amiga-/Comic-Cut-In-System!).
3. **Spürbarer ökonomischer Druck:** Andockgebühren, Salvage-Lizenzen, Treibstoff, Schlepper-Kosten und Bestechungsgelder halten den Schmuggel-Druck lebendig („legale Fracht deckt kaum die Fixkosten – *deshalb* schmuggelt man!“).

### Was Spieler frustriert (Anti-Patterns – für *Freeport Vector* gesperrt!):
| *Ostranauts*-Schmerzpunkt | Auswirkung laut Review/Forum | Unsere *Freeport-Vector*-Lösung |
| :--- | :--- | :--- |
| **Progress-Bar-Hölle** | Stundenlanges Warten auf Ladebalken für Türen, Kabel, Kisten & Gespräche („schlimmer als Hausarbeit“). | **Wusel-Bots übernehmen die Fleißarbeit** parallel im Hintergrund! Spieler-Interaktionen dauern `0,4–1,5 s` oder sind sofortige taktische Panels. |
| **Verschachtelte Sub-Inventare** | Kisten in Containern in Taschen → Klick-Orgie. | **Flaches 1-Ebenen-Grid:** Jede Kiste ist ein sichtbares Objekt auf einer Kachel; 1-Schritt-Drag-&-Drop oder Bot-Transportbefehl. |
| **Atemluft-/Batterie-Mikro** | Alle paar Minuten zurück zum Schiff wegen Anzug-Sauerstoff. | **Bereits als Anti-Feature im GDD gesperrt:** Keine O₂-/Gasdruck-/Temperatur-Simulation! |
| **Unerreichbare Defekte & stumme Zerstörung** | Kaputte Teile hinter Wänden oder Transponder beim Verschieben ohne Warnung zerstört. | **Erreichbarkeits-Prüfung** via `AStarGrid2D` im Werft-/Umbau-Modus + klare Warnung vor destruktiven Aktionen. |
| **Undurchsichtige Skill-/Stimmungsbalken** | Spieler versteht nicht, was ein Skill oder eine Stimmung bewirkt. | **Jeder Skill & jeder Dialog-Check** zeigt im Tooltip die exakte Formel (z. B. `Basis 40% + Charisma 20% = 60%`). |
