extends Node
## Global Retro Audio & ProTracker MOD Director (Autoload: AudioManager).
##
## Discovers `.mod` files across:
##   1. `<repo_root>/mod/`
##   2. `user://mod/`
##   3. `res://assets/audio/mod/` (bundled original fallback `.mod` tracks)
##
## Features:
## - Context-aware Dynamic Music Director (`AUTO` | `RADIO` | `MUTE`)
## - Moods: `POLICE`, `TENSE`, `DOCKED`, `SECTOR`
## - Live MOD-sample harvesting for all game SFX via `ModSampleSfx`
## - Defensive EventBus signal wiring (works with M2 + M3 signals)
## - Safe headless / Dummy audio driver degradation

signal audio_track_changed(track_info: Dictionary)

const MODE_AUTO: String = "AUTO"
const MODE_RADIO: String = "RADIO"
const MODE_MUTE: String = "MUTE"

const MOOD_POLICE: String = "POLICE"
const MOOD_TENSE: String = "TENSE"
const MOOD_DOCKED: String = "DOCKED"
const MOOD_SECTOR: String = "SECTOR"
const MOOD_MENU: String = "MENU"

const MOOD_KEYWORDS: Dictionary = {
	MOOD_MENU: ["menu", "opener", "intro", "c64", "oldfield", "ommadawn"],
	MOOD_POLICE: ["polizei", "police", "zoll", "customs", "siren", "patrol"],
	MOOD_TENSE: ["terminator", "sine-ister", "bad voices", "davidian", "hyper", "black magic", "alert", "combat", "hunt"],
	MOOD_DOCKED: ["wonderful", "smalltown", "breathe", "oh yeah", "whisk", "basehead", "bass madness", "break free", "take on me", "ooops", "power", "dock", "lounge", "night", "harbor"],
	MOOD_SECTOR: ["stardust", "light of day", "magnetic", "dr who", "chimera", "tenochtitlan", "oldfield", "wall", "sector", "drift", "lane", "wander", "nebula", "hum"],
}

## Die mitgelieferte FREEPORT-FM-Originalseammlung (deterministisch generiert —
## identisch zu tools/generate_fallback_mods.py & tests/test_audio_mod.py).
## Im Export sind .mod-Dateien via include_filter im PCK, aber DirAccess
## enumeriert PCK-Verzeichnisse nicht zuverlässig — daher feste Liste +
## FileAccess.file_exists (bewiesener Pfad im PCK, wie bei den JSON-Katalogen).
const BUNDLED_MOD_DIR := "res://assets/audio/mod"
const BUNDLED_TRACK_FILES := [
	"freeport_sector_original.mod",
	"freeport_sector_drift.mod",
	"freeport_lane_wander.mod",
	"freeport_nebula_hum.mod",
	"freeport_patrol.mod",
	"freeport_customs_sweep.mod",
	"freeport_alert_original.mod",
	"freeport_red_alert_one.mod",
	"freeport_kobal_hunt.mod",
	"freeport_dock_lounge.mod",
	"freeport_fm_nights.mod",
	"freeport_fm_menu_01.mod",
	"freeport_fm_police_01.mod",
	"freeport_fm_alert_01.mod",
	"freeport_fm_alert_02.mod",
	"freeport_fm_alert_03.mod",
	"freeport_fm_alert_04.mod",
	"freeport_fm_alert_05.mod",
	"freeport_fm_alert_06.mod",
	"freeport_fm_dock_01.mod",
	"freeport_fm_dock_02.mod",
	"freeport_fm_dock_03.mod",
	"freeport_fm_dock_04.mod",
	"freeport_fm_dock_05.mod",
	"freeport_fm_dock_06.mod",
	"freeport_fm_dock_07.mod",
	"freeport_fm_dock_08.mod",
	"freeport_fm_dock_09.mod",
	"freeport_fm_dock_10.mod",
	"freeport_fm_dock_11.mod",
	"freeport_fm_sector_01.mod",
	"freeport_fm_sector_02.mod",
	"freeport_fm_sector_03.mod",
	"freeport_fm_sector_04.mod",
	"freeport_fm_sector_05.mod",
	"freeport_fm_sector_06.mod",
	"freeport_fm_sector_07.mod",
]

