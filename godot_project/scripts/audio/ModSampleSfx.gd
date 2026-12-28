class_name ModSampleSfx
extends Node
## Smart MOD-Sample Harvester + Paula 8-bit Procedural Fallback SFX Engine.
##
## Scans discovered `.mod` files (header + raw 8-bit signed PCM only, no pattern parsing),
## analyzes each sample's acoustic traits (length, loop, zero-crossing rate, attack sharpness,
## and name hints), and maps the best candidates into in-memory `AudioStreamWAV` (`FORMAT_8_BITS`)
## buffers for all game SFX slots. Any slot without a strong MOD match falls back to deterministic
## 8-bit Paula procedural synthesis.

const SFX_BUS_NAME: StringName = &"ModSfx"
const SPATIAL_BUS_NAME: StringName = &"ModSfxSpatial"
const ENGINE_BUS_NAME: StringName = &"ModEngine"
const DEFAULT_RATE: int = 16574
const POOL_SIZE: int = 12
const SPATIAL_POOL_SIZE: int = 6

const SFX_SLOTS: Array[String] = [
	"engine_hum",
	"rcs_puff",
	"weapon_laser",
	"dock_clamp",
	"airlock_hiss",
	"hull_scrape",
	"explosion",
	"alarm_klaxon",
	"radar_ping",
	"ui_click",
	"radio_static",
	"pod_release",
	"comms_blip",
	"engine_sub",
	"space_hum",
]

## Pitchbare Instrumenten-Bank, geerntet aus den Soundtrack-MODs (Playtest-Wunsch:
## "nice samples aus den .mod-Dateien — Gitarre vom Machine-Head-Track, nice Bass —
## pitchbar"). Anders als die SFX-Slots (funktionale Geräusche) sind das *musikalische*
## One-Shots: abspielbar mit beliebiger Höhe über play_instrument()/play_note()/
## play_motif() — z. B. Andock-Stings, Radio-Jingles, Comms-Motive.
const INSTRUMENT_SLOTS: Array[String] = ["guitar_stab", "bass_pluck", "synth_lead"]

## Mindest-Score, damit ein Sample als Instrument gewinnt (Quellspec. +3.0,
## Namens-Hint +2.5, akustische Traits bis +2.3 — s. _score_sample_for_instrument).
const INSTRUMENT_MIN_SCORE: float = 4.5

## Slots, die ausschließlich über Original-Namen-Hints gewinnen dürfen: ohne
## Treffer bleibt der saubere prozedurale Paula-Fallback. Schutz gegen Vokal-
## Samples in Rausch-Slots (Playtest: "You know what?" als rcs_puff — "whAT?"
## enthielt den Hint "hat" -> gruselige Störknacken-Stimmen-Salven).
const HINT_REQUIRED_SLOTS: Array[String] = ["rcs_puff", "radio_static", "comms_blip", "ui_click", "radar_ping"]

## Präferenz-Quellen + Namens-Hints. Die gebündelten Dateien sind intern umbenannte
## Demoszene-Titel; die Hints matchen die ORIGINAL-ProTracker-Sample-Namen
## (per Header-Dump verifiziert):
##  - freeport_fm_alert_03.mod: Credits sagen wörtlich, die Gitarren-Samples in
##    diesem Modul stammen von Machine Head (Samples "gitarowe…"/"…machine head").
##  - freeport_fm_dock_04.mod: kompletter ST-16:franbass1..13 Bass-One-Shot-Satz.
##  - freeport_fm_sector_01.mod: ST-01:sixtease / ST-01:heavysynth Leads.
## Externe Mods (--audio-external-mods) können über die Hints ebenfalls gewinnen.
const INSTRUMENT_SOURCES: Dictionary = {
	"guitar_stab": {
		"prefer": ["freeport_fm_alert_03.mod"],
		"hints": ["gitar", "gtr", "riff", "machine head", "davidian"],
		"rate": 16574,
		"max_bytes": 24000,
	},
	"bass_pluck": {
		"prefer": ["freeport_fm_dock_04.mod"],
		"hints": ["franbass", "funbass", "bass"],
		"avoid": ["bassd", "bass drum", "bassdrum", "kick"],
		"rate": 11025,
		"max_bytes": 12000,
	},
	"synth_lead": {
		"prefer": ["freeport_fm_sector_01.mod"],
		"hints": ["sixtease", "heavysynth", "synth", "lead", "r8-"],
		"rate": 16574,
		"max_bytes": 16000,
	},
}

var _enabled: bool = false
var _streams: Dictionary = {} # sfx_id -> AudioStreamWAV
var _harvest_report: Dictionary = {} # sfx_id -> Dictionary(source, mod_file, sample_name, score)
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _spatial_pool: Array[AudioStreamPlayer2D] = []
var _spatial_cursor: int = 0
var _spatial_bus_idx: int = -1
var _rcs_cooldown: float = 0.0
var _rcs_active: bool = false
# --- Triebwerk-System (v0.0.1.2 Playtest: Bass/Gitarren-Timbre, Pitching,
# --- Sustain-Build-up, Stereopan nach Triebwerk-Layout & Strafe, Innenraum-Wummen) ---
var _engine_thrust: float = 0.0
var _engine_strafe: float = 0.0      # -1..1 seitlicher Schub (QE / Stick)
var _engine_sustain: float = 0.0    # 0..1 baut sich auf, solange Gas gegeben wird
var _engine_balance: float = 0.0    # -1..1 statisches Links/Rechts-Triebwerk-Layout
var _engine_count: int = 1          # Anzahl Triebwerke -> Breite
var _engine_inside: float = 1.0     # 1 = Innenraum (Wummen/Lowpass), 0 = Flug (klar)
var _engine_l: AudioStreamPlayer = null
var _engine_r: AudioStreamPlayer = null
var _engine_sub: AudioStreamPlayer = null
var _ambient: AudioStreamPlayer = null
var _ambient_level: float = 0.0     # 0..1 Raum-Ambience (rausgezoomt = 1)
var _engine_bus_idx: int = -1       # ModEngine-Bus (Innenraum-Lowpass)
# --- Austauschbare Triebwerke (jeweils eigenes MOD-Sample-Loop-Profil!) ---
var _active_engine_id: String = "eng_stock_ion"
var _engine_profile_streams: Dictionary = {}   # engine_id -> AudioStreamWAV
var _engine_profile_params: Dictionary = {}    # engine_id -> {pitch_base, pitch_max, lpf_hz, sub_mix}
var _engine_harvest_report: Dictionary = {}    # engine_id -> {source, mod_file, sample_name}
var _engine_preview_timer: float = 0.0
var _engine_preview_id: String = ""
# --- Pitchbare Instrumenten-Bank (aus dem Soundtrack geerntet) ---
var _instrument_streams: Dictionary = {} # instrument_id -> AudioStreamWAV
var _instrument_report: Dictionary = {}  # instrument_id -> Dictionary(source, mod_file, sample_name, score, bytes)
var _motif_queue: Array = []             # [{t, id, semitone, vol}] — Zeit in _motif_clock
var _motif_clock: float = 0.0


