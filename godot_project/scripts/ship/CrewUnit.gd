class_name CrewUnit
extends Node2D
## Unified deck agent for Captain, Wusel Bots, Procedural Passengers (with M2 Chaos
## State Machine: SEATED / WANDERING / TAMPERING / PANICKING / HOSTILE / DETAINED),
## and the frantic Rost-Marder space critter!
## Renders using real transparent Nano Banana Top-Down Wusel Sprites (locked Style E).

enum Kind { CAPTAIN, CREW, BOT, PASSENGER, CRITTER }
enum PassengerState { SEATED, WANDERING, TAMPERING, PANICKING, HOSTILE, DETAINED }

var unit_id: String = ""
var display_name: String = ""
var kind: Kind = Kind.BOT
var visual_profile: Dictionary = {}
var accent_color: Color = Color("#22E3FF")

# Bot engineering fields
var chassis_id: String = "industrial"
var program_slots: int = 2
var programs: Array = []
var home_tile: Vector2i = Vector2i(6, 7)

# Passenger M2 Chaos fields
var passenger_state: PassengerState = PassengerState.SEATED
var passenger_archetype: Dictionary = {}
var is_wanted_vip: bool = false
var is_undercover_pirate: bool = false
var id_checked: bool = false
var bounty_credits: int = 0

# Runtime state
var grid_data: ShipGridData
var job_board: JobBoard
var current_tile: Vector2i = Vector2i(6, 7)
var hp: float = 100.0
var max_hp: float = 100.0
var energy: float = 100.0
var move_speed: float = 120.0
var is_disabled: bool = false
var selected: bool = false
var hovered: bool = false
var squad_group: int = 0
var stance: String = "AUTO"
var assigned_station: String = "NONE"  # FTL-Style Station: "NONE" | "HELM" | "REACTOR" | "SENSORS" | "AIRLOCK"
var overdrive_timer: float = 0.0
var stumble_timer: float = 0.0
var _autonomy_timer: float = 8.0

# Active navigation / job / chaos timers
var _path_world: Array[Vector2] = []
var _active_job: Dictionary = {}
var _work_timer: float = 0.0
var _work_duration: float = 0.0
var _bubble_text: String = ""
var _bubble_timer: float = 0.0
var _spark_timer: float = 0.0
var _idle_poll_timer: float = 0.0
var _chaos_timer: float = 0.0
var _bob_phase: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_chaos_timer = _rng.randf_range(5.0, 12.0)


func setup_captain(p_grid: ShipGridData, p_board: JobBoard, prof: Dictionary, start_tile: Vector2i) -> void:
	unit_id = "captain"
	display_name = "Capt. " + str(prof.get("name", "Nova"))
	kind = Kind.CAPTAIN
	visual_profile = prof.duplicate(true)
	accent_color = Color(str(prof.get("hair_color_hex", "#38C6FF")))
	grid_data = p_grid
	job_board = p_board
	current_tile = start_tile
	home_tile = start_tile
	position = grid_data.tile_to_local_center(start_tile)
	var phys := int(prof.get("skills", {}).get("physique", 2))
	max_hp = 100.0 + float(phys) * 10.0
	hp = max_hp
	move_speed = 138.0
	squad_group = 1
	queue_redraw()


func setup_crew_member(p_grid: ShipGridData, p_board: JobBoard, crew_def: Dictionary, start_tile: Vector2i) -> void:
	unit_id = str(crew_def.get("id", "crew_%d" % _rng.randi()))
	display_name = str(crew_def.get("name", "Crew"))
	kind = Kind.CREW
	var prof: Dictionary = crew_def.get("profile", {})
	visual_profile = prof.duplicate(true)
	programs = crew_def.get("programs", ["REPAIR"]).duplicate()
	program_slots = maxi(2, programs.size())
	accent_color = Color(str(prof.get("outfit_trim_hex", "#3CE89E")))
	grid_data = p_grid
	job_board = p_board
	current_tile = start_tile
	home_tile = start_tile
	position = grid_data.tile_to_local_center(start_tile)
	var sp_id := str(prof.get("species_id", "human"))
	var bt_id := str(prof.get("body_type_id", ""))
	max_hp = 175.0 if (sp_id == "goliath_bulwark" or bt_id == "giant_loader") else (90.0 if (sp_id == "vrix_tinkerer" or bt_id == "tiny_tinkerer") else 115.0)
	hp = max_hp
	move_speed = 152.0 if (sp_id == "vrix_tinkerer" or bt_id == "tiny_tinkerer") else (112.0 if (sp_id == "goliath_bulwark" or bt_id == "giant_loader") else 130.0)
	squad_group = int(crew_def.get("squad_group", 1))
	assigned_station = str(crew_def.get("preferred_station", "HELM" if "PILOT" in programs else ("REACTOR" if "REPAIR" in programs else "NONE")))
	queue_redraw()


