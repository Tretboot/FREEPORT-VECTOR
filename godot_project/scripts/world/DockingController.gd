class_name DockingController
extends Node2D
## Milestone 3 Sector Docking & Security Core.
##
## Manuelles Ports-of-Call-Andocken mit glasklarer 3-Werte-Telemetrie (BRG / VCRS / VREL),
## Zero-Overshoot-RCS-Bremse (exaktes Impuls-Clamping statt Schwingen), weicher
## Mag-Clamp-Fangzone ("Soft Capture"), Cold-Coast-Schleichanflug (Transponder AUS +
## kein Schub = 35% Sensor-Signatur) sowie Tug-Schlepper mit PD-Regler (Pre-Staging-Punkt
## vor der Schleuse, danach axialer Einzug) + Schnell-Überspringen ([X]).
## Dazu: Patrouillen-Verfolgung (Transponder AUS im Sichtkegel -> Abfang/Inspektion),
## Zero-Docking-Jettison-Drift-Pods mit Scan-Schatten & Bergung, Prox-Alarm & Zonen-Musik.
##
## Physik-Hinweis: Godot-4.7 hat einen Bug bei get_velocity_at_local_position() mit
## benutzerdefiniertem CoM — wir berechnen die Kragen-Geschwindigkeit daher selbst:
##   collar_vel = drift_vel + (-omega * r.y, omega * r.x)   (r = Kragen - Zentrums-Position)

const STATE_FREE_FLIGHT := "FREE_FLIGHT"
const STATE_MANEUVER := "DOCKING_MANEUVER"
const STATE_CAPTURED := "CAPTURED"
const STATE_DOCKED := "DOCKED"
const STATE_TUG := "TUG_ACTIVE"
const STATE_UNDOCKING := "UNDOCKING"

const COLLAR_RING_TEX := "res://assets/sprites/sector/docking_collar_ring.png"
const TUG_TEX := "res://assets/sprites/sector/tugboat_drone.png"
const BASE_CAPTURE_ANGLE_DEG := 15.0
const RCS_BRAKE_ACCEL := 130.0
const TUG_KP := 1.7
const TUG_KD := 2.0
const TUG_A_MAX := 175.0
const TUG_FINAL_SPEED := 13.0
const POD_RETRIEVE_RANGE := 95.0
const POD_RETRIEVE_MAX_SPEED := 30.0
const INTERCEPT_RANGE := 150.0
const INTERCEPT_COOLDOWN := 25.0

var ship: ShipEntity = null
var contacts: Array = []
var state: String = STATE_FREE_FLIGHT
var target_loc: Dictionary = {}
var telemetry: Dictionary = {}
var prox_alarm_enabled: bool = true

var _hud: DockingHudOverlay = null
var _collar_tex: Texture2D = null
var _tug_tex: Texture2D = null
var _pods: Array[DriftCargoPod] = []
var _patrols: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _capture_t: float = 0.0
var _capture_from: Vector2 = Vector2.ZERO
var _capture_rot_from: float = 0.0
var _capture_impact_speed: float = 0.0
var _capture_angle_err: float = 0.0
var _undock_t: float = 0.0
var _undock_push: Vector2 = Vector2.ZERO
var _brake_timer: float = 0.0
var _impact_cooldown: float = 0.0
var _prox_timer: float = 0.0
var _current_zone_id: String = ""
var _tug_phase: int = 1
var _tug_pos: Vector2 = Vector2.ZERO
var _pursuit_active: bool = false
var combat: PatrolCombat = null


func setup(p_ship: ShipEntity, p_contacts: Array) -> void:
	ship = p_ship
	contacts = p_contacts
	_rng.randomize()
	_collar_tex = PortraitRenderer.load_tex(COLLAR_RING_TEX)
	_tug_tex = PortraitRenderer.load_tex(TUG_TEX)
	_build_patrol_contacts()
	_hud = DockingHudOverlay.new()
	_hud.name = "DockingHud"
	add_child(_hud)
	_hud.bind(self)
	combat = PatrolCombat.new()
	combat.name = "PatrolCombat"
	add_child(combat)
	combat.setup(self)
	EventBus.external_pod_jettisoned.connect(_on_external_pod_jettisoned)
	EventBus.inspection_finished.connect(_on_inspection_finished_for_patrols)


func set_initial_docked(loc_id: String) -> void:
	## Stille Synchronisation, wenn die Scene bereits angedockt startet (M2-Verhalten).
	target_loc = DataRegistry.get_by_id("locations", loc_id)
	state = STATE_DOCKED
	if _hud != null:
		_hud.refresh_state()
	# M3.5: DOCKED-Zustand für Audio-Director & HUD-Bridges melden (Lounge-Musik im Hub).
	EventBus.docking_state_changed.emit(STATE_DOCKED, loc_id)


# ---------------------------------------------------------------------------
# Patrols (aus factions.json)
# ---------------------------------------------------------------------------