func _ready() -> void:
	_enabled = not ModSynthEngine.is_audio_output_disabled()
	_build_procedural_defaults()
	if _enabled:
		_ensure_sfx_bus()
		_ensure_spatial_bus()
		for i in POOL_SIZE:
			var p := AudioStreamPlayer.new()
			p.name = "SfxVoice_%d" % i
			p.bus = SFX_BUS_NAME
			add_child(p)
			_pool.append(p)
		for j in SPATIAL_POOL_SIZE:
			var sp := AudioStreamPlayer2D.new()
			sp.name = "SpatialVoice_%d" % j
			sp.bus = SPATIAL_BUS_NAME
			sp.max_distance = 3800.0
			sp.attenuation = 1.45
			sp.panning_strength = 1.65
			add_child(sp)
			_spatial_pool.append(sp)
		_setup_engine_audio()


func _process(delta: float) -> void:
	_advance_motifs(delta)
	if not _enabled:
		return
	if _rcs_cooldown > 0.0:
		_rcs_cooldown = maxf(0.0, _rcs_cooldown - delta)
	if _rcs_active and _rcs_cooldown <= 0.0:
		play_sfx("rcs_puff", randf_range(0.92, 1.12), -8.0)
		_rcs_cooldown = 0.14
	_update_engine_audio(delta)


func _ensure_sfx_bus() -> int:
	var idx := AudioServer.get_bus_index(SFX_BUS_NAME)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, SFX_BUS_NAME)
	AudioServer.set_bus_send(idx, &"Master")
	return idx


func _ensure_spatial_bus() -> int:
	if _spatial_bus_idx >= 0 and _spatial_bus_idx < AudioServer.bus_count:
		return _spatial_bus_idx
	var idx := AudioServer.get_bus_index(SPATIAL_BUS_NAME)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, SPATIAL_BUS_NAME)
		AudioServer.set_bus_send(idx, &"Master")
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.35
		rev.damping = 0.65
		rev.spread = 0.78
		rev.dry = 1.0
		rev.wet = 0.08
		AudioServer.add_bus_effect(idx, rev, 0)
		AudioServer.set_bus_effect_enabled(idx, 0, true)
	_spatial_bus_idx = idx
	return idx


## Zoom- & Nebel-abhängiger Raum-Hall auf dem Positions-SFX-Bus (trocken im Innenraum,
## weiter Raumhall im Sektor-Zoom & tiefer Unterwasser-Hall im Nebel; Musik bleibt glasklar!).
func set_zoom_reverb(zoom_fraction_0_1: float, nebula_depth_0_1: float = 0.0) -> void:
	if not _enabled:
		return
	var idx := _ensure_spatial_bus()
	if idx < 0 or AudioServer.get_bus_effect_count(idx) < 1:
		return
	var rev := AudioServer.get_bus_effect(idx, 0) as AudioEffectReverb
	if rev == null:
		return
	var z := clampf(zoom_fraction_0_1, 0.0, 1.0)
	var n := clampf(nebula_depth_0_1, 0.0, 1.0)
	rev.room_size = clampf(lerpf(0.20, 0.72, z) + n * 0.16, 0.15, 0.92)
	rev.wet = clampf(lerpf(0.03, 0.24, z) + n * 0.12, 0.02, 0.38)
	rev.damping = lerpf(0.72, 0.50, z) + n * 0.18