func setup_bot(p_grid: ShipGridData, p_board: JobBoard, bot_def: Dictionary) -> void:
	unit_id = str(bot_def.get("id", "bot"))
	display_name = str(bot_def.get("name", "Bot"))
	kind = Kind.BOT
	grid_data = p_grid
	job_board = p_board
	chassis_id = str(bot_def.get("chassis", "industrial"))
	programs = bot_def.get("programs", []).duplicate()
	accent_color = Color(str(bot_def.get("accent_color", "#22E3FF")))
	squad_group = int(bot_def.get("squad_group", 2))

	var ch_def := _find_chassis(chassis_id)
	program_slots = int(ch_def.get("program_slots", 2))
	move_speed = float(ch_def.get("speed", 115.0))
	max_hp = float(ch_def.get("max_hp", 90.0))
	hp = max_hp

	var ht: Array = bot_def.get("home_tile", [6, 7])
	home_tile = Vector2i(int(ht[0]), int(ht[1]))
	current_tile = home_tile
	position = grid_data.tile_to_local_center(current_tile)

	if str(bot_def.get("visual_style", "")) == "synth_shell":
		visual_profile = {
			"wusel_key": "unit09",
			"body_type_id": "synth_shell",
			"hairstyle_id": "sleek_bob",
			"hair_color_hex": str(bot_def.get("hair_color", "#E6F0FA")),
			"skin_hex": "#E6EEF6",
			"outfit_primary_hex": "#E4ECF5",
			"outfit_trim_hex": "#22E3FF",
			"morphology_id": "arms_2",
			"face_id": "calm_focused",
		}
	else:
		visual_profile = {
			"wusel_key": _pick_bot_wusel_key(),
			"body_type_id": "industrial_bot",
			"outfit_trim_hex": "#" + accent_color.to_html(false),
		}
	queue_redraw()


func _pick_bot_wusel_key() -> String:
	if "PILOT" in programs:
		return "bot_pilot"
	if "LOGISTICS" in programs:
		return "bot_haul"
	if "REPAIR" in programs:
		return "bot_repair"
	return "bot_service"


func setup_npc_passenger(
	p_grid: ShipGridData,
	p_board: JobBoard,
	uid: String,
	prof: Dictionary,
	seat_tile: Vector2i,
	archetype: Dictionary = {}
) -> void:
	unit_id = uid
	display_name = str(prof.get("name", "Gast"))
	kind = Kind.PASSENGER
	visual_profile = prof.duplicate(true)
	visual_profile["role"] = "passenger"
	visual_profile["wusel_key"] = "passenger_neutral"
	accent_color = Color(str(prof.get("hair_color_hex", "#FF3E8A")))
	grid_data = p_grid
	job_board = p_board
	home_tile = seat_tile
	current_tile = seat_tile
	position = grid_data.tile_to_local_center(seat_tile)
	move_speed = 88.0
	max_hp = 80.0
	hp = max_hp

	passenger_archetype = archetype.duplicate(true)
	var tr := str(archetype.get("trait", "calm"))
	is_wanted_vip = (tr == "vip_wanted")
	is_undercover_pirate = (tr == "undercover_pirate")
	bounty_credits = int(archetype.get("bounty_credits", 1200 if is_undercover_pirate else 0))
	if is_wanted_vip:
		display_name += " [VIP]"
		visual_profile["wusel_key"] = "rogue"
	passenger_state = PassengerState.SEATED
	queue_redraw()


func setup_critter(p_grid: ShipGridData, p_board: JobBoard, start_tile: Vector2i) -> void:
	unit_id = "rost_marder"
	display_name = "Rost-Marder"
	kind = Kind.CRITTER
	visual_profile = {"wusel_key": "rost_marder"}
	accent_color = Color("#F2B134")
	grid_data = p_grid
	job_board = p_board
	home_tile = start_tile
	current_tile = start_tile
	position = grid_data.tile_to_local_center(start_tile)
	move_speed = 165.0
	max_hp = 40.0
	hp = 40.0
	show_bubble("*QUIEK!* FREIHEIT!!", 3.2)
	queue_redraw()


func _find_chassis(cid: String) -> Dictionary:
	for c in DataRegistry.get_list("bots", "chassis_tiers"):
		if str(c.get("id", "")) == cid:
			return c
	return {}


func is_idle_for_job() -> bool:
	return (kind == Kind.BOT or kind == Kind.CREW) and not is_disabled and stumble_timer <= 0.0 and _active_job.is_empty() and _path_world.is_empty() and stance == "AUTO"


func get_passenger_state_name() -> String:
	match passenger_state:
		PassengerState.SEATED: return "SITZT"
		PassengerState.WANDERING: return "WANDERT!"
		PassengerState.TAMPERING: return "DRÜCKT KNÖPFE!"
		PassengerState.PANICKING: return "PANIK!"
		PassengerState.HOSTILE: return "PIRAT (FEINDLICH)!"
		PassengerState.DETAINED: return "FESTGESETZT"
	return ""


