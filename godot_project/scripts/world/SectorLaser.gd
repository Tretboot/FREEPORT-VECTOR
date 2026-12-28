class_name SectorLaser
extends Node2D
## M3.5 Fraktionsfarbiger Laser-Bolzen (rein visuell — Trefferlogik lebt in PatrolCombat).
##
## Additiver Beam (light_mode ADD) + angebundener PointLight2D: wenn der Bolzen
## knapp am Schiff vorbei zieht, illuminiert sein Licht die tangent-normal-mapped
## Hülle von allen Seiten — der Kern des "Grazing-Glow"-Looks. Kurzer Ghost-Trail,
## Kopf-Glow & Lebensdauer-Fade.

const BEAM_LENGTH := 120.0
const TRAIL_GHOSTS := 5
const LIGHT_RANGE_MIN := -60.0
const LIGHT_RANGE_MAX := 40.0

var velocity: Vector2 = Vector2.ZERO
var beam_color: Color = Color("#E63956")
var life: float = 2.4
var near_missed: bool = false

var _life_t: float = 0.0
var _history: Array[Vector2] = []
var _light: PointLight2D = null


func launch(start_pos: Vector2, vel: Vector2, color: Color, p_life: float = 2.4) -> void:
	global_position = start_pos
	velocity = vel
	beam_color = color
	life = p_life


func _ready() -> void:
	z_index = 45
	_light = PointLight2D.new()
	_light.name = "BeamLight"
	_light.texture = ShipEntity._build_radial_light_texture(128)
	_light.color = beam_color
	_light.energy = 1.45
	_light.texture_scale = 2.8
	_light.range_z_min = LIGHT_RANGE_MIN
	_light.range_z_max = LIGHT_RANGE_MAX
	add_child(_light)


func _process(delta: float) -> void:
	_life_t += delta
	if _life_t > life:
		queue_free()
		return
	global_position += velocity * delta
	_history.insert(0, global_position)
	if _history.size() > TRAIL_GHOSTS:
		_history.remove_at(_history.size() - 1)
	if _light != null:
		# Leichtes Flackern + Ausklingen zum Lebensende.
		var fade := clampf(1.0 - _life_t / life, 0.0, 1.0)
		_light.energy = (0.9 + 0.55 * fade) * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.05))
	queue_redraw()


func _draw() -> void:
	var dir := velocity.normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var tail := -dir * BEAM_LENGTH
	var fade := clampf(1.0 - _life_t / life, 0.0, 1.0)
	# Ghost-Trail (aehnliche Positionen, additiv).
	for i in range(_history.size()):
		var local_old := to_local(_history[i])
		var a := fade * 0.14 * (1.0 - float(i) / float(TRAIL_GHOSTS))
		draw_line(local_old, local_old + tail * 0.45, Color(beam_color.r, beam_color.g, beam_color.b, a), 4.0)
	# Haupt-Strahl: weiche Breite + Mitte + weiße Kernlinie.
	draw_line(Vector2.ZERO, tail, Color(beam_color.r, beam_color.g, beam_color.b, 0.30 * fade), 7.0)
	draw_line(Vector2.ZERO, tail * 0.82, Color(beam_color.r, beam_color.g, beam_color.b, 0.78 * fade), 3.2)
	draw_line(Vector2.ZERO, tail * 0.55, Color(1.0, 1.0, 1.0, 0.92 * fade), 1.4)
	# Kopf-Glow.
	draw_circle(Vector2.ZERO, 3.6, Color(1.0, 1.0, 1.0, 0.95 * fade))
	draw_circle(Vector2.ZERO, 6.5, Color(beam_color.r, beam_color.g, beam_color.b, 0.4 * fade))