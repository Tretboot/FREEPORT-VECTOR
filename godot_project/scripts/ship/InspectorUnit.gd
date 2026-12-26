class_name InspectorUnit
extends Node2D
## Milestone 2 Physical Customs Inspector AI (Contraband Police x Prison Architect):
##   - Boards at Airlock & runs Exterior Volume Check (hidden_void_ratio > 15% -> suspicion spike!)
##   - Walks real A* room patrol with visible glowing amber Vision Cone (45% shorter when Room Lights OFF!)
##   - Tracks live Inspection Progress (0-100%) and Suspicion (0-100%)
##   - Legal Deck Cargo time-dilution + Crowd-Cover passenger ID checks
##   - Decoy Compartment ("Reumütiges Geständnis" dialog) -> small fine, instant 100% pass!
##   - Reacts to all 3 Chaos Distractions (Exploding-Head Bot, Short-Circuit Fire, Rost-Marder chase + Tip!)
##   - Reacts to False Alarm & Inertial Dampener Jolt (1x/2x/3x escalation!)
##   - Opens 7-Second Tactical Bribe / Emergency Window before arrest!

enum State { IDLE, PATROLLING, SCANNING, STUMBLED, DISTRACTED, CHASING_MARDER, EMERGENCY_WINDOW, LEAVING }

var grid_data: ShipGridData
var ship_entity: Node2D
var inspector_name: String = "Insp. Varek (CPC-Zoll)"
var state: State = State.IDLE
var current_tile: Vector2i = Vector2i(11, 10)
var facing_angle: float = -PI * 0.5
var move_speed: float = 82.0

var progress_pct: float = 0.0
var suspicion_pct: float = 0.0
var _path_world: Array[Vector2] = []
var _waypoints: Array[Vector2i] = []
var _waypoint_idx: int = 0
var _state_timer: float = 0.0
var _scan_target_label: String = ""
var _emergency_reason: String = ""
var _decoy_already_offered: bool = false
var _marder_caught_once: bool = false
var _bubble_text: String = ""
var _bubble_timer: float = 0.0
var _bob_phase: float = 0.0
var _flashlight: PointLight2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	visible = false
	z_index = 14


func setup_flashlight(radial_tex: Texture2D) -> void:
	if _flashlight != null and is_instance_valid(_flashlight):
		return
	_flashlight = PointLight2D.new()
	_flashlight.name = "InspectorFlashlight"
	_flashlight.texture = radial_tex
	_flashlight.color = Color("#FFE2A8")
	_flashlight.energy = 0.95
	_flashlight.texture_scale = 1.65
	_flashlight.range_z_min = -10
	_flashlight.range_z_max = 20
	_flashlight.enabled = false
	add_child(_flashlight)


func start_inspection(p_grid: ShipGridData, p_ship: Node2D) -> void:
	grid_data = p_grid
	ship_entity = p_ship
	visible = true
	progress_pct = 0.0
	suspicion_pct = maxf(0.0, GameState.get_captain_customs_heat() * 100.0 - float(GameState.captain.get("skills", {}).get("subterfuge", 2)) * 2.0)
	_decoy_already_offered = false
	_marder_caught_once = false
	grid_data.dampener_abuse_count = 0

	var airlock := grid_data.find_tile_of_type("AIRLOCK")
	if airlock == Vector2i(-1, -1):
		airlock = Vector2i(11, 10)
	current_tile = airlock
	position = grid_data.tile_to_local_center(airlock)

	# 1. Exterior Volume Check ("Warum ist das Schiff innen so klein?")
	var m := grid_data.compute_metrics()
	var void_ratio := float(m.get("hidden_void_ratio", 0.0))
	var void_warn := void_ratio > 0.15
	if void_warn:
		suspicion_pct = minf(90.0, suspicion_pct + 28.0)
		show_bubble("Bauplan-Abweichung! %.0f%% Hohlraum!" % (void_ratio * 100.0), 4.5)
		EventBus.log_message.emit("ZOLL", "VOLUMEN-ALARM: %.1f%% unerklärter Hohlraum (>15%%)! +28%% Verdacht!" % (void_ratio * 100.0))
	else:
		show_bubble("Routine-Kontrolle! Fracht & Ausweise zeigen.", 4.0)
		EventBus.log_message.emit("ZOLL", "%s betritt das Schiff. Volumen-Check OK (%.1f%% <= 15%%)." % [inspector_name, void_ratio * 100.0])

	_build_inspection_route()
	state = State.PATROLLING
	EventBus.inspection_started.emit(inspector_name, void_warn)
	EventBus.inspection_updated.emit(progress_pct, suspicion_pct, "Zöllner betritt Deck")
	_advance_to_next_waypoint()
	queue_redraw()


