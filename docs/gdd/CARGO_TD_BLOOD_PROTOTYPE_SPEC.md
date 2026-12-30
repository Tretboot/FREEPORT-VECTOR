# FREEPORT VECTOR — „Cargo Barricade“: Stacking × Ship-Balance × Boarding Tower Defense (GDD & Blood-Prototyp-Spec)

Stand: 2026-12-30 · Gespiegelt in `G:\AgentHome\bloodshot\local-notes\CARGO_TD_BLOOD_PROTOTYPE_SPEC.md`.

---

## 1. Kern-Gameloop — Warum diese Kombination genial ist

Zwei einfache, intuitiv lesbare Mechaniken erzeugen eine einzigartige taktische Spannung im eigenen Frachtraum:

1. **Phase A — Flug- & Start-Vorbereitung (Merge-Stacking + `CoM`-Balance):**
   - Nach der harten Re-Entry-Landung aus dem Intro liegt die Fracht chaotisch im Frachtraum verstreut (Schwerpunkt `CoM` ist stark im roten Bereich → Schiff kann so nicht sicher starten!).
   - **Visuelles Onboarding (kein Rätselraten mehr!):** Ein pulsierender **Cyan-Zielkreis + gezogener Pfeil** markiert die erste bewegliche Kiste und einen freien Slot bzw. eine identische Kiste (*„Kiste ziehen → auf gleiche Kiste stapeln (bis 3 hoch) → Schwerpunkt-Fadenkreuz in den grünen Zielring balancieren“*).
   - **3-Hoch-Merge-Stacking:** Zieht der Spieler eine identische Kiste auf eine andere, rastet sie als **Stapel (Stufe 1 → 2 → 3)** ein:
     - Spart wertvolle Bodenfläche im Frachtraum,
     - konzentriert Masse auf ein Feld (starker Hebel für den **Schiffsschwerpunkt `CoM`**!),
     - und erzeugt **erhöhte Schusspositionen / höhere Deckung** für Phase B!

2. **Phase B — Enter-Abwehr / Zoll-Razzia (Taktisches Indoor-Tower-Defense!):**
   - Sobald Piraten oder Zoll-Entertrupps an der Luftschleuse (`Airlock`) durchbrechen, wird exakt dein balancierter Frachtraum zur **Verteidigungs-Arena**:
     - **Mazing / Wege zustellen:** Kisten blockieren Gänge und zwingen Entertrupps in lange serpentinenartige **Kill-Zones** (Regel gegen Exploit: mindestens 1 begehbarer Pfad zwischen Luftschleuse und Reaktor/Brücke bleibt Pflicht — Live-Pfad-Vorschau per A* zeigt die gegnerische Laufroute schon beim Verschieben!).
     - **Kettenreaktions-Fallen:** Explosive Treibstoff-/Plasma-Fässer explodieren bei Beschuss (durch eigene Crew, Geschütze oder Streufeuer der Gegner!) und lösen benachbarte Fässer mit aus — maximale Taktik vs. Risiko (nie direkt neben dem eigenen Reaktor oder wertvoller Schmuggelware parken!).
     - **Höhenvorteil durch 3er-Stapel:** Leichte Auto-Geschütze oder Crew-Schützen auf einem 2er-/3er-Stapel schießen **über niedrige 1er-Kisten-Barrikaden hinweg**, während Gegner am Boden ausgebremst werden.
     - **Konter-Dilemma:** Eine perfekte Labyrinth-Wand auf der linken Schiffsseite zerstört deine Flug-Balance (`CoM`) für die Flucht — du musst also **Verteidigungs-Architektur UND Flug-Schwerpunkt gleichzeitig** meistern!

---

## 2. Fracht- & Kisten-Archetypen (Prototyp-Startset)

| Typ | Farbe / Icon | Max. Stapel | Masse/Einheit | Funktion im Tower Defense |
| :--- | :--- | :---: | :---: | :--- |
| **Alloy-Bulk-Kiste** | Titan-Grau / Streifen | 3 | 1.0 t | Solide Barrikade & Labyrinth-Wand; hohe HP, bremst & lenkt Entertrupps. |
| **Plasma-Fass (Explosiv)** | Warn-Amber / Rot-Blitz | 2 | 0.8 t | **Falle!** Detoniert bei Beschuss (Flächenschaden + Kettenreaktion auf Nachbar-Fässer, beschädigt auch angrenzende Kisten!). |
| **Geschütz-Pod (Turret)** | Cyan-Optik / Lauf | 1 *(auf 1er/2er-Kiste stapelbar!)* | 1.2 t | Automatisches Punktverteidigungs-Geschütz; höhere Reichweite/Feuerwinkel auf Kisten-Stapel. |
| **Schmuggel-Fracht (Wertvoll)** | Violett/Gold-Siegel | 3 | 0.6 t | Hoher Verkaufswert am nächsten Hafen, aber **zerbrechlich** — muss tief hinter deiner Barrikade geschützt werden! |
| **Schwerer Ballast / Schild-Block** | Dunkelblau-Stahl | 2 | 2.5 t | Gegengewicht für schnelles `CoM`-Ausbalancieren + extrem hohe Panzerung als Front-Schild. |

