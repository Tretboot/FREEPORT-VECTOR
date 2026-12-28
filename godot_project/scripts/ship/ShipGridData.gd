class_name ShipGridData
extends RefCounted
## Unified data-driven ShipGrid model loaded from `data/ships.json` & `data/ship_modules.json`.
## Manages walkable tiles, shared AStarGrid2D pathfinding, physical cargo crates,
## hidden hatches / secret bulkheads, external Mag-Clamp hardpoints, buildable interior
## & external ship modules (Dummy Tanks, Aux Reactors, Sensor Pods, Booster Thrusters,
## Turrets, Spoofers), Scan-Shadows, persistent damage, and live physics/volume metrics!

const WALKABLE_TYPES := [
	"FLOOR", "CORRIDOR", "ENGINE_FLOOR", "DOOR", "HIDDEN_HATCH", "SECRET_FLOOR",
	"COCKPIT_HELM", "PASSENGER_SEAT", "AIRLOCK", "BOT_DOCK", "CONSOLE",
	"SECRET_WALL", "ANIMAL_CAGE"
]
const SOLID_VISUAL_TYPES := ["WALL", "REACTOR", "THRUSTER"]

var ship_id: String = ""
var ship_name: String = ""
var ship_class: String = ""
var hull_sprite_path: String = ""
var hull_normal_path: String = ""
var tile_size: int = 32
var width: int = 22
var height: int = 14
var base_mass_t: float = 180.0
var base_thrust_kn: float = 5600.0
var sensor_strength_m: float = 1200.0
var base_sensor_profile_m: float = 450.0
var nav_ai_tier: int = 1
var has_builtin_teleporter: bool = false
var captain_spawn: Vector2i = Vector2i(14, 7)

var tiles: Array = []
var astar: AStarGrid2D = AStarGrid2D.new()

# Hardpoints: id -> {id, grid_pos: Vector2i, side, max_mass_kg, cargo_uid, module_id}
var hardpoints: Dictionary = {}
# Cargo instances: uid -> {uid, item_id, grid_pos: Vector2i, is_external, hardpoint_id, carried_by}
var cargo: Dictionary = {}
# Installed buildable overlay/external modules: Vector2i -> module_id
var installed_modules: Dictionary = {}
# Persistent damage: Vector2i -> {grid_pos, damage_type, severity, label}
var damage_map: Dictionary = {}
# Interactive ship state
var locked_doors: Dictionary = {}
var lights_off: bool = false
var cameras_looped: bool = false
var marder_released: bool = false
var dampener_abuse_count: int = 0

var _next_cargo_seq: int = 1