func _build_patrol_contacts() -> void:
	for route in DataRegistry.get_list("factions", "patrol_routes"):
		var fac := DataRegistry.get_by_id("factions", str(route.get("faction_id", "")))
		var wps: Array = route.get("waypoints", [])
		if wps.size() < 2:
			continue
		var cone: Dictionary = route.get("cone", {})
		var first: Array = wps[0]
		var second: Array = wps[1]
		var heading := (Vector2(float(second[0]), float(second[1])) - Vector2(float(first[0]), float(first[1]))).angle()
		var entry := {
			"name": str(route.get("name", "PATROUILLE")),
			"pos": Vector2(float(first[0]), float(first[1])),
			"type": "patrol",
			"tex_key": str(fac.get("sprite_key", "patrol_corvette")),
			"size": 162.0,
			"color": str(fac.get("color", "#E63956")),
			"profile_m": float(fac.get("sensor_profile_m", 800.0)),
			"angle": heading,
			"route": route,
			"faction_id": str(fac.get("id", "")),
			"disposition": str(fac.get("disposition", "lawful")),
			"wp_idx": 1,
			"cone_range": float(cone.get("range_m", 360.0)),
			"cone_half": deg_to_rad(float(cone.get("half_angle_deg", 20.0))),
			"scan_strength": float(cone.get("scan_strength", 0.7)),
			"scan_progress": 0.0,
			"id_log_cooldown": 0.0,
			"pursuit": false,
			"pursuit_escape_timer": 0.0,
			"inspect_cooldown": 0.0,
			"decoy_slow_timer": 0.0,
		}
		_patrols.append(entry)
		contacts.append(entry)


func _step_patrols(delta: float) -> void:
	if ship == null:
		return
	var ship_pos := ship.global_position
	var ship_docked := (state == STATE_DOCKED or state == STATE_UNDOCKING)
	for p in _patrols:
		p["id_log_cooldown"] = maxf(0.0, float(p["id_log_cooldown"]) - delta)
		p["inspect_cooldown"] = maxf(0.0, float(p["inspect_cooldown"]) - delta)
		p["decoy_slow_timer"] = maxf(0.0, float(p["decoy_slow_timer"]) - delta)
		var pos: Vector2 = p["pos"]
		var heading: float = p["angle"]

		if bool(p["pursuit"]):
			# Abfang-Flug: direkt auf das Spielerschiff zu, schneller als die Route.
			var to_ship := ship_pos - pos
			var dist_ship := to_ship.length()
			var desired := to_ship.angle() if dist_ship > 4.0 else heading
			heading = lerp_angle(heading, desired, clampf(delta * 2.4, 0.0, 1.0))
			var chase_speed := float(p["route"].get("speed_ms", 50.0)) * 1.55
			if dist_ship < 180.0:
				chase_speed *= 0.15 # Loitern neben dem Ziel während der Warnschuss-Sequenz (nicht rammen!)
			pos += Vector2.RIGHT.rotated(heading) * chase_speed * delta
			if ship_docked:
				_end_pursuit(p, "Ziel angedockt — Patrouille kehrt zur Route zurück.")
			elif dist_ship > float(p["cone_range"]) * 1.7:
				p["pursuit_escape_timer"] = float(p["pursuit_escape_timer"]) + delta
				if float(p["pursuit_escape_timer"]) > 8.0:
					_end_pursuit(p, "Kontakt entsorgt — Verfolgung eingestellt.")
			else:
				p["pursuit_escape_timer"] = 0.0
			if dist_ship <= INTERCEPT_RANGE and float(p["inspect_cooldown"]) <= 0.0 and not ship_docked:
				p["inspect_cooldown"] = INTERCEPT_COOLDOWN
				if combat != null:
					# M3.5: Warnschuss-/Unterdrückungs-Sequenz (Lichtshow) vor der Inspektion.
					combat.begin_intercept(p)
				else:
					EventBus.log_message.emit("ZOLL", "%s: \"Unidentifizierter Kurs! Stoppen Sie sofort — Enter-Kontrolle wird eingeleitet!\"" % str(p["name"]))
					ship.start_customs_inspection()
		else:
			# Routen-Flug (Loop) mit Decoy-Verzögerung, wenn ein driftender Köder im Kegel lag.
			var wps: Array = p["route"].get("waypoints", [])
			var idx: int = int(p["wp_idx"])
			var wp_arr: Array = wps[idx % wps.size()]
			var target := Vector2(float(wp_arr[0]), float(wp_arr[1]))
			var to_wp := target - pos
			if to_wp.length() < 26.0:
				p["wp_idx"] = (idx + 1) % wps.size()
				var wp_next: Array = wps[int(p["wp_idx"]) % wps.size()]
				target = Vector2(float(wp_next[0]), float(wp_next[1]))
				to_wp = target - pos
			var route_speed := float(p["route"].get("speed_ms", 50.0))
			if float(p["decoy_slow_timer"]) > 0.0:
				route_speed *= 0.4
			heading = lerp_angle(heading, to_wp.angle(), clampf(delta * 1.8, 0.0, 1.0))
			pos += Vector2.RIGHT.rotated(heading) * route_speed * delta

		p["pos"] = pos
		p["angle"] = heading

		if ship_docked:
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.5)
			continue

		# Sichtkegel-Scan: Transponder, Cold-Coast, Sensor-Profil & Pod-Scan-Schatten.
		var to_scan := ship_pos - pos
		var scan_dist := to_scan.length()
		if scan_dist > float(p["cone_range"]):
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.35)
			continue
		var ang_err := absf(wrapf(to_scan.angle() - heading, -PI, PI))
		if ang_err > float(p["cone_half"]):
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.35)
			continue

		var gain := float(p["scan_strength"])
		if _pods_block_los(pos, ship_pos):
			gain *= 0.22 # Drift-Pod wirft Scan-Schatten auf den Rumpf!
		if GameState.transponder_active:
			gain *= 1.0
		else:
			gain *= 0.4
			if is_cold_coasting():
				gain *= 0.3
		var profile_ratio := clampf(effective_sensor_profile_m() / maxf(1.0, float(p["profile_m"])), 0.35, 1.5)
		gain *= profile_ratio
		p["scan_progress"] = clampf(float(p["scan_progress"]) + gain * delta, 0.0, 1.6)

		if GameState.transponder_active:
			if float(p["scan_progress"]) > 0.35 and float(p["id_log_cooldown"]) <= 0.0:
				p["id_log_cooldown"] = 20.0
				EventBus.log_message.emit("ZOLL", "%s hat deine Transponder-ID — legale Fahrt freigegeben." % str(p["name"]))
		elif str(p["disposition"]) != "friendly":
			if float(p["scan_progress"]) >= 1.0 and not bool(p["pursuit"]):
				_start_pursuit(p)
			# Driftender Köder mit illegaler Ware im Kegel? Patrouille bleibt kurz hängen.
			if float(p["decoy_slow_timer"]) <= 0.0:
				for pod in _pods:
					if pod.retrieved or pod.investigated or not pod.illegal:
						continue
					if pos.distance_to(pod.global_position) <= float(p["cone_range"]) * 0.85:
						pod.investigated = true
						p["decoy_slow_timer"] = 5.0
						EventBus.log_message.emit("KART", "%s untersucht den driftenden Container — dein echter Kurs liegt im Schatten!" % str(p["name"]))
						break


