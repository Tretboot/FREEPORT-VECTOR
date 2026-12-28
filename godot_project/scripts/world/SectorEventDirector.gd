class_name SectorEventDirector
extends Node
## Dynamic Sector Random Events & Glowing Ion-Nebula Fields!
##
## Manages:
##   1. Luminous Multi-Layer Nebula Zones per Star System (dynamic glow + drifting ion spores
##      + stealth sensor masking + smooth `nebula_depth` 0..1 fed to AudioManager's underwater LFO!).
##   2. Live Sector Random Events:
##      - Active CPC Customs Inspection on an NPC Freighter (two ships docked together — prime
##        opportunity to clamp your exterior/stealth docking port onto the stern & steal loot!)
##      - Drifting Smuggler Cache hidden inside a Nebula
##      - Ion Storm Surge (visual lightning pulses + temporary sensor cloak)
##      - Rogue Telemetry Probe / Wandering Black-Market Courier

signal event_announced(title: String, detail: String, accent_hex: String, world_pos: Vector2)
signal ion_surge_triggered(strength: float)

const NEBULA_SHADER_PATH := "res://assets/shaders/nebula_cloud.gdshader"

var nebulae: Array[Dictionary] = []
var active_event: Dictionary = {}
var current_nebula_depth: float = 0.0
var current_nebula_name: String = ""
var ion_flash_alpha: float = 0.0
var _nebula_visuals_root: Node2D = null
var _nebula_shader: Shader = null

var _event_timer: float = 28.0
var _ion_pulse_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup_for_system(system_id: String) -> void:
	_rng.randomize()
	nebulae.clear()
	active_event = {}
	_event_timer = 32.0
	ion_flash_alpha = 0.0

	match system_id:
		"valkyr_guertel":
			nebulae = [
				_make_nebula("BERNSTEIN-ERZNEBEL", Vector2(-1850, -1400), 1450.0, "#F2B134"),
				_make_nebula("SCHMELZ-IONENWOLKE", Vector2(2100, -450), 1250.0, "#22E3FF"),
			]
		"nyx_nebel":
			nebulae = [
				_make_nebula("NYX-PLASMA-SCHLEIER", Vector2(-1200, 950), 1850.0, "#FF3E8A"),
				_make_nebula("VIOLETT-SCHATTENFELD", Vector2(1850, -900), 1650.0, "#A855F7"),
				_make_nebula("GEISTER-IONENFELD", Vector2(-2400, -1200), 1350.0, "#22E3FF"),
			]
		"solis_zentrum":
			nebulae = [
				_make_nebula("SOLIS-KORONA-SCHLEIER", Vector2(1800, 1250), 1380.0, "#3CE89E"),
				_make_nebula("AEGIS-STAUBBAND", Vector2(-2200, -950), 1280.0, "#22E3FF"),
			]
		"secret_battlefield":
			nebulae = [
				_make_nebula("SCHLACHTFELD-ASCHEWOLKE", Vector2(-1200, 400), 1750.0, "#FF6854"),
				_make_nebula("TRÜMMER-IONENNEBEL", Vector2(1650, -750), 1520.0, "#F2B134"),
			]
		"secret_smuggler_haven":
			nebulae = [
				_make_nebula("SCHATTEN-SCHLEIER", Vector2(-900, 800), 1950.0, "#FF3E8A"),
				_make_nebula("SCHWARZMARKT-NEBEL", Vector2(1800, 300), 1650.0, "#A855F7"),
			]
		"secret_research_rift":
			nebulae = [
				_make_nebula("PULSAR-RISS-NEBEL", Vector2(-1100, -600), 1850.0, "#22E3FF"),
				_make_nebula("QUANTEN-KORONA", Vector2(1700, 900), 1600.0, "#3CE89E"),
			]
		_:
			# Kestrel-Rand & procedural frontier systems
			var sys_d := GameState.get_system_by_id(system_id)
			var acc := str(sys_d.get("accent_color", "#22E3FF"))
			nebulae = [
				_make_nebula("KESTREL-IONENSCHLEIER" if system_id == "kestrel_rand" else "SEKTOR-IONENSCHLEIER", Vector2(-1350, -1050), 1420.0, acc),
				_make_nebula("DRIFT-PLASMANEBEL" if system_id == "kestrel_rand" else "PLASMA-SCHLEIER", Vector2(-1950, 1450), 1560.0, "#FF3E8A"),
				_make_nebula("GOLDSTAUB-ANOMALIE" if system_id == "kestrel_rand" else "STAUB-NEBEL", Vector2(2350, 420), 1320.0, "#F2B134"),
			]
	_rebuild_nebula_shader_nodes()


