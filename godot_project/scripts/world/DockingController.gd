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
const RCS_BRAKE_ACCEL := 260.0
const TUG_KP := 1.7
const TUG_KD := 2.0
const TUG_A_MAX := 320.0
const TUG_FINAL_SPEED := 22.0
const POD_RETRIEVE_RANGE := 165.0
const POD_RETRIEVE_MAX_SPEED := 65.0
const INTERCEPT_RANGE := 420.0
const INTERCEPT_COOLDOWN := 25.0
const DOCK_APPROACH_RANGE := 1150.0

var ship: ShipEntity = null
var contacts: Array = []
var system_locations: Array = []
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
var current_nebula_depth: float = 0.0
var nebula_evade_progress: float = 0.0
var combat: PatrolCombat = null

# Dynamic Ambient Docking Light Rig (Collar Beacon + 6 Sequenced Runway Strobe Lights + Tug Glow!)
var _dock_lights_root: Node2D = null
var _collar_beacon_light: PointLight2D = null
var _runway_lights: Array[PointLight2D] = []
var _tug_beam_light: PointLight2D = null
var _dock_anim_t: float = 0.0


func setup(p_ship: ShipEntity, p_contacts: Array, p_locations: Array = [], include_patrols: bool = true) -> void:
	ship = p_ship
	contacts = p_contacts
	system_locations = p_locations if not p_locations.is_empty() else DataRegistry.get_list("locations")
	_rng.randomize()
	_collar_tex = PortraitRenderer.load_tex(COLLAR_RING_TEX)
	_tug_tex = PortraitRenderer.load_tex(TUG_TEX)
	_setup_docking_ambient_lights()
	if include_patrols:
		_build_patrol_contacts()
	else:
		_build_frontier_patrols()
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


func load_system(p_contacts: Array, p_locations: Array, include_patrols: bool = true) -> void:
	## Switches DockingController cleanly to a new Star System after a Hyperspace Jump!
	contacts = p_contacts
	system_locations = p_locations
	target_loc = {}
	telemetry = {}
	_patrols.clear()
	for pod in _pods:
		if is_instance_valid(pod):
			pod.queue_free()
	_pods.clear()
	_pursuit_active = false
	_current_zone_id = ""
	_set_state(STATE_FREE_FLIGHT)
	if include_patrols:
		_build_patrol_contacts()
	else:
		_build_frontier_patrols()
	queue_redraw()


func _get_loc_by_id(loc_id: String) -> Dictionary:
	for loc in system_locations:
		if str(loc.get("id", "")) == loc_id:
			return loc
	return DataRegistry.get_by_id("locations", loc_id)


func _setup_docking_ambient_lights() -> void:
	_dock_lights_root = Node2D.new()
	_dock_lights_root.name = "DockingAmbientLights"
	add_child(_dock_lights_root)
	var radial := ShipEntity._build_radial_light_texture(128)

	_collar_beacon_light = PointLight2D.new()
	_collar_beacon_light.texture = radial
	_collar_beacon_light.color = Color("#22E3FF")
	_collar_beacon_light.energy = 0.0
	_collar_beacon_light.texture_scale = 3.2
	_collar_beacon_light.height = 65.0
	_collar_beacon_light.range_z_min = -60
	_collar_beacon_light.range_z_max = 35
	_collar_beacon_light.enabled = false
	_dock_lights_root.add_child(_collar_beacon_light)

	_runway_lights.clear()
	for i in range(6):
		var rl := PointLight2D.new()
		rl.texture = radial
		rl.color = Color("#F2B134")
		rl.energy = 0.0
		rl.texture_scale = 1.65
		rl.height = 45.0
		rl.range_z_min = -60
		rl.range_z_max = 35
		rl.enabled = false
		_dock_lights_root.add_child(rl)
		_runway_lights.append(rl)

	_tug_beam_light = PointLight2D.new()
	_tug_beam_light.texture = radial
	_tug_beam_light.color = Color("#22E3FF")
	_tug_beam_light.energy = 0.0
	_tug_beam_light.texture_scale = 2.6
	_tug_beam_light.height = 55.0
	_tug_beam_light.range_z_min = -60
	_tug_beam_light.range_z_max = 35
	_tug_beam_light.enabled = false
	_dock_lights_root.add_child(_tug_beam_light)


