extends Control
## Intro-Sequenz (v0.0.1.2):
##   1. "TRETBOOT PRÄSENTIERT" (Fade in/out)
##   2. "FREEPORT VECTOR" (Retro-Fly-in-Zoom, 80s-Style)
##   3. Musik-Credits (aus data/mod_credits.json — aus den MOD-Headern extrahiert)
##   4. Übergang zum Charakter-Generator
## Skip: beliebige Taste / Mausklick / Gamepad-Button / Touch.

const CHAR_GEN := "res://scenes/ui/char_gen.tscn"
const CREDITS_JSON := "res://data/mod_credits.json"
const FONT_TRACKS := preload("res://assets/fonts/ChakraPetch-Regular.ttf")
const FONT_HEADER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")

const TEXT_TRETBOOT = "TRETBOOT PRÄSENTIERT"
const TEXT_TITLE = "FREEPORT VECTOR"
const FADE_DURATION = 1.5
const FLY_IN_DURATION = 2.0
const CREDITS_FADE = 0.6
const CREDITS_HOLD = 9.0

const COLOR_TRACK := Color(0.62, 0.72, 0.78)
const COLOR_DIM := Color(0.45, 0.56, 0.64)
const COLOR_ACCENT := Color(0.906, 0.702, 0.29)
const COLOR_CYAN := Color(0.68, 0.82, 0.88)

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
	credits.modulate.a = 0.0
	_build_credits()

	# Startmusik (Oldfield-style C64-Opener, MENU-Stimmung)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_menu_music"):
		am.call("play_menu_music")
	_play_intro_sequence()


func _input(event: InputEvent) -> void:
	# Skip: beliebige Eingabe springt direkt zum Charakter-Generator (v0.0.1.2)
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


func _load_credits_tracks() -> Array:
	if not FileAccess.file_exists(CREDITS_JSON):
		return []
	var txt := FileAccess.get_file_as_string(CREDITS_JSON)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return []
	var t: Variant = parsed.get("tracks", [])
	return t if t is Array else []


func _build_credits() -> void:
	# 2-spaltiges Credit-Grid (v0.0.1.2): Header, Tracks, Danksagungen
	for child in credits.get_children():
		child.queue_free()
	var header := _make_label("MUSIK · FREEPORT FM", FONT_HEADER, 22, COLOR_CYAN)
	credits.add_child(header)

	var col_l := VBoxContainer.new()
	var col_r := VBoxContainer.new()
	for c in [col_l, col_r]:
		c.add_theme_constant_override("separation", 3)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 70)
	hrow.add_child(col_l)
	hrow.add_child(col_r)
	credits.add_child(hrow)

	var tracks := _load_credits_tracks()
	var half := int(ceil(float(tracks.size()) / 2.0))
	for i in tracks.size():
		var row: Dictionary = tracks[i]
		var artist := String(row.get("artist", "")).strip_edges()
		var title := String(row.get("title", "")).strip_edges()
		var text := (artist + "  —  " + title) if artist != "" else title
		var target: Control = col_l if i < half else col_r
		target.add_child(_make_label(text, FONT_TRACKS, 15, COLOR_TRACK))

	var f1 := _make_label(
		"Dank an die Amiga-Demoszene — wir stehen auf den Schultern von Riesen.", FONT_TRACKS, 15, COLOR_DIM)
	var f2 := _make_label(
		"Erstellt mit der Godot Engine 4.7 (MIT License) — godotengine.org", FONT_TRACKS, 15, COLOR_DIM)
	var f3 := _make_label("© 2026 TRETBOOT", FONT_HEADER, 20, COLOR_ACCENT)
	for f in [f1, f2, f3]:
		credits.add_child(f)


func _make_label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _play_intro_sequence() -> void:
	# v0.0.1.2: Erst auf den ersten Layout-Pass warten, dann Pivot mittig setzen —
	# sonst wächst der Title-Fly-in-Zoom aus der linken oberen Ecke statt aus der Mitte.
	await get_tree().process_frame
	label_title.pivot_offset = label_title.size * 0.5

	# 1. Fade in/out Tretboot
	var t1 := create_tween()
	t1.tween_property(label_tretboot, "modulate:a", 1.0, FADE_DURATION)
	t1.tween_interval(1.0)
	t1.tween_property(label_tretboot, "modulate:a", 0.0, FADE_DURATION)
	await t1.finished
	if _skipped:
		return

	# 2. Fly-in Title (Retro 80s Style)
	var t2 := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t2.parallel().tween_property(label_title, "modulate:a", 1.0, 0.1)
	t2.tween_property(label_title, "scale", Vector2(1.0, 1.0), FLY_IN_DURATION)
	t2.tween_interval(2.0)
	t2.tween_property(label_title, "modulate:a", 0.0, FADE_DURATION)
	await t2.finished
	if _skipped:
		return

	# 3. Musik-Credits
	var t3 := create_tween()
	t3.tween_property(credits, "modulate:a", 1.0, CREDITS_FADE)
	t3.tween_interval(CREDITS_HOLD)
	t3.tween_property(credits, "modulate:a", 0.0, 1.0)
	await t3.finished
	if _skipped:
		return

	# 4. Übergang zum CharGen
	_go_to_char_gen()