func load_from_catalog(id: String) -> bool:
	var def := DataRegistry.get_by_id("ships", id)
	if def.is_empty():
		push_error("[ShipGridData] Ship id not found: " + id)
		return false

	ship_id = id
	ship_name = str(def.get("name", id))
	ship_class = str(def.get("ship_class", "Freighter"))
	hull_sprite_path = str(def.get("hull_sprite", ""))
	hull_normal_path = str(def.get("hull_normal", ""))
	tile_size = int(DataRegistry.get_catalog("ships").get("tile_size_px", 32))
	width = int(def.get("grid_width", 22))
	height = int(def.get("grid_height", 14))
	base_mass_t = float(def.get("base_mass_t", 180.0))
	base_thrust_kn = float(def.get("base_thrust_kn", 5600.0))
	sensor_strength_m = float(def.get("sensor_strength_m", 1200.0))
	base_sensor_profile_m = float(def.get("base_sensor_profile_m", 450.0))
	nav_ai_tier = int(def.get("nav_ai_tier", 1))
	has_builtin_teleporter = bool(def.get("has_builtin_teleporter", false))

	var sp_arr: Array = def.get("captain_spawn", [14, 7])
	captain_spawn = Vector2i(int(sp_arr[0]), int(sp_arr[1]))

	var legend: Dictionary = def.get("legend", {})
	var layout: Array = def.get("layout", [])
	tiles.clear()
	for y in range(height):
		var row: Array = []
		var line: String = str(layout[y]) if y < layout.size() else ""
		for x in range(width):
			var ch := line.substr(x, 1) if x < line.length() else "."
			row.append(str(legend.get(ch, "VOID")))
		tiles.append(row)

	hardpoints.clear()
	cargo.clear()
	installed_modules.clear()
	damage_map.clear()
	locked_doors.clear()
	lights_off = false
	cameras_looped = false
	marder_released = false
	dampener_abuse_count = 0
	_next_cargo_seq = 1

	for hp in def.get("external_hardpoints", []):
		var gp_arr: Array = hp.get("grid_pos", [0, 0])
		var gp := Vector2i(int(gp_arr[0]), int(gp_arr[1]))
		var hp_id := str(hp.get("id", "hp"))
		hardpoints[hp_id] = {
			"id": hp_id,
			"grid_pos": gp,
			"side": str(hp.get("side", "port")),
			"max_mass_kg": float(hp.get("max_mass_kg", 150.0)),
			"cargo_uid": "",
			"module_id": "",
		}
		var init_item := str(hp.get("initial_item", ""))
		if not init_item.is_empty():
			var uid := spawn_cargo(init_item, gp, true, hp_id)
			hardpoints[hp_id]["cargo_uid"] = uid

	for c in def.get("initial_cargo", []):
		var gp_arr: Array = c.get("grid_pos", [4, 6])
		spawn_cargo(str(c.get("item_id", "legal_med_supplies")), Vector2i(int(gp_arr[0]), int(gp_arr[1])), false, "")

	for d in def.get("initial_damage", []):
		var gp_arr: Array = d.get("grid_pos", [5, 5])
		add_damage(Vector2i(int(gp_arr[0]), int(gp_arr[1])), str(d.get("damage_type", "scorch_mark")), float(d.get("severity", 0.5)), str(d.get("label", "Schaden")))

	for imod in def.get("initial_modules", []):
		var mgp_arr: Array = imod.get("grid_pos", [0, 0])
		var mgp := Vector2i(int(mgp_arr[0]), int(mgp_arr[1]))
		var mid := str(imod.get("module_id", ""))
		if not mid.is_empty() and is_in_bounds(mgp) and get_tile(mgp) == "FLOOR":
			installed_modules[mgp] = mid

	rebuild_astar()
	return true


## Serializes mutable ship deck state (modules, cargo, damage, locked doors) for Save/Load!
func export_save_snapshot() -> Dictionary:
	var mods_arr: Array = []
	for gp in installed_modules.keys():
		mods_arr.append({"x": gp.x, "y": gp.y, "id": str(installed_modules[gp])})
	var dmg_arr: Array = []
	for gp in damage_map.keys():
		var d: Dictionary = damage_map[gp]
		dmg_arr.append({"x": gp.x, "y": gp.y, "type": str(d.get("damage_type", "scorch_mark")), "sev": float(d.get("severity", 0.5)), "label": str(d.get("label", ""))})
	var lkd_arr: Array = []
	for gp in locked_doors.keys():
		if bool(locked_doors[gp]):
			lkd_arr.append([gp.x, gp.y])
	return {"installed_modules": mods_arr, "damage": dmg_arr, "locked_doors": lkd_arr}


func apply_save_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	if snap.has("installed_modules"):
		installed_modules.clear()
		for m in snap["installed_modules"]:
			var gp := Vector2i(int(m["x"]), int(m["y"]))
			installed_modules[gp] = str(m["id"])
			var hp := get_hardpoint_at(gp)
			if not hp.is_empty():
				hp["module_id"] = str(m["id"])
	if snap.has("damage"):
		damage_map.clear()
		for d in snap["damage"]:
			add_damage(Vector2i(int(d["x"]), int(d["y"])), str(d["type"]), float(d["sev"]), str(d["label"]))
	if snap.has("locked_doors"):
		locked_doors.clear()
		for pair in snap["locked_doors"]:
			if pair is Array and pair.size() == 2:
				locked_doors[Vector2i(int(pair[0]), int(pair[1]))] = true
	rebuild_astar()