func get_status_label() -> String:
	if is_disabled:
		return "DEFEKT!"
	if stumble_timer > 0.0:
		return "GESTOLPERT!"
	if kind == Kind.PASSENGER:
		return get_passenger_state_name()
	if not _active_job.is_empty():
		var jt := str(_active_job.get("job_type", "WORK"))
		return "MISHAP!" if bool(_active_job.get("is_mishap", false)) else jt
	if not _path_world.is_empty():
		return "UNTERWEGS"
	if assigned_station != "NONE":
		return "POSTEN: %s" % get_station_label(assigned_station)
	if (kind == Kind.BOT or kind == Kind.CREW) and "PILOT" in programs and current_tile == grid_data.find_tile_of_type("COCKPIT_HELM"):
		return "AM STEUER"
	return "BEREIT"


static func get_station_label(st_id: String) -> String:
	match st_id:
		"HELM": return "BRÜCKE"
		"REACTOR": return "REAKTOR"
		"SENSORS": return "SENSOR"
		"AIRLOCK": return "SCHLEUSE"
	return "FREI"


func assign_station(st_id: String) -> void:
	if st_id not in ["NONE", "HELM", "REACTOR", "SENSORS", "AIRLOCK"]:
		st_id = "NONE"
	assigned_station = st_id
	EventBus.crew_station_assigned.emit(unit_id, assigned_station)
	if assigned_station == "NONE":
		show_bubble("Freie Decks-Runde!", 2.2)
		queue_redraw()
		return
	var target := _find_station_tile(assigned_station)
	if target != Vector2i(-1, -1):
		command_move_to(target, false)
		show_bubble("Besetze %s!" % get_station_label(assigned_station), 2.4)
	queue_redraw()


func cycle_assigned_station() -> String:
	var order := ["NONE", "HELM", "REACTOR", "SENSORS", "AIRLOCK"]
	var idx := order.find(assigned_station)
	var nxt: String = order[(idx + 1) % order.size()]
	assign_station(nxt)
	return nxt


func _find_station_tile(st_id: String) -> Vector2i:
	if grid_data == null:
		return Vector2i(-1, -1)
	match st_id:
		"HELM":
			return grid_data.find_tile_of_type("COCKPIT_HELM")
		"REACTOR":
			var r := grid_data.find_tile_of_type("REACTOR")
			if r != Vector2i(-1, -1):
				for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					if grid_data.is_walkable(r + d):
						return r + d
			return grid_data.find_tile_of_type("ENGINE_FLOOR")
		"SENSORS":
			return grid_data.find_tile_of_type("CONSOLE")
		"AIRLOCK":
			return grid_data.find_tile_of_type("AIRLOCK")
	return Vector2i(-1, -1)


func is_manning_assigned_station() -> bool:
	if is_disabled or assigned_station == "NONE" or not _path_world.is_empty():
		return false
	var st_tile := _find_station_tile(assigned_station)
	if st_tile == Vector2i(-1, -1):
		return false
	return absi(current_tile.x - st_tile.x) + absi(current_tile.y - st_tile.y) <= 1


func apply_dampener_stumble(duration_s: float = 3.5) -> void:
	# Autonomous Robots / Magnet-Feet Captains resist inertial dampener jolts!
	if kind == Kind.CAPTAIN:
		var traits: Array = GameState.get_species().get("traits", [])
		if "MAGNET_FEET" in traits:
			show_bubble("Magnetfüße aktiv — kein Stolpern!", 2.4)
			return
		var phys := int(GameState.captain.get("skills", {}).get("physique", 2))
		duration_s = maxf(1.0, duration_s - float(phys) * 0.25)
	elif kind == Kind.BOT:
		show_bubble("Gyro-Stabilisator aktiv!", 1.8)
		return
	elif kind == Kind.PASSENGER and passenger_state == PassengerState.SEATED:
		show_bubble("Uff! Gut dass ich angeschnallt bin!", 2.2)
		return

	stumble_timer = maxf(stumble_timer, duration_s)
	_path_world.clear()
	show_bubble("WHOA!! *STOLPERT*", duration_s)
	queue_redraw()


func escort_passenger_to_seat(by_label: String = "Captain") -> void:
	if kind != Kind.PASSENGER:
		return
	if passenger_state == PassengerState.HOSTILE or passenger_state == PassengerState.DETAINED:
		return
	passenger_state = PassengerState.SEATED
	command_move_to(home_tile, true)
	show_bubble("Schon gut, %s — geh ja zurück!" % by_label, 2.8)
	EventBus.passenger_event.emit(unit_id, "SEATED", "%s wurde von %s zurück zum Platz eskortiert." % [display_name, by_label])
	queue_redraw()