func _start_pursuit(p: Dictionary) -> void:
	p["pursuit"] = true
	p["pursuit_escape_timer"] = 0.0
	_pursuit_active = true
	EventBus.patrol_pursuit_changed.emit(true, float(p["scan_strength"]))
	EventBus.log_message.emit("ZOLL", "%s nimmt dich ins Visier — Transponder AUS im Kegel! Fliehen oder Transponder AN!" % str(p["name"]))


func _end_pursuit(p: Dictionary, reason: String) -> void:
	if not bool(p["pursuit"]):
		return
	p["pursuit"] = false
	p["scan_progress"] = 0.0
	var any_left := false
	for other in _patrols:
		if bool(other["pursuit"]):
			any_left = true
	_pursuit_active = any_left
	EventBus.patrol_pursuit_changed.emit(_pursuit_active, 0.0)
	EventBus.log_message.emit("ZOLL", reason)


func _on_inspection_finished_for_patrols(_passed: bool, _summary: String) -> void:
	for p in _patrols:
		if bool(p["pursuit"]):
			_end_pursuit(p, "Inspektion abgeschlossen — Patrouille löst sich und setzt die Route fort.")


# ---------------------------------------------------------------------------
# Drift-Pods (Zero-Docking-Jettison)
# ---------------------------------------------------------------------------

func _on_external_pod_jettisoned(item_id: String, item_name: String, mass_kg: float, world_pos: Vector2, impulse: Vector2) -> void:
	var pod := DriftCargoPod.new()
	pod.name = "DriftPod_%d" % (_pods.size() + 1)
	add_child(pod)
	var item_def := DataRegistry.get_by_id("items", item_id)
	pod.launch(world_pos, impulse, _rng.randf_range(-0.55, 0.55), item_id, item_name, mass_kg, bool(item_def.get("illegal", false)))
	_pods.append(pod)
	EventBus.log_message.emit("JETTISON", "%s abgeworfen — driftet mit eigenem Impuls weiter (Schiff jetzt leichter & wendiger)!" % item_name)


func _pods_block_los(a: Vector2, b: Vector2) -> bool:
	for pod in _pods:
		if pod.retrieved:
			continue
		if DriftCargoPod.segment_point_distance(a, b, pod.global_position) <= DriftCargoPod.POD_RADIUS:
			return true
	return false


func _step_pod_retrieval() -> void:
	if ship == null:
		return
	var ship_speed := ship.velocity.length()
	for i in range(_pods.size() - 1, -1, -1):
		var pod := _pods[i]
		if pod.retrieved:
			if not pod.is_queued_for_deletion() and pod.retrieval_finished():
				_pods.remove_at(i)
				pod.queue_free()
			continue
		if ship.global_position.distance_to(pod.global_position) <= POD_RETRIEVE_RANGE and ship_speed <= POD_RETRIEVE_MAX_SPEED:
			pod.begin_retrieval(ship.global_position)
			var res := ship.grid.stow_retrieved_pod(pod.item_id)
			EventBus.drift_pod_retrieved.emit(pod.item_id, pod.pod_uid)
			EventBus.log_message.emit("BERGUNG", "Drift-Pod gefangen: %s — %s" % [pod.item_name, str(res.get("reason", ""))])


func jettison_pod() -> void:
	if ship == null:
		return
	if state == STATE_DOCKED or state == STATE_UNDOCKING:
		EventBus.log_message.emit("JETTISON", "Im Dock nichts abzuwerfen — Mag-Clamps sind verriegelt!")
		return
	var info := ship.jettison_external_pod_with_position()
	if info.is_empty():
		EventBus.log_message.emit("JETTISON", "Keine Außen-Pods an den Mag-Clamps vorhanden!")
		return
	EventBus.external_pod_jettisoned.emit(
		str(info["item_id"]), str(info["item_name"]), float(info["mass_kg"]),
		info["world_pos"], info["impulse"]
	)


# ---------------------------------------------------------------------------
# Cold-Coast & Sensor-Signatur
# ---------------------------------------------------------------------------

