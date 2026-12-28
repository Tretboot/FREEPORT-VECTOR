class_name BoardedVesselEntity
extends Node2D
## Physical 2D Top-Down Walkable Coupled Ship / Wreck Deck + Pressurized Docking Bridge
## & Tactical Room-Targeted Teleporter / Beaming System (v0.1.2)!
##
## Couples physically airlock-to-airlock right beside the player's `ShipEntity` so the Captain
## and any crew/bots can literally walk across the illuminated docking umbilical from Ship A
## into Ship B's interior rooms — OR beam directly into any chosen tile/room when enemy
## shields are down!
##
## Physical Boarding Interactions:
##   - `JAMMED_DOOR`: Collapsed/fused bulkhead -> Cut open with Welding Torch (sparks, molten seam, faster with Vrix Tinkerer / Engineering!)
##   - `POWER_NODE`:  Dead power junction -> Transfer Emergency Power from player ship via live pulsing cyan umbilical cable!
##   - `SHIELD_GEN`:  Target ship Shield Generator -> Sabotage to drop shields & unlock Tactical Beaming!
##   - `SURVIVOR`:    Trapped survivor behind jammed door -> Rescue for Credits + Story progress + Crew recruitment!
##   - `LOOT_CRATE` / `SAFE`: Physical loot & credit vaults!
##   - `GUARD`:       Patrolling armed hostile guard on boarded ships (crew/security stun or duel!)

signal vessel_loot_collected(item_id: String, credits_gained: int, label: String)
signal survivor_rescued(vessel_name: String, credits_reward: int, story_hint: String)
signal vessel_shields_changed(shields: int)
signal vessel_status_updated(text: String)

const TS := 32.0

var active: bool = false
var layout_id: String = ""
var vessel_name: String = ""
var vessel_kind: String = "rescue"  # "rescue" | "heist" | "raid"
var target_contact_id: String = ""
var powered: bool = false
var shields: int = 0
var width: int = 12
var height: int = 8
var tiles: Array = []          # [y][x] -> tile type string
var airlock_tile: Vector2i = Vector2i(1, 3)

# Live interactive states on the boarded deck
var jammed_doors: Dictionary = {}   # Vector2i -> {progress: float (0..1), cut: bool, cutting_by: String}
var locked_doors: Dictionary = {}   # Vector2i -> bool (lockable DOOR / AIRLOCK bulkheads!)
var power_nodes: Dictionary = {}    # Vector2i -> {restored: bool}
var shield_gens: Dictionary = {}    # Vector2i -> {disabled: bool}
var loot_tiles: Dictionary = {}     # Vector2i -> {kind: "crate"|"safe", looted: bool, item_id: String, credits: int}
var survivors: Array[Dictionary] = [] # [{tile: Vector2i, pos: Vector2, rescued: bool, cry: String, name: String}]
var guards: Array[Dictionary] = []    # [{tile: Vector2i, pos: Vector2, hp: float, max_hp: float, stunned: bool, patrol_dir: int}]

# Away-team crew currently physically aboard THIS vessel (walked over OR beamed!)
var away_units: Array[Dictionary] = [] # [{unit_id: String, name: String, profile: Dictionary, tile: Vector2i, pos: Vector2, path: Array[Vector2], speed: float, weld_bonus: float, is_captain: bool, selected: bool, bubble: String, bubble_t: float, work_tile: Vector2i}]
var beam_vfx: Array[Dictionary] = []   # [{pos: Vector2, t: float, col: Color}]
var spark_vfx: Array[Dictionary] = []  # [{pos: Vector2, vel: Vector2, t: float, col: Color}]
var bridge_start_local: Vector2 = Vector2(-120, 0)  # Player airlock in this node's local space
var bridge_elbow_local: Vector2 = Vector2(-120, 32) # Starboard clearance elbow outside player hull
var bridge_end_local: Vector2 = Vector2.ZERO        # This vessel's airlock in local space
var beam_targeting_active: bool = false
var hover_tile: Vector2i = Vector2i(-1, -1)

var _anim_t: float = 0.0
var _rng := RandomNumberGenerator.new()
var _tex_weld: Texture2D
var _tex_scorch: Texture2D
var _tex_breach: Texture2D
var _tex_tele: Texture2D
var _power_light: PointLight2D
var _emergency_lights: Array[PointLight2D] = []


func _ready() -> void:
	_rng.randomize()
	visible = false
	z_index = 4
	_tex_weld = PortraitRenderer.load_tex("res://assets/sprites/damage/welded_seam.png")
	_tex_scorch = PortraitRenderer.load_tex("res://assets/sprites/damage/scorch_crater.png")
	_tex_breach = PortraitRenderer.load_tex("res://assets/sprites/damage/hull_breach_crack.png")
	_tex_tele = PortraitRenderer.load_tex("res://assets/sprites/damage/teleporter_ring.png")


