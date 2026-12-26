class_name CrewUnit
extends Node2D
## Unified deck agent for Captain, Wusel Bots, and Procedural NPCs/Passengers.
## Uses Sleep-When-Idle (Factorio FFF #421), shared AStarGrid2D paths (no PhysicsServer2D
## jams), 4-layer recognizable Top-Down rendering, RTS selection & Syndicate squad badges,
## persistent broken-bot state (lies sparking on deck until repaired!), and mishap bubbles.

enum Kind { CAPTAIN, BOT, PASSENGER }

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
var squad_group: int = 0 # 0 = none, 1..4 = RTS control group
var stance: String = "AUTO" # "AUTO" | "GUARD" | "BREACH"
var overdrive_timer: float = 0.0

# Active navigation / job
var _path_world: Array[Vector2] = []
var _active_job: Dictionary = {}
var _work_timer: float = 0.0
var _work_duration: float = 0.0
var _bubble_text: String = ""
var _bubble_timer: float = 0.0
var _spark_timer: float = 0.0
var _idle_poll_timer: float = 0.0
var _bob_phase: float = 0.0
var _carrying_cargo_uid: String = ""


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
			"body_type_id": "synth_shell",
			"hairstyle_id": "sleek_bob",
			"hair_color_hex": str(bot_def.get("hair_color", "#E6F0FA")),
			"skin_hex": "#E6EEF6",
			"outfit_primary_hex": "#E4ECF5",
			"outfit_trim_hex": "#22E3FF",
			"morphology_id": "arms_2",
			"face_id": "calm_focused",
		}
	queue_redraw()


func setup_npc_passenger(p_grid: ShipGridData, p_board: JobBoard, uid: String, prof: Dictionary, seat_tile: Vector2i) -> void:
	unit_id = uid
	display_name = str(prof.get("name", "Gast"))
	kind = Kind.PASSENGER
	visual_profile = prof.duplicate(true)
	accent_color = Color(str(prof.get("hair_color_hex", "#FF3E8A")))
	grid_data = p_grid
	job_board = p_board
	home_tile = seat_tile
	current_tile = seat_tile
	position = grid_data.tile_to_local_center(seat_tile)
	move_speed = 92.0
	max_hp = 80.0
	hp = 80.0
	queue_redraw()


func _find_chassis(cid: String) -> Dictionary:
	for c in DataRegistry.get_list("bots", "chassis_tiers"):
		if str(c.get("id", "")) == cid:
			return c
	return {}


func is_idle_for_job() -> bool:
	return kind == Kind.BOT and not is_disabled and _active_job.is_empty() and _path_world.is_empty() and stance == "AUTO"


func get_status_label() -> String:
	if is_disabled:
		return "DEFEKT!"
	if not _active_job.is_empty():
		var jt := str(_active_job.get("job_type", "WORK"))
		return "MISHAP!" if bool(_active_job.get("is_mishap", false)) else jt
	if not _path_world.is_empty():
		return "UNTERWEGS"
	if kind == Kind.BOT and "PILOT" in programs and current_tile == grid_data.find_tile_of_type("COCKPIT_HELM"):
		return "AM STEUER"
	return "BEREIT"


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
	# Post persistent repair job so a Repair bot (or mishap bot!) comes fix this bot!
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
	if is_disabled:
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
		# Already standing next to/on target or unreachable
		if absi(target.x - current_tile.x) + absi(target.y - current_tile.y) > 1:
			job_board.release_job(str(job["id"]))
			_active_job = {}
			return
	_work_duration = 2.6 if bool(job.get("is_mishap", false)) else 1.5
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
	show_bubble("Slot %d -> %s" % [slot_idx + 1, str(programs[slot_idx])], 2.0)
	queue_redraw()


