class_name ModSynthEngine
extends Node
## Real-time Amiga Paula style ProTracker player.
##
## Renders a parsed `ModParser` module into an `AudioStreamGenerator` (22050 Hz, 0.12 s buffer)
## on a dedicated `ModMusic` bus (child of Master) that carries a toggleable 5.2 kHz low-pass
## filter (A500 style). Channels use hard-softened LRRL panning (70% / 30%).
## `render(frames)` is public so the mixer can be unit-tested offline (also under --headless).

signal song_looped(loop_count: int)
signal mod_started(title: String)

const MIX_RATE: int = 22050
const BUFFER_LENGTH: float = 0.12
const PAULA_CLOCK: float = 3546894.6
const BUS_NAME: StringName = &"ModMusic"
const PAULA_LPF_HZ: float = 5200.0
const PAN_NEAR: float = 0.70
const PAN_FAR: float = 0.30
const MAX_BLOCK: int = 4096
const MAX_PUSH_FRAMES: int = 2048
const PERIOD_MIN: int = 113
const PERIOD_MAX: int = 856

const BASE_PERIODS: Array = [
	856, 808, 762, 720, 678, 640, 604, 570, 538, 508, 480, 453,
	428, 404, 381, 360, 339, 320, 302, 285, 269, 254, 240, 226,
	214, 202, 190, 180, 170, 160, 151, 143, 135, 127, 120, 113,
]
const VIBRATO_TABLE: Array = [
	0, 24, 49, 74, 97, 120, 141, 161, 180, 197, 212, 224, 235, 244, 250, 253,
	255, 253, 250, 244, 235, 224, 212, 197, 180, 161, 141, 120, 97, 74, 49, 24,
]

class Chan:
	extends RefCounted
	var smp: int = 0
	var data: PackedByteArray = PackedByteArray()
	var data_len: int = 0
	var loop_start: int = 0
	var loop_end: int = 0
	var looped: bool = false
	var active: bool = false
	var pos: float = 0.0
	var step: float = 0.0
	var period: int = 0
	var note_idx: int = -1
	var target_period: int = 0
	var finetune: int = 0
	var volume: int = 0
	var porta_speed: int = 0
	var vib_speed: int = 0
	var vib_depth: int = 0
	var vib_pos: int = 0
	var trem_speed: int = 0
	var trem_depth: int = 0
	var trem_pos: int = 0
	var offset_mem: int = 0
	var loop_row: int = 0
	var loop_count: int = 0
	var effect: int = 0
	var param: int = 0
	var delay_tick: int = -1
	var delay_period: int = 0
	var pan_l: float = 0.7
	var pan_r: float = 0.3
	var gl: float = 0.0
	var gr: float = 0.0
	var peak: float = 0.0

## Live VU levels (0..1) for a HUD meter. Always 4 entries (6/8 channel modules fold onto 4).
var channel_levels: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var current_mod: ModParser = null
var master_gain: float = 1.0
var loops_done: int = 0

var _period_tables: Array = []
var _note_lookup: Dictionary = {}
var _s8: PackedFloat32Array = PackedFloat32Array()
var _samples: Array = []
var _ch: Array = []
var _nch: int = 4
var _chan_gain: float = 0.5
var _loaded: bool = false
var _paused: bool = false
var _order: int = 0
var _row: int = 0
var _tick: int = 0
var _speed: int = 6
var _bpm: int = 125
var _tick_remaining: float = 0.0
var _pattern_delay: int = 0
var _jump_order: int = -1
var _jump_row: int = -1
var _pat: PackedInt32Array = PackedInt32Array()
var _bl: PackedFloat32Array = PackedFloat32Array()
var _br: PackedFloat32Array = PackedFloat32Array()
var _fade_gain: float = 1.0
var _fade_goal: float = 1.0
var _fade_step: float = 0.0
var _pending_mod: ModParser = null
var _unload_after_fade: bool = false
var _enabled: bool = false
var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _levels_target: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


