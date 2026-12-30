# Innenraum-Module — Model Lab v2

Drei parametrische Interieur-Bausteine (`build_ships_v2.py`), alle als eigene GLBs
exportiert — für Cinematics (Betreten/Verlassen), Cutaway-Kameraflüge und künftige
Startbare-Innenräume.

| Interieur | Datei | Besonderheit |
| --- | --- | --- |
| Zaunkönig-1 (Hero) | `models_v2/interiors/sc_wren_1_v2_interior.glb` | Cockpit + Gang + Laderaum mit **verstecktem Doppelboden** (bernstein-Naht + Luke) + Reactor + Tierkäfig + Bot-Dock |
| Dart-9 | `models_v2/interiors/sc_dart_viper_v2_interior.glb` | Modulare Variante, Cyan-Trim |
| Kestrel-7 | `models_v2/interiors/mv_kestrel_7_v2_interior.glb` | Modulare Variante, Stahl-Trim |

## Module

- **`_interior_shell`**: Boden (Navy, mit Deck-Platten-Greebles), Umfassungswände (Stahl),
  **Deckenlicht-Leisten in Bernstein**.
- **`_cockpit_module`**: Helmpult mit **Cyan-Displays**, 2 Sitze, Kanzelrahmen + Glas,
  Front-Bulkhead mit Türrahmen + **bernsteinfarbener Türrahmen** (Blickfang für die Kamera).
- **`_corridor`**: Mittelgang mit **Cyan-Bodenführungslampen**, Wechsel aus Wandkonsolen
  (Cyan-Screens) und Rohrclustern.
- **`_cargo_hold`**: Kisten-Stapel (M:Tron-Geometrie, Trim = Schiffsfrachtfarbe);
  beim Zaunkönig zusätzlich **versteckter Doppelboden**: mittig eingelassene Stahlpaneele mit
  bernsteinfarbenen Nähten + Lukengriff — identische Sprache wie die Bauchluke am Rumpf.
- **`_reactor`**: Reactor-Zylinder mit **Cyan-Ringen** + Greeble-Umfeld.

## Kontinuitätsregel (Film-Pipeline)

Innenraum-Akzente spiegeln die Außen-Signatur des Schiffs: Zaunkönig = Bernstein
(geheimer Doppelboden), Dart = Cyan (Aufklärung), Kestrel = Stahl (Arbeitsschiff).