## Die 11 eigenkomponierten FREEPORT-FM-Originals (deterministisch generiert).
## Playtest-Feedback v0.0.1.2: diese rotieren im Radio erst NACH den 26 autorisierten
## Demoszene-Titeln (die klingen "richtiger") — also nicht bevorzugt, sondern hinten.
## Identisch zur ORIGINAL_FILES-Liste in tools/generate_mod_credits.py.
const ORIGINAL_TRACK_FILES := [
	"freeport_sector_original.mod",
	"freeport_sector_drift.mod",
	"freeport_lane_wander.mod",
	"freeport_nebula_hum.mod",
	"freeport_patrol.mod",
	"freeport_customs_sweep.mod",
	"freeport_alert_original.mod",
	"freeport_red_alert_one.mod",
	"freeport_kobal_hunt.mod",
	"freeport_dock_lounge.mod",
	"freeport_fm_nights.mod",
]

var mode: String = MODE_AUTO
var current_mood: String = MOOD_SECTOR
var master_volume: float = 0.80
var paula_filter_enabled: bool = true

var synth: ModSynthEngine = null
var sfx: ModSampleSfx = null

# --- Audio Binding Constants ---
const BIND_NONE = "none"
const BIND_FACTION = "faction"
const BIND_NPC = "npc"

# Maps specific tracks to specific entities
# Example: "freeport_fm_alert_03.mod" (Machine Head) -> "pirates"
const TRACK_BINDINGS: Dictionary = {
	"freeport_fm_alert_03.mod": {"type": BIND_FACTION, "id": "pirates"},
	"freeport_fm_sector_01.mod": {"type": BIND_NPC, "id": "mystery_ship_01"},
}

var _playlist: Array[Dictionary] = [] # {path, file_name, title, mood, source_root}
var _mood_buckets: Dictionary = {
	MOOD_POLICE: [],
	MOOD_TENSE: [],
	MOOD_DOCKED: [],
	MOOD_SECTOR: [],
	MOOD_MENU: [],
}
var _current_index: int = -1
var _current_queue: Array = []
var _current_track: Dictionary = {}
var _parsed_cache: Dictionary = {} # path -> ModParser
var _headless: bool = false
var _lpf_auto_applied: bool = false
var _lpf_before_auto: bool = true
var _zoom_fraction: float = 0.0
var _nebula_depth: float = 0.0
var _last_mood_switch_msec: int = -60000
const MIN_MOOD_HOLD_MSEC: int = 26000  # Hysteresis: prevents jittery song switches near ships/nebulae!


func _ready() -> void:
	_headless = ModSynthEngine.is_audio_output_disabled()
	synth = ModSynthEngine.new()
	synth.name = "ModSynthEngine"
	add_child(synth)

	sfx = ModSampleSfx.new()
	sfx.name = "ModSampleSfx"
	add_child(sfx)
	# FREEPORT-FM-Ident-Jingle: jedes echte Track-Laden spielt ein weiches
	# Gitarren-Sting (Instrumente werden bei discover_mods() aus dem Soundtrack geerntet).
	synth.mod_started.connect(_on_mod_started)
	# Clipping-Schutznetz für die gesamte Mix-Summe (v0.0.1.3-FIX).
	ModSynthEngine.ensure_master_limiter()

	discover_mods()
	_connect_event_bus()
	set_master_volume(master_volume)
	set_paula_filter(paula_filter_enabled)

	if not _playlist.is_empty():
		_play_mood(MOOD_SECTOR, false)


# ---------------------------------------------------------------------------
# Discovery & Mood Classification
# ---------------------------------------------------------------------------

func discover_mods() -> Array[Dictionary]:
	_playlist.clear()
	for k in _mood_buckets.keys():
		_mood_buckets[k] = []

	var seen_files: Dictionary = {}
	var roots := _get_search_roots()
	var harvested_paths: Array = []

	for root_info in roots:
		var root_path := String(root_info["path"])
		var root_tag := String(root_info["tag"])
		var found := _scan_mod_dir(root_path)
		for file_path in found:
			var fname := file_path.get_file()
			var key := fname.to_lower()
			if seen_files.has(key):
				continue
			seen_files[key] = true
			var title := ModParser.read_title(file_path)
			if title.is_empty():
				title = fname.get_basename()
			var mood := classify_mood(fname, title)
			var entry := {
				"path": file_path,
				"file_name": fname,
				"title": title,
				"mood": mood,
				"source_root": root_tag,
				"original": fname in ORIGINAL_TRACK_FILES,
			}
			_playlist.append(entry)
			(_mood_buckets[mood] as Array).append(_playlist.size() - 1)
			harvested_paths.append(file_path)

	if sfx != null and not harvested_paths.is_empty():
		sfx.harvest_from_paths(harvested_paths)

	return _playlist