func couple_to_player_ship(player_ship: ShipEntity, p_layout_id: String, p_name: String, p_contact_id: String = "", p_shields_override: int = -1) -> bool:
	var ldef := DataRegistry.get_by_id("boarding_layouts", p_layout_id)
	if ldef.is_empty():
		var all_l := DataRegistry.get_list("boarding_layouts")
		if all_l.is_empty():
			return false
		ldef = all_l[0]

	layout_id = str(ldef.get("id", p_layout_id))
	vessel_name = p_name
	vessel_kind = str(ldef.get("kind", "rescue"))
	target_contact_id = p_contact_id
	powered = bool(ldef.get("initial_powered", false))
	shields = p_shields_override if p_shields_override >= 0 else int(ldef.get("initial_shields", 0))
	width = int(ldef.get("grid_width", 12))
	height = int(ldef.get("grid_height", 8))
	var al_arr: Array = ldef.get("airlock_tile", [1, 3])
	airlock_tile = Vector2i(int(al_arr[0]), int(al_arr[1]))

	var legend: Dictionary = ldef.get("legend", {})
	var rows: Array = ldef.get("layout", [])
	tiles.clear()
	jammed_doors.clear()
	locked_doors.clear()
	power_nodes.clear()
	shield_gens.clear()
	loot_tiles.clear()
	survivors.clear()
	guards.clear()
	away_units.clear()
	beam_vfx.clear()
	spark_vfx.clear()
	beam_targeting_active = false

	var loot_pool: Array = ldef.get("loot_items", ["legal_reactor_coils", "contra_data_cores"])
	var cry := str(ldef.get("survivor_cry", "Hilfe! Das Schott klemmt — holt uns hier raus!"))

	for y in range(height):
		var row_arr: Array = []
		var row_str := str(rows[y]) if y < rows.size() else ".".repeat(width)
		for x in range(width):
			var ch := row_str.substr(x, 1) if x < row_str.length() else "."
			var tt := str(legend.get(ch, "VOID"))
			row_arr.append(tt)
			var gp := Vector2i(x, y)
			match tt:
				"JAMMED_DOOR":
					jammed_doors[gp] = {"progress": 0.0, "cut": false, "cutting_by": ""}
				"POWER_NODE":
					power_nodes[gp] = {"restored": powered}
				"SHIELD_GEN":
					shield_gens[gp] = {"disabled": shields <= 0}
				"LOOT_CRATE":
					var iid := str(loot_pool[_rng.randi() % maxi(1, loot_pool.size())])
					loot_tiles[gp] = {"kind": "crate", "looted": false, "item_id": iid, "credits": _rng.randi_range(240, 440)}
				"SAFE":
					loot_tiles[gp] = {"kind": "safe", "looted": false, "item_id": "", "credits": _rng.randi_range(650, 1050)}
				"SURVIVOR":
					survivors.append({
						"tile": gp,
						"pos": tile_to_local(gp),
						"rescued": false,
						"cry": cry,
						"name": "Überlebender",
					})
				"GUARD_SPAWN":
					guards.append({
						"tile": gp,
						"pos": tile_to_local(gp),
						"hp": 75.0,
						"max_hp": 75.0,
						"stunned": false,
						"patrol_dir": 1,
						"fire_cd": 1.2,
					})
		tiles.append(row_arr)

	# Position right alongside player's ship on the Starboard-Right side (+X/+Y in ship-local space)
	# with an illuminated elbow docking umbilical that clears the outer hull cleanly at ANY ship rotation!
	var p_air := player_ship.grid.find_tile_of_type("AIRLOCK")
	if p_air == Vector2i(-1, -1):
		p_air = player_ship.grid.captain_spawn
	var p_air_local := player_ship.grid.tile_to_local_center(p_air)
	var player_right_x := float(player_ship.grid.width) * TS * 0.5
	var max_solid_x := -1
	for py in range(player_ship.grid.height):
		for px in range(player_ship.grid.width):
			if player_ship.grid.get_tile(Vector2i(px, py)) != "VOID":
				max_solid_x = maxi(max_solid_x, px)
	if max_solid_x >= 0:
		player_right_x = (float(max_solid_x) + 1.0) * TS - float(player_ship.grid.width) * TS * 0.5
	var own_air_local := tile_to_local(airlock_tile)
	var own_left_extent := -own_air_local.x + TS * 0.5
	var elbow_drop := 34.0
	var gap_px := 92.0
	var offset_from_ship := Vector2(player_right_x + gap_px + own_left_extent, p_air_local.y + elbow_drop - own_air_local.y)
	rotation = player_ship.rotation
	global_position = player_ship.to_global(offset_from_ship)
	bridge_start_local = to_local(player_ship.to_global(p_air_local))
	bridge_elbow_local = to_local(player_ship.to_global(p_air_local + Vector2(0.0, elbow_drop)))
	bridge_end_local = own_air_local

	_rebuild_lights()
	active = true
	visible = true
	EventBus.boarding_bridge_toggled.emit(true, vessel_name)
	vessel_status_updated.emit("SCHLEUSENBRÜCKE GEKOPPELT: %s — Crew über Brücke schicken oder [⚡ BEAMEN]!" % vessel_name)
	queue_redraw()
	return true


## Returns ideal camera offset in player_ship local space so BOTH open interiors + bridge
## sit centered in the unobstructed right-side viewport (accounting for the 332px left Squad HUD!).
func get_ideal_camera_local_offset(player_ship: ShipEntity) -> Vector2:
	if player_ship == null or not active:
		return Vector2.ZERO
	var coupled_local := player_ship.to_local(global_position)
	var mid_x := coupled_local.x * 0.44 - 135.0
	var mid_y := coupled_local.y * 0.35
	return Vector2(mid_x, mid_y)


func decouple() -> void:
	if not active:
		return
	active = false
	visible = false
	beam_targeting_active = false
	away_units.clear()
	EventBus.boarding_bridge_toggled.emit(false, vessel_name)
	queue_redraw()


func _rebuild_lights() -> void:
	for lt in _emergency_lights:
		if is_instance_valid(lt):
			lt.queue_free()
	_emergency_lights.clear()
	if _power_light != null and is_instance_valid(_power_light):
		_power_light.queue_free()
	var rad := ShipEntity._build_radial_light_texture(128)
	_power_light = PointLight2D.new()
	_power_light.texture = rad
	_power_light.position = Vector2.ZERO
	_power_light.color = Color("#22E3FF") if powered else Color("#F2B134")
	_power_light.energy = 0.55 if powered else 0.24
	_power_light.texture_scale = 5.5 if powered else 3.2
	_power_light.range_z_min = -10
	_power_light.range_z_max = 30
	add_child(_power_light)


func get_grid_center() -> Vector2:
	return Vector2(float(width) * TS * 0.5, float(height) * TS * 0.5)


func tile_to_local(gp: Vector2i) -> Vector2:
	return Vector2((float(gp.x) + 0.5) * TS, (float(gp.y) + 0.5) * TS) - get_grid_center()


func local_to_tile(lp: Vector2) -> Vector2i:
	var shifted := lp + get_grid_center()
	return Vector2i(int(floorf(shifted.x / TS)), int(floorf(shifted.y / TS)))


func is_in_bounds(gp: Vector2i) -> bool:
	return gp.x >= 0 and gp.y >= 0 and gp.x < width and gp.y < height


