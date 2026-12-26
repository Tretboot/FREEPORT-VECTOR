class_name ShipEntity
extends Node2D
## Ship-local 2D Top-Down entity with subtle Zelda-3/4 top-wall depth fake,
## live Ship Paint Livery, Persistent Visible Damage, Secret Compartment X-Ray,
## External Mag-Clamp Pods, smooth Roof Crossfade with Cyan Holo-Scanline sweep,
## and seamless Pilot-Bot Autopilot vs. Manual WASD/Controller flight!

var grid: ShipGridData = ShipGridData.new()
var job_board: JobBoard = JobBoard.new()

var interior_root: Node2D
var units_root: Node2D
var roof_layer: Node2D

var units: Array[CrewUnit] = []
var captain_unit: CrewUnit

# Flight physics state (2D sector coordinates)
var velocity: Vector2 = Vector2.ZERO
var angular_velocity: float = 0.0
var thrust_active: float = 0.0
var autopilot_active: bool = false
var autopilot_target: Vector2 = Vector2.ZERO
var manual_override: bool = false

# Visual / Roof transition state
var roof_alpha: float = 0.0
var roof_peek_enabled: bool = false
var show_secret_overlay: bool = true
var drag_cargo_uid: String = ""
var drag_hover_tile: Vector2i = Vector2i(-1, -1)
var metrics: Dictionary = {}

var _livery: Dictionary = {}
var _spark_anim: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	interior_root = Node2D.new()
	interior_root.name = "InteriorRoot"
	add_child(interior_root)

	units_root = Node2D.new()
	units_root.name = "UnitsRoot"
	interior_root.add_child(units_root)

	roof_layer = Node2D.new()
	roof_layer.name = "RoofHullLayer"
	roof_layer.z_index = 20
	roof_layer.visible = false
	roof_layer.modulate.a = 0.0
	roof_layer.draw.connect(_draw_roof_hull)
	add_child(roof_layer)

	EventBus.livery_changed.connect(_on_livery_changed)
	EventBus.cargo_moved.connect(func(_u, _f, _t): _recompute_metrics())
	EventBus.tile_damaged.connect(_on_tile_damaged)
	EventBus.tile_repaired.connect(func(_gp): _recompute_metrics())
	EventBus.transponder_toggled.connect(func(_a): _recompute_metrics())
	EventBus.job_posted.connect(_on_job_posted)

	load_ship(GameState.active_ship_id)


func load_ship(ship_id: String) -> void:
	if not grid.load_from_catalog(ship_id):
		return
	_livery = DataRegistry.get_livery(GameState.active_livery_id)
	_spawn_initial_crew_and_bots()
	# Post initial repair jobs for pre-existing damage so bots immediately start bustling!
	for d in grid.damage_map.values():
		job_board.post_job("REPAIR_TILE", d["grid_pos"], 12.0, d)
	_recompute_metrics()
	queue_redraw()
	roof_layer.queue_redraw()


func _spawn_initial_crew_and_bots() -> void:
	for ch in units_root.get_children():
		ch.queue_free()
	units.clear()

	# 1. Player Captain (from CharGen!)
	captain_unit = CrewUnit.new()
	captain_unit.setup_captain(grid, job_board, GameState.captain, grid.captain_spawn)
	captain_unit.selected = true
	units_root.add_child(captain_unit)
	units.append(captain_unit)

	# 2. Starter Wusel Bots (Pilot, Logistics, Repair, GitS Synth Unit-09, Service)
	for bot_def in DataRegistry.get_list("bots", "starter_bots"):
		var b := CrewUnit.new()
		b.setup_bot(grid, job_board, bot_def)
		units_root.add_child(b)
		units.append(b)

	# 3. 2 Procedural Charming Passengers in the cabin (proving NpcGenerator & 4-layer readability!)
	var seat_tiles: Array[Vector2i] = []
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.get_tile(Vector2i(x, y)) == "PASSENGER_SEAT":
				seat_tiles.append(Vector2i(x, y))
	for i in range(mini(2, seat_tiles.size())):
		var npc_prof := NpcGenerator.generate_random_profile(_rng, "passenger")
		var p := CrewUnit.new()
		p.setup_npc_passenger(grid, job_board, "npc_pass_%d" % i, npc_prof, seat_tiles[i])
		units_root.add_child(p)
		units.append(p)