## Echtes 2D-Positional-Audio (Stereo-Panning + Distanz-Dämpfung relativ zur Kamera!).
func play_spatial_sfx(sfx_id: String, world_pos: Vector2, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if not _enabled or _spatial_pool.is_empty():
		return
	var stream: AudioStreamWAV = _streams.get(sfx_id, null) as AudioStreamWAV
	if stream == null:
		return
	var sp := _spatial_pool[_spatial_cursor]
	_spatial_cursor = (_spatial_cursor + 1) % _spatial_pool.size()
	sp.global_position = world_pos
	sp.stream = stream
	sp.pitch_scale = clampf(pitch_scale, 0.35, 3.0)
	sp.volume_db = vol_db
	sp.play()


func set_sfx_volume_db(db: float) -> void:
	if _enabled:
		AudioServer.set_bus_volume_db(_ensure_sfx_bus(), db)
		AudioServer.set_bus_volume_db(_ensure_spatial_bus(), db)


func get_harvest_report() -> Dictionary:
	return _harvest_report.duplicate(true)


## QA/Diagnose: welche Instrumente aus welchem MOD geerntet wurden
## (source=mod => echtes Soundtrack-Sample, sonst leer = nicht gefunden).
func get_instrument_report() -> Dictionary:
	return _instrument_report.duplicate(true)


## QA/Diagnose: welche Triebwerks-Profile aus welchem MOD geerntet wurden.
func get_engine_profile_report() -> Dictionary:
	return _engine_harvest_report.duplicate(true)


## Wechselt das aktive Triebwerk (tauscht den 16-bit MOD-Sample-Loop + Pitch/Filter-Charakter).
func set_engine_profile(engine_id: String) -> void:
	if engine_id.is_empty():
		return
	_active_engine_id = engine_id
	_apply_engine_stream_for(engine_id)


## Spielt eine 1.6s-Hörprobe (Spool-Up & Auslauf) des gewählten Triebwerks direkt im Raumdock ab!
func preview_engine_profile(engine_id: String) -> void:
	if not _enabled or _engine_l == null:
		return
	_engine_preview_id = engine_id
	_engine_preview_timer = 1.65
	_apply_engine_stream_for(engine_id)


func _apply_engine_stream_for(engine_id: String) -> void:
	if _engine_l == null or _engine_r == null:
		return
	var st: AudioStreamWAV = _engine_profile_streams.get(engine_id, _streams.get("engine_hum", null)) as AudioStreamWAV
	if st != null:
		var was_playing := _engine_l.playing
		_engine_l.stream = st
		_engine_r.stream = st
		if was_playing:
			_engine_l.play()
			_engine_r.play()


func get_stream(sfx_id: String) -> AudioStreamWAV:
	return _streams.get(sfx_id, null) as AudioStreamWAV


func play_sfx(sfx_id: String, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if not _enabled or _pool.is_empty():
		return
	var stream: AudioStreamWAV = _streams.get(sfx_id, null) as AudioStreamWAV
	if stream == null:
		return
	_play_stream(stream, pitch_scale, vol_db)


## Pitchbare Instrumenten-Wiedergabe (linearer pitch_scale; 1.0 = Original-Höhe).
## Quellen: INSTRUMENT_SLOTS, geerntet aus dem Soundtrack (s. oben).
func play_instrument(instrument_id: String, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if not _enabled or _pool.is_empty():
		return
	var stream: AudioStreamWAV = _instrument_streams.get(instrument_id, null) as AudioStreamWAV
	if stream == null:
		return
	_play_stream(stream, pitch_scale, vol_db)


## Musikalische Schnittstelle: Tonhöhen-Versatz in Halbtönen relativ zur
## Original-Novale des Samples (-12 = eine Oktave tiefer, +7 = Quinte höher).
func play_note(instrument_id: String, semitone: int = 0, vol_db: float = 0.0) -> void:
	play_instrument(instrument_id, pow(2.0, float(semitone) / 12.0), vol_db)


## Kleiner Motif-Player: plant eine Tonhöhen-Folge ohne Timer (läuft über
## _process/_advance_motifs — headless-sicher, keine Scene-Abhängigkeit).
func play_motif(instrument_id: String, semitones: Array, step_s: float = 0.13, vol_db: float = -10.0) -> void:
	var step := maxf(step_s, 0.02)
	for i in semitones.size():
		_motif_queue.append({
			"t": _motif_clock + float(i) * step,
			"id": instrument_id,
			"semitone": int(semitones[i]),
			"vol": vol_db,
		})
	_motif_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t"]) < float(b["t"])
	)


func _advance_motifs(delta: float) -> void:
	_motif_clock += delta
	while not _motif_queue.is_empty() and float(_motif_queue[0]["t"]) <= _motif_clock:
		var note: Dictionary = _motif_queue.pop_front()
		play_note(String(note["id"]), int(note["semitone"]), float(note["vol"]))


func _play_stream(stream: AudioStreamWAV, pitch_scale: float, vol_db: float) -> void:
	var player := _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.25, 3.0)
	player.volume_db = clampf(vol_db, -48.0, 6.0)
	player.play()


func set_engine_thrust(thrust_0_1: float, rcs_active: bool) -> void:
	_engine_thrust = clampf(thrust_0_1, 0.0, 1.0)
	_rcs_active = rcs_active


## Triebwerk-Layout: Wie viele Triebwerke haben wir links (port) und rechts (starboard)?
## -> bestimmt das statische Stereo-Balance & die Gesamtbreite des Drums.
func set_engine_layout(left_count: int, right_count: int) -> void:
	var l := maxi(0, int(left_count))
	var r := maxi(0, int(right_count))
	if l + r > 0:
		_engine_balance = clampf((float(r) - float(l)) / float(l + r), -1.0, 1.0)
	_engine_count = clampi(l + r, 1, 12)


## Seitlicher Schub (QE / Joystick): schert das Triebwerk-Panel dynamisch in die Kurve.
func set_engine_strafe(strafe_0_1: float) -> void:
	_engine_strafe = clampf(strafe_0_1, -1.0, 1.0)


## Innenraum- vs. Flug-Kontext: innen hören wir nur das Wummen (starker Lowpass),
## außen dröhnt der volle Triebwerk-Block (Playtest: "drinnen nur wummern").
func set_engine_inside(fraction_0_1: float) -> void:
	_engine_inside = clampf(fraction_0_1, 0.0, 1.0)


## Raum-Ambience: rausgezoomt (Strategic View) => tiefes Hall/Atmo-Bett.
func set_ambient_level(level_0_1: float) -> void:
	_ambient_level = clampf(level_0_1, 0.0, 1.0)


func _setup_engine_audio() -> void:
	# Bass-Gitarren-Drone: links + rechts + Sub auf einem eigenen ModEngine-Bus
	# (der Bus trägt den Innenraum-Lowpass — AudioStreamPlayer haben in Godot 4.7
	# KEINE per-Player-Effekte & kein pan!). Streams: engine_hum (Bass-Drone),
	# engine_sub (tiefe 32-Hz-Grundwelle), space_hum (Atmo/Hall-Bett auf ModSfx).
	_ensure_engine_bus()
	_engine_l = _make_engine_player("EngineL", ENGINE_BUS_NAME)
	_engine_r = _make_engine_player("EngineR", ENGINE_BUS_NAME)
	_engine_sub = _make_engine_player("EngineSub", ENGINE_BUS_NAME)
	_ambient = _make_engine_player("SpaceAmbience", SFX_BUS_NAME)


## Eigener Bus für die Triebwerk-Layer mit Lowpass (Innenraum-Wummen).
## Godot-4.7-Fakt: Effekte hängen an BUSSEN, nicht an AudioStreamPlayern.
func _ensure_engine_bus() -> int:
	if _engine_bus_idx >= 0:
		return _engine_bus_idx
	var idx := AudioServer.get_bus_index(ENGINE_BUS_NAME)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, ENGINE_BUS_NAME)
		AudioServer.set_bus_send(idx, &"Master")
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 3400.0
		AudioServer.add_bus_effect(idx, lpf, 0)
		AudioServer.set_bus_effect_enabled(idx, 0, true)
	_engine_bus_idx = idx
	return idx