func _build_inspection_route() -> void:
	_waypoints.clear()
	_waypoint_idx = 0
	# Route visits: Passenger Cabin -> Central Cargo Hold -> Decoy/Exposed Crates -> Engine Room -> Cockpit
	var candidates: Array[Vector2i] = []
	for ttype in ["PASSENGER_SEAT", "CONSOLE", "HIDDEN_HATCH", "BOT_DOCK", "COCKPIT_HELM"]:
		var tiles := grid_data.find_all_tiles_of_type(ttype)
		if not tiles.is_empty():
			candidates.append(tiles[0])
	# Also add visible cargo crate locations (legal deck cargo dilutes inspection time!)
	for c in grid_data.cargo.values():
		if not bool(c.get("is_external", false)):
			var gp: Vector2i = c["grid_pos"]
			var tt := grid_data.get_tile(gp)
			if tt != "SECRET_FLOOR" and not (gp in candidates):
				candidates.append(gp)
	_waypoints = candidates


func _advance_to_next_waypoint() -> void:
	if _waypoints.is_empty():
		return
	var target := _waypoints[_waypoint_idx % _waypoints.size()]
	_waypoint_idx += 1
	var tile_path := grid_data.find_path_tiles(current_tile, target)
	_path_world.clear()
	for i in range(1, tile_path.size()):
		_path_world.append(grid_data.tile_to_local_center(tile_path[i]))


func show_bubble(txt: String, dur: float = 3.5) -> void:
	_bubble_text = txt
	_bubble_timer = dur
	queue_redraw()


func is_active() -> bool:
	return visible and state != State.IDLE


func apply_dampener_jolt(abuse_count: int) -> void:
	if not is_active() or state == State.LEAVING:
		return
	state = State.STUMBLED
	_state_timer = 3.8
	_path_world.clear()
	if abuse_count == 1:
		suspicion_pct = minf(99.0, suspicion_pct + 10.0)
		show_bubble("AARGH! Reparieren Sie endlich Ihre Dämpfer!", 3.8)
		EventBus.log_message.emit("ZOLL", "Trägheitsdämpfer-Ruckler (1/3): Scan abgebrochen! +10% Verdacht.")
	elif abuse_count == 2:
		suspicion_pct = minf(99.0, suspicion_pct + 35.0)
		show_bubble("ZWEIMAL?! Das war Absicht! Zeigen Sie das Cockpit!", 4.2)
		EventBus.log_message.emit("ZOLL", "Trägheitsdämpfer-Ruckler (2/3): Zöllner extrem misstrauisch (+35% Verdacht)!")
		var helm := grid_data.find_tile_of_type("COCKPIT_HELM")
		if helm != Vector2i(-1, -1):
			_waypoints.insert(_waypoint_idx, helm)
	else:
		suspicion_pct = 100.0
		GameState.wanted_stars = maxi(GameState.wanted_stars, 2)
		show_bubble("GENUG!! WAFFE RAUS — FESTNAHME!!", 4.5)
		_open_emergency_window("3× Trägheitsdämpfer-Sabotage (Zöllner aggro!)")
	EventBus.inspection_updated.emit(progress_pct, suspicion_pct, "Zöllner gestolpert!")
	queue_redraw()


func apply_distraction(kind: String, target_gp: Vector2i) -> void:
	if not is_active() or state == State.LEAVING or state == State.EMERGENCY_WINDOW:
		return
	if kind == "EXPLODING_HEAD":
		state = State.DISTRACTED
		_state_timer = 10.0
		_path_world.clear()
		show_bubble("WAS ZUM—?! DER KOPF IST GEPLATZT!!", 4.5)
		EventBus.log_message.emit("ABLENKUNG", "Explosionskopf-Bot! Zöllner 10s geschockt abgelenkt, Timer läuft weiter!")
	elif kind == "SHORT_CIRCUIT_FIRE" or kind == "FALSE_ALARM":
		state = State.DISTRACTED
		_state_timer = 8.0
		var tile_path := grid_data.find_path_tiles(current_tile, target_gp)
		_path_world.clear()
		for i in range(1, tile_path.size()):
			_path_world.append(grid_data.tile_to_local_center(tile_path[i]))
		show_bubble("Moment — was funkt denn da?!", 3.8)
		EventBus.log_message.emit("ABLENKUNG", "Zöllner läuft zum Störfall/Fehlalarm (8s abgelenkt).")
	elif kind == "ROST_MARDER":
		state = State.CHASING_MARDER
		_state_timer = 9.0
		show_bubble("HALT! Ein Rost-Marder?! Komm her, Kleiner!", 4.2)
		EventBus.log_message.emit("ABLENKUNG", "Rost-Marder frei! Zöllner hilft reflexartig beim Einfangen...")
	queue_redraw()


