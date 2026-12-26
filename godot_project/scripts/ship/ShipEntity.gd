class_name ShipEntity
extends Node2D
## Ship-local 2D Top-Down entity using real Clean Neo-Anime Interior Deck Tileset,
## Cargo Prop Sprites, Modular Exterior Armor Hull Tileset with Live Livery + Cyan
## Holo-Scanline Roof-Sweep Shader (Style A), Persistent Visible Damage, Hover
## Highlights, M2 Passenger Chaos, InspectorAI, and Active Chaos Distractions!

const ROOF_SHADER_PATH := "res://assets/shaders/roof_holo_sweep.gdshader"

const INTERIOR_TILE_PATHS := {
	"floor_standard": "res://assets/tilesets/interior/floor_standard.png",
	"floor_alt": "res://assets/tilesets/interior/floor_alt.png",
	"floor_engine": "res://assets/tilesets/interior/floor_engine.png",
	"floor_cockpit": "res://assets/tilesets/interior/floor_cockpit.png",
	"floor_secret": "res://assets/tilesets/interior/floor_secret.png",
	"hidden_hatch": "res://assets/tilesets/interior/hidden_hatch.png",
	"wall_outer": "res://assets/tilesets/interior/wall_outer.png",
	"wall_inner": "res://assets/tilesets/interior/wall_inner.png",
	"wall_z34_outer": "res://assets/tilesets/interior/wall_z34_outer.png",
	"wall_z34_inner": "res://assets/tilesets/interior/wall_z34_inner.png",
	"door_open": "res://assets/tilesets/interior/door_open.png",
	"door_locked": "res://assets/tilesets/interior/door_locked.png",
	"airlock": "res://assets/tilesets/interior/airlock.png",
	"reactor": "res://assets/tilesets/interior/reactor.png",
	"thruster": "res://assets/tilesets/interior/thruster.png",
	"cockpit_helm": "res://assets/tilesets/interior/cockpit_helm.png",
	"console": "res://assets/tilesets/interior/console.png",
	"passenger_seat": "res://assets/tilesets/interior/passenger_seat.png",
	"bot_dock": "res://assets/tilesets/interior/bot_dock.png",
	"animal_cage": "res://assets/tilesets/interior/animal_cage.png",
}

const HULL_TILE_PATHS := {
	"flat": "res://assets/tilesets/hull/flat.png",
	"spine": "res://assets/tilesets/hull/spine.png",
	"spine_v": "res://assets/tilesets/hull/spine_v.png",
	"engine_cowl": "res://assets/tilesets/hull/engine_cowl.png",
	"canopy": "res://assets/tilesets/hull/canopy.png",
	"corner_nw": "res://assets/tilesets/hull/corner_nw.png",
	"corner_ne": "res://assets/tilesets/hull/corner_ne.png",
	"corner_sw": "res://assets/tilesets/hull/corner_sw.png",
	"corner_se": "res://assets/tilesets/hull/corner_se.png",
	"edge_n": "res://assets/tilesets/hull/edge_n.png",
	"edge_s": "res://assets/tilesets/hull/edge_s.png",
	"edge_w": "res://assets/tilesets/hull/edge_w.png",
	"edge_e": "res://assets/tilesets/hull/edge_e.png",
	"nose_mandible": "res://assets/tilesets/hull/nose_mandible.png",
	"thruster_pod": "res://assets/tilesets/hull/thruster_pod.png",
}

var grid: ShipGridData = ShipGridData.new()
var job_board: JobBoard = JobBoard.new()

var interior_root: Node2D
var units_root: Node2D
var roof_layer: Node2D
var inspector: InspectorUnit

var units: Array[CrewUnit] = []
var captain_unit: CrewUnit
var active_critter: CrewUnit = null

# Flight physics state (2D sector coordinates)
var velocity: Vector2 = Vector2.ZERO
var angular_velocity: float = 0.0
var thrust_active: float = 0.0
var autopilot_active: bool = false
var autopilot_target: Vector2 = Vector2.ZERO
var manual_override: bool = false

# Visual / Roof transition / Hover state
var roof_alpha: float = 0.0
var roof_peek_enabled: bool = false
var show_secret_overlay: bool = true
var drag_cargo_uid: String = ""
var drag_hover_tile: Vector2i = Vector2i(-1, -1)
var hover_tile: Vector2i = Vector2i(-1, -1)
var hover_accent: Color = Color("#22E3FF")
var build_module_id: String = ""
var metrics: Dictionary = {}

var _livery: Dictionary = {}
var _roof_mat: ShaderMaterial
var _int_tex: Dictionary = {}
var _hull_tex: Dictionary = {}
var _prop_tex: Dictionary = {}
var _mod_tex: Dictionary = {}
var _spark_anim: float = 0.0
var _explosion_vfx_timer: float = 0.0
var _explosion_vfx_pos: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_preload_textures()

	interior_root = Node2D.new()
	interior_root.name = "InteriorRoot"
	add_child(interior_root)

	units_root = Node2D.new()
	units_root.name = "UnitsRoot"
	units_root.z_index = 10
	interior_root.add_child(units_root)

	inspector = InspectorUnit.new()
	inspector.name = "CustomsInspector"
	interior_root.add_child(inspector)

	roof_layer = Node2D.new()
	roof_layer.name = "RoofHullLayer"
	roof_layer.z_index = 25
	roof_layer.visible = false
	roof_layer.draw.connect(_draw_roof_hull)
	if ResourceLoader.exists(ROOF_SHADER_PATH):
		var sh: Shader = load(ROOF_SHADER_PATH)
		_roof_mat = ShaderMaterial.new()
		_roof_mat.shader = sh
		roof_layer.material = _roof_mat
	add_child(roof_layer)

	EventBus.livery_changed.connect(_on_livery_changed)
	EventBus.cargo_moved.connect(func(_u, _f, _t): _recompute_metrics())
	EventBus.tile_damaged.connect(_on_tile_damaged)
	EventBus.tile_repaired.connect(func(_gp): _recompute_metrics())
	EventBus.transponder_toggled.connect(func(_a): _recompute_metrics())
	EventBus.job_posted.connect(_on_job_posted)
	EventBus.distraction_triggered.connect(_on_distraction_signal)

	load_ship(GameState.active_ship_id)