func _init() -> void:
	_build_tables()
	_bl.resize(MAX_BLOCK)
	_br.resize(MAX_BLOCK)


func _ready() -> void:
	_enabled = not is_audio_output_disabled()
	set_process(_enabled)
	if _enabled:
		ensure_bus(BUS_NAME)
		_player = AudioStreamPlayer.new()
		_player.name = "ModPlayer"
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = MIX_RATE
		gen.buffer_length = BUFFER_LENGTH
		_player.stream = gen
		_player.bus = BUS_NAME
		add_child(_player)
		_player.play()
		# WICHTIG: get_stream_playback() kann direkt nach play() null liefern (der
		# Generator ist im ersten Frame noch nicht initialisiert).-früher hat das den
		# Synth dauerhaft deaktiviert → Symptom: SFX ja, Musik nein. Jetzt: lazy
		# Nachholen in _process, solange der Player läuft.
		_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


## Diagnose-Hook für --qa-audio-probe & QA-Logs.
func get_diagnostics() -> Dictionary:
	var bus_idx := AudioServer.get_bus_index(BUS_NAME)
	return {
		"enabled": _enabled,
		"loaded": _loaded,
		"paused": _paused,
		"playback_ready": _playback != null,
		"player_playing": _player != null and _player.playing,
		"frames_available": _playback.get_frames_available() if _playback != null else -1,
		"bus_exists": bus_idx >= 0,
		"bus_volume_db": AudioServer.get_bus_volume_db(bus_idx) if bus_idx >= 0 else 99.0,
		"order": _order,
		"row": _row,
		"vu_ch0": channel_levels[0] if channel_levels.size() > 0 else 0.0,
		"render_peak": _probe_render_peak(),
	}


func _probe_render_peak() -> float:
	## QA-Sonde (--qa-audio-probe): rendert 2048 Frames & liefert den Peak —
	## beweist, dass tatsächlich Audio entsteht (rückt den Titel minimal weiter).
	if not _loaded or _paused:
		return 0.0
	var frames := render(2048)
	var peak := 0.0
	for v in frames:
		peak = maxf(peak, absf(v.x))
	return snappedf(peak, 0.001)


## True under --headless / Dummy audio driver, where no real output exists.
static func is_audio_output_disabled() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	return AudioServer.get_driver_name() == "Dummy"


## v0.0.1.3-FIX: Master-Limiter als Clipping-Schutznetz — egal wie viele Layer
## sich überlagern (Musik + SFX + Motor + Stings), die Ausgabe bleibt unter
## -1 dBFS. Playtest-Report "übersteuert" kann damit nicht mehr entstehen.
static func ensure_master_limiter() -> void:
	var idx := AudioServer.get_bus_index(&"Master")
	if idx < 0:
		return
	for i in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, i) is AudioEffectLimiter:
			return
	var lim := AudioEffectLimiter.new()
	lim.ceiling_db = -1.0
	lim.threshold_db = -6.0
	AudioServer.add_bus_effect(idx, lim, 0)
	AudioServer.set_bus_effect_enabled(idx, 0, true)