func resolve_decoy_confession(confess: bool, fine_credits: int) -> void:
	if confess and GameState.credits >= fine_credits:
		GameState.credits -= fine_credits
		progress_pct = 100.0
		show_bubble("Na gut, Bußgeld bezahlt. Gute Weiterreise!", 3.5)
		EventBus.log_message.emit("KÖDER", "Reumütiges Geständnis (-%d Cr)! Zöllner gibt sich zufrieden -> Inspektion BESTANDEN!" % fine_credits)
		_finish_inspection(true, "Inspektion über Köder-Geständnis bestanden (-%d Cr)." % fine_credits)
	else:
		suspicion_pct = minf(100.0, suspicion_pct + 20.0)
		show_bubble("Dann schaue ich halt noch genauer hin...", 3.5)
		state = State.PATROLLING
		_advance_to_next_waypoint()


func resolve_marder_tip(give_tip: bool, tip_credits: int) -> void:
	if give_tip and GameState.credits >= tip_credits:
		GameState.credits -= tip_credits
		var cha := int(GameState.captain.get("skills", {}).get("charisma", 2))
		var sus_drop := 25.0 + float(cha) * 1.5
		suspicion_pct = maxf(0.0, suspicion_pct - sus_drop)
		progress_pct = minf(100.0, progress_pct + 20.0)
		show_bubble("Haha, danke fürs Trinkgeld! Echt putziges Tier.", 3.8)
		EventBus.log_message.emit("TRINKGELD", "Rost-Marder-Bonus (-%d Cr): -%.0f%% Verdacht, +20%% Fortschritt!" % [tip_credits, sus_drop])
	else:
		progress_pct = minf(100.0, progress_pct + 10.0)
		show_bubble("Puh, wieder im Käfig. Weiter im Text.", 3.2)
	state = State.PATROLLING
	if progress_pct >= 100.0:
		_finish_inspection(true, "Zoll-Inspektion erfolgreich bestanden!")
	else:
		_advance_to_next_waypoint()


func resolve_emergency_choice(action: String) -> void:
	if state != State.EMERGENCY_WINDOW:
		return
	var cha := int(GameState.captain.get("skills", {}).get("charisma", 2))
	var bribe_cost := maxi(250, roundi(1000.0 * (1.0 - float(cha) * 0.04)))
	var bribe_chance := clampf(0.42 + float(cha) * 0.06, 0.25, 0.92)

	if action == "BRIBE":
		if GameState.credits < bribe_cost:
			EventBus.log_message.emit("ZOLL", "Nicht genug Credits für Bestechung!")
			return
		GameState.credits -= bribe_cost
		if _rng.randf() <= bribe_chance:
			show_bubble("Hm... die Akte sieht plötzlich sauber aus.", 3.8)
			_finish_inspection(true, "Bestechung erfolgreich (-%d Cr)! Zöllner zieht ab." % bribe_cost)
		else:
			GameState.wanted_stars = maxi(GameState.wanted_stars, 2)
			show_bubble("BESTECHUNGSVERSUCH?! FAHNDUNG AUSGELÖST!", 4.0)
			_finish_inspection(false, "Bestechung gescheitert! +2 Fahndungssterne!")
	elif action == "DAMPENER_ESCAPE":
		grid_data.dampener_abuse_count += 1
		state = State.STUMBLED
		_state_timer = 4.0
		suspicion_pct = minf(92.0, suspicion_pct - 15.0)
		show_bubble("WOOOA— *KRACHT GEGEN SCHOTT*", 3.8)
		EventBus.log_message.emit("NOTFALL", "Schub-Trick im letzten Moment! Zöllner taumelt — schnell verstecken!")
	else:
		# EMERGENCY_UNDOCK
		GameState.wanted_stars = maxi(GameState.wanted_stars, 2)
		_finish_inspection(false, "Notsprengung der Andockklammern! Flucht mit 2 Fahndungssternen!")


