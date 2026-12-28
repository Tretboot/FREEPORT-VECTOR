# FREEPORT VECTOR — FREEPORT FM Soundtrack & `.mod`-Sammlung

## Die gebündelte Sammlung (Standard)

Das Spiel spielt die **37 mitgelieferten Tracks** aus `godot_project/assets/audio/mod/`:

- **11 eigene Original-Kompositionen** — deterministisch mit `tools/generate_fallback_mods.py`
  generiert (je < 7 KB, 100 % hausgemacht, keine fremden Samples):
  SECTOR: *FREEPORT SECTOR, SECTOR DRIFT, LANE WANDERER, NEBULA HUM* ·
  POLICE: *FREEPORT PATROL, CUSTOMS SWEEP* · TENSE: *FREEPORT ALERT, RED ALERT ONE, KOBAL HUNT* ·
  DOCKED: *DOCK LOUNGE, FM NIGHTS*
- **26 intern umbenannte Amiga-/Demoszene-Titel** — neutral umbenannt in
  `freeport_fm_<stimmung>_<nn>.mod` (Stimmung aus dem eingebetteten Modultitel):
  MENU (1) · POLICE (1) · TENSE (6) · DOCKED (11) · SECTOR (7)

### ⚠️ Platzhalter-Hinweis

Einige der gebündelten Tracks sind **Platzhalter** (prozedural generiert, AI-gestützt
oder alte Demoszene-Remixe) — sie sollen **Stimmung & Stil** pro Situation
(vorformen) vorgeben: Menü, Sektorflug, Verfolgung, Spannung, Dock. Der finale
Soundtrack ersetzt sie nach und nach.

### 🙏 Demoszene-Danksagung

Die umbenannten Amiga-Titel stammen aus der **Amiga-Demoszene-Kultur** — Modulformat,
Tracker-Sound und die Audio-Identität dieses Spiels stehen zu großen Teilen auf den
Schultern der Demoszene-Riesen. Dank an alle bekannten und anonymen Komponisten,
Cracker und Pixel-Artists, deren Werke diesen Stil geprägt haben. Alle Tracks sind
mit der Autorisierung des Projekts_beigesetzt; Rechteinhaber können sich jederzeit melden.

## Mood-Direktor (AUTO)

| Stimmung | Läuft bei | Beispiele |
| --- | --- | --- |
| `MENU` | Startbildschirm, Charakter-Generator, Intro | Oldfield-style C64-Opener |
| `SECTOR` | Weltraumflug | FREEPORT SECTOR, Sector Drift |
| `POLICE` | Zoll-Verfolgung, Inspektion | FREEPORT PATROL, 1,2-POLIZEI |
| `TENSE` | Rot-Alarm, Notfallfenster, Gefahrenzone | Terminator, Black Magic |
| `DOCKED` | Andockt an Hub/Station/Casino | Dock Lounge, Take on Me |

Im AUTO-Modus wird jeder Titel per Datei-/Modultitel-Keyword klassifiziert
(`menu`/`c64`/`oldfield` → MENU, `polizei`/`patrol` → POLICE, `alert`/`hunt` → TENSE,
`dock`/`lounge`/`night` → DOCKED, `sector`/`drift`/`nebula` → SECTOR). Bei
POLICE/TENSE schaltet der Director zusätzlich den dunklen A500-LPF automatisch dazu;
das FM-Widget rahmt sich rot/amber ein.

## Eigene Tracks (opt-in, nur lokal)

Externe `.mod`-Sammlungen (Repo-`mod/` & `user://mod/`) werden standardmäßig **nicht**
gelesen. Für Debug/Demos per verstecktem Start-Flag aktivieren:

```
godot --path godot_project -- --audio-external-mods
```

Unterstützt: 4/6/8-Kanal-ProTracker (`M.K.`, `M!K!`, `FLT4`, `4CHN`, `6CHN`, `8CHN`,
`OCTA`, `xxCH`) oder 15-Sample-Soundtracker. **Hinweis:** Persönliche Sammlungen sind
urheberrechtlich geschützt und werden per `.gitignore` nie in das Repository committet
(die gebündelten Kopien unter `godot_project/assets/audio/mod/` sind die autorisierte
Ausnahme mit Danksagungs-Notaufnahme).