func trigger_pirate_reveal() -> void:
	if kind != Kind.PASSENGER or passenger_state == PassengerState.DETAINED:
		return
	is_undercover_pirate = true
	passenger_state = PassengerState.HOSTILE
	visual_profile["wusel_key"] = "pirate"
	show_bubble("HÄNDE HOCH! DAS SCHIFF GEHÖRT MIR!", 4.5)
	var helm := grid_data.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		command_move_to(helm, true)
	job_board.post_job("SUBDUE_HOSTILE", current_tile, 26.0, {"hostile_unit_id": unit_id})
	EventBus.passenger_event.emit(unit_id, "HOSTILE", "ALARM! Undercover-Pirat %s versucht das Cockpit zu kapern!" % display_name)
	EventBus.log_message.emit("ALARM", "Undercover-Pirat %s enttarnt! Sicherheits-Bots rücken aus!" % display_name)
	queue_redraw()


func detain_pirate() -> void:
	if kind != Kind.PASSENGER:
		return
	passenger_state = PassengerState.DETAINED
	_path_world.clear()
	show_bubble("Verdammt... festgesetzt!", 4.0)
	if bounty_credits > 0:
		GameState.credits += bounty_credits
		EventBus.log_message.emit("KOPFGELD", "Pirat %s festgesetzt! +%d Cr Kopfgeld verbucht." % [display_name, bounty_credits])
		bounty_credits = 0
	EventBus.passenger_event.emit(unit_id, "DETAINED", "%s wurde überwältigt und festgesetzt." % display_name)
	queue_redraw()


func trigger_overdrive(duration_s: float = 12.0) -> void:
	overdrive_timer = maxf(overdrive_timer, duration_s)
	energy = maxf(10.0, energy - 25.0)
	show_bubble("OVERDRIVE +45%!", 2.2)


func disable_bot(reason: String = "Kurzschluss!") -> void:
	if kind != Kind.BOT or is_disabled:
		return
	is_disabled = true
	hp = 0.0
	_path_world.clear()
	if not _active_job.is_empty():
		job_board.release_job(str(_active_job["id"]))
		_active_job = {}
	show_bubble("SYSTEMAUSFALL! " + reason, 4.0)
	job_board.post_job("REPAIR_BOT", current_tile, 16.0, {"broken_bot_id": unit_id})
	queue_redraw()


func repair_this_bot() -> void:
	is_disabled = false
	hp = max_hp
	show_bubble("System online! Danke!", 2.5)
	queue_redraw()


func show_bubble(text: String, duration_s: float = 3.5) -> void:
	_bubble_text = text
	_bubble_timer = duration_s
	queue_redraw()


func command_move_to(target_tile: Vector2i, cancel_job: bool = true) -> bool:
	if is_disabled or stumble_timer > 0.0:
		return false
	if cancel_job and not _active_job.is_empty():
		job_board.release_job(str(_active_job["id"]))
		_active_job = {}
	var tile_path := grid_data.find_path_tiles(current_tile, target_tile)
	if tile_path.is_empty():
		return false
	_path_world.clear()
	for i in range(1, tile_path.size()):
		_path_world.append(grid_data.tile_to_local_center(tile_path[i]))
	return true


func assign_job(job: Dictionary) -> void:
	if job.is_empty() or is_disabled:
		return
	_active_job = job
	var target: Vector2i = job["target_tile"]
	if not command_move_to(target, false):
		if absi(target.x - current_tile.x) + absi(target.y - current_tile.y) > 1:
			job_board.release_job(str(job["id"]))
			_active_job = {}
			return
	_work_duration = 2.6 if bool(job.get("is_mishap", false)) else 1.4
	_work_timer = 0.0
	if bool(job.get("is_mishap", false)):
		var m := job_board.find_mishap_entry(programs, str(job["job_type"]))
		show_bubble(str(m.get("bubble", "Improvisiere!")), 4.0)
		EventBus.bot_mishap_triggered.emit(unit_id, str(m.get("bubble", "")), current_tile)


func cycle_program_slot(slot_idx: int) -> void:
	if kind != Kind.BOT or slot_idx >= program_slots:
		return
	var all_progs: Array = []
	for p in DataRegistry.get_list("bots", "programs"):
		all_progs.append(str(p["id"]))
	if all_progs.is_empty():
		return
	while programs.size() <= slot_idx:
		programs.append(all_progs[0])
	var cur := str(programs[slot_idx])
	var pos := all_progs.find(cur)
	programs[slot_idx] = all_progs[(pos + 1) % all_progs.size()]
	if str(visual_profile.get("body_type_id", "")) == "industrial_bot":
		visual_profile["wusel_key"] = _pick_bot_wusel_key()
	show_bubble("Slot %d -> %s" % [slot_idx + 1, str(programs[slot_idx])], 2.0)
	queue_redraw()