func _update_docking_ambient_lights(delta: float) -> void:
	_dock_anim_t += delta
	var active := state in [STATE_MANEUVER, STATE_TUG, STATE_CAPTURED] and not target_loc.is_empty()
	if not active:
		if _collar_beacon_light != null:
			_collar_beacon_light.enabled = false
		for rl in _runway_lights:
			rl.enabled = false
		if _tug_beam_light != null:
			_tug_beam_light.enabled = false
		return

	var collar := _collar_world()
	var a := _approach_dir()
	var perp := a.rotated(PI * 0.5)
	var dock: Dictionary = target_loc.get("dock", {})
	var lat := float(dock.get("capture_lateral", 36.0))
	var in_win := bool(telemetry.get("in_window", false))

	if _collar_beacon_light != null:
		_collar_beacon_light.enabled = true
		_collar_beacon_light.global_position = collar
		if state == STATE_CAPTURED:
			_collar_beacon_light.color = Color("#22E3FF")
			_collar_beacon_light.energy = 1.65 + 0.35 * sin(_dock_anim_t * 16.0)
			_collar_beacon_light.texture_scale = 3.8
		elif in_win:
			_collar_beacon_light.color = Color("#3CE89E")
			_collar_beacon_light.energy = 1.25 + 0.25 * sin(_dock_anim_t * 8.0)
			_collar_beacon_light.texture_scale = 3.4
		else:
			_collar_beacon_light.color = Color("#F2B134")
			_collar_beacon_light.energy = 0.85 + 0.25 * sin(_dock_anim_t * 5.0)
			_collar_beacon_light.texture_scale = 3.0

	# 3 sequenced pairs of runway approach strobe lights marching INWARD toward the collar!
	var step_dists: Array[float] = [620.0, 420.0, 230.0]
	var lane_col := Color("#3CE89E") if (in_win or state == STATE_TUG) else Color("#F2B134")
	for pair_i in range(3):
		var chase := 0.5 + 0.5 * sin(_dock_anim_t * 6.0 - float(pair_i) * 1.35)
		var pulse_e := 0.38 + 0.80 * pow(chase, 2.0)
		var center_pt: Vector2 = collar - a * step_dists[pair_i]
		for side_i in range(2):
			var idx := pair_i * 2 + side_i
			var rl := _runway_lights[idx]
			rl.enabled = true
			rl.global_position = center_pt + perp * lat * (-1.0 if side_i == 0 else 1.0)
			rl.color = lane_col
			rl.energy = pulse_e
			rl.texture_scale = 2.4

	if _tug_beam_light != null:
		_tug_beam_light.enabled = (state == STATE_TUG)
		if state == STATE_TUG:
			_tug_beam_light.global_position = _tug_pos.lerp(ship.global_position, 0.5)
			_tug_beam_light.energy = 0.95 + 0.25 * sin(_dock_anim_t * 10.0)


func set_initial_docked(loc_id: String) -> void:
	## Stille Synchronisation, wenn die Scene bereits angedockt startet (M2-Verhalten).
	target_loc = _get_loc_by_id(loc_id)
	state = STATE_DOCKED
	if ship != null and not target_loc.is_empty():
		ship.global_position = _final_dock_point()
		ship.rotation = _approach_dir().angle()
		ship.velocity = Vector2.ZERO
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
			"size": float(fac.get("ship_size_px", 460.0)),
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
			"searching": false,
			"hunting_pirate": false,
			"last_known_pos": Vector2.ZERO,
			"pursuit_escape_timer": 0.0,
			"inspect_cooldown": 0.0,
			"decoy_slow_timer": 0.0,
		}
		_patrols.append(entry)
		contacts.append(entry)


