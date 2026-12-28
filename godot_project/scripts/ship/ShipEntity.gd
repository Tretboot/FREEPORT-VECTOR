class_name ShipEntity
extends Node2D
## Ship-local 2D Top-Down entity with 3D-FX Lighting & Sculpted Blender Hulls:
##   - Clean architectural interior floorplans with calm brushed-titanium rooms,
##     illuminated central corridors (`CORRIDOR`), half-thickness (~11px) connected
##     interior dividing bulkheads, slim axis-aligned sliding doors, and varied
##     prop/equipment footprints (compact crates, slim wall consoles, hero 1.3x Reactor!)
##   - Sculpted Blender 5.3 exterior hull + 3D Tangent-Space Normal Map (`CanvasTexture`)
##     paired with live livery + Cyan Holo-Scanline Roof-Sweep shader AND seamless
##     exterior cutaway silhouette framing!
##   - Dynamic 2D+3D-FX Lighting Rig (`PointLight2D` corridor ceiling lamps, pulsing
##     Reactor/Cockpit/Airlock lights, moving Inspector flashlight, Stealth `LIGHTS_OFF`,
##     and sweeping crimson `RED_ALERT` boarding emergency strobes!).

const ROOF_SHADER_PATH := "res://assets/shaders/roof_holo_sweep.gdshader"
const SHIELD_SHADER_PATH := "res://assets/shaders/energy_shield.gdshader"