func attach_nebula_visuals(parent_world: Node2D) -> void:
	if _nebula_visuals_root != null and is_instance_valid(_nebula_visuals_root):
		_nebula_visuals_root.queue_free()
	_nebula_visuals_root = Node2D.new()
	_nebula_visuals_root.name = "VolumetricNebulaShaders"
	_nebula_visuals_root.z_index = -46
	parent_world.add_child(_nebula_visuals_root)
	if _nebula_shader == null and ResourceLoader.exists(NEBULA_SHADER_PATH):
		_nebula_shader = load(NEBULA_SHADER_PATH)
	_rebuild_nebula_shader_nodes()


func _rebuild_nebula_shader_nodes() -> void:
	if _nebula_visuals_root == null or not is_instance_valid(_nebula_visuals_root):
		return
	for ch in _nebula_visuals_root.get_children():
		ch.queue_free()
	if _nebula_shader == null:
		return
	for i in range(nebulae.size()):
		var neb: Dictionary = nebulae[i]
		var npos: Vector2 = neb["pos"]
		var nr: float = float(neb["radius"])
		var col := Color(str(neb["color"]))
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.position = npos - Vector2(nr * 1.18, nr * 1.18)
		rect.size = Vector2(nr * 2.36, nr * 2.36)
		var mat := ShaderMaterial.new()
		mat.shader = _nebula_shader
		mat.set_shader_parameter("nebula_color", col)
		mat.set_shader_parameter("core_color", col.lightened(0.45))
		mat.set_shader_parameter("seed_offset", float(i) * 3.7 + float(str(neb["name"]).hash() % 97) * 0.1)
		mat.set_shader_parameter("density", 0.92)
		mat.set_shader_parameter("flow_speed", 0.042)
		rect.material = mat
		_nebula_visuals_root.add_child(rect)


func _make_nebula(title: String, pos: Vector2, radius: float, color_hex: String) -> Dictionary:
	var wisps: Array = []
	var spores: Array = []
	for i in range(6):
		var a := float(i) * (TAU / 6.0) + _rng.randf_range(-0.3, 0.3)
		var d := radius * _rng.randf_range(0.14, 0.44)
		wisps.append({
			"off": Vector2(cos(a) * d, sin(a) * d),
			"r": radius * _rng.randf_range(0.45, 0.72),
			"a_mul": _rng.randf_range(0.55, 1.0),
		})
	for _j in range(28):
		var a2 := _rng.randf_range(0.0, TAU)
		var d2 := radius * sqrt(_rng.randf_range(0.02, 0.92))
		spores.append({
			"off": Vector2(cos(a2) * d2, sin(a2) * d2),
			"r": _rng.randf_range(2.2, 6.0),
			"ph": _rng.randf_range(0.0, TAU),
		})
	return {
		"name": title,
		"pos": pos,
		"radius": radius,
		"color": color_hex,
		"wisps": wisps,
		"spores": spores,
	}


func step(delta: float, ship_pos: Vector2, is_docked: bool) -> void:
	# 1. Compute smooth nebula submersion depth (0.0 open space -> 1.0 deep inside nebula!)
	var best_depth := 0.0
	var best_name := ""
	for neb in nebulae:
		var d := ship_pos.distance_to(neb["pos"])
		var r := float(neb["radius"])
		if d < r:
			var depth := clampf(1.0 - (d / r) * 0.85, 0.0, 1.0)
			if depth > best_depth:
				best_depth = depth
				best_name = str(neb["name"])
	current_nebula_depth = lerpf(current_nebula_depth, best_depth, clampf(delta * 2.8, 0.0, 1.0))
	current_nebula_name = best_name if current_nebula_depth > 0.12 else ""

	# Periodic subtle ion flash when deep inside a nebula
	if current_nebula_depth > 0.35:
		_ion_pulse_timer -= delta
		if _ion_pulse_timer <= 0.0:
			_ion_pulse_timer = _rng.randf_range(5.5, 11.0)
			ion_flash_alpha = 0.24 * current_nebula_depth
			ion_surge_triggered.emit(current_nebula_depth)
	if ion_flash_alpha > 0.0:
		ion_flash_alpha = maxf(0.0, ion_flash_alpha - delta * 0.65)

	# 2. Periodic Dynamic Random Events during Free Flight!
	if is_docked:
		return
	_event_timer -= delta
	if _event_timer <= 0.0:
		_event_timer = _rng.randf_range(42.0, 68.0)
		_roll_random_event(ship_pos)