func _process(delta: float) -> void:
	if GameState.game_paused:
		return

	var need_redraw := false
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
	elif not _active_job.is_empty():
		# Working at target tile!
		var eng_bonus := 1.0 + float(GameState.captain.get("skills", {}).get("engineering", 2)) * 0.08
		var speed_mult := eng_bonus * (1.45 if overdrive_timer > 0.0 else 1.0)
		_work_timer += delta * speed_mult
		need_redraw = true
		if _work_timer >= _work_duration:
			_finish_active_job()
	elif kind == Kind.BOT and stance == "AUTO":
		# Sleep-when-idle: low-frequency staggered check only every 0.8s
		_idle_poll_timer += delta
		if _idle_poll_timer >= 0.8:
			_idle_poll_timer = 0.0
			var claimed := job_board.claim_best_job_for_bot(unit_id, current_tile, programs, true)
			if not claimed.is_empty():
				assign_job(claimed)
			elif "PILOT" in programs:
				var helm := grid_data.find_tile_of_type("COCKPIT_HELM")
				if helm != Vector2i(-1, -1) and current_tile != helm:
					command_move_to(helm, false)

	if need_redraw:
		queue_redraw()


func _finish_active_job() -> void:
	var j := _active_job.duplicate(true)
	_active_job = {}
	var jtype := str(j.get("job_type", ""))
	var target: Vector2i = j["target_tile"]
	var is_mishap := bool(j.get("is_mishap", false))
	var extra: Dictionary = j.get("extra", {})

	if jtype == "REPAIR_TILE":
		if is_mishap:
			# Hilarious mishap: service bot sprayed glass cleaner -> reduces severity briefly, sparks!
			var m := job_board.find_mishap_entry(programs, jtype)
			show_bubble(str(m.get("bubble", "Funkt noch etwas!")), 3.8)
			EventBus.log_message.emit("MISHAP", "%s: %s (%s)" % [display_name, str(m["bubble"]), str(m["effect_note"])])
		else:
			grid_data.repair_damage(target)
			show_bubble("Repariert!", 2.2)
			EventBus.log_message.emit("BOT", "%s hat Schaden bei (%d,%d) repariert." % [display_name, target.x, target.y])
	elif jtype == "REPAIR_BOT":
		var broken_id := str(extra.get("broken_bot_id", ""))
		var parent_node := get_parent()
		if parent_node != null:
			for ch in parent_node.get_children():
				if ch is CrewUnit and ch.unit_id == broken_id:
					ch.repair_this_bot()
					break
		show_bubble("Bot wieder online!", 2.4)
	elif jtype == "HAUL_CRATE":
		var cuid := str(extra.get("cargo_uid", ""))
		var dest: Vector2i = extra.get("dest_tile", target)
		if not cuid.is_empty():
			grid_data.move_cargo(cuid, dest)
			show_bubble("Kiste verstaut!", 2.0)
	elif jtype == "HEAL_CREW" or jtype == "SUBDUE_HOSTILE" or jtype == "ESCORT_PASSENGER":
		if is_mishap:
			var m := job_board.find_mishap_entry(programs, jtype)
			show_bubble(str(m.get("bubble", "Improvisiert!")), 4.0)
			EventBus.log_message.emit("MISHAP", "%s: %s (%s)" % [display_name, str(m["bubble"]), str(m["effect_note"])])
		else:
			show_bubble("Erledigt!", 2.0)

	job_board.complete_job(str(j["id"]), unit_id, is_mishap)
	queue_redraw()