func _make_engine_player(p_name: String, bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = p_name
	p.bus = bus_name
	p.volume_db = -48.0
	add_child(p)
	return p


func _update_engine_audio(delta: float) -> void:
	if not _enabled or _engine_l == null:
		return
	# Streams lazily sichern (MOD-Harvest kann erst nach _ready nachladen).
	var desired_eng_id := _engine_preview_id if _engine_preview_timer > 0.0 else _active_engine_id
	var desired_stream: AudioStreamWAV = _engine_profile_streams.get(desired_eng_id, _streams.get("engine_hum", null)) as AudioStreamWAV
	if _engine_l.stream != desired_stream and desired_stream != null:
		_engine_l.stream = desired_stream
		_engine_r.stream = desired_stream
	if _engine_sub.stream == null:
		_engine_sub.stream = _streams.get("engine_sub", null)
	if _ambient.stream == null:
		_ambient.stream = _streams.get("space_hum", null)

	var preview_thrust := 0.0
	var previewing := _engine_preview_timer > 0.0
	if previewing:
		_engine_preview_timer = maxf(0.0, _engine_preview_timer - delta)
		var u := 1.0 - (_engine_preview_timer / 1.65)
		# Smooth spool-up -> roar peak -> wind-down preview envelope!
		preview_thrust = sin(PI * clampf(u, 0.0, 1.0)) * 0.92
		if _engine_preview_timer <= 0.0:
			_engine_preview_id = ""
			_apply_engine_stream_for(_active_engine_id)

	var eff_thrust := maxf(_engine_thrust, preview_thrust)
	# Sustain: je länger das Gas gehalten wird, desto tiefer/breiter/höher wird's.
	if eff_thrust > 0.03:
		_engine_sustain = clampf(_engine_sustain + delta * 0.35, 0.0, 1.0)
	else:
		_engine_sustain = maxf(0.0, _engine_sustain - delta * 0.9)

	var ep: Dictionary = _engine_profile_params.get(desired_eng_id, {"pitch_base": 0.72, "pitch_max": 1.15, "lpf_hz": 1800.0, "sub_mix": 0.35})
	var eff_inside := 0.0 if previewing else _engine_inside

	# Innenraum-Wummen: Lowpass AUF DEM ENGINE-BUS, skaliert am Triebwerk-Filter!
	var open_cut := clampf(float(ep.get("lpf_hz", 2000.0)) * 1.45, 700.0, 4200.0)
	var cut := lerpf(open_cut, 240.0, eff_inside)
	var eidx := _ensure_engine_bus()
	if eidx >= 0:
		var lf := AudioServer.get_bus_effect(eidx, 0) as AudioEffectLowPassFilter
		if lf != null:
			lf.cutoff_hz = cut
	if _ambient.stream != null:
		_ambient.volume_db = lerpf(-48.0, -22.0, _ambient_level * (1.0 - _engine_inside * 0.6))
		_ambient.pitch_scale = 0.8
		if _ambient_level > 0.02 and not _ambient.playing:
			_ambient.play()
		elif _ambient_level <= 0.02 and _ambient.playing:
			_ambient.stop()

	var thrust := eff_thrust
	var active := thrust > 0.03
	var p_base := float(ep.get("pitch_base", 0.70))
	var p_max := float(ep.get("pitch_max", 1.15))
	var pitch := lerpf(p_base, p_max, thrust) * lerpf(1.0, 1.18, _engine_sustain)
	var base_pan := _engine_balance * 0.45
	var spread := clampf(0.15 + 0.25 * _engine_count / 8.0 + 0.35 * _engine_sustain, 0.0, 0.8)
	var strafe_pan := _engine_strafe * 0.4
	var pan_pos := clampf(base_pan + strafe_pan, -1.0, 1.0)
	var theta := (pan_pos + 1.0) * 0.25 * PI
	var gain_l := sqrt(2.0) * cos(theta)
	var gain_r := sqrt(2.0) * sin(theta)
	var det := 0.003 + 0.008 * spread
	_engine_l.pitch_scale = clampf(pitch * (1.0 - det), 0.25, 2.8)
	_engine_r.pitch_scale = clampf(pitch * (1.0 + det), 0.25, 2.8)
	var vol := lerpf(-26.0, -6.5, thrust) + lerpf(0.0, -5.0, _engine_sustain * thrust)
	var inside_cut := lerpf(0.0, -22.0, eff_inside)
	var lvol := vol - 4.5 + inside_cut + linear_to_db(maxf(gain_l, 0.001))
	var rvol := vol - 4.5 + inside_cut + linear_to_db(maxf(gain_r, 0.001))
	var sub_mix := float(ep.get("sub_mix", 0.35))
	var sub_bias_db := lerpf(-10.0, 2.0, clampf(sub_mix, 0.0, 1.0))
	if active:
		_engine_l.volume_db = lvol
		_engine_r.volume_db = rvol
		_engine_sub.volume_db = lerpf(-40.0, -18.0, thrust) + sub_bias_db + inside_cut
		_engine_sub.pitch_scale = lerpf(0.42, 0.92, thrust)
		if not _engine_l.playing:
			_engine_l.play()
			_engine_r.play()
			_engine_sub.play()
	else:
		_engine_l.volume_db = -48.0
		_engine_r.volume_db = -48.0
		_engine_sub.volume_db = -48.0
		if _engine_l.playing:
			_engine_l.stop()
			_engine_r.stop()
			_engine_sub.stop()


# ---------------------------------------------------------------------------
# MOD Sample Harvesting
# ---------------------------------------------------------------------------

func harvest_from_paths(paths: Array) -> Dictionary:
	_build_procedural_defaults()
	_instrument_streams = {}
	_instrument_report = {}
	var best_scores: Dictionary = {}
	for slot in SFX_SLOTS:
		best_scores[slot] = 0.0
	var best_instrument_scores: Dictionary = {}
	for islot in INSTRUMENT_SLOTS:
		best_instrument_scores[islot] = 0.0

	for raw_path in paths:
		var path := String(raw_path)
		if path.is_empty():
			continue
		var mod := ModParser.load_file(path, false)
		if not mod.ok:
			continue
		for i in range(1, mod.samples.size()):
			var s: Dictionary = mod.samples[i]
			var pcm: PackedByteArray = s.get("pcm", PackedByteArray())
			var length := pcm.size()
			if length < 128:
				continue
			var traits := _analyze_sample(s)
			if float(traits["rms"]) < 0.04:
				continue
			for slot in SFX_SLOTS:
				# v0.0.1.4: engine_hum bleibt PROZEDURAL (weicher, gesättigter
				# Bass-Drone). Ein rhythmisches MOD-Loop-Sample als Dauerton würde
				# pulsieren (Pitch runter) und zwischen den L/R-Kopien schweben —
				# genau das "überdröhnte" Bild. Aus den MODs kommen nur die
				# One-Shot-Stings (Instrumente & funktionale SFX).
				if slot == "engine_hum":
					continue
				var score := _score_sample_for_slot(slot, s, traits)
				if score > float(best_scores[slot]) and score >= 1.5:
					best_scores[slot] = score
					var wav := _build_wav_from_mod_sample(slot, s, pcm)
					if wav != null:
						_streams[slot] = wav
						_harvest_report[slot] = {
							"source": "mod",
							"mod_file": mod.file_name,
							"sample_name": String(s.get("name", "")),
							"score": snappedf(score, 0.01),
						}
			for islot in INSTRUMENT_SLOTS:
				var iscore := _score_sample_for_instrument(islot, s, traits, mod.file_name)
				if iscore > float(best_instrument_scores[islot]) and iscore >= INSTRUMENT_MIN_SCORE:
					best_instrument_scores[islot] = iscore
					var iwav := _build_wav_from_instrument_sample(islot, s, pcm)
					if iwav != null:
						_instrument_streams[islot] = iwav
						_instrument_report[islot] = {
							"source": "mod",
							"mod_file": mod.file_name,
							"sample_name": String(s.get("name", "")),
							"score": snappedf(iscore, 0.01),
							"bytes": iwav.data.size(),
						}

	_harvest_engine_profiles(paths)
	return get_harvest_report()


## Erntet für jedes installierbare Triebwerk aus `data/engines.json` ein echtes
## MOD-Sample und baut daraus einen klickfreien, DC-bereinigten 16-bit-Loop
## (50% Overlap-Add Hann-Crossfade + Lowpass-Formung + Sub-Fundament)!
func _harvest_engine_profiles(paths: Array) -> void:
	_engine_profile_streams.clear()
	_engine_profile_params.clear()
	_engine_harvest_report.clear()

	var engine_defs: Array = []
	var dr := get_node_or_null("/root/DataRegistry")
	if dr != null and dr.has_method("get_list"):
		engine_defs = dr.call("get_list", "engines")
	if engine_defs.is_empty():
		return

	# Parse target MOD files once
	var mod_by_name: Dictionary = {}
	for raw_path in paths:
		var path := String(raw_path)
		if path.is_empty():
			continue
		var fname := path.get_file().to_lower()
		var needed := false
		for ed in engine_defs:
			if String(ed.get("mod_source", "")).to_lower() == fname:
				needed = true
				break
		if not needed:
			continue
		var parsed := ModParser.load_file(path, false)
		if parsed.ok:
			mod_by_name[fname] = parsed

	for ed in engine_defs:
		var eid := String(ed.get("id", ""))
		if eid.is_empty():
			continue
		_engine_profile_params[eid] = {
			"pitch_base": float(ed.get("pitch_base", 0.72)),
			"pitch_max": float(ed.get("pitch_max", 1.18)),
			"lpf_hz": float(ed.get("lpf_hz", 1600.0)),
			"sub_mix": float(ed.get("sub_mix", 0.35)),
		}
		var target_file := String(ed.get("mod_source", "")).to_lower()
		var hints: Array = ed.get("sample_hints", [])
		var mod: ModParser = mod_by_name.get(target_file, null) as ModParser
		var best_sample: Dictionary = {}
		var best_score := -1.0
		if mod != null:
			for i in range(1, mod.samples.size()):
				var s: Dictionary = mod.samples[i]
				var pcm: PackedByteArray = s.get("pcm", PackedByteArray())
				if pcm.size() < 768:
					continue
				var traits := _analyze_sample(s)
				if float(traits["rms"]) < 0.05:
					continue
				var sname := String(s.get("name", "")).to_lower()
				if _has_any(sname, ["kick", "snare", "bd", "drum", "clap", "vocal", "voice", "what"]):
					continue
				var sc := 1.0
				for h in hints:
					if sname.contains(String(h).to_lower()):
						sc += 3.0
						break
				if float(traits["zcr"]) < 0.24:
					sc += 1.2
				if pcm.size() >= 2048:
					sc += 0.8
				if sc > best_score:
					best_score = sc
					best_sample = s

		if not best_sample.is_empty():
			var wav := _build_seamless_mod_engine_loop(best_sample["pcm"], ed)
			if wav != null:
				_engine_profile_streams[eid] = wav
				_engine_harvest_report[eid] = {
					"source": "mod",
					"mod_file": mod.file_name,
					"sample_name": String(best_sample.get("name", "")),
				}
				continue

		# Deterministic procedural fallback if MOD file wasn't present
		_engine_profile_streams[eid] = _streams.get("engine_hum", _synth_paula_wav("engine_hum"))
		_engine_harvest_report[eid] = {
			"source": "paula_synth",
			"mod_file": "",
			"sample_name": "paula_" + eid,
		}


## Extrahiert den harmonischen Kern eines echten MOD-Samples und erzeugt daraus
## einen 100% nahtlosen, klickfreien 16-bit-Signed-Triebwerksloop (Overlap-Add
## Hann-Crossfade + 1-Pol-Tiefpass + harmonisches Sub-Fundament + Soft-Clip).
static func _build_seamless_mod_engine_loop(pcm: PackedByteArray, ed: Dictionary) -> AudioStreamWAV:
	var rate := 16574
	var out_n := 4096
	var src_len := pcm.size()
	if src_len < 512:
		return null

	# Skip attack transient (first 15%), take steady harmonic body!
	var win_len := mini(2048, maxi(512, src_len / 2))
	var start_idx := mini(maxi(0, src_len - win_len), int(float(src_len) * 0.18))

	# Decode signed 8-bit MOD PCM -> float & strip DC offset
	var body := PackedFloat32Array()
	body.resize(win_len)
	var mean := 0.0
	for i in win_len:
		var b := int(pcm[start_idx + i])
		var v := float((b - 256) if b > 127 else b) / 128.0
		body[i] = v
		mean += v
	mean /= float(win_len)
	for i in win_len:
		body[i] -= mean

	# Equal-power 50% overlap-add circular grain loop -> mathematically seamless!
	var buf := PackedFloat32Array()
	buf.resize(out_n)
	buf.fill(0.0)
	var hop := win_len / 2
	var pos := 0
	while pos < out_n:
		for j in win_len:
			var w := 0.5 - 0.5 * cos(TAU * float(j) / float(win_len))
			var dst := (pos + j) % out_n
			buf[dst] += body[j] * w
		pos += hop

	# 1-pole lowpass shaping + subtle sub-harmonic turbine foundation + soft grit
	var lpf_hz := clampf(float(ed.get("lpf_hz", 1400.0)), 320.0, 5000.0)
	var rc := 1.0 / (TAU * lpf_hz)
	var dt := 1.0 / float(rate)
	var alpha := clampf(dt / (rc + dt), 0.02, 0.95)
	var sub_mix := clampf(float(ed.get("sub_mix", 0.30)), 0.0, 0.75)
	var grit := clampf(float(ed.get("grit", 0.15)), 0.0, 0.85)
	var drive := 1.0 + grit * 2.8

	# Two-pass circular LPF warm-up so loop boundary has zero filter discontinuity!
	var y := 0.0
	for pass_i in 2:
		for i in out_n:
			y = y + alpha * (buf[i] - y)
			if pass_i == 1:
				buf[i] = y

	# Blend seamless integer-cycle turbine sub-harmonic + soft saturation & peak normalize
	var peak := 0.001
	for i in out_n:
		var u := float(i) / float(out_n)
		# Integer cycles (10 & 20 cycles over ~0.247s => ~40 Hz & ~81 Hz) -> 100% seamless!
		var sub := 0.65 * sin(TAU * 10.0 * u) + 0.35 * sin(TAU * 20.0 * u)
		var mixed := buf[i] * (1.0 - sub_mix * 0.45) + sub * sub_mix * 0.55
		mixed = tanh(mixed * drive)
		buf[i] = mixed
		peak = maxf(peak, absf(mixed))

	var gain := 0.44 / peak
	var data16 := PackedByteArray()
	data16.resize(out_n * 2)
	for i in out_n:
		var q := clampi(int(round(buf[i] * gain * 32767.0)), -32768, 32767)
		data16[i * 2] = q & 0xFF
		data16[i * 2 + 1] = (q >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data16
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = out_n
	return wav


## Scoret ein Sample als pitchbares Instrument: Präferenz-Quelle (+3.0),
## Original-Namen-Hint (+2.5), akustische Traits (+1.5..+2.3). "avoid"-Namen
## (z. B. Bass-DRUM) werden sofort aussortiert.
func _score_sample_for_instrument(slot: String, s: Dictionary, traits: Dictionary, file_name: String) -> float:
	var cfg: Dictionary = INSTRUMENT_SOURCES[slot]
	var name_low := String(s.get("name", "")).to_lower()
	for a in cfg.get("avoid", []):
		if name_low.contains(String(a)):
			return 0.0
	var length := int(traits["length"])
	var zcr := float(traits["zcr"])
	var attack := float(traits["attack"])
	var max_bytes := int(cfg["max_bytes"])
	var score := 0.0
	for pf in cfg["prefer"]:
		if file_name.to_lower() == String(pf).to_lower():
			score += 3.0
			break
	for h in cfg["hints"]:
		if name_low.contains(String(h)):
			score += 2.5
			break
	match slot:
		"guitar_stab":
			# Saubere, mittige, perkussive Gitarren-Note — kein noisy Cymbal/Vocal!
			if length >= 3000 and length <= max_bytes and attack > 0.5 and zcr >= 0.03 and zcr <= 0.20:
				score += 1.8
				if zcr < 0.09:
					score += 0.5  # noch sauberere Harmonik => gitarrenhafter
		"bass_pluck":
			if length >= 700 and length <= max_bytes and attack > 0.4 and zcr < 0.15:
				score += 1.8
		"synth_lead":
			if length >= 1500 and length <= max_bytes and attack > 0.45 and zcr >= 0.03 and zcr <= 0.22:
				score += 1.5
	return score


## Baut das 8-bit-One-Shot-WAV für ein Instrument (Pitching läuft über
## pitch_scale bei Wiedergabe — klassische Tracker-Semantik).
func _build_wav_from_instrument_sample(slot: String, s: Dictionary, pcm: PackedByteArray) -> AudioStreamWAV:
	var cfg: Dictionary = INSTRUMENT_SOURCES[slot]
	var data := pcm
	var max_bytes := int(cfg["max_bytes"])
	if data.size() > max_bytes:
		data = data.slice(0, max_bytes)
	# v0.0.1.3-FIX: signed 8-bit -> 16-bit signed LE (siehe _build_wav_from_mod_sample).
	var data16 := PackedByteArray()
	data16.resize(data.size() * 2)
	for i in data.size():
		var b := int(data[i])
		var q := ((b - 256) if b > 127 else b) * 256
		data16[i * 2] = q & 0xFF
		data16[i * 2 + 1] = (q >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(cfg["rate"])
	wav.stereo = false
	wav.data = data16
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.loop_begin = 0
	wav.loop_end = data16.size()
	return wav


func _analyze_sample(s: Dictionary) -> Dictionary:
	var pcm: PackedByteArray = s["pcm"]
	var n := pcm.size()
	var step := maxi(1, n / 2048)
	var sum_sq := 0.0
	var zc := 0
	var prev_sign := 0
	var count := 0
	var peak_head := 0.0
	var peak_all := 0.0
	var head_limit := mini(n, 512)
	var idx := 0
	while idx < n:
		var b := int(pcm[idx])
		var v := float(b - 256 if b > 127 else b) / 128.0
		var av := absf(v)
		sum_sq += v * v
		peak_all = maxf(peak_all, av)
		if idx < head_limit:
			peak_head = maxf(peak_head, av)
		var cur_sign := 1 if v >= 0.0 else -1
		if prev_sign != 0 and cur_sign != prev_sign:
			zc += 1
		prev_sign = cur_sign
		count += 1
		idx += step
	var rms := sqrt(sum_sq / float(maxi(count, 1)))
	var zcr := float(zc) / float(maxi(count, 1))
	var attack := peak_head / maxf(peak_all, 0.001)
	return {
		"length": n,
		"looped": bool(s.get("looped", false)),
		"rms": rms,
		"zcr": zcr,
		"attack": attack,
	}


func _score_sample_for_slot(slot: String, s: Dictionary, traits: Dictionary) -> float:
	var name_low := String(s.get("name", "")).to_lower()
	var length := int(traits["length"])
	var looped := bool(traits["looped"])
	var zcr := float(traits["zcr"])
	var attack := float(traits["attack"])
	var score := 0.0
	var hint_hit := false

	match slot:
		"engine_hum":
			if looped and length >= 512 and length <= 16384 and zcr < 0.16:
				score += 2.0
			if _has_any(name_low, ["bass", "synth", "saw", "drone", "pad", "hum", "sub"]):
				score += 2.2
		"rcs_puff":
			if zcr > 0.28 and length >= 400 and length <= 6500:
				score += 1.9
			if _has_any(name_low, ["hihat", "shake", "hiss", "noise", "snare", "cym"]):
				score += 2.0
				hint_hit = true
		"weapon_laser":
			if length >= 512 and length <= 9000 and attack > 0.65:
				score += 1.2
			if _has_any(name_low, ["piui", "highq", "laser", "zap", "pew", "fx", "syn", "slide", "lead"]):
				score += 3.0
		"dock_clamp":
			if attack > 0.75 and zcr < 0.18 and length >= 1000 and length <= 12000:
				score += 1.8
			if _has_any(name_low, ["bassd", "kick", "bd", "tom", "slam", "hit", "metal", "clang"]):
				score += 2.4
		"airlock_hiss":
			if zcr > 0.24 and length >= 2000 and length <= 16000:
				score += 1.9
			if _has_any(name_low, ["snare", "rev", "hiss", "noise", "crash", "air", "breath"]):
				score += 2.0
		"hull_scrape":
			if zcr > 0.14 and zcr < 0.35 and length >= 1500 and length <= 14000:
				score += 1.6
			if _has_any(name_low, ["scrape", "grind", "dist", "crunch", "snare", "tom", "crash"]):
				score += 2.1
		"explosion":
			if zcr > 0.12 and length >= 3000 and length <= 24000 and attack > 0.6:
				score += 1.7
			if _has_any(name_low, ["expl", "boom", "crash", "bassd", "kick", "thunder", "snare"]):
				score += 2.3
		"alarm_klaxon":
			if zcr >= 0.06 and zcr <= 0.24 and length >= 1000 and length <= 14000:
				score += 1.4
			if _has_any(name_low, ["horn", "brass", "stab", "alarm", "siren", "choir", "organ", "orch"]):
				score += 2.8
		"radar_ping":
			if zcr >= 0.08 and zcr <= 0.28 and length >= 400 and length <= 6000 and attack > 0.7:
				score += 1.6
			if _has_any(name_low, ["bell", "ping", "blip", "beep", "pluck", "chime", "highq"]):
				score += 2.6
				hint_hit = true
		"ui_click":
			if length >= 128 and length <= 2400 and attack > 0.75:
				score += 1.7
			if _has_any(name_low, ["tick", "click", "hihat", "rim", "clave", "wood", "perc", "snare"]):
				score += 2.2
				hint_hit = true
		"radio_static":
			if zcr > 0.30 and length >= 512 and length <= 8000:
				score += 2.0
			if _has_any(name_low, ["noise", "static", "hihat", "shake", "cym", "snare"]):
				score += 2.0
				hint_hit = true
		"pod_release":
			if attack > 0.7 and zcr < 0.3 and length >= 400 and length <= 8000:
				score += 1.7
			if _has_any(name_low, ["metal", "clang", "hit", "slam", "kick", "bassd", "perc", "wood", "clave", "tom"]):
				score += 2.3
		"comms_blip":
			if length >= 200 and length <= 3000 and attack > 0.72:
				score += 1.6
			if _has_any(name_low, ["blip", "beep", "ping", "bell", "click", "tone", "key", "radio", "pluck"]):
				score += 2.5
				hint_hit = true
	# Hint-Gate: ohne Namens-Treffer bleibt der prozedurale Fallback (sauberer
	# Sound schlägt jedes zweifelhafte MOD-Sample in Noise/Blip-Slots).
	if slot in HINT_REQUIRED_SLOTS and not hint_hit:
		return 0.0
	return score


func _has_any(text: String, needles: Array) -> bool:
	for n in needles:
		if text.contains(String(n)):
			return true
	return false


func _build_wav_from_mod_sample(slot: String, s: Dictionary, pcm: PackedByteArray) -> AudioStreamWAV:
	var data := pcm
	var rate := DEFAULT_RATE
	var loop_mode := AudioStreamWAV.LOOP_DISABLED
	var loop_begin := 0
	var loop_end := data.size()

	match slot:
		"engine_hum":
			rate = 8287
			loop_mode = AudioStreamWAV.LOOP_FORWARD
			if bool(s.get("looped", false)):
				loop_begin = int(s.get("repeat_offset", 0))
				loop_end = mini(data.size(), loop_begin + int(s.get("repeat_length", data.size())))
			else:
				loop_begin = 0
				loop_end = data.size()
		"rcs_puff":
			rate = 18000
			if data.size() > 2600:
				data = data.slice(0, 2600)
		"weapon_laser":
			rate = 22050
			if data.size() > 5500:
				data = data.slice(0, 5500)
		"dock_clamp":
			rate = 11025
			if data.size() > 6500:
				data = data.slice(0, 6500)
		"airlock_hiss":
			rate = 12000
			if data.size() > 9000:
				data = data.slice(0, 9000)
		"hull_scrape":
			rate = 10500
			if data.size() > 8000:
				data = data.slice(0, 8000)
		"explosion":
			rate = 9000
			if data.size() > 14000:
				data = data.slice(0, 14000)
		"alarm_klaxon":
			rate = 16574
			if data.size() > 7500:
				data = data.slice(0, 7500)
		"radar_ping":
			rate = 22050
			if data.size() > 3600:
				data = data.slice(0, 3600)
		"ui_click":
			rate = 22050
			if data.size() > 1200:
				data = data.slice(0, 1200)
		"radio_static":
			rate = 18000
			if data.size() > 3200:
				data = data.slice(0, 3200)
		"pod_release":
			rate = 11025
			if data.size() > 4500:
				data = data.slice(0, 4500)
		"comms_blip":
			rate = 22050
			if data.size() > 2400:
				data = data.slice(0, 2400)

	# v0.0.1.3-FIX: MOD-PCM ist signed 8-bit — in 16-bit signed LE wandeln
	# (der Mixer dekodiert FORMAT_8_BITS als unsigned -> Krach/DC-Versatz).
	# Geerntete Samples sind One-Shots; Loops ausschließlich prozedural.
	var data16 := PackedByteArray()
	data16.resize(data.size() * 2)
	for i in data.size():
		var b := int(data[i])
		var q := ((b - 256) if b > 127 else b) * 256
		data16[i * 2] = q & 0xFF
		data16[i * 2 + 1] = (q >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data16
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.loop_begin = 0
	wav.loop_end = data16.size()
	return wav


# ---------------------------------------------------------------------------
# Deterministic 8-bit Paula Procedural Fallbacks
# ---------------------------------------------------------------------------

func _build_procedural_defaults() -> void:
	for slot in SFX_SLOTS:
		_streams[slot] = _synth_paula_wav(slot)
		_harvest_report[slot] = {
			"source": "paula_synth",
			"mod_file": "",
			"sample_name": "paula_" + slot,
			"score": 1.0,
		}


static func _synth_paula_wav(slot: String) -> AudioStreamWAV:
	var rate := 16574
	var dur := 0.20
	var loop_mode := AudioStreamWAV.LOOP_DISABLED
	match slot:
		"engine_hum":
			dur = 0.25
			loop_mode = AudioStreamWAV.LOOP_FORWARD
		"rcs_puff":
			dur = 0.12
		"weapon_laser":
			dur = 0.18
		"dock_clamp":
			dur = 0.28
		"airlock_hiss":
			dur = 0.42
		"hull_scrape":
			dur = 0.34
		"explosion":
			dur = 0.55
		"alarm_klaxon":
			dur = 0.35
		"radar_ping":
			dur = 0.14
		"ui_click":
			dur = 0.035
		"radio_static":
			dur = 0.14
		"pod_release":
			dur = 0.22
		"comms_blip":
			dur = 0.09
		"engine_sub":
			dur = 0.25
			loop_mode = AudioStreamWAV.LOOP_FORWARD
		"space_hum":
			dur = 1.0
			loop_mode = AudioStreamWAV.LOOP_FORWARD

	var n := maxi(64, int(round(float(rate) * dur)))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var seed_val: int = (slot.hash() & 0x7FFFFFFF) | 1
	for i in n:
		var t := float(i) / float(rate)
		var u := float(i) / float(n)
		seed_val = (seed_val * 1664525 + 1013904223) & 0x7FFFFFFF
		var noise := (float(seed_val & 0xFFFF) / 32768.0) - 1.0
		var v := 0.0
		match slot:
			"engine_hum":
				# Bass-Gitarren-Drone: leicht gesättigte 40/80/120-Hz-Harmonikreihe
				# (seamless: Ganzzahl-Zyklen über 0.25 s) — klingt nach tiefem Bass,
				# kein flaches Summen mehr (Playtest v0.0.1.2).
				v = 0.45 * tanh(2.4 * sin(TAU * 40.0 * t)) + 0.30 * sin(TAU * 80.0 * t) + 0.16 * sin(TAU * 120.0 * t) + 0.08 * sin(TAU * 160.0 * t)
			"rcs_puff":
				var env := pow(1.0 - u, 1.8)
				v = noise * env * 0.72
			"weapon_laser":
				var env := pow(1.0 - u, 1.5)
				var freq := lerpf(1320.0, 210.0, u)
				v = (1.0 if sin(TAU * freq * t) >= 0.0 else -1.0) * env * 0.65
			"dock_clamp":
				var env := pow(1.0 - u, 2.2)
				var freq := lerpf(170.0, 48.0, minf(1.0, u * 2.2))
				v = (sin(TAU * freq * t) * 0.75 + noise * (0.45 if u < 0.08 else 0.08)) * env
			"airlock_hiss":
				var env := sin(PI * u) * pow(1.0 - u * 0.5, 1.2)
				v = noise * env * 0.65
			"hull_scrape":
				var env := pow(1.0 - u, 1.6)
				v = (sin(TAU * 135.0 * t + 2.5 * sin(TAU * 31.0 * t)) * 0.55 + noise * 0.45) * env
			"explosion":
				var env := pow(1.0 - u, 1.7)
				var freq := lerpf(110.0, 32.0, u)
				v = (noise * 0.68 + sin(TAU * freq * t) * 0.55) * env
			"alarm_klaxon":
				var env := 1.0 - 0.35 * u
				var freq := 640.0 if int(t * 12.0) % 2 == 0 else 480.0
				v = (0.55 * (1.0 if sin(TAU * freq * t) >= 0.0 else -1.0) + 0.3 * sin(TAU * freq * 1.5 * t)) * env * 0.6
			"radar_ping":
				var env := pow(1.0 - u, 2.4)
				v = sin(TAU * 1240.0 * t) * env * 0.75
			"ui_click":
				var env := pow(1.0 - u, 3.0)
				v = (sin(TAU * 1800.0 * t) * 0.6 + noise * 0.4) * env * 0.75
			"radio_static":
				var env := sin(PI * u)
				v = noise * env * 0.65
			"pod_release":
				# Metallisches Löse-Geräusch: tiefer clangender Thump + Klick-Transient.
				var env := pow(1.0 - u, 2.4)
				var freq := lerpf(240.0, 62.0, minf(1.0, u * 2.6))
				v = (sin(TAU * freq * t) * 0.72 + noise * (0.5 if u < 0.06 else 0.1)) * env
			"comms_blip":
				# Zwei-Ton-Funkblip (880 -> 1318 Hz) für Comms/Surrender.
				var env := sin(PI * minf(1.0, u * 1.4))
				var freq := 880.0 if u < 0.5 else 1318.0
				v = (1.0 if sin(TAU * freq * t) >= 0.0 else -1.0) * env * 0.5
			"engine_sub":
				# Tiefe 32-Hz-Grundwelle + gesättigte 64-Hz-Obertöne (Bass-Schwund).
				# Ganzzahl-Zyklen über 0.25 s (32*0.25=8, 64*0.25=16) => nahtlos.
				v = 0.6 * sin(TAU * 32.0 * t) + 0.25 * tanh(3.0 * sin(TAU * 64.0 * t)) + 0.06 * noise
			"space_hum":
				# Raum-Ambience: tiefe, sehr langsame Sinus-Modulationen (1-2 Hz) +
				# 23/41-Hz-Schwankung. Rein sinusförmig = nahtloser 1-s-Loop (kein Klick).
				var mod_a := 0.5 + 0.5 * sin(TAU * 2.0 * t)
				var mod_b := 0.5 + 0.5 * sin(TAU * 1.0 * t + 1.3)
				v = sin(TAU * 41.0 * t) * 0.16 * mod_a + sin(TAU * 23.0 * t) * 0.18 * mod_b + sin(TAU * 11.0 * t) * 0.12
		# v0.0.1.3-FIX: 16-bit signed LE. Der Mixer dekodiert FORMAT_8_BITS als
		# UNSIGNED — vorher geschriebene signed Bytes ergaben +128-Versatz, DC &
		# Krach ("Störknacken" im Playtest). 16-bit ist eindeutig signed.
		var q := clampi(int(round(v * 32767.0)), -32768, 32767)
		pcm[i * 2] = q & 0xFF
		pcm[i * 2 + 1] = (q >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	wav.loop_mode = loop_mode
	wav.loop_begin = 0
	wav.loop_end = pcm.size()
	return wav