const INTERIOR_TILE_PATHS := {
	"floor_standard": "res://assets/tilesets/interior/floor_standard.png",
	"floor_alt": "res://assets/tilesets/interior/floor_alt.png",
	"corridor": "res://assets/tilesets/interior/corridor.png",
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

var exterior_skirt_layer: Node2D
var interior_root: Node2D
var lights_root: Node2D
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

# M3: Physics-Lock während der Mag-Clamp-Fang-Animation & Thruster-Audio-Diff
var physics_locked: bool = false
var _last_thruster_thrust: float = -1.0
var _last_thruster_rcs: bool = false
var _last_thruster_strafe: float = 0.0

# M3.5: Grazing-Glow — abklingender Phosphor-Schimmer der Hülle bei Near-Miss-Lasern
var _graze_color: Color = Color.WHITE
var _graze_alpha: float = 0.0
var _graze_layer: Node2D = null
var _graze_light: PointLight2D = null

# Visual / Roof transition / Lighting / Hover state
var roof_alpha: float = 0.0
var roof_peek_enabled: bool = false
var force_interior_open: bool = false
var show_secret_overlay: bool = true
var alert_mode: String = "NORMAL"  # "NORMAL" | "RED_ALERT"
var drag_cargo_uid: String = ""
var drag_hover_tile: Vector2i = Vector2i(-1, -1)
var hover_tile: Vector2i = Vector2i(-1, -1)
var hover_accent: Color = Color("#22E3FF")
var build_module_id: String = ""
var metrics: Dictionary = {}

var _livery: Dictionary = {}
var _roof_mat: ShaderMaterial
var _skirt_mat: ShaderMaterial
var _sculpted_hull_tex: CanvasTexture = null
var _light_radial_tex: ImageTexture = null
var _corridor_lights: Array = []   # [{node: PointLight2D, phase: float, gp: Vector2i}]
var _reactor_lights: Array[PointLight2D] = []
var _thruster_lights: Array[PointLight2D] = []
var _accent_lights: Array[PointLight2D] = []
var _disco_lights: Array[PointLight2D] = []
var _nav_port_light: PointLight2D = null
var _nav_stbd_light: PointLight2D = null
var _nav_tail_light: PointLight2D = null
var _nav_strobe_layer: Node2D = null
var _shield_rect: ColorRect = null
var _shield_mat: ShaderMaterial = null
var _shield_ratio: float = 1.0
var _shield_flash: float = 0.0
var _shield_hit_angle: float = 0.0

var _int_tex: Dictionary = {}
var _hull_tex: Dictionary = {}
var _prop_tex: Dictionary = {}
var _mod_tex: Dictionary = {}
var _dmg_tex: Dictionary = {}
var _spark_anim: float = 0.0
var _explosion_vfx_timer: float = 0.0
var _explosion_vfx_pos: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_preload_textures()
	_light_radial_tex = _build_radial_light_texture(128)

	# Sculpted outer hull silhouette behind open interior cutaway (wings, mandibles, thrusters visible!)
	exterior_skirt_layer = Node2D.new()
	exterior_skirt_layer.name = "ExteriorSkirtLayer"
	exterior_skirt_layer.z_index = -3
	exterior_skirt_layer.draw.connect(_draw_exterior_skirt)
	add_child(exterior_skirt_layer)

	interior_root = Node2D.new()
	interior_root.name = "InteriorRoot"
	add_child(interior_root)

	lights_root = Node2D.new()
	lights_root.name = "InteriorLights"
	lights_root.z_index = 6
	interior_root.add_child(lights_root)

	units_root = Node2D.new()
	units_root.name = "UnitsRoot"
	units_root.z_index = 10
	interior_root.add_child(units_root)

	inspector = InspectorUnit.new()
	inspector.name = "CustomsInspector"
	interior_root.add_child(inspector)
	inspector.setup_flashlight(_light_radial_tex)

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
		_skirt_mat = ShaderMaterial.new()
		_skirt_mat.shader = sh
		exterior_skirt_layer.material = _skirt_mat
	add_child(roof_layer)

	# M3.5: Glow-Lage über der Hülle (Phosphor-Sheen) + Pulslicht in Laserfarbe
	# (leuchtet die normal-mapped Hülle an der gestreiften Seite aus — 2D-Lichter
	# sind in dieser Engine von Haus aus additiv, kein light_mode nötig).
	_graze_layer = Node2D.new()
	_graze_layer.name = "GrazeGlowLayer"
	_graze_layer.z_index = -2
	_graze_layer.visible = false
	_graze_layer.draw.connect(_draw_graze_glow)
	add_child(_graze_layer)
	_graze_light = PointLight2D.new()
	_graze_light.name = "GrazePulseLight"
	_graze_light.texture = _light_radial_tex
	_graze_light.energy = 0.0
	_graze_light.texture_scale = 2.3
	_graze_light.range_z_min = -55.0
	_graze_light.range_z_max = 10.0
	_graze_light.enabled = false
	add_child(_graze_light)

	# v0.1.2: Transponder-linked Port-Red / Starboard-Green / Tail-White Navigation Strobes (cast light on hull!)
	_nav_strobe_layer = Node2D.new()
	_nav_strobe_layer.name = "NavStrobeLayer"
	_nav_strobe_layer.z_index = 27
	_nav_strobe_layer.draw.connect(_draw_nav_strobes)
	add_child(_nav_strobe_layer)

	# v0.1.2: Dynamic Energy Shield Ripple Dome (`energy_shield.gdshader`)
	_shield_rect = ColorRect.new()
	_shield_rect.name = "EnergyShieldDome"
	_shield_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_rect.z_index = 28
	_shield_rect.visible = false
	if ResourceLoader.exists(SHIELD_SHADER_PATH):
		_shield_mat = ShaderMaterial.new()
		_shield_mat.shader = load(SHIELD_SHADER_PATH)
		_shield_rect.material = _shield_mat
	add_child(_shield_rect)

	EventBus.livery_changed.connect(_on_livery_changed)
	EventBus.engine_changed.connect(func(_eid: String): _recompute_metrics(); queue_redraw())
	EventBus.cargo_moved.connect(func(_u, _f, _t): _recompute_metrics())
	EventBus.tile_damaged.connect(_on_tile_damaged)
	EventBus.tile_repaired.connect(func(_gp): _recompute_metrics())
	EventBus.transponder_toggled.connect(func(_a): _recompute_metrics())
	EventBus.job_posted.connect(_on_job_posted)
	EventBus.distraction_triggered.connect(_on_distraction_signal)
	EventBus.inspection_emergency_window.connect(func(_r, _s, _c, _ch): set_alert_mode("RED_ALERT"))
	EventBus.inspection_finished.connect(func(_p, _s):
		if not _has_hostile_pirate():
			set_alert_mode("NORMAL")
	)

	load_ship(GameState.active_ship_id)


static func _build_radial_light_texture(sz: int = 128) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var t := clampf(1.0 - d, 0.0, 1.0)
			# Smooth soft falloff without harsh circular clipping
			var v := t * t * (3.0 - 2.0 * t)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	return ImageTexture.create_from_image(img)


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
	# Bump-mapped Hull & Deck Damage Decal Textures (CanvasTexture + tangent-space normal maps!)
	for dk in ["scorch_crater", "hull_breach_crack", "plasma_burn"]:
		var dd := PortraitRenderer.load_tex("res://assets/sprites/damage/%s.png" % dk)
		if dd == null:
			continue
		var dn := PortraitRenderer.load_tex("res://assets/sprites/damage/%s_normal.png" % dk)
		if dn != null:
			var ct := CanvasTexture.new()
			ct.diffuse_texture = dd
			ct.normal_texture = dn
			_dmg_tex[dk] = ct
		else:
			_dmg_tex[dk] = dd


func _load_sculpted_hull_canvas_tex() -> void:
	_sculpted_hull_tex = null
	if grid.hull_sprite_path.is_empty():
		return
	var diff := PortraitRenderer.load_tex(grid.hull_sprite_path)
	if diff == null:
		return
	var ct := CanvasTexture.new()
	ct.diffuse_texture = diff
	if not grid.hull_normal_path.is_empty():
		var norm := PortraitRenderer.load_tex(grid.hull_normal_path)
		if norm != null:
			ct.normal_texture = norm
	ct.specular_shininess = 0.62
	ct.specular_color = Color(0.80, 0.92, 1.0, 1.0)
	_sculpted_hull_tex = ct


func load_ship(ship_id: String) -> void:
	if not grid.load_from_catalog(ship_id):
		return
	GameState.active_ship_id = ship_id
	_livery = GameState.get_effective_livery()
	alert_mode = "NORMAL"
	_load_sculpted_hull_canvas_tex()
	_sync_roof_shader_params()
	_sync_shield_bounds()
	if inspector != null:
		inspector.visible = false
		inspector.state = InspectorUnit.State.IDLE
	_spawn_initial_crew_and_bots()
	_rebuild_interior_lights()
	for d in grid.damage_map.values():
		job_board.post_job("REPAIR_TILE", d["grid_pos"], 12.0, d)
	_recompute_metrics()
	queue_redraw()
	exterior_skirt_layer.queue_redraw()
	roof_layer.queue_redraw()


func switch_ship(new_ship_id: String) -> void:
	var sdef := DataRegistry.get_by_id("ships", new_ship_id)
	if sdef.is_empty():
		return
	GameState.active_livery_id = str(sdef.get("default_livery", GameState.active_livery_id))
	load_ship(new_ship_id)
	EventBus.log_message.emit("WERFT", "Schiff gewechselt: %s (%s)." % [grid.ship_name, grid.ship_class])


func set_alert_mode(mode: String) -> void:
	var norm_m := "RED_ALERT" if mode == "RED_ALERT" else "NORMAL"
	if alert_mode == norm_m:
		return
	alert_mode = norm_m
	if alert_mode == "RED_ALERT":
		EventBus.log_message.emit("ALARM", "ROT-ALARM AKTIV! Korridor-Notbeleuchtung blinkt rot — Gefechts- & Enter-Bereitschaft!")
	else:
		EventBus.log_message.emit("ALARM", "Rot-Alarm aufgehoben — normale Decksbeleuchtung wiederhergestellt.")
	queue_redraw()


func toggle_red_alert() -> void:
	set_alert_mode("NORMAL" if alert_mode == "RED_ALERT" else "RED_ALERT")


func _has_hostile_pirate() -> bool:
	for u in units:
		if u.kind == CrewUnit.Kind.PASSENGER and u.passenger_state == CrewUnit.PassengerState.HOSTILE:
			return true
	return false


func get_desired_world_ambient() -> Color:
	var interior_amb := Color(0.79, 0.84, 0.90, 1.0)
	if grid.lights_off:
		interior_amb = Color(0.24, 0.30, 0.44, 1.0)
	elif alert_mode == "RED_ALERT":
		var p := 0.5 + 0.5 * sin(_spark_anim * 6.5)
		interior_amb = Color(0.28 + 0.10 * p, 0.12, 0.16, 1.0)
	var space_amb := Color(0.76, 0.80, 0.88, 1.0)
	return interior_amb.lerp(space_amb, clampf(roof_alpha, 0.0, 1.0))


func _rebuild_interior_lights() -> void:
	for ch in lights_root.get_children():
		ch.queue_free()
	_corridor_lights.clear()
	_reactor_lights.clear()
	_thruster_lights.clear()
	_accent_lights.clear()
	_disco_lights.clear()
	_nav_port_light = null
	_nav_stbd_light = null
	_nav_tail_light = null

	# 1. Corridor Ceiling Lamps (spaced cleanly every ~3 corridor tiles so corridors glow smoothly!)
	var placed_corridor: Array[Vector2i] = []
	for gp in grid.find_all_tiles_of_type("CORRIDOR"):
		var too_close := false
		for ex in placed_corridor:
			if absi(ex.x - gp.x) + absi(ex.y - gp.y) <= 2:
				too_close = true
				break
		if not too_close:
			placed_corridor.append(gp)
			var lt := _make_interior_light(grid.tile_to_local_center(gp), Color("#D8EEFF"), 0.18, 1.65)
			_corridor_lights.append({"node": lt, "phase": float(gp.x) * 0.55 + float(gp.y) * 0.25, "gp": gp})

	# 2. Reactor Cyan Plasma Lights (tasteful accent glow — zero cyan-white floor blowout!)
	for gp in grid.find_all_tiles_of_type("REACTOR"):
		var rlt := _make_interior_light(grid.tile_to_local_center(gp), Color("#22E3FF"), 0.36, 1.80)
		_reactor_lights.append(rlt)

	# 3. Cockpit Bridge Tactical Blue-Cyan Light
	var helm := grid.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		_accent_lights.append(_make_interior_light(grid.tile_to_local_center(helm), Color("#5CE6FF"), 0.26, 1.75))

	# 4. Airlock Warm Amber Beacon
	var airlock := grid.find_tile_of_type("AIRLOCK")
	if airlock != Vector2i(-1, -1):
		_accent_lights.append(_make_interior_light(grid.tile_to_local_center(airlock), Color("#F2B134"), 0.28, 1.55))

	# 5. Passenger Cabin Warm Soft Ceiling Light
	var seats := grid.find_all_tiles_of_type("PASSENGER_SEAT")
	if not seats.is_empty():
		var avg := Vector2.ZERO
		for s in seats:
			avg += grid.tile_to_local_center(s)
		avg /= float(seats.size())
		_accent_lights.append(_make_interior_light(avg + Vector2(0, 14), Color("#E6F2FF"), 0.20, 1.80))

	# 6. Aft Engine Thruster Glow Lights (range covers exterior hull too when flying!)
	for gp in grid.find_all_tiles_of_type("THRUSTER"):
		var tlt := PointLight2D.new()
		tlt.texture = _light_radial_tex
		tlt.position = grid.tile_to_local_center(gp) + Vector2(-28, 0)
		tlt.color = Color("#22E3FF")
		tlt.energy = 0.42
		tlt.texture_scale = 1.85
		tlt.range_z_min = -10
		tlt.range_z_max = 30
		lights_root.add_child(tlt)
		_thruster_lights.append(tlt)

	# 7. Interior Console Monitor Display Glow & Vibrant Leisure Module Lights (Arcade, Hydro-Tub, Lounge, Disco!)
	for cgp in grid.find_all_tiles_of_type("CONSOLE"):
		_accent_lights.append(_make_interior_light(grid.tile_to_local_center(cgp), Color("#38D9FF"), 0.24, 1.35))
	for mgp in grid.installed_modules.keys():
		var mid := str(grid.installed_modules[mgp])
		var mp := grid.tile_to_local_center(mgp)
		if mid == "mod_arcade_cabinet":
			_accent_lights.append(_make_interior_light(mp, Color("#FF4D9E"), 0.42, 1.85))
		elif mid == "mod_hydro_tub":
			_accent_lights.append(_make_interior_light(mp, Color("#24F2E0"), 0.40, 1.95))
		elif mid == "mod_chill_lounge":
			_accent_lights.append(_make_interior_light(mp, Color("#FFB84A"), 0.34, 1.85))
		elif mid == "mod_disco_floor":
			var dlt := _make_interior_light(mp, Color("#FF3E8A"), 0.58, 2.50)
			_disco_lights.append(dlt)

	# 8. Transponder-Linked Port-Red (-Y) / Starboard-Green (+Y) / Tail-White Navigation Strobes (cast colored light on hull!)
	var hr := _get_sculpted_hull_rect()
	var port_p := Vector2(hr.size.x * 0.05, hr.position.y + 22.0)
	var stbd_p := Vector2(hr.size.x * 0.05, hr.end.y - 22.0)
	var tail_p := Vector2(hr.position.x + 26.0, 0.0)
	_nav_port_light = _make_exterior_strobe_light(port_p, Color("#FF2A3C"), 2.4)
	_nav_stbd_light = _make_exterior_strobe_light(stbd_p, Color("#26FF78"), 2.4)
	_nav_tail_light = _make_exterior_strobe_light(tail_p, Color("#EEF8FF"), 2.1)


func _make_exterior_strobe_light(local_pos: Vector2, col: Color, scale_val: float) -> PointLight2D:
	var lt := PointLight2D.new()
	lt.texture = _light_radial_tex
	lt.position = local_pos
	lt.color = col
	lt.energy = 0.0
	lt.texture_scale = scale_val
	lt.height = 42.0
	lt.range_z_min = -12
	lt.range_z_max = 35
	lights_root.add_child(lt)
	return lt


func _sync_shield_bounds() -> void:
	if _shield_rect == null:
		return
	var hr := _get_sculpted_hull_rect().grow(38.0)
	_shield_rect.position = hr.position
	_shield_rect.size = hr.size


func update_shield_visual(ratio: float, hit_flash: float, hit_angle: float) -> void:
	_shield_ratio = clampf(ratio, 0.0, 1.0)
	if hit_flash > 0.0:
		_shield_flash = maxf(_shield_flash, hit_flash)
		_shield_hit_angle = hit_angle
	_sync_shield_bounds()
	if _shield_rect != null and _shield_mat != null:
		_shield_rect.visible = (_shield_flash > 0.02) or (roof_alpha > 0.5 and _shield_ratio < 0.98 and _shield_ratio > 0.01)
		var scol := Color("#22E3FF") if _shield_ratio > 0.5 else (Color("#F2B134") if _shield_ratio > 0.25 else Color("#FF3E56"))
		_shield_mat.set_shader_parameter("shield_color", scol)
		_shield_mat.set_shader_parameter("shield_ratio", _shield_ratio)
		_shield_mat.set_shader_parameter("hit_flash", _shield_flash)
		_shield_mat.set_shader_parameter("hit_angle", _shield_hit_angle)


func _draw_nav_strobes() -> void:
	if not GameState.transponder_active:
		return
	var hr := _get_sculpted_hull_rect()
	var port_p := Vector2(hr.size.x * 0.05, hr.position.y + 22.0)
	var stbd_p := Vector2(hr.size.x * 0.05, hr.end.y - 22.0)
	var tail_p := Vector2(hr.position.x + 26.0, 0.0)
	var blink := 1.0 if fmod(_spark_anim, 1.35) < 0.22 else 0.22
	var tail_b := 1.0 if (fmod(_spark_anim + 0.55, 1.35) < 0.14) else 0.08
	_nav_strobe_layer.draw_circle(port_p, 8.5 * blink + 3.0, Color(1.0, 0.16, 0.24, 0.45 * blink))
	_nav_strobe_layer.draw_circle(port_p, 3.8, Color(1.0, 0.35, 0.40, 0.95))
	_nav_strobe_layer.draw_circle(stbd_p, 8.5 * blink + 3.0, Color(0.15, 1.0, 0.46, 0.45 * blink))
	_nav_strobe_layer.draw_circle(stbd_p, 3.8, Color(0.35, 1.0, 0.62, 0.95))
	_nav_strobe_layer.draw_circle(tail_p, 7.5 * tail_b + 2.0, Color(0.92, 0.98, 1.0, 0.65 * tail_b))
	_nav_strobe_layer.draw_circle(tail_p, 3.0, Color(1.0, 1.0, 1.0, 0.85 * tail_b + 0.15))


func _make_interior_light(local_pos: Vector2, col: Color, energy_val: float, scale_val: float) -> PointLight2D:
	var lt := PointLight2D.new()
	lt.texture = _light_radial_tex
	lt.position = local_pos
	lt.color = col
	lt.energy = energy_val
	lt.texture_scale = scale_val
	lt.range_z_min = -5
	lt.range_z_max = 22
	lights_root.add_child(lt)
	return lt


func _update_dynamic_lighting() -> void:
	var interior_vis := clampf(1.0 - roof_alpha * 1.15, 0.0, 1.0)
	var is_red := (alert_mode == "RED_ALERT")
	var lights_dim := grid.lights_off

	for item in _corridor_lights:
		var lt: PointLight2D = item["node"]
		if not is_instance_valid(lt):
			continue
		if interior_vis <= 0.02:
			lt.enabled = false
			continue
		lt.enabled = true
		if is_red:
			# Sweeping dramatic DEEP CRIMSON emergency strobe wave pulsing down corridors (zero hot-pink blowout!)
			var wave := 0.5 + 0.5 * sin(_spark_anim * 7.8 - float(item["phase"]))
			var strobe := pow(wave, 1.8)
			lt.color = Color("#FF0D22")
			lt.energy = (0.28 + 0.82 * strobe) * interior_vis
			lt.texture_scale = 1.95 + 0.45 * strobe
		elif lights_dim:
			lt.color = Color("#2C4C6B")
			lt.energy = 0.04 * interior_vis
			lt.texture_scale = 1.50
		else:
			lt.color = Color("#D8EEFF")
			lt.energy = 0.18 * interior_vis
			lt.texture_scale = 1.65

	var r_pulse := 0.94 + 0.16 * sin(_spark_anim * 4.2)
	for rlt in _reactor_lights:
		if is_instance_valid(rlt):
			rlt.enabled = interior_vis > 0.02
			rlt.color = Color("#FF2848") if is_red else Color("#22E3FF")
			rlt.energy = (0.68 if lights_dim else 0.36) * r_pulse * interior_vis

	for alt in _accent_lights:
		if is_instance_valid(alt):
			alt.enabled = interior_vis > 0.02
			alt.energy = (0.22 if lights_dim else (0.20 if is_red else 0.24)) * interior_vis

	var eng_def := GameState.get_active_engine()
	var exhaust_col := Color(str(eng_def.get("exhaust_color", str(_livery.get("canopy_tint", "#22E3FF")))))
	for tlt in _thruster_lights:
		if is_instance_valid(tlt):
			var heat := clampf(thrust_active, 0.0, 1.0)
			tlt.color = exhaust_col.lerp(Color("#FFE8B0"), heat * 0.28)
			tlt.energy = (0.22 if interior_vis > 0.5 else 0.56) + thrust_active * 1.15 + 0.08 * sin(_spark_anim * 22.0)

	# Vibrant RGB Rainbow Party Lighting on Mini-Disco Floors!
	for d_idx in range(_disco_lights.size()):
		var dlt := _disco_lights[d_idx]
		if is_instance_valid(dlt):
			dlt.enabled = interior_vis > 0.02
			var hue := fmod(_spark_anim * 0.42 + float(d_idx) * 0.33, 1.0)
			dlt.color = Color.from_hsv(hue, 0.82, 1.0)
			dlt.energy = (0.48 + 0.24 * sin(_spark_anim * 8.0)) * interior_vis

	# Transponder-Linked Wingtip Red/Green + Tail White Navigation Strobe Lights (OFF when Transponder OFF!)
	var tp_on := GameState.transponder_active
	var strobe_on := 1.0 if fmod(_spark_anim, 1.35) < 0.22 else 0.18
	var tail_on := 1.0 if fmod(_spark_anim + 0.55, 1.35) < 0.14 else 0.0
	if _nav_port_light != null and is_instance_valid(_nav_port_light):
		_nav_port_light.enabled = tp_on
		_nav_port_light.energy = 1.35 * strobe_on if tp_on else 0.0
	if _nav_stbd_light != null and is_instance_valid(_nav_stbd_light):
		_nav_stbd_light.enabled = tp_on
		_nav_stbd_light.energy = 1.35 * strobe_on if tp_on else 0.0
	if _nav_tail_light != null and is_instance_valid(_nav_tail_light):
		_nav_tail_light.enabled = tp_on
		_nav_tail_light.energy = 1.15 * tail_on if tp_on else 0.0
	if _nav_strobe_layer != null:
		_nav_strobe_layer.visible = tp_on
		if tp_on:
			_nav_strobe_layer.queue_redraw()


func pulse_graze(color: Color, strength: float = 1.0, from_pos: Vector2 = Vector2.ZERO) -> void:
	## M3.5: Grazing-Glow auslösen — die Hülle leuchtet in Laserfarbe auf (Pulslicht
	## an der gestreiften Seite + abklingender Phosphor-Sheen) und klingt schnell ab.
	_graze_color = color
	_graze_alpha = clampf(maxf(_graze_alpha, 0.6 * strength), 0.0, 0.92)
	if _graze_layer != null:
		_graze_layer.visible = true
		_graze_layer.queue_redraw()
	if _graze_light != null and from_pos != Vector2.ZERO:
		var rim := (from_pos - global_position).normalized() * 210.0
		_graze_light.global_position = global_position + rim
		_graze_light.color = color
		_graze_light.energy = 1.7 * strength
		_graze_light.enabled = true
	queue_redraw()


func _draw_graze_glow() -> void:
	if _graze_alpha <= 0.01 or _sculpted_hull_tex == null or _graze_layer == null:
		return
	_graze_layer.modulate = Color(_graze_color.r, _graze_color.g, _graze_color.b, _graze_alpha)
	_graze_layer.draw_texture_rect(_sculpted_hull_tex, _get_sculpted_hull_rect(), false, Color.WHITE)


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

	# 2. Persistent Career Crew (Normal Start = 1 loyal starter crewmate + any hired/rescued crew!)
	var floor_pool := grid.find_all_tiles_of_type("CORRIDOR") + grid.find_all_tiles_of_type("FLOOR")
	var helm_pos := grid.find_tile_of_type("COCKPIT_HELM")
	var dock_pos := grid.find_tile_of_type("BOT_DOCK")
	var c_idx := 0
	for crew_def in GameState.hired_crew:
		var spawn_gp := grid.captain_spawn
		var progs: Array = crew_def.get("programs", [])
		if "PILOT" in progs and helm_pos != Vector2i(-1, -1):
			spawn_gp = helm_pos
		elif not floor_pool.is_empty():
			spawn_gp = floor_pool[(c_idx * 3 + 1) % floor_pool.size()]
		var cu := CrewUnit.new()
		cu.setup_crew_member(grid, job_board, crew_def, spawn_gp)
		units_root.add_child(cu)
		units.append(cu)
		c_idx += 1

	# 3. Full Sandbox Bots & Passengers ONLY when specifically requested by QA flags
	# (Normal Game Start stays lean: 1 small ship + 1 crew, earning bots/crew/passengers!)
	var sandbox_qa := QaCapture.cli_start_inspection or QaCapture.cli_trigger_damage
	if sandbox_qa:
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

		var seat_tiles := grid.find_all_tiles_of_type("PASSENGER_SEAT")
		var spawn_spots: Array[Vector2i] = []
		for st in seat_tiles:
			spawn_spots.append(st)
		for st in seat_tiles:
			var south := st + Vector2i(0, 1)
			if grid.get_tile(south) == "FLOOR" and not (south in spawn_spots):
				spawn_spots.append(south)
		var arch_by_id: Dictionary = {}
		for a in DataRegistry.get_list("passengers", "archetypes"):
			arch_by_id[str(a["id"])] = a
		var manifest := ["vip_wanted_courier", "curious_tourist", "drunk_gambler", "undercover_pirate", "calm_commuter", "calm_commuter"]
		for i in range(mini(manifest.size(), spawn_spots.size())):
			var npc_prof := NpcGenerator.generate_random_profile(_rng, "passenger")
			var arch: Dictionary = arch_by_id.get(manifest[i], {})
			var p := CrewUnit.new()
			p.setup_npc_passenger(grid, job_board, "npc_pass_%d" % i, npc_prof, spawn_spots[i], arch)
			units_root.add_child(p)
			units.append(p)


## Spawns a newly hired or rescued crew member right at the ship's Airlock!
func add_crew_member(crew_def: Dictionary) -> CrewUnit:
	var spawn_gp := grid.find_tile_of_type("AIRLOCK")
	if spawn_gp == Vector2i(-1, -1) or not grid.is_walkable(spawn_gp):
		spawn_gp = grid.captain_spawn
	var cu := CrewUnit.new()
	if bool(crew_def.get("is_bot", false)):
		var bdef: Dictionary = crew_def.duplicate(true)
		bdef["home_tile"] = [spawn_gp.x, spawn_gp.y]
		cu.setup_bot(grid, job_board, bdef)
	else:
		cu.setup_crew_member(grid, job_board, crew_def, spawn_gp)
	units_root.add_child(cu)
	units.append(cu)
	cu.show_bubble("An Bord gemeldet, Captain!", 3.2)
	return cu


func _get_sculpted_hull_rect() -> Rect2:
	var ts := float(grid.tile_size)
	# Slightly generous scale (+3.6x / +3.4y) so the sleek chamfered 3D hull cleanly envelops
	# the entire interior floorplan during Holo-Sweep and leaves ZERO peeking corners in Flight Mode!
	var hull_w := float(grid.width + 3.8) * ts
	var hull_h := float(grid.height + 3.4) * ts
	return Rect2(-hull_w * 0.5, -hull_h * 0.5, hull_w, hull_h)


func get_nose_half_length() -> float:
	## Half-length along the ship's forward (+X) axis so DockingController mates nose-to-collar cleanly!
	return _get_sculpted_hull_rect().size.x * 0.5


func _sync_roof_shader_params() -> void:
	var hr := _get_sculpted_hull_rect()
	for mat in [_roof_mat, _skirt_mat]:
		if mat == null:
			continue
		mat.set_shader_parameter("hull_primary", Color(str(_livery.get("hull_primary", "#DCE6F0"))))
		mat.set_shader_parameter("hull_secondary", Color(str(_livery.get("hull_secondary", "#1F3B6D"))))
		mat.set_shader_parameter("hull_stripe", Color(str(_livery.get("hull_stripe", "#22E3FF"))))
		mat.set_shader_parameter("canopy_tint", Color(str(_livery.get("canopy_tint", "#22E3FF"))))
		mat.set_shader_parameter("hull_min", hr.position)
		mat.set_shader_parameter("hull_size", hr.size)
	if _roof_mat != null:
		_roof_mat.set_shader_parameter("roof_progress", roof_alpha)
		_roof_mat.set_shader_parameter("enable_sweep", true)
	if _skirt_mat != null:
		_skirt_mat.set_shader_parameter("roof_progress", 1.0)
		_skirt_mat.set_shader_parameter("enable_sweep", false)


func _on_livery_changed(_livery_id: String) -> void:
	_livery = GameState.get_effective_livery()
	_sync_roof_shader_params()
	queue_redraw()
	exterior_skirt_layer.queue_redraw()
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
	# Apply live FTL-Style Crew Station Manning Bonuses!
	var manned := get_station_manning_summary()
	metrics["manned_stations"] = manned
	if bool(manned.get("HELM", false)):
		metrics["max_speed_ms"] = float(metrics.get("max_speed_ms", 120.0)) * 1.18
	if bool(manned.get("REACTOR", false)):
		metrics["total_thrust_kn"] = float(metrics.get("total_thrust_kn", 5000.0)) * 1.22
		metrics["max_speed_ms"] = float(metrics.get("max_speed_ms", 120.0)) * 1.08
	if bool(manned.get("SENSORS", false)):
		metrics["sensor_strength_m"] = float(metrics.get("sensor_strength_m", 2600.0)) * 1.30
	EventBus.ship_metrics_updated.emit(metrics)
	queue_redraw()


## Returns live manned/unmanned map for all 4 FTL-style ship stations (HELM, REACTOR, SENSORS, AIRLOCK).
func get_station_manning_summary() -> Dictionary:
	var summary := {"HELM": false, "REACTOR": false, "SENSORS": false, "AIRLOCK": false}
	var st_tiles := {
		"HELM": grid.find_tile_of_type("COCKPIT_HELM"),
		"REACTOR": grid.find_tile_of_type("REACTOR"),
		"SENSORS": grid.find_tile_of_type("CONSOLE"),
		"AIRLOCK": grid.find_tile_of_type("AIRLOCK"),
	}
	for u in units:
		if u.is_disabled or u.kind in [CrewUnit.Kind.PASSENGER, CrewUnit.Kind.CRITTER]:
			continue
		for st_id in st_tiles.keys():
			var t: Vector2i = st_tiles[st_id]
			if t != Vector2i(-1, -1) and absi(u.current_tile.x - t.x) + absi(u.current_tile.y - t.y) <= 1:
				summary[st_id] = true
	return summary


func has_active_pilot_or_nav() -> bool:
	for u in units:
		if (u.kind == CrewUnit.Kind.BOT or u.kind == CrewUnit.Kind.CREW) and not u.is_disabled and "PILOT" in u.programs:
			return true
	return grid.nav_ai_tier >= 1


func set_autopilot_waypoint(world_pos: Vector2) -> void:
	autopilot_target = world_pos
	autopilot_active = true
	manual_override = false
	EventBus.autopilot_waypoint_set.emit(world_pos)
	EventBus.flight_status_changed.emit("AUTOPILOT: KURS AKTIV")
	var helm := grid.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		for u in units:
			if (u.kind == CrewUnit.Kind.BOT or u.kind == CrewUnit.Kind.CREW) and not u.is_disabled and "PILOT" in u.programs:
				u.command_move_to(helm, false)
				u.show_bubble("Kurs gesetzt! Fliege los.", 2.2)
				break


func clear_autopilot() -> void:
	autopilot_active = false
	EventBus.autopilot_cleared.emit()


## Triebwerk-Layout Backbord (-Y = links) vs. Steuerbord (+Y = rechts)!
## Regression-Fix: Vorher wurde gp.x < mid_x geprüft (alle Heck-Triebwerke links!).
func get_engine_layout() -> Dictionary:
	var left := 0
	var right := 0
	var mid_y := float(grid.height) * 0.5
	for gp in grid.find_all_tiles_of_type("THRUSTER"):
		if float(gp.y) + 0.5 < mid_y:
			left += 1
		else:
			right += 1
	for mgp in grid.installed_modules:
		if str(grid.installed_modules[mgp]) == "ext_aux_thruster":
			if float(mgp.y) + 0.5 < mid_y:
				left += 1
			else:
				right += 1
	return {"left": left, "right": right}


func set_roof_alpha_from_zoom(zoom_val: float) -> void:
	# Smooth cyan holographic scanline sweep between 1.38x (open interior) and 0.82x (closed armored hull)!
	var target_a := 0.0 if force_interior_open else clampf((1.38 - zoom_val) / (1.38 - 0.82), 0.0, 1.0)
	if roof_peek_enabled and target_a > 0.35:
		target_a = 0.35
	var should_vis := target_a > 0.01
	if absf(target_a - roof_alpha) > 0.004 or roof_layer.visible != should_vis:
		roof_alpha = target_a
		roof_layer.visible = should_vis
		# Hide interior units & cutaway skirt cleanly once exterior hull is fully closed (> 0.94)
		var fully_closed := roof_alpha >= 0.94
		if units_root != null:
			units_root.visible = not fully_closed
		if exterior_skirt_layer != null:
			exterior_skirt_layer.visible = not fully_closed
		if _roof_mat != null:
			_roof_mat.set_shader_parameter("roof_progress", roof_alpha)
		else:
			roof_layer.modulate.a = roof_alpha
		EventBus.roof_alpha_changed.emit(roof_alpha)
		queue_redraw()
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
		cage_gp = Vector2i(10, 8)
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
	set_alert_mode("RED_ALERT")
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
			var info := jettison_external_pod_with_position()
			if info.is_empty():
				return "Keine Außen-Pods an den Mag-Clamps vorhanden!"
			EventBus.external_pod_jettisoned.emit(
				str(info["item_id"]), str(info["item_name"]), float(info["mass_kg"]),
				info["world_pos"], info["impulse"]
			)
			return "Mag-Clamp ausgeklinkt: %s abgeworfen — driftet mit eigenem Impuls weiter!" % str(info["item_name"])
		"TOGGLE_LIGHTS":
			grid.lights_off = not grid.lights_off
			queue_redraw()
			return "Raumlicht " + ("AUSGESCHALTET (Zöllner-Sichtkegel -45%!)" if grid.lights_off else "WIEDER EINGESCHALTET")
		"TRIGGER_FALSE_ALARM":
			var r_tile := grid.find_tile_of_type("REACTOR")
			if r_tile == Vector2i(-1, -1):
				r_tile = Vector2i(4, 3)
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


func jettison_external_pod_with_position() -> Dictionary:
	## Klinkt den ersten belegten Außen-Pod aus & liefert World-Position + Abwurf-Impuls
	## zurück, damit die Welt einen DriftCargoPod spawnen kann (Zero-Docking-Jettison M3).
	for hp in grid.hardpoints.values():
		var cuid := str(hp.get("cargo_uid", ""))
		if cuid.is_empty() or not grid.cargo.has(cuid):
			continue
		var cargo_def: Dictionary = grid.cargo[cuid]
		var item_id := str(cargo_def["item_id"])
		var item_def := DataRegistry.get_by_id("items", item_id)
		var gp: Vector2i = hp["grid_pos"]
		var world_pos := to_global(grid.tile_to_local_center(gp))
		var side := str(hp.get("side", "port"))
		var outward := Vector2(0, -1) if side == "port" else Vector2(0, 1)
		var fwd := Vector2.RIGHT.rotated(rotation)
		var impulse := velocity + outward.rotated(rotation) * (55.0 + _rng.randf_range(0.0, 30.0)) - fwd * 26.0
		hp["cargo_uid"] = ""
		grid.cargo.erase(cuid)
		_recompute_metrics()
		queue_redraw()
		roof_layer.queue_redraw()
		return {
			"item_id": item_id,
			"item_name": str(item_def.get("name", "Außen-Pod")),
			"mass_kg": float(item_def.get("mass_kg", 25.0)),
			"world_pos": world_pos,
			"impulse": impulse,
		}
	return {}


func trigger_test_explosion_and_damage() -> void:
	var fp := grid.find_all_tiles_of_type("FLOOR")
	var d1 := fp[mini(4, fp.size() - 1)] if not fp.is_empty() else Vector2i(9, 7)
	var d2 := fp[mini(10, fp.size() - 1)] if not fp.is_empty() else Vector2i(11, 6)
	var con := grid.find_tile_of_type("CONSOLE")
	grid.add_damage(d1, "explosion_scorch", 0.9, "Frachtraum-Explosion (Brandfleck)")
	grid.add_damage(d2, "bullet_holes", 0.7, "Einschusslöcher (Hüllenwand)")
	if con != Vector2i(-1, -1):
		grid.add_damage(con, "console_spark", 0.8, "Defekte Konsole")
	_explosion_vfx_pos = grid.tile_to_local_center(d1)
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

	# Auto-toggle Red Alert if a hostile pirate is rampaging on board!
	if _has_hostile_pirate() and alert_mode != "RED_ALERT":
		set_alert_mode("RED_ALERT")

	_update_dynamic_lighting()
	if _shield_flash > 0.0:
		_shield_flash = maxf(0.0, _shield_flash - delta * 2.4)
		update_shield_visual(_shield_ratio, 0.0, _shield_hit_angle)

	# M3.5: Grazing-Glow klingt ab (läuft auch bei Physik-Lock/Pause).
	if _graze_alpha > 0.0:
		_graze_alpha = maxf(0.0, _graze_alpha - 0.85 * delta)
		if _graze_layer != null:
			_graze_layer.visible = _graze_alpha > 0.01
			_graze_layer.queue_redraw()
	if _graze_light != null and _graze_light.enabled:
		_graze_light.energy = maxf(0.0, _graze_light.energy - 3.4 * delta)
		if _graze_light.energy <= 0.02:
			_graze_light.enabled = false

	if GameState.game_paused:
		return

	if physics_locked:
		return

	if alert_mode == "RED_ALERT" and int(_spark_anim * 12.0) != int((_spark_anim - delta) * 12.0):
		queue_redraw()
	if _explosion_vfx_timer > 0.0:
		_explosion_vfx_timer = maxf(0.0, _explosion_vfx_timer - delta)
		queue_redraw()
	elif not grid.damage_map.is_empty() and int(_spark_anim * 6.0) != int((_spark_anim - delta) * 6.0):
		queue_redraw()

	var max_spd := float(metrics.get("max_speed_ms", 140.0)) * 4.2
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
		velocity += fwd_dir * (manual_fwd * 520.0 * delta)
		velocity += right_dir * (manual_strafe * 280.0 * delta)
		if absf(manual_fwd) > 0.15:
			rotation += drift_rad * 0.35 * manual_fwd * delta
			thrust_active = absf(manual_fwd)
	elif autopilot_active:
		if not has_active_pilot_or_nav():
			EventBus.flight_status_changed.emit("STEUER UNBESETZT — TREIBT!")
		else:
			var to_target := autopilot_target - global_position
			var dist := to_target.length()
			if dist < 96.0:
				clear_autopilot()
				EventBus.flight_status_changed.emit("ZIEL ERREICHT (STANDBY)")
			else:
				var desired_angle := to_target.angle()
				rotation = lerp_angle(rotation, desired_angle, clampf(delta * 3.2, 0.0, 1.0))
				var desired_vel := to_target.normalized() * minf(max_spd * 0.85, dist * 1.4)
				velocity = velocity.move_toward(desired_vel, 360.0 * delta)
				thrust_active = 0.78
				EventBus.flight_status_changed.emit("PILOT-BOT: UNTERWEGS (%.0f m)" % dist)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 145.0 * delta)

	# M3: Retro-Audio-Hook — thruster_state_changed nur bei relevanter Änderung emittieren.
	var rcs_now := has_manual_input
	if absf(thrust_active - _last_thruster_thrust) > 0.06 or rcs_now != _last_thruster_rcs:
		_last_thruster_thrust = thrust_active
		_last_thruster_rcs = rcs_now
		EventBus.thruster_state_changed.emit(thrust_active, rcs_now)
	# v0.0.1.2: Triebwerk-Scheren-Pan — seitlicher Schub (A/D/QE) schert das Sound-Panel.
	if absf(manual_strafe - _last_thruster_strafe) > 0.06:
		_last_thruster_strafe = manual_strafe
		EventBus.thruster_strafe_changed.emit(manual_strafe)

	if velocity.length() > max_spd:
		velocity = velocity.normalized() * max_spd
	global_position += velocity * delta
	if thrust_active > 0.05:
		queue_redraw()
		roof_layer.queue_redraw()