func _open_emergency_window(reason: String) -> void:
	if state == State.EMERGENCY_WINDOW or state == State.LEAVING:
		return
	state = State.EMERGENCY_WINDOW
	_state_timer = 7.0
	_emergency_reason = reason
	_path_world.clear()
	var cha := int(GameState.captain.get("skills", {}).get("charisma", 2))
	var bribe_cost := maxi(250, roundi(1000.0 * (1.0 - float(cha) * 0.04)))
	var bribe_chance := clampf(0.42 + float(cha) * 0.06, 0.25, 0.92)
	EventBus.inspection_emergency_window.emit(reason, _state_timer, bribe_cost, bribe_chance)


func _finish_inspection(passed: bool, summary: String) -> void:
	state = State.LEAVING
	var airlock := grid_data.find_tile_of_type("AIRLOCK")
	if airlock != Vector2i(-1, -1):
		var tp := grid_data.find_path_tiles(current_tile, airlock)
		_path_world.clear()
		for i in range(1, tp.size()):
			_path_world.append(grid_data.tile_to_local_center(tp[i]))
	EventBus.inspection_updated.emit(100.0 if passed else progress_pct, suspicion_pct, summary)
	EventBus.inspection_finished.emit(passed, summary)
	EventBus.log_message.emit("ZOLL", summary)


func _process(delta: float) -> void:
	if _flashlight != null and is_instance_valid(_flashlight):
		var fl_on := visible and state != State.IDLE
		_flashlight.enabled = fl_on
		if fl_on and grid_data != null:
			_flashlight.position = Vector2(36.0, 0.0).rotated(facing_angle)
			_flashlight.energy = 1.45 if grid_data.lights_off else 0.72
			_flashlight.color = Color("#FF6B7E") if suspicion_pct >= 65.0 else Color("#FFE3A8")
	if not visible or state == State.IDLE or GameState.game_paused:
		return

	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer <= 0.0:
			_bubble_text = ""

	# Passive inspection timer ticks smoothly (even during Exploding-Head distraction!)
	if state in [State.PATROLLING, State.SCANNING, State.DISTRACTED]:
		var legal_crates := int(grid_data.compute_metrics().get("legal_cargo", 0))
		# Legal deck cargo stretches inspection duration slightly while ticking progress cleanly
		var base_duration := 44.0 + float(legal_crates) * 2.5
		progress_pct = minf(100.0, progress_pct + (100.0 / base_duration) * delta)
		if progress_pct >= 100.0:
			_finish_inspection(true, "Routine-Inspektion abgeschlossen — keine Verstöße gefunden!")
			queue_redraw()
			return

	if state == State.EMERGENCY_WINDOW:
		_state_timer -= delta
		if _state_timer <= 0.0:
			GameState.wanted_stars = maxi(GameState.wanted_stars, 2)
			_finish_inspection(false, "7-Sekunden-Fenster abgelaufen! Fracht beschlagnahmt (+2 Sterne)!")
		queue_redraw()
		return

	if state == State.STUMBLED:
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = State.PATROLLING
			_advance_to_next_waypoint()
		queue_redraw()
		return

	if state == State.DISTRACTED:
		_move_along_path(delta)
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = State.PATROLLING
			show_bubble("Zurück zur Inspektion...", 2.4)
			_advance_to_next_waypoint()
		EventBus.inspection_updated.emit(progress_pct, suspicion_pct, "Abgelenkt (%.0fs)" % maxf(0.0, _state_timer))
		queue_redraw()
		return

	if state == State.CHASING_MARDER:
		_step_chase_marder(delta)
		queue_redraw()
		return

	if state == State.LEAVING:
		_move_along_path(delta)
		if _path_world.is_empty():
			visible = false
			state = State.IDLE
		queue_redraw()
		return

	# Normal PATROLLING & SCANNING
	if not _path_world.is_empty():
		_move_along_path(delta)
		_scan_vision_cone(delta)
		EventBus.inspection_updated.emit(progress_pct, suspicion_pct, "Durchsucht Schiff...")
	else:
		if state == State.PATROLLING:
			state = State.SCANNING
			var sub := int(GameState.captain.get("skills", {}).get("subterfuge", 2))
			_state_timer = 2.4 + float(sub) * 0.25
			_inspect_current_tile_start()
		elif state == State.SCANNING:
			_state_timer -= delta
			_scan_vision_cone(delta)
			EventBus.inspection_updated.emit(progress_pct, suspicion_pct, _scan_target_label)
			if _state_timer <= 0.0:
				_inspect_current_tile_finish()
				if state == State.SCANNING:
					state = State.PATROLLING
					_advance_to_next_waypoint()

	queue_redraw()