func get_tile(gp: Vector2i) -> String:
	if not is_in_bounds(gp):
		return "VOID"
	return str(tiles[gp.y][gp.x])


func is_walkable(gp: Vector2i) -> bool:
	var tt := get_tile(gp)
	if tt in ["VOID", "WALL", "BREACH"]:
		return false
	if bool(locked_doors.get(gp, false)):
		return false
	if tt == "JAMMED_DOOR":
		var jd: Dictionary = jammed_doors.get(gp, {})
		return bool(jd.get("cut", false))
	return true


func toggle_door_lock(gp: Vector2i) -> Dictionary:
	var tt := get_tile(gp)
	if tt != "DOOR" and tt != "AIRLOCK":
		return {"ok": false, "locked": false}
	var nxt := not bool(locked_doors.get(gp, false))
	locked_doors[gp] = nxt
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "airlock_hiss" if not nxt else "dock_clamp", 1.12, -7.0)
	vessel_status_updated.emit("🔒 Schott %s auf %s!" % ["VERRIEGELT" if nxt else "GEÖFFNET", vessel_name])
	queue_redraw()
	return {"ok": true, "locked": nxt}


func is_point_on_bridge(world_pos: Vector2) -> bool:
	if not active:
		return false
	var lp := to_local(world_pos)
	for seg in [[bridge_start_local, bridge_elbow_local], [bridge_elbow_local, bridge_end_local]]:
		var p0: Vector2 = seg[0]
		var p1: Vector2 = seg[1]
		var closest := Geometry2D.get_closest_point_to_segment(lp, p0, p1)
		if lp.distance_to(closest) <= 26.0:
			return true
	return false


func is_captain_aboard() -> bool:
	for au in away_units:
		if bool(au.get("is_captain", false)):
			return true
	return false


## Smooth WASD movement for the Captain directly across the Airlock Bridge and inside the coupled ship!
func step_captain_wasd(mv_local: Vector2, delta: float, player_ship: ShipEntity) -> bool:
	if not active or player_ship == null or player_ship.captain_unit == null:
		return false
	var cap_au: Dictionary = {}
	var cap_idx := -1
	for i in range(away_units.size()):
		if bool(away_units[i].get("is_captain", false)):
			cap_au = away_units[i]
			cap_idx = i
			break

	# Case A: Captain still on player ship -> step through unlocked Airlock onto bridge!
	if cap_idx < 0:
		var p_air := player_ship.grid.find_tile_of_type("AIRLOCK")
		if p_air == Vector2i(-1, -1):
			return false
		var cur_gp := player_ship.captain_unit.current_tile
		var near_air := absi(cur_gp.x - p_air.x) + absi(cur_gp.y - p_air.y) <= 1
		if near_air and (mv_local.y > 0.35 or mv_local.x > 0.35):
			if player_ship.grid.is_airlock_locked():
				player_ship.captain_unit.show_bubble("🔒 Schleuse verriegelt! [O] zum Öffnen!", 2.0)
				return false
			if bool(locked_doors.get(airlock_tile, false)):
				vessel_status_updated.emit("🔒 Ziel-Schleuse verriegelt! Klicke [🚪 SCHLEUSE] oder [O] zum Öffnen.")
				return false
			deploy_unit_via_bridge(player_ship.captain_unit)
			return true
		return false

	# Case B: Captain IS aboard coupled vessel -> smooth WASD movement + walk back across airlock!
	if mv_local.length() < 0.15:
		return true
	# Clear automated waypoint path when player steers manually with WASD
	cap_au["path"] = [] as Array[Vector2]
	var cur_pos: Vector2 = cap_au["pos"]
	var spd := float(cap_au.get("speed", 112.0))
	var next_pos := cur_pos + mv_local.normalized() * spd * delta
	var cur_gp: Vector2i = local_to_tile(cur_pos)
	var next_gp: Vector2i = local_to_tile(next_pos)

	# Stepping left (-X) out of the coupled vessel's Airlock returns Captain cleanly to player's ship!
	if (cur_gp == airlock_tile or cur_pos.distance_to(bridge_end_local) < 28.0) and mv_local.x < -0.45:
		if not player_ship.grid.is_airlock_locked() and not bool(locked_doors.get(airlock_tile, false)):
			var src: CrewUnit = cap_au.get("source_unit")
			away_units.remove_at(cap_idx)
			if src != null and is_instance_valid(src):
				var p_air := player_ship.grid.find_tile_of_type("AIRLOCK")
				var ret_gp := p_air if p_air != Vector2i(-1, -1) else player_ship.grid.captain_spawn
				src.current_tile = ret_gp
				src.position = player_ship.grid.tile_to_local_center(ret_gp) + Vector2(0, -10)
				src.visible = true
				src.show_bubble("Zurück durch die Schleuse!", 2.0)
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "airlock_hiss", 0.96, -7.0)
			queue_redraw()
			return true

	# If standing on bridge segment, smoothly allow walking along bridge into airlock
	if not is_in_bounds(next_gp) or get_tile(next_gp) == "VOID":
		if cur_pos.distance_to(bridge_end_local) <= 180.0 and mv_local.x > 0.2:
			cap_au["pos"] = cur_pos.move_toward(bridge_end_local, spd * delta)
			cap_au["tile"] = airlock_tile
			queue_redraw()
		return true

	# Walkable move OR auto-interact when bumping interactive object (Jammed Door / Power Node / Loot / Survivor)!
	if is_walkable(next_gp):
		cap_au["pos"] = next_pos
		cap_au["tile"] = next_gp
		var ntt := get_tile(next_gp)
		if ntt in ["POWER_NODE", "SHIELD_GEN", "LOOT_CRATE", "SAFE", "SURVIVOR"]:
			cap_au["work_tile"] = next_gp
	else:
		var btt := get_tile(next_gp)
		if btt == "JAMMED_DOOR" and not bool(jammed_doors.get(next_gp, {}).get("cut", false)):
			cap_au["work_tile"] = next_gp
			cap_au["bubble"] = "🔥 Schweiße Schott auf!"
			cap_au["bubble_t"] = 1.2
		elif bool(locked_doors.get(next_gp, false)):
			cap_au["bubble"] = "🔒 Tür verriegelt! [O] öffnen"
			cap_au["bubble_t"] = 1.4
	queue_redraw()
	return true