func is_cold_coasting() -> bool:
	return ship != null and (not GameState.transponder_active) and ship.thrust_active < 0.05


func effective_sensor_profile_m() -> float:
	if ship == null:
		return 450.0
	var base := float(ship.metrics.get("sensor_profile_m", 450.0))
	return base * 0.35 if is_cold_coasting() else base


# ---------------------------------------------------------------------------
# Haupt-Schleife
# ---------------------------------------------------------------------------

func step(delta: float) -> void:
	if ship == null:
		return
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_step_location_kinematics(delta)
	_step_patrols(delta)
	if combat != null:
		combat.step(delta)
	_step_pod_retrieval()
	_step_docking_state(delta)
	_compute_telemetry()
	_step_prox_alarm(delta)
	_step_zone_watch()
	queue_redraw()


func _step_location_kinematics(delta: float) -> void:
	for ct in contacts:
		var ctype := str(ct.get("type", ""))
		if ctype == "patrol":
			continue
		var loc := _location_for_contact(ct)
		if loc.is_empty():
			continue
		var dock: Dictionary = loc.get("dock", {})
		var rot_speed := deg_to_rad(float(dock.get("drift_rot_deg_s", 0.0)))
		ct["angle"] = float(ct.get("angle", 0.0)) + rot_speed * delta
		var drift: Array = dock.get("drift_vel", [0, 0])
		if drift.size() == 2:
			ct["pos"] = ct["pos"] + Vector2(float(drift[0]), float(drift[1])) * delta


func _location_for_contact(ct: Dictionary) -> Dictionary:
	var loc_id := str(ct.get("location_id", ""))
	if loc_id.is_empty():
		return {}
	return DataRegistry.get_by_id("locations", loc_id)


func _step_docking_state(delta: float) -> void:
	match state:
		STATE_MANEUVER:
			if _brake_timer > 0.0:
				_brake_timer -= delta
				# Zero-Overshoot-RCS-Bremse: exaktes Impuls-Clamping Richtung Stillstand.
				ship.velocity = ship.velocity.move_toward(Vector2.ZERO, RCS_BRAKE_ACCEL * delta)
				EventBus.thruster_state_changed.emit(0.3, true)
			if target_loc.is_empty():
				_set_state(STATE_FREE_FLIGHT)
				return
			var tel := _raw_telemetry()
			if _check_impact(tel):
				return
			if _check_soft_capture(tel):
				_begin_capture(tel)
		STATE_TUG:
			_step_tug(delta)
		STATE_CAPTURED:
			_capture_t += delta / 0.85
			var t := clampf(_capture_t, 0.0, 1.0)
			var smooth := t * t * (3.0 - 2.0 * t)
			var dock_point := _final_dock_point()
			ship.global_position = _capture_from.lerp(dock_point, smooth)
			ship.rotation = lerp_angle(_capture_rot_from, _approach_dir().angle(), clampf(delta * 6.0, 0.0, 1.0))
			ship.velocity = ship.velocity.move_toward(Vector2.ZERO, 320.0 * delta)
			if _capture_t >= 1.0:
				ship.global_position = dock_point
				ship.velocity = Vector2.ZERO
				ship.angular_velocity = 0.0
				_finish_dock()
		STATE_UNDOCKING:
			_undock_t += delta / 0.7
			if _undock_t >= 1.0:
				ship.velocity = _undock_push
				_set_state(STATE_FREE_FLIGHT)


func _step_prox_alarm(delta: float) -> void:
	if state != STATE_MANEUVER or target_loc.is_empty() or not prox_alarm_enabled:
		return
	var tel := _raw_telemetry()
	var closing := float(tel.get("vrel", 0.0))
	var axial := float(tel.get("axial", 999.0))
	if closing <= 4.0 or axial >= 280.0 or axial < 0.0:
		return
	var max_safe := _max_safe_speed()
	var urgency := clampf(0.55 * (closing / maxf(1.0, max_safe)) + 0.45 * (1.0 - axial / 280.0), 0.0, 1.0)
	if urgency <= 0.3:
		return
	_prox_timer -= delta
	if _prox_timer <= 0.0:
		_prox_timer = lerpf(1.4, 0.55, urgency)
		EventBus.prox_alarm_ping.emit(urgency)


func _step_zone_watch() -> void:
	var nearest_id := ""
	var nearest_danger := 0.0
	for loc in DataRegistry.get_list("locations"):
		var pos_arr: Array = loc.get("sector_pos", [0, 0])
		var lp := Vector2(float(pos_arr[0]), float(pos_arr[1]))
		if ship.global_position.distance_to(lp) <= float(loc.get("zone_radius", 900.0)):
			nearest_id = str(loc.get("id", ""))
			nearest_danger = float(loc.get("danger_level", 0.2))
			break
	if nearest_id != _current_zone_id:
		_current_zone_id = nearest_id
		EventBus.sector_zone_changed.emit(nearest_id, nearest_danger)


# ---------------------------------------------------------------------------
# Docking-Geometrie & Telemetrie
# ---------------------------------------------------------------------------

func _approach_dir() -> Vector2:
	var dock: Dictionary = target_loc.get("dock", {})
	return Vector2.RIGHT.rotated(deg_to_rad(float(dock.get("approach_deg", 270.0))))


func _contact_for_target() -> Dictionary:
	for ct in contacts:
		if str(ct.get("location_id", "")) == str(target_loc.get("id", "")):
			return ct
	return {}


