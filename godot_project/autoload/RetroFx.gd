extends Node
## Globale 80er/90er-Retro-FX-Ebene (Autoload: RetroFx).
##
## Rendert einen Vollbild-Nachbearbeitungspass (res://assets/shaders/retro_screen.gdshader)
## gesteuert über GameState.gfx_config (im Spiel: F1 -> "GRAFIK & RETRO-FX").
## Default-Preset "clean" = Ebene ausgeblendet = null Overhead, null Bildänderung.
## Bei `world_only = true` (Standard!) liegt RetroFx auf Layer 2 (über der 2D-Spielwelt,
## aber UNTER dem HUD auf Layer 10/20), sodass Menüs, Docking-Telemetrie & Tooltips
## selbst im CRT-/Amiga-Modus 100% gestochen scharf und lesbar bleiben!

const SHADER_PATH := "res://assets/shaders/retro_screen.gdshader"
const LAYER_WORLD_ONLY := 2
const LAYER_FULL_SCREEN := 50

var _layer: CanvasLayer = null
var _rect: ColorRect = null
var _mat: ShaderMaterial = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sh := load(SHADER_PATH) as Shader
	if sh == null:
		push_warning("[RetroFx] Shader fehlt: " + SHADER_PATH)
		return
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("screen_res", Vector2(1920.0, 1080.0))
	_layer = CanvasLayer.new()
	_layer.name = "RetroFxLayer"
	_layer.layer = LAYER_WORLD_ONLY
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.name = "RetroScreen"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	_layer.add_child(_rect)
	get_viewport().size_changed.connect(_refresh_screen_res)
	get_tree().scene_changed.connect(apply_config)
	var bus := get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("gfx_config_changed"):
		bus.connect("gfx_config_changed", func(_cfg: Dictionary) -> void: apply_config())
	apply_config()


func _is_ui_only_scene() -> bool:
	var cur := get_tree().current_scene
	return cur is Control


func _refresh_screen_res() -> void:
	if _mat == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var sz := Vector2(1920.0, 1080.0)
	var t := vp.get_texture()
	if t != null:
		sz = Vector2(t.get_size())
	if sz.x < 2.0 or sz.y < 2.0:
		sz = Vector2(vp.get_visible_rect().size)
	_mat.set_shader_parameter("screen_res", sz)


func apply_config() -> void:
	if _mat == null or _rect == null:
		return
	_refresh_screen_res()
	var cfg: Dictionary = GameState.gfx_config
	var px := clampf(float(cfg.get("pixel_downscale", 1)), 1.0, 6.0)
	var scan := clampf(float(cfg.get("scanlines", 0.0)), 0.0, 1.0)
	var steps := clampf(float(cfg.get("color_steps", 0.0)), 0.0, 16.0)
	var dith := clampf(float(cfg.get("dither", 0.0)), 0.0, 1.0)
	var vig := clampf(float(cfg.get("vignette", 0.0)), 0.0, 1.0)
	var ab := clampf(float(cfg.get("aberration", 0.0)), 0.0, 4.0)
	var curv := clampf(float(cfg.get("curvature", 0.0)), 0.0, 0.1)
	var world_only := bool(cfg.get("world_only", true))
	if _layer != null:
		_layer.layer = LAYER_WORLD_ONLY if world_only else LAYER_FULL_SCREEN
	_mat.set_shader_parameter("pixel_size", px)
	_mat.set_shader_parameter("scanline_strength", scan)
	_mat.set_shader_parameter("scanline_period", 1.5 if px > 1.5 else 3.0)
	_mat.set_shader_parameter("quantize_steps", steps)
	_mat.set_shader_parameter("dither_strength", dith)
	_mat.set_shader_parameter("vignette_strength", vig)
	_mat.set_shader_parameter("aberration_px", ab)
	_mat.set_shader_parameter("curvature", curv)
	var any_fx := px > 1.001 or scan > 0.001 or steps > 0.5 or vig > 0.001 or ab > 0.01 or curv > 0.0005
	_rect.visible = any_fx and not (world_only and _is_ui_only_scene())