## Spawns living Security-vs-Pirate patrol pairs in outer/procedural star systems (no Kestrel names!).
func _build_frontier_patrols() -> void:
	var sec_entry := {
		"name": "SEKTOR-SICHERHEIT: 'WÄCHTER-1'",
		"pos": Vector2(-1200, -1100),
		"type": "patrol",
		"tex_key": "npc_customs_cutter",
		"size": 450.0,
		"color": "#22E3FF",
		"profile_m": 820.0,
		"angle": 0.4,
		"route": {"speed_ms": 115.0, "waypoints": [[-1600, -1200], [1800, -1400], [2100, 1200], [-1900, 1100]]},
		"faction_id": "cpc_customs",
		"disposition": "lawful",
		"wp_idx": 1,
		"cone_range": 680.0,
		"cone_half": deg_to_rad(24.0),
		"scan_strength": 0.65,
		"scan_progress": 0.0,
		"id_log_cooldown": 0.0,
		"pursuit": false,
		"searching": false,
		"hunting_pirate": false,
		"last_known_pos": Vector2.ZERO,
		"pursuit_escape_timer": 0.0,
		"inspect_cooldown": 0.0,
		"decoy_slow_timer": 0.0,
		"hp": 54,
	}
	var pir_entry := {
		"name": "KOBAL-PLÜNDERER: 'BLITZJÄGER'",
		"pos": Vector2(-400, -1350),
		"type": "patrol",
		"tex_key": "npc_kobal_raider",
		"size": 520.0,
		"color": "#FF3E8A",
		"profile_m": 760.0,
		"angle": -0.2,
		"route": {"speed_ms": 122.0, "waypoints": [[-600, -1500], [2400, -900], [1600, 1800], [-2200, 1400]]},
		"faction_id": "kobal_cartel",
		"disposition": "hostile",
		"wp_idx": 1,
		"cone_range": 640.0,
		"cone_half": deg_to_rad(28.0),
		"scan_strength": 0.72,
		"scan_progress": 0.0,
		"id_log_cooldown": 0.0,
		"pursuit": false,
		"searching": false,
		"hunting_pirate": false,
		"last_known_pos": Vector2.ZERO,
		"pursuit_escape_timer": 0.0,
		"inspect_cooldown": 0.0,
		"decoy_slow_timer": 0.0,
		"hp": 44,
	}
	for pe in [sec_entry, pir_entry]:
		_patrols.append(pe)
		contacts.append(pe)


## Spawns a named hostile rival (e.g. from a Rescued-Crew Betrayal Story Hook!) directly for a Space Duel!
func spawn_hostile_duel_target(ship_label: String, spawn_pos: Vector2) -> Dictionary:
	var rival := {
		"name": "VERRÄTER: " + ship_label,
		"pos": spawn_pos,
		"type": "patrol",
		"tex_key": "npc_kobal_raider",
		"size": 560.0,
		"color": "#FF3E56",
		"profile_m": 900.0,
		"angle": (ship.global_position - spawn_pos).angle() if ship != null else 0.0,
		"route": {"speed_ms": 128.0, "waypoints": [[spawn_pos.x, spawn_pos.y], [spawn_pos.x + 900, spawn_pos.y - 600]]},
		"faction_id": "kobal_cartel",
		"disposition": "hostile",
		"wp_idx": 1,
		"cone_range": 980.0,
		"cone_half": deg_to_rad(40.0),
		"scan_strength": 1.4,
		"scan_progress": 1.2,
		"id_log_cooldown": 0.0,
		"pursuit": true,
		"searching": false,
		"hunting_pirate": false,
		"last_known_pos": ship.global_position if ship != null else Vector2.ZERO,
		"pursuit_escape_timer": 0.0,
		"inspect_cooldown": 0.0,
		"decoy_slow_timer": 0.0,
		"hp": 64,
	}
	_patrols.append(rival)
	contacts.append(rival)
	_pursuit_active = true
	EventBus.patrol_pursuit_changed.emit(true, 1.0)
	return rival


func is_player_hidden_in_nebula() -> bool:
	return current_nebula_depth >= 0.30 and not GameState.transponder_active