func _preload_textures() -> void:
	for k in INTERIOR_TILE_PATHS.keys():
		var t := PortraitRenderer.load_tex(INTERIOR_TILE_PATHS[k])
		if t != null:
			_int_tex[k] = t
	for k in HULL_TILE_PATHS.keys():
		var t := PortraitRenderer.load_tex(HULL_TILE_PATHS[k])
		if t != null:
			_hull_tex[k] = t
	for item_def in DataRegistry.get_list("items"):
		var iid := str(item_def["id"])
		var path := "res://assets/sprites/props/%s.png" % iid
		var t := PortraitRenderer.load_tex(path)
		if t != null:
			_prop_tex[iid] = t
	for mdef in DataRegistry.get_list("ship_modules"):
		var mid := str(mdef["id"])
		var ipath := str(mdef.get("icon_path", ""))
		if not ipath.is_empty():
			var t := PortraitRenderer.load_tex(ipath)
			if t != null:
				_mod_tex[mid] = t


func load_ship(ship_id: String) -> void:
	if not grid.load_from_catalog(ship_id):
		return
	GameState.active_ship_id = ship_id
	_livery = DataRegistry.get_livery(GameState.active_livery_id)
	_sync_roof_shader_params()
	if inspector != null:
		inspector.visible = false
		inspector.state = InspectorUnit.State.IDLE
	_spawn_initial_crew_and_bots()
	for d in grid.damage_map.values():
		job_board.post_job("REPAIR_TILE", d["grid_pos"], 12.0, d)
	_recompute_metrics()
	queue_redraw()
	roof_layer.queue_redraw()


func switch_ship(new_ship_id: String) -> void:
	var sdef := DataRegistry.get_by_id("ships", new_ship_id)
	if sdef.is_empty():
		return
	GameState.active_livery_id = str(sdef.get("default_livery", GameState.active_livery_id))
	load_ship(new_ship_id)
	EventBus.log_message.emit("WERFT", "Schiff gewechselt: %s (%s)." % [grid.ship_name, grid.ship_class])


func _spawn_initial_crew_and_bots() -> void:
	for ch in units_root.get_children():
		ch.queue_free()
	units.clear()
	active_critter = null

	# 1. Player Captain (from CharGen!)
	captain_unit = CrewUnit.new()
	captain_unit.setup_captain(grid, job_board, GameState.captain, grid.captain_spawn)
	captain_unit.selected = true
	units_root.add_child(captain_unit)
	units.append(captain_unit)

	# 2. Starter Wusel Bots (placed cleanly on valid walkable tiles of ANY ship layout!)
	var floor_pool := grid.find_all_tiles_of_type("FLOOR")
	var helm_pos := grid.find_tile_of_type("COCKPIT_HELM")
	var dock_pos := grid.find_tile_of_type("BOT_DOCK")
	var idx_b := 0
	for bot_def in DataRegistry.get_list("bots", "starter_bots"):
		var bdef: Dictionary = bot_def.duplicate(true)
		var ht: Array = bdef.get("home_tile", [6, 7])
		var target_gp := Vector2i(int(ht[0]), int(ht[1]))
		if not grid.is_walkable(target_gp):
			if "PILOT" in bdef.get("programs", []) and helm_pos != Vector2i(-1, -1):
				target_gp = helm_pos
			elif "REPAIR" in bdef.get("programs", []) and dock_pos != Vector2i(-1, -1):
				target_gp = dock_pos
			elif not floor_pool.is_empty():
				target_gp = floor_pool[(idx_b * 5) % floor_pool.size()]
			else:
				target_gp = grid.captain_spawn
		bdef["home_tile"] = [target_gp.x, target_gp.y]
		var b := CrewUnit.new()
		b.setup_bot(grid, job_board, bdef)
		units_root.add_child(b)
		units.append(b)
		idx_b += 1

	# 3. Milestone 2 Passengers with Archetypes (Crowd-Cover VIP + Curious + Drunk + Undercover Pirate!)
	var seat_tiles := grid.find_all_tiles_of_type("PASSENGER_SEAT")
	var cabin_floors := [Vector2i(13, 4), Vector2i(14, 5), Vector2i(12, 5)]
	var spawn_spots: Array[Vector2i] = []
	for st in seat_tiles:
		spawn_spots.append(st)
	for cf in cabin_floors:
		if grid.is_walkable(cf) and not (cf in spawn_spots):
			spawn_spots.append(cf)

	var archetypes_list := DataRegistry.get_list("passengers", "archetypes")
	var arch_by_id: Dictionary = {}
	for a in archetypes_list:
		arch_by_id[str(a["id"])] = a

	var manifest := [
		"vip_wanted_courier",
		"curious_tourist",
		"drunk_gambler",
		"undercover_pirate",
		"calm_commuter",
		"calm_commuter",
	]
	for i in range(mini(manifest.size(), spawn_spots.size())):
		var npc_prof := NpcGenerator.generate_random_profile(_rng, "passenger")
		var arch: Dictionary = arch_by_id.get(manifest[i], {})
		var p := CrewUnit.new()
		p.setup_npc_passenger(grid, job_board, "npc_pass_%d" % i, npc_prof, spawn_spots[i], arch)
		units_root.add_child(p)
		units.append(p)