---

## 3. Schiffsgröße: Kleiner Starter vs. Frachtraum-Träger
- **`FV Regulus-1` (Intro-Schiff):** Kompakter, schneller Kurier-/Flucht-Abfangjäger — ideal für das Intro, schnelle Solo-Flucht und später als gedocktes Beiboot/Kurier.
- **`MV Kestrel-7` / `FV Albatros-Mk.IV` (Frachtraum-Schiff für den Cargo-TD-Loop):** Größerer, breiter Frachtraum (**mind. `12×8` bis `14×10` begehbare Fracht-Tiles** plus zentrale Luftschleuse links, Brücke/Reaktor rechts und 2 Seiten-Nischen), damit 3-hoch-Stapeln, echtes Labyrinth-Mazing und spürbare `CoM`-Hebelwirkung richtig Raum zum Atmen haben!
- **Unified Full-3D LOD-Vertrag:** Exakt dieses größere Frachtschiff wird unser erster Kandidat für das **einheitliche Voll-3D-Modell** (`LOD0` offener Frachtraum mit stapelbaren 3D-Kisten → `LOD1/LOD2` geschlossene Außenhülle im Sektorflug).

---

## 4. Ultraleichtes Shipping: Tiny-KB In-Game-Intro + Optionales Drop-In-HD-Video!
1. **Standard-Build (wenige KB / wenige MB ohne Videoballast):** Rendert beim Spielstart eine echtzeit-generierte, ultraleichte Code-Introsequenz (*Kestrel Station*, CPC-Blockade, Fluchtstart, FTL-Streifen, Frachtraum-Ruckler → direkt ins Tutorial!).
2. **Optionales HD-Cinema-Upgrade (Zero-Config Drop-In):** Liegt `freeport_intro.mp4` im selben Ordner wie die App, spielt automatisch das volle Bloodshot-Hero-Video ab; fehlt die Datei, startet nahtlos die leichtgewichtige In-Game-Code-Introsequenz!

---

## 5. Vollständiger Taktik-Ausbau (MOBA-Core-Bau, Mobile Crew/Drohnen, Schotten & Side-by-Side-Docking)

### A. Verschiedene Schiffshüllen & Freie Reaktor-/Kern-Platzierung (MOBA-Lane-Gefühl)
- **Mehrere spielbare Hüllen-Archetypen** passend zum Cargo-TD-Prinzip:
  - *Schneller Blockadebrecher* (schmale Doppelkorridore, hohe Wendigkeit),
  - *Standard-Frachter (`MV Kestrel-7`)* (breites zentrales `12×8`-Frachtdeck mit Seiten-Nischen),
  - *Schwerer Doppelrumpf-/Katamaran-Frachter (`FV Albatros`)* (echte 2-Lane-Architektur mit Querverbindungen!).
- **Eigener Reaktor & Kern-Module frei im Schiff platzierbar:** Wo der Spieler Reaktor, Brücke, Schildgeneratoren und Schmuggel-Tresor hinbaut, bestimmt die gesamten Angriffs-Lanes und Konter-Taktiken — kombiniert mit der **`CoM`-Balance-Regel**!

### B. Mobile Crew (Skill-gesteuert!), Mini-Drohnen, Schotten & Bereichs-Schilde
- **Alle RPG-Skills greifen direkt in den Gameloop:**
  - **Mobile Crew** (als ausdrucksstarke HD-2D-Sprites oder 3D-Rigs, je nach finalem ComfyUI/Blender-Workflow) läuft aktiv durch das eigene Kisten-Labyrinth: repariert unter Beschuss (`Technik`), kämpft aus Deckung / von erhöhten 3er-Stapeln (`Kampf`), hackt/verriegelt Schotten (`Subterfuge`) und kommandiert Drohnen.
  - **Kleine eigene Drohnen:** Reparatur-, Punktverteidigungs- und Aufklärungsdrohnen unterstützen Engpässe.
  - **Lokale Bereichs-Schilde:** Schildprojektoren decken gezielte Zonen/Chokepoints ab (müssen mit Energie versorgt und vor Flanken-Durchbrüchen geschützt werden).
  - **Druck-Schotten & Türen mit echtem Konterspiel:** Dichte Schotten segmentieren das Schiff in Druck-Sektionen. Verschiedene Enterer-Typen kontern unterschiedlich — *Breacher/Hacker* knacken Schotten extrem schnell, *Heavy Gunners* schießen durch leichte Türen & dünne Kisten hindurch!

### C. Symmetrisches Offensiv-Entern (Scannen → Zielschießen → Entertrupp → Port-Wahl)
Dasselbe System funktioniert **beidseitig** — nicht nur Verteidigung, sondern auch aktives Entern gegnerischer Schiffe & Wracks:
1. **Vorab-Scan:** Zielschiff im Sektor scannen → deckt Reaktor-Position, Geschütze, explosive Fässer, Crew-Verteilung und Beute auf.
2. **Gezielter Vorab-Beschuss:** Einzelne Schiffsbereiche gezielt weichschießen (z. B. Schildgenerator ausschalten, Korridor aufreißen, Turret-Sektion lahmlegen).
3. **Entermannschaft & Andock-Taktik:** Eigene Entertrupps nach Skills zusammenstellen und taktisch entscheiden, **an welchem Docking-Port** man koppelt.

