extends Control
## End-Credits-Szene (FREEPORT VECTOR):
## Zeigt nach Durchspielen / Sektor-Meilenstein (oder optional im F1-Menü)
## das feierliche Captain-Fazit sowie alle 37 FREEPORT-FM-Soundtrack-Credits
## aus `data/mod_credits.json`, die Amiga-Demoszene-Danksagung & Godot-MIT-Credit —
## ohne den Soundtrack bereits beim Spielstart zu verraten!

const CREDITS_JSON := "res://data/mod_credits.json"
const DECK_SCENE := "res://scenes/world/deck_and_flight.tscn"
const CHAR_GEN_SCENE := "res://scenes/ui/char_gen.tscn"

var _stars: Array = []
var _scroll_box: VBoxContainer
var _scroll_y: float = 0.0
var _auto_scroll: bool = true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiThemeFactory.build_global_theme()

	var rng := RandomNumberGenerator.new()
	rng.seed = 909199
	for _i in range(180):
		_stars.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(0.8, 2.2),
			"s": rng.randf_range(0.008, 0.025),
			"col": [Color("#CFE6FF"), Color("#22E3FF"), Color("#F2B134"), Color("#8EA8C9")][rng.randi_range(0, 3)],
		})

	_build_ui()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_menu_music"):
		am.call("play_menu_music")


func _build_ui() -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.offset_bottom = -74
	add_child(clip)

	_scroll_box = VBoxContainer.new()
	_scroll_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_scroll_box.offset_left = 120
	_scroll_box.offset_right = -120
	_scroll_box.add_theme_constant_override("separation", 14)
	clip.add_child(_scroll_box)

	var title := Label.new()
	title.text = "◈  FREEPORT VECTOR  —  END CREDITS  ◈"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeFactory.style_header_label(title, 32, "#22E3FF")
	_scroll_box.add_child(title)

	var sub := Label.new()
	sub.text = "SEKTOR KESTREL-RAND  //  EIN SPIEL VON TRETBOOT"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeFactory.style_mono_label(sub, 14, "#F2B134")
	_scroll_box.add_child(sub)

	# Captain & Career Summary Card
	var sum_panel := PanelContainer.new()
	sum_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1629", "#22E3FF", 1, 6, 0.90, "#22E3FF"))
	var sum_lbl := Label.new()
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cap_name := str(GameState.captain.get("name", "Captain"))
	var sh_def := DataRegistry.get_by_id("ships", GameState.active_ship_id)
	var sh_name := str(sh_def.get("name", GameState.active_ship_id))
	sum_lbl.text = "CAPTAIN %s  ·  FLAGGSCHIFF: %s  ·  VERMÖGEN: %d Cr  ·  GERETTETE CREW: %d" % [
		cap_name.to_upper(), sh_name.to_upper(), GameState.credits, GameState.rescued_crew_count
	]
	UiThemeFactory.style_mono_label(sum_lbl, 13, "#EAF2FA")
	sum_panel.add_child(sum_lbl)
	_scroll_box.add_child(sum_panel)

	var music_hdr := Label.new()
	music_hdr.text = "SOUNDTRACK · FREEPORT FM (37 PROTRACKER-MODULE)"
	music_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeFactory.style_header_label(music_hdr, 20, "#22E3FF")
	_scroll_box.add_child(music_hdr)

	var tracks := _load_credits_tracks()
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 56)
	var col_l := VBoxContainer.new()
	var col_r := VBoxContainer.new()
	for c in [col_l, col_r]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 4)
	hrow.add_child(col_l)
	hrow.add_child(col_r)
	_scroll_box.add_child(hrow)

	var half := int(ceil(float(tracks.size()) / 2.0))
	for i in tracks.size():
		var row: Dictionary = tracks[i]
		var artist := str(row.get("artist", "")).strip_edges()
		var t_title := str(row.get("title", "")).strip_edges()
		var line := ("%s  —  %s" % [artist, t_title]) if not artist.is_empty() else t_title
		var l := Label.new()
		l.text = line
		UiThemeFactory.style_mono_label(l, 14, "#B8D2EC")
		(col_l if i < half else col_r).add_child(l)

	for foot in [
		{"t": "Dank an die Amiga-Demoszene — wir stehen auf den Schultern von Riesen.", "col": "#8EB0D1", "sz": 15},
		{"t": "Erstellt mit der Godot Engine 4.7 (MIT License) & Blender 5.3 — godotengine.org", "col": "#8EB0D1", "sz": 14},
		{"t": "© 2026 TRETBOOT · DANKE FÜRS FLIEGEN IM KESTREL-RAND!", "col": "#F2B134", "sz": 20},
	]:
		var fl := Label.new()
		fl.text = str(foot["t"])
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiThemeFactory.style_header_label(fl, int(foot["sz"]), str(foot["col"]))
		_scroll_box.add_child(fl)

	# Bottom action bar
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -66
	bar.offset_left = 18
	bar.offset_right = -18
	bar.offset_bottom = -12
	bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#22E3FF", 1, 5, 0.94))
	add_child(bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	bar.add_child(bh)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE SCROLL [LEERTASTE]"
	UiThemeFactory.style_button(pause_btn, false, "#F2B134")
	pause_btn.pressed.connect(func(): _auto_scroll = not _auto_scroll)
	bh.add_child(pause_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(sp)

	var back_btn := Button.new()
	back_btn.text = "WEITERFLIEGEN (SEKTOR)"
	UiThemeFactory.style_cta_button(back_btn)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file(DECK_SCENE))
	bh.add_child(back_btn)

	var new_btn := Button.new()
	new_btn.text = "NEUE KARRIERE (CHAR-GEN)"
	UiThemeFactory.style_button(new_btn, false, "#22E3FF")
	new_btn.pressed.connect(func(): get_tree().change_scene_to_file(CHAR_GEN_SCENE))
	bh.add_child(new_btn)

	_scroll_y = 32.0
	_scroll_box.position.y = _scroll_y


func _load_credits_tracks() -> Array:
	if not FileAccess.file_exists(CREDITS_JSON):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CREDITS_JSON))
	if not (parsed is Dictionary):
		return []
	var t: Variant = parsed.get("tracks", [])
	return t if t is Array else []


func _process(delta: float) -> void:
	for st in _stars:
		st["y"] = fmod(float(st["y"]) - float(st["s"]) * delta + 1.0, 1.0)
	if _auto_scroll and _scroll_box != null:
		var max_scroll := maxf(0.0, _scroll_box.size.y - (size.y - 120.0))
		if max_scroll > 4.0:
			_scroll_y -= 26.0 * delta
			if _scroll_y < -max_scroll - 40.0:
				_scroll_y = 36.0
			_scroll_box.position.y = _scroll_y
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#060D1A"))
	for st in _stars:
		var p := Vector2(float(st["x"]) * size.x, float(st["y"]) * size.y)
		draw_circle(p, float(st["r"]), st["col"])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file(DECK_SCENE)
		elif event.keycode == KEY_SPACE:
			_auto_scroll = not _auto_scroll