func _on_livery_changed(livery_id: String) -> void:
	_livery = DataRegistry.get_livery(livery_id)
	queue_redraw()
	roof_layer.queue_redraw()


func _on_tile_damaged(gp: Vector2i, _dtype: String, sev: float) -> void:
	job_board.post_job("REPAIR_TILE", gp, 14.0 + sev * 4.0, {"grid_pos": gp})
	_recompute_metrics()
	queue_redraw()


func _on_job_posted(_job: Dictionary) -> void:
	# Event-driven instant wake for idle bots (Factorio FFF #421 pattern — zero polling lag!)
	for u in units:
		if u.is_idle_for_job():
			var claimed := job_board.claim_best_job_for_bot(u.unit_id, u.current_tile, u.programs, true)
			if not claimed.is_empty():
				u.assign_job(claimed)


func _recompute_metrics() -> void:
	metrics = grid.compute_metrics()
	EventBus.ship_metrics_updated.emit(metrics)
	queue_redraw()


func has_active_pilot_or_nav() -> bool:
	for u in units:
		if u.kind == CrewUnit.Kind.BOT and not u.is_disabled and "PILOT" in u.programs:
			return true
	return grid.nav_ai_tier >= 1


func set_autopilot_waypoint(world_pos: Vector2) -> void:
	autopilot_target = world_pos
	autopilot_active = true
	manual_override = false
	EventBus.autopilot_waypoint_set.emit(world_pos)
	EventBus.flight_status_changed.emit("PILOT-BOT: KURS AKTIV")
	# Tell Pilot-Bot to head to helm if not already there
	var helm := grid.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		for u in units:
			if u.kind == CrewUnit.Kind.BOT and not u.is_disabled and "PILOT" in u.programs:
				u.command_move_to(helm, false)
				u.show_bubble("Kurs gesetzt! Fliege los.", 2.2)
				break


func clear_autopilot() -> void:
	autopilot_active = false
	EventBus.autopilot_cleared.emit()


func set_roof_alpha_from_zoom(zoom_val: float) -> void:
	# Seamless roof crossfade: >= 1.35 -> 0.0 (open interior), <= 0.85 -> 1.0 (closed roof)
	var target_a := clampf((1.35 - zoom_val) / (1.35 - 0.85), 0.0, 1.0)
	if roof_peek_enabled and target_a > 0.28:
		target_a = 0.28
	var should_vis := target_a > 0.01
	if absf(target_a - roof_alpha) > 0.005 or roof_layer.visible != should_vis:
		roof_alpha = target_a
		roof_layer.modulate.a = roof_alpha
		roof_layer.visible = should_vis
		EventBus.roof_alpha_changed.emit(roof_alpha)
		roof_layer.queue_redraw()


func trigger_test_explosion_and_damage() -> void:
	# Creates persistent visual damage (scorch mark + bullet holes + sparking console + 1 disabled bot)
	grid.add_damage(Vector2i(7, 7), "explosion_scorch", 0.9, "Frachtraum-Explosion (Brandfleck)")
	grid.add_damage(Vector2i(9, 6), "bullet_holes", 0.7, "Einschusslöcher (Hüllenwand)")
	grid.add_damage(Vector2i(17, 8), "console_spark", 0.8, "Defekte Cockpit-Konsole")
	# Disable MOKA-2 or KIST-3 briefly so players see a broken bot staying on deck until repaired
	for u in units:
		if u.kind == CrewUnit.Kind.BOT and u.unit_id == "bot_haul_01" and not u.is_disabled:
			u.disable_bot("Explosions-Druckwelle!")
			break
	EventBus.log_message.emit("SCHADEN", "Explosion im Frachtraum! Persistente Schäden & defekter Bot warten auf Reparatur.")
	queue_redraw()


func trigger_test_mishap_emergency() -> void:
	# Posts an urgent HEAL_CREW job (no MEDIC bot on board!) -> Pilot/Service bot jumps in with hilarious mishap!
	var target := captain_unit.current_tile
	job_board.post_job("HEAL_CREW", target, 20.0, {"patient": "captain"})
	# Also post an urgent SUBDUE_HOSTILE -> Logistics bot throws empty crates if Security busy!
	EventBus.log_message.emit("ALARM", "Medizin-Notfall ausgelöst (kein Medic-Bot an Bord -> fachfremder Bot springt ein!).")