func _draw() -> void:
	var bob := sin(_bob_phase) * 1.4 if not _path_world.is_empty() else 0.0
	var offset := Vector2(0, bob)

	# RTS Selection Ring (glowing Cyber-Cyan!)
	if selected:
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 28, Color("#22E3FF"), 2.2)
		draw_circle(Vector2.ZERO, 15.0, Color(0.13, 0.89, 1.0, 0.14))

	if overdrive_timer > 0.0:
		draw_arc(Vector2.ZERO, 18.5, 0.0, TAU, 24, Color("#F2B134"), 1.6)

	if is_disabled:
		# Broken bot lying sideways & sparking persistently until repaired!
		draw_rect(Rect2(-11, -5, 22, 10), Color("#334763"))
		draw_rect(Rect2(-11, -5, 22, 10), Color("#E63956"), false, 1.5)
		draw_line(Vector2(-7, -3), Vector2(7, 3), Color("#0B1220"), 2.0)
		draw_circle(Vector2(6, -4), 3.0, Color("#FFE066"))
		draw_line(Vector2(6, -4), Vector2(11, -9), Color("#22E3FF"), 1.5)
	elif not visual_profile.is_empty():
		PortraitRenderer.draw_topdown_wusel(self, offset, 1.0, visual_profile)
	else:
		_draw_industrial_bot(offset)

	# Work progress arc
	if not _active_job.is_empty() and _path_world.is_empty() and _work_duration > 0.0:
		var pct := clampf(_work_timer / _work_duration, 0.0, 1.0)
		var bar_col := Color("#FF3E8A") if bool(_active_job.get("is_mishap", false)) else Color("#3CE89E")
		draw_arc(Vector2.ZERO, 14.0, -PI * 0.5, -PI * 0.5 + TAU * pct, 20, bar_col, 2.5)

	# Floating Syndicate Squad Group Badge [1]..[4]
	var font := ThemeDB.fallback_font
	if squad_group > 0:
		var badge_pos := Vector2(10, -18)
		draw_rect(Rect2(badge_pos, Vector2(13, 13)), Color("#0F192B"))
		draw_rect(Rect2(badge_pos, Vector2(13, 13)), Color("#22E3FF") if selected else Color("#F2B134"), false, 1.2)
		draw_string(font, badge_pos + Vector2(3, 11), str(squad_group), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#EAF2FA"))

	# Name tag when selected or Captain
	if selected or kind == Kind.CAPTAIN:
		var tag_col := Color("#22E3FF") if kind == Kind.CAPTAIN else Color("#EAF2FA")
		draw_string(font, Vector2(-26, 23), display_name, HORIZONTAL_ALIGNMENT_CENTER, 52, 9, tag_col)

	# Speech / Mishap Bubble
	if not _bubble_text.is_empty():
		var tw := minf(220.0, float(_bubble_text.length()) * 6.4 + 16.0)
		var br := Rect2(-tw * 0.5, -42.0, tw, 20.0)
		draw_rect(br, Color(0.06, 0.1, 0.18, 0.94))
		draw_rect(br, Color("#F2B134"), false, 1.3)
		draw_string(font, Vector2(br.position.x + 6, br.position.y + 14), _bubble_text, HORIZONTAL_ALIGNMENT_LEFT, int(tw - 10), 10, Color("#EAF2FA"))


func _draw_industrial_bot(offset: Vector2) -> void:
	var outline := Color("#0B1220")
	draw_circle(offset + Vector2(0, 3), 10.0, Color(0, 0, 0, 0.30))
	# Clean octagonal/rounded industrial robot chassis
	var body := Rect2(offset + Vector2(-8, -8), Vector2(16, 16))
	draw_rect(body, Color("#DCE6F0"))
	draw_rect(Rect2(offset + Vector2(-6, -6), Vector2(12, 12)), accent_color)
	draw_rect(body, outline, false, 1.6)
	# Functional tool silhouette (immediately distinguishes role!)
	if "LOGISTICS" in programs:
		# Forklift prongs!
		draw_line(offset + Vector2(-5, -8), offset + Vector2(-5, -13), Color("#F2B134"), 2.2)
		draw_line(offset + Vector2(5, -8), offset + Vector2(5, -13), Color("#F2B134"), 2.2)
	elif "REPAIR" in programs:
		# Welding torch tip
		draw_line(offset + Vector2(7, -3), offset + Vector2(12, -7), Color("#22E3FF"), 2.2)
		draw_circle(offset + Vector2(12, -7), 2.2, Color("#FFE066"))
	elif "PILOT" in programs:
		# Dual sensor visor
		draw_rect(Rect2(offset + Vector2(-5, -4), Vector2(10, 4)), Color("#0B1220"))
		draw_circle(offset + Vector2(-2, -2), 1.5, Color("#22E3FF"))
		draw_circle(offset + Vector2(2, -2), 1.5, Color("#22E3FF"))
	else:
		# Service / Protocol beacon
		draw_circle(offset, 3.0, Color("#FFFFFF"))
