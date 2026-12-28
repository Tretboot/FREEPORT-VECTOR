extends SceneTree
## v0.0.1.3 audio diagnostic: measures every audio stage offline.
## Run: godot --headless --path godot_project --script tmp_audio_diag.gd
func _initialize() -> void:
	var project_paths := ["res://assets/audio/mod"]
	# 1) Harvest + per-stream level analysis (signed vs unsigned interpretation).
	var sfx: ModSampleSfx = load("res://scripts/audio/ModSampleSfx.gd").new()
	root.add_child(sfx)
	var paths: Array = []
	for f in ["freeport_fm_alert_03.mod", "freeport_fm_dock_04.mod", "freeport_fm_sector_01.mod", "freeport_fm_menu_01.mod"]:
		paths.append(("res://assets/audio/mod/" + f))
	sfx.harvest_from_paths(paths)
	var rep: Dictionary = sfx.get_harvest_report()
	print("HARVEST_SFX: ", JSON.stringify(rep))
	var irep: Dictionary = sfx.get_instrument_report()
	print("HARVEST_INST: ", JSON.stringify(irep))
	# streams via get_stream for a few slots
	for slot in ["engine_hum", "ui_click", "radio_static", "explosion", "weapon_laser"]:
		var w: AudioStreamWAV = sfx.get_stream(slot)
		if w != null:
			print("STREAM %s fmt=%d rate=%d bytes=%d mean=%.3f" % [slot, w.format, w.mix_rate, w.data.size(), _mean_16(w.data)])
	# 2) Music render peak / clips (4 s of the menu track).
	var synth: ModSynthEngine = load("res://scripts/audio/ModSynthEngine.gd").new()
	root.add_child(synth)
	var m: ModParser = ModParser.load_file("res://assets/audio/mod/freeport_fm_menu_01.mod", true)
	if m.ok:
		synth.load_mod(m)
		var frames: PackedVector2Array = synth.render(22050 * 4)
		var peak := 0.0
		var rms := 0.0
		var clips := 0
		for v in frames:
			var a := absf(v.x)
			peak = maxf(peak, a)
			rms += v.x * v.x
			if a >= 0.98:
				clips += 1
		print("MUSIC_RENDER peak=%.3f rms=%.3f clips=%d frames=%d" % [peak, sqrt(rms / float(frames.size())), clips, frames.size()])
	# 3) Engine mix simulation (L+R+sub summed, current dB formula).
	var mix := _engine_mix_peak(1.0, 1.0, 0.0)
	var mix_in := _engine_mix_peak(1.0, 1.0, 1.0)
	print("ENGINE_MIX flight_peak=%.3f interior_peak=%.3f" % [mix, mix_in])
	# 4) Limiter props (for master safety net).
	var lim := AudioEffectLimiter.new()
	var lp: Array = []
	for p in lim.get_property_list():
		var nm := String((p as Dictionary)["name"])
		if nm.contains("db") or nm.contains("clip") or nm.contains("weight"):
			lp.append(nm)
	print("LIMITER_PROPS: ", lp)
	quit(0)


func _mean_16(data: PackedByteArray) -> float:
	if data.size() < 2:
		return 0.0
	var s := 0.0
	var n := data.size() / 2
	for i in n:
		var q := int(data[i * 2]) | (int(data[i * 2 + 1]) << 8)
		if q > 32767:
			q -= 65536
		s += float(q) / 32768.0
	return s / float(n)


func _mean_signed(data: PackedByteArray) -> float:
	if data.is_empty():
		return 0.0
	var s := 0.0
	for i in data.size():
		var b := int(data[i])
		s += float(b - 256 if b > 127 else b) / 128.0
	return s / float(data.size())


func _mean_unsigned(data: PackedByteArray) -> float:
	if data.is_empty():
		return 0.0
	var s := 0.0
	for i in data.size():
		s += float(int(data[i])) / 128.0 - 1.0
	return s / float(data.size())


func _engine_mix_peak(thrust: float, sustain: float, inside: float) -> float:
	# Rechnet die aktuelle dB-Formel aus _update_engine_audio nach & summiert.
	var pitch := lerpf(0.60, 1.0, thrust) * lerpf(1.0, 1.25, sustain)
	var spread := 0.6
	var det := 0.003 + 0.009 * spread
	var base_pan := 0.0
	var strafe := 0.0
	var pan_pos := clampf(base_pan + strafe, -1.0, 1.0)
	var theta := (pan_pos + 1.0) * 0.25 * PI
	var gain_l := sqrt(2.0) * cos(theta)
	var gain_r := sqrt(2.0) * sin(theta)
	var vol := lerpf(-26.0, -6.0, thrust) + lerpf(0.0, -6.0, sustain * thrust)
	var inside_cut := lerpf(0.0, -24.0, inside)
	var lvol := vol - 4.5 + inside_cut + linear_to_db(maxf(gain_l, 0.001))
	var rvol := vol - 4.5 + inside_cut + linear_to_db(maxf(gain_r, 0.001))
	var subvol := lerpf(-40.0, -18.0, thrust) + inside_cut
	var pl := pow(10.0, lvol / 20.0)
	var pr := pow(10.0, rvol / 20.0)
	var ps := pow(10.0, subvol / 20.0)
	# Worst case: alle Layer mit peak=1.0 synchron (korreliert) summiert + master 0.8.
	return (pl + pr + ps) * 0.8