func _step_patrols(delta: float) -> void:
	if ship == null:
		return
	var ship_pos := ship.global_position
	var ship_docked := (state == STATE_DOCKED or state == STATE_UNDOCKING)
	var hidden_neb := is_player_hidden_in_nebula()
	var any_pursuing := false
	var best_evade := 0.0

	for p in _patrols:
		if bool(p.get("dead", false)):
			continue
		p["id_log_cooldown"] = maxf(0.0, float(p["id_log_cooldown"]) - delta)
		p["inspect_cooldown"] = maxf(0.0, float(p["inspect_cooldown"]) - delta)
		p["decoy_slow_timer"] = maxf(0.0, float(p["decoy_slow_timer"]) - delta)
		p["hunting_pirate"] = false
		var pos: Vector2 = p["pos"]
		var heading: float = p["angle"]

		if bool(p["pursuit"]):
			any_pursuing = true
			var dist_ship := pos.distance_to(ship_pos)
			# GTA-Style Nebula Stealth Hiding: dive into a Nebula with Transponder OFF -> pursuers lose visual & sweep last known spot!
			if hidden_neb and dist_ship > 260.0:
				p["searching"] = true
				p["pursuit_escape_timer"] = float(p["pursuit_escape_timer"]) + delta * 1.45
				best_evade = maxf(best_evade, clampf(float(p["pursuit_escape_timer"]) / 7.0, 0.0, 1.0))
				var lkp: Vector2 = p.get("last_known_pos", pos)
				var sweep_pt := lkp + Vector2(cos(float(Time.get_ticks_msec()) * 0.0012), sin(float(Time.get_ticks_msec()) * 0.0012)) * 280.0
				heading = lerp_angle(heading, (sweep_pt - pos).angle(), clampf(delta * 1.8, 0.0, 1.0))
				pos += Vector2.RIGHT.rotated(heading) * float(p["route"].get("speed_ms", 110.0)) * 0.85 * delta
				if float(p["pursuit_escape_timer"]) >= 7.0:
					p["searching"] = false
					if GameState.wanted_stars > 0:
						GameState.wanted_stars -= 1
					_end_pursuit(p, "☁ IM NEBEL VERSTECKT! %s verliert deine Spur & bricht Verfolgung ab! (-1 Fahndungsstern)" % str(p["name"]))
					p["pos"] = pos
					p["angle"] = heading
					continue
			else:
				p["searching"] = false
				p["last_known_pos"] = ship_pos
				var to_ship := ship_pos - pos
				var desired := to_ship.angle() if dist_ship > 4.0 else heading
				heading = lerp_angle(heading, desired, clampf(delta * 2.4, 0.0, 1.0))
				var chase_speed := float(p["route"].get("speed_ms", 110.0)) * 1.50
				if dist_ship < 460.0:
					chase_speed *= 0.18
				pos += Vector2.RIGHT.rotated(heading) * chase_speed * delta
				if ship_docked:
					_end_pursuit(p, "Ziel angedockt — Patrouille kehrt zur Route zurück.")
				elif dist_ship > maxf(float(p["cone_range"]) * 1.65, 1950.0):
					p["pursuit_escape_timer"] = float(p["pursuit_escape_timer"]) + delta
					best_evade = maxf(best_evade, clampf(float(p["pursuit_escape_timer"]) / 7.5, 0.0, 1.0))
					if float(p["pursuit_escape_timer"]) >= 7.5:
						_end_pursuit(p, "💨 ABGEHÄNGT! Du bist %s entkommen — Verfolgung abgebrochen!" % str(p["name"]))
				else:
					p["pursuit_escape_timer"] = maxf(0.0, float(p["pursuit_escape_timer"]) - delta * 0.6)
				if dist_ship <= INTERCEPT_RANGE and float(p["inspect_cooldown"]) <= 0.0 and not ship_docked:
					p["inspect_cooldown"] = INTERCEPT_COOLDOWN
					if combat != null:
						combat.begin_intercept(p)
					else:
						EventBus.log_message.emit("ZOLL", "%s: \"Unidentifizierter Kurs! Stoppen Sie sofort — Enter-Kontrolle wird eingeleitet!\"" % str(p["name"]))
						ship.start_customs_inspection()
		else:
			# Living Ecosystem: Lawful Patrols spot & actively chase Hostile Pirates across the sector (drawing them away on radar)!
			var chase_pirate: Dictionary = {}
			if str(p.get("disposition", "")) == "lawful":
				var best_pd := 1850.0
				for other in _patrols:
					if other == p or bool(other.get("dead", false)) or str(other.get("disposition", "")) != "hostile":
						continue
					var pd := pos.distance_to(other["pos"])
					if pd < best_pd:
						best_pd = pd
						chase_pirate = other

			if not chase_pirate.is_empty():
				p["hunting_pirate"] = true
				var to_pir: Vector2 = (chase_pirate["pos"] as Vector2) - pos
				heading = lerp_angle(heading, to_pir.angle(), clampf(delta * 2.2, 0.0, 1.0))
				var hunt_spd := float(p["route"].get("speed_ms", 110.0)) * 1.32
				if to_pir.length() < 340.0:
					hunt_spd *= 0.45
				pos += Vector2.RIGHT.rotated(heading) * hunt_spd * delta
			else:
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

		if ship_docked or hidden_neb:
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.75)
			continue

		var to_scan := ship_pos - pos
		var scan_dist := to_scan.length()
		var eff_cone := float(p["cone_range"]) * (1.0 - current_nebula_depth * 0.62)
		if scan_dist > eff_cone:
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.35)
			continue
		var ang_err := absf(wrapf(to_scan.angle() - heading, -PI, PI))
		if ang_err > float(p["cone_half"]):
			p["scan_progress"] = maxf(0.0, float(p["scan_progress"]) - delta * 0.35)
			continue

		var gain := float(p["scan_strength"])
		if _pods_block_los(pos, ship_pos):
			gain *= 0.22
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
				p["last_known_pos"] = ship_pos
				_start_pursuit(p)
			if float(p["decoy_slow_timer"]) <= 0.0:
				for pod in _pods:
					if pod.retrieved or pod.investigated or not pod.illegal:
						continue
					if pos.distance_to(pod.global_position) <= float(p["cone_range"]) * 0.85:
						pod.investigated = true
						p["decoy_slow_timer"] = 5.0
						EventBus.log_message.emit("KART", "%s untersucht den driftenden Container — dein echter Kurs liegt im Schatten!" % str(p["name"]))
						break
	nebula_evade_progress = best_evade if any_pursuing else 0.0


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