func _get_search_roots() -> Array[Dictionary]:
	# Standard: NUR die mitgelieferte FREEPORT-FM-Originalseammlung (res://assets/audio/mod).
	# Externe .mod-Sammlungen (Repo-`mod/` & user://mod) bleiben opt-in hinter dem
	# versteckten CLI-Flag --audio-external-mods (Debug/Demo — keine Player-Erfahrung).
	var roots: Array[Dictionary] = []
	for arg in OS.get_cmdline_user_args():
		if arg == "--audio-external-mods":
			var res_abs := ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
			roots.append({"tag": "repo", "path": res_abs.get_base_dir().path_join("mod")})
			roots.append({"tag": "user", "path": ProjectSettings.globalize_path("user://mod")})
			break
	roots.append({"tag": "bundled", "path": "res://assets/audio/mod"})
	return roots


func _scan_mod_dir(dir_path: String) -> Array[String]:
	var results: Array[String] = []
	if dir_path == BUNDLED_MOD_DIR:
		# Gebündelte Sammlung: feste Liste + FileAccess (PCK-sicher, siehe Kommentar).
		for fname in BUNDLED_TRACK_FILES:
			var full := dir_path.path_join(String(fname))
			if FileAccess.file_exists(full):
				results.append(full)
		results.sort()
		return results
	# Externe Wurzeln (nur per --audio-external-mods): echte Dateisystem-Pfade.
	var da := DirAccess.open(dir_path)
	if da == null:
		return results
	da.list_dir_begin()
	while true:
		var fname := da.get_next()
		if fname.is_empty():
			break
		if da.current_is_dir():
			continue
		if fname.to_lower().ends_with(".mod"):
			results.append(dir_path.path_join(fname))
	da.list_dir_end()
	results.sort()
	return results


static func classify_mood(file_name: String, title: String = "") -> String:
	var hay := (file_name + " " + title).to_lower()
	for mood in [MOOD_MENU, MOOD_POLICE, MOOD_TENSE, MOOD_DOCKED, MOOD_SECTOR]:
		for kw in MOOD_KEYWORDS[mood]:
			if hay.contains(String(kw)):
				return mood
	return MOOD_SECTOR


## Start-/Menümusik (CharGen & künftiges Intro). Fällt ohne MENU-Bucket auf SECTOR zurück.
func play_menu_music() -> void:
	# v0.0.1.2-Fix: Läuft die MENU-Track schon (z. B. vom Intro gestartet), nicht
	# neu starten — sonst würde der C64-Opener beim Intro→CharGen-Wechsel von vorne
	# beginnen (MENU-Bucket hat genau 1 Track).
	if _current_index >= 0 and String(_current_track.get("mood", "")) == MOOD_MENU:
		return
	_play_mood(MOOD_MENU, true)


# ---------------------------------------------------------------------------
# Public Controls (Radio, Mode, Volume, Filter, SFX)
# ---------------------------------------------------------------------------

func set_mode(new_mode: String) -> void:
	if new_mode not in [MODE_AUTO, MODE_RADIO, MODE_MUTE]:
		return
	mode = new_mode
	if mode == MODE_MUTE:
		if synth != null:
			synth.set_paused(true)
	else:
		if synth != null:
			synth.set_paused(false)
		if mode == MODE_AUTO:
			_play_mood(current_mood, false)
		elif _current_index < 0 and not _playlist.is_empty():
			_play_index(0, true)
	_emit_track_changed()


func cycle_mode() -> String:
	match mode:
		MODE_AUTO:
			set_mode(MODE_RADIO)
		MODE_RADIO:
			set_mode(MODE_MUTE)
		_:
			set_mode(MODE_AUTO)
	return mode


func next_track() -> void:
	if _playlist.is_empty():
		return
	if mode == MODE_AUTO:
		mode = MODE_RADIO
	if sfx != null:
		sfx.play_sfx("radio_static", randf_range(0.95, 1.08), -10.0)
	var next_idx := (_current_index + 1) % _playlist.size()
	_play_index(next_idx, true)


func prev_track() -> void:
	if _playlist.is_empty():
		return
	if mode == MODE_AUTO:
		mode = MODE_RADIO
	if sfx != null:
		sfx.play_sfx("radio_static", randf_range(0.90, 1.04), -10.0)
	var prev_idx := (_current_index - 1 + _playlist.size()) % _playlist.size()
	_play_index(prev_idx, true)


