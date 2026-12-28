# AGENTS.md — FREEPORT VECTOR

**Verhaltensregeln für alle KI-Agenten & Mitentwickler.** Wer in diesem Repo arbeitet,
liest zuerst diese Datei, dann [HANDOFF.md](HANDOFF.md), dann
[docs/references/ART_DECISION_LOG.md](docs/references/ART_DECISION_LOG.md).

Diese Datei entstand aus dem **v0.0.2-Incident (2026-12-28)** — siehe unten. Die Regeln
sind keine Stilpräferenz, sondern Schutz vor genau diesem Schadensbild.

---

## 1. Goldene Regeln (NIEMALS brechen)

1. **Nichts löschen, was im Git-Index existiert — ohne explizite Bestätigung des
   Projektleiters.** "Verkleinern", "Aufräumen", "Backup machen" heißt: vorher
   `git status`/`git ls-files` prüfen und den Plan benennen. Gelöschte Binär-Assets
   sind nur so sicher, wie der letzte Commit ist.
2. **Niemals `run/main_scene` auf eine Scene zeigen, die nicht lokal gestartet wurde.**
   Vor jedem `project.godot`-Main-Scene-Wechsel:
   `godot --headless --path godot_project --quit` **und** einmalige EXE-/Editor-Prüfung.
   Eine 0-Byte-.tscn als Main Scene killt den kompletten Build (das war der v0.0.2-Killer).
3. **Working-Tree vor jedem Export im sauberen, getesteten Zustand.**
   Export immer aus dem Zustand, der `pytest` + Godot-Headless-Boot fehlerfrei durchläuft.
   Idealerweise: erst commit, dann export (Build = Commit, nachvollziehbar via Tag).
4. **Jeder Release-Build wird VOR dem Publish gestartet:**
   - Windows: `release/…exe -- --qa-audio-probe --qa-quit` (erwartet: `playback_ready:true`, `playlist_size:37`)
   - Linux: Docker-Headless-Lauf (Rezept unten)
   - mindestens ein `--qa-screenshot`-Capture aus der EXE
5. **Backups/Temp-Ordner nie ohne Inhalt-Check anlegen oder löschen.**
   Ein leeres `backup_raw/`-Verzeichnis ist kein Backup.
6. **`mod/*.mod` (lokale Sammlung) ist urheberrechtlich geschützt — NIEMALS committen**
   (.gitignore-Regel beachten). Die autorisierten Kopien liegen unter
   `godot_project/assets/audio/mod/`.
7. **Keine Godot-Version ohne Re-Verifikation:** Projekt ist an **4.7.2** gelockt
   (`default_texture_filter=1`, Forward Plus). Das 4.8-Doppelprojekt
   (`freeport-vector-(4.7)/`) bleibt lokal/experimentell.

---

## 2. Release-Checkliste (Windows-Maschine, alle Schritte verifiziert)

```powershell
# 0) Godot-Editor VÖLLIG schließen (Editor lockt .godot/ -> "Corrupted Header"-Exporte)
# 1) Tests & Headless
python -m pytest -q tests/                          # aktuell: 42/42
$env:TMP = "C:\Users\tretboot\AppData\Local\Temp"; $env:TEMP = $env:TMP   # WICHTIG, s.u.
godot --headless --path godot_project --import
godot --headless --path godot_project --quit
# 2) Export (Pfade/Namen aus godot_project/export_presets.cfg, local-only)
godot --headless --path godot_project --export-release "Windows Desktop"
godot --headless --path godot_project --export-release Linux
# 3) EXE-Smoke-Test (Audio-Pipeline + Start)
release\FREEPORT_VECTOR_v…_windows_x86_64.exe -- --qa-audio-probe --qa-quit
# 4) Screenshots (deterministisch: --max-fps 60 VOR dem "--", ABSOLUTE Screenshot-Pfade!)
release\FREEPORT_VECTOR_v…_windows_x86_64.exe --max-fps 60 -- --qa-screenshot="g:\AgentHome\FREEPORT VECTOR\release\screenshots\XX.png" --qa-wait-frames=N --qa-quit
# 5) Linux-Smoke-Test (Docker; G:\ ist für WSL2/Docker NICHT sichtbar -> erst nach C:\ kopieren)
docker run --rm -v 'C:/Users/tretboot/fsv_docker:/work' debian:stable-slim timeout 120 /work/FREEPORT_VECTOR_v…_linux_x86_64 --headless -- --qa-audio-probe --qa-quit
# 6) Doku: HANDOFF.md, PROJECT_STATUS.md, README.md, release/release_notes_vXX.md
# 7) Git: commit -> Tag vX -> push main + Tag -> gh release create (Assets: EXE, TAR.GZ, Screenshots)
```

**Bekannte Umwelt-Fallen (diese Maschine):**
- `TMP`/`TEMP` zeigen maschinenweit auf `C:\Users\Tret\…` (**existiert nicht!**).
  Vor jedem Export zwingend überschreiben, sonst korrupte EXE
  (`Couldn't load project.binary, error 16`).
- `godot` ist nur im PowerShell-PATH; in Bash/UCRT64: `C:/Godot/Godot_v4.7.2-stable_win64_console.exe`.
- `--qa-screenshot=relativ.png` landet in `godot_project/relativ.png` (Pfad relativ zum
  Projektordner) — immer absolute Pfade nutzen.
- `--max-fps 60` (Engine-Flag, **vor** `--`) macht `--qa-wait-frames` monitorunabhängig
  (Monitor ist 120 Hz; 660 Frames = 11 s bei 60 fps).