func is_beamable_tile(gp: Vector2i) -> bool:
	return is_walkable(gp)


## Sends a player crew unit across the physical Docking Umbilical Bridge onto this vessel!
func deploy_unit_via_bridge(u: CrewUnit) -> bool:
	if not active or u == null or u.is_disabled:
		return false
	for existing in away_units:
		if str(existing["unit_id"]) == u.unit_id:
			return false
	var weld_bonus := 1.65 if (str(u.visual_profile.get("species_id", "")) == "vrix_tinkerer" or str(u.visual_profile.get("body_type_id", "")) == "tiny_tinkerer") else (1.30 if "REPAIR" in u.programs else 1.0)
	var start_p := bridge_start_local
	var entry_p := tile_to_local(airlock_tile)
	var au := {
		"unit_id": u.unit_id,
		"name": u.display_name,
		"profile": u.visual_profile.duplicate(true),
		"tile": airlock_tile,
		"pos": start_p,
		"path": [bridge_elbow_local, entry_p] as Array[Vector2],
		"speed": u.move_speed,
		"weld_bonus": weld_bonus,
		"is_captain": u.kind == CrewUnit.Kind.CAPTAIN,
		"selected": true,
		"bubble": "Überquere Schleusenbrücke!",
		"bubble_t": 2.6,
		"work_tile": Vector2i(-1, -1),
		"source_unit": u,
	}
	u.visible = false
	away_units.append(au)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "airlock_hiss", 1.05, -6.0)
	queue_redraw()
	return true


## Tactical Room-Targeted Beaming! Requires enemy shields == 0!
func beam_unit_to_tile(u: CrewUnit, target_gp: Vector2i) -> Dictionary:
	if not active:
		return {"ok": false, "reason": "Kein Zielschiff gekoppelt."}
	if shields > 0:
		return {"ok": false, "reason": "FEINDLICHE SCHILDE AKTIV (%d%%)! Beamen blockiert — erst Schilde ausschalten!" % shields}
	if not is_beamable_tile(target_gp):
		return {"ok": false, "reason": "Zielkachel nicht begehbar (Wand/Vakuum)!"}
	# Check if already on board -> intra-ship beam!
	for existing in away_units:
		if str(existing["unit_id"]) == u.unit_id:
			var old_p: Vector2 = existing["pos"]
			var new_p := tile_to_local(target_gp)
			beam_vfx.append({"pos": old_p, "t": 1.0, "col": Color("#22E3FF")})
			beam_vfx.append({"pos": new_p, "t": 1.0, "col": Color("#3CE89E")})
			existing["pos"] = new_p
			existing["tile"] = target_gp
			existing["path"] = [] as Array[Vector2]
			existing["bubble"] = "⚡ Auf Zielpunkt gebeamt!"
			existing["bubble_t"] = 2.4
			EventBus.crew_beamed.emit(u.unit_id, true, target_gp)
			return {"ok": true, "reason": "%s punktgenau gebeamt nach (%d,%d)!" % [u.display_name, target_gp.x, target_gp.y]}

	var weld_bonus := 1.65 if (str(u.visual_profile.get("species_id", "")) == "vrix_tinkerer" or str(u.visual_profile.get("body_type_id", "")) == "tiny_tinkerer") else (1.30 if "REPAIR" in u.programs else 1.0)
	var dest_p := tile_to_local(target_gp)
	var au := {
		"unit_id": u.unit_id,
		"name": u.display_name,
		"profile": u.visual_profile.duplicate(true),
		"tile": target_gp,
		"pos": dest_p,
		"path": [] as Array[Vector2],
		"speed": u.move_speed,
		"weld_bonus": weld_bonus,
		"is_captain": u.kind == CrewUnit.Kind.CAPTAIN,
		"selected": true,
		"bubble": "⚡ Materialisiert! Bereit!",
		"bubble_t": 2.8,
		"work_tile": Vector2i(-1, -1),
		"source_unit": u,
	}
	u.visible = false
	away_units.append(au)
	beam_vfx.append({"pos": dest_p, "t": 1.0, "col": Color("#22E3FF")})
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_motif"):
		am.call("play_motif", "synth_lead", [0, 5, 12], 0.08, -7.0)
	EventBus.crew_beamed.emit(u.unit_id, true, target_gp)
	queue_redraw()
	return {"ok": true, "reason": "⚡ %s direkt in Raum (%d,%d) gebeamt!" % [u.display_name, target_gp.x, target_gp.y]}


## Recalls all away-team members safely back onto the player's ship (via bridge or emergency beam)!
func recall_all_away_units() -> int:
	var cnt := away_units.size()
	for au in away_units:
		beam_vfx.append({"pos": au["pos"], "t": 1.0, "col": Color("#F2B134")})
		var src: Variant = au.get("source_unit")
		if src != null and is_instance_valid(src):
			(src as CrewUnit).visible = true
			(src as CrewUnit).show_bubble("Zurück an Bord!", 2.2)
		EventBus.crew_beamed.emit(str(au["unit_id"]), false, Vector2i.ZERO)
	away_units.clear()
	if cnt > 0:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_motif"):
			am.call("play_motif", "synth_lead", [12, 7, 0], 0.08, -7.0)
	queue_redraw()
	return cnt


func _find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	if start == goal:
		return [start]
	var q: Array[Vector2i] = [start]
	var came: Dictionary = {start: start}
	var goal_walk := is_walkable(goal)
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		if cur == goal:
			break
		if not goal_walk and absi(cur.x - goal.x) + absi(cur.y - goal.y) == 1:
			goal = cur
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + d
			if not is_in_bounds(nxt) or came.has(nxt):
				continue
			if is_walkable(nxt) or nxt == goal:
				came[nxt] = cur
				q.append(nxt)
	if not came.has(goal):
		return []
	var rev: Array[Vector2i] = []
	var c := goal
	while c != start:
		rev.append(c)
		c = came[c]
	rev.append(start)
	rev.reverse()
	return rev