func _roll_random_event(ship_pos: Vector2) -> void:
	var roll := _rng.randi_range(0, 3)
	var neb := nebulae[_rng.randi_range(0, nebulae.size() - 1)] if not nebulae.is_empty() else {"pos": ship_pos + Vector2(1200, -600), "name": "SEKTOR-NEBEL"}
	match roll:
		0:
			var p: Vector2 = neb["pos"] + Vector2(_rng.randf_range(-350, 350), _rng.randf_range(-350, 350))
			active_event = {
				"id": "smuggler_cache",
				"title": "NEBEL-FUND: TREIBENDER SCHMUGGEL-CACHE",
				"detail": "Sensoren orten eine abgeworfene Schmuggel-Kapsel im %s! Fliege hinein & drücke [F] zum Bergen (+650 Cr)." % str(neb["name"]),
				"pos": p,
				"color": "#FF3E8A",
				"reward_credits": 650,
				"claimed": false,
			}
		1:
			var p2 := ship_pos + Vector2(_rng.randf_range(-1100, 1100), _rng.randf_range(-900, 900)).normalized() * 1450.0
			active_event = {
				"id": "rogue_probe",
				"title": "ZUFALLS-EVENT: AUSREISSER-DATENSONDE",
				"detail": "Eine verschlüsselte Gilde-Telemetriesonde sendet im Sektor! Nähere dich (< 580 m) & drücke [F] zum Auslesen (+480 Cr).",
				"pos": p2,
				"color": "#22E3FF",
				"reward_credits": 480,
				"claimed": false,
			}
		2:
			ion_flash_alpha = 0.42
			ion_surge_triggered.emit(1.0)
			active_event = {
				"id": "ion_storm",
				"title": "ANOMALIE: IONEN-STURM IM SEKTOR!",
				"detail": "Plötzliche Plasma-Entladung in den Nebel-Wolken — Patrouillen-Sensoren kurzzeitig gestört! Perfekte Tarnung für Schmuggel-Flüge.",
				"pos": neb["pos"],
				"color": "#F2B134",
				"reward_credits": 0,
				"claimed": true,
			}
		_:
			var p3 := ship_pos + Vector2(_rng.randf_range(-1000, 1000), _rng.randf_range(-800, 800)).normalized() * 1550.0
			active_event = {
				"id": "merchant_bonus",
				"title": "FUNKSPRUCH: KONVOI-BERGUNGSLIZENZ",
				"detail": "Ein vorbeiziehender Frachter wirft eine Rettungsboje mit Bonus-Koordinaten ab! Fliege hin & drücke [F] (+520 Cr).",
				"pos": p3,
				"color": "#3CE89E",
				"reward_credits": 520,
				"claimed": false,
			}
	event_announced.emit(str(active_event["title"]), str(active_event["detail"]), str(active_event["color"]), active_event["pos"])


func draw_nebulae_and_events(canvas: Node2D, anim_t: float, font: Font, lbl_sz: int) -> void:
	# 1. Volumetric Nebula Overlay Accents: Subtle tactical contour + drifting glowing spores!
	# (The main wispy domain-warped nebula clouds are rendered by `nebula_cloud.gdshader` quads!)
	for neb in nebulae:
		var npos: Vector2 = neb["pos"]
		var nr: float = float(neb["radius"])
		var col := Color(str(neb["color"]))
		# Subtle tactical radar perimeter ring (no flat opaque circle!)
		canvas.draw_arc(npos, nr * 0.96, 0.0, TAU, 72, Color(col.r, col.g, col.b, 0.18), 1.6)
		# Drifting luminous ion spores inside nebula
		for sp in neb["spores"]:
			var ph: float = float(sp["ph"])
			var drift := Vector2(sin(anim_t * 0.6 + ph) * 28.0, cos(anim_t * 0.5 + ph * 1.3) * 24.0)
			var spp: Vector2 = npos + (sp["off"] as Vector2) + drift
			var glow := 0.45 + 0.55 * sin(anim_t * 2.4 + ph)
			var r_sp: float = float(sp["r"])
			canvas.draw_circle(spp, r_sp * 2.4, Color(col.r, col.g, col.b, 0.22 * glow))
			canvas.draw_circle(spp, r_sp, Color(0.95, 0.99, 1.0, 0.45 + 0.50 * glow))
		canvas.draw_string(font, npos + Vector2(-nr * 0.35, -nr * 0.82), "☁ %s [STEALTH-NEBEL]" % str(neb["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color(col.r, col.g, col.b, 0.82))

	# 2. Active Unclaimed Random Event Beacon!
	if not active_event.is_empty() and not bool(active_event.get("claimed", true)):
		var epos: Vector2 = active_event["pos"]
		var ecol := Color(str(active_event.get("color", "#22E3FF")))
		var p := 0.5 + 0.5 * sin(anim_t * 5.0)
		canvas.draw_arc(epos, 54.0 + p * 42.0, 0.0, TAU, 32, Color(ecol.r, ecol.g, ecol.b, 0.85), 3.0)
		canvas.draw_circle(epos, 16.0, ecol)
		canvas.draw_circle(epos, 7.0, Color("#FFFFFF"))
		canvas.draw_string(font, epos + Vector2(64, -12), "✦ %s [F]" % str(active_event.get("title", "EVENT")), HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, ecol)
