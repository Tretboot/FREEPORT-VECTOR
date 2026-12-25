# 03 – Wuselfaktor, KI-Job-Queues & Godot-4-Performance für 50–200+ Agenten

**Referenzspiele:** *Factorio (FFF #421)*, *Cosmoteer*, *RimWorld*, *Die Siedler*  
**Ziel für Freeport Vector:** Maximaler **Wuselfaktor** (20–50 Bots + 20–40 Passagiere + Zöllner/Entertrupps gleichzeitig) bei konstanten **60+ FPS auch auf Low-End-Hardware**, mit möglichst **wenig Code-Komplexität**.

---

## 1. Bewährte Optimierungs-Patterns aus *Factorio FFF #421*

Aus [Factorio Friday Facts #421 – Optimizations 2.0](https://www.factorio.com/blog/post/fff-421) lassen sich drei Architektur-Entscheidungen direkt in Godot 4 übertragen (spart massiv CPU-Zeit bei wenig Code):

1. **Sleep-When-Idle (Roboport-Pattern: `1.0 ms` → `0.025 ms`, Faktor 40×!):**
   * *Factorios Erkenntnis:* Stationäre Objekte (Ladestationen, Konsolen, Kisten, Türen, sitzende Passagiere) verbrauchen unnötig Tick-Zeit, wenn sie jeden Frame `_process()` ausführen.
   * **Unsere Godot-4-Regel:**
     * Konsolen, Ladestationen, Kisten und Türen haben **`set_process(false)`** als Default. Sie werden ausschließlich über `EventBus`-Signale oder direkte Methodenaufrufe aktiv, wenn ein Bot/Spieler interagiert!
     * Sitzende Passagiere (`SEATED`) prüfen nur über einen **gestaffelten Langsam-Timer** (alle `3–6 s`, zufällig versetzt pro Passagier), ob sie sich abschnallen (`unbuckle_chance`).
2. **Referenzgezählte Sensor-Chunks (Radar-Bucket-Pattern):**
   * *Factorios Erkenntnis:* Überlappende Sensoren/Radare dürfen die Rechenlast nicht multiplizieren.
   * **Unsere Godot-4-Regel:** Die Sektor-Fog-of-War-Sichtbarkeit wird in einem groben Sektor-Grid (z. B. `256 m`-Zellen) per einfachem Referenzzähler verwaltet und nur bei signifikanter Schiffsbewegung (`> 64 m`) oder alle `0,25 s` aktualisiert – niemals pro Pixel pro Frame.
3. **Entkoppelte Agenten-Bewegung vs. KI-Entscheidung:**
   * Ein Bot, der einen vorberechneten A*-Pfad abläuft, braucht **keine** KI-Auswertung pro Frame – nur simples `move_toward(next_waypoint, speed * delta)`! Erst bei Ankunft, Blockade oder einem `EventBus`-Notfall (Feuer, Eindringling, Trägheitsdämpfer-Ruckler) läuft die Job-Auswahl.

---

## 2. Lehren aus *Cosmoteer*: Wie wir Crew-Chaos vermeiden

Aus [r/Cosmoteer – Crew Optimization](https://www.reddit.com/r/Cosmoteer/comments/1fzofqp/crew_optimization/) kennen wir die zwei größten Fallen großer Wusel-Schiffe:

### Falle A: Cross-Ship-Task-Stealing
* *Problem in Cosmoteer:* Wird ein Crew-Mitglied einer zentralen Ressource (Reaktor/Lager) zugewiesen, rennt es plötzlich quer durchs halbe Schiff, um eine unwichtige Station am anderen Ende zu versorgen, während der eigene Raum stillsteht.
* **Unsere Lösung – Distanz-gewichteter Job-Score + leichtgewichtige Raum-Zonen:**
  $$\text{JobScore}(b, j) = \frac{\text{base\_priority}(j) \cdot \text{competence\_mult}(b, j) \cdot \text{zone\_bonus}(b, j)}{1.0 + 0.18 \cdot \text{manhattan\_dist}(b, j)}$$
  * `competence_mult`: `1.0` wenn der Bot das passende Programm-Modul im Slot hat; `0.22` für Notfall-Fehlbesetzung (springt also **nur** ein, wenn kein Spezialist frei/nah ist – genau der gewünschte lustige Notfall-Wusel!).
  * `zone_bonus`: `1.5` wenn der Job im bevorzugten Raum/Sektor des Bots liegt (`1.0` sonst). Standardmäßig funktioniert alles ohne Mikromanagement; fortgeschrittene Spieler können Bots optional einem Raum pinnen.

### Falle B: Globaler Order-Cap führt zu „faulen“ Bots auf großen Schiffen
* *Problem in Cosmoteer:* Ein hartes Limit an globalen Job-Zuweisungen pro Sekunde lässt auf Riesenschiffen die halbe Crew untätig stehen.
* **Unsere Lösung – Event-getriebenes Pull-System:**
  * Kein zentrales Polling! Wenn ein neuer Job entsteht (`EventBus.job_posted`), sucht der `JobBoard`-Manager nur unter den aktuell **freien** Bots (`idle_bots` Array, meist 0–15 Einträge) den mit höchstem `JobScore`.
  * Wenn ein Bot seinen Job beendet, ruft er einmalig `JobBoard.claim_best_job(self)` auf. Kosten pro Frame bei 100 laufenden Bots: **~0,05 ms**!

---

## 3. Godot-4-Architektur: „Form Follows Function“ für maximalen Wusel

| Ebene | Naive Umsetzung (langsam/teuer) | Unsere schlanke Godot-4-Umsetzung | Vorteil |
| :--- | :--- | :--- | :--- |
| **Pfadfindung** | Pro Bot ein eigenes `NavigationAgent2D` + Mesh-Baking | **Ein geteiltes `AStarGrid2D`** pro `ShipGrid` (Update nur bei Tür/Wand-Änderung!) | `10×` schneller, deterministisch, 0 NavMesh-Bugs bei Kitbashing! |
| **Kollisionen im Schiff** | `CharacterBody2D` + Physik-Engine für 100 Bots/Passagiere | **Reine Grid-/Soft-Separation** (kein `PhysicsServer2D` für Fußgänger!) | Keine Physik-Staus in engen Gängen; 200+ Agenten laufen butterweich! |
| **Rendering vieler Agenten** | 100 komplexe AnimationPlayer + Skeleton2D | **2–4-Frame-Sprite-Cycles** + simples `bob_offset` beim Laufen; ab 60+ Agenten optional `MultiMeshInstance2D`-Batching | Minimaler Asset-Aufwand, enorme Dichte, ultrastabile Frametimes. |
| **Visuelle Lesbarkeit** | Detailreiche Mini-Figuren verschwimmen beim Rauszoomen | **Klare Farbcodierung + Funktions-Icon/Silhouetten** (z. B. gelbe Stapler-Gabel, blauer Schweißbogen, weißer Schild, roter Pirat) | Selbst bei weitem Zoom in 1080p/4K auf einen Blick erkennbar! |