func _is_exterior_wall(gp: Vector2i) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			if grid.get_tile(gp + Vector2i(dx, dy)) == "VOID":
				return true
	return false


func _is_wall_connector(gp: Vector2i) -> bool:
	var tt := grid.get_tile(gp)
	return tt in ["WALL", "SECRET_WALL", "DOOR", "THRUSTER"]


func _draw_exterior_skirt() -> void:
	## Draws the sculpted 3D spacecraft hull beneath the interior cutaway so bow mandibles,
	## swept wings, engine cowlings & chamfered armor shoulders frame the interior seamlessly!
	if _sculpted_hull_tex != null:
		exterior_skirt_layer.draw_texture_rect(_sculpted_hull_tex, _get_sculpted_hull_rect(), false, Color(0.92, 0.95, 1.0, 1.0))


func _draw() -> void:
	var ts := float(grid.tile_size)
	var half := grid.get_grid_pixel_center()
	var hull_pri := Color(str(_livery.get("hull_primary", "#DCE6F0")))
	var stripe := Color(str(_livery.get("hull_stripe", "#22E3FF")))
	var canopy := Color(str(_livery.get("canopy_tint", "#22E3FF")))
	var eng_def := GameState.get_active_engine()
	var plume_col := Color(str(eng_def.get("exhaust_color", str(_livery.get("canopy_tint", "#22E3FF")))))
	var is_red := (alert_mode == "RED_ALERT")
	var red_pulse := 0.45 + 0.55 * sin(_spark_anim * 7.8)

	# 1. Animated Thruster Ion Plumes behind THRUSTER tiles (tinted by installed Engine Drive!)
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.get_tile(Vector2i(x, y)) == "THRUSTER":
				var p := Vector2((x - 1.15) * ts, (y + 0.5) * ts) - half
				var fl := (22.0 if thrust_active <= 0.05 else 38.0 + thrust_active * 42.0) + sin(_spark_anim * 32.0) * 5.0
				var plume := PackedVector2Array([
					p + Vector2(0, -8.5),
					p + Vector2(-fl - 6.0, 0),
					p + Vector2(0, 8.5),
				])
				draw_colored_polygon(plume, Color(plume_col.r, plume_col.g, plume_col.b, 0.54 if thrust_active <= 0.05 else 0.92))
				draw_colored_polygon(PackedVector2Array([
					p + Vector2(0, -3.8), p + Vector2(-fl * 0.58, 0), p + Vector2(0, 3.8)
				]), Color(0.95, 0.99, 1.0, 0.88))

	# In full Flight Mode (closed armored hull), skip interior grid drawing so the sculpted 3D ship
	# silhouette stays 100% razor-clean with zero peeking rectangular interior wall corners!
	if roof_alpha >= 0.94:
		return

	# 2. PASS 1 — Calm Architectural Room Floors, Illuminated Corridors & Outer Armor Walls!
	var thin_walls: Array[Vector2i] = []
	var door_tiles: Array[Vector2i] = []
	var hero_props: Array = []   # drawn in Pass 3 with varied non-1x1 footprints!

	for y in range(grid.height):
		for x in range(grid.width):
			var gp := Vector2i(x, y)
			var tt := grid.get_tile(gp)
			if tt == "VOID":
				continue
			var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))

			# Interior Dividing Walls & Doors: render calm floor underneath first, then slim bulkhead in Pass 2!
			if (tt == "WALL" or tt == "SECRET_WALL") and not _is_exterior_wall(gp):
				var base_floor_key := "corridor" if (grid.get_tile(gp + Vector2i(0, 1)) == "CORRIDOR" and grid.get_tile(gp + Vector2i(0, -1)) == "CORRIDOR") else "floor_standard"
				_draw_int_tex(base_floor_key, r)
				thin_walls.append(gp)
				continue

			if tt == "DOOR":
				_draw_int_tex("corridor", r)
				door_tiles.append(gp)
				continue

			if tt in ["CONSOLE", "PASSENGER_SEAT", "REACTOR", "COCKPIT_HELM", "BOT_DOCK", "ANIMAL_CAGE", "THRUSTER", "AIRLOCK"]:
				# Draw clean matching zone floor first so 3D Blender props & drop shadows sit naturally on deck!
				var floor_key := "floor_standard"
				if tt == "REACTOR" or tt == "THRUSTER":
					floor_key = "floor_engine"
				elif tt == "AIRLOCK":
					floor_key = "corridor"
				elif tt == "COCKPIT_HELM" or _is_near_tile_type(gp, "COCKPIT_HELM", 2):
					floor_key = "floor_cockpit"
				_draw_int_tex(floor_key, r)
				hero_props.append({"gp": gp, "tt": tt, "rect": r})
				continue

			var tex_key := _pick_interior_tile_key(gp, tt)
			_draw_int_tex(tex_key, r)

			# Subtle Sleek Corridor Edge Guide Rails (NO noisy dot spam!)
			if tt == "CORRIDOR":
				var guide_col := Color(1.0, 0.14, 0.28, 0.38 + 0.42 * red_pulse) if is_red else (
					Color(0.14, 0.36, 0.50, 0.18) if grid.lights_off else Color(0.13, 0.89, 1.0, 0.28)
				)
				var has_n := grid.get_tile(gp + Vector2i(0, -1)) in ["CORRIDOR", "DOOR", "AIRLOCK"]
				var has_s := grid.get_tile(gp + Vector2i(0, 1)) in ["CORRIDOR", "DOOR", "AIRLOCK"]
				var has_w := grid.get_tile(gp + Vector2i(-1, 0)) in ["CORRIDOR", "DOOR", "AIRLOCK"]
				var has_e := grid.get_tile(gp + Vector2i(1, 0)) in ["CORRIDOR", "DOOR", "AIRLOCK"]
				if not has_n:
					draw_line(Vector2(r.position.x + 1, r.position.y + 3.0), Vector2(r.end.x - 1, r.position.y + 3.0), guide_col, 1.4)
				if not has_s:
					draw_line(Vector2(r.position.x + 1, r.end.y - 3.0), Vector2(r.end.x - 1, r.end.y - 3.0), guide_col, 1.4)
				if not has_w and (has_n or has_s):
					draw_line(Vector2(r.position.x + 3.0, r.position.y + 1), Vector2(r.position.x + 3.0, r.end.y - 1), guide_col, 1.4)
				if not has_e and (has_n or has_s):
					draw_line(Vector2(r.end.x - 3.0, r.position.y + 1), Vector2(r.end.x - 3.0, r.end.y - 1), guide_col, 1.4)

			# Soft Floor Ambient Occlusion cast directly beneath solid outer walls
			if grid.is_walkable_tile_type(tt) and tt != "SECRET_WALL":
				var north_gp := gp + Vector2i(0, -1)
				if grid.get_tile(north_gp) == "WALL" and _is_exterior_wall(north_gp):
					draw_rect(Rect2(r.position.x, r.position.y, ts, 8.0), Color(0.03, 0.06, 0.12, 0.34))
				var west_gp := gp + Vector2i(-1, 0)
				if grid.get_tile(west_gp) == "WALL" and _is_exterior_wall(west_gp):
					draw_rect(Rect2(r.position.x, r.position.y, 5.5, ts), Color(0.03, 0.06, 0.12, 0.24))

			# Thick sculpted Titanium Outer Hull Armor Rim along true VOID edges!
			if (tt == "WALL" or tt == "SECRET_WALL") and _is_exterior_wall(gp):
				var rim_w := 6.5
				var bevel_c := hull_pri.darkened(0.26)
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

	# 2a. Subtle Architectural Deck Zone Stencils + FTL-Style Manned/Unmanned Station Rings!
	_draw_deck_zone_stencils(ts, half)
	_draw_ftl_station_rings()

	# 2b. PASS 2 — HALF-THICKNESS (~11px) CONNECTED ARCHITECTURAL INTERIOR DIVIDING WALLS!
	for gp in thin_walls:
		_draw_thin_interior_wall(gp, ts, half, is_red, red_pulse)

	# 2c. PASS 2b — SLIM AXIS-ALIGNED SLIDING BULKHEAD DOORS!
	for gp in door_tiles:
		_draw_slim_sliding_door(gp, ts, half, is_red)

	# 2d. PASS 3 — HIGH-CRAFT 3D BLENDER EQUIPMENT & HERO FURNITURE!
	for prop in hero_props:
		var gp: Vector2i = prop["gp"]
		var tt: String = prop["tt"]
		var r: Rect2 = prop["rect"]
		var c := r.get_center()
		if tt == "CONSOLE":
			var off := Vector2(0, -4.0)
			if grid.get_tile(gp + Vector2i(0, 1)) == "WALL":
				off = Vector2(0, 5.0)
			var cr := Rect2(c - Vector2(18.0, 18.0) + off, Vector2(36.0, 36.0))
			_draw_int_tex("console", cr)
		elif tt == "PASSENGER_SEAT":
			var sr := Rect2(c - Vector2(15.0, 15.0), Vector2(30.0, 30.0))
			_draw_int_tex("passenger_seat", sr)
		elif tt == "BOT_DOCK":
			var br := Rect2(c - Vector2(18.0, 18.0), Vector2(36.0, 36.0))
			_draw_int_tex("bot_dock", br)
		elif tt == "ANIMAL_CAGE":
			var ar := Rect2(c - Vector2(18.0, 18.0), Vector2(36.0, 36.0))
			_draw_int_tex("animal_cage", ar)
		elif tt == "THRUSTER":
			var tr := Rect2(c - Vector2(19.5, 19.5), Vector2(39.0, 39.0))
			_draw_int_tex("thruster", tr)
		elif tt == "AIRLOCK":
			var lr := Rect2(c - Vector2(18.0, 18.0), Vector2(36.0, 36.0))
			_draw_int_tex("airlock", lr)
		elif tt == "REACTOR":
			# Oversized 1.48x Sculpted 3D Hero Fusion Core with tasteful plasma aura!
			var rr := Rect2(c - Vector2(ts * 0.74, ts * 0.74), Vector2(ts * 1.48, ts * 1.48))
			var aura_col := Color(1.0, 0.22, 0.42, 0.18) if is_red else Color(0.13, 0.89, 1.0, 0.16 + 0.08 * sin(_spark_anim * 4.5))
			draw_circle(c, ts * 0.74, aura_col)
			_draw_int_tex("reactor", rr)
		elif tt == "COCKPIT_HELM":
			# Oversized 1.44x Sculpted 3D Curved Command Helm & Pilot Swivel Chair!
			var hr := Rect2(c - Vector2(ts * 0.72, ts * 0.72), Vector2(ts * 1.44, ts * 1.44))
			_draw_int_tex("cockpit_helm", hr)

	# 3. External Mag-Clamp Hardpoints & Scan-Shadow Overlay
	if show_secret_overlay:
		for sgp in grid.get_scan_shadow_tiles():
			var sr := Rect2(Vector2(sgp.x * ts, sgp.y * ts) - half, Vector2(ts, ts))
			draw_rect(sr, Color(0.05, 0.25, 0.42, 0.14))

	for hp in grid.hardpoints.values():
		var hgp: Vector2i = hp["grid_pos"]
		var hr := Rect2(Vector2(hgp.x * ts, hgp.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr.grow(-2), Color(0.06, 0.12, 0.22, 0.80))
		draw_rect(hr.grow(-2), stripe, false, 1.8)
		draw_circle(hr.get_center(), 3.2, Color("#F2B134"))

	# 3b. Installed Interior & External Ship Modules (Varied Footprint!)
	for mgp in grid.installed_modules.keys():
		var mid := str(grid.installed_modules[mgp])
		var mtex: Texture2D = _mod_tex.get(mid)
		var is_ext_mod := mid.begins_with("ext_")
		var center := grid.tile_to_local_center(mgp)
		var sz := Vector2(42.0, 38.0) if is_ext_mod else Vector2(26.0, 26.0)
		var mr := Rect2(center - sz * 0.5, sz)
		if mid == "ext_aux_thruster":
			var p := Vector2(mgp.x * ts, (mgp.y + 0.5) * ts) - half
			var fl := 20.0 + thrust_active * 28.0 + sin(_spark_anim * 34.0) * 4.0
			draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -6), p + Vector2(-fl, 0), p + Vector2(-4, 6)]), Color(canopy.r, canopy.g, canopy.b, 0.78))
		if mtex != null:
			draw_texture_rect(mtex, mr, false)

	# 4. Persistent Visible Bump-Mapped Damage Decals (scorch craters, hull cracks, sparks!)
	for dmg in grid.damage_map.values():
		var dgp: Vector2i = dmg["grid_pos"]
		var dc := grid.tile_to_local_center(dgp)
		var dtype := str(dmg.get("damage_type", "scorch_mark"))
		var sev := float(dmg.get("severity", 0.5))
		var dsz := 26.0 + sev * 18.0
		var dr := Rect2(dc - Vector2(dsz, dsz) * 0.5, Vector2(dsz, dsz))
		if dtype == "explosion_scorch" or dtype == "scorch_mark":
			var dt: Texture2D = _dmg_tex.get("scorch_crater")
			if dt != null:
				draw_texture_rect(dt, dr, false)
			else:
				draw_circle(dc, 11.0 * sev + 4.0, Color(0.05, 0.07, 0.11, 0.74))
		elif dtype == "bullet_holes" or dtype == "dock_scrape":
			var bt: Texture2D = _dmg_tex.get("hull_breach_crack")
			if bt != null:
				draw_texture_rect(bt, dr, false)
			else:
				for off in [Vector2(-6, -4), Vector2(4, -6), Vector2(-2, 5), Vector2(7, 3)]:
					draw_circle(dc + off, 2.4, Color("#0B1220"))
		elif dtype == "console_spark":
			var pt: Texture2D = _dmg_tex.get("plasma_burn")
			if pt != null:
				draw_texture_rect(pt, dr, false, Color(1, 1, 1, 0.85))
			if int(_spark_anim * 8.0) % 2 == 0:
				draw_line(dc, dc + Vector2(10, -9), Color("#FFE066"), 2.0)
				draw_line(dc, dc + Vector2(-8, -10), Color("#22E3FF"), 1.6)
				draw_circle(dc, 3.0, Color("#FFFFFF"))

	# 5. Physical 3D Cargo Crates & External Pods (Crisp, unmistakable silhouettes!)
	for c in grid.cargo.values():
		if not str(c.get("carried_by", "")).is_empty():
			continue
		var cgp: Vector2i = c["grid_pos"]
		var iid := str(c["item_id"])
		var is_ext := bool(c.get("is_external", false))
		var center := grid.tile_to_local_center(cgp)
		var crate_sz := Vector2(29.0, 29.0)
		if is_ext:
			crate_sz = Vector2(46.0, 38.0)
		elif iid == "legal_reactor_coils":
			crate_sz = Vector2(32.0, 29.0)
		elif iid == "contra_data_cores":
			crate_sz = Vector2(28.0, 30.0)
		var cr := Rect2(center - crate_sz * 0.5, crate_sz)
		var hidden_in_hatch := grid.get_tile(cgp) == "HIDDEN_HATCH"
		var mod := Color(1, 1, 1, 0.64 if hidden_in_hatch else 1.0)
		var ptex: Texture2D = _prop_tex.get(iid)
		if ptex != null:
			draw_texture_rect(ptex, cr, false, mod)
		else:
			draw_rect(cr, Color("#F2B134"))

	# 6. Color-Coded Outfitting Slot Highlights + Build-Mode Placement Ghost OR Mouseover Highlight!
	if not build_module_id.is_empty():
		var mdef_b := DataRegistry.get_by_id("ship_modules", build_module_id)
		var is_ext_b := str(mdef_b.get("slot_type", "")) == "EXTERNAL_HARDPOINT"
		var cat_col := Color(str(mdef_b.get("category_color", "#F2B134" if is_ext_b else "#3CE89E")))
		var slot_pulse := 0.20 + 0.14 * sin(_spark_anim * 6.5)
		if is_ext_b:
			for hp in grid.hardpoints.values():
				var hgp: Vector2i = hp["grid_pos"]
				if str(hp.get("cargo_uid", "")).is_empty() and str(hp.get("module_id", "")).is_empty():
					var hbr := Rect2(Vector2(hgp.x * ts, hgp.y * ts) - half, Vector2(ts, ts))
					draw_rect(hbr, Color(cat_col.r, cat_col.g, cat_col.b, slot_pulse + 0.10))
					draw_rect(hbr.grow(2.0), cat_col, false, 2.2)
		else:
			for fy in range(grid.height):
				for fx in range(grid.width):
					var fgp := Vector2i(fx, fy)
					var ftt := grid.get_tile(fgp)
					if (ftt == "FLOOR" or ftt == "ENGINE_FLOOR") and grid.get_cargo_at(fgp).is_empty() and not grid.installed_modules.has(fgp):
						var fbr := Rect2(Vector2(fx * ts, fy * ts) - half, Vector2(ts, ts))
						draw_rect(fbr.grow(-2.0), Color(cat_col.r, cat_col.g, cat_col.b, slot_pulse * 0.55))
						draw_rect(fbr.grow(-2.0), Color(cat_col.r, cat_col.g, cat_col.b, 0.55), false, 1.2)
		if grid.is_in_bounds(hover_tile):
			var chk := grid.can_place_module(build_module_id, hover_tile)
			var ok := bool(chk["ok"])
			var bcol := cat_col if ok else Color("#E63956")
			var br := Rect2(Vector2(hover_tile.x * ts, hover_tile.y * ts) - half, Vector2(ts, ts))
			draw_rect(br, Color(bcol.r, bcol.g, bcol.b, 0.34))
			var btex: Texture2D = _mod_tex.get(build_module_id)
			if btex != null:
				draw_texture_rect(btex, br, false, Color(1, 1, 1, 0.85 if ok else 0.35))
			draw_rect(br.grow(1.5), bcol, false, 2.6)
	elif grid.is_in_bounds(hover_tile) and grid.get_tile(hover_tile) != "VOID":
		var hr := Rect2(Vector2(hover_tile.x * ts, hover_tile.y * ts) - half, Vector2(ts, ts))
		var pulse := 0.20 + 0.10 * sin(_spark_anim * 6.0)
		draw_rect(hr, Color(hover_accent.r, hover_accent.g, hover_accent.b, pulse))
		draw_rect(hr.grow(1.0), hover_accent, false, 2.2)

	# 7. Drag-&-Drop Hover Highlight
	if not drag_cargo_uid.is_empty() and grid.is_in_bounds(drag_hover_tile):
		var hr := Rect2(Vector2(drag_hover_tile.x * ts, drag_hover_tile.y * ts) - half, Vector2(ts, ts))
		draw_rect(hr, Color(0.13, 0.89, 1.0, 0.28))
		draw_rect(hr, Color("#22E3FF"), false, 2.4)

	# 8. Active Explosion / Head-Blast VFX Ring
	if _explosion_vfx_timer > 0.0:
		var t_inv := 1.0 - clampf(_explosion_vfx_timer / 1.6, 0.0, 1.0)
		draw_arc(_explosion_vfx_pos, 12.0 + t_inv * 48.0, 0, TAU, 32, Color(1.0, 0.82, 0.25, 1.0 - t_inv), 3.5)
		draw_circle(_explosion_vfx_pos, (1.0 - t_inv) * 24.0, Color(0.13, 0.89, 1.0, (1.0 - t_inv) * 0.45))

	# 9. Subtle Center-of-Mass (CoM) Crosshair
	if metrics.has("com_grid"):
		var com_g: Vector2 = metrics["com_grid"]
		var com_p := Vector2(com_g.x * ts, com_g.y * ts) - half
		draw_arc(com_p, 8.0, 0, TAU, 16, Color(0.24, 0.91, 0.62, 0.58), 1.4)
		draw_line(com_p + Vector2(-11, 0), com_p + Vector2(11, 0), Color(0.24, 0.91, 0.62, 0.58), 1.2)
		draw_line(com_p + Vector2(0, -11), com_p + Vector2(0, 11), Color(0.24, 0.91, 0.62, 0.58), 1.2)