func _process(delta: float) -> void:
	if GameState.game_paused:
		return

	var need_redraw := false
	if stumble_timer > 0.0:
		stumble_timer = maxf(0.0, stumble_timer - delta)
		need_redraw = true
	if overdrive_timer > 0.0:
		overdrive_timer = maxf(0.0, overdrive_timer - delta)
		need_redraw = true
	else:
		energy = minf(100.0, energy + delta * 3.5)

	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer <= 0.0:
			_bubble_text = ""
		need_redraw = true

	if is_disabled:
		_spark_timer += delta
		if _spark_timer > 0.25:
			_spark_timer = 0.0
			need_redraw = true
		return

	if stumble_timer > 0.0:
		if need_redraw:
			queue_redraw()
		return

	# Path movement
	if not _path_world.is_empty():
		var spd := move_speed * (1.45 if overdrive_timer > 0.0 else 1.0)
		var next_pt: Vector2 = _path_world[0]
		position = position.move_toward(next_pt, spd * delta)
		_bob_phase += delta * 14.0
		current_tile = grid_data.local_to_tile(position)
		if position.distance_to(next_pt) < 2.0:
			position = next_pt
			_path_world.remove_at(0)
			current_tile = grid_data.local_to_tile(position)
		need_redraw = true
	elif kind == Kind.CRITTER:
		# Rost-Marder darts frantically across cargo & corridors!
		_chaos_timer -= delta
		if _chaos_timer <= 0.0:
			_chaos_timer = _rng.randf_range(0.4, 1.1)
			var floors := grid_data.find_all_tiles_of_type("FLOOR")
			if not floors.is_empty():
				command_move_to(floors[_rng.randi_range(0, floors.size() - 1)], true)
	elif kind == Kind.PASSENGER:
		_step_passenger_chaos(delta)
	elif not _active_job.is_empty():
		var eng_bonus := 1.0 + float(GameState.captain.get("skills", {}).get("engineering", 2)) * 0.08
		var speed_mult := eng_bonus * (1.45 if overdrive_timer > 0.0 else 1.0)
		_work_timer += delta * speed_mult
		need_redraw = true
		if _work_timer >= _work_duration:
			_finish_active_job()
	elif (kind == Kind.BOT or kind == Kind.CREW) and stance == "AUTO":
		_idle_poll_timer += delta
		if _idle_poll_timer >= 0.7:
			_idle_poll_timer = 0.0
			var claimed := job_board.claim_best_job_for_bot(unit_id, current_tile, programs, kind == Kind.BOT)
			if not claimed.is_empty():
				assign_job(claimed)
			elif assigned_station != "NONE":
				var st_tile := _find_station_tile(assigned_station)
				if st_tile != Vector2i(-1, -1) and absi(current_tile.x - st_tile.x) + absi(current_tile.y - st_tile.y) > 1:
					command_move_to(st_tile, false)
			elif "PILOT" in programs:
				var helm := grid_data.find_tile_of_type("COCKPIT_HELM")
				if helm != Vector2i(-1, -1) and current_tile != helm:
					command_move_to(helm, false)
		# Autonomous lively crew tasks, banter & charming controlled chaos!
		if kind == Kind.CREW:
			_autonomy_timer -= delta
			if _autonomy_timer <= 0.0:
				_autonomy_timer = _rng.randf_range(12.0, 22.0)
				_run_autonomous_crew_life()

	if need_redraw:
		queue_redraw()