## Handles LMB or RMB interaction inside the coupled vessel's world bounds (or on the bridge)!
func handle_world_click(world_pos: Vector2, is_rmb: bool, player_ship: ShipEntity) -> bool:
	if not active:
		return false
	var lp := to_local(world_pos)
	var gp := local_to_tile(lp)
	# Clicking directly on the Pressurized Docking Bridge walks selected crew right across!
	if (not is_in_bounds(gp) or get_tile(gp) == "VOID"):
		if is_point_on_bridge(world_pos):
			if player_ship.grid.is_airlock_locked():
				vessel_status_updated.emit("🔒 Eigene Luftschleuse verriegelt! Öffne sie erst über [🚪 SCHLEUSE] oder [O].")
				return true
			var d_list: Array[CrewUnit] = []
			for u in player_ship.units:
				if u.selected and not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
					d_list.append(u)
			if d_list.is_empty() and player_ship.captain_unit != null:
				d_list.append(player_ship.captain_unit)
			for u in d_list:
				deploy_unit_via_bridge(u)
			return true
		return false

	# Right-click OR Shift+LMB on a DOOR / AIRLOCK toggles bulkhead lock/unlock!
	var clicked_tt := get_tile(gp)
	if (is_rmb or Input.is_key_pressed(KEY_SHIFT)) and (clicked_tt == "DOOR" or clicked_tt == "AIRLOCK"):
		toggle_door_lock(gp)
		return true

	# 1. Tactical Teleporter Beam Target Mode!
	if beam_targeting_active and not is_rmb:
		var targets_to_beam: Array[CrewUnit] = []
		for u in player_ship.units:
			if u.selected and not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
				targets_to_beam.append(u)
		if targets_to_beam.is_empty() and player_ship.captain_unit != null:
			targets_to_beam.append(player_ship.captain_unit)
		var any_ok := false
		for i in range(targets_to_beam.size()):
			var dest := gp
			if i > 0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if is_beamable_tile(gp + d):
						dest = gp + d
						break
			var res := beam_unit_to_tile(targets_to_beam[i], dest)
			vessel_status_updated.emit(str(res.get("reason", "")))
			if bool(res.get("ok", false)):
				any_ok = true
		if any_ok:
			beam_targeting_active = false
		return true

	# 2. If no away units deployed yet, automatically march Captain (+ selected crew) across the Docking Bridge!
	if away_units.is_empty():
		if player_ship.grid.is_airlock_locked():
			vessel_status_updated.emit("🔒 Eigene Luftschleuse verriegelt! Erst [🚪 SCHLEUSE] oder [O] öffnen.")
			return true
		if bool(locked_doors.get(airlock_tile, false)):
			vessel_status_updated.emit("🔒 Ziel-Schleuse ist verriegelt! [RMB] auf Schleuse zum Öffnen.")
			return true
		var deploy_list: Array[CrewUnit] = []
		for u in player_ship.units:
			if u.selected and not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
				deploy_list.append(u)
		if deploy_list.is_empty() and player_ship.captain_unit != null:
			deploy_list.append(player_ship.captain_unit)
		for u in deploy_list:
			deploy_unit_via_bridge(u)

	# 3. Order all away units toward the clicked tile (walk / weld jammed door / restore power / loot / rescue)!
	for au in away_units:
		var path_tiles := _find_path(au["tile"], gp)
		if not path_tiles.is_empty():
			var wpath: Array[Vector2] = []
			for i in range(1, path_tiles.size()):
				wpath.append(tile_to_local(path_tiles[i]))
			au["path"] = wpath
			au["work_tile"] = gp
			var tt := get_tile(gp)
			if tt == "JAMMED_DOOR" and not bool(jammed_doors.get(gp, {}).get("cut", false)):
				au["bubble"] = "🔥 Setze Schweißbrenner an!"
				au["bubble_t"] = 2.6
			elif tt == "POWER_NODE" and not bool(power_nodes.get(gp, {}).get("restored", false)):
				au["bubble"] = "⚡ Verlege Notstrom-Kabel!"
				au["bubble_t"] = 2.6
			elif tt == "SHIELD_GEN" and not bool(shield_gens.get(gp, {}).get("disabled", false)):
				au["bubble"] = "🛡 Sabotiere Schildgenerator!"
				au["bubble_t"] = 2.6
	queue_redraw()
	return true


func update_hover(world_pos: Vector2) -> String:
	if not active:
		return ""
	var lp := to_local(world_pos)
	var gp := local_to_tile(lp)
	if not is_in_bounds(gp) or get_tile(gp) == "VOID":
		hover_tile = Vector2i(-1, -1)
		if is_point_on_bridge(world_pos):
			return "⚓ SCHLEUSENBRÜCKE — [Klick] Crew rüberschicken  |  [E] Abkoppeln"
		return ""
	hover_tile = gp
	queue_redraw()
	if beam_targeting_active:
		if shields > 0:
			return "⚡ BEAMEN BLOCKIERT — Zielschilde aktiv (%d%%)!" % shields
		return "⚡ TELEPORTER-ZIEL (%d,%d) — [LMB] Crew punktgenau hierher beamen!" % [gp.x, gp.y]
	var tt := get_tile(gp)
	match tt:
		"DOOR", "AIRLOCK":
			var lkd := bool(locked_doors.get(gp, false))
			return "🔒 %s (%s) — [RMB / Shift+Klick / O] %s!" % [
				"LUFTSCHLEUSE" if tt == "AIRLOCK" else "SCHOTT-TÜR",
				"VERRIEGELT" if lkd else "OFFEN",
				"Öffnen" if lkd else "Verriegeln",
			]
		"JAMMED_DOOR":
			var jd: Dictionary = jammed_doors.get(gp, {})
			if bool(jd.get("cut", false)):
				return "Aufgeschweißtes Schott (Begehbar)"
			return "🔥 EINGESTÜRZTES SCHOTT (%d%%) — [Klick] Mit Schweißbrenner aufschneiden!" % int(float(jd.get("progress", 0.0)) * 100.0)
		"POWER_NODE":
			return "⚡ ENERGIEVERTEILER (%s) — [Klick] Notstrom von eigenem Schiff einspeisen!" % ("AKTIV" if powered else "TOT")
		"SHIELD_GEN":
			return "🛡 SCHILDGENERATOR (%s) — [Klick] Ausschalten um Teleporter/Beamen freizuschalten!" % ("DEAKTIVIERT" if shields <= 0 else "AKTIV")
		"LOOT_CRATE":
			var lt: Dictionary = loot_tiles.get(gp, {})
			return "📦 BERGUNGS-FRACHT (%s)" % ("GEPLÜNDERT" if bool(lt.get("looted", false)) else "[Klick] Einsammeln!")
		"SAFE":
			var sf: Dictionary = loot_tiles.get(gp, {})
			return "🔐 BORD-TRESOR (%s)" % ("GEKNACKT" if bool(sf.get("looted", false)) else "[Klick] Aufbrechen!")
		"SURVIVOR":
			return "🆘 ÜBERLEBENDER — [Klick] Befreien & an Bord holen!"
	return "GEKOPPELTES DECK: %s — [Klick] Crew über Schleusenbrücke bewegen!" % vessel_name


