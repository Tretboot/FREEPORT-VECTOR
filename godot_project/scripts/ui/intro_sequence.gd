extends Control
## Intro-Sequenz (v0.0.2 Overhaul):
##   1. "TRETBOOT PRÄSENTIERT" (Fade in/out)
##   2. "FREEPORT VECTOR" (Retro-Fly-in-Zoom, mittiger Pivot + stimmungsvoller Untertitel)
##   3. Direkt zum Charakter-Generator — OHNE am Start schon den Soundtrack / alle Tracks
##      zu spoilern! Die kompletten 37-Track-Credits laufen als End-Credits nach dem Spiel
##      (`res://scenes/ui/end_credits.tscn`).
## Skip: beliebige Taste / Mausklick / Gamepad-Button / Touch.

const CHAR_GEN := "res://scenes/ui/char_gen.tscn"
const TEXT_TRETBOOT := "TRETBOOT PRÄSENTIERT"
const TEXT_TITLE := "FREEPORT VECTOR"
const FADE_DURATION := 1.4
const FLY_IN_DURATION := 1.8

@onready var label_tretboot: Label = $VBox/LabelTretboot
@onready var label_title: Label = $VBox/LabelTitle
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var credits: Control = $CreditsPanel

var _skipped := false


func _ready() -> void:
	label_tretboot.text = TEXT_TRETBOOT
	label_title.text = TEXT_TITLE
	label_tretboot.modulate.a = 0.0
	label_title.modulate.a = 0.0
	label_title.scale = Vector2(0.01, 0.01)
	if credits != null:
		credits.visible = false
		credits.modulate.a = 0.0

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_menu_music"):
		am.call("play_menu_music")
	_play_intro_sequence()


func _input(event: InputEvent) -> void:
	if _skipped:
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		skip = true
	elif event is InputEventMouseButton and event.pressed:
		skip = true
	elif event is InputEventJoypadButton and event.pressed:
		skip = true
	elif event is InputEventScreenTouch and event.pressed:
		skip = true
	if skip:
		_go_to_char_gen()


func _go_to_char_gen() -> void:
	if _skipped:
		return
	_skipped = true
	get_tree().change_scene_to_file(CHAR_GEN)


func _play_intro_sequence() -> void:
	await get_tree().process_frame
	label_title.pivot_offset = label_title.size * 0.5

	# 1. Fade in/out Tretboot
	var t1 := create_tween()
	t1.tween_property(label_tretboot, "modulate:a", 1.0, FADE_DURATION)
	t1.tween_interval(0.9)
	t1.tween_property(label_tretboot, "modulate:a", 0.0, FADE_DURATION)
	await t1.finished
	if _skipped:
		return

	# 2. Fly-in Title (Retro 80s Style) -> direkt ins Spiel ohne Spoiler-Credits!
	var t2 := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t2.parallel().tween_property(label_title, "modulate:a", 1.0, 0.15)
	t2.tween_property(label_title, "scale", Vector2(1.0, 1.0), FLY_IN_DURATION)
	t2.tween_interval(1.8)
	t2.tween_property(label_title, "modulate:a", 0.0, 1.1)
	await t2.finished
	if _skipped:
		return

	_go_to_char_gen()