func _draw_thin_interior_wall(gp: Vector2i, ts: float, half: Vector2, is_red: bool, red_pulse: float) -> void:
	## Sleek half-thickness (~11px) connected interior dividing bulkhead with crisp ink border,
	## brushed steel top bevel, contact floor shadow, and optional secret-wall X-Ray accent!
	var r := Rect2(Vector2(gp.x * ts, gp.y * ts) - half, Vector2(ts, ts))
	var c := r.get_center()
	var w := 11.0
	var hw := w * 0.5
	var n := _is_wall_connector(gp + Vector2i(0, -1))
	var s := _is_wall_connector(gp + Vector2i(0, 1))
	var w_conn := _is_wall_connector(gp + Vector2i(-1, 0))
	var e_conn := _is_wall_connector(gp + Vector2i(1, 0))

	var segs: Array[Rect2] = []
	segs.append(Rect2(c.x - hw, c.y - hw, w, w))
	if n:
		segs.append(Rect2(c.x - hw, r.position.y, w, ts * 0.5))
	if s:
		segs.append(Rect2(c.x - hw, c.y, w, ts * 0.5))
	if w_conn:
		segs.append(Rect2(r.position.x, c.y - hw, ts * 0.5, w))
	if e_conn:
		segs.append(Rect2(c.x, c.y - hw, ts * 0.5, w))

	# 1. Grounded floor drop shadow
	for sr in segs:
		draw_rect(Rect2(sr.position + Vector2(2.5, 4.0), sr.size), Color(0.02, 0.05, 0.11, 0.42))
	# 2. Crisp #0B1220 outer architectural ink contour
	for sr in segs:
		draw_rect(sr.grow(1.6), Color("#0B1220"))
	# 3. Brushed midnight-slate bulkhead beam body
	var body_col := Color("#46385C") if (grid.get_tile(gp) == "SECRET_WALL" and show_secret_overlay) else Color("#364D69")
	for sr in segs:
		draw_rect(sr, body_col)
	# 4. Crisp top-left bevel catch highlight + subtle Zelda-3/4 vertical front face lip
	var hi_col := Color("#8BA8C4")
	var face_col := Color("#233348")
	for sr in segs:
		draw_rect(Rect2(sr.position.x + 1.0, sr.position.y + 1.0, maxf(1.0, sr.size.x - 2.0), 2.2), hi_col)
		if sr.size.x > sr.size.y:
			draw_rect(Rect2(sr.position.x, sr.end.y - 2.5, sr.size.x, 3.5), face_col)
	# 5. Status LED ONLY on RED_ALERT or Secret-Wall X-Ray (clean, zero clutter in normal ops!)
	if is_red:
		draw_circle(c, 2.0, Color(1.0, 0.15, 0.30, 0.5 + 0.5 * red_pulse))
	elif grid.get_tile(gp) == "SECRET_WALL" and show_secret_overlay:
		draw_circle(c, 1.9, Color("#FF3E8A"))