func _process(delta: float) -> void:
	if not active:
		return
	_anim_t += delta

	# Update transient Beam & Welding Spark VFX
	for i in range(beam_vfx.size() - 1, -1, -1):
		beam_vfx[i]["t"] = float(beam_vfx[i]["t"]) - delta * 1.4
		if float(beam_vfx[i]["t"]) <= 0.0:
			beam_vfx.remove_at(i)
	for j in range(spark_vfx.size() - 1, -1, -1):
		spark_vfx[j]["pos"] = (spark_vfx[j]["pos"] as Vector2) + (spark_vfx[j]["vel"] as Vector2) * delta
		spark_vfx[j]["t"] = float(spark_vfx[j]["t"]) - delta * 2.2
		if float(spark_vfx[j]["t"]) <= 0.0:
			spark_vfx.remove_at(j)

	if GameState.game_paused:
		queue_redraw()
		return

	# Step away-team units walking across bridge & executing physical interactions!
	for au in away_units:
		if float(au["bubble_t"]) > 0.0:
			au["bubble_t"] = maxf(0.0, float(au["bubble_t"]) - delta)
			if float(au["bubble_t"]) <= 0.0:
				au["bubble"] = ""
		var path: Array = au["path"]
		if not path.is_empty():
			var nxt: Vector2 = path[0]
			var p: Vector2 = au["pos"]
			p = p.move_toward(nxt, float(au["speed"]) * delta)
			au["pos"] = p
			if p.distance_to(nxt) < 2.5:
				au["pos"] = nxt
				path.remove_at(0)
				var t_now := local_to_tile(nxt)
				if is_in_bounds(t_now):
					au["tile"] = t_now
		else:
			_step_unit_interaction(au, delta)

	# Step patrolling hostile guards & crew takedowns
	for g in guards:
		if bool(g["stunned"]):
			continue
		for au in away_units:
			if (au["pos"] as Vector2).distance_to(g["pos"] as Vector2) <= 44.0:
				g["hp"] = float(g["hp"]) - delta * 34.0
				if _rng.randf() < 0.25:
					spark_vfx.append({"pos": g["pos"], "vel": Vector2(_rng.randf_range(-50, 50), _rng.randf_range(-50, 50)), "t": 0.4, "col": Color("#FF3E8A")})
				if float(g["hp"]) <= 0.0:
					g["stunned"] = true
					au["bubble"] = "Wache außer Gefecht!"
					au["bubble_t"] = 2.6
					vessel_status_updated.emit("Bord-Wache überwältigt! Weg zum Tresor ist frei!")

	queue_redraw()


func _step_unit_interaction(au: Dictionary, delta: float) -> void:
	var wtile: Vector2i = au["work_tile"]
	if wtile == Vector2i(-1, -1):
		return
	var cur: Vector2i = au["tile"]
	if absi(cur.x - wtile.x) + absi(cur.y - wtile.y) > 1:
		return

	var tt := get_tile(wtile)
	if tt == "JAMMED_DOOR":
		var jd: Dictionary = jammed_doors.get(wtile, {})
		if not bool(jd.get("cut", false)):
			var eng_s := float(GameState.captain.get("skills", {}).get("engineering", 3))
			var rate := (0.28 + eng_s * 0.03) * float(au.get("weld_bonus", 1.0))
			jd["progress"] = minf(1.0, float(jd["progress"]) + delta * rate)
			# Welding Torch shower of molten orange/white sparks!
			var wp := tile_to_local(wtile)
			if _rng.randf() < 0.65:
				spark_vfx.append({
					"pos": wp + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
					"vel": Vector2(_rng.randf_range(-65, 65), _rng.randf_range(-65, 65)),
					"t": 0.45,
					"col": Color("#FFB833") if _rng.randf() < 0.7 else Color("#FFF4CC"),
				})
			if float(jd["progress"]) >= 1.0:
				jd["cut"] = true
				au["work_tile"] = Vector2i(-1, -1)
				au["bubble"] = "Schott aufgeschweißt! Weg frei!"
				au["bubble_t"] = 3.0
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					am.call("play_sfx", "hull_scrape", 1.25, -5.0)
				vessel_status_updated.emit("🔥 Eingestürztes Schott mit dem Schweißbrenner aufgeschnitten!")
	elif tt == "POWER_NODE":
		var pn: Dictionary = power_nodes.get(wtile, {})
		if not bool(pn.get("restored", false)):
			pn["restored"] = true
			powered = true
			if _power_light != null:
				_power_light.color = Color("#22E3FF")
				_power_light.energy = 0.62
				_power_light.texture_scale = 6.2
			au["work_tile"] = Vector2i(-1, -1)
			au["bubble"] = "⚡ Notstrom vom Schiff aktiv!"
			au["bubble_t"] = 3.2
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_motif"):
				am.call("play_motif", "synth_lead", [0, 4, 7], 0.10, -7.0)
			vessel_status_updated.emit("⚡ Notstrom über Schleusen-Kabel eingespeist — Wrack-Beleuchtung & Systeme wieder online!")
	elif tt == "SHIELD_GEN":
		var sg: Dictionary = shield_gens.get(wtile, {})
		if not bool(sg.get("disabled", false)):
			sg["disabled"] = true
			shields = 0
			au["work_tile"] = Vector2i(-1, -1)
			au["bubble"] = "🛡 Schilde AUS! Beamen frei!"
			au["bubble_t"] = 3.2
			vessel_shields_changed.emit(0)
			vessel_status_updated.emit("🛡 Schildgenerator sabotiert! Schilde auf 0% — Taktisches Beamen ist jetzt frei!")
	elif tt == "LOOT_CRATE" or tt == "SAFE":
		var lt: Dictionary = loot_tiles.get(wtile, {})
		if not bool(lt.get("looted", false)):
			lt["looted"] = true
			au["work_tile"] = Vector2i(-1, -1)
			var cr := int(lt.get("credits", 300))
			var iid := str(lt.get("item_id", ""))
			var lbl := "Tresor geknackt" if tt == "SAFE" else "Frachtkiste geborgen"
			au["bubble"] = "📦 %s (+%d Cr)!" % [lbl, cr]
			au["bubble_t"] = 3.0
			vessel_loot_collected.emit(iid, cr, lbl)
	elif tt == "SURVIVOR":
		for surv in survivors:
			if surv["tile"] == wtile and not bool(surv["rescued"]):
				surv["rescued"] = true
				au["work_tile"] = Vector2i(-1, -1)
				au["bubble"] = "Überlebender befreit!"
				au["bubble_t"] = 3.2
				var bonus := 1250 if powered else 950
				survivor_rescued.emit(vessel_name, bonus, "Überlebender & Vektor-Blackbox physisch aus %s gerettet!" % vessel_name)