- Harmloser Headless-Noise: `Error saving editor settings`, `Couldn't save project.binary`
  (nur wenn TMP kaputt ist!), `1 ObjectDB instance was leaked at exit` (bei `--qa-quit`).

---

## 3. GDScript-Fallen (Godot 4.7)

| Falle | Folge | Richtig |
| --- | --- | --- |
| `for k, v in dict:` (Tuple-Unpacking) | **Parse-Error**, Autoload stirbt | `for k in dict:` + `var v = dict[k]` |
| `Control.SIZE_FLAG_FILL` | Parse-Error (Godot-3-Name) | `Control.SIZE_EXPAND_FILL` / `SIZE_FILL` |
| `PackedVector2Array.push_front()` | Compile-Fehler | `Array[Vector2]` + `insert(0, …)` |
| `LIGHT_MODE_ADD` | Existiert in 4.7 nicht | 2D-Lichter sind default additiv |
| `.tscn` mit `visible=false` + Modulate-Fade | Fade wird nie sichtbar | Sichtbarkeit per `modulate:a` steuern |
| Leere/abgebrochene `.tscn` als Main Scene | Build startet nicht | Vor commit: Datei nicht leer, Headless-Boot testen |
| `AudioStreamPlayer.pan` / `.set_effect()` / `.get_effect()` | **Existiert in 4.7 nicht** — Runtime-Fehler im Fensterlauf (headless maskiert das!) | Pan über L/R-Lautstärke-Balance (Amplituden-Pan); Effekte nur auf **Bussen** |
| `AudioEffectReverb.dampening` / `wet_level_db` / `dry_level_db` | Runtime-Fehler "Invalid assignment" | In 4.7: `damping`, `wet`, `dry` (beide dB), `room_size`, `spread` |
| `return` in `fragment()` eines `.gdshader` | Shader-Compile-Fehler | Out-of-Bounds-Maske (float `oob`) am Ende statt Early-Return |

## 4. Incident-Report v0.0.2 (2026-12-28) — was genau passiert ist

**Symptom:** Der lokale v0.0.2-Build (mit 26 neuen Demoszene-Tracks) startete nicht;
die "Backups" der alten Version waren gelöscht.

**Root Causes (chronologisch):**
1. Ein Agent begann ein Intro (`intro_sequence.gd` OK geschrieben, **`.tscn`-Write
   abgebrochen → 0-Byte-Datei**) und zeigte `run/main_scene` darauf — ohne zu testen.
2. Parallel: vier Raw-JPGs aus dem Working-Tree **gelöscht** (Release-Schlankheits-Idee),
   `backup_raw/` angelegt, aber **ohne Inhalt**; die `.import`-Seiten mitgelöscht.
3. `AudioManager.gd` bekam ungetestet neue Features (Fair-Rotation-Queue,
   `TRACK_BINDINGS` mit der Parse-Falle aus Abschnitt 3) — nie committed, nie headless
   gestartet, aber der v0.0.2-EXE-Build kam kurz davor aus demselben Baum.
4. Export-Umgebung: kaputte `TMP`/`TEMP` (Abschnitt 2) → der erste Repair-Export war
   ebenfalls defekt (wurde per EXE-Smoke-Test **erkannt**, deshalb Regel 4).

**Schaden:** kein Datenverlust (Git hatte alles), aber ein defekter lokaler Build,
verlorene Arbeitszeit und ein beinahe-publizierter kaputter Release-Stand
(Glück: das GitHub-Release v0.0.2 wurde nie gepusht — nur der Code-Tag existiert).

**Erholung (umgesetzt):** `git restore` der 4 Raw-JPGs, leeres `backup_raw/` entfernt,
Parse- & Logik-Fixes, Intro fertig gebaut (tscn + Credits + Skip), Boot-Splash ersetzt,
`exclude_filter` statt Raw-Datei-Deletion für kleinere PCKs, komplettes Verifikations-
Ritual (pytest / Headless / EXE-Probe / Docker) + 14 frische Screenshots → **v0.0.1.2**.

**Lektion in einem Satz:** *Testen ist kein optionaler Schritt, und der Working-Tree ist
kein Müllplatz — Git ist die einzige Wahrheit.*

---

## 5. Projekt-Quick-Facts

- **Repo:** `g:\AgentHome\FREEPORT VECTOR` (Godot-Projekt in `godot_project/`),
  Remote `Tretboot/FREEPORT-VECTOR` (öffentlich).
- **Engine:** Godot 4.7.2 (`C:\Godot\godot.cmd` / `…_console.exe`), Vulkan Forward+.
- **Autoloads:** `EventBus`, `DataRegistry`, `GameState`, `QaCapture`, `AudioManager`.
- **Audio:** ProTracker-MOD-Engine (`ModSynthEngine.gd`) + Sample-SFX
  (`ModSampleSfx.gd`); 37 gebündelte Tracks; Credits in `data/mod_credits.json`
  (regenerieren: `python tools/generate_mod_credits.py`); Splash:
  `python tools/make_splash.py`.
- **QA:** `python -m pytest -q tests/` · `tools/run_m2_qa.ps1` · `QaCapture`-CLI
  (Flags in `godot_project/autoload/QaCapture.gd`).
- **Doku-Hebel:** `docs/gdd/` (Vision), `docs/references/ART_DECISION_LOG.md`
  (Art-Locks!), `docs/research_wiki/INDEX.md` (7 Deep-Research-Artikel).