func _run_autonomous_crew_life() -> void:
	if not _path_world.is_empty() or not _active_job.is_empty():
		return
	var sp_id := str(visual_profile.get("species_id", "human"))
	var bt_id := str(visual_profile.get("body_type_id", ""))
	# If manned at a station, emit lively station chatter OR species quirk!
	if assigned_station != "NONE" and is_manning_assigned_station():
		if (sp_id == "vrix_tinkerer" or bt_id == "tiny_tinkerer") and _rng.randf() < 0.45:
			show_bubble("Hehe! Eine Schraube war übrig — +15% Schub!", 3.8)
			EventBus.log_message.emit("CREW-CHAOS", "%s hat heimlich am Reaktor getüftelt — Funkenflug, aber +Leistung!" % display_name)
		elif (sp_id == "goliath_bulwark" or bt_id == "giant_loader") and _rng.randf() < 0.35:
			show_bubble("Ups, Türklinke etwas zu fest angefasst...", 3.4)
		elif (sp_id == "solari_optic" or bt_id == "holo_mystic") and _rng.randf() < 0.35:
			show_bubble("Optik-Scan klar — alle Hyperraum-Ströme ruhig.", 3.2)
		elif _rng.randf() < 0.25:
			var lines := [
				"Systeme stabil auf %s!" % get_station_label(assigned_station),
				"Hat jemand meinen Synth-Kaffee gesehen?",
				"Sensor-Werte sauber, Captain!",
			]
			show_bubble(lines[_rng.randi() % lines.size()], 2.8)
		return

	# Unassigned ("FREI") crew visit installed vibrant Leisure Modules (Arcade, Spa Tub, Lounge, Mini-Disco) or roam!
	var leisure_spots: Array[Dictionary] = []
	for mgp in grid_data.installed_modules.keys():
		var mid := str(grid_data.installed_modules[mgp])
		if mid in ["mod_arcade_cabinet", "mod_hydro_tub", "mod_chill_lounge", "mod_disco_floor"]:
			leisure_spots.append({"gp": mgp, "id": mid})
	if not leisure_spots.is_empty() and _rng.randf() < 0.62:
		var spot: Dictionary = leisure_spots[_rng.randi() % leisure_spots.size()]
		command_move_to(spot["gp"], false)
		match str(spot["id"]):
			"mod_arcade_cabinet":
				show_bubble("🕹 Neuer Highscore an der Konsole!", 3.2)
			"mod_hydro_tub":
				hp = minf(max_hp, hp + 18.0)
				show_bubble("🛁 Ahhh, heißes Thermal-Bad! (+HP)", 3.4)
			"mod_chill_lounge":
				show_bubble("☕ Beste Chillout-Lounge im Sektor!", 3.2)
			"mod_disco_floor":
				trigger_overdrive(6.0)
				show_bubble("🕺 Mini-Disco-Pause! Ab auf die Tanzfläche!", 3.5)
		return

	var roll := _rng.randf()
	if roll < 0.48:
		var floors := grid_data.find_all_tiles_of_type("CORRIDOR") + grid_data.find_all_tiles_of_type("FLOOR")
		if not floors.is_empty():
			command_move_to(floors[_rng.randi() % floors.size()], false)
			var idle_lines := [
				"Mache eine kurze Decks-Runde!",
				"Prüfe die Fracht-Zurrgurte...",
				"Kurz nach dem Rost-Marder schauen...",
				"Wo liegt denn der Hydro-Schlüssel?!",
			]
			show_bubble(idle_lines[_rng.randi() % idle_lines.size()], 2.6)
	elif roll < 0.62 and (sp_id == "vrix_tinkerer" or bt_id == "tiny_tinkerer"):
		var r_tile := grid_data.find_tile_of_type("CONSOLE")
		if r_tile != Vector2i(-1, -1):
			command_move_to(r_tile, false)
			show_bubble("Ich bau da mal schnell nen Turbo ein!", 3.4)
			EventBus.log_message.emit("CREW-CHAOS", "%s werkelt eigenmächtig an einer Bordkonsole!" % display_name)


func _step_passenger_chaos(delta: float) -> void:
	if passenger_state == PassengerState.DETAINED:
		return
	_chaos_timer -= delta
	if _chaos_timer > 0.0:
		return

	if passenger_state == PassengerState.SEATED:
		_chaos_timer = _rng.randf_range(9.0, 16.0)
		var unbuckle := float(passenger_archetype.get("unbuckle_chance", 0.05))
		if _rng.randf() < unbuckle:
			# Pick a target from archetype priorities!
			var targets: Array = passenger_archetype.get("target_priority", ["CONSOLE"])
			var picked_tile := Vector2i(-1, -1)
			for ttype in targets:
				var cand := grid_data.find_tile_of_type(str(ttype))
				if cand != Vector2i(-1, -1) and not grid_data.find_path_tiles(current_tile, cand).is_empty():
					picked_tile = cand
					break
			if picked_tile != Vector2i(-1, -1):
				passenger_state = PassengerState.WANDERING
				command_move_to(picked_tile, true)
				var bubbles: Array = passenger_archetype.get("bubbles", ["Mal umschauen..."])
				show_bubble(str(bubbles[_rng.randi_range(0, bubbles.size() - 1)]), 3.4)
				# Automatically post ESCORT_PASSENGER job for Protocol Droids!
				job_board.post_job("ESCORT_PASSENGER", picked_tile, 15.0, {"passenger_unit_id": unit_id})
				EventBus.passenger_event.emit(unit_id, "WANDERING", "%s hat sich abgeschnallt und wandert herum!" % display_name)
	elif passenger_state == PassengerState.WANDERING:
		# Reached destination -> tamper or reveal undercover pirate!
		_chaos_timer = 5.5
		if is_undercover_pirate:
			trigger_pirate_reveal()
			return
		var t_chance := float(passenger_archetype.get("tamper_chance", 0.4))
		if _rng.randf() < t_chance:
			passenger_state = PassengerState.TAMPERING
			_execute_passenger_tamper()
		else:
			escort_passenger_to_seat("Selbst")
	elif passenger_state == PassengerState.TAMPERING:
		_chaos_timer = 6.0
		escort_passenger_to_seat("Crew")
	elif passenger_state == PassengerState.HOSTILE:
		_chaos_timer = 4.0
		# Re-post subdue job if no security bot has claimed it
		job_board.post_job("SUBDUE_HOSTILE", current_tile, 26.0, {"hostile_unit_id": unit_id})


