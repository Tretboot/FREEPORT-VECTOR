# FREEPORT VECTOR — Audio & die `.mod`-Sammlung

## Standard: nur die mitgelieferte FREEPORT-FM-Originalseammlung

Das Spiel spielt **standardmäßig ausschließlich die mitgelieferten, 100 % eigenen
ProTracker-Tracks** aus `godot_project/assets/audio/mod/` (je < 7 KB, deterministisch
generiert mit `tools/generate_fallback_mods.py`). Der AUTO-Direktor wählt pro Situation
passend:

| Stimmung | Läuft bei | Bundled-Tracks |
| --- | --- | --- |
| `SECTOR` | Weltraumflug | FREEPORT SECTOR, SECTOR DRIFT, LANE WANDERER, NEBULA HUM |
| `POLICE` | Zoll-Verfolgung, Inspektion | FREEPORT PATROL, CUSTOMS SWEEP |
| `TENSE` | Rot-Alarm, Notfallfenster, Gefahrenzone | FREEPORT ALERT, RED ALERT ONE, KOBAL HUNT |
| `DOCKED` | Andockt an Hub/Station/Casino | DOCK LOUNGE, FM NIGHTS |

Externe `.mod`-Dateien sind **keine Teil der Spielerfahrung** und werden im Standard
nicht gelesen. Die FREEPORT-FM-UI zeigt ausschließlich In-Fiction-Senderinfos —
keine Dateinamen, keine Mod-Details.

## Eigene Tracks (opt-in, nur für Debug/Demos)

Für Debug- oder Demo-Zwecke kann die Suche nach externen Sammlungen (Repo-`mod/` &
`user://mod/`) per verstecktem Start-Flag aktiviert werden:

```
godot --path godot_project -- --audio-external-mods
```

Dann werden `.mod`-Dateien (4/6/8-Kanal `M.K.`, `M!K!`, `FLT4`, `4CHN`, `6CHN`,
`8CHN`, `OCTA`, `xxCH` oder 15-Sample-Soundtracker) aus `user://mod/` bzw. dem
Repo-Ordner `mod/` mitgeladen (Erst-Treffer pro Dateiname wins). **Wichtig:**
Persönliche `.mod`-Sammlungen sind urheberrechtlich geschützt und werden per
`.gitignore` niemals in das Repository committet.

## Mood-Erkennung

Im AUTO-Modus wird jeder Titel per Datei-/Modultitel-Keyword klassifiziert:
`patrol`/`customs`/`siren` → POLICE · `alert`/`combat`/`hunt` → TENSE ·
`dock`/`lounge`/`night`/`harbor` → DOCKED · `sector`/`drift`/`nebula` → SECTOR.
Bei POLICE/TENSE schaltet der Director zusätzlich den dunklen A500-LPF automatisch
dazu und das FM-Widget rahmt sich rot/amber ein.