func _collar_world() -> Vector2:
	var dock: Dictionary = target_loc.get("dock", {})
	var offset: Array = dock.get("collar_offset", [0, 160])
	var ct := _contact_for_target()
	var base: Vector2 = ct["pos"] if not ct.is_empty() else Vector2.ZERO
	return base + Vector2(float(offset[0]), float(offset[1])).rotated(float(ct.get("angle", 0.0)))


func _pre_stage_point() -> Vector2:
	var dock: Dictionary = target_loc.get("dock", {})
	return _collar_world() - _approach_dir() * float(dock.get("pre_stage_dist", 150.0))


func _final_dock_point() -> Vector2:
	return _collar_world() - _approach_dir() * 46.0


func _max_safe_speed() -> float:
	var dock: Dictionary = target_loc.get("dock", {})
	return float(dock.get("max_safe_speed_ms", 24.0))


func _capture_angle_limit_deg() -> float:
	var piloting := int(GameState.captain.get("skills", {}).get("piloting", 2))
	return BASE_CAPTURE_ANGLE_DEG * (1.0 + 0.04 * float(piloting))


func _raw_telemetry() -> Dictionary:
	var collar := _collar_world()
	var a := _approach_dir()
	var to_collar := collar - ship.global_position
	var axial := to_collar.dot(a)
	var lateral_vec := to_collar - a * axial
	var forward := Vector2.RIGHT.rotated(ship.rotation)
	var angle_err_deg := rad_to_deg(absf(wrapf(forward.angle() - a.angle(), -PI, PI)))
	var collar_vel := _collar_velocity(collar)
	var rel_vel := ship.velocity - collar_vel
	var vrel := rel_vel.dot(a)
	var vcrs := (rel_vel - a * vrel).length()
	return {
		"axial": axial,
		"lateral": lateral_vec.length(),
		"lateral_signed": a.cross(to_collar),
		"angle_err_deg": angle_err_deg,
		"vrel": vrel,
		"vcrs": vcrs,
		"dist": ship.global_position.distance_to(collar),
	}


func _collar_velocity(collar: Vector2) -> Vector2:
	var dock: Dictionary = target_loc.get("dock", {})
	var drift: Array = dock.get("drift_vel", [0, 0])
	var lin := Vector2(float(drift[0]), float(drift[1])) if drift.size() == 2 else Vector2.ZERO
	var omega := deg_to_rad(float(dock.get("drift_rot_deg_s", 0.0)))
	var ct := _contact_for_target()
	var base: Vector2 = ct["pos"] if not ct.is_empty() else Vector2.ZERO
	var r := collar - base
	return lin + Vector2(-omega * r.y, omega * r.x)


func _compute_telemetry() -> void:
	if target_loc.is_empty() or state not in [STATE_MANEUVER, STATE_TUG, STATE_CAPTURED]:
		telemetry = {}
		return
	var tel := _raw_telemetry()
	var dock: Dictionary = target_loc.get("dock", {})
	tel["in_window"] = _in_capture_window(tel, dock)
	tel["angle_limit_deg"] = _capture_angle_limit_deg()
	tel["max_safe"] = float(dock.get("max_safe_speed_ms", 24.0))
	tel["capture_lateral"] = float(dock.get("capture_lateral", 36.0))
	tel["cold_coast"] = is_cold_coasting()
	tel["transponder"] = GameState.transponder_active
	tel["state"] = state
	tel["location_name"] = str(target_loc.get("name", ""))
	tel["location_id"] = str(target_loc.get("id", ""))
	tel["tug_fee"] = int(dock.get("tug_fee_credits", 120))
	tel["express_fee"] = int(round(float(dock.get("tug_fee_credits", 120)) * 1.5))
	telemetry = tel


func _in_capture_window(tel: Dictionary, dock: Dictionary) -> bool:
	var axial := float(tel["axial"])
	var max_safe := float(dock.get("max_safe_speed_ms", 24.0))
	return axial >= -14.0 and axial <= float(dock.get("capture_dist", 96.0)) \
		and float(tel["lateral"]) <= float(dock.get("capture_lateral", 36.0)) \
		and float(tel["angle_err_deg"]) <= _capture_angle_limit_deg() \
		and absf(float(tel["vrel"])) <= max_safe \
		and float(tel["vcrs"]) <= max_safe * 0.55


func _check_soft_capture(tel: Dictionary) -> bool:
	var dock: Dictionary = target_loc.get("dock", {})
	return _in_capture_window(tel, dock)


func _check_impact(tel: Dictionary) -> bool:
	if _impact_cooldown > 0.0:
		return false
	var axial := float(tel["axial"])
	var dist := float(tel["dist"])
	var closing := float(tel["vrel"])
	var max_safe := _max_safe_speed()
	if axial > -14.0 and dist > 26.0:
		return false
	# Crash auf der Leitplanke oder zu harter Aufschlag auf den Kragen.
	var intensity := clampf(absf(closing) / maxf(1.0, max_safe * 2.0), 0.25, 1.0)
	var a := _approach_dir()
	ship.velocity = ship.velocity - a * ship.velocity.dot(a) * 1.6 - a * 42.0
	_impact_cooldown = 2.5
	EventBus.docking_impact.emit(intensity)
	if absf(closing) <= max_safe:
		EventBus.log_message.emit("DOCK", "Sanfter Anschlag an die Mag-Clamp-Leitplanke — kein Schaden, aber Druckwelle!")
		return true
	var fine := int(30.0 + 90.0 * intensity)
	var wall := _random_exterior_wall_tile()
	if wall != Vector2i(-1, -1):
		ship.grid.add_damage(wall, "dock_scrape", 0.25 + 0.55 * intensity, "Dock-Krash: Leitplankeberuehrung")
		ship.queue_redraw()
	if GameState.credits >= fine:
		GameState.credits -= fine
		EventBus.log_message.emit("HAFEN", "HARTER AUFPRALL! Huellenschaden + Hafenmeister-Strafe (%d Cr). Langsamere Annaeherung!" % fine)
	else:
		EventBus.log_message.emit("HAFEN", "HARTER AUFPRALL! Huellenschaden — Hafenmeister zieht das Pfand ein (Konto fast leer)!")
	return true