func set_master_volume(linear_0_1: float) -> void:
	master_volume = clampf(linear_0_1, 0.0, 1.0)
	var db := linear_to_db(maxf(master_volume, 0.0001)) if master_volume > 0.001 else -80.0
	if synth != null:
		synth.set_music_volume_db(db)
	if sfx != null:
		sfx.set_sfx_volume_db(db)


func set_paula_filter(enabled: bool) -> void:
	paula_filter_enabled = enabled
	if synth != null:
		synth.set_paula_filter(enabled)


func _apply_mood_audio_policy(mood: String) -> void:
	# M3.5: POLICE/TENSE schalten den dunklen A500-LPF automatisch dazu (druckvoller
	# Alarm-Sound); zurueck in ruhige Stimmungen stellt sich der manuelle Zustand ein.
	if mood == MOOD_POLICE or mood == MOOD_TENSE:
		if not _lpf_auto_applied:
			_lpf_before_auto = paula_filter_enabled
			_lpf_auto_applied = true
		set_paula_filter(true)
	elif _lpf_auto_applied:
		_lpf_auto_applied = false
		set_paula_filter(_lpf_before_auto)


func play_sfx(sfx_id: String, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if mode == MODE_MUTE or sfx == null:
		return
	sfx.play_sfx(sfx_id, pitch_scale, vol_db)


## 2D-Positional-Audio für Sektor-Ereignisse (Laser, Docking, Nebel-Blitze, Events).
func play_spatial_sfx(sfx_id: String, world_pos: Vector2, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if mode == MODE_MUTE or sfx == null:
		return
	sfx.play_spatial_sfx(sfx_id, world_pos, pitch_scale, vol_db)


## Pitchbare Instrumente aus dem Soundtrack (guitar_stab / bass_pluck / synth_lead).
## semitone = Tonhöhen-Versatz in Halbtönen (0 = Original-Novale des Samples).
func play_note(instrument_id: String, semitone: int = 0, vol_db: float = -8.0) -> void:
	if mode == MODE_MUTE or sfx == null:
		return
	sfx.play_note(instrument_id, semitone, vol_db)


## Kleines musikalisches Motiv (Tonhöhen-Folge) auf einem Instrument.
func play_motif(instrument_id: String, semitones: Array, step_s: float = 0.13, vol_db: float = -10.0) -> void:
	if mode == MODE_MUTE or sfx == null:
		return
	sfx.play_motif(instrument_id, semitones, step_s, vol_db)


func set_engine_thrust(thrust_0_1: float, rcs_active: bool) -> void:
	if sfx == null:
		return
	if mode == MODE_MUTE:
		sfx.set_engine_thrust(0.0, false)
	else:
		sfx.set_engine_thrust(thrust_0_1, rcs_active)


## Triebwerk-Layout links/rechts (bestimmt Stereo-Balance & Breite).
func set_engine_layout(left_count: int, right_count: int) -> void:
	if sfx != null:
		sfx.set_engine_layout(left_count, right_count)


## Seitlicher Schub (QE/Stick) => Triebwerk-Scheren-Pan.
func set_engine_strafe(strafe_0_1: float) -> void:
	if sfx != null:
		sfx.set_engine_strafe(strafe_0_1)


## Austauschbares Triebwerk aktivieren (MOD-Sample-Loop aus data/engines.json).
func set_engine_profile(engine_id: String) -> void:
	if sfx != null:
		sfx.set_engine_profile(engine_id)


## 1.6s Hörprobe eines Triebwerks im Raumdock abspielen!
func preview_engine_profile(engine_id: String) -> void:
	if mode == MODE_MUTE or sfx == null:
		return
	sfx.preview_engine_profile(engine_id)


## 1.0 = Innenraum (Wummen via Lowpass), 0.0 = Flug (klare Triebwerke).
func set_engine_inside(fraction_0_1: float) -> void:
	if sfx != null:
		sfx.set_engine_inside(fraction_0_1)


## 0.0..1.0 Raum-Hall/Atmo (rausgezoomt = 1).
func set_ambient_level(level_0_1: float) -> void:
	if sfx != null:
		sfx.set_ambient_level(level_0_1)


## 0.0 = reingezoomt (trocken), 1.0 = Strategic View (weiter Raumhall auf Spatial-SFX).
func set_zoom_atmosphere(fraction_0_1: float) -> void:
	_zoom_fraction = clampf(fraction_0_1, 0.0, 1.0)
	if synth != null:
		synth.set_zoom_atmosphere(_zoom_fraction)
	if sfx != null:
		sfx.set_zoom_reverb(_zoom_fraction, _nebula_depth)


## 0.0 = freier Raum, 1.0 = tief im Nebel -> sanfter Unterwasser-LFO auf dem Soundtrack + Nebel-Hall!
func set_nebula_depth(depth_0_1: float) -> void:
	_nebula_depth = clampf(depth_0_1, 0.0, 1.0)
	if synth != null:
		synth.set_nebula_depth(_nebula_depth)
	if sfx != null:
		sfx.set_zoom_reverb(_zoom_fraction, _nebula_depth)


func get_channel_levels() -> PackedFloat32Array:
	if synth == null or mode == MODE_MUTE:
		return PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	return synth.channel_levels


func get_harvest_report() -> Dictionary:
	return sfx.get_harvest_report() if sfx != null else {}


func get_audio_diagnostics() -> Dictionary:
	## Diagnose für --qa-audio-probe: kompletter Audio-Pipeline-Zustand.
	var d := {
		"mode": mode,
		"current_mood": current_mood,
		"playlist_size": _playlist.size(),
		"current_index": _current_index,
		"headless": _headless,
		"master_volume": master_volume,
	}
	if synth != null:
		d["synth"] = synth.get_diagnostics()
	d["instruments"] = get_instrument_report()
	d["engine_profiles"] = sfx.get_engine_profile_report() if sfx != null else {}
	return d


## Welche Instrumente wurden aus welchem Soundtrack-MOD geerntet?
## (source="mod" => echtes Sample; leer => Slot noch nicht befüllt)
func get_instrument_report() -> Dictionary:
	return sfx.get_instrument_report() if sfx != null else {}


func get_playlist() -> Array[Dictionary]:
	return _playlist.duplicate(true)


func get_current_track_info() -> Dictionary:
	return {
		"title": String(_current_track.get("title", "NO SIGNAL")),
		"file_name": String(_current_track.get("file_name", "")),
		"mood": current_mood,
		"mode": mode,
		"index": _current_index,
		"total": _playlist.size(),
		"paula_filter": paula_filter_enabled,
		"master_volume": master_volume,
	}


# ---------------------------------------------------------------------------
# Internal Playback & Mood Switching
# ---------------------------------------------------------------------------

func _play_mood(mood: String, force_restart: bool) -> void:
	current_mood = mood
	_apply_mood_audio_policy(mood)
	if mode != MODE_AUTO or _playlist.is_empty():
		_emit_track_changed()
		return

	# v0.0.1.2-Fix: Bei wiederholten gleichen Mood-Events (DockingController emitet
	# DOCKED mehrfach: set_initial_docked, State-Wechsel, Clamp-Lock) den aktuellen
	# Track weiterspielen lassen. Ohne diese Guard würde die Shuffle-Queue bei jedem
	# Event den nächsten Track ziehen -> hörbares Springen alle paar Sekunden.
	# Die Fair-Rotation gilt damit: Queue rückt erst beim echten Mood-Wechsel vor.
	if not force_restart and _current_index >= 0 \
			and String(_current_track.get("mood", "")) == mood:
		_emit_track_changed()
		return
	# v0.1.2 Mood Hysteresis: Don't abruptly yank away a playing track on brief casual
	# zone/ship brushes! Urgent transitions (POLICE/MENU/force_restart) still respond smoothly.
	var now_ms := Time.get_ticks_msec()
	var is_urgent := force_restart or mood == MOOD_POLICE or mood == MOOD_MENU or _current_index < 0
	if not is_urgent and (now_ms - _last_mood_switch_msec) < MIN_MOOD_HOLD_MSEC:
		_emit_track_changed()
		return
	_last_mood_switch_msec = now_ms
	
	# FAIR ROTATION Logic: Use a shuffle-queue per mood
	if _current_queue.is_empty() or String(_current_track.get("mood", "")) != mood:
		var bucket: Array = _mood_buckets.get(mood, [])
		if bucket.is_empty():
			bucket = _mood_buckets.get(MOOD_SECTOR, [])
		
		_current_queue = _build_priority_queue(bucket)
		
	if _current_queue.is_empty():
		_play_index(0, true)
		return
		
	var pick_idx := int(_current_queue.pop_front())
	_play_index(pick_idx, true if force_restart else false)

## Shuffle-Queue für eine Stimmung: erst die Nicht-Original-Tracks (Demoszene),
## dann die eigenen FREEPORT-FM-Originals (Playtest: die rotieren nach hinten).
func _build_priority_queue(bucket: Array) -> Array:
	var front: Array = []
	var back: Array = []
	for idx in bucket:
		var entry: Dictionary = _playlist[int(idx)]
		if bool(entry.get("original", false)):
			back.append(idx)
		else:
			front.append(idx)
	front.shuffle()
	back.shuffle()
	front.append_array(back)
	return front




func _play_index(idx: int, use_fade: bool) -> void:
	if idx < 0 or idx >= _playlist.size():
		return
	_current_index = idx
	_current_track = _playlist[idx]
	var path := String(_current_track["path"])
	var parsed: ModParser = _parsed_cache.get(path, null) as ModParser
	if parsed == null:
		parsed = ModParser.load_file(path, true)
		if parsed.ok:
			_parsed_cache[path] = parsed
	if parsed != null and parsed.ok and synth != null:
		if use_fade:
			synth.fade_to_mod(parsed, 1.9)
		else:
			synth.load_mod(parsed)
		synth.set_paused(mode == MODE_MUTE)
	_emit_track_changed()

## Trigger a specific track based on binding (Faction/NPC)
func play_bound_track(binding_type: String, binding_id: String) -> void:
	# v0.0.1.2-Fix: GDScript kann keine Tuple-Unpacking in For-Loops
	# ("for k, v in dict:" ist ein Parse-Error) — vorher hat das den gesamten
	# Audio-Manager-Autoload beim Start zum Absturz gebracht!
	for track_file in TRACK_BINDINGS:
		var data: Dictionary = TRACK_BINDINGS[track_file]
		if data["type"] == binding_type and data["id"] == binding_id:
			_play_track_direct(String(track_file))
			return
	# Fallback
	_play_mood(MOOD_SECTOR, false)

func _play_track_direct(track_file: String) -> void:
	# Find the index in the playlist
	for i in range(_playlist.size()):
		if String(_playlist[i]["file_name"]) == track_file:
			_play_index(i, true)
			return
	# Fallback if not in playlist
	_play_mood(MOOD_SECTOR, false)


func _emit_track_changed() -> void:
	audio_track_changed.emit(get_current_track_info())


# ---------------------------------------------------------------------------
# Defensive EventBus Wiring (M2 + M3 Signals)
# ---------------------------------------------------------------------------

func _connect_event_bus() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus == null:
		return
	# Existing M2 signals
	_bind(bus, &"inspection_started", _on_inspection_started)
	_bind(bus, &"inspection_finished", _on_inspection_finished)
	_bind(bus, &"inspection_emergency_window", _on_emergency_window)
	_bind(bus, &"tile_damaged", _on_tile_damaged)
	_bind(bus, &"distraction_triggered", _on_distraction_triggered)
	_bind(bus, &"dampener_jolt_triggered", _on_dampener_jolt)
	_bind(bus, &"tactile_panel_requested", _on_tactile_panel)
	_bind(bus, &"captain_created", _on_captain_created)
	# New M3 signals
	_bind(bus, &"docking_state_changed", _on_docking_state_changed)
	_bind(bus, &"docking_clamp_locked", _on_docking_clamp_locked)
	_bind(bus, &"docking_impact", _on_docking_impact)
	_bind(bus, &"thruster_state_changed", _on_thruster_state_changed)
	_bind(bus, &"thruster_strafe_changed", _on_thruster_strafe_changed)
	_bind(bus, &"weapon_fired", _on_weapon_fired)
	_bind(bus, &"patrol_pursuit_changed", _on_patrol_pursuit_changed)
	_bind(bus, &"sector_zone_changed", _on_sector_zone_changed)
	_bind(bus, &"prox_alarm_ping", _on_prox_alarm_ping)
	_bind(bus, &"ui_click", _on_ui_click)
	_bind(bus, &"external_pod_jettisoned", _on_pod_jettisoned_audio)
	_bind(bus, &"drift_pod_retrieved", _on_pod_retrieved_audio)
	_bind(bus, &"surrender_offer", _on_surrender_offer_audio)
	_bind(bus, &"engine_changed", _on_engine_changed_audio)


func _on_engine_changed_audio(engine_id: String) -> void:
	set_engine_profile(engine_id)
	play_sfx("dock_clamp", 1.15, -7.0)


func _bind(bus: Node, sig: StringName, cb: Callable) -> void:
	if bus.has_signal(sig) and not bus.is_connected(sig, cb):
		bus.connect(sig, cb)


func _on_inspection_started(_inspector_name: String, _void_warning: bool) -> void:
	play_sfx("alarm_klaxon", 1.0, -6.0)
	_play_mood(MOOD_POLICE, true)


func _on_inspection_finished(_passed: bool, _summary: String) -> void:
	_play_mood(MOOD_SECTOR, false)
	# Musikalisches Feedback auf dem geernteten Synth-Lead (aus dem Soundtrack):
	# bestanden = aufsteigende Dur-Arpeggio-Sting, gescheitert = tiefer Bass-Stampfer.
	if _passed:
		play_motif("synth_lead", [0, 4, 7], 0.13, -12.0)
	else:
		play_note("bass_pluck", -12, -12.0)


func _on_emergency_window(_reason: String, _seconds_left: float, _bribe_cost: int, _bribe_chance: float) -> void:
	play_sfx("alarm_klaxon", 1.12, -4.0)
	_play_mood(MOOD_TENSE, false)


func _on_tile_damaged(_grid_pos: Vector2i, _damage_type: String, severity: float) -> void:
	play_sfx("explosion" if severity >= 0.6 else "hull_scrape", randf_range(0.9, 1.1), -5.0)


func _on_distraction_triggered(_kind: String, _grid_pos: Vector2i) -> void:
	play_sfx("radar_ping", 1.15, -8.0)


func _on_dampener_jolt(_abuse_count: int) -> void:
	play_sfx("dock_clamp", 0.85, -6.0)


func _on_tactile_panel(_tile_pos: Vector2i, _interactable_def: Dictionary) -> void:
	play_sfx("ui_click", 1.0, -8.0)


func _on_captain_created(_profile: Dictionary) -> void:
	play_sfx("ui_click", 1.2, -6.0)
	_play_mood(MOOD_DOCKED, false)


func _on_docking_state_changed(state_name: String, _location_id: String = "") -> void:
	var low := state_name.to_lower()
	if low.contains("docked"):
		play_sfx("airlock_hiss", 1.0, -6.0)
		_play_mood(MOOD_DOCKED, false)
	elif low.contains("undock") or low.contains("flight") or low.contains("sector"):
		play_sfx("airlock_hiss", 1.15, -8.0)
		# Aufsteigendes Gitarren-Sting (Machine-Head-Gitarre aus dem Soundtrack): "Ab geht's!"
		play_motif("guitar_stab", [0, 7], 0.12, -13.0)
		_play_mood(MOOD_SECTOR, false)


func _on_docking_clamp_locked(_location_id: String = "") -> void:
	play_sfx("dock_clamp", 1.0, -4.0)
	play_sfx("airlock_hiss", 1.0, -7.0)
	# Tiefer Bass-Stampfer (geernteter franbass-Sample-Bass) als physische Landung.
	play_note("bass_pluck", -7, -13.0)
	_play_mood(MOOD_DOCKED, false)


func _on_docking_impact(intensity: float = 0.5) -> void:
	play_sfx("hull_scrape", lerpf(0.85, 1.15, clampf(intensity, 0.0, 1.0)), -5.0)


func _on_thruster_state_changed(thrust_0_1: float, rcs_active: bool = false) -> void:
	set_engine_thrust(thrust_0_1, rcs_active)


func _on_thruster_strafe_changed(strafe_0_1: float) -> void:
	set_engine_strafe(strafe_0_1)


## FREEPORT-FM-Ident-Jingle: jedes echte Track-Laden (Mood-Wechsel, Next/Prev,
## Fade-Ende) bekommt ein weiches, zufällig übersetztes Gitarren-Sting — wie
## ein Radiosender, der sich vor dem nächsten Titel meldet.
func _on_mod_started(_title: String) -> void:
	if sfx == null or mode == MODE_MUTE:
		return
	var root_semi: int = int([0, 3, 5, 7, 10][randi() % 5])
	sfx.play_motif("guitar_stab", [root_semi, root_semi + 7], 0.11, -16.0)


func _on_weapon_fired(_weapon_id: String = "") -> void:
	play_sfx("weapon_laser", randf_range(0.94, 1.08), -5.0)


func _on_patrol_pursuit_changed(in_pursuit: bool, _threat_level: float = 1.0) -> void:
	if in_pursuit:
		play_sfx("alarm_klaxon", 1.0, -5.0)
		# Never force-restart if already playing POLICE music!
		_play_mood(MOOD_POLICE, current_mood != MOOD_POLICE)
	else:
		if current_mood == MOOD_POLICE:
			_play_mood(MOOD_SECTOR, false)


func _on_sector_zone_changed(_zone_id: String, danger_level: float = 0.0) -> void:
	# v0.1.2 Hysteresis: Nebulae & nearby ships only modulate the LFO filter — never
	# bounce the soundtrack back and forth! Only truly dangerous zones (>= 0.82) shift to TENSE,
	# and only calm zones (<= 0.42) fade back to SECTOR once the hold cooldown elapsed.
	if current_mood == MOOD_POLICE or current_mood == MOOD_DOCKED:
		return
	if danger_level >= 0.82 and current_mood != MOOD_TENSE:
		_play_mood(MOOD_TENSE, false)
	elif danger_level <= 0.42 and current_mood == MOOD_TENSE:
		_play_mood(MOOD_SECTOR, false)


func _on_prox_alarm_ping(urgency: float = 0.5) -> void:
	play_sfx("radar_ping", lerpf(0.9, 1.45, clampf(urgency, 0.0, 1.0)), -7.0)


func _on_ui_click() -> void:
	play_sfx("ui_click", randf_range(0.96, 1.06), -9.0)


func _on_pod_jettisoned_audio(_item_id: String, _item_name: String, _mass_kg: float, _world_pos: Vector2, _impulse: Vector2) -> void:
	# M3.5: Mag-Clamp-Ausklinkung — metallisches Löse-Geräusch.
	play_sfx("pod_release", randf_range(0.92, 1.1), -6.0)


func _on_pod_retrieved_audio(_item_id: String, _pod_uid: String) -> void:
	# M3.5: Bergung — Clamp greift wieder zu.
	play_sfx("dock_clamp", 1.12, -7.0)


func _on_surrender_offer_audio(_faction_id: String) -> void:
	# M3.5: Piraten-Funk — komisches Blönken für die Unterhandlung (M4: Kaperei).
	play_sfx("comms_blip", 0.92, -4.0)
	play_sfx("comms_blip", 1.22, -5.0)


## Ben-Burtt-Inspired Layered Doppler Starship Flyby Whoosh for 3D Planet Landings!
## Dynamically pitched & shaped by the player's installed Engine profile (16-bit signed WAV!).
func play_doppler_flyby(engine_id: String = "") -> void:
	var ed := DataRegistry.get_by_id("engines", engine_id if not engine_id.is_empty() else GameState.active_engine_id)
	var base_pitch := clampf(float(ed.get("pitch_base", 1.0)), 0.55, 1.65)
	var rate := 22050
	var dur := 1.85
	var n := int(float(rate) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var ph_turb := 0.0
	var ph_sub := 0.0
	var ph_harm := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 99123 + engine_id.hash()
	var lp_noise := 0.0
	for i in range(n):
		var u := float(i) / float(n)
		# Classic Doppler curve: high approach pitch -> rapid pass-by pitch drop around u = 0.46!
		var doppler := 1.52 - 0.92 * (1.0 / (1.0 + exp(-(u - 0.46) * 10.5)))
		var env := sin(clampf(u, 0.0, 1.0) * PI)
		env = pow(env, 0.85) * (0.45 + 0.55 * exp(-pow((u - 0.46) * 3.8, 2.0)))
		var f_turb := (240.0 * base_pitch) * doppler
		var f_sub := (68.0 * base_pitch) * doppler
		ph_turb += TAU * f_turb / float(rate)
		ph_sub += TAU * f_sub / float(rate)
		ph_harm += TAU * (f_turb * 2.03) / float(rate)
		var raw_n := rng.randf_range(-1.0, 1.0)
		lp_noise = lp_noise * 0.86 + raw_n * 0.14
		var s := (sin(ph_turb) * 0.32 + sin(ph_sub) * 0.36 + sin(ph_harm) * 0.14 + lp_noise * 0.42) * env * 0.72
		var q := clampi(int(round(s * 32767.0)), -32767, 32767)
		pcm[i * 2] = q & 0xFF
		pcm[i * 2 + 1] = (q >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	p.volume_db = -3.5
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