func step_flight(delta: float, is_flight_zoom: bool, mouse_world: Vector2) -> void:
	if GameState.game_paused:
		return

	_spark_anim += delta
	if not grid.damage_map.is_empty() and int(_spark_anim * 6.0) != int((_spark_anim - delta) * 6.0):
		queue_redraw()

	var max_spd := float(metrics.get("max_speed_ms", 140.0)) * 2.2
	var drift_rad := deg_to_rad(float(metrics.get("effective_drift_deg", 0.0)))
	thrust_active = 0.0

	# Read manual flight inputs ONLY when in Flight zoom (roof closed)
	var manual_fwd := 0.0
	var manual_turn := 0.0
	var manual_strafe := 0.0
	if is_flight_zoom:
		manual_fwd = Input.get_axis("move_down", "move_up")
		var lr := Input.get_axis("move_left", "move_right")
		var qe := Input.get_axis("strafe_left", "strafe_right")
		if str(GameState.controls_config.get("flight_steering", "cursor_steer")) == "cursor_steer":
			manual_strafe = lr
		else:
			manual_turn = lr
			manual_strafe = qe
		# Gamepad Right Trigger (axis 5) can also boost forward thrust!
		if bool(GameState.controls_config.get("gamepad_enabled", true)):
			var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
			if rt > 0.2:
				manual_fwd = maxf(manual_fwd, rt)

	var has_manual_input := absf(manual_fwd) > 0.15 or absf(manual_turn) > 0.15 or absf(manual_strafe) > 0.15
	if has_manual_input:
		if autopilot_active:
			clear_autopilot()
			EventBus.flight_status_changed.emit("HANDSTEUERUNG AKTIV")
		manual_override = true
		var fwd_dir := Vector2.RIGHT.rotated(rotation)
		var right_dir := fwd_dir.rotated(PI * 0.5)

		if str(GameState.controls_config.get("flight_steering", "cursor_steer")) == "cursor_steer":
			var desired_angle := (mouse_world - global_position).angle()
			rotation = lerp_angle(rotation, desired_angle, clampf(delta * 4.5, 0.0, 1.0))
		else:
			rotation += manual_turn * 2.2 * delta

		velocity += fwd_dir * (manual_fwd * 280.0 * delta)
		velocity += right_dir * (manual_strafe * 160.0 * delta)
		# Subtle asymmetric CoM torque drift when thrusting!
		if absf(manual_fwd) > 0.15:
			rotation += drift_rad * 0.35 * manual_fwd * delta
			thrust_active = absf(manual_fwd)
	elif autopilot_active:
		if not has_active_pilot_or_nav():
			EventBus.flight_status_changed.emit("STEUER UNBESETZT — TREIBT!")
		else:
			var to_target := autopilot_target - global_position
			var dist := to_target.length()
			if dist < 48.0:
				clear_autopilot()
				EventBus.flight_status_changed.emit("ZIEL ERREICHT (STANDBY)")
			else:
				var desired_angle := to_target.angle()
				rotation = lerp_angle(rotation, desired_angle, clampf(delta * 3.0, 0.0, 1.0))
				var desired_vel := to_target.normalized() * minf(max_spd * 0.72, dist * 1.4)
				velocity = velocity.move_toward(desired_vel, 180.0 * delta)
				thrust_active = 0.75
				EventBus.flight_status_changed.emit("PILOT-BOT: UNTERWEGS (%.0f m)" % dist)
	else:
		# Gentle inertial space damping
		velocity = velocity.move_toward(Vector2.ZERO, 85.0 * delta)

	if velocity.length() > max_spd:
		velocity = velocity.normalized() * max_spd
	global_position += velocity * delta
	if thrust_active > 0.05:
		queue_redraw()
		roof_layer.queue_redraw()


