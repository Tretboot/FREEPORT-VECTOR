class_name DriftCargoPod
extends Node2D
## Zero-Docking-Jettison Drift-Container (M3).
##
## Im Flug abgeworfene Außen-Pods behalten ihren Impuls bei und driften ballistisch
## weiter (kein Space-Drag — GDD: "Container driften physisch mit eigenem Impuls").
## Sie werfen einen Scan-Schatten auf Patrouillen-Sichtlinien (Dead Drops hinter
## Wracks, Kurier-Übergaben im Vorbeiflug) & dienen als Köder für Verfolger.
## Bei langsamer Annäherung (< 95 px, <= 30 m/s) werden sie magnetisch geborgen
## und landen wieder an einem freien Mag-Clamp oder im Frachtraum.

const POD_RADIUS := 26.0
const POD_TEX := "res://assets/sprites/sector/cargo_pod_drift.png"
const MAX_AGE_S := 600.0
const DESPAWN_RADIUS := 5600.0

var pod_uid: String = ""
var item_id: String = ""
var item_name: String = ""
var mass_kg: float = 25.0
var illegal: bool = false
var investigated: bool = false
var retrieved: bool = false

var velocity: Vector2 = Vector2.ZERO
var spin: float = 0.0

var _tex: Texture2D = null
var _age: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _retrieval_t: float = -1.0
var _retrieval_target: Vector2 = Vector2.ZERO


func launch(world_pos: Vector2, impulse: Vector2, pod_spin: float, p_item_id: String, p_item_name: String, p_mass_kg: float, p_illegal: bool) -> void:
	global_position = world_pos
	_origin = world_pos
	velocity = impulse
	spin = pod_spin
	item_id = p_item_id
	item_name = p_item_name
	mass_kg = p_mass_kg
	illegal = p_illegal
	pod_uid = "pod_%d_%d" % [int(Time.get_unix_time_from_system() * 1000.0), randi() % 10000]
	_tex = PortraitRenderer.load_tex(POD_TEX)


func _process(delta: float) -> void:
	if retrieved:
		if _retrieval_t >= 0.0:
			_retrieval_t += delta / 0.45
			var t := clampf(_retrieval_t, 0.0, 1.0)
			global_position = global_position.lerp(_retrieval_target, clampf(delta * 9.0, 0.0, 1.0))
			scale = Vector2.ONE * (1.0 - t * 0.85)
			rotation += spin * delta * (1.0 + t * 6.0)
		return
	_age += delta
	# Ballistische Drift: Impuls bleibt erhalten (kein Drag im leeren Raum!).
	global_position += velocity * delta
	rotation += spin * delta
	if _age > MAX_AGE_S or global_position.distance_to(_origin) > DESPAWN_RADIUS:
		queue_free()


func _draw() -> void:
	if _tex != null:
		draw_texture_rect(_tex, Rect2(-24, -24, 48, 48), false)
	else:
		draw_rect(Rect2(-18, -14, 36, 28), Color("#3A4E68"), true)
		draw_rect(Rect2(-18, -14, 36, 28), Color("#22E3FF"), false, 1.5)
	# Heiße (illegale) Ware puls dezent rot umranden — visaler Köder-Hinweis.
	if illegal and not investigated:
		var pulse := 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 26, Color(0.9, 0.22, 0.34, pulse), 1.6)
	if retrieved:
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 26, Color(0.13, 0.89, 1.0, 0.8), 2.0)


func begin_retrieval(target_pos: Vector2) -> void:
	retrieved = true
	_retrieval_t = 0.0
	_retrieval_target = target_pos
	velocity = Vector2.ZERO
	spin *= 0.2


func retrieval_finished() -> bool:
	return _retrieval_t >= 1.0


## Geometrie-Helfer: Abstand Punkt->Segment (für Scan-Schatten-Sichtlinien).
static func segment_point_distance(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)