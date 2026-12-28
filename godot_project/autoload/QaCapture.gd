extends Node
## Global QA & Self-Testing Autoload for FREEPORT VECTOR.
## Supports:
##   - F12 anywhere to export an ingame screenshot to `<repo>/qa/screenshots/`
##   - CLI flags:
##       --qa-scene=res://scenes/...
##       --qa-screenshot=qa/screenshots/foo.png
##       --qa-wait-frames=12
##       --qa-zoom=0.45            (optional zoom override for deck/flight QA captures)
##       --qa-livery=frontier_gold
##       --qa-trigger-damage       (spawns extra test damage & mishap job for QA capture)
##       --qa-quit

var cli_scene: String = ""
var cli_screenshot: String = ""
var cli_wait_frames: int = 12
var cli_quit: bool = false
var cli_zoom: float = -1.0
var cli_livery: String = ""
var cli_trigger_damage: bool = false
var cli_start_inspection: bool = false
var cli_open_panel: String = ""
var cli_preset: String = ""
var cli_ship: String = ""
var cli_build_demo: bool = false
var cli_red_alert: bool = false
var cli_lights_off: bool = false
var cli_undocked: bool = false
var cli_docking_demo: bool = false
var cli_jettison_demo: bool = false
var cli_combat_demo: bool = false
var cli_audio_probe: bool = false
var cli_gfx: String = ""
var cli_open_gfx: bool = false
var cli_open_drawer: bool = false
var cli_open_rescue: bool = false
var cli_open_map: String = ""
var cli_open_planet: bool = false
var cli_open_boarding: bool = false
var cli_nebula_demo: bool = false
var cli_open_hail: bool = false
var cli_open_codex: bool = false
var cli_physical_board: bool = false
var cli_system: String = ""
var cli_expr: String = ""
var cli_open_manual: bool = false
var cli_landing_3d: bool = false
var _audio_probed: bool = false

var _frames: int = 0
var _captured: bool = false
var _switched_scene: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-scene="):
			cli_scene = arg.substr("--qa-scene=".length()).strip_edges()
		elif arg.begins_with("--qa-screenshot="):
			cli_screenshot = arg.substr("--qa-screenshot=".length()).strip_edges()
		elif arg.begins_with("--qa-wait-frames="):
			cli_wait_frames = maxi(3, int(arg.substr("--qa-wait-frames=".length())))
		elif arg.begins_with("--qa-zoom="):
			cli_zoom = float(arg.substr("--qa-zoom=".length()))
		elif arg.begins_with("--qa-livery="):
			cli_livery = arg.substr("--qa-livery=".length()).strip_edges()
		elif arg == "--qa-trigger-damage":
			cli_trigger_damage = true
		elif arg == "--qa-start-inspection":
			cli_start_inspection = true
		elif arg.begins_with("--qa-open-panel="):
			cli_open_panel = arg.substr("--qa-open-panel=".length()).strip_edges()
		elif arg.begins_with("--qa-preset="):
			cli_preset = arg.substr("--qa-preset=".length()).strip_edges()
		elif arg.begins_with("--qa-ship="):
			cli_ship = arg.substr("--qa-ship=".length()).strip_edges()
		elif arg == "--qa-build-demo":
			cli_build_demo = true
		elif arg == "--qa-red-alert":
			cli_red_alert = true
		elif arg == "--qa-lights-off":
			cli_lights_off = true
		elif arg == "--qa-undocked":
			cli_undocked = true
		elif arg == "--qa-docking-demo":
			cli_docking_demo = true
		elif arg == "--qa-jettison-demo":
			cli_jettison_demo = true
		elif arg == "--qa-combat-demo":
			cli_combat_demo = true
		elif arg == "--qa-audio-probe":
			cli_audio_probe = true
		elif arg.begins_with("--qa-gfx="):
			cli_gfx = arg.substr("--qa-gfx=".length()).strip_edges()
		elif arg == "--qa-open-gfx":
			cli_open_gfx = true
		elif arg == "--qa-open-drawer":
			cli_open_drawer = true
		elif arg == "--qa-open-rescue":
			cli_open_rescue = true
		elif arg.begins_with("--qa-open-map="):
			cli_open_map = arg.substr("--qa-open-map=".length()).strip_edges()
		elif arg == "--qa-open-planet":
			cli_open_planet = true
		elif arg == "--qa-open-boarding":
			cli_open_boarding = true
		elif arg == "--qa-nebula-demo":
			cli_nebula_demo = true
		elif arg == "--qa-open-hail":
			cli_open_hail = true
		elif arg == "--qa-open-codex":
			cli_open_codex = true
		elif arg == "--qa-physical-board":
			cli_physical_board = true
		elif arg.begins_with("--qa-system="):
			cli_system = arg.substr("--qa-system=".length()).strip_edges()
		elif arg.begins_with("--qa-expr="):
			cli_expr = arg.substr("--qa-expr=".length()).strip_edges()
		elif arg == "--qa-open-manual":
			cli_open_manual = true
		elif arg == "--qa-landing-3d":
			cli_landing_3d = true
		elif arg == "--qa-quit":
			cli_quit = true

	if not cli_system.is_empty():
		GameState.current_system_id = cli_system
	if not cli_ship.is_empty():
		GameState.active_ship_id = cli_ship
	if not cli_livery.is_empty():
		GameState.active_livery_id = cli_livery
	if not cli_gfx.is_empty():
		# Deterministischer Retro-FX-Preset für QA-Screenshots (clean|amiga|crt|pixel90s).
		# persist=false: überschreibt die gespeicherten Spielereinstellungen NICHT.
		GameState.apply_gfx_preset(cli_gfx, false)


func _process(_delta: float) -> void:
	if not cli_scene.is_empty() and not _switched_scene:
		_switched_scene = true
		get_tree().change_scene_to_file(cli_scene)
		_frames = 0
		return

	_frames += 1
	if cli_audio_probe and not _audio_probed and _frames >= 150:
		_audio_probed = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("get_audio_diagnostics"):
			print("[QA-AUDIO] ", JSON.stringify(am.call("get_audio_diagnostics")))
		if cli_quit:
			get_tree().quit(0)
		return

	if cli_screenshot.is_empty():
		if cli_quit and not cli_audio_probe and _frames >= cli_wait_frames:
			get_tree().quit(0)
		return
	if _captured:
		return

	if _frames >= cli_wait_frames:
		_captured = true
		var resolved := resolve_repo_path(cli_screenshot)
		var ok := capture_png(resolved)
		print("[QaCapture] CLI_SCREENSHOT ok=%s path=%s" % [str(ok), resolved])
		if cli_quit:
			get_tree().quit(0 if ok else 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		var ts := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
		var path := resolve_repo_path("qa/screenshots/capture_%s.png" % ts)
		var ok := capture_png(path)
		print("[QaCapture] F12_SCREENSHOT ok=%s path=%s" % [str(ok), path])
		EventBus.log_message.emit("QA", "Screenshot gespeichert: " + path.get_file())


func resolve_repo_path(raw_path: String) -> String:
	if raw_path.is_absolute_path():
		return raw_path
	var proj := ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	return proj.get_base_dir().path_join(raw_path)


func capture_png(abs_path: String) -> bool:
	var dir_path := abs_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(dir_path) != OK:
		push_error("[QaCapture] Cannot create directory: " + dir_path)
		return false
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("[QaCapture] Viewport texture unavailable")
		return false
	return img.save_png(abs_path) == OK