func rebuild_astar() -> void:
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2(tile_size, tile_size)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar.update()
	for y in range(height):
		for x in range(width):
			var gp := Vector2i(x, y)
			var t := get_tile(gp)
			var is_locked := bool(locked_doors.get(gp, false))
			var has_blocking_mod := installed_modules.has(gp) and str(installed_modules[gp]) in ["mod_dummy_coolant_tank", "mod_aux_reactor_cell"]
			astar.set_point_solid(gp, (not is_walkable_tile_type(t)) or is_locked or has_blocking_mod)


func can_place_module(module_id: String, gp: Vector2i) -> Dictionary:
	var mod := DataRegistry.get_by_id("ship_modules", module_id)
	if mod.is_empty():
		return {"ok": false, "reason": "Unbekanntes Modul."}
	if not is_in_bounds(gp):
		return {"ok": false, "reason": "Außerhalb des Schiffs-Grids."}

	var slot_type := str(mod.get("slot_type", "INTERIOR"))
	if slot_type == "EXTERNAL_HARDPOINT":
		var hp := get_hardpoint_at(gp)
		if hp.is_empty():
			return {"ok": false, "reason": "Außen-Module passen nur an freie Mag-Clamp-Hardpoints!"}
		if not str(hp.get("cargo_uid", "")).is_empty() or not str(hp.get("module_id", "")).is_empty():
			return {"ok": false, "reason": "Hardpoint bereits belegt!"}
		return {"ok": true, "reason": "Bereit zur Außen-Montage (%d Cr)." % int(mod.get("cost_credits", 0))}
	else:
		var tt := get_tile(gp)
		if tt != "FLOOR" and tt != "ENGINE_FLOOR":
			return {"ok": false, "reason": "Nur auf freien Deck-Bodenkacheln platzierbar!"}
		if not get_cargo_at(gp).is_empty() or installed_modules.has(gp):
			return {"ok": false, "reason": "Kachel bereits durch Fracht oder Modul belegt!"}
		return {"ok": true, "reason": "Bereit zum Einbau (%d Cr)." % int(mod.get("cost_credits", 0))}


func place_module(module_id: String, gp: Vector2i, charge_credits: bool = true) -> Dictionary:
	var chk := can_place_module(module_id, gp)
	if not bool(chk["ok"]):
		return chk
	var mod := DataRegistry.get_by_id("ship_modules", module_id)
	var cost := int(mod.get("cost_credits", 0))
	if charge_credits and GameState.credits < cost:
		return {"ok": false, "reason": "Nicht genug Credits (%d Cr benötigt)!" % cost}
	if charge_credits:
		GameState.credits -= cost

	var slot_type := str(mod.get("slot_type", "INTERIOR"))
	if slot_type == "EXTERNAL_HARDPOINT":
		var hp := get_hardpoint_at(gp)
		hp["module_id"] = module_id
		installed_modules[gp] = module_id
	elif slot_type == "INTERIOR_OVERLAY":
		installed_modules[gp] = module_id
	else:
		# Replaces FLOOR tile cleanly with HIDDEN_HATCH / PASSENGER_SEAT / CONSOLE / BOT_DOCK!
		tiles[gp.y][gp.x] = str(mod.get("target_tile_type", "FLOOR"))

	rebuild_astar()
	return {"ok": true, "reason": "%s installiert (-%d Cr)!" % [str(mod.get("name", module_id)), cost if charge_credits else 0]}


func get_scan_shadow_tiles() -> Array[Vector2i]:
	## External pods & heavy turrets cast a protective Scan-Shadow 3 tiles inward into the hull!
	var shadowed: Array[Vector2i] = []
	var seen: Dictionary = {}
	for hp in hardpoints.values():
		var has_attach := (not str(hp.get("cargo_uid", "")).is_empty()) or (not str(hp.get("module_id", "")).is_empty())
		if not has_attach:
			continue
		var hgp: Vector2i = hp["grid_pos"]
		var dy := 1 if str(hp.get("side", "port")) == "port" else -1
		for step in range(1, 5):
			for dx in [-1, 0, 1]:
				var cand := Vector2i(hgp.x + dx, hgp.y + dy * step)
				if is_in_bounds(cand) and get_tile(cand) != "VOID" and not seen.has(cand):
					seen[cand] = true
					shadowed.append(cand)
	return shadowed


