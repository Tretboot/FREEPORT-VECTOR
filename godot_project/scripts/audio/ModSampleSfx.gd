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
const DEFAULT_RATE: int = 16574
const POOL_SIZE: int = 12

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
]

var _enabled: bool = false
var _streams: Dictionary = {} # sfx_id -> AudioStreamWAV
var _harvest_report: Dictionary = {} # sfx_id -> Dictionary(source, mod_file, sample_name, score)
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _engine_player: AudioStreamPlayer = null
var _rcs_cooldown: float = 0.0
var _engine_thrust: float = 0.0
var _rcs_active: bool = false


func _ready() -> void:
	_enabled = not ModSynthEngine.is_audio_output_disabled()
	_build_procedural_defaults()
	if _enabled:
		_ensure_sfx_bus()
		for i in POOL_SIZE:
			var p := AudioStreamPlayer.new()
			p.name = "SfxVoice_%d" % i
			p.bus = SFX_BUS_NAME
			add_child(p)
			_pool.append(p)
		_engine_player = AudioStreamPlayer.new()
		_engine_player.name = "EngineHumLoop"
		_engine_player.bus = SFX_BUS_NAME
		_engine_player.volume_db = -40.0
		add_child(_engine_player)
		_sync_engine_stream()


func _process(delta: float) -> void:
	if not _enabled:
		return
	if _rcs_cooldown > 0.0:
		_rcs_cooldown = maxf(0.0, _rcs_cooldown - delta)
	if _rcs_active and _rcs_cooldown <= 0.0:
		play_sfx("rcs_puff", randf_range(0.92, 1.12), -8.0)
		_rcs_cooldown = 0.14


func _ensure_sfx_bus() -> int:
	var idx := AudioServer.get_bus_index(SFX_BUS_NAME)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, SFX_BUS_NAME)
	AudioServer.set_bus_send(idx, &"Master")
	return idx


func set_sfx_volume_db(db: float) -> void:
	if _enabled:
		AudioServer.set_bus_volume_db(_ensure_sfx_bus(), db)


func get_harvest_report() -> Dictionary:
	return _harvest_report.duplicate(true)


func get_stream(sfx_id: String) -> AudioStreamWAV:
	return _streams.get(sfx_id, null) as AudioStreamWAV


func play_sfx(sfx_id: String, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if not _enabled or _pool.is_empty():
		return
	var stream: AudioStreamWAV = _streams.get(sfx_id, null) as AudioStreamWAV
	if stream == null:
		return
	var player := _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.25, 3.0)
	player.volume_db = clampf(vol_db, -48.0, 6.0)
	player.play()


func set_engine_thrust(thrust_0_1: float, rcs_active: bool) -> void:
	_engine_thrust = clampf(thrust_0_1, 0.0, 1.0)
	_rcs_active = rcs_active
	if not _enabled or _engine_player == null:
		return
	if _engine_player.stream == null:
		_sync_engine_stream()
	if _engine_thrust <= 0.01:
		if _engine_player.playing:
			_engine_player.volume_db = -42.0
			_engine_player.stop()
		return
	_engine_player.pitch_scale = lerpf(0.78, 1.65, _engine_thrust)
	_engine_player.volume_db = lerpf(-24.0, -7.0, _engine_thrust)
	if not _engine_player.playing:
		_engine_player.play()


func _sync_engine_stream() -> void:
	if _engine_player != null and _streams.has("engine_hum"):
		_engine_player.stream = _streams["engine_hum"]


# ---------------------------------------------------------------------------
# MOD Sample Harvesting
# ---------------------------------------------------------------------------

func harvest_from_paths(paths: Array) -> Dictionary:
	_build_procedural_defaults()
	var best_scores: Dictionary = {}
	for slot in SFX_SLOTS:
		best_scores[slot] = 0.0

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

	_sync_engine_stream()
	return get_harvest_report()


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

	match slot:
		"engine_hum":
			if looped and length >= 512 and length <= 16384 and zcr < 0.16:
				score += 2.0
			if _has_any(name_low, ["bass", "synth", "saw", "drone", "pad", "hum", "sub"]):
				score += 2.2
		"rcs_puff":
			if zcr > 0.28 and length >= 400 and length <= 6500:
				score += 1.9
			if _has_any(name_low, ["hat", "hihat", "shake", "hiss", "noise", "snare", "cym"]):
				score += 2.0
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
		"ui_click":
			if length >= 128 and length <= 2400 and attack > 0.75:
				score += 1.7
			if _has_any(name_low, ["tick", "click", "hat", "rim", "clave", "wood", "perc", "snare"]):
				score += 2.2
		"radio_static":
			if zcr > 0.30 and length >= 512 and length <= 8000:
				score += 2.0
			if _has_any(name_low, ["noise", "static", "hat", "shake", "cym", "snare"]):
				score += 2.0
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

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = loop_mode
	wav.loop_begin = loop_begin
	wav.loop_end = loop_end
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

	var n := maxi(64, int(round(float(rate) * dur)))
	var pcm := PackedByteArray()
	pcm.resize(n)
	var seed_val: int = (slot.hash() & 0x7FFFFFFF) | 1
	for i in n:
		var t := float(i) / float(rate)
		var u := float(i) / float(n)
		seed_val = (seed_val * 1664525 + 1013904223) & 0x7FFFFFFF
		var noise := (float(seed_val & 0xFFFF) / 32768.0) - 1.0
		var v := 0.0
		match slot:
			"engine_hum":
				# Seamless periodic low drone (integer cycles over 0.25 s)
				v = 0.48 * sin(TAU * 64.0 * t) + 0.28 * sin(TAU * 128.0 * t) + 0.14 * sin(TAU * 192.0 * t)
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
		var q := clampi(int(round(v * 127.0)), -128, 127)
		pcm[i] = q & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	wav.loop_mode = loop_mode
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