func _draw() -> void:
	var ts := float(grid.tile_size)
	var half := grid.get_grid_pixel_center()
	var hull_pri := Color(str(_livery.get("hull_primary", "#DCE6F0")))
	var hull_sec := Color(str(_livery.get("hull_secondary", "#1F3B6D")))
	var stripe := Color(str(_livery.get("hull_stripe", "#22E3FF")))
	var canopy := Color(str(_livery.get("canopy_tint", "#22E3FF")))
	var wall_top := DataRegistry.get_color("wall_top", Color("#1E2D42"))
	var wall_front := DataRegistry.get_color("wall_front", Color("#344966"))
	var deck_base := DataRegistry.get_color("deck_base", Color("#A9BCD0"))
	var deck_alt := DataRegistry.get_color("deck_alt", Color("#92A8BF"))
	var deck_eng := DataRegistry.get_color("deck_engine", Color("#5C718A"))
	var deck_cockpit := DataRegistry.get_color("deck_cockpit", Color("#243B55"))
	var deck_secret := DataRegistry.get_color("deck_secret", Color("#2B2242"))

	# 1. Outer Asymmetric Futuron/WC4 Structural Skirt & Thruster Plumes (under tiles)
	if thrust_active > 0.05:
		for y in range(grid.height):
			for x in range(grid.width):
				if grid.get_tile(Vector2i(x, y)) == "THRUSTER":
					var p := Vector2(x * ts, (y + 0.5) * ts) - half
					var fl := 24.0 + thrust_active * 32.0 + sin(_spark_anim * 35.0) * 6.0
					var plume := PackedVector2Array([
						p + Vector2(0, -8),
						p + Vector2(-fl, 0),
						p + Vector2(0, 8),
					])
					draw_colored_polygon(plume, Color(canopy.r, canopy.g, canopy.b, 0.78))

	# 2. 2D Top-Down Deck Tiles with subtle Zelda-3/4 North-Wall Depth Fake!
	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			var tt := grid.get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))

			if tt == "WALL" or tt == "SECRET_WALL":
				# Top cap painted in hull livery dark-slate + crisp outer titanium border!
				var is_outer := _has_void_neighbor(gp)
				var cap_col := hull_sec if is_outer else wall_top
				draw_rect(r, cap_col)
				if is_outer:
					draw_rect(r, hull_pri, false, 2.0)
				# Zelda-3/4 depth fake: if south tile is walkable floor, draw vertical inner wall face!
				if grid.is_walkable(gp + Vector2i(0, 1)):
					draw_rect(Rect2(r.position.x, r.position.y + ts * 0.62, ts, ts * 0.38), wall_front)
					draw_line(Vector2(r.position.x, r.position.y + ts * 0.62), Vector2(r.end.x, r.position.y + ts * 0.62), hull_pri.darkened(0.35), 1.2)
				if tt == "SECRET_WALL" and show_secret_overlay:
					draw_rect(r, Color(1.0, 0.24, 0.54, 0.32))
					draw_rect(r, Color("#FF3E8A"), false, 1.8)
			else:
				var fcol := deck_base if ((x + y) % 2 == 0) else deck_alt
				if tt == "ENGINE_FLOOR" or tt == "REACTOR" or tt == "THRUSTER":
					fcol = deck_eng
				elif tt == "COCKPIT_HELM":
					fcol = deck_cockpit
				elif tt == "SECRET_FLOOR":
					fcol = deck_secret if show_secret_overlay else wall_top
				elif tt == "HIDDEN_HATCH":
					fcol = deck_base.darkened(0.08)
				draw_rect(r, fcol)
				draw_rect(r, Color(0.08, 0.13, 0.22, 0.30), false, 1.0)

				# Tile-specific clean functional details
				if tt == "REACTOR":
					draw_circle(r.get_center(), ts * 0.36, Color("#0B1220"))
					draw_circle(r.get_center(), ts * 0.24, Color("#22E3FF"))
					draw_arc(r.get_center(), ts * 0.36, 0, TAU, 20, stripe, 2.0)
				elif tt == "THRUSTER":
					draw_rect(Rect2(r.position + Vector2(2, 4), Vector2(ts - 4, ts - 8)), hull_sec)
					draw_line(r.position + Vector2(2, 6), r.position + Vector2(2, ts - 6), canopy, 3.0)
				elif tt == "DOOR":
					draw_rect(Rect2(r.position + Vector2(4, 2), Vector2(ts - 8, ts - 4)), Color("#243B55"))
					draw_line(r.position + Vector2(ts * 0.5, 2), r.position + Vector2(ts * 0.5, ts - 2), Color("#22E3FF"), 2.0)
				elif tt == "AIRLOCK":
					draw_rect(r.grow(-2), Color("#1E2D42"))
					draw_rect(r.grow(-4), Color("#F2B134"), false, 2.0)
				elif tt == "COCKPIT_HELM":
					draw_rect(Rect2(r.position + Vector2(6, 5), Vector2(ts - 10, ts - 10)), Color("#0F192B"))
					draw_rect(Rect2(r.position + Vector2(8, 7), Vector2(ts - 14, 6)), canopy)
				elif tt == "PASSENGER_SEAT":
					draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(ts - 12, ts - 12)), Color("#344966"))
					draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(ts - 12, 5)), stripe)
				elif tt == "CONSOLE":
					draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(ts - 8, ts * 0.45)), Color("#0F192B"))
					draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(ts - 12, 5)), Color("#22E3FF"))
				elif tt == "BOT_DOCK":
					draw_rect(r.grow(-4), Color("#16243B"))
					draw_circle(r.get_center(), 5.0, Color("#3CE89E"))
				elif tt == "HIDDEN_HATCH" and show_secret_overlay:
					draw_rect(r.grow(-3), Color(0.95, 0.69, 0.2, 0.22))
					draw_rect(r.grow(-3), Color("#F2B134"), false, 1.6)
				elif tt == "SECRET_FLOOR" and show_secret_overlay:
					draw_rect(r.grow(-2), Color(1.0, 0.24, 0.54, 0.14))

	# 3. External Mag-Clamp Hardpoints (Futuron/M:Tron style magnetic docks!)
	for hp in grid.hardpoints.values():
		var hgp: Vector2i = hp["grid_pos"]
		var hr := Rect2(Vector2(hgp.x * ts, hgp.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr.grow(-2), Color(0.08, 0.14, 0.24, 0.75))
		draw_rect(hr.grow(-2), stripe, false, 1.8)
		draw_circle(hr.get_center(), 3.0, Color("#F2B134"))

	# 4. Persistent Visible Damage (scorch marks, bullet holes, sparks stay until repaired!)
	for dmg in grid.damage_map.values():
		var dgp: Vector2i = dmg["grid_pos"]
		var dc := grid.tile_to_local_center(dgp)
		var dtype := str(dmg.get("damage_type", "scorch_mark"))
		var sev := float(dmg.get("severity", 0.5))
		if dtype == "explosion_scorch" or dtype == "scorch_mark":
			draw_circle(dc, 12.0 * sev + 5.0, Color(0.07, 0.08, 0.12, 0.72))
			draw_arc(dc, 10.0 * sev + 4.0, 0.4, 5.2, 14, Color("#F2B134"), 1.2)
		elif dtype == "bullet_holes":
			for off in [Vector2(-6, -4), Vector2(4, -6), Vector2(-2, 5), Vector2(7, 3)]:
				draw_circle(dc + off, 2.6, Color("#0B1220"))
				draw_arc(dc + off, 3.2, 0, TAU, 8, Color("#DCE6F0"), 0.9)
		elif dtype == "console_spark":
			draw_circle(dc, 8.0, Color(0.08, 0.09, 0.14, 0.65))
			if int(_spark_anim * 8.0) % 2 == 0:
				draw_line(dc, dc + Vector2(9, -8), Color("#FFE066"), 1.8)
				draw_line(dc, dc + Vector2(-7, -9), Color("#22E3FF"), 1.5)
				draw_circle(dc, 3.0, Color("#FFFFFF"))

	# 5. Physical Cargo Crates & External Pods
	var font := ThemeDB.fallback_font
	for c in grid.cargo.values():
		if not str(c.get("carried_by", "")).is_empty():
			continue
		var cgp: Vector2i = c["grid_pos"]
		var item_def := DataRegistry.get_by_id("items", str(c["item_id"]))
		var col := Color(str(item_def.get("color", "#F2B134")))
		var is_ext := bool(c.get("is_external", false))
		var cr := Rect2(Vector2(cgp.x * ts, cgp.y * ts) - half + Vector2(4, 4), Vector2(ts - 8, ts - 8))
		if is_ext:
			cr = cr.grow(3.0)
		var hidden_in_hatch := grid.get_tile(cgp) == "HIDDEN_HATCH"
		var draw_col := Color(col.r, col.g, col.b, 0.55 if hidden_in_hatch else 0.96)
		draw_rect(cr, draw_col)
		draw_rect(cr, Color("#0B1220"), false, 1.8)
		draw_line(cr.position + Vector2(2, 4), Vector2(cr.end.x - 2, cr.position.y + 4), Color(1, 1, 1, 0.35), 1.5)
		draw_string(font, cr.position + Vector2(2, cr.size.y - 5), str(item_def.get("short_code", "BOX")), HORIZONTAL_ALIGNMENT_LEFT, int(cr.size.x), 8, Color("#0B1220"))

	# 6. Drag-&-Drop Hover Highlight
	if not drag_cargo_uid.is_empty() and grid.is_in_bounds(drag_hover_tile):
		var hr := Rect2(Vector2(drag_hover_tile.x * ts, drag_hover_tile.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr, Color(0.13, 0.89, 1.0, 0.25))
		draw_rect(hr, Color("#22E3FF"), false, 2.0)

	# 7. Subtle Center-of-Mass (CoM) Crosshair on Deck
	if metrics.has("com_grid"):
		var com_g: Vector2 = metrics["com_grid"]
		var com_p := Vector2(com_g.x * ts, com_g.y * ts) - half
		draw_arc(com_p, 8.0, 0, TAU, 16, Color(0.24, 0.91, 0.62, 0.65), 1.4)
		draw_line(com_p + Vector2(-11, 0), com_p + Vector2(11, 0), Color(0.24, 0.91, 0.62, 0.65), 1.2)
		draw_line(com_p + Vector2(0, -11), com_p + Vector2(0, 11), Color(0.24, 0.91, 0.62, 0.65), 1.2)


func _draw_roof_hull() -> void:
	## Clean Futuron x Wing Commander IV Asymmetric Exterior Roof Hull!
	## Smoothly fades over the interior as the player zooms out into Flight Mode.
	var ts := float(grid.tile_size)
	var half := grid.get_grid_pixel_center()
	var hull_pri := Color(str(_livery.get("hull_primary", "#DCE6F0")))
	var hull_sec := Color(str(_livery.get("hull_secondary", "#1F3B6D")))
	var stripe := Color(str(_livery.get("hull_stripe", "#22E3FF")))
	var canopy := Color(str(_livery.get("canopy_tint", "#22E3FF")))
	var outline := Color("#0B1220")

	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			var tt := grid.get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
			var panel_col := hull_pri
			if tt == "WALL" or tt == "THRUSTER":
				panel_col = hull_sec
			elif tt == "COCKPIT_HELM":
				panel_col = canopy
			elif y == 6 or y == 7:
				# Clean WC4 / Futuron squadron stripe across the central spine!
				panel_col = hull_pri.lerp(stripe, 0.72) if x >= 11 else hull_pri
			roof_layer.draw_rect(r, panel_col)
			roof_layer.draw_rect(r, Color(outline.r, outline.g, outline.b, 0.35), false, 1.0)
			if _has_void_neighbor(gp):
				roof_layer.draw_rect(r, outline, false, 2.2)

	# Forward Asymmetric Futuron/LEGO-Space Wing Commander Trim Lines & Cockpit Canopy Highlight
	var nose_a := Vector2(14.5 * ts, 7.2 * ts) - half
	var nose_b := Vector2(20.6 * ts, 8.5 * ts) - half
	roof_layer.draw_line(nose_a, nose_b, stripe, 3.0)
	var port_wing := Rect2(Vector2(1.4 * ts, 1.4 * ts) - half, Vector2(5.2 * ts, 1.2 * ts))
	roof_layer.draw_rect(port_wing, stripe)
	roof_layer.draw_rect(port_wing, outline, false, 1.5)

	# Cyan holographic scanline sweep line while transitioning between open & closed roof!
	if roof_alpha > 0.05 and roof_alpha < 0.95:
		var sweep_x := lerpf(-half.x, half.x, roof_alpha)
		roof_layer.draw_line(Vector2(sweep_x, -half.y - 16), Vector2(sweep_x, half.y + 16), Color("#22E3FF"), 3.5)


func _has_void_neighbor(gp: Vector2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if grid.get_tile(gp + d) == "VOID":
			return true
	return false