func _random_exterior_wall_tile() -> Vector2i:
	var candidates: Array[Vector2i] = []
	for y in range(ship.grid.height):
		for x in range(ship.grid.width):
			var gp := Vector2i(x, y)
			if ship.grid.get_tile(gp) != "WALL":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if ship.grid.get_tile(gp + d) == "VOID":
					candidates.append(gp)
					break
	if candidates.is_empty():
		return Vector2i(-1, -1)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func _begin_capture(tel: Dictionary) -> void:
	_capture_impact_speed = absf(float(tel["vrel"]))
	_capture_angle_err = float(tel["angle_err_deg"])
	_capture_from = ship.global_position
	_capture_rot_from = ship.rotation
	_capture_t = 0.0
	ship.clear_autopilot()
	_set_state(STATE_CAPTURED)
	EventBus.docking_clamp_locked.emit(str(target_loc.get("id", "")))


func _finish_dock() -> void:
	var dock: Dictionary = target_loc.get("dock", {})
	var max_safe := _max_safe_speed()
	var loc_name := str(target_loc.get("name", ""))
	# Sauber-Dock-Bonus: weicher Touchdown + gute Ausrichtung = Gebuehren-Erlass/Praemie.
	if _capture_impact_speed <= max_safe * 0.45 and _capture_angle_err <= 6.0:
		var bonus := int(dock.get("clean_bonus_credits", 50))
		GameState.credits += bonus
		EventBus.log_message.emit("DOCK", "SAUBER-DOCK bei %s! Hafenmeister erlaesst die Gebuehr & praemiiert +%d Cr." % [loc_name, bonus])
	else:
		EventBus.log_message.emit("DOCK", "Mag-Clamps verriegelt bei %s. Werft, Hangar, Lackierung & Reparatur freigeschaltet." % loc_name)
	_set_state(STATE_DOCKED)


func _set_state(new_state: String) -> void:
	if state == new_state:
		return
	state = new_state
	if ship != null:
		# Nur während der Mag-Clamp-Zieh-Animation friert die Flug-Physik ein.
		ship.physics_locked = (new_state == STATE_CAPTURED)
	if _hud != null:
		_hud.refresh_state()
	var loc_id := str(target_loc.get("id", "")) if not target_loc.is_empty() else ""
	EventBus.docking_state_changed.emit(state, loc_id)


func setup_demo_approach(loc_id: String) -> void:
	## QA/Debug: Platziert das Schiff auf der Anflugachse vor dem Pre-Staging-Punkt
	## und startet direkt das manuelle Andock-Manöver (offenes Docking-HUD).
	if ship == null:
		return
	var loc := DataRegistry.get_by_id("locations", loc_id)
	if loc.is_empty():
		return
	target_loc = loc
	var a := _approach_dir_for(loc)
	var collar := _collar_world()
	ship.global_position = collar - a * 430.0
	ship.rotation = a.angle()
	ship.velocity = a * 34.0
	_tug_phase = 1
	_set_state(STATE_MANEUVER)


func setup_jettison_demo() -> void:
	## QA/Debug: Zero-Docking-Jettison-Demo — zwei Außen-Pods im Flug ausklinken.
	if ship == null:
		return
	ship.global_position = Vector2(-240, 220)
	ship.velocity = Vector2(130, -70)
	ship.rotation = -0.4
	jettison_pod()
	jettison_pod()


func setup_combat_demo() -> void:
	## QA/Debug: Abfang-Sequenz starten — Schiff VORAUS im Sichtkegel der ersten
	## Patrouille (sonst kein Scan!), Transponder AUS, Scan fast voll ->
	## Verfolgung -> Warnschüsse/Unterdrückungsfeuer.
	if ship == null or _patrols.is_empty():
		return
	var p: Dictionary = _patrols[0]
	GameState.set_transponder(false)
	var heading: float = float(p.get("angle", 0.0))
	var ahead := Vector2.RIGHT.rotated(heading) * 300.0
	ship.global_position = (p["pos"] as Vector2) + ahead + Vector2(0, 30)
	ship.velocity = Vector2.ZERO
	ship.rotation = 0.0
	p["scan_progress"] = 0.995


func patrols() -> Array:
	return _patrols


# ---------------------------------------------------------------------------
# Oeffentliche Aktionen ([E] / [R] / [T] / [X])
# ---------------------------------------------------------------------------

func nearest_dockable_name() -> String:
	if ship == null:
		return ""
	var best := ""
	var best_dist := 520.0
	for loc in DataRegistry.get_list("locations"):
		if not bool(loc.get("dockable", false)):
			continue
		var pos_arr: Array = loc.get("sector_pos", [0, 0])
		var lp := Vector2(float(pos_arr[0]), float(pos_arr[1]))
		var d := ship.global_position.distance_to(lp)
		if d <= best_dist:
			best_dist = d
			best = str(loc.get("name", ""))
	return best


