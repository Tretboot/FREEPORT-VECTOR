# FG „Chromatica" — NEU (Model Lab v2)

- **Rolle:** Farb-codierter Bulk-Hauler der **Frachtführer-Gilde** — das gewünschte
  „Schiff mit FACH-spezifisch FARBIGEN LADERÄUMEN": auf einen Blick erkennt man,
  was wo liegt.
- **Dateien:** `godot_project/assets/models_v2/ships/fg_bulk_hauler.glb`,
  Quelle `blender_assets/scenes_v2/fg_bulk_hauler.blend`.

## Aufbau

Zentraler Kielspine mit **7 modularen Fracht-Decks** (4 backbord, 3 bordbording),
jedes eins in seiner Frachtfarbe: Dockrahmen (Gunmetal) + farbiger Frachtblock +
farbige Schienen + Farb-Lampe + Mini-Greeble. Dorsaler **Glien-Kran**
(Bernstein-Träger + Trolley + Kabel) läuft über den Spine.

**Frankenstein-Asymmetrie:** Kommandokanzel hoch vorne **bordbording versetzt**
+ Dockingschelle vorne, Motorblock mit 2 Düsen achtern.

## Laderaum-Farblegende (Gilde-Standard, fest locked)

| Farbe | Deck-Inhalt | Anmerkung |
| --- | --- | --- |
| **Cyan `#22E3FF`** | KÜHL — Kühl-/Lebensmittel-Fracht | 2 Decks (Pos. 1, 7) |
| **Bernstein `#F2B134`** | ERZ — Erz/Mineralien, Schwergut | 2 Decks (Pos. 2, 5) |
| **Magenta `#FF3E8A`** | GEFAHR — Gefahrgut/instabile Ladung | 1 Deck (Pos. 3) |
| **Titan-Hell `#9FB0C4`** | NEUTRAL — allgemeine Stückgut-Fracht | 1 Deck (Pos. 4) |
| **Navy (dunkel)** | LEER — freies Dock-Modul | 1 Deck (Pos. 6) |

Regel für Cutaways/UI: **Deck-Farbe = Fracht-Gehalt**; die Farb-Lampen an den
Deckflanken bleiben auch bei Nacht/Scan-Ansicht lesbar (Film-Benchmark!).

## Farblegende (übriger Rumpf)

| Farbe | Bedeutung |
| --- | --- |
| Bernstein | Kran-Träger, Antennenspitze, Glien-Detail |
| Cyan | Backbord-Nav | 
| Magenta | Bordbording-Nav |
| Gunmetal/Navy/Titan | Spine, Dockrahmen, Kanzel |