func toggle_door_lock(gp: Vector2i) -> bool:
	var tt := get_tile(gp)
	if tt != "DOOR" and tt != "SECRET_WALL" and tt != "AIRLOCK":
		return false
	var next_state := not bool(locked_doors.get(gp, false))
	locked_doors[gp] = next_state
	rebuild_astar()
	return next_state


func is_airlock_locked() -> bool:
	var al := find_tile_of_type("AIRLOCK")
	if al == Vector2i(-1, -1):
		return false
	return is_door_locked(al)


func is_door_locked(gp: Vector2i) -> bool:
	return bool(locked_doors.get(gp, false))


func get_interactable_at(gp: Vector2i) -> Dictionary:
	var tt := get_tile(gp)
	for entry in DataRegistry.get_list("interactables"):
		if str(entry.get("tile_type", "")) == tt:
			return entry
	return {}


func is_in_bounds(gp: Vector2i) -> bool:
	return gp.x >= 0 and gp.y >= 0 and gp.x < width and gp.y < height


func get_tile(gp: Vector2i) -> String:
	if not is_in_bounds(gp):
		return "VOID"
	return str(tiles[gp.y][gp.x])


func is_walkable_tile_type(t: String) -> bool:
	return t in WALKABLE_TYPES


func is_walkable(gp: Vector2i) -> bool:
	var has_blocking_mod := installed_modules.has(gp) and str(installed_modules[gp]) in ["mod_dummy_coolant_tank", "mod_aux_reactor_cell"]
	return is_walkable_tile_type(get_tile(gp)) and not is_door_locked(gp) and not has_blocking_mod


func tile_to_local_center(gp: Vector2i) -> Vector2:
	return Vector2((float(gp.x) + 0.5) * tile_size, (float(gp.y) + 0.5) * tile_size) - get_grid_pixel_center()


func local_to_tile(local_pos: Vector2) -> Vector2i:
	var shifted := local_pos + get_grid_pixel_center()
	return Vector2i(int(floorf(shifted.x / tile_size)), int(floorf(shifted.y / tile_size)))


func get_grid_pixel_center() -> Vector2:
	return Vector2(float(width) * tile_size * 0.5, float(height) * tile_size * 0.5)


