extends Node2D
## Minimal Godot 4.7 toolchain & 16-bit pixel-grid smoke test scene.
## Verifies:
##   1. 640x360 Nearest-Neighbor pixel viewport without mixels
##   2. Loading the master 32-color palette JSON from res://assets/palettes/
##   3. Ingame PNG screenshot export via CLI (--qa-screenshot=...) or F12 hotkey
##   4. Interactive input response (SPACE or Left Click toggles transponder test state)

const PALETTE_PATH := "res://assets/palettes/freeport_master_palette.json"
const TILE_SIZE := 16

var _colors: Dictionary = {}
var _ramps: Array = []
var _transponder_active: bool = false
var _input_events_received: int = 0
var _frame_count: int = 0

var _qa_screenshot_path: String = ""
var _qa_wait_frames: int = 8
var _qa_quit: bool = false
var _qa_captured: bool = false
var _last_saved_path: String = ""


func _ready() -> void:
	_load_palette()
	_parse_cli_args()
	queue_redraw()
	print("[QA_SMOKE] READY viewport=%s palette_colors=%d" % [
		str(get_viewport().get_visible_rect().size),
		_colors.size()
	])


func _load_palette() -> void:
	if not FileAccess.file_exists(PALETTE_PATH):
		push_warning("Master palette JSON not found: " + PALETTE_PATH)
		return
	var text := FileAccess.get_file_as_string(PALETTE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Invalid master palette JSON")
		return
	_colors = parsed.get("colors", {})
	_ramps = parsed.get("ramps", [])


func _parse_cli_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-screenshot="):
			_qa_screenshot_path = arg.substr("--qa-screenshot=".length()).strip_edges()
		elif arg.begins_with("--qa-wait-frames="):
			_qa_wait_frames = maxi(2, int(arg.substr("--qa-wait-frames=".length())))
		elif arg == "--qa-quit":
			_qa_quit = true


func _process(_delta: float) -> void:
	_frame_count += 1
	if not _qa_screenshot_path.is_empty() and not _qa_captured and _frame_count >= _qa_wait_frames:
		_qa_captured = true
		var resolved := _resolve_output_path(_qa_screenshot_path)
		var ok := _save_viewport_png(resolved)
		print("[QA_SMOKE] SCREENSHOT ok=%s path=%s" % [str(ok), resolved])
		if _qa_quit:
			get_tree().quit(0 if ok else 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_toggle_transponder("KEY_SPACE")
		elif event.keycode == KEY_F12:
			var ts := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
			var resolved := _resolve_output_path("qa/screenshots/capture_%s.png" % ts)
			var ok := _save_viewport_png(resolved)
			print("[QA_SMOKE] HOTKEY_F12 ok=%s path=%s" % [str(ok), resolved])
			queue_redraw()
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit(0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_transponder("MOUSE_LEFT")


func _toggle_transponder(source: String) -> void:
	_transponder_active = not _transponder_active
	_input_events_received += 1
	print("[QA_SMOKE] INPUT source=%s transponder=%s count=%d" % [
		source,
		"ON" if _transponder_active else "OFF",
		_input_events_received
	])
	queue_redraw()


func _resolve_output_path(raw_path: String) -> String:
	if raw_path.is_absolute_path():
		return raw_path
	# Project lives in <repo>/godot_project -> resolve relative paths against <repo>
	var project_dir := ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	var repo_dir := project_dir.get_base_dir()
	return repo_dir.path_join(raw_path)


func _save_viewport_png(abs_path: String) -> bool:
	var dir_path := abs_path.get_base_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(dir_path)
	if mk_err != OK:
		push_error("Failed to create screenshot directory: " + dir_path)
		return false
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("Failed to read viewport texture image")
		return false
	var err := img.save_png(abs_path)
	if err != OK:
		push_error("Failed to save PNG (%d): %s" % [err, abs_path])
		return false
	_last_saved_path = abs_path
	return true


func _col(id: String, fallback: Color = Color.MAGENTA) -> Color:
	if _colors.has(id):
		return Color(_colors[id])
	return fallback


func _draw() -> void:
	var vp := Vector2i(640, 360)
	var font := ThemeDB.fallback_font

	# 1. Deep space background
	draw_rect(Rect2(Vector2.ZERO, Vector2(vp)), _col("void_black", Color(0.04, 0.06, 0.09)))

	# 2. Subtle 16x16 pixel-grid lines (verifies exact 16px tile alignment, zero mixels)
	var grid_col := _col("space_navy", Color(0.08, 0.11, 0.17))
	for x in range(0, vp.x, TILE_SIZE):
		draw_line(Vector2(x, 0), Vector2(x, vp.y), grid_col, 1.0)
	for y in range(0, vp.y, TILE_SIZE):
		draw_line(Vector2(0, y), Vector2(vp.x, y), grid_col, 1.0)

	# 3. Top 16-bit industrial HUD bar (32px = 2 tiles)
	draw_rect(Rect2(0, 0, vp.x, 32), _col("hull_shadow"))
	draw_rect(Rect2(0, 31, vp.x, 1), _col("steel_light"))
	draw_string(font, Vector2(12, 21), "FREEPORT VECTOR // TOOLCHAIN SMOKE 640x360 (16x16 GRID)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _col("amber_glow"))

	# 4. Left panel: Master Palette 8x4 swatches (all pixel-aligned to 16px grid)
	var panel_rect := Rect2(16, 48, 288, 224)
	draw_rect(panel_rect, _col("space_navy"))
	draw_rect(panel_rect, _col("steel_mid"), false, 1.0)
	draw_string(font, Vector2(26, 66), "MASTER PALETTE (32 COLORS)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, _col("steel_highlight"))

	for r_idx in range(_ramps.size()):
		var ramp: Dictionary = _ramps[r_idx]
		var entries: Array = ramp.get("colors", [])
		var y := 76 + r_idx * 22
		draw_string(font, Vector2(26, y + 13), str(ramp.get("id", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 110, 9, _col("steel_light"))
		for c_idx in range(entries.size()):
			var entry: Dictionary = entries[c_idx]
			var x := 144 + c_idx * 36
			draw_rect(Rect2(x, y, 32, 16), Color(str(entry.get("hex", "#FF00FF"))))
			draw_rect(Rect2(x, y, 32, 16), _col("void_black"), false, 1.0)

	# 5. Right panel: Interactive 16x16 Ship-Grid & Computer-Use Test Box
	var right_rect := Rect2(320, 48, 304, 224)
	draw_rect(right_rect, _col("space_navy"))
	draw_rect(right_rect, _col("steel_mid"), false, 1.0)
	draw_string(font, Vector2(332, 66), "PIXEL GRID & INPUT SELF-TEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, _col("steel_highlight"))

	# Mini 12x6 tile freighter placeholder block aligned strictly to 16px grid
	var ship_origin := Vector2(352, 80)
	for ty in range(6):
		for tx in range(12):
			var tile_pos := ship_origin + Vector2(tx * TILE_SIZE, ty * TILE_SIZE)
			var is_border := (tx == 0 or ty == 0 or tx == 11 or ty == 5)
			var col := _col("steel_mid") if not is_border else _col("steel_light")
			if tx >= 8 and ty >= 1 and ty <= 4 and not is_border:
				col = _col("crt_green_bg")  # Cockpit area
			elif tx == 3 and ty == 4:
				col = _col("rust_base")     # Hidden compartment floor
			draw_rect(Rect2(tile_pos, Vector2(TILE_SIZE - 1, TILE_SIZE - 1)), col)

	# Interactive transponder indicator (changes cleanly on SPACE / CLICK for Computer-Use QA)
	var badge_rect := Rect2(336, 192, 272, 64)
	var status_col := _col("crt_green_ok") if _transponder_active else _col("red_alert")
	var bg_col := _col("crt_green_bg") if _transponder_active else _col("red_dark")
	draw_rect(badge_rect, bg_col)
	draw_rect(badge_rect, status_col, false, 2.0)
	var status_txt := "TRANSPONDER: [ON - LEGAL]" if _transponder_active else "TRANSPONDER: [OFF - SILENT]"
	draw_string(font, Vector2(348, 218), status_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, status_col)
	draw_string(font, Vector2(348, 240), "INPUTS RECEIVED: %d  (SPACE / CLICK)" % _input_events_received, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _col("amber_hot"))

	# 6. Bottom HUD bar
	draw_rect(Rect2(0, 296, vp.x, 64), _col("hull_shadow"))
	draw_rect(Rect2(0, 296, vp.x, 1), _col("steel_light"))
	draw_string(font, Vector2(16, 320), "F12: EXPORT SCREENSHOT -> qa/screenshots/   |   SPACE/CLICK: TOGGLE TEST   |   ESC: QUIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _col("crt_green_hot"))
	var info := "LAST CAPTURE: " + (_last_saved_path.get_file() if not _last_saved_path.is_empty() else "NONE YET")
	draw_string(font, Vector2(16, 342), "GODOT %s  |  NEAREST-NEIGHBOR  |  %s" % [Engine.get_version_info().string, info], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _col("cyan_bright"))