func _execute_passenger_tamper() -> void:
	var tt := grid_data.get_tile(current_tile)
	if tt == "CONSOLE" or tt == "COCKPIT_HELM":
		GameState.set_transponder(not GameState.transponder_active)
		show_bubble("Ups! Hab den Transponder gedrückt!", 3.5)
		EventBus.log_message.emit("PASSAGIER", "%s hat an der Konsole den Transponder umgeschaltet!" % display_name)
	elif tt == "ANIMAL_CAGE":
		if not grid_data.marder_released:
			show_bubble("Ohhh, süßes Tierchen! *KLICK*", 3.5)
			EventBus.distraction_triggered.emit("ROST_MARDER", current_tile)
	elif tt == "DOOR":
		if grid_data.is_door_locked(current_tile):
			grid_data.toggle_door_lock(current_tile)
			show_bubble("Tür geht doch auf!", 3.2)
			EventBus.log_message.emit("PASSAGIER", "%s hat ein gesperrtes Schott geöffnet!" % display_name)
	else:
		show_bubble("Was macht dieser Schalter?", 3.0)
	EventBus.passenger_event.emit(unit_id, "TAMPERING", "%s drückt Knöpfe bei (%d,%d)!" % [display_name, current_tile.x, current_tile.y])


func _finish_active_job() -> void:
	var j := _active_job.duplicate(true)
	_active_job = {}
	var jtype := str(j.get("job_type", ""))
	var target: Vector2i = j["target_tile"]
	var is_mishap := bool(j.get("is_mishap", false))
	var extra: Dictionary = j.get("extra", {})

	if jtype == "REPAIR_TILE":
		if is_mishap:
			var m := job_board.find_mishap_entry(programs, jtype)
			show_bubble(str(m.get("bubble", "Funkt noch etwas!")), 3.8)
			EventBus.log_message.emit("MISHAP", "%s: %s (%s)" % [display_name, str(m["bubble"]), str(m["effect_note"])])
		else:
			grid_data.repair_damage(target)
			show_bubble("Repariert!", 2.2)
			EventBus.log_message.emit("BOT", "%s hat Schaden bei (%d,%d) repariert." % [display_name, target.x, target.y])
	elif jtype == "REPAIR_BOT":
		var broken_id := str(extra.get("broken_bot_id", ""))
		var p_unit := _find_sibling_unit(broken_id)
		if p_unit != null:
			p_unit.repair_this_bot()
		show_bubble("Bot wieder online!", 2.4)
	elif jtype == "ESCORT_PASSENGER":
		var pid := str(extra.get("passenger_unit_id", ""))
		var pu := _find_sibling_unit(pid)
		if pu != null and pu.kind == Kind.PASSENGER:
			if is_mishap:
				var m := job_board.find_mishap_entry(programs, jtype)
				show_bubble(str(m.get("bubble", "ZURÜCK AUF DEN PLATZ!")), 3.6)
			else:
				show_bubble("Darf ich Sie zurückbegleiten?", 2.8)
			pu.escort_passenger_to_seat(display_name)
	elif jtype == "SUBDUE_HOSTILE":
		var hid := str(extra.get("hostile_unit_id", ""))
		var hu := _find_sibling_unit(hid)
		if hu != null and hu.kind == Kind.PASSENGER:
			if is_mishap:
				var m := job_board.find_mishap_entry(programs, jtype)
				show_bubble(str(m.get("bubble", "Kiste im Anflug!")), 3.6)
				EventBus.log_message.emit("MISHAP", "%s: %s" % [display_name, str(m.get("bubble", ""))])
			else:
				show_bubble("Ziel neutralisiert!", 2.6)
			hu.detain_pirate()
	elif jtype == "HAUL_CRATE":
		var cuid := str(extra.get("cargo_uid", ""))
		var dest: Vector2i = extra.get("dest_tile", target)
		if not cuid.is_empty():
			grid_data.move_cargo(cuid, dest)
			show_bubble("Kiste verstaut!", 2.0)
	elif jtype == "HEAL_CREW":
		if is_mishap:
			var m := job_board.find_mishap_entry(programs, jtype)
			show_bubble(str(m.get("bubble", "Improvisiert!")), 4.0)
			EventBus.log_message.emit("MISHAP", "%s: %s (%s)" % [display_name, str(m["bubble"]), str(m["effect_note"])])
		else:
			show_bubble("Geheilt!", 2.0)

	job_board.complete_job(str(j["id"]), unit_id, is_mishap)
	queue_redraw()


func _find_sibling_unit(uid: String) -> CrewUnit:
	var p := get_parent()
	if p == null:
		return null
	for ch in p.get_children():
		if ch is CrewUnit and ch.unit_id == uid:
			return ch
	return null


