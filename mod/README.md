# FREEPORT VECTOR — Custom ProTracker `.mod` Folder

Drop any Amiga ProTracker (`.mod`, 4/6/8-channel `M.K.`, `M!K!`, `FLT4`, `4CHN`, `6CHN`, `8CHN`, `OCTA`, `xxCH`) or 15-sample Soundtracker `.mod` files into this folder to power **FREEPORT FM** and the **Dynamic Context Music Director**!

> **Note:** Third-party `.mod` files placed here are loaded locally by the game and are not redistributed in the repository. Two small, 100% original fallback `.mod` tracks are bundled in `godot_project/assets/audio/mod/` so audio works out of the box even when `mod/` is empty.

## Discovery Priority

`AudioManager` scans three locations (deduplicated by filename, first match wins):

1. `<repo_root>/mod/` (this folder)
2. `user://mod/` (Godot user data directory)
3. `res://assets/audio/mod/` (bundled original fallback tracks)

## Mood Auto-Classification (`AUTO` Mode)

In `AUTO` mode, **FREEPORT FM** classifies each discovered `.mod` file by its filename and embedded 20-byte module title:

| Mood | Triggered During | Filename / Title Keywords |
| --- | --- | --- |
| `POLICE` | CPC Patrol Pursuit, Customs Inspection | `polizei`, `police`, `zoll`, `customs`, `siren` |
| `TENSE` | Red Alert, Emergency Window, High-Danger Zones | `terminator`, `sine-ister`, `bad voices`, `davidian`, `hyper`, `black magic`, `alert`, `combat` |
| `DOCKED` | Docked at Kestrel-Hub / Vespera-IV / Fortuna Rex | `wonderful`, `smalltown`, `breathe`, `oh yeah`, `whisk`, `basehead`, `bass madness`, `break free`, `take on me`, `ooops`, `power` |
| `SECTOR` | Space Cruising & Sector Flight (default) | `stardust`, `light of day`, `magnetic`, `dr who`, `chimera`, `tenochtitlan`, `oldfield`, `wall`, `sector` |

Switch the HUD **FREEPORT FM** widget to `RADIO` mode to browse all discovered tracks manually with `◀` / `▶`, or toggle `A500-LPF` for the 5.2 kHz Amiga Paula LED low-pass filter.

## Automatic MOD-Sample SFX Harvesting

On startup, `ModSampleSfx` scans the raw 8-bit signed PCM samples of all discovered `.mod` files (without playing them), analyzes length, loop points, zero-crossing rate, attack sharpness, and sample names, and automatically maps the best matches to in-game SFX (`engine_hum`, `rcs_puff`, `weapon_laser`, `dock_clamp`, `airlock_hiss`, `hull_scrape`, `explosion`, `alarm_klaxon`, `radar_ping`, `ui_click`, `radio_static`). Any slot without a strong MOD match falls back to deterministic 8-bit Paula procedural synthesis. Hover over the **FREEPORT FM** HUD widget in-game to see which `.mod` sample powers each SFX!