### D. Neue Side-by-Side Docking-Mechanik & Hüllen-Schweiß-Durchbruch (Dekompression!)
- **Echtes Nebeneinander-Andocken:** Beide Schiffe liegen physisch **Seite an Seite** im Raum; Docking-Port koppelt präzise an Docking-Port (saubere druckdichte Schleusen-Brücke).
- **Alternativ — Hüllen-Klammer & Durchschweißen:** Man dockt direkt an einer beliebigen Außenhüllen-Stelle an und **schweißt sich durch die Panzerung ins gegnerische Schiff** (überraschender Flanken-Einstieg vorbei an deren Haupt-Labyrinth!).
- **Taktische Dekompressions-Konsequenz (klar & binär pro Schott-Sektion — kein träges O₂-Mikromanagement!):** Koppelt man nach einem Hüllen-Durchbruch wieder ab, **pfeift die Luft aus der aufgeschweißten Sektion sofort ins All** (saugt ungesicherte Fracht & Gegner ohne Raumanzug raus — **außer** deren Crew hat rechtzeitig die **Druck-Schotten** dichtgemacht!).

### E. Flug-Konsequenz-Loop: Sauberer Flug = Bonus vs. Gefecht/Bruchlandung = Physik-Aufräumen!
- **Physik als verbindendes Spielelement:** Harte Landungen, Ausweichmanöver unter hohen G-Kräften oder Treffer im Raumgefecht wirken physikalisch direkt auf den Frachtraum (ungesicherte Stapel verrutschen, kippen oder verkeilen die Ladeluke).
- **Sauberkeits-Belohnung statt reiner Strafe:**
  - **Sauber geflogen & gelandet:** Kisten stehen perfekt gestapelt & balanciert → **sofortiges Schnell-Entladen am Dock + „Clean-Delivery“-Bonus** (extra Credits, Ruf, null Aufräum-Aufwand!).
  - **Nach Gefecht / harter Landung:** Erst den physikalisch durchgewürfelten Frachtraum wieder freiräumen & sortieren, bevor die Dock-Kräne/Bots sauber entladen können (echte Belohnung für gutes Fliegen & kluges Sichern!).
- **Einheitlicher Pure-Blood-Stack (Windows + Linux) & Stil-Parität:** Dieselbe **Blood**-Sprache, dieselben deterministischen Rigid-Body-Physik-Prinzipien (`src/sim/`-Stil), dieselben Schiffs-Meshes und dieselbe 90er-Sci-Fi-Farb-/Material-Handschrift zwischen vorgerenderten **Bloodshot**-Zwischensequenzen und der flüssigen **Echtzeit-Ingame-Grafik (inkl. nativem Linux-Build)**!

### F. Stufenloser Universal-Zoom (Innenraum ↔ Globus ↔ All ↔ Sonnensystem) & Panoramafenster
- **Nahtloser Multi-Scale-Zoom (Kern-Signatur im Blood-Port!):**
  1. **Ganz drinnen (`LOD0`):** Kisten stapeln/sortieren, Crew steuern, Enterer abwehren — **mit echten transparenten Panoramafenstern & einer Beobachtungs-Lounge**, durch die man **während längerer Flüge live sieht**, wie Planeten, Sterne, Stationen oder Verfolger draußen vorbeiziehen!
  2. **Planeten-Ansicht (gelandet + rauszoomen):** Zoomt man vom gelandeten Schiff weg, sieht man den **3D-Planeten-Globus** → man kann ihn direkt drehen und einen neuen Landepunkt anklicken (Schiff hebt ab und fliegt dorthin!).
  3. **Orbit → Sonnensystem:** Scrollt man noch weiter heraus und klickt ein Ziel im All/System an, startet das Schiff automatisch auf Kurs — und man kann **während des Flugs sofort wieder ganz reinzoomen**, im Frachtraum weiteraufräumen und durch die Lounge-Fenster den Planeten zurückweichen sehen!
- **Arbeitstitel, Charakternamen & Lore:** Im Blood-Port bewusst offen halten für frische eigene Arbeits-/Projekttitel und feingeschliffene Charakternamen.

---

## 6. Spielbarer Stufe-1-Prototyp
- **Standort:** `G:\AgentHome\freeport-vector-prototype\cargo_barricade.html` (~21 KB Standalone: Tutorial-Zielkreis, 3-hoch-Merge-Stacking, Live-`CoM`-Balance, Live-A\*-Labyrinth, erhöhte Turrets, Plasma-Fass-Kettenreaktionen & Hybrid Code-/Drop-In-`freeport_intro.mp4`-Intro).
- **Nächster Schritt:** 1:1-Port des Simulationskerns nach **Pure Blood (`0.0.23`)** + Erweiterung um freie Reaktor-Platzierung, Schotten/Dekompression, mobile Crew/Drohnen und Side-by-Side-Docking!