func step(delta: float, nebula_depth: float = 0.0) -> void:
	if ship == null:
		return
	current_nebula_depth = nebula_depth
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_step_location_kinematics(delta)
	_step_patrols(delta)
	if combat != null:
		combat.step(delta)
	_step_pod_retrieval()
	_step_docking_state(delta)
	_compute_telemetry()
	_update_docking_ambient_lights(delta)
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
	return _get_loc_by_id(loc_id)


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
	for loc in system_locations:
		var pos_arr: Array = loc.get("sector_pos", [0, 0])
		var lp := Vector2(float(pos_arr[0]), float(pos_arr[1]))
		if ship.global_position.distance_to(lp) <= float(loc.get("zone_radius", 2400.0)):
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


func _contact_for_loc(loc_id: String) -> Dictionary:
	for ct in contacts:
		if str(ct.get("location_id", "")) == loc_id:
			return ct
	return {}


func _contact_for_target() -> Dictionary:
	return _contact_for_loc(str(target_loc.get("id", "")))


func _collar_world_for(loc: Dictionary) -> Vector2:
	var dock: Dictionary = loc.get("dock", {})
	var offset: Array = dock.get("collar_offset", [0, 995])
	var ct := _contact_for_loc(str(loc.get("id", "")))
	var base: Vector2 = ct["pos"] if not ct.is_empty() else Vector2(float(loc.get("sector_pos", [0, 0])[0]), float(loc.get("sector_pos", [0, 0])[1]))
	var ang := float(ct.get("angle", deg_to_rad(float(loc.get("initial_angle_deg", 0.0)))))
	return base + Vector2(float(offset[0]), float(offset[1])).rotated(ang)


func _collar_world() -> Vector2:
	return _collar_world_for(target_loc)


func _pre_stage_point() -> Vector2:
	var dock: Dictionary = target_loc.get("dock", {})
	var nose := ship.get_nose_half_length() if ship != null else 300.0
	return _collar_world() - _approach_dir() * (nose + float(dock.get("pre_stage_dist", 460.0)))


func _final_dock_point() -> Vector2:
	var nose := ship.get_nose_half_length() if ship != null else 300.0
	return _collar_world() - _approach_dir() * (nose + 28.0)


func _max_safe_speed() -> float:
	var dock: Dictionary = target_loc.get("dock", {})
	return float(dock.get("max_safe_speed_ms", 24.0))