func _sync_roof_shader_params() -> void:
	if _roof_mat == null:
		return
	var half := grid.get_grid_pixel_center()
	var ts := float(grid.tile_size)
	_roof_mat.set_shader_parameter("hull_primary", Color(str(_livery.get("hull_primary", "#DCE6F0"))))
	_roof_mat.set_shader_parameter("hull_secondary", Color(str(_livery.get("hull_secondary", "#1F3B6D"))))
	_roof_mat.set_shader_parameter("hull_stripe", Color(str(_livery.get("hull_stripe", "#22E3FF"))))
	_roof_mat.set_shader_parameter("canopy_tint", Color(str(_livery.get("canopy_tint", "#22E3FF"))))
	_roof_mat.set_shader_parameter("hull_min", Vector2(-half.x - ts, -half.y - ts))
	_roof_mat.set_shader_parameter("hull_size", Vector2(half.x * 2.0 + ts * 3.0, half.y * 2.0 + ts * 2.0))
	_roof_mat.set_shader_parameter("roof_progress", roof_alpha)
	_roof_mat.set_shader_parameter("enable_sweep", true)


func _on_livery_changed(livery_id: String) -> void:
	_livery = DataRegistry.get_livery(livery_id)
	_sync_roof_shader_params()
	queue_redraw()
	roof_layer.queue_redraw()


func _on_tile_damaged(gp: Vector2i, _dtype: String, sev: float) -> void:
	job_board.post_job("REPAIR_TILE", gp, 14.0 + sev * 4.0, {"grid_pos": gp})
	_recompute_metrics()
	queue_redraw()


func _on_job_posted(_job: Dictionary) -> void:
	for u in units:
		if u.is_idle_for_job():
			var claimed := job_board.claim_best_job_for_bot(u.unit_id, u.current_tile, u.programs, true)
			if not claimed.is_empty():
				u.assign_job(claimed)


func _on_distraction_signal(kind: String, gp: Vector2i) -> void:
	if kind == "ROST_MARDER":
		release_rost_marder(gp)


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
	# Smooth cyan holographic scanline sweep between 1.38x (open interior) and 0.82x (closed armored hull)!
	var target_a := clampf((1.38 - zoom_val) / (1.38 - 0.82), 0.0, 1.0)
	if roof_peek_enabled and target_a > 0.35:
		target_a = 0.35
	var should_vis := target_a > 0.01
	if absf(target_a - roof_alpha) > 0.004 or roof_layer.visible != should_vis:
		roof_alpha = target_a
		roof_layer.visible = should_vis
		if _roof_mat != null:
			_roof_mat.set_shader_parameter("roof_progress", roof_alpha)
		else:
			roof_layer.modulate.a = roof_alpha
		EventBus.roof_alpha_changed.emit(roof_alpha)
		roof_layer.queue_redraw()


# --- MILESTONE 2 GAMEPLAY TRIGGERS & TACTILE ACTIONS ---

func start_customs_inspection() -> void:
	if inspector.is_active():
		EventBus.log_message.emit("ZOLL", "Es läuft bereits eine Zoll-Inspektion an Bord!")
		return
	inspector.start_inspection(grid, self)


func get_active_critter() -> CrewUnit:
	return active_critter


func release_rost_marder(cage_gp: Vector2i = Vector2i(-1, -1)) -> void:
	if grid.marder_released and active_critter != null and is_instance_valid(active_critter):
		EventBus.log_message.emit("ROST-MARDER", "Der Rost-Marder flitzt schon durch den Frachtraum!")
		return
	if cage_gp == Vector2i(-1, -1):
		cage_gp = grid.find_tile_of_type("ANIMAL_CAGE")
	if cage_gp == Vector2i(-1, -1):
		cage_gp = Vector2i(8, 8)
	grid.marder_released = true
	var crit := CrewUnit.new()
	crit.setup_critter(grid, job_board, cage_gp)
	units_root.add_child(crit)
	units.append(crit)
	active_critter = crit
	EventBus.log_message.emit("ABLENKUNG", "Rost-Marder aus dem Käfig gelassen! Er flitzt panisch durchs Deck!")
	if inspector.is_active():
		inspector.apply_distraction("ROST_MARDER", cage_gp)
	queue_redraw()


func recapture_critter() -> void:
	if active_critter != null and is_instance_valid(active_critter):
		units.erase(active_critter)
		active_critter.queue_free()
	active_critter = null
	grid.marder_released = false
	queue_redraw()


func trigger_dampener_jolt() -> void:
	grid.dampener_abuse_count += 1
	for u in units:
		if u.kind != CrewUnit.Kind.CRITTER:
			u.apply_dampener_stumble(3.5)
	if inspector.is_active():
		inspector.apply_dampener_jolt(grid.dampener_abuse_count)
	else:
		EventBus.log_message.emit("COCKPIT", "Schub-Impuls ohne Trägheitsdämpfer (%dx)! Alles an Bord ruckelt heftig!" % grid.dampener_abuse_count)
	EventBus.dampener_jolt_triggered.emit(grid.dampener_abuse_count)


func trigger_exploding_head_distraction() -> bool:
	if not grid.consume_item_on_ship("spare_bot_head"):
		EventBus.log_message.emit("BOT-WERKBANK", "Kein Ersatz-Bot-Kopf ('spare_bot_head') mehr an Bord!")
		return false
	var target_bot: CrewUnit = null
	for u in units:
		if u.kind == CrewUnit.Kind.BOT and not u.is_disabled:
			target_bot = u
			break
	var blast_tile := target_bot.current_tile if target_bot != null else captain_unit.current_tile
	_explosion_vfx_pos = grid.tile_to_local_center(blast_tile)
	_explosion_vfx_timer = 1.6
	if target_bot != null:
		target_bot.show_bubble("*BUMM!!* ...Ersatzkopf montiert!", 4.2)
	grid.add_damage(blast_tile, "scorch_mark", 0.45, "Explosionskopf-Rußfleck")
	if inspector.is_active():
		inspector.apply_distraction("EXPLODING_HEAD", blast_tile)
	else:
		EventBus.log_message.emit("ABLENKUNG", "Explosionskopf-Bot gezündet! (-1 Ersatzkopf)")
	_recompute_metrics()
	queue_redraw()
	return true