func _move_along_path(delta: float) -> void:
	if _path_world.is_empty():
		return
	var next_pt: Vector2 = _path_world[0]
	var dir := next_pt - position
	if dir.length() > 1.0:
		facing_angle = lerp_angle(facing_angle, dir.angle(), clampf(delta * 10.0, 0.0, 1.0))
	position = position.move_toward(next_pt, move_speed * delta)
	_bob_phase += delta * 12.0
	current_tile = grid_data.local_to_tile(position)
	if position.distance_to(next_pt) < 2.5:
		position = next_pt
		_path_world.remove_at(0)
		current_tile = grid_data.local_to_tile(position)


func _step_chase_marder(delta: float) -> void:
	var marder: CrewUnit = null
	if ship_entity != null and ship_entity.has_method("get_active_critter"):
		marder = ship_entity.get_active_critter()
	if marder == null or not is_instance_valid(marder):
		state = State.PATROLLING
		_advance_to_next_waypoint()
		return

	var to_m := marder.position - position
	facing_angle = lerp_angle(facing_angle, to_m.angle(), clampf(delta * 12.0, 0.0, 1.0))
	position = position.move_toward(marder.position, (move_speed * 1.38) * delta)
	_bob_phase += delta * 16.0
	current_tile = grid_data.local_to_tile(position)
	_state_timer -= delta

	if position.distance_to(marder.position) < 26.0 or _state_timer <= 0.0:
		if not _marder_caught_once:
			_marder_caught_once = true
			if ship_entity.has_method("recapture_critter"):
				ship_entity.recapture_critter()
			show_bubble("Hab den kleinen Ausreißer erwischt!", 4.0)
			EventBus.inspection_marder_caught.emit(120)
		state = State.DISTRACTED
		_state_timer = 2.0


func _scan_vision_cone(delta: float) -> void:
	var cone_range := 66.0 if grid_data.lights_off else 120.0
	var cam_mult := 0.70 if grid_data.cameras_looped else 1.0

	# Check exposed contraband crates inside vision cone!
	for c in grid_data.cargo.values():
		if bool(c.get("is_external", false)):
			continue
		var gp: Vector2i = c["grid_pos"]
		var tt := grid_data.get_tile(gp)
		if tt == "SECRET_FLOOR" or tt == "HIDDEN_HATCH":
			continue
		var item_def := DataRegistry.get_by_id("items", str(c["item_id"]))
		if not bool(item_def.get("illegal", false)):
			continue
		var cpos := grid_data.tile_to_local_center(gp)
		var vec := cpos - position
		if vec.length() <= cone_range and absf(angle_difference(facing_angle, vec.angle())) <= 0.65:
			if bool(item_def.get("decoy", false)) and not _decoy_already_offered:
				_decoy_already_offered = true
				show_bubble("Aha! Unversteuerter Fusel hier offen?!", 4.0)
				EventBus.inspection_decoy_found.emit(str(item_def.get("name", "Köder-Ware")), 280)
				return
			elif not bool(item_def.get("decoy", false)):
				suspicion_pct = minf(100.0, suspicion_pct + 32.0 * cam_mult * delta)
				if suspicion_pct >= 100.0:
					show_bubble("SCHMUGGELWARE ENTDECKT!!", 4.0)
					_open_emergency_window("Offene Schmuggelware (%s) gesichtet!" % str(item_def.get("name", "Konterbande")))
					return


func _inspect_current_tile_start() -> void:
	var tt := grid_data.get_tile(current_tile)
	var crate := grid_data.get_cargo_at(current_tile)
	if not crate.is_empty():
		var item_def := DataRegistry.get_by_id("items", str(crate["item_id"]))
		_scan_target_label = "Prüft Fracht: %s" % str(item_def.get("name", "Kiste"))
		show_bubble("Scanne %s..." % str(item_def.get("short_code", "Kiste")), 2.0)
	elif tt == "PASSENGER_SEAT":
		_scan_target_label = "Prüft Passagier-Ausweise (Crowd-Cover)..."
		show_bubble("Ausweise bitte, meine Herrschaften!", 2.4)
	else:
		_scan_target_label = "Scannt Sektor (%d, %d)..." % [current_tile.x, current_tile.y]