func _capture_angle_limit_deg() -> float:
	var piloting := int(GameState.captain.get("skills", {}).get("piloting", 2))
	return BASE_CAPTURE_ANGLE_DEG * (1.0 + 0.04 * float(piloting))


func _raw_telemetry() -> Dictionary:
	var collar := _collar_world()
	var a := _approach_dir()
	var dock_pt := _final_dock_point()
	var to_collar := dock_pt - ship.global_position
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
		"dist": ship.global_position.distance_to(dock_pt),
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
		ship.grid.add_damage(wall, "dock_scrape", 0.25 + 0.55 * intensity, "Dock-Crash: Leitplankenberührung")
		ship.queue_redraw()
	if GameState.credits >= fine:
		GameState.credits -= fine
		EventBus.log_message.emit("HAFEN", "HARTER AUFPRALL! Hüllenschaden + Hafenmeister-Strafe (%d Cr). Langsamere Annäherung!" % fine)
	else:
		EventBus.log_message.emit("HAFEN", "HARTER AUFPRALL! Hüllenschaden — Hafenmeister zieht das Pfand ein (Konto fast leer)!")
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
		EventBus.log_message.emit("DOCK", "SAUBER-DOCK bei %s! Hafenmeister erlässt die Gebühr & prämiert +%d Cr." % [loc_name, bonus])
	else:
		EventBus.log_message.emit("DOCK", "Mag-Clamps verriegelt bei %s. Werft, Crew-Markt, Triebwerke & Lackierung freigeschaltet." % loc_name)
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
	var loc := _get_loc_by_id(loc_id)
	if loc.is_empty():
		return
	target_loc = loc
	var a := _approach_dir_for(loc)
	var collar := _collar_world()
	var nose := ship.get_nose_half_length()
	ship.global_position = collar - a * (nose + 420.0)
	ship.rotation = a.angle()
	ship.velocity = a * 26.0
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
	var loc := _nearest_dockable_loc()
	return str(loc.get("name", "")) if not loc.is_empty() else ""