func _draw_deck_zone_stencils(_ts: float, _half: Vector2) -> void:
	## Faint architectural floor stencils (BRÜCKE / MASCHINEN / SCHLEUSE / FRACHT) so every
	## compartment reads cleanly in under a second without adding HUD clutter!
	var font := UiThemeFactory.get_mono_font()
	var col := Color(0.84, 0.93, 1.0, 0.24)
	var helm := grid.find_tile_of_type("COCKPIT_HELM")
	if helm != Vector2i(-1, -1):
		var p := grid.tile_to_local_center(helm) + Vector2(-42, 26)
		draw_string(font, p, "BRÜCKE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	var reactors := grid.find_all_tiles_of_type("REACTOR")
	if not reactors.is_empty():
		var p := grid.tile_to_local_center(reactors[0]) + Vector2(-28, 30)
		draw_string(font, p, "REAKTOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	var air := grid.find_tile_of_type("AIRLOCK")
	if air != Vector2i(-1, -1):
		var p := grid.tile_to_local_center(air) + Vector2(-26, -20)
		draw_string(font, p, "SCHLEUSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.95, 0.72, 0.25, 0.34))
	var floors := grid.find_all_tiles_of_type("FLOOR")
	if floors.size() >= 6:
		var mid_f := floors[floors.size() / 2]
		var p := grid.tile_to_local_center(mid_f) + Vector2(-24, 4)
		draw_string(font, p, "FRACHTDECK", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)


func _draw_ftl_station_rings() -> void:
	## Clear FTL-style Crew Station Assignment Rings on Deck (Green = Manned Bonus Active, Amber = Unmanned).
	var manned := get_station_manning_summary()
	var font := UiThemeFactory.get_mono_font()
	var defs := [
		["HELM", grid.find_tile_of_type("COCKPIT_HELM"), "+18% TEMPO"],
		["REACTOR", grid.find_tile_of_type("REACTOR"), "+22% SCHUB"],
		["SENSORS", grid.find_tile_of_type("CONSOLE"), "+30% SENSOR"],
		["AIRLOCK", grid.find_tile_of_type("AIRLOCK"), "+35% ENTER"],
	]
	for d in defs:
		var st_id := str(d[0])
		var gp: Vector2i = d[1]
		if gp == Vector2i(-1, -1):
			continue
		var c := grid.tile_to_local_center(gp)
		var is_m := bool(manned.get(st_id, false))
		var rcol := Color(0.24, 0.91, 0.62, 0.68) if is_m else Color(0.95, 0.69, 0.20, 0.34)
		draw_arc(c, 19.0, 0.0, TAU, 24, rcol, 1.8 if is_m else 1.2)
		if is_m:
			draw_string(font, c + Vector2(-24, -22), str(d[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3CE89E"))


func _draw_slim_sliding_door(gp: Vector2i, ts: float, half: Vector2, is_red: bool) -> void:
	## Slim axis-aligned bulkhead blast door seated seamlessly inside our thin dividing walls!
	var r := Rect2(Vector2(gp.x * ts, gp.y * ts) - half, Vector2(ts, ts))
	var c := r.get_center()
	var horiz := _is_wall_connector(gp + Vector2i(-1, 0)) or _is_wall_connector(gp + Vector2i(1, 0))
	var locked := grid.is_door_locked(gp)
	var led := Color("#E63956") if (locked or is_red) else Color("#22E3FF")

	var frame: Rect2
	if horiz:
		frame = Rect2(r.position.x, c.y - 6.5, ts, 13.0)
	else:
		frame = Rect2(c.x - 6.5, r.position.y, 13.0, ts)

	draw_rect(Rect2(frame.position + Vector2(2.0, 3.5), frame.size), Color(0.02, 0.05, 0.11, 0.40))
	draw_rect(frame.grow(1.4), Color("#0B1220"))
	draw_rect(frame, Color("#24374F"))

	# Twin brushed titanium sliding blast leaves with glowing center seal
	if horiz:
		draw_rect(Rect2(frame.position.x + 3.0, frame.position.y + 2.0, ts * 0.5 - 4.5, 9.0), Color("#7B95B0"))
		draw_rect(Rect2(c.x + 1.5, frame.position.y + 2.0, ts * 0.5 - 4.5, 9.0), Color("#7B95B0"))
		draw_rect(Rect2(c.x - 1.5, frame.position.y + 1.0, 3.0, 11.0), led)
	else:
		draw_rect(Rect2(frame.position.x + 2.0, frame.position.y + 3.0, 9.0, ts * 0.5 - 4.5), Color("#7B95B0"))
		draw_rect(Rect2(frame.position.x + 2.0, c.y + 1.5, 9.0, ts * 0.5 - 4.5), Color("#7B95B0"))
		draw_rect(Rect2(frame.position.x + 1.0, c.y - 1.5, 11.0, 3.0), led)

	if locked:
		draw_rect(r.grow(-2.0), Color("#E63956"), false, 1.8)


func _draw_int_tex(key: String, r: Rect2) -> void:
	var tex: Texture2D = _int_tex.get(key)
	if tex != null:
		draw_texture_rect(tex, r, false)
	else:
		draw_rect(r, Color("#6D849E"))


func _is_near_tile_type(gp: Vector2i, tile_type: String, rad: int) -> bool:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if grid.get_tile(gp + Vector2i(dx, dy)) == tile_type:
				return true
	return false


func _pick_interior_tile_key(gp: Vector2i, tt: String) -> String:
	match tt:
		"WALL", "SECRET_WALL":
			var south_walk := grid.is_walkable_tile_type(grid.get_tile(gp + Vector2i(0, 1)))
			return "wall_z34_outer" if south_walk else "wall_outer"
		"FLOOR":
			if _is_near_tile_type(gp, "COCKPIT_HELM", 2):
				return "floor_cockpit"
			# Calm uniform titanium deck with subtle occasional flush maintenance plate (NO checkerboard!)
			return "floor_alt" if (gp.x % 4 == 0 and gp.y % 3 == 0) else "floor_standard"
		"CORRIDOR":
			return "corridor"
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


func _draw_roof_hull() -> void:
	## Sculpted Blender 5.3 Exterior Hull + 3D Normal Map (`CanvasTexture`) driven by our live
	## livery + Cyan Holo-Scanline Roof-Sweep shader! Falls back automatically to modular tiles
	## for custom/modded ships without a sculpted hull PNG.
	var ts := float(grid.tile_size)
	var half := grid.get_grid_pixel_center()

	if _sculpted_hull_tex != null:
		roof_layer.draw_texture_rect(_sculpted_hull_tex, _get_sculpted_hull_rect(), false)
	else:
		# Modular fallback for user-modded ships without custom hull PNGs
		for y in range(grid.height):
			for x in range(grid.width):
				var gp := Vector2i(x, y)
				if grid.get_tile(gp) == "VOID":
					continue
				var r := Rect2(Vector2(x * ts, y * ts) - half, Vector2(ts, ts))
				var tex: Texture2D = _hull_tex.get("flat")
				if tex != null:
					roof_layer.draw_texture_rect(tex, r, false)
				else:
					roof_layer.draw_rect(r, Color("#DCE6F0"))

	# External Hardpoint Attachments remain clearly visible mounted on the outer hull when zoomed out!
	for mgp in grid.installed_modules.keys():
		var mid := str(grid.installed_modules[mgp])
		if mid.begins_with("ext_"):
			var mtex: Texture2D = _mod_tex.get(mid)
			if mtex != null:
				var er := Rect2(grid.tile_to_local_center(mgp) - Vector2(21.0, 19.0), Vector2(42.0, 38.0))
				roof_layer.draw_texture_rect(mtex, er, false)

	# Persistent Visible Exterior Hull Damage Scars (Bump-Mapped Scorch Craters & Plasma Burns in Space!)
	for dmg in grid.damage_map.values():
		var dgp: Vector2i = dmg["grid_pos"]
		var dc := grid.tile_to_local_center(dgp)
		var dtype := str(dmg.get("damage_type", "scorch_mark"))
		var sev := float(dmg.get("severity", 0.5))
		var dsz := 38.0 + sev * 26.0
		var dr := Rect2(dc - Vector2(dsz, dsz) * 0.5, Vector2(dsz, dsz))
		var tex_k := "hull_breach_crack" if dtype in ["bullet_holes", "dock_scrape"] else ("plasma_burn" if dtype == "console_spark" else "scorch_crater")
		var dt: Texture2D = _dmg_tex.get(tex_k)
		if dt != null:
			roof_layer.draw_texture_rect(dt, dr, false, Color(1, 1, 1, 0.92))
		if int(_spark_anim * 6.0 + float(dgp.x)) % 4 == 0:
			roof_layer.draw_circle(dc, 3.5, Color("#FFE066"))
