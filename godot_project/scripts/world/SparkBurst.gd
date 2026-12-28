class_name SparkBurst
extends Node2D
## M3.5 Einmal-Funkenregen + Blitzlicht fuer Laser-Treffer & Near-Miss-Funken.
##
## Handgezeichnete, additiv gezeichnete Funken (Zero-G-Drift mit Daempfung) —
## deterministisch, ohne Particle-API-Risiken. Das Blitzlicht (PointLight2D)
## leuchtet fuer einen Moment die normal-mapped Hülle & Umgebung aus.

var _sparks: Array[Dictionary] = []
var _color: Color = Color.WHITE
var _flash: PointLight2D = null
var _flash_energy: float = 0.0
var _rng := RandomNumberGenerator.new()


func burst(pos: Vector2, color: Color, intensity: float = 1.0, count: int = 26) -> void:
	global_position = pos
	_color = color
	_rng.randomize()
	z_index = 46
	for _i in count:
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(70.0, 330.0) * intensity
		_sparks.append({
			"p": Vector2.ZERO,
			"v": Vector2(cos(ang), sin(ang)) * spd,
			"t": 0.0,
			"max": _rng.randf_range(0.22, 0.6),
		})
	_flash = PointLight2D.new()
	_flash.texture = ShipEntity._build_radial_light_texture(128)
	_flash.color = color
	_flash.energy = 2.8 * intensity
	_flash.texture_scale = 2.4
	_flash.range_z_min = -60.0
	_flash.range_z_max = 40.0
	add_child(_flash)
	_flash_energy = 2.8 * intensity


func _process(delta: float) -> void:
	var alive := false
	for s in _sparks:
		var t: float = s["t"] + delta
		if t >= float(s["max"]):
			continue
		s["t"] = t
		var p: Vector2 = s["p"] + (s["v"] as Vector2) * delta
		var v: Vector2 = (s["v"] as Vector2) * (1.0 - 2.8 * delta)
		s["p"] = p
		s["v"] = v
		alive = true
	if _flash != null:
		_flash_energy = maxf(0.0, _flash_energy - delta * 10.0)
		_flash.energy = _flash_energy
		if _flash_energy <= 0.02:
			_flash.queue_free()
			_flash = null
	if not alive and _flash == null and _sparks.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for s in _sparks:
		var t: float = s["t"]
		var max_t: float = s["max"]
		if t >= max_t:
			continue
		var a := 1.0 - t / max_t
		var col := _color.lerp(Color.WHITE, a * 0.6)
		col.a = a
		var r := lerpf(2.8, 0.6, t / max_t)
		draw_circle(s["p"], r, col)