func begin_docking_approach() -> void:
	if ship == null or state != STATE_FREE_FLIGHT:
		return
	var loc := _nearest_dockable_loc()
	if loc.is_empty():
		EventBus.log_message.emit("DOCK", "Kein Andockziel in Reichweite (< %.0f m am Andock-Kragen)!" % DOCK_APPROACH_RANGE)
		return
	target_loc = loc
	_tug_phase = 1
	_set_state(STATE_MANEUVER)
	EventBus.log_message.emit("DOCK", "Manuelles Andock-Manöver bei %s — folge den Anflug-Lichtern in die grüne Fangzone! [R] Bremse, [T] Schlepper, [X] Schnelldock." % str(loc.get("name", "")))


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
		EventBus.log_message.emit("SCHNELLDOCK", "Nicht genug Credits für den Schnell-Dock-Pass (%d Cr)!" % express)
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
	EventBus.log_message.emit("SCHNELLDOCK", "Schnelldock-Pass eingelöst (-%d Cr) — Mag-Clamps ziehen dich sofort ins Schloss!" % express)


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
	var best_dist := DOCK_APPROACH_RANGE
	for loc in system_locations:
		if not bool(loc.get("dockable", false)):
			continue
		var collar := _collar_world_for(loc)
		var d := ship.global_position.distance_to(collar)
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
			draw_texture_rect(_collar_tex, Rect2(-92, -92, 184, 184), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(collar, 84.0, 0.0, TAU, 40, Color("#22E3FF"), 2.5)
		# Anflugachse & beleuchtete Fangzone (in Richtung anfliegendes Schiff: collar - a * dist!)
		var pre := _pre_stage_point()
		var cap_dist := float(dock.get("capture_dist", 190.0))
		var lat := float(dock.get("capture_lateral", 76.0))
		var perp := a.rotated(PI * 0.5)
		var in_win := bool(telemetry.get("in_window", false))
		var lateral_ok := float(telemetry.get("lateral", 999.0)) <= lat
		var speed_ok := absf(float(telemetry.get("vrel", 999.0))) <= float(dock.get("max_safe_speed_ms", 34.0))
		var corridor_col := Color("#3CE89E") if (in_win or (lateral_ok and speed_ok and state == STATE_MANEUVER)) else Color("#F2B134")

		# 1. Transluzente Fangzonen-Box direkt vor dem Andock-Kragen (klar erkennbar!)
		var cap_box := PackedVector2Array([
			collar + perp * lat,
			collar - perp * lat,
			collar - a * (cap_dist + 90.0) - perp * lat,
			collar - a * (cap_dist + 90.0) + perp * lat,
		])
		draw_colored_polygon(cap_box, Color(corridor_col.r, corridor_col.g, corridor_col.b, 0.24 if in_win else 0.13))
		draw_polyline(cap_box + PackedVector2Array([cap_box[0]]), Color(corridor_col.r, corridor_col.g, corridor_col.b, 0.88), 2.8)

		# 2. Korridor-Leitschienen RICHTIGHERUM nach außen (collar -> collar - a * dist)!
		for side in [-1.0, 1.0]:
			var base: Vector2 = collar + perp * lat * side
			var outer: Vector2 = base - a * 680.0
			draw_line(base, outer, Color(corridor_col.r, corridor_col.g, corridor_col.b, 0.70), 2.6)

		# 3. Sequenzierte Runway-Lichter + animierte Einflug-Chevrons (>>>) Richtung Kragen!
		var t := 0.0
		while t < 1.0:
			var p0 := pre.lerp(collar, t)
			var p1 := pre.lerp(collar, minf(t + 0.035, 1.0))
			draw_line(p0, p1, Color(0.13, 0.89, 1.0, 0.75), 2.6)
			t += 0.075

		for chev_i in range(4):
			var phase := fmod(_dock_anim_t * 0.9 + float(chev_i) * 0.25, 1.0)
			var d_chev := lerpf(640.0, 90.0, phase)
			var c_pt := collar - a * d_chev
			var c_alpha := sin(phase * PI) * 0.88
			var chevron := PackedVector2Array([
				c_pt - a * 24.0 - perp * (lat * 0.58),
				c_pt + a * 12.0,
				c_pt - a * 24.0 + perp * (lat * 0.58),
			])
			draw_polyline(chevron, Color(corridor_col.r, corridor_col.g, corridor_col.b, c_alpha), 3.4)

		# 4. Leuchtende Runway-Strobe-Punkte links & rechts entlang des Einflug-Korridors
		var step_dists: Array[float] = [620.0, 420.0, 230.0]
		for pair_i in range(3):
			var chase := 0.5 + 0.5 * sin(_dock_anim_t * 6.0 - float(pair_i) * 1.35)
			var r_dot := 7.0 + 4.5 * pow(chase, 2.0)
			var c_row: Vector2 = collar - a * step_dists[pair_i]
			for side in [-1.0, 1.0]:
				var lp: Vector2 = c_row + perp * lat * float(side)
				draw_circle(lp, r_dot * 2.2, Color(corridor_col.r, corridor_col.g, corridor_col.b, 0.30 * chase))
				draw_circle(lp, r_dot, Color(1.0, 0.98, 0.90, 0.58 + 0.42 * chase))

		draw_circle(pre, 11.0, Color(0.13, 0.89, 1.0, 0.92))
		draw_string(mono, pre + Vector2(22, 6), "ANFLUG-PUNKT (%d m)" % int(dock.get("pre_stage_dist", 460)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#22E3FF"))
		draw_string(mono, collar - a * (cap_dist * 0.65) + perp * (lat + 22.0), "FANGZONE" if not in_win else "FANGZONE BEREIT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, corridor_col)
		if is_cold_coasting():
			draw_string(mono, collar + Vector2(-110, -108), "COLD-COAST (SIG. 35%)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#3CE89E"))
	if state == STATE_TUG and _tug_tex != null:
		draw_set_transform(_tug_pos, _approach_dir().angle(), Vector2.ONE)
		draw_texture_rect(_tug_tex, Rect2(-70, -70, 140, 140), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pulse := 0.45 + 0.3 * sin(Time.get_ticks_msec() * 0.012)
		draw_line(_tug_pos, ship.global_position, Color(0.13, 0.89, 1.0, pulse), 4.0)
		draw_line(_tug_pos, ship.global_position, Color(0.85, 0.98, 1.0, pulse * 0.6), 1.8)