func _draw() -> void:
	var bob := sin(_bob_phase) * 1.6 if not _path_world.is_empty() else 0.0
	var offset := Vector2(0, bob)

	# Hover glow ring (Playtest UX!)
	if hovered:
		draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 28, Color("#FFFFFF"), 1.8)
		draw_circle(Vector2.ZERO, 18.0, Color(1, 1, 1, 0.12))

	# RTS Selection Ring (glowing Cyber-Cyan!)
	if selected:
		draw_arc(Vector2.ZERO, 17.5, 0.0, TAU, 28, Color("#22E3FF"), 2.4)
		draw_circle(Vector2.ZERO, 16.5, Color(0.13, 0.89, 1.0, 0.16))

	# Hostile Pirate crimson ring or VIP subtle magenta tag
	if kind == Kind.PASSENGER:
		if passenger_state == PassengerState.HOSTILE:
			draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 24, Color("#E63956"), 2.5)
		elif passenger_state == PassengerState.WANDERING or passenger_state == PassengerState.TAMPERING:
			draw_arc(Vector2.ZERO, 16.5, 0.0, TAU, 20, Color("#F2B134"), 1.8)
		elif passenger_state == PassengerState.DETAINED:
			draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 16, Color("#8AA1BC"), 1.8)
		elif is_wanted_vip:
			draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 20, Color(1.0, 0.24, 0.54, 0.65), 1.6)

	if overdrive_timer > 0.0:
		draw_arc(Vector2.ZERO, 20.5, 0.0, TAU, 24, Color("#F2B134"), 1.8)

	if is_disabled:
		# Broken bot lying sideways & sparking persistently until repaired!
		draw_set_transform(Vector2.ZERO, 1.35, Vector2(0.95, 0.85))
		PortraitRenderer.draw_topdown_wusel(self, Vector2.ZERO, 0.95, visual_profile)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 16, Color("#E63956"), 1.8)
		draw_circle(Vector2(7, -5), 3.2, Color("#FFE066"))
		draw_line(Vector2(7, -5), Vector2(13, -10), Color("#22E3FF"), 1.6)
	else:
		var rot_wobble := sin(stumble_timer * 18.0) * 0.45 if stumble_timer > 0.0 else 0.0
		if absf(rot_wobble) > 0.01:
			draw_set_transform(Vector2.ZERO, rot_wobble, Vector2.ONE)
		var sc := 0.88 if kind == Kind.CRITTER else 1.04
		PortraitRenderer.draw_topdown_wusel(self, offset, sc, visual_profile)
		if absf(rot_wobble) > 0.01:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Work progress arc
	if not _active_job.is_empty() and _path_world.is_empty() and _work_duration > 0.0:
		var pct := clampf(_work_timer / _work_duration, 0.0, 1.0)
		var bar_col := Color("#FF3E8A") if bool(_active_job.get("is_mishap", false)) else Color("#3CE89E")
		draw_arc(Vector2.ZERO, 16.0, -PI * 0.5, -PI * 0.5 + TAU * pct, 20, bar_col, 2.8)

	# Crisp bundled typography for Squad Badge, Name Tag & Speech Bubble!
	var font := UiThemeFactory.get_mono_font()
	if squad_group > 0:
		var badge_pos := Vector2(11, -19)
		draw_rect(Rect2(badge_pos, Vector2(14, 14)), Color("#0B1324"))
		draw_rect(Rect2(badge_pos, Vector2(14, 14)), Color("#22E3FF") if selected else Color("#F2B134"), false, 1.3)
		draw_string(font, badge_pos + Vector2(4, 11), str(squad_group), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#EAF2FA"))

	# FTL-Style Station Assignment Pill Badge directly under Crew Sprite!
	if (kind == Kind.CREW or kind == Kind.BOT) and assigned_station != "NONE":
		var st_col := Color("#3CE89E") if is_manning_assigned_station() else Color("#F2B134")
		var st_txt := get_station_label(assigned_station).substr(0, 3)
		var pill := Rect2(-15, -24, 30, 12)
		draw_rect(pill, Color(0.04, 0.08, 0.16, 0.90))
		draw_rect(pill, st_col, false, 1.1)
		draw_string(font, Vector2(-13, -15), st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, st_col)

	if selected or kind == Kind.CAPTAIN or kind == Kind.CRITTER or (kind == Kind.PASSENGER and (is_wanted_vip or passenger_state == PassengerState.HOSTILE)):
		var tag_col := Color("#22E3FF") if kind == Kind.CAPTAIN else (Color("#E63956") if passenger_state == PassengerState.HOSTILE else (Color("#FF3E8A") if is_wanted_vip else Color("#EAF2FA")))
		draw_string(font, Vector2(-34, 24), display_name, HORIZONTAL_ALIGNMENT_CENTER, 68, 9, tag_col)

	if not _bubble_text.is_empty():
		var tw := minf(240.0, float(_bubble_text.length()) * 6.5 + 18.0)
		var br := Rect2(-tw * 0.5, -44.0, tw, 22.0)
		draw_rect(br, Color(0.05, 0.09, 0.17, 0.94))
		draw_rect(br, Color("#E63956") if passenger_state == PassengerState.HOSTILE else Color("#F2B134"), false, 1.4)
		draw_string(font, Vector2(br.position.x + 8, br.position.y + 15), _bubble_text, HORIZONTAL_ALIGNMENT_LEFT, int(tw - 12), 10, Color("#EAF2FA"))