func begin_docking_approach() -> void:
	if ship == null or state != STATE_FREE_FLIGHT:
		return
	var loc := _nearest_dockable_loc()
	if loc.is_empty():
		EventBus.log_message.emit("DOCK", "Kein Andockziel in Reichweite (< 520 m)!")
		return
	target_loc = loc
	_tug_phase = 1
	_set_state(STATE_MANEUVER)
	EventBus.log_message.emit("DOCK", "Manuelles Andock-Manoevr bei %s — BRG/VCRS/VREL angleichen, [R] Drift-Bremse, [T] Schlepper, [X] Schnelldock, [E] Abbruch." % str(loc.get("name", "")))


func abort_docking() -> void:
	if state in [STATE_MANEUVER, STATE_TUG]:
		if state == STATE_TUG:
			var dock: Dictionary = target_loc.get("dock", {})
			var refund := int(float(dock.get("tug_fee_credits", 120)) * 0.5)
			GameState.credits += refund
			EventBus.log_message.emit("SCHLEPPER", "Schleppbetrieb abgebrochen — %d Cr erstattet." % refund)
		_set_state(STATE_FREE_FLIGHT)
		target_loc = {}


func request_rcs_brake() -> void:
	if state != STATE_MANEUVER:
		return
	_brake_timer = 0.9
	EventBus.ui_click.emit()
	EventBus.log_message.emit("RCS", "Zero-Overshoot-Drift-Bremse gezuendet (exaktes Impuls-Clamping ohne Schwingen).")


func request_tug() -> void:
	if ship == null or state not in [STATE_FREE_FLIGHT, STATE_MANEUVER]:
		return
	var loc := _nearest_dockable_loc()
	if loc.is_empty():
		EventBus.log_message.emit("SCHLEPPER", "Kein Schlepper-Ziel in Reichweite.")
		return
	var dock: Dictionary = loc.get("dock", {})
	var fee := int(dock.get("tug_fee_credits", 120))
	if GameState.credits < fee:
		EventBus.log_message.emit("SCHLEPPER", "Nicht genug Credits fuer den Schlepper (%d Cr benoetigt)!" % fee)
		return
	GameState.credits -= fee
	target_loc = loc
	_tug_phase = 1
	_tug_pos = ship.global_position + _approach_dir_for(loc) * 120.0
	_set_state(STATE_TUG)
	EventBus.tug_called.emit(str(loc.get("id", "")), fee)
	EventBus.log_message.emit("SCHLEPPER", "Schlepper-Drohne im Anflug (-%d Cr)! Du kannst reinzoomen & die Crew weiter steuern. [X] = Schnell-Dock." % fee)


func skip_tug_express() -> void:
	if state not in [STATE_MANEUVER, STATE_TUG] or target_loc.is_empty():
		return
	var dock: Dictionary = target_loc.get("dock", {})
	var express := int(round(float(dock.get("tug_fee_credits", 120)) * 1.5))
	if GameState.credits < express:
		EventBus.log_message.emit("SCHNELLDOK", "Nicht genug Credits fuer den Schnell-Dock-Pass (%d Cr)!" % express)
		return
	GameState.credits -= express
	var tel := _raw_telemetry()
	_capture_impact_speed = minf(absf(float(tel["vrel"])), _max_safe_speed() * 0.4)
	_capture_angle_err = 0.0
	_capture_from = ship.global_position
	_capture_rot_from = ship.rotation
	_capture_t = 0.0
	ship.clear_autopilot()
	_set_state(STATE_CAPTURED)
	EventBus.docking_clamp_locked.emit(str(target_loc.get("id", "")))
	EventBus.log_message.emit("SCHNELLDOK", "Schnelldock-Pass engeloest (-%d Cr) — Mag-Clamps ziehen dich sofort ins Schloss!" % express)


func begin_undock() -> void:
	if state != STATE_DOCKED:
		return
	var a := _approach_dir()
	_undock_push = -a * 64.0
	_undock_t = 0.0
	ship.velocity = Vector2.ZERO
	_set_state(STATE_UNDOCKING)


func force_undock(reason: String) -> void:
	if state != STATE_DOCKED:
		return
	var a := _approach_dir()
	_undock_push = -a * 58.0
	_undock_t = 0.0
	_set_state(STATE_UNDOCKING)
	EventBus.log_message.emit("DOCK", "Not-Entklinkung (%s) — Mag-Clamps geloest!" % reason)


func is_docking_ui_active() -> bool:
	return state in [STATE_MANEUVER, STATE_TUG, STATE_CAPTURED]


func get_nearby_dock_name() -> String:
	if state == STATE_DOCKED:
		return str(target_loc.get("name", ""))
	return nearest_dockable_name()


func _nearest_dockable_loc() -> Dictionary:
	if ship == null:
		return {}
	var best: Dictionary = {}
	var best_dist := 520.0
	for loc in DataRegistry.get_list("locations"):
		if not bool(loc.get("dockable", false)):
			continue
		var pos_arr: Array = loc.get("sector_pos", [0, 0])
		var lp := Vector2(float(pos_arr[0]), float(pos_arr[1]))
		var d := ship.global_position.distance_to(lp)
		if d <= best_dist:
			best_dist = d
			best = loc
	return best