func trigger_short_circuit_fire(origin_gp: Vector2i) -> void:
	grid.add_damage(origin_gp, "console_spark", 0.85, "Kleinstfeuer / Kurzschluss (Ablenkung)")
	_explosion_vfx_pos = grid.tile_to_local_center(origin_gp)
	_explosion_vfx_timer = 1.0
	EventBus.log_message.emit("ABLENKUNG", "Kleinstfeuer/Kurzschluss bei (%d,%d) gezündet! Reparatur-Bot rückt aus." % [origin_gp.x, origin_gp.y])
	if inspector.is_active():
		inspector.apply_distraction("SHORT_CIRCUIT_FIRE", origin_gp)
	queue_redraw()


func trigger_undercover_pirate_demo() -> void:
	for u in units:
		if u.kind == CrewUnit.Kind.PASSENGER and u.is_undercover_pirate and u.passenger_state != CrewUnit.PassengerState.DETAINED:
			u.trigger_pirate_reveal()
			return
	for u in units:
		if u.kind == CrewUnit.Kind.PASSENGER and not u.is_wanted_vip and u.passenger_state != CrewUnit.PassengerState.DETAINED:
			u.trigger_pirate_reveal()
			return


func execute_tactile_action(action_id: String, tile_pos: Vector2i) -> String:
	match action_id:
		"TOGGLE_TRANSPONDER":
			GameState.set_transponder(not GameState.transponder_active)
			return "Transponder ist jetzt " + ("AN (LEGAL)" if GameState.transponder_active else "AUS (SILENT)")
		"PULSE_THRUSTERS_NO_DAMPENERS":
			trigger_dampener_jolt()
			return "Schub-Impuls ohne Trägheitsdämpfer gezündet! (Eskalation %d/3)" % grid.dampener_abuse_count
		"JETTISON_EXTERNAL_POD":
			var dropped := grid.jettison_one_external_pod()
			if dropped.is_empty():
				return "Keine Außen-Pods an den Mag-Clamps vorhanden!"
			_recompute_metrics()
			return "Mag-Clamp ausgeklinkt: %s abgeworfen!" % dropped
		"TOGGLE_LIGHTS":
			grid.lights_off = not grid.lights_off
			queue_redraw()
			return "Raumlicht " + ("AUSGESCHALTET (Zöllner-Sichtkegel -45%!)" if grid.lights_off else "WIEDER EINGESCHALTET")
		"TRIGGER_FALSE_ALARM":
			var r_tile := grid.find_tile_of_type("REACTOR")
			if r_tile == Vector2i(-1, -1):
				r_tile = Vector2i(4, 2)
			if inspector.is_active():
				inspector.apply_distraction("FALSE_ALARM", r_tile)
				return "Fehlalarm im Maschinenraum! Zöllner läuft zum Reaktor."
			return "Fehlalarm ausgelöst (aktuell kein Zöllner an Bord)."
		"LOOP_CAMERAS":
			grid.cameras_looped = true
			return "Kamera-Feed geloopt (-30% Verdachts-Aufbau aktiv!)."
		"TRIGGER_SHORT_CIRCUIT":
			trigger_short_circuit_fire(tile_pos)
			return "Kleinstfeuer/Kurzschluss ausgelöst!"
		"LOCK_DOOR":
			var locked := grid.toggle_door_lock(tile_pos)
			queue_redraw()
			return "Schott bei (%d,%d) ist jetzt %s!" % [tile_pos.x, tile_pos.y, "VERRIEGELT" if locked else "ENTRIEGELT"]
		"BYPASS_HACK":
			var sub := int(GameState.captain.get("skills", {}).get("subterfuge", 2))
			var locked2 := grid.toggle_door_lock(tile_pos)
			queue_redraw()
			return "Subterfuge-Bypass (Skill %d): Schott geräuschlos %s." % [sub, "gesperrt" if locked2 else "geöffnet"]
		"TRIGGER_EXPLODING_HEAD":
			if trigger_exploding_head_distraction():
				return "BUMM! Explosionskopf-Bot gezündet (Zöllner 10s geschockt)!"
			return "Kein Ersatz-Bot-Kopf im Frachtraum!"
		"REPAIR_ALL_BOTS":
			var cnt := 0
			for u in units:
				if u.kind == CrewUnit.Kind.BOT and u.is_disabled:
					job_board.post_job("REPAIR_BOT", u.current_tile, 22.0, {"broken_bot_id": u.unit_id})
					cnt += 1
			return "Not-Diagnose gesendet (%d defekte Bots priorisiert)." % cnt
		"RELEASE_ROST_MARDER":
			release_rost_marder(tile_pos)
			return "Rost-Marder freigelassen! Chaos im Frachtraum!"
	return "Aktion ausgeführt."


func trigger_test_explosion_and_damage() -> void:
	grid.add_damage(Vector2i(7, 7), "explosion_scorch", 0.9, "Frachtraum-Explosion (Brandfleck)")
	grid.add_damage(Vector2i(9, 6), "bullet_holes", 0.7, "Einschusslöcher (Hüllenwand)")
	grid.add_damage(Vector2i(17, 8), "console_spark", 0.8, "Defekte Cockpit-Konsole")
	_explosion_vfx_pos = grid.tile_to_local_center(Vector2i(7, 7))
	_explosion_vfx_timer = 1.2
	for u in units:
		if u.kind == CrewUnit.Kind.BOT and u.unit_id == "bot_haul_01" and not u.is_disabled:
			u.disable_bot("Explosions-Druckwelle!")
			break
	EventBus.log_message.emit("SCHADEN", "Explosion im Frachtraum! Persistente Schäden & defekter Bot warten auf Reparatur.")
	queue_redraw()