func _inspect_current_tile_finish() -> void:
	var tt := grid_data.get_tile(current_tile)
	# Crowd-Cover Passenger ID Check!
	if tt == "PASSENGER_SEAT" and ship_entity != null:
		var passengers: Array = []
		for u in ship_entity.units:
			if u.kind == CrewUnit.Kind.PASSENGER and not u.id_checked:
				passengers.append(u)
		if not passengers.is_empty():
			# Pick ONE random passenger to ID-check -> more harmless passengers = stronger Crowd-Cover!
			var chosen: CrewUnit = passengers[_rng.randi_range(0, passengers.size() - 1)]
			chosen.id_checked = true
			if chosen.is_wanted_vip:
				var chance_label := "1/%d" % passengers.size()
				show_bubble("MOMENT! %s steht auf der Fahndungsliste!" % chosen.display_name, 4.5)
				EventBus.log_message.emit("ZOLL", "VIP-Ausweis geprüft (%s Chance bei Crowd-Cover)!" % chance_label)
				suspicion_pct = 100.0
				_open_emergency_window("Gesuchte Kurierin (VIP) bei Ausweis-Check enttarnt!")
				return
			else:
				chosen.show_bubble("Hier mein Ticket, Officer.", 2.4)
				EventBus.log_message.emit("CROWD-COVER", "Zöllner prüfte harmlosen Gast (%s) — VIP unentdeckt!" % chosen.display_name)
	# Deep check on Hidden Hatch only if suspicion is already high (> 65%)
	if tt == "HIDDEN_HATCH" and suspicion_pct >= 65.0:
		var c := grid_data.get_cargo_at(current_tile)
		if not c.is_empty():
			var item_def := DataRegistry.get_by_id("items", str(c["item_id"]))
			if bool(item_def.get("illegal", false)):
				show_bubble("Ein Doppelboden?! Aufmachen!", 4.0)
				_open_emergency_window("Doppelboden bei hohem Verdacht entdeckt!")


func _draw() -> void:
	if not visible:
		return

	# Glowing Amber Vision Cone (shrinks 45% when Room Lights OFF!)
	if state in [State.PATROLLING, State.SCANNING]:
		var cone_len := 66.0 if grid_data.lights_off else 120.0
		var half_fov := 0.55 if grid_data.lights_off else 0.65
		var pts := PackedVector2Array([
			Vector2.ZERO,
			Vector2(cone_len, 0).rotated(facing_angle - half_fov),
			Vector2(cone_len, 0).rotated(facing_angle),
			Vector2(cone_len, 0).rotated(facing_angle + half_fov),
		])
		var cone_col := Color(0.95, 0.69, 0.2, 0.28) if suspicion_pct < 60.0 else Color(0.90, 0.22, 0.34, 0.30)
		draw_colored_polygon(pts, cone_col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[3], pts[0]]), Color(cone_col.r, cone_col.g, cone_col.b, 0.7), 1.4)

	var bob := sin(_bob_phase) * 1.4 if not _path_world.is_empty() else 0.0
	var wobble := sin(_state_timer * 18.0) * 0.45 if state == State.STUMBLED else 0.0
	if absf(wobble) > 0.01:
		draw_set_transform(Vector2.ZERO, wobble, Vector2.ONE)
	PortraitRenderer.draw_topdown_wusel(self, Vector2(0, bob), 1.08, {"wusel_key": "inspector"})
	if absf(wobble) > 0.01:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Badge ring
	var ring_col := Color("#E63956") if state == State.EMERGENCY_WINDOW else (Color("#22E3FF") if state == State.DISTRACTED else Color("#F2B134"))
	draw_arc(Vector2.ZERO, 18.0, 0, TAU, 24, ring_col, 2.2)

	var font := UiThemeFactory.get_mono_font()
	draw_string(font, Vector2(-36, 25), "ZOLL-INSPEKTOR", HORIZONTAL_ALIGNMENT_CENTER, 72, 9, Color("#F2B134"))

	if not _bubble_text.is_empty():
		var tw := minf(260.0, float(_bubble_text.length()) * 6.5 + 18.0)
		var br := Rect2(-tw * 0.5, -46.0, tw, 22.0)
		draw_rect(br, Color(0.08, 0.06, 0.14, 0.95))
		draw_rect(br, ring_col, false, 1.5)
		draw_string(font, Vector2(br.position.x + 8, br.position.y + 15), _bubble_text, HORIZONTAL_ALIGNMENT_LEFT, int(tw - 12), 10, Color("#FFF3D1"))