func find_path_tiles(from_gp: Vector2i, to_gp: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not is_in_bounds(from_gp) or not is_in_bounds(to_gp):
		return out
	var target := to_gp
	if astar.is_point_solid(target):
		var best_dist := 9999
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = to_gp + dir
			if is_in_bounds(n) and not astar.is_point_solid(n):
				var d := absi(n.x - from_gp.x) + absi(n.y - from_gp.y)
				if d < best_dist:
					best_dist = d
					target = n
	if astar.is_point_solid(target):
		return out
	var pts := astar.get_id_path(from_gp, target)
	for p in pts:
		out.append(p)
	return out


func spawn_cargo(item_id: String, gp: Vector2i, is_ext: bool, hp_id: String) -> String:
	var uid := "cargo_%03d" % _next_cargo_seq
	_next_cargo_seq += 1
	cargo[uid] = {
		"uid": uid,
		"item_id": item_id,
		"grid_pos": gp,
		"is_external": is_ext,
		"hardpoint_id": hp_id,
		"carried_by": "",
	}
	return uid


func count_item_on_ship(item_id: String) -> int:
	var n := 0
	for c in cargo.values():
		if str(c.get("item_id", "")) == item_id:
			n += 1
	return n


func consume_item_on_ship(item_id: String) -> bool:
	for uid in cargo.keys():
		if str(cargo[uid].get("item_id", "")) == item_id:
			_clear_cargo_from_hardpoint(str(uid))
			cargo.erase(uid)
			return true
	return false


func jettison_one_external_pod() -> String:
	for hp in hardpoints.values():
		var cuid := str(hp.get("cargo_uid", ""))
		if not cuid.is_empty() and cargo.has(cuid):
			var item_def := DataRegistry.get_by_id("items", str(cargo[cuid]["item_id"]))
			var nm := str(item_def.get("name", "Außen-Pod"))
			hp["cargo_uid"] = ""
			cargo.erase(cuid)
			return nm
	return ""


func stow_retrieved_pod(item_id: String) -> Dictionary:
	## Bergt einen eingefangenen Drift-Container: zuerst freier Mag-Clamp Hardpoint
	## (Massen-Check), sonst ein freier Deck-Boden. Liefert {ok, reason}.
	var item_def := DataRegistry.get_by_id("items", item_id)
	var mass_kg := float(item_def.get("mass_kg", 25.0))
	for hp in hardpoints.values():
		if str(hp.get("cargo_uid", "")).is_empty() and str(hp.get("module_id", "")).is_empty() \
				and mass_kg <= float(hp.get("max_mass_kg", 150.0)):
			var hp_uid := spawn_cargo(item_id, hp["grid_pos"], true, str(hp["id"]))
			hp["cargo_uid"] = hp_uid
			return {"ok": true, "reason": "wieder an Mag-Clamp %s angeklinkt (Scan-Schatten aktiv!)" % str(hp["id"])}
	var candidates := find_all_tiles_of_type("FLOOR") + find_all_tiles_of_type("CORRIDOR") + find_all_tiles_of_type("ENGINE_FLOOR")
	for gp in candidates:
		if get_cargo_at(gp).is_empty() and not installed_modules.has(gp):
			spawn_cargo(item_id, gp, false, "")
			return {"ok": true, "reason": "im Frachtraum verstaut."}
	return {"ok": false, "reason": "Kein freier Laderaum — Container driftet weiter!"}


func get_cargo_at(gp: Vector2i) -> Dictionary:
	for c in cargo.values():
		if str(c.get("carried_by", "")).is_empty() and c["grid_pos"] == gp:
			return c
	return {}


func get_hardpoint_at(gp: Vector2i) -> Dictionary:
	for hp in hardpoints.values():
		if hp["grid_pos"] == gp:
			return hp
	return {}


func move_cargo(uid: String, target_gp: Vector2i) -> Dictionary:
	if not cargo.has(uid):
		return {"ok": false, "reason": "Unbekannte Fracht."}
	var c: Dictionary = cargo[uid]
	var item_def := DataRegistry.get_by_id("items", str(c["item_id"]))
	var is_ext_pod := bool(item_def.get("external_pod", false))
	var target_hp := get_hardpoint_at(target_gp)

	if not target_hp.is_empty():
		if not str(target_hp.get("cargo_uid", "")).is_empty() or not str(target_hp.get("module_id", "")).is_empty():
			return {"ok": false, "reason": "Außen-Hardpoint bereits belegt!"}
		if float(item_def.get("mass_kg", 20.0)) > float(target_hp.get("max_mass_kg", 150.0)):
			return {"ok": false, "reason": "Zu schwer für diesen Hardpoint!"}
		_clear_cargo_from_hardpoint(uid)
		var old_gp: Vector2i = c["grid_pos"]
		c["grid_pos"] = target_gp
		c["is_external"] = true
		c["hardpoint_id"] = target_hp["id"]
		target_hp["cargo_uid"] = uid
		EventBus.cargo_moved.emit(uid, old_gp, target_gp)
		return {"ok": true, "reason": "Außen-Container angeklinkt (wirft Scan-Schatten!)."}

	if is_ext_pod:
		return {"ok": false, "reason": "Große Außen-Pods passen nur an Mag-Clamp-Hardpoints!"}

	var tt := get_tile(target_gp)
	if tt in ["VOID", "WALL", "REACTOR", "THRUSTER", "SECRET_WALL", "COCKPIT_HELM", "ANIMAL_CAGE"]:
		return {"ok": false, "reason": "Hier kann keine Fracht abgelegt werden."}
	if installed_modules.has(target_gp):
		return {"ok": false, "reason": "Kachel durch Schiffs-Modul belegt."}
	var occ := get_cargo_at(target_gp)
	if not occ.is_empty() and str(occ["uid"]) != uid:
		return {"ok": false, "reason": "Kachel bereits durch andere Kiste belegt."}

	_clear_cargo_from_hardpoint(uid)
	var old_pos: Vector2i = c["grid_pos"]
	c["grid_pos"] = target_gp
	c["is_external"] = false
	c["hardpoint_id"] = ""
	EventBus.cargo_moved.emit(uid, old_pos, target_gp)

	if tt == "HIDDEN_HATCH":
		return {"ok": true, "reason": "Im Doppelboden versteckt (100% Vorbeiflug-Schutz!)."}
	if tt == "SECRET_FLOOR":
		return {"ok": true, "reason": "Im Geheimraum hinter Falschwand verstaut!"}
	return {"ok": true, "reason": "Fracht auf Deck platziert."}


func _clear_cargo_from_hardpoint(uid: String) -> void:
	for hp in hardpoints.values():
		if str(hp.get("cargo_uid", "")) == uid:
			hp["cargo_uid"] = ""


func add_damage(gp: Vector2i, damage_type: String, severity: float, label: String) -> void:
	if not is_in_bounds(gp) or get_tile(gp) == "VOID":
		return
	damage_map[gp] = {
		"grid_pos": gp,
		"damage_type": damage_type,
		"severity": clampf(severity, 0.1, 1.0),
		"label": label,
	}
	EventBus.tile_damaged.emit(gp, damage_type, severity)


func repair_damage(gp: Vector2i) -> bool:
	if not damage_map.has(gp):
		return false
	damage_map.erase(gp)
	EventBus.tile_repaired.emit(gp)
	return true


func repair_all_damage() -> int:
	var cnt := damage_map.size()
	var keys := damage_map.keys()
	for gp in keys:
		repair_damage(gp)
	return cnt


func find_tile_of_type(tile_type: String) -> Vector2i:
	for y in range(height):
		for x in range(width):
			if get_tile(Vector2i(x, y)) == tile_type:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func find_all_tiles_of_type(tile_type: String) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for y in range(height):
		for x in range(width):
			if get_tile(Vector2i(x, y)) == tile_type:
				res.append(Vector2i(x, y))
	return res


func compute_metrics() -> Dictionary:
	var hull_tiles := 0
	var visible_interior := 0
	var hidden_tiles := 0
	var weighted_pos := Vector2.ZERO
	var total_mass := base_mass_t
	var total_thrust := base_thrust_kn
	var extra_sensor_m := 0.0
	var void_reduction := 0.0
	var profile_reduction := 0.0
	var extra_dock_ports := 0
	var stealth_boarding_bonus := 0.0
	var has_teleporter := has_builtin_teleporter or GameState.teleporter_unlocked

	var non_void := 0
	for y in range(height):
		for x in range(width):
			var t := get_tile(Vector2i(x, y))
			if t != "VOID":
				non_void += 1
				hull_tiles += 1
				if t == "SECRET_FLOOR":
					hidden_tiles += 1
				elif t != "WALL" and t != "SECRET_WALL":
					visible_interior += 1

	var tile_mass := base_mass_t / float(maxi(1, non_void))
	for y in range(height):
		for x in range(width):
			if get_tile(Vector2i(x, y)) != "VOID":
				weighted_pos += Vector2(float(x) + 0.5, float(y) + 0.5) * tile_mass

	# Installed swappable main engine drive (`data/engines.json`)!
	var eng_def := GameState.get_active_engine()
	if not eng_def.is_empty():
		total_mass += float(eng_def.get("mass_t", 0.0))
		total_thrust += float(eng_def.get("thrust_bonus_kn", 0.0))
		profile_reduction -= float(eng_def.get("sensor_profile_delta_m", 0.0))

	# Installed interior & external ship modules!
	for mgp in installed_modules.keys():
		var mdef := DataRegistry.get_by_id("ship_modules", str(installed_modules[mgp]))
		var mm := float(mdef.get("mass_t", 3.0))
		total_mass += mm
		weighted_pos += Vector2(float(mgp.x) + 0.5, float(mgp.y) + 0.5) * mm
		total_thrust += float(mdef.get("thrust_bonus_kn", 0.0))
		extra_sensor_m += float(mdef.get("sensor_bonus_m", 0.0))
		void_reduction += float(mdef.get("void_reduction", 0.0))
		profile_reduction += float(mdef.get("sensor_profile_reduction_m", 0.0))
		extra_dock_ports += int(mdef.get("docking_port_bonus", 0))
		stealth_boarding_bonus = maxf(stealth_boarding_bonus, float(mdef.get("stealth_boarding_bonus", 0.0)))
		if bool(mdef.get("enables_teleporter", false)):
			has_teleporter = true

	var exposed_contra := 0
	var hidden_contra := 0
	var legal_count := 0
	for c in cargo.values():
		var item_def := DataRegistry.get_by_id("items", str(c["item_id"]))
		var m_t := float(item_def.get("mass_kg", 25.0)) / 10.0
		var gp: Vector2i = c["grid_pos"]
		total_mass += m_t
		weighted_pos += Vector2(float(gp.x) + 0.5, float(gp.y) + 0.5) * m_t
		var illegal := bool(item_def.get("illegal", false))
		var tile_t := get_tile(gp)
		if illegal and not bool(item_def.get("decoy", false)):
			if tile_t == "HIDDEN_HATCH" or tile_t == "SECRET_FLOOR":
				hidden_contra += 1
			else:
				exposed_contra += 1
		else:
			legal_count += 1

	var com_grid := weighted_pos / maxf(1.0, total_mass)
	var geom_center := Vector2(float(width) * 0.5, float(height) * 0.5)
	var com_offset := com_grid - geom_center
	var raw_drift_deg := com_offset.y * 2.4
	var nav_comp := 0.40 if nav_ai_tier == 1 else (0.75 if nav_ai_tier == 2 else 1.0)
	var pil_skill := int(GameState.captain.get("skills", {}).get("piloting", 2))
	var total_comp := clampf(nav_comp + float(pil_skill) * 0.04, 0.0, 1.0)
	var eff_drift_deg := raw_drift_deg * (1.0 - total_comp)

	var tm_ratio := total_thrust / maxf(1.0, total_mass)
	var max_speed := 2.5 * tm_ratio
	if max_speed >= 80.0:
		max_speed = 35.0 * pow(tm_ratio, 0.24)

	var raw_void := float(hidden_tiles) / float(maxi(1, hull_tiles))
	var void_ratio := maxf(0.0, raw_void - void_reduction)
	var profile_m := maxf(120.0, base_sensor_profile_m - profile_reduction) + (1000.0 if GameState.transponder_active else 0.0)
	var sp := GameState.get_species()
	var sensor_bonus := 1.15 if "SHARP_SENSORS" in sp.get("traits", []) else 1.0

	return {
		"total_mass_t": total_mass,
		"total_thrust_kn": total_thrust,
		"max_speed_ms": max_speed,
		"com_grid": com_grid,
		"raw_drift_deg": raw_drift_deg,
		"effective_drift_deg": eff_drift_deg,
		"rcs_compensation_pct": roundi(total_comp * 100.0),
		"hull_tiles": hull_tiles,
		"visible_interior_tiles": visible_interior,
		"hidden_tiles": hidden_tiles,
		"hidden_void_ratio": void_ratio,
		"exposed_contraband": exposed_contra,
		"hidden_contraband": hidden_contra,
		"legal_cargo": legal_count,
		"installed_module_count": installed_modules.size(),
		"active_damage_count": damage_map.size(),
		"sensor_strength_m": (maxf(2600.0, sensor_strength_m * 2.15) + extra_sensor_m * 1.8) * sensor_bonus,
		"sensor_profile_m": profile_m,
		"extra_dock_ports": extra_dock_ports,
		"stealth_boarding_bonus": stealth_boarding_bonus,
		"has_teleporter": has_teleporter,
	}