func trigger_test_mishap_emergency() -> void:
	var target := captain_unit.current_tile
	job_board.post_job("HEAL_CREW", target, 20.0, {"patient": "captain"})
	EventBus.log_message.emit("ALARM", "Medizin-Notfall ausgelöst (kein Medic-Bot an Bord -> fachfremder Bot springt ein!).")


func step_flight(delta: float, is_flight_zoom: bool, mouse_world: Vector2) -> void:
	_spark_anim += delta
	if _roof_mat != null and roof_layer.visible:
		_roof_mat.set_shader_parameter("holo_time", _spark_anim)

	if GameState.game_paused:
		return

	if _explosion_vfx_timer > 0.0:
		_explosion_vfx_timer = maxf(0.0, _explosion_vfx_timer - delta)
		queue_redraw()
	elif not grid.damage_map.is_empty() and int(_spark_anim * 6.0) != int((_spark_anim - delta) * 6.0):
		queue_redraw()

	var max_spd := float(metrics.get("max_speed_ms", 140.0)) * 2.2
	var drift_rad := deg_to_rad(float(metrics.get("effective_drift_deg", 0.0)))
	thrust_active = 0.0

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
	var stripe := Color(str(_livery.get("hull_stripe", "#22E3FF")))
	var canopy := Color(str(_livery.get("canopy_tint", "#22E3FF")))

	# 1. Animated Thruster Plumes & Sculpted Outer Hull Silhouette Skirt (even when interior is open!)
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.get_tile(Vector2i(x, y)) == "THRUSTER":
				var p := Vector2(x * ts, (y + 0.5) * ts) - half
				var fl := (18.0 if thrust_active <= 0.05 else 34.0 + thrust_active * 34.0) + sin(_spark_anim * 32.0) * 5.0
				var plume := PackedVector2Array([
					p + Vector2(-4, -9),
					p + Vector2(-fl - 6.0, 0),
					p + Vector2(-4, 9),
				])
				draw_colored_polygon(plume, Color(canopy.r, canopy.g, canopy.b, 0.45 if thrust_active <= 0.05 else 0.88))
				draw_colored_polygon(PackedVector2Array([
					p + Vector2(-4, -4), p + Vector2(-fl * 0.55 - 4.0, 0), p + Vector2(-4, 4)
				]), Color(0.9, 0.99, 1.0, 0.75))

	# Subtle sculpted forward nose mandibles visible under interior hull too (so open cutaway matches closed hull!)
	_draw_exterior_nose_accents(self, ts, half, hull_pri, stripe, 0.90)

	# 2. 2D Top-Down Deck Tiles using REAL Clean Neo-Anime Tileset PNGs!
	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			var tt := grid.get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
			var tex_key := _pick_interior_tile_key(gp, tt)
			var tex: Texture2D = _int_tex.get(tex_key)
			if tex != null:
				draw_texture_rect(tex, r, false)
			else:
				draw_rect(r, Color("#5C718A"))

			# Floor Ambient Occlusion shadows cast directly beneath North & East-of-West walls (Style A depth!)
			if grid.is_walkable_tile_type(tt) and tt != "SECRET_WALL":
				var north_t := grid.get_tile(gp + Vector2i(0, -1))
				if north_t == "WALL" or north_t == "SECRET_WALL":
					draw_rect(Rect2(r.position.x, r.position.y, ts, 9.0), Color(0.03, 0.06, 0.12, 0.34))
					draw_rect(Rect2(r.position.x, r.position.y, ts, 4.0), Color(0.02, 0.04, 0.09, 0.32))
				var west_t := grid.get_tile(gp + Vector2i(-1, 0))
				if west_t == "WALL" or west_t == "SECRET_WALL":
					draw_rect(Rect2(r.position.x, r.position.y, 6.0, ts), Color(0.03, 0.06, 0.12, 0.24))

			# Thick sculpted Style A Titanium-White Outer Hull Armor Rim along true VOID edges!
			if tt == "WALL" or tt == "SECRET_WALL":
				var rim_w := 7.0
				var bevel_c := hull_pri.darkened(0.24)
				if grid.get_tile(gp + Vector2i(0, -1)) == "VOID":
					draw_rect(Rect2(r.position.x, r.position.y, ts, rim_w), hull_pri)
					draw_rect(Rect2(r.position.x, r.position.y + rim_w, ts, 2.5), bevel_c)
					draw_line(r.position, Vector2(r.end.x, r.position.y), Color("#0B1220"), 2.0)
				if grid.get_tile(gp + Vector2i(0, 1)) == "VOID":
					draw_rect(Rect2(r.position.x, r.end.y - rim_w, ts, rim_w), hull_pri)
					draw_rect(Rect2(r.position.x, r.end.y - rim_w - 2.5, ts, 2.5), bevel_c)
					draw_line(Vector2(r.position.x, r.end.y), r.end, Color("#0B1220"), 2.0)
				if grid.get_tile(gp + Vector2i(-1, 0)) == "VOID":
					draw_rect(Rect2(r.position.x, r.position.y, rim_w, ts), hull_pri)
					draw_rect(Rect2(r.position.x + rim_w, r.position.y, 2.5, ts), bevel_c)
					draw_line(r.position, Vector2(r.position.x, r.end.y), Color("#0B1220"), 2.0)
				if grid.get_tile(gp + Vector2i(1, 0)) == "VOID":
					draw_rect(Rect2(r.end.x - rim_w, r.position.y, rim_w, ts), hull_pri)
					draw_rect(Rect2(r.end.x - rim_w - 2.5, r.position.y, 2.5, ts), bevel_c)
					draw_line(Vector2(r.end.x, r.position.y), r.end, Color("#0B1220"), 2.0)

			# Secret compartment X-Ray overlay (toggled with H)
			if tt == "SECRET_WALL" and show_secret_overlay:
				draw_rect(r, Color(1.0, 0.24, 0.54, 0.28))
				draw_rect(r, Color("#FF3E8A"), false, 1.8)
			elif tt == "HIDDEN_HATCH" and show_secret_overlay:
				draw_rect(r.grow(-2), Color(0.95, 0.69, 0.2, 0.16))
				draw_rect(r.grow(-2), Color("#F2B134"), false, 1.5)
			elif tt == "SECRET_FLOOR" and show_secret_overlay:
				draw_rect(r.grow(-1), Color(1.0, 0.24, 0.54, 0.14))

			# Locked door badge
			if grid.is_door_locked(gp):
				draw_rect(r.grow(-2), Color(0.90, 0.22, 0.34, 0.26))
				draw_rect(r.grow(-2), Color("#E63956"), false, 2.0)

	# 3. External Mag-Clamp Hardpoints & Scan-Shadow Overlay (GDD Addendum 2.2!)
	if show_secret_overlay:
		for sgp in grid.get_scan_shadow_tiles():
			var sr := Rect2(Vector2(sgp.x * ts, sgp.y * ts) - half, Vector2(ts, ts))
			draw_rect(sr, Color(0.05, 0.25, 0.42, 0.16))

	for hp in grid.hardpoints.values():
		var hgp: Vector2i = hp["grid_pos"]
		var hr := Rect2(Vector2(hgp.x * ts, hgp.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr.grow(-2), Color(0.06, 0.12, 0.22, 0.78))
		draw_rect(hr.grow(-2), stripe, false, 1.8)
		draw_circle(hr.get_center(), 3.2, Color("#F2B134"))

	# 3b. Installed Interior & External Ship Modules (Dummy Tanks, Aux Reactors, Sensor Pods, Boosters, Turrets!)
	for mgp in grid.installed_modules.keys():
		var mid := str(grid.installed_modules[mgp])
		var mtex: Texture2D = _mod_tex.get(mid)
		var is_ext_mod := mid.begins_with("ext_")
		var mr := Rect2(Vector2(mgp.x * ts, mgp.y * ts) - half, Vector2(ts, ts))
		if is_ext_mod:
			mr = mr.grow(4.0)
		if mid == "ext_aux_thruster":
			var p := Vector2(mgp.x * ts, (mgp.y + 0.5) * ts) - half
			var fl := 20.0 + thrust_active * 28.0 + sin(_spark_anim * 34.0) * 4.0
			draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -6), p + Vector2(-fl, 0), p + Vector2(-4, 6)]), Color(canopy.r, canopy.g, canopy.b, 0.75))
		if mtex != null:
			draw_texture_rect(mtex, mr, false)

	# 4. Persistent Visible Damage (scorch marks, bullet holes, electrical sparks!)
	for dmg in grid.damage_map.values():
		var dgp: Vector2i = dmg["grid_pos"]
		var dc := grid.tile_to_local_center(dgp)
		var dtype := str(dmg.get("damage_type", "scorch_mark"))
		var sev := float(dmg.get("severity", 0.5))
		if dtype == "explosion_scorch" or dtype == "scorch_mark":
			draw_circle(dc, 12.0 * sev + 5.0, Color(0.05, 0.07, 0.11, 0.76))
			draw_arc(dc, 10.0 * sev + 4.0, 0.4, 5.2, 14, Color("#F2B134"), 1.3)
		elif dtype == "bullet_holes":
			for off in [Vector2(-6, -4), Vector2(4, -6), Vector2(-2, 5), Vector2(7, 3)]:
				draw_circle(dc + off, 2.6, Color("#0B1220"))
				draw_arc(dc + off, 3.3, 0, TAU, 8, Color("#DCE6F0"), 1.0)
		elif dtype == "console_spark":
			draw_circle(dc, 8.5, Color(0.06, 0.08, 0.14, 0.68))
			if int(_spark_anim * 8.0) % 2 == 0:
				draw_line(dc, dc + Vector2(10, -9), Color("#FFE066"), 2.0)
				draw_line(dc, dc + Vector2(-8, -10), Color("#22E3FF"), 1.6)
				draw_circle(dc, 3.2, Color("#FFFFFF"))

	# 5. Physical Cargo Crates & External Pods using REAL Transparent Cargo Sprites!
	for c in grid.cargo.values():
		if not str(c.get("carried_by", "")).is_empty():
			continue
		var cgp: Vector2i = c["grid_pos"]
		var iid := str(c["item_id"])
		var is_ext := bool(c.get("is_external", false))
		var cr := Rect2(Vector2(cgp.x * ts, cgp.y * ts) - half + Vector2(2, 2), Vector2(ts - 4, ts - 4))
		if is_ext:
			cr = cr.grow(4.0)
		var hidden_in_hatch := grid.get_tile(cgp) == "HIDDEN_HATCH"
		var mod := Color(1, 1, 1, 0.62 if hidden_in_hatch else 1.0)
		var ptex: Texture2D = _prop_tex.get(iid)
		if ptex != null:
			draw_texture_rect(ptex, cr, false, mod)
		else:
			draw_rect(cr, Color("#F2B134"))

	# 6. Dim lighting overlay when Room Lights are switched OFF!
	if grid.lights_off:
		for y in range(grid.height):
			for x in range(grid.width):
				if grid.get_tile(Vector2i(x, y)) != "VOID":
					var dr := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
					draw_rect(dr, Color(0.02, 0.05, 0.12, 0.46))

	# 7. Build-Mode Placement Preview Ghost OR Playtest Mouseover Highlight!
	if not build_module_id.is_empty() and grid.is_in_bounds(hover_tile):
		var chk := grid.can_place_module(build_module_id, hover_tile)
		var ok := bool(chk["ok"])
		var bcol := Color("#3CE89E") if ok else Color("#E63956")
		var br := Rect2(Vector2(hover_tile.x * ts, hover_tile.y * ts) - half, Vector2(ts, ts))
		draw_rect(br, Color(bcol.r, bcol.g, bcol.b, 0.26))
		var btex: Texture2D = _mod_tex.get(build_module_id)
		if btex != null:
			draw_texture_rect(btex, br, false, Color(1, 1, 1, 0.78 if ok else 0.35))
		draw_rect(br.grow(1.0), bcol, false, 2.4)
	elif grid.is_in_bounds(hover_tile) and grid.get_tile(hover_tile) != "VOID":
		var hr := Rect2(Vector2(hover_tile.x * ts, hover_tile.y * ts) - half, Vector2(ts, ts))
		var pulse := 0.20 + 0.10 * sin(_spark_anim * 6.0)
		draw_rect(hr, Color(hover_accent.r, hover_accent.g, hover_accent.b, pulse))
		draw_rect(hr.grow(1.0), hover_accent, false, 2.2)

	# 8. Drag-&-Drop Hover Highlight
	if not drag_cargo_uid.is_empty() and grid.is_in_bounds(drag_hover_tile):
		var hr := Rect2(Vector2(drag_hover_tile.x * ts, drag_hover_tile.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr, Color(0.13, 0.89, 1.0, 0.28))
		draw_rect(hr, Color("#22E3FF"), false, 2.4)

	# 9. Active Explosion / Head-Blast VFX Ring
	if _explosion_vfx_timer > 0.0:
		var t_inv := 1.0 - clampf(_explosion_vfx_timer / 1.6, 0.0, 1.0)
		draw_arc(_explosion_vfx_pos, 12.0 + t_inv * 48.0, 0, TAU, 32, Color(1.0, 0.82, 0.25, 1.0 - t_inv), 3.5)
		draw_circle(_explosion_vfx_pos, (1.0 - t_inv) * 24.0, Color(0.13, 0.89, 1.0, (1.0 - t_inv) * 0.45))

	# 10. Subtle Center-of-Mass (CoM) Crosshair
	if metrics.has("com_grid"):
		var com_g: Vector2 = metrics["com_grid"]
		var com_p := Vector2(com_g.x * ts, com_g.y * ts) - half
		draw_arc(com_p, 8.0, 0, TAU, 16, Color(0.24, 0.91, 0.62, 0.60), 1.4)
		draw_line(com_p + Vector2(-11, 0), com_p + Vector2(11, 0), Color(0.24, 0.91, 0.62, 0.60), 1.2)
		draw_line(com_p + Vector2(0, -11), com_p + Vector2(0, 11), Color(0.24, 0.91, 0.62, 0.60), 1.2)


func _pick_interior_tile_key(gp: Vector2i, tt: String) -> String:
	match tt:
		"WALL", "SECRET_WALL":
			var south_walk := grid.is_walkable_tile_type(grid.get_tile(gp + Vector2i(0, 1)))
			return "wall_z34_inner" if south_walk else "wall_inner"
		"FLOOR":
			return "floor_standard" if ((gp.x + gp.y) % 2 == 0) else "floor_alt"
		"ENGINE_FLOOR":
			return "floor_engine"
		"COCKPIT_HELM":
			return "cockpit_helm"
		"SECRET_FLOOR":
			return "floor_secret" if show_secret_overlay else "wall_inner"
		"HIDDEN_HATCH":
			return "hidden_hatch"
		"DOOR":
			return "door_locked" if grid.is_door_locked(gp) else "door_open"
		"AIRLOCK":
			return "airlock"
		"REACTOR":
			return "reactor"
		"THRUSTER":
			return "thruster"
		"CONSOLE":
			return "console"
		"PASSENGER_SEAT":
			return "passenger_seat"
		"BOT_DOCK":
			return "bot_dock"
		"ANIMAL_CAGE":
			return "animal_cage"
	return "floor_standard"


func _draw_exterior_nose_accents(canvas: CanvasItem, ts: float, half: Vector2, hull_pri: Color, stripe: Color, alpha_f: float) -> void:
	## Attaches sleek modular Nano Banana forward nose mandibles & thruster pods to the exterior perimeter
	## so ANY ship layout (including Kestrel-7 and future kitbashed ships!) reads as a real spaceship!
	var mandible_tex: Texture2D = _hull_tex.get("nose_mandible")
	var pod_tex: Texture2D = _hull_tex.get("thruster_pod")
	var mod := Color(1, 1, 1, alpha_f)

	# 1. Rear armored thruster nacelles on every THRUSTER tile
	if pod_tex != null:
		for y in range(grid.height):
			for x in range(grid.width):
				if grid.get_tile(Vector2i(x, y)) == "THRUSTER":
					var pr := Rect2(Vector2((x - 0.55) * ts, (y - 0.15) * ts) - half, Vector2(ts * 1.45, ts * 1.30))
					canvas.draw_texture_rect(pod_tex, pr, false, mod)

	# 2. Sleek twin forward nose mandibles flanking the cockpit bow (+X)
	if mandible_tex != null:
		var helm := grid.find_tile_of_type("COCKPIT_HELM")
		if helm != Vector2i(-1, -1):
			var bow_x := float(helm.x + 1)
			var upper_r := Rect2(Vector2(bow_x * ts, (float(helm.y) - 1.55) * ts) - half, Vector2(ts * 2.4, ts * 1.35))
			var lower_r := Rect2(Vector2(bow_x * ts, (float(helm.y) + 1.15) * ts) - half, Vector2(ts * 2.4, ts * 1.35))
			canvas.draw_texture_rect(mandible_tex, upper_r, false, mod)
			canvas.draw_texture_rect(mandible_tex, lower_r, false, mod)
	else:
		var a := Vector2(16 * ts, 7 * ts) - half
		canvas.draw_line(a, a + Vector2(ts * 4, 0), hull_pri.lerp(stripe, 0.5), 4.0)


func _draw_roof_hull() -> void:
	## Modular Exterior Armor Hull Renderer powered by our 15 Nano Banana Hull Tiles +
	## unified ship-wide `roof_holo_sweep.gdshader` (live livery + cyan scanline sweep)!
	var ts := float(grid.tile_size)
	var half := grid.get_grid_pixel_center()
	var spine_y := int(grid.height / 2)

	# 1. Rear thruster nacelles & forward twin mandibles (part of the same shaded roof canvas!)
	_draw_exterior_nose_accents(roof_layer, ts, half, Color.WHITE, Color("#22E3FF"), 1.0)

	# 2. Smooth 45-degree fairing wedges on concave hull steps for a sleek spaceship silhouette!
	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			if grid.get_tile(gp) != "VOID":
				continue
			var has_n := grid.get_tile(gp + Vector2i(0, -1)) != "VOID"
			var has_s := grid.get_tile(gp + Vector2i(0, 1)) != "VOID"
			var has_w := grid.get_tile(gp + Vector2i(-1, 0)) != "VOID"
			var has_e := grid.get_tile(gp + Vector2i(1, 0)) != "VOID"
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
			if has_s and has_e and not has_n and not has_w:
				_draw_hull_tile("corner_nw", r)
			elif has_s and has_w and not has_n and not has_e:
				_draw_hull_tile("corner_ne", r)
			elif has_n and has_e and not has_s and not has_w:
				_draw_hull_tile("corner_sw", r)
			elif has_n and has_w and not has_s and not has_e:
				_draw_hull_tile("corner_se", r)

	# 3. Main Autotiled Armored Hull Roof Plates (with 2x2 macro-panels on interior spans for sleek Style A spaceship plating!)
	var covered_macro: Dictionary = {}
	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			if covered_macro.has(gp):
				continue
			var tt := grid.get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
			var has_n := grid.get_tile(gp + Vector2i(0, -1)) != "VOID"
			var has_s := grid.get_tile(gp + Vector2i(0, 1)) != "VOID"
			var has_w := grid.get_tile(gp + Vector2i(-1, 0)) != "VOID"
			var has_e := grid.get_tile(gp + Vector2i(1, 0)) != "VOID"

			# Check if a 2x2 interior flat block fits cleanly (big cohesive armor plates instead of tiny 1x1 repetition!)
			if _is_interior_flat_hull(gp, spine_y) and _is_interior_flat_hull(gp + Vector2i(1, 0), spine_y) \
				and _is_interior_flat_hull(gp + Vector2i(0, 1), spine_y) and _is_interior_flat_hull(gp + Vector2i(1, 1), spine_y) \
				and not covered_macro.has(gp + Vector2i(1, 0)) and not covered_macro.has(gp + Vector2i(0, 1)) and not covered_macro.has(gp + Vector2i(1, 1)):
				_draw_hull_tile("flat", Rect2(r.position, Vector2(ts * 2.0, ts * 2.0)))
				covered_macro[gp] = true
				covered_macro[gp + Vector2i(1, 0)] = true
				covered_macro[gp + Vector2i(0, 1)] = true
				covered_macro[gp + Vector2i(1, 1)] = true
				continue

			var tile_key := "flat"
			if tt == "COCKPIT_HELM":
				tile_key = "flat"
			elif tt == "REACTOR" or tt == "ENGINE_FLOOR" or tt == "THRUSTER":
				tile_key = "engine_cowl"
			elif not has_n and not has_w:
				tile_key = "corner_nw"
			elif not has_n and not has_e:
				tile_key = "corner_ne"
			elif not has_s and not has_w:
				tile_key = "corner_sw"
			elif not has_s and not has_e:
				tile_key = "corner_se"
			elif not has_n:
				tile_key = "edge_n"
			elif not has_s:
				tile_key = "edge_s"
			elif not has_w:
				tile_key = "edge_w"
			elif not has_e:
				tile_key = "edge_e"
			elif y == spine_y:
				tile_key = "spine"

			_draw_hull_tile(tile_key, r)

	# 4. Prominent Sleek Armored Cockpit Canopy Glass spanning the helm bow!
	var helm := grid.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		var canopy_r := Rect2(Vector2((float(helm.x) - 0.6) * ts, (float(helm.y) - 0.35) * ts) - half, Vector2(ts * 2.8, ts * 2.1))
		_draw_hull_tile("canopy", canopy_r)

	# 5. External Hardpoint Attachments remain clearly visible mounted on the outer hull when zoomed out!
	for mgp in grid.installed_modules.keys():
		var mid := str(grid.installed_modules[mgp])
		if mid.begins_with("ext_"):
			var mtex: Texture2D = _mod_tex.get(mid)
			if mtex != null:
				var er := Rect2(Vector2(mgp.x * ts, mgp.y * ts) - half, Vector2(ts, ts)).grow(5.0)
				roof_layer.draw_texture_rect(mtex, er, false)


func _is_interior_flat_hull(gp: Vector2i, spine_y: int) -> bool:
	var tt := grid.get_tile(gp)
	if tt == "VOID" or tt in ["REACTOR", "ENGINE_FLOOR", "THRUSTER", "COCKPIT_HELM"]:
		return false
	if gp.y == spine_y:
		return false
	return not _has_void_neighbor(gp)


func _draw_hull_tile(key: String, r: Rect2) -> void:
	var tex: Texture2D = _hull_tex.get(key)
	if tex != null:
		roof_layer.draw_texture_rect(tex, r, false)
	else:
		roof_layer.draw_rect(r, Color("#DCE6F0"))


func _has_void_neighbor(gp: Vector2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if grid.get_tile(gp + d) == "VOID":
			return true
	return false