func _approach_dir_for(loc: Dictionary) -> Vector2:
	var dock: Dictionary = loc.get("dock", {})
	return Vector2.RIGHT.rotated(deg_to_rad(float(dock.get("approach_deg", 270.0))))


# ---------------------------------------------------------------------------
# Tug-Schlepper mit PD-Regler (Pre-Staging -> axialer Einzug)
# ---------------------------------------------------------------------------

func _step_tug(delta: float) -> void:
	if target_loc.is_empty():
		_set_state(STATE_FREE_FLIGHT)
		return
	# Manuelle Uebersteuerung bricht den Schleppbetrieb ab (Fee zu 50% erstattet).
	if ship.thrust_active > 0.12 or ship.autopilot_active:
		abort_docking()
		return
	var a := _approach_dir()
	var pre_stage := _pre_stage_point()
	var final_point := _final_dock_point()
	var target_point := pre_stage if _tug_phase == 1 else final_point
	var err := target_point - ship.global_position
	# PD-Regler: P auf Positionsfehler + D auf Geschwindigkeitsfehler, hartes Accel-Limit.
	var a_cmd := (TUG_KP * err - TUG_KD * ship.velocity).limit_length(TUG_A_MAX)
	ship.velocity += a_cmd * delta
	ship.rotation = lerp_angle(ship.rotation, a.angle(), clampf(delta * 2.0, 0.0, 1.0))
	ship.thrust_active = 0.0
	_tug_pos = _tug_pos.lerp(ship.global_position + a * 92.0, clampf(delta * 3.0, 0.0, 1.0))

	var tel := _raw_telemetry()
	if _tug_phase == 1:
		if ship.global_position.distance_to(pre_stage) < 34.0:
			_tug_phase = 2
			EventBus.log_message.emit("SCHLEPPER", "Pre-Staging erreicht — Schlepper zieht jetzt axial in die Mag-Clamps.")
	else:
		var closing := absf(float(tel["vrel"]))
		if ship.global_position.distance_to(final_point) < 16.0 and closing <= TUG_FINAL_SPEED:
			_capture_impact_speed = closing
			_capture_angle_err = 0.0
			_capture_from = ship.global_position
			_capture_rot_from = ship.rotation
			_capture_t = 0.0
			_set_state(STATE_CAPTURED)
			EventBus.docking_clamp_locked.emit(str(target_loc.get("id", "")))


# ---------------------------------------------------------------------------
# Welt-Zeichnung: Kragen-Ring, Anflugachse, Fangkorridor & Schlepper-Drohne
# ---------------------------------------------------------------------------

func _draw() -> void:
	if ship == null:
		return
	var mono := UiThemeFactory.get_mono_font()
	if state in [STATE_MANEUVER, STATE_TUG, STATE_CAPTURED] and not target_loc.is_empty():
		var collar := _collar_world()
		var a := _approach_dir()
		var dock: Dictionary = target_loc.get("dock", {})
		var ct := _contact_for_target()
		var ang := float(ct.get("angle", 0.0))
		if _collar_tex != null:
			draw_set_transform(collar, ang, Vector2.ONE)
			draw_texture_rect(_collar_tex, Rect2(-55, -55, 110, 110), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(collar, 52.0, 0.0, TAU, 40, Color("#22E3FF"), 2.0)
		# Anflugachse (Pre-Stage -> Kragen) als gestrichelte Cyan-Linie.
		var pre := _pre_stage_point()
		var t := 0.0
		while t < 1.0:
			var p0 := pre.lerp(collar, t)
			var p1 := pre.lerp(collar, minf(t + 0.035, 1.0))
			draw_line(p0, p1, Color(0.13, 0.89, 1.0, 0.75), 2.0)
			t += 0.075
		# Fangkorridor: zwei Parallellinien +/-capture_lateral, gruen wenn im Fenster.
		var lateral_ok := float(telemetry.get("lateral", 999.0)) <= float(dock.get("capture_lateral", 36.0))
		var speed_ok := absf(float(telemetry.get("vrel", 999.0))) <= float(dock.get("max_safe_speed_ms", 24.0))
		var corridor_col := Color("#3CE89E") if (lateral_ok and speed_ok and state == STATE_MANEUVER) else Color("#F2B134")
		var perp := a.rotated(PI * 0.5)
		var lat := float(dock.get("capture_lateral", 36.0))
		for side in [-1.0, 1.0]:
			var base: Vector2 = collar + perp * lat * side
			draw_line(base, base + a * 300.0, Color(corridor_col.r, corridor_col.g, corridor_col.b, 0.5), 1.6)
		draw_circle(pre, 7.0, Color(0.13, 0.89, 1.0, 0.85))
		draw_string(mono, pre + Vector2(12, 4), "PRE-STAGING (%d px)" % int(dock.get("pre_stage_dist", 150)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#22E3FF"))
		if is_cold_coasting():
			draw_string(mono, collar + Vector2(-70, -74), "COLD-COAST (SIG. 35%)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#3CE89E"))
	if state == STATE_TUG and _tug_tex != null:
		draw_set_transform(_tug_pos, _approach_dir().angle(), Vector2.ONE)
		draw_texture_rect(_tug_tex, Rect2(-40, -40, 80, 80), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pulse := 0.45 + 0.3 * sin(Time.get_ticks_msec() * 0.012)
		draw_line(_tug_pos, ship.global_position, Color(0.13, 0.89, 1.0, pulse), 3.0)
		draw_line(_tug_pos, ship.global_position, Color(0.85, 0.98, 1.0, pulse * 0.6), 1.2)