## Creates the named bus (child of Master) with a low-pass filter on first use.
static func ensure_bus(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")
	var lpf := AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = PAULA_LPF_HZ
	AudioServer.add_bus_effect(idx, lpf, 0)
	AudioServer.set_bus_effect_enabled(idx, 0, true)
	# v0.0.1.3-FIX: Zoom-LPF & Reverb wurden entfernt — der Musik-Bus bleibt
	# exakt die bewährte v0.0.1.2-Kette (ein Paula-Lowpass). Die zusätzlichen
	# Effekte wurden im Playtest als undurchsichtig/dröhnend wahrgenommen und
	# brachten kein hörbares Plus. (set_zoom_atmosphere ist deshalb ein No-op.)
	return idx


## v0.0.1.3-FIX: Feature zurückgezogen (Playtest: Musik wurde als dröhnend/
## undurchsichtig wahrgenommen). Der Musik-Bus trägt nur noch den Paula-LPF.
## Funktion bleibt als No-op bestehen, damit Aufrufer (deck_and_flight,
## AudioManager) unverändert bleiben.
func set_zoom_atmosphere(fraction_0_1: float) -> void:
	pass


func set_paula_filter(enabled: bool) -> void:
	if _enabled:
		var idx := ensure_bus(BUS_NAME)
		AudioServer.set_bus_effect_enabled(idx, 0, enabled)
	_filter_flag = enabled


var _filter_flag: bool = true
var _nebula_depth: float = 0.0
var _nebula_lfo_t: float = 0.0


## Sanfter „Unterwasser“-LFO auf dem bestehenden Paula-LPF (Index 0 von ModMusic)
## wenn das Schiff in einen leuchtenden Weltraum-Nebel eintaucht (0 = klar, 1 = tief im Nebel).
func set_nebula_depth(depth_0_1: float) -> void:
	_nebula_depth = clampf(depth_0_1, 0.0, 1.0)
	if not _enabled:
		return
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx < 0 or AudioServer.get_bus_effect_count(idx) < 1:
		return
	if _nebula_depth <= 0.01:
		var lpf := AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter
		if lpf != null:
			lpf.cutoff_hz = PAULA_LPF_HZ
			lpf.resonance = 0.5
		AudioServer.set_bus_effect_enabled(idx, 0, _filter_flag)


func _step_nebula_lfo(delta: float) -> void:
	if _nebula_depth <= 0.01:
		return
	_nebula_lfo_t += delta
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx < 0 or AudioServer.get_bus_effect_count(idx) < 1:
		return
	var lpf := AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter
	if lpf == null:
		return
	AudioServer.set_bus_effect_enabled(idx, 0, true)
	# Organisches 0,26-Hz-Atmen: schließt den Filter tief im Nebel auf 620..1140 Hz (Unterwasser-Gefühl ohne Dröhnen!)
	var lfo := 0.5 + 0.5 * sin(_nebula_lfo_t * TAU * 0.26)
	var submerged_hz := lerpf(620.0, 1140.0, lfo)
	var base_hz := PAULA_LPF_HZ if _filter_flag else 16000.0
	lpf.cutoff_hz = lerpf(base_hz, submerged_hz, _nebula_depth)
	lpf.resonance = lerpf(0.5, 0.58, _nebula_depth)


func is_paula_filter_enabled() -> bool:
	if _enabled:
		var idx := AudioServer.get_bus_index(BUS_NAME)
		if idx >= 0:
			return AudioServer.is_bus_effect_enabled(idx, 0)
	return _filter_flag


func set_music_volume_db(db: float) -> void:
	if _enabled:
		AudioServer.set_bus_volume_db(ensure_bus(BUS_NAME), db)


func is_output_enabled() -> bool:
	return _enabled


func is_playing() -> bool:
	return _loaded and not _paused


func get_state() -> Dictionary:
	return {"order": _order, "row": _row, "speed": _speed, "bpm": _bpm, "loops": loops_done}


# ---------------------------------------------------------------------------
# Transport
# ---------------------------------------------------------------------------

## Loads a parsed module immediately (no fade) and starts playing it.
func load_mod(mod: ModParser, start_order: int = 0) -> bool:
	if mod == null or not mod.ok or mod.patterns.is_empty():
		return false
	current_mod = mod
	_nch = mod.num_channels
	_chan_gain = 0.5 * sqrt(4.0 / float(maxi(_nch, 4)))
	_samples = mod.samples
	_ch = []
	for i in _nch:
		var c := Chan.new()
		var left := (i & 3) == 0 or (i & 3) == 3
		c.pan_l = PAN_NEAR if left else PAN_FAR
		c.pan_r = PAN_FAR if left else PAN_NEAR
		_ch.append(c)
	_order = clampi(start_order, 0, mod.song_length - 1)
	_row = 0
	_tick = 0
	_speed = 6
	_bpm = 125
	_pattern_delay = 0
	_jump_order = -1
	_jump_row = -1
	loops_done = 0
	_tick_remaining = 0.0
	_pat = mod.patterns[mod.orders[_order]]
	_loaded = true
	_paused = false
	mod_started.emit(mod.title)
	return true


func stop() -> void:
	_loaded = false
	current_mod = null
	_pending_mod = null
	_unload_after_fade = false
	_fade_gain = 1.0
	_fade_goal = 1.0
	_fade_step = 0.0
	for i in 4:
		channel_levels[i] = 0.0
		_levels_target[i] = 0.0


func set_paused(p: bool) -> void:
	_paused = p


## Fade out -> switch module -> fade in. Total time is about `fade_s`.
func fade_to_mod(mod: ModParser, fade_s: float = 1.6) -> void:
	if mod == null or not mod.ok:
		return
	if not _loaded or fade_s <= 0.05 or _fade_gain <= 0.001:
		load_mod(mod)
		_fade_gain = 0.0
		_start_fade(1.0, maxf(fade_s * 0.5, 0.2))
		return
	_pending_mod = mod
	_unload_after_fade = false
	_start_fade(0.0, fade_s * 0.5)


func fade_out(fade_s: float = 1.0) -> void:
	_pending_mod = null
	_unload_after_fade = true
	_start_fade(0.0, fade_s)


func _start_fade(goal: float, seconds: float) -> void:
	_fade_goal = goal
	var frames := maxf(seconds * MIX_RATE, 1.0)
	_fade_step = (goal - _fade_gain) / frames
	if absf(_fade_step) < 1e-9:
		_fade_step = 0.0


func _fade_finished() -> void:
	_fade_step = 0.0
	_fade_gain = _fade_goal
	if _fade_goal <= 0.0:
		if _pending_mod != null:
			var m := _pending_mod
			_pending_mod = null
			load_mod(m)
			_start_fade(1.0, 0.8)
		elif _unload_after_fade:
			_unload_after_fade = false
			_loaded = false
			current_mod = null


# ---------------------------------------------------------------------------
# Audio pump
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _enabled:
		return
	_step_nebula_lfo(delta)
	# Lazy playback-Akquise (Generator kann im ersten Frame noch nicht liefern).
	if _playback == null and _player != null:
		if not _player.playing:
			_player.play()
		_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback != null:
		var want := mini(_playback.get_frames_available(), MAX_PUSH_FRAMES)
		if want > 0:
			_playback.push_buffer(render(want))
	var a := 1.0 - exp(-delta * 28.0)
	var r := 1.0 - exp(-delta * 5.5)
	for i in 4:
		var t := _levels_target[i]
		var v := channel_levels[i]
		v = lerpf(v, t, a) if t > v else lerpf(v, t, r)
		channel_levels[i] = clampf(v, 0.0, 1.0)


## Renders `frames` stereo frames of the module (silence when nothing is loaded).
func render(frames: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(frames)
	if frames <= 0:
		return out
	if not _loaded or _paused:
		for i in 4:
			_levels_target[i] = 0.0
		return out
	var done := 0
	while done < frames:
		if _tick_remaining <= 0.0:
			_advance_tick()
			if not _loaded:
				break
			_tick_remaining += float(MIX_RATE) * 2.5 / float(maxi(_bpm, 32))
		var n := mini(frames - done, int(ceil(_tick_remaining)))
		n = clampi(n, 1, MAX_BLOCK)
		_bl.fill(0.0)
		_br.fill(0.0)
		for c in _ch:
			_mix_channel(c, n)
		_combine(out, done, n)
		_tick_remaining -= float(n)
		done += n
	_update_level_targets()
	return out


func _combine(out: PackedVector2Array, offset: int, n: int) -> void:
	var g := _chan_gain * master_gain
	if _fade_step == 0.0:
		var gg := g * _fade_gain
		for i in n:
			out[offset + i] = Vector2(clampf(_bl[i] * gg, -1.0, 1.0), clampf(_br[i] * gg, -1.0, 1.0))
		return
	for i in n:
		_fade_gain += _fade_step
		var done_fading := (_fade_step < 0.0 and _fade_gain <= _fade_goal) or (_fade_step > 0.0 and _fade_gain >= _fade_goal)
		if done_fading:
			_fade_finished()
			g = _chan_gain * master_gain
		var gg := g * _fade_gain
		out[offset + i] = Vector2(clampf(_bl[i] * gg, -1.0, 1.0), clampf(_br[i] * gg, -1.0, 1.0))


func _update_level_targets() -> void:
	for i in 4:
		_levels_target[i] = 0.0
	for i in _ch.size():
		var c: Chan = _ch[i]
		var slot := i & 3
		_levels_target[slot] = maxf(_levels_target[slot], c.peak * _fade_gain)


func _mix_channel(c: Chan, n: int) -> void:
	c.peak = 0.0
	if not c.active:
		return
	var data := c.data
	var pos := c.pos
	var step := c.step
	var loop_start := c.loop_start
	var loop_end := c.loop_end
	var loop_len := float(loop_end - loop_start)
	var looped := c.looped
	var gl := c.gl
	var gr := c.gr
	var tbl := _s8
	if gl <= 0.0001 and gr <= 0.0001:
		pos += step * float(n)
		if looped:
			if pos >= float(loop_end):
				pos = float(loop_start) + fmod(pos - float(loop_start), loop_len)
		elif pos >= float(loop_end):
			c.active = false
		c.pos = pos
		return
	# Sample the waveform at a few points for the VU meter.
	var pk := 0.0
	var probe := pos
	for k in 3:
		var pi := int(probe)
		if pi < loop_end:
			pk = maxf(pk, absf(tbl[data[pi]]))
		probe += step * float(n) * 0.33
	c.peak = pk * (maxf(gl, gr) / 0.7) * 1.4
	var fl := float(loop_end)
	for i in n:
		if pos >= fl:
			if looped:
				pos -= loop_len
				while pos >= fl:
					pos -= loop_len
			else:
				c.active = false
				break
		var idx := int(pos)
		var frac := pos - float(idx)
		var nxt := idx + 1
		if nxt >= loop_end:
			nxt = loop_start if looped else idx
		var s0: float = tbl[data[idx]]
		var s: float = s0 + (tbl[data[nxt]] - s0) * frac
		_bl[i] += s * gl
		_br[i] += s * gr
		pos += step
	c.pos = pos


# ---------------------------------------------------------------------------
# Sequencer
# ---------------------------------------------------------------------------

func _advance_tick() -> void:
	if _tick == 0:
		_row_start()
	else:
		for c in _ch:
			_tick_effects(c)
	for c in _ch:
		_finalize_channel(c)
	_tick += 1
	if _tick >= _speed * (_pattern_delay + 1):
		_tick = 0
		_pattern_delay = 0
		_next_row()


func _next_row() -> void:
	var mod := current_mod
	var wrapped := false
	if _jump_order >= 0 or _jump_row >= 0:
		var new_order := _jump_order if _jump_order >= 0 else _order + 1
		var new_row := _jump_row if _jump_row >= 0 else 0
		if new_order <= _order and _jump_order >= 0:
			wrapped = true
		_order = new_order
		_row = new_row
		_jump_order = -1
		_jump_row = -1
	else:
		_row += 1
		if _row >= ModParser.ROWS_PER_PATTERN:
			_row = 0
			_order += 1
	if _order >= mod.song_length:
		_order = mod.restart_pos if mod.restart_pos < mod.song_length else 0
		wrapped = true
	if _row >= ModParser.ROWS_PER_PATTERN:
		_row = 0
	var pat_index := mod.orders[_order]
	if pat_index >= mod.patterns.size():
		pat_index = 0
	_pat = mod.patterns[pat_index]
	if wrapped:
		loops_done += 1
		for c: Chan in _ch:
			c.loop_row = 0
			c.loop_count = 0
		song_looped.emit(loops_done)


func _row_start() -> void:
	var base := _row * _nch
	for i in _nch:
		var c: Chan = _ch[i]
		var cell := _pat[base + i]
		var smp := (cell >> 24) & 0x1F
		var per := cell & 0xFFF
		var eff := (cell >> 12) & 0xF
		var prm := (cell >> 16) & 0xFF
		c.effect = eff
		c.param = prm
		c.delay_tick = -1
		if smp > 0:
			c.smp = smp
			var sd: Dictionary = _samples[smp]
			c.finetune = int(sd["finetune"])
			c.volume = int(sd["volume"])
		if eff == 9 and prm != 0:
			c.offset_mem = prm
		var is_delay := eff == 0xE and (prm >> 4) == 0xD and (prm & 15) > 0
		if per > 0:
			if is_delay:
				c.delay_tick = prm & 15
				c.delay_period = per
			elif eff == 3 or eff == 5:
				c.note_idx = _note_index(per)
				c.target_period = _period_for(c.note_idx, c.finetune)
			else:
				_trigger(c, per)
		_row_effects(c, eff, prm)


func _row_effects(c: Chan, eff: int, prm: int) -> void:
	var x := prm >> 4
	var y := prm & 15
	match eff:
		0x3:
			if prm != 0:
				c.porta_speed = prm
		0x4:
			if x != 0:
				c.vib_speed = x
			if y != 0:
				c.vib_depth = y
		0x7:
			if x != 0:
				c.trem_speed = x
			if y != 0:
				c.trem_depth = y
		0xB:
			_jump_order = prm
			_jump_row = 0
		0xC:
			c.volume = mini(prm, 64)
		0xD:
			var r := x * 10 + y
			if r > 63:
				r = 0
			if _jump_order < 0:
				_jump_order = _order + 1
			_jump_row = r
		0xF:
			if prm != 0:
				if prm < 32:
					_speed = prm
				else:
					_bpm = prm
		0xE:
			match x:
				0x1:
					c.period = maxi(PERIOD_MIN, c.period - y)
				0x2:
					c.period = mini(PERIOD_MAX, c.period + y)
				0x5:
					c.finetune = y
				0x6:
					if y == 0:
						c.loop_row = _row
					else:
						if c.loop_count == 0:
							c.loop_count = y
						else:
							c.loop_count -= 1
						if c.loop_count > 0:
							_jump_order = _order
							_jump_row = c.loop_row
				0xA:
					c.volume = mini(64, c.volume + y)
				0xB:
					c.volume = maxi(0, c.volume - y)
				0xC:
					if y == 0:
						c.volume = 0
				0xE:
					if _pattern_delay == 0:
						_pattern_delay = y


func _tick_effects(c: Chan) -> void:
	var prm := c.param
	var x := prm >> 4
	var y := prm & 15
	match c.effect:
		0x1:
			c.period = maxi(PERIOD_MIN, c.period - prm)
		0x2:
			c.period = mini(PERIOD_MAX, c.period + prm)
		0x3:
			_tone_porta(c)
		0x4:
			_vibrato_step(c)
		0x5:
			_tone_porta(c)
			_volume_slide(c, prm)
		0x6:
			_vibrato_step(c)
			_volume_slide(c, prm)
		0x7:
			c.trem_pos = (c.trem_pos + c.trem_speed) & 63
		0xA:
			_volume_slide(c, prm)
		0xE:
			match x:
				0x9:
					if y > 0 and _tick % y == 0:
						c.pos = 0.0
						c.active = c.data_len > 0
				0xC:
					if _tick == y:
						c.volume = 0
				0xD:
					pass
	if c.delay_tick >= 0 and _tick == c.delay_tick:
		var p := c.delay_period
		c.delay_tick = -1
		_trigger(c, p)


func _volume_slide(c: Chan, prm: int) -> void:
	var x := prm >> 4
	var y := prm & 15
	if x != 0:
		c.volume = mini(64, c.volume + x)
	else:
		c.volume = maxi(0, c.volume - y)


func _tone_porta(c: Chan) -> void:
	if c.target_period <= 0 or c.period <= 0:
		return
	if c.period > c.target_period:
		c.period = maxi(c.target_period, c.period - c.porta_speed)
	elif c.period < c.target_period:
		c.period = mini(c.target_period, c.period + c.porta_speed)


func _vibrato_step(c: Chan) -> void:
	c.vib_pos = (c.vib_pos + c.vib_speed) & 63


func _trigger(c: Chan, note_period: int) -> void:
	c.note_idx = _note_index(note_period)
	c.period = _period_for(c.note_idx, c.finetune)
	c.target_period = c.period
	var sd: Dictionary = _samples[c.smp] if c.smp > 0 else {}
	if sd.is_empty() or int(sd["length"]) <= 2:
		c.active = false
		return
	c.data = sd["pcm"]
	c.data_len = int(sd["length"])
	c.looped = bool(sd["looped"])
	if c.looped:
		c.loop_start = int(sd["repeat_offset"])
		c.loop_end = c.loop_start + int(sd["repeat_length"])
	else:
		c.loop_start = 0
		c.loop_end = c.data_len
	var offs := 0
	if c.effect == 9:
		offs = c.offset_mem * 256
	c.pos = float(offs)
	c.active = true
	if offs >= c.loop_end:
		if c.looped:
			c.pos = float(c.loop_start)
		else:
			c.active = false
	c.vib_pos = 0
	c.trem_pos = 0


func _finalize_channel(c: Chan) -> void:
	var per := float(c.period)
	var vol := c.volume
	var prm := c.param
	if c.period > 0:
		match c.effect:
			0x0:
				if prm != 0 and c.note_idx >= 0:
					var semis := 0
					match _tick % 3:
						1:
							semis = prm >> 4
						2:
							semis = prm & 15
					per = float(_period_for(c.note_idx + semis, c.finetune))
			0x4, 0x6:
				var delta := _wave(c.vib_pos, c.vib_depth, 7)
				per += float(delta)
	if c.effect == 0x7:
		vol = clampi(vol + _wave(c.trem_pos, c.trem_depth, 6), 0, 64)
	if per < 50.0:
		per = 50.0
	c.step = PAULA_CLOCK / (per * float(MIX_RATE))
	var lv := float(clampi(vol, 0, 64)) / 64.0
	c.gl = lv * c.pan_l
	c.gr = lv * c.pan_r


func _wave(wave_pos: int, depth: int, shift: int) -> int:
	var v: int = VIBRATO_TABLE[wave_pos & 31]
	var d := (v * depth) >> shift
	return -d if (wave_pos & 32) != 0 else d


# ---------------------------------------------------------------------------
# Tables
# ---------------------------------------------------------------------------

func _build_tables() -> void:
	_s8.resize(256)
	for b in 256:
		_s8[b] = float(b - 256 if b > 127 else b) / 128.0
	_period_tables = []
	for ft in 16:
		var signed_ft := ft - 16 if ft > 7 else ft
		var row := PackedInt32Array()
		row.resize(36)
		for n in 36:
			row[n] = int(round(float(BASE_PERIODS[n]) * pow(2.0, -float(signed_ft) / 96.0)))
		_period_tables.append(row)
	_note_lookup.clear()
	for n in 36:
		_note_lookup[int(BASE_PERIODS[n])] = n


func _note_index(period: int) -> int:
	if _note_lookup.has(period):
		return int(_note_lookup[period])
	var best := 0
	var best_d := 100000
	for n in 36:
		var d := absi(int(BASE_PERIODS[n]) - period)
		if d < best_d:
			best_d = d
			best = n
	return best


func _period_for(note_idx: int, finetune: int) -> int:
	var row: PackedInt32Array = _period_tables[finetune & 15]
	return row[clampi(note_idx, 0, 35)]