func _draw() -> void:
	if not active:
		return
	var mono := UiThemeFactory.get_mono_font()

	# 1. Pressurized Walkable Docking Umbilical Bridge (2-segment elbow clearing player hull) + Power Cable!
	var segs := [
		[bridge_start_local, bridge_elbow_local],
		[bridge_elbow_local, bridge_end_local],
	]
	var led_c := Color("#22E3FF") if powered else Color("#F2B134")
	for seg in segs:
		var p0: Vector2 = seg[0]
		var p1: Vector2 = seg[1]
		var b_dir := p1 - p0
		var b_len := b_dir.length()
		if b_len <= 4.0:
			continue
		var ang := b_dir.angle()
		draw_set_transform(p0, ang, Vector2.ONE)
		draw_rect(Rect2(-14, -22, b_len + 28, 44), Color("#0B1220"))
		draw_rect(Rect2(-12, -18, b_len + 24, 36), Color("#263A54"))
		draw_rect(Rect2(-10, -12, b_len + 20, 24), Color("#5D7490"))
		var rx := 10.0
		while rx < b_len - 8.0:
			draw_line(Vector2(rx, -18), Vector2(rx, 18), Color("#1A283D"), 2.2)
			rx += 22.0
		draw_line(Vector2(-8, -12), Vector2(b_len + 8, -12), led_c, 2.2)
		draw_line(Vector2(-8, 12), Vector2(b_len + 8, 12), led_c, 2.2)
		if powered:
			var pulse_x := fmod(_anim_t * 95.0, maxf(16.0, b_len))
			draw_line(Vector2(0, 0), Vector2(b_len, 0), Color(0.13, 0.89, 1.0, 0.58), 3.0)
			draw_circle(Vector2(pulse_x, 0), 4.8, Color("#A8F8FF"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Reinforced Elbow Coupling Joint Ring
	draw_circle(bridge_elbow_local, 18.0, Color("#263A54"))
	draw_circle(bridge_elbow_local, 12.0, Color("#5D7490"))
	draw_arc(bridge_elbow_local, 14.0, 0.0, TAU, 20, led_c, 2.2)

	# 2. Boarded Vessel Exterior Hull Frame & Interior Deck Tiles!
	var half := get_grid_center()
	var dark_tint := Color(1.0, 1.0, 1.0, 1.0) if powered else Color(0.54, 0.60, 0.72, 1.0)
	for y in range(height):
		for x in range(width):
			var gp := Vector2i(x, y)
			var tt := get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * TS, y * TS) - half, Vector2(TS, TS))
			if tt == "WALL":
				draw_rect(r, Color("#1E2E45") * dark_tint)
				draw_rect(r.grow(-2), Color("#384E6B") * dark_tint)
				draw_rect(r, Color("#0B1220"), false, 2.0)
			else:
				var fcol := Color("#4B607A") if tt == "CORRIDOR" else Color("#5E738E")
				if tt == "AIRLOCK":
					fcol = Color("#4C5F73")
				elif tt == "BREACH":
					fcol = Color("#131C2B")
				draw_rect(r, fcol * dark_tint)
				draw_rect(r, Color(0.05, 0.09, 0.16, 0.35), false, 1.0)

				if tt == "AIRLOCK":
					var al_lkd := bool(locked_doors.get(gp, false))
					draw_rect(r.grow(-3), Color("#E63956") if al_lkd else Color("#3CE89E"), false, 2.4)
					if al_lkd:
						draw_line(r.position + Vector2(4, 10), r.position + Vector2(TS - 4, 10), Color("#E63956"), 2.4)
						draw_line(r.position + Vector2(4, 22), r.position + Vector2(TS - 4, 22), Color("#E63956"), 2.4)
				elif tt == "DOOR":
					var dr_lkd := bool(locked_doors.get(gp, false))
					draw_rect(r.grow(-4), Color("#E63956") if dr_lkd else Color("#3CE89E"), false, 2.0)
					if dr_lkd:
						draw_line(r.position + Vector2(4, 16), r.position + Vector2(TS - 4, 16), Color("#E63956"), 3.2)
				elif tt == "BREACH" and _tex_breach != null:
					draw_texture_rect(_tex_breach, r, false)
				elif tt == "JAMMED_DOOR":
					var jd: Dictionary = jammed_doors.get(gp, {})
					if bool(jd.get("cut", false)):
						draw_rect(r.grow(-3), Color("#3CE89E"), false, 1.6)
						if _tex_weld != null:
							draw_texture_rect(_tex_weld, r, false, Color(1, 1, 1, 0.75))
					else:
						draw_rect(r.grow(-2), Color("#2B3B52"))
						draw_line(r.position + Vector2(3, 3), r.end - Vector2(3, 3), Color("#F2B134"), 3.2)
						draw_line(r.position + Vector2(TS - 3, 3), r.position + Vector2(3, TS - 3), Color("#E63956"), 2.4)
						var prog := float(jd.get("progress", 0.0))
						if prog > 0.01:
							draw_arc(r.get_center(), 13.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 18, Color("#FFB833"), 3.2)
				elif tt == "POWER_NODE":
					var pn_col := Color("#22E3FF") if powered else Color("#E63956")
					draw_rect(r.grow(-5), Color("#15243A"))
					draw_rect(r.grow(-5), pn_col, false, 2.2)
					draw_string(mono, r.position + Vector2(9, 22), "⚡", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, pn_col)
				elif tt == "SHIELD_GEN":
					var sg_col := Color("#5A6E85") if shields <= 0 else Color("#22E3FF")
					draw_circle(r.get_center(), 11.0, Color("#122640"))
					draw_arc(r.get_center(), 11.0, 0.0, TAU, 20, sg_col, 2.6)
					draw_string(mono, r.position + Vector2(9, 21), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, sg_col)
				elif tt == "LOOT_CRATE" or tt == "SAFE":
					var lt: Dictionary = loot_tiles.get(gp, {})
					if not bool(lt.get("looted", false)):
						var lcol := Color("#F2B134") if tt == "SAFE" else Color("#3CE89E")
						draw_rect(r.grow(-5), lcol.darkened(0.45))
						draw_rect(r.grow(-5), lcol, false, 2.2)
						draw_string(mono, r.position + Vector2(8, 21), "$" if tt == "SAFE" else "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lcol)

			# Tactical Teleporter Beam Target Highlight across every valid room tile!
			if beam_targeting_active and is_beamable_tile(gp):
				var bcol := Color(0.13, 0.89, 1.0, 0.22 + 0.12 * sin(_anim_t * 6.0)) if shields <= 0 else Color(0.90, 0.22, 0.34, 0.22)
				draw_rect(r.grow(-1), bcol)
				if gp == hover_tile:
					draw_rect(r, Color("#3CE89E") if shields <= 0 else Color("#E63956"), false, 2.6)
			elif gp == hover_tile:
				draw_rect(r, Color("#F2B134"), false, 2.2)

	# 3. Trapped Survivors (with waving SOS speech bubbles!)
	for surv in survivors:
		if bool(surv["rescued"]):
			continue
		var sp: Vector2 = surv["pos"]
		draw_arc(sp, 15.0 + sin(_anim_t * 6.0) * 2.5, 0.0, TAU, 20, Color("#3CE89E"), 2.0)
		PortraitRenderer.draw_topdown_wusel(self, sp, 0.96, {"wusel_key": "passenger_neutral"})
		draw_string(mono, sp + Vector2(-46, -24), "🆘 HILFE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#3CE89E"))

	# 4. Patrolling Hostile Guards
	for g in guards:
		var gp_pos: Vector2 = g["pos"]
		var stunned := bool(g["stunned"])
		draw_arc(gp_pos, 15.0, 0.0, TAU, 18, Color("#7EA6C9") if stunned else Color("#E63956"), 2.2)
		PortraitRenderer.draw_topdown_wusel(self, gp_pos, 0.96, {"wusel_key": "pirate"})
		if stunned:
			draw_string(mono, gp_pos + Vector2(-18, -18), "K.O.", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#7EA6C9"))

	# 5. Player Away-Team Units physically walking & welding inside the coupled vessel!
	for au in away_units:
		var ap: Vector2 = au["pos"]
		draw_arc(ap, 16.5, 0.0, TAU, 22, Color("#22E3FF"), 2.2)
		PortraitRenderer.draw_topdown_wusel(self, ap, 1.0, au["profile"])
		var btxt := str(au.get("bubble", ""))
		if not btxt.is_empty():
			var bw := minf(220.0, float(btxt.length()) * 6.5 + 16.0)
			var br := Rect2(ap.x - bw * 0.5, ap.y - 42.0, bw, 20.0)
			draw_rect(br, Color(0.05, 0.09, 0.17, 0.94))
			draw_rect(br, Color("#22E3FF"), false, 1.4)
			draw_string(mono, br.position + Vector2(7, 14), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#EAF2FA"))

	# 6. Transporter Beam Columns & Welding Torch Sparks!
	for bv in beam_vfx:
		var bp: Vector2 = bv["pos"]
		var bt: float = float(bv["t"])
		var bc: Color = bv["col"]
		draw_rect(Rect2(bp.x - 14.0 * bt, bp.y - 44.0, 28.0 * bt, 60.0), Color(bc.r, bc.g, bc.b, 0.48 * bt))
		draw_arc(bp, 18.0 * (1.2 - bt * 0.5), 0.0, TAU, 24, Color(bc.r, bc.g, bc.b, bt), 2.8)
	for sv in spark_vfx:
		draw_circle(sv["pos"], 2.6, sv["col"])

	# 7. Clear Vessel Banner Header right above the Coupled Deck!
	var sh_txt := "SCHILDE AUS (BEAMEN FREI!)" if shields <= 0 else "SCHILDE: %d%% (BEAMEN BLOCKIERT)" % shields
	var pwr_txt := "STROM: AN" if powered else "STROM: AUS"
	draw_string(mono, Vector2(-half.x + 8, -half.y - 10), "⚓ GEKOPPELT: %s  |  %s  |  %s" % [vessel_name, pwr_txt, sh_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#3CE89E") if shields <= 0 else Color("#F2B134"))
