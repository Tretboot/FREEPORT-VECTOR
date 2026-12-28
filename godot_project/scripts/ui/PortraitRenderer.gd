class_name PortraitRenderer
extends Control
## Studio-Grade Clean Neo-Anime Character Portrait & Top-Down Wusel Compositor (v4 — v0.1.2).
##
## Features:
## - Cohesive Clean Neo-Anime studio portraits for Bodyshapes A/B/C/D, Synth, Keth, Silt,
##   Industrial Bot, AND our 3 quirky alien crew archetypes (`tiny_tinkerer`, `giant_loader`,
##   `holo_mystic`) with visibly distinct deck Wusel scales (`0.68x` tiny -> `1.34x` giant)!
## - Pixel-measured ASYMMETRIC eye/brow/mouth anchors per portrait (handles 3/4 head turns
##   cleanly with zero drift!) + live local skin-tone pixel sampling from the portrait itself!
## - Soft feathered elliptical skin masking + smooth curved anime expressions (`neutral`,
##   `happy`, `angry`, `surprised`, `worried`), natural eye-blinks, and organic 5-viseme
##   lip-sync animation with subtle speaking tilt & optional voice-pitch audio blips!

@export var show_wusel_preview: bool = true
@export var compact_card_mode: bool = false

const TINT_SHADER_PATH := "res://assets/shaders/paperdoll_tint.gdshader"
const MORPH_SHADER_PATH := "res://assets/shaders/paperdoll_skin_outfit.gdshader"

const BASE_PATHS := {
	"athletic_m": "res://assets/portraits/bases/body_athletic_m.png",
	"athletic_f": "res://assets/portraits/bases/body_athletic_f.png",
	"androgynous": "res://assets/portraits/bases/body_androgynous.png",
	"corpulent": "res://assets/portraits/bases/body_corpulent.png",
	"unit09": "res://assets/portraits/bases/body_unit09_full.png",
	"keth4": "res://assets/portraits/bases/body_keth4_full.png",
	"silt_noir": "res://assets/portraits/bases/body_silt_full.png",
	"industrial_bot": "res://assets/portraits/bases/body_industrial_bot.png",
	"tiny_tinkerer": "res://assets/portraits/bases/body_tiny_tinkerer.png",
	"giant_loader": "res://assets/portraits/bases/body_giant_loader.png",
	"holo_mystic": "res://assets/portraits/bases/body_holo_mystic.png",
}

const MASK_PATHS := {
	"athletic_m": "res://assets/portraits/bases/body_athletic_m_mask.png",
	"athletic_f": "res://assets/portraits/bases/body_athletic_f_mask.png",
	"androgynous": "res://assets/portraits/bases/body_androgynous_mask.png",
	"corpulent": "res://assets/portraits/bases/body_corpulent_mask.png",
	"unit09": "res://assets/portraits/bases/body_unit09_full_mask.png",
	"silt_noir": "res://assets/portraits/bases/body_silt_full_mask.png",
}

const HAIR_PATHS := {
	"tousled_anime": "res://assets/portraits/layers/hair_tousled_anime.png",
	"smuggler_wave": "res://assets/portraits/layers/hair_smuggler_wave.png",
	"sleek_bob": "res://assets/portraits/layers/hair_sleek_bob.png",
	"undercut_visor": "res://assets/portraits/layers/hair_undercut_visor.png",
	"long_ponytail": "res://assets/portraits/layers/hair_long_ponytail.png",
	"long_flowing": "res://assets/portraits/layers/hair_long_flowing.png",
	"curly_volume": "res://assets/portraits/layers/hair_curly_volume.png",
	"buzz_fade": "res://assets/portraits/layers/hair_buzz_fade.png",
}

const BEARD_PATHS := {
	"stubble": "res://assets/portraits/layers/beard_stubble.png",
	"full_beard": "res://assets/portraits/layers/beard_full.png",
	"goatee": "res://assets/portraits/layers/beard_goatee.png",
	"mustache": "res://assets/portraits/layers/beard_mustache.png",
}

const ACC_PATHS := {
	"visor_shades": "res://assets/portraits/layers/acc_visor_shades.png",
	"cyber_eye": "res://assets/portraits/layers/acc_cyber_eye.png",
	"pilot_glasses": "res://assets/portraits/layers/acc_pilot_glasses.png",
	"scar": "res://assets/portraits/layers/acc_scar.png",
	"freckles": "res://assets/portraits/layers/acc_freckles.png",
	"extra_arms": "res://assets/portraits/layers/acc_extra_arms.png",
}

const WUSEL_PATHS := {
	"athletic_m": "res://assets/sprites/wusel/athletic_m.png",
	"athletic_f": "res://assets/sprites/wusel/athletic_f.png",
	"corpulent": "res://assets/sprites/wusel/corpulent.png",
	"tiny_tinkerer": "res://assets/sprites/wusel/tiny_tinkerer.png",
	"giant_loader": "res://assets/sprites/wusel/giant_loader.png",
	"holo_mystic": "res://assets/sprites/wusel/holo_mystic.png",
	"veylan": "res://assets/sprites/wusel/veylan.png",
	"nova": "res://assets/sprites/wusel/nova.png",
	"unit09": "res://assets/sprites/wusel/unit09.png",
	"keth4": "res://assets/sprites/wusel/keth4.png",
	"rogue": "res://assets/sprites/wusel/rogue.png",
	"bot_pilot": "res://assets/sprites/wusel/bot_pilot.png",
	"bot_haul": "res://assets/sprites/wusel/bot_haul.png",
	"bot_repair": "res://assets/sprites/wusel/bot_repair.png",
	"bot_service": "res://assets/sprites/wusel/bot_service.png",
	"inspector": "res://assets/sprites/wusel/inspector.png",
	"passenger_neutral": "res://assets/sprites/wusel/passenger_neutral.png",
	"pirate": "res://assets/sprites/wusel/pirate.png",
	"rost_marder": "res://assets/sprites/wusel/rost_marder.png",
}

# Pixel-measured asymmetric facial landmarks on the 384x448 studio canvas!
# (lex,ley) = viewer-left eye center, (rex,rey) = viewer-right eye center,
# (mx,my) = exact mouth center, eye_r = half eye width, mw = natural mouth width.
const HEAD_ANCHORS := {
	"athletic_m": {
		"cx": 174.0, "lex": 150.0, "ley": 112.0, "rex": 197.0, "rey": 109.0,
		"mx": 172.0, "my": 153.0, "mw": 30.0, "eye_r": 12.0, "brow_dy": 14.0,
		"eye_y": 111.0, "jaw_y": 135.0, "eye_span": 80.0, "hair_y": 8.0, "hair_s": 0.96, "arms_y": 182.0,
		"native_hair": "#6E4229", "native_skin": "#F2C9A8", "lip_tint": "#B86A5C",
	},
	"athletic_f": {
		"cx": 170.0, "lex": 145.0, "ley": 121.0, "rex": 193.0, "rey": 114.0,
		"mx": 168.0, "my": 158.0, "mw": 28.0, "eye_r": 13.0, "brow_dy": 15.0,
		"eye_y": 118.0, "jaw_y": 141.0, "eye_span": 80.0, "hair_y": 20.0, "hair_s": 0.94, "arms_y": 188.0,
		"native_hair": "#6E4229", "native_skin": "#F1CCB0", "lip_tint": "#C97A70",
	},
	"androgynous": {
		"cx": 181.0, "lex": 157.0, "ley": 129.0, "rex": 205.0, "rey": 126.0,
		"mx": 181.0, "my": 165.0, "mw": 27.0, "eye_r": 14.0, "brow_dy": 16.0,
		"eye_y": 127.0, "jaw_y": 148.0, "eye_span": 82.0, "hair_y": 18.0, "hair_s": 0.98, "arms_y": 188.0,
		"native_hair": "#38C6FF", "native_skin": "#F4D4BC", "lip_tint": "#CA7B78",
	},
	"corpulent": {
		"cx": 192.0, "lex": 169.0, "ley": 95.0, "rex": 216.0, "rey": 95.0,
		"mx": 192.0, "my": 129.0, "mw": 34.0, "eye_r": 11.0, "brow_dy": 11.0,
		"eye_y": 95.0, "jaw_y": 118.0, "eye_span": 84.0, "hair_y": 4.0, "hair_s": 0.96, "arms_y": 196.0,
		"native_hair": "#DCE6F2", "native_skin": "#EBC2A4", "lip_tint": "#BA7A66",
	},
	"unit09": {
		"cx": 190.0, "lex": 166.0, "ley": 103.0, "rex": 214.0, "rey": 103.0,
		"mx": 190.0, "my": 135.0, "mw": 24.0, "eye_r": 12.0, "brow_dy": 13.0,
		"eye_y": 103.0, "jaw_y": 122.0, "eye_span": 78.0, "hair_y": 4.0, "hair_s": 0.90, "arms_y": 184.0,
		"native_hair": "#DCE6F2", "native_skin": "#E6EEF6", "lip_tint": "#9DAAC0",
	},
	"keth4": {
		"cx": 195.0, "lex": 176.0, "ley": 95.0, "rex": 214.0, "rey": 95.0,
		"mx": 196.0, "my": 126.0, "mw": 28.0, "eye_r": 10.0, "brow_dy": 11.0,
		"eye_y": 95.0, "jaw_y": 112.0, "eye_span": 76.0, "hair_y": 0.0, "hair_s": 0.90, "arms_y": 180.0,
		"native_hair": "#7E97B0", "native_skin": "#7E97B0", "lip_tint": "#4E6378",
	},
	"silt_noir": {
		"cx": 205.0, "lex": 186.0, "ley": 109.0, "rex": 224.0, "rey": 111.0,
		"mx": 205.0, "my": 141.0, "mw": 26.0, "eye_r": 11.0, "brow_dy": 13.0,
		"eye_y": 110.0, "jaw_y": 126.0, "eye_span": 76.0, "hair_y": 4.0, "hair_s": 0.90, "arms_y": 184.0,
		"native_hair": "#222B3D", "native_skin": "#DFAF8B", "lip_tint": "#9C6552",
	},
	"industrial_bot": {
		"cx": 190.0, "lex": 163.0, "ley": 140.0, "rex": 216.0, "rey": 140.0,
		"mx": 190.0, "my": 166.0, "mw": 36.0, "eye_r": 14.0, "brow_dy": 14.0,
		"eye_y": 140.0, "jaw_y": 154.0, "eye_span": 82.0, "hair_y": 12.0, "hair_s": 0.85, "arms_y": 190.0,
		"native_hair": "#DCE6F2", "native_skin": "#DCE6F2", "lip_tint": "#22E3FF",
	},
	"tiny_tinkerer": {
		"cx": 193.0, "lex": 162.0, "ley": 157.0, "rex": 224.0, "rey": 157.0,
		"mx": 193.0, "my": 195.0, "mw": 36.0, "eye_r": 16.0, "brow_dy": 18.0,
		"eye_y": 157.0, "jaw_y": 182.0, "eye_span": 92.0, "hair_y": 40.0, "hair_s": 0.92, "arms_y": 244.0,
		"native_hair": "#252F42", "native_skin": "#8BA0BA", "lip_tint": "#586882",
	},
	"giant_loader": {
		"cx": 192.0, "lex": 169.0, "ley": 102.0, "rex": 216.0, "rey": 102.0,
		"mx": 192.0, "my": 141.0, "mw": 40.0, "eye_r": 12.0, "brow_dy": 12.0,
		"eye_y": 102.0, "jaw_y": 130.0, "eye_span": 82.0, "hair_y": 20.0, "hair_s": 0.94, "arms_y": 200.0,
		"native_hair": "#5E848E", "native_skin": "#70949E", "lip_tint": "#405D66",
	},
	"holo_mystic": {
		"cx": 192.0, "lex": 163.0, "ley": 127.0, "rex": 221.0, "rey": 127.0,
		"mx": 192.0, "my": 175.0, "mw": 28.0, "eye_r": 14.0, "brow_dy": 15.0,
		"eye_y": 127.0, "jaw_y": 158.0, "eye_span": 86.0, "hair_y": 18.0, "hair_s": 0.92, "arms_y": 192.0,
		"native_hair": "#C8C2DC", "native_skin": "#EAE2F5", "lip_tint": "#B89CC2",
	},
}

static var _tex_cache: Dictionary = {}
static var _skin_sample_cache: Dictionary = {}
static var _tint_shader: Shader
static var _morph_shader: Shader

var profile: Dictionary = {}
var expression: String = "neutral"  # "neutral" | "happy" | "angry" | "surprised" | "worried"
var talking: bool = false
var blink_enabled: bool = true
var voice_blips_enabled: bool = false

var _stage: Control
var _expr_overlay: Control
var _tex_arms: TextureRect
var _tex_body: TextureRect
var _tex_beard: TextureRect
var _tex_acc_face: TextureRect
var _tex_hair: TextureRect
var _body_mat: ShaderMaterial
var _hair_mat: ShaderMaterial
var _beard_mat: ShaderMaterial
var _anim_t: float = 0.0
var _blink_timer: float = 2.8
var _blink_amt: float = 0.0
var _talk_timer: float = 0.0
var _talk_phase: float = 0.0
var _blip_cooldown: float = 0.0
var _last_base_x: float = 0.0
var _last_base_y: float = 0.0
var _last_scale: float = 1.0


static func load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	if ResourceLoader.exists(path):
		var t := load(path)
		if t is Texture2D:
			_tex_cache[path] = t
			return t
	var abs_p := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			var itex := ImageTexture.create_from_image(img)
			_tex_cache[path] = itex
			return itex
	return null


static func _sample_local_skin(fam: String, pt_x: int, pt_y: int, fallback: Color) -> Color:
	var key := "%s_%d_%d" % [fam, pt_x, pt_y]
	if _skin_sample_cache.has(key):
		return _skin_sample_cache[key]
	var tex := load_tex(BASE_PATHS.get(fam, BASE_PATHS["athletic_m"]))
	if tex == null:
		return fallback
	var img := tex.get_image()
	if img == null or img.is_empty():
		return fallback
	var sx := clampi(pt_x, 2, img.get_width() - 3)
	var sy := clampi(pt_y, 2, img.get_height() - 3)
	var acc := Color(0, 0, 0, 0)
	var cnt := 0.0
	for dy in [-2, 0, 2]:
		for dx in [-2, 0, 2]:
			var c := img.get_pixel(sx + dx, sy + dy)
			if c.a > 0.85 and c.get_luminance() > 0.22:
				acc += c
				cnt += 1.0
	var out := (acc / cnt) if cnt > 0.5 else fallback
	out.a = 1.0
	_skin_sample_cache[key] = out
	return out


static func get_wusel_texture_for_profile(prof: Dictionary) -> Texture2D:
	var explicit_key := str(prof.get("wusel_key", ""))
	if not explicit_key.is_empty() and WUSEL_PATHS.has(explicit_key):
		return load_tex(WUSEL_PATHS[explicit_key])
	var body_type := str(prof.get("body_type_id", "athletic_m"))
	var sp_id := str(prof.get("species_id", "human"))
	var morph := str(prof.get("morphology_id", "arms_2"))
	if body_type == "tiny_tinkerer" or sp_id == "vrix_tinkerer":
		return load_tex(WUSEL_PATHS["tiny_tinkerer"])
	if body_type == "giant_loader" or sp_id == "goliath_bulwark":
		return load_tex(WUSEL_PATHS["giant_loader"])
	if body_type == "holo_mystic" or sp_id == "solari_optic":
		return load_tex(WUSEL_PATHS["holo_mystic"])
	if body_type == "industrial_bot":
		return load_tex(WUSEL_PATHS["bot_pilot"])
	if body_type == "synth_shell" or sp_id == "autonomous_robot":
		return load_tex(WUSEL_PATHS["unit09"])
	if body_type == "heavy_alien" or sp_id == "keth_hauler" or morph == "arms_4":
		return load_tex(WUSEL_PATHS["keth4"])
	if body_type == "corpulent":
		return load_tex(WUSEL_PATHS["corpulent"])
	if body_type == "athletic_m" or body_type == "smuggler_rogue" or body_type == "type_a":
		return load_tex(WUSEL_PATHS["athletic_m"])
	if body_type == "athletic_f" or body_type == "type_b":
		return load_tex(WUSEL_PATHS["athletic_f"])
	if body_type == "silt_noir" or sp_id == "silt_chameleon":
		return load_tex(WUSEL_PATHS["rogue"])
	if sp_id == "veylan_nomad":
		return load_tex(WUSEL_PATHS["veylan"])
	if str(prof.get("role", "")) == "passenger":
		return load_tex(WUSEL_PATHS["passenger_neutral"])
	return load_tex(WUSEL_PATHS["nova"])


func _ready() -> void:
	clip_contents = true
	if _tint_shader == null and ResourceLoader.exists(TINT_SHADER_PATH):
		_tint_shader = load(TINT_SHADER_PATH)
	if _morph_shader == null and ResourceLoader.exists(MORPH_SHADER_PATH):
		_morph_shader = load(MORPH_SHADER_PATH)

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)

	_tex_arms = _make_layer_rect()
	_tex_body = _make_layer_rect()
	if _morph_shader != null:
		_body_mat = ShaderMaterial.new()
		_body_mat.shader = _morph_shader
		_tex_body.material = _body_mat

	_tex_beard = _make_layer_rect()
	if _tint_shader != null:
		_beard_mat = ShaderMaterial.new()
		_beard_mat.shader = _tint_shader
		_tex_beard.material = _beard_mat

	_tex_acc_face = _make_layer_rect()
	_tex_hair = _make_layer_rect()
	if _tint_shader != null:
		_hair_mat = ShaderMaterial.new()
		_hair_mat.shader = _tint_shader
		_tex_hair.material = _hair_mat

	_expr_overlay = Control.new()
	_expr_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_expr_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_expr_overlay.draw.connect(_draw_expression_and_lipsync)
	_stage.add_child(_expr_overlay)

	resized.connect(_layout_layers)
	_refresh_layers()


func _make_layer_rect() -> TextureRect:
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(tr)
	return tr


func set_profile(p: Dictionary) -> void:
	profile = p.duplicate(true)
	if is_inside_tree():
		_refresh_layers()
	queue_redraw()


func set_expression(expr: String) -> void:
	expression = expr
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


func set_talking(is_talking: bool) -> void:
	talking = is_talking
	if not talking:
		_talk_timer = 0.0
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


func speak_for(duration_s: float = 2.4, expr: String = "", with_voice_blips: bool = true) -> void:
	if not expr.is_empty():
		expression = expr
	_talk_timer = maxf(_talk_timer, duration_s)
	talking = true
	voice_blips_enabled = with_voice_blips
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	if _talk_timer > 0.0:
		_talk_timer = maxf(0.0, _talk_timer - delta)
		if _talk_timer <= 0.0:
			talking = false
			voice_blips_enabled = false
	if talking:
		_talk_phase += delta * 13.5
		if voice_blips_enabled:
			_blip_cooldown -= delta
			if _blip_cooldown <= 0.0:
				_blip_cooldown = 0.14 + fmod(_anim_t * 0.37, 0.09)
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					var base_p := 1.45 if _pick_base_family() == "tiny_tinkerer" else (0.72 if _pick_base_family() in ["giant_loader", "corpulent", "keth4"] else 1.05)
					am.call("play_sfx", "comms_blip", base_p + sin(_talk_phase) * 0.10, -17.0)

	# Alive subtle breathing & animated dialogue sway (never clips!)
	if _stage != null and not compact_card_mode:
		var breath := sin(_anim_t * 2.1) * 1.2
		var talk_bob := (absf(sin(_talk_phase * 0.45)) * -1.8) if talking else 0.0
		_stage.position.y = breath + talk_bob
		_stage.pivot_offset = _stage.size * Vector2(0.5, 0.85)
		var tilt := (sin(_talk_phase * 0.32) * 0.014) if talking else (sin(_anim_t * 1.1) * 0.004)
		_stage.rotation = tilt

	# Natural anime eye blink (quick 120ms shut every 3.2..5.4s)
	if blink_enabled:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_timer = 3.2 + fmod(_anim_t * 1.37, 2.2)
			_blink_amt = 1.0
		elif _blink_amt > 0.0:
			_blink_amt = maxf(0.0, _blink_amt - delta * 8.5)
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()
	if not compact_card_mode:
		queue_redraw()


func _pick_base_family() -> String:
	var body_type := str(profile.get("body_type_id", "athletic_m"))
	var sp_id := str(profile.get("species_id", "human"))
	match body_type:
		"athletic_m", "smuggler_rogue", "type_a":
			return "athletic_m"
		"athletic_f", "type_b":
			return "athletic_f"
		"androgynous":
			return "androgynous"
		"corpulent":
			return "corpulent"
		"tiny_tinkerer":
			return "tiny_tinkerer"
		"giant_loader":
			return "giant_loader"
		"holo_mystic":
			return "holo_mystic"
		"silt_noir":
			return "silt_noir"
		"heavy_alien":
			return "keth4"
		"synth_shell":
			return "unit09"
		"industrial_bot":
			return "industrial_bot"
	if sp_id == "vrix_tinkerer":
		return "tiny_tinkerer"
	if sp_id == "goliath_bulwark":
		return "giant_loader"
	if sp_id == "solari_optic":
		return "holo_mystic"
	if sp_id == "autonomous_robot":
		return "unit09"
	if sp_id == "keth_hauler":
		return "keth4"
	if sp_id == "silt_chameleon":
		return "silt_noir"
	return "athletic_m"


func _refresh_layers() -> void:
	if _tex_body == null:
		return
	var fam := _pick_base_family()
	var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["athletic_m"])
	var hairstyle := str(profile.get("hairstyle_id", "standard"))
	var hair_hex := str(profile.get("hair_color_hex", str(anc["native_hair"])))
	var beard_id := str(profile.get("facial_hair_id", "none"))
	var face_id := str(profile.get("face_id", "sharp_smirk"))
	var morph_id := str(profile.get("morphology_id", "arms_2"))
	var skin_hex := str(profile.get("skin_hex", str(anc["native_skin"])))
	var outfit_trim := Color(str(profile.get("outfit_trim_hex", "#22E3FF")))

	var fw := clampf(float(profile.get("face_width", 1.0)), 0.84, 1.18)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var sw := clampf(float(profile.get("shoulder_width", 1.0)), 0.85, 1.22)

	_tex_body.texture = load_tex(BASE_PATHS.get(fam, BASE_PATHS["athletic_m"]))

	if _body_mat != null:
		var mtex: Texture2D = load_tex(MASK_PATHS[fam]) if MASK_PATHS.has(fam) else null
		_body_mat.set_shader_parameter("use_mask", mtex != null)
		if mtex != null:
			_body_mat.set_shader_parameter("mask_tex", mtex)
		_body_mat.set_shader_parameter("face_width", fw)
		_body_mat.set_shader_parameter("face_height", fh)
		_body_mat.set_shader_parameter("shoulder_width", sw)
		_body_mat.set_shader_parameter("head_center_uv", Vector2(float(anc["cx"]) / 384.0, float(anc["eye_y"]) / 448.0))

		var native_hair := str(anc["native_hair"]).to_upper()
		var hair_changed := hair_hex.to_upper() != native_hair
		_body_mat.set_shader_parameter("hair_target", Color(hair_hex))
		_body_mat.set_shader_parameter("hair_tint_strength", 0.94 if (hair_changed and mtex != null) else 0.0)

		var native_skin := str(anc["native_skin"]).to_upper()
		var skin_changed := skin_hex.to_upper() != native_skin
		var allow_skin := fam in ["athletic_m", "athletic_f", "androgynous", "corpulent", "silt_noir"]
		_body_mat.set_shader_parameter("skin_target", Color(skin_hex))
		_body_mat.set_shader_parameter("skin_tint_strength", 0.90 if (allow_skin and skin_changed) else 0.0)

		_body_mat.set_shader_parameter("outfit_trim_target", outfit_trim)
		_body_mat.set_shader_parameter("trim_tint_strength", 0.88 if (mtex != null and outfit_trim.to_html(false).to_upper() != "22E3FF") else 0.0)

	var show_extra_arms := (morph_id == "arms_3" or morph_id == "arms_4") and fam not in ["keth4", "tiny_tinkerer", "giant_loader"]
	_tex_arms.visible = show_extra_arms
	if show_extra_arms:
		_tex_arms.texture = load_tex(ACC_PATHS["extra_arms"])

	var show_beard := (fam in ["athletic_m", "athletic_f", "androgynous", "corpulent", "silt_noir"]) and beard_id != "none" and BEARD_PATHS.has(beard_id)
	_tex_beard.visible = show_beard
	if show_beard:
		_tex_beard.texture = load_tex(BEARD_PATHS[beard_id])
		if _beard_mat != null:
			_beard_mat.set_shader_parameter("tint_color", Color(hair_hex))
			_beard_mat.set_shader_parameter("tint_strength", 0.92)

	var show_extra_hair := false
	if fam in ["athletic_m", "athletic_f", "androgynous"] and hairstyle != "standard" and hairstyle != "chrome_dome" and HAIR_PATHS.has(hairstyle):
		show_extra_hair = true
	if fam == "androgynous" and hairstyle == "tousled_anime":
		show_extra_hair = false
	elif fam == "athletic_m" and hairstyle == "smuggler_wave":
		show_extra_hair = false
	elif fam == "athletic_f" and hairstyle == "sleek_bob":
		show_extra_hair = false
	_tex_hair.visible = show_extra_hair
	if show_extra_hair:
		_tex_hair.texture = load_tex(HAIR_PATHS[hairstyle])
		if _hair_mat != null:
			_hair_mat.set_shader_parameter("tint_color", Color(hair_hex))
			_hair_mat.set_shader_parameter("tint_strength", 1.0)

	if fam not in ["industrial_bot", "tiny_tinkerer", "giant_loader", "holo_mystic"] and ACC_PATHS.has(face_id):
		_tex_acc_face.visible = true
		_tex_acc_face.texture = load_tex(ACC_PATHS[face_id])
	else:
		_tex_acc_face.visible = false

	_layout_layers()


func _layout_layers() -> void:
	if _tex_body == null:
		return
	var w := size.x
	var h := size.y
	if w <= 8.0 or h <= 8.0:
		return

	var strip_h := 84.0 if (show_wusel_preview and not compact_card_mode) else 0.0
	var avail_h := maxf(32.0, h - strip_h - 6.0)
	var avail_w := maxf(32.0, w - 12.0)

	var sc := minf(avail_w / 384.0, avail_h / 448.0)
	if compact_card_mode:
		sc = maxf(w / 225.0, h / 225.0)
		var bw := 384.0 * sc
		var bh := 448.0 * sc
		var y_off := -bh * (0.14 if _pick_base_family() == "tiny_tinkerer" else 0.04)
		_position_all((w - bw) * 0.5, y_off, sc)
		return

	var body_w := 384.0 * sc
	var body_h := 448.0 * sc
	_position_all((w - body_w) * 0.5, (h - strip_h) - body_h, sc)


func _position_all(base_x: float, base_y: float, sc: float) -> void:
	_last_base_x = base_x
	_last_base_y = base_y
	_last_scale = sc
	var fam := _pick_base_family()
	var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["athletic_m"])
	var cx := float(anc["cx"])
	var eye_y := float(anc["eye_y"])
	var jaw_y := float(anc["jaw_y"])
	var eye_span := float(anc["eye_span"])
	var hair_y := float(anc["hair_y"])
	var hair_s := float(anc["hair_s"])
	var arms_y := float(anc["arms_y"])
	var hairstyle := str(profile.get("hairstyle_id", "standard"))
	var face_id := str(profile.get("face_id", "sharp_smirk"))

	var fw := clampf(float(profile.get("face_width", 1.0)), 0.84, 1.18)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var sw := clampf(float(profile.get("shoulder_width", 1.0)), 0.85, 1.22)

	_tex_body.position = Vector2(base_x, base_y)
	_tex_body.size = Vector2(384.0 * sc, 448.0 * sc)

	var arms_w := 436.0 * sw
	_tex_arms.position = Vector2(base_x + (192.0 - arms_w * 0.5) * sc, base_y + (arms_y + 12.0) * sc)
	_tex_arms.size = Vector2(arms_w * sc, 290.0 * sc)

	var is_pony := hairstyle == "long_ponytail"
	var h_w := (204.0 if is_pony else 178.0) * hair_s * fw
	var h_h := (204.0 if is_pony else 178.0) * hair_s * fh
	var hx := cx - h_w * 0.5 + (14.0 if is_pony else 0.0)
	var hy := maxf(-6.0, hair_y - (8.0 if is_pony else 0.0) - (fh - 1.0) * 16.0)
	_tex_hair.position = Vector2(base_x + hx * sc, base_y + hy * sc)
	_tex_hair.size = Vector2(h_w * sc, h_h * sc)

	var bw := eye_span * 0.96 * fw
	var bh := 56.0 * fh
	_tex_beard.position = Vector2(base_x + (cx - bw * 0.5) * sc, base_y + (jaw_y - 6.0 * fh) * sc)
	_tex_beard.size = Vector2(bw * sc, bh * sc)

	if face_id == "visor_shades":
		var vw := eye_span * 1.16 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - vw * 0.5) * sc, base_y + (eye_y - 24.0) * sc)
		_tex_acc_face.size = Vector2(vw * sc, 52.0 * fh * sc)
	elif face_id == "pilot_glasses":
		var gw := eye_span * 1.06 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - gw * 0.5) * sc, base_y + (eye_y - 22.0) * sc)
		_tex_acc_face.size = Vector2(gw * sc, 48.0 * fh * sc)
	elif face_id == "scar" or face_id == "freckles":
		var dw := eye_span * 1.02 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - dw * 0.5) * sc, base_y + (eye_y - 18.0) * sc)
		_tex_acc_face.size = Vector2(dw * sc, 54.0 * fh * sc)
	else:
		_tex_acc_face.position = Vector2(base_x + (cx + 4.0 * fw) * sc, base_y + (eye_y - 12.0) * sc)
		_tex_acc_face.size = Vector2(30.0 * sc, 24.0 * sc)

	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


func _draw_soft_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	## Draws a feathered 3-layer soft skin ellipse (NO ugly flat rectangular patch!).
	var layers := [
		[1.22, 0.28],
		[1.06, 0.58],
		[0.92, 0.94],
	]
	for lv in layers:
		var mult: float = lv[0]
		var alpha_m: float = lv[1]
		var pts := PackedVector2Array()
		for i in range(18):
			var a := TAU * float(i) / 18.0
			pts.append(center + Vector2(cos(a) * rx * mult, sin(a) * ry * mult))
		_expr_overlay.draw_colored_polygon(pts, Color(col.r, col.g, col.b, col.a * alpha_m))


func _draw_curved_mouth_poly(center: Vector2, half_w: float, top_drop: float, bot_drop: float, fill: Color, stroke: Color, stroke_w: float, show_teeth: bool = true) -> void:
	var pts := PackedVector2Array()
	var segs := 10
	# Upper lip curve (left -> right)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var x := lerpf(-half_w, half_w, t)
		var arch := sin(t * PI)
		var y := -top_drop * arch
		pts.append(center + Vector2(x, y))
	# Lower lip curve (right -> left)
	for i in range(segs, -1, -1):
		var t := float(i) / float(segs)
		var x := lerpf(-half_w, half_w, t)
		var arch := sin(t * PI)
		var y := bot_drop * pow(arch, 0.78)
		pts.append(center + Vector2(x, y))
	_expr_overlay.draw_colored_polygon(pts, fill)

	# Soft curved anime upper teeth highlight + warm tongue arc inside open mouth!
	if show_teeth and (top_drop + bot_drop) > 5.0:
		var t_pts := PackedVector2Array()
		var t_h := minf(3.4 * _last_scale, (top_drop + bot_drop) * 0.32)
		for i in range(7):
			var t := 0.14 + 0.72 * (float(i) / 6.0)
			var x := lerpf(-half_w, half_w, t)
			t_pts.append(center + Vector2(x, -top_drop * sin(t * PI) + 0.6))
		for i in range(6, -1, -1):
			var t := 0.14 + 0.72 * (float(i) / 6.0)
			var x := lerpf(-half_w, half_w, t)
			t_pts.append(center + Vector2(x, -top_drop * sin(t * PI) + t_h))
		_expr_overlay.draw_colored_polygon(t_pts, Color("#F6FAFF"))

		if bot_drop > 5.5 * _last_scale:
			var tg_pts := PackedVector2Array()
			for i in range(9):
				var t := 0.22 + 0.56 * (float(i) / 8.0)
				var x := lerpf(-half_w, half_w, t)
				var s := sin(((t - 0.22) / 0.56) * PI)
				tg_pts.append(center + Vector2(x, bot_drop * 0.90 * sin(t * PI) - s * bot_drop * 0.42))
			for i in range(8, -1, -1):
				var t := 0.22 + 0.56 * (float(i) / 8.0)
				var x := lerpf(-half_w, half_w, t)
				tg_pts.append(center + Vector2(x, bot_drop * 0.92 * sin(t * PI)))
			_expr_overlay.draw_colored_polygon(tg_pts, Color("#D6687A"))

	# Crisp dark anime lip ink outline
	pts.append(pts[0])
	_expr_overlay.draw_polyline(pts, stroke, stroke_w, true)


func _resolved_local_skin(fam: String, anc: Dictionary, px: float, py: float) -> Color:
	var nat := Color(str(anc["native_skin"]))
	var sampled := _sample_local_skin(fam, int(round(px)), int(round(py)), nat)
	var allow_skin := fam in ["athletic_m", "athletic_f", "androgynous", "corpulent", "silt_noir"]
	if allow_skin:
		var chosen := Color(str(profile.get("skin_hex", str(anc["native_skin"]))))
		if chosen.to_html(false).to_upper() != nat.to_html(false).to_upper():
			# Preserve portrait's natural lighting ratio while tinting to chosen skin tone!
			var lum_ratio := clampf(sampled.get_luminance() / maxf(0.15, nat.get_luminance()), 0.72, 1.15)
			return Color(
				clampf(chosen.r * lum_ratio, 0.0, 1.0),
				clampf(chosen.g * lum_ratio, 0.0, 1.0),
				clampf(chosen.b * lum_ratio, 0.0, 1.0),
				1.0
			)
	return sampled


func _draw_expression_and_lipsync() -> void:
	if _expr_overlay == null or _last_scale <= 0.05:
		return
	var fam := _pick_base_family()
	var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["athletic_m"])
	var sc := _last_scale
	var fw := clampf(float(profile.get("face_width", 1.0)), 0.84, 1.18)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var cx_px := float(anc["cx"])
	var ey_px := float(anc["eye_y"])

	var le := Vector2(
		_last_base_x + (cx_px + (float(anc["lex"]) - cx_px) * fw) * sc,
		_last_base_y + (ey_px + (float(anc["ley"]) - ey_px) * fh) * sc
	)
	var re := Vector2(
		_last_base_x + (cx_px + (float(anc["rex"]) - cx_px) * fw) * sc,
		_last_base_y + (ey_px + (float(anc["rey"]) - ey_px) * fh) * sc
	)
	var mp := Vector2(
		_last_base_x + (cx_px + (float(anc["mx"]) - cx_px) * fw) * sc,
		_last_base_y + (ey_px + (float(anc["my"]) - ey_px) * fh) * sc
	)
	var eye_r := float(anc["eye_r"]) * fw * sc
	var brow_dy := float(anc["brow_dy"]) * fh * sc
	var mw := float(anc["mw"]) * fw * sc
	var ink := Color("#0B1220")
	var lip_col := Color(str(anc.get("lip_tint", "#B86A5C")))
	var brow_col := Color(str(profile.get("hair_color_hex", str(anc["native_hair"])))).darkened(0.38)
	if fam in ["keth4", "giant_loader", "tiny_tinkerer", "holo_mystic"]:
		brow_col = ink

	# Industrial Bot uses expressive animated LED visor eyes & glowing voice equalizer!
	if fam == "industrial_bot":
		if expression == "angry":
			_expr_overlay.draw_line(le + Vector2(-eye_r, -8 * sc), le + Vector2(eye_r * 0.8, 2 * sc), Color("#FF3E56"), 3.2 * sc)
			_expr_overlay.draw_line(re + Vector2(eye_r, -8 * sc), re + Vector2(-eye_r * 0.8, 2 * sc), Color("#FF3E56"), 3.2 * sc)
		elif expression == "happy":
			for ep: Vector2 in [le, re]:
				_expr_overlay.draw_arc(ep + Vector2(0, 4 * sc), eye_r * 0.72, PI * 1.12, PI * 1.88, 12, Color("#3CE89E"), 3.0 * sc)
		elif expression == "surprised":
			for ep: Vector2 in [le, re]:
				_expr_overlay.draw_arc(ep, eye_r * 0.85, 0.0, TAU, 16, Color("#F2B134"), 2.4 * sc)
		if talking:
			for i in range(6):
				var bx := mp.x - 18.0 * sc + float(i) * 6.5 * sc
				var bh := (3.5 + absf(sin(_talk_phase * 1.1 + float(i) * 0.85)) * 10.5) * sc
				_expr_overlay.draw_rect(Rect2(bx, mp.y - bh * 0.5, 4.2 * sc, bh), Color("#22E3FF"))
		return

	var face_id := str(profile.get("face_id", "sharp_smirk"))
	var eyes_covered := (face_id == "visor_shades") or (fam == "silt_noir")

	# 1. Natural Eye Blink OR Happy Smiling Eyes (feathered skin cover + curved anime lashes!)
	if not eyes_covered:
		var skin_l := _resolved_local_skin(fam, anc, float(anc["lex"]), float(anc["ley"]) - 10.0)
		var skin_r := _resolved_local_skin(fam, anc, float(anc["rex"]), float(anc["rey"]) - 10.0)
		if _blink_amt > 0.14:
			var bh_e := eye_r * 0.82 * _blink_amt
			_draw_soft_ellipse(le, eye_r * 1.16, bh_e, skin_l)
			_draw_soft_ellipse(re, eye_r * 1.16, bh_e, skin_r)
			for ep: Vector2 in [le, re]:
				_expr_overlay.draw_arc(ep + Vector2(0, -eye_r * 0.15), eye_r * 0.92, 0.18, PI - 0.18, 12, ink, maxf(1.8, 2.4 * sc), true)
		elif expression == "happy":
			# Warm joyful anime squinting lower-eyelid laugh lines + rosy blush!
			for pair in [[le, skin_l, -1.0], [re, skin_r, 1.0]]:
				var ep: Vector2 = pair[0]
				var sx: float = pair[2]
				_draw_soft_ellipse(ep + Vector2(sx * eye_r * 0.45, eye_r * 1.25), eye_r * 0.85, eye_r * 0.48, Color(1.0, 0.36, 0.48, 0.24))
				_expr_overlay.draw_arc(ep + Vector2(0, eye_r * 0.55), eye_r * 0.80, PI * 1.16, PI * 1.84, 10, ink, maxf(1.4, 1.9 * sc), true)
		elif expression == "surprised":
			# Bright glistening wide-eye specular catchlights!
			for ep: Vector2 in [le, re]:
				_expr_overlay.draw_circle(ep + Vector2(-eye_r * 0.25, -eye_r * 0.25), maxf(1.8, 2.6 * sc), Color(1, 1, 1, 0.92))
				_expr_overlay.draw_arc(ep, eye_r * 0.92, PI * 1.08, PI * 1.92, 12, ink, maxf(1.6, 2.1 * sc), true)

	# 2. Expressive Sculpted Anime Eyebrows (individually anchored to BOTH left & right eyes!)
	if expression != "neutral":
		var skin_bl := _resolved_local_skin(fam, anc, float(anc["lex"]), float(anc["ley"]) - float(anc["brow_dy"]) - 4.0)
		var skin_br := _resolved_local_skin(fam, anc, float(anc["rex"]), float(anc["rey"]) - float(anc["brow_dy"]) - 4.0)
		var bl := le + Vector2(0, -brow_dy)
		var br := re + Vector2(0, -brow_dy)
		var bw := eye_r * 1.15
		match expression:
			"happy":
				_draw_soft_ellipse(bl, bw * 1.1, 4.5 * sc, skin_bl)
				_draw_soft_ellipse(br, bw * 1.1, 4.5 * sc, skin_br)
				_expr_overlay.draw_arc(bl + Vector2(0, 4.0 * sc), bw * 0.85, PI * 1.14, PI * 1.86, 10, brow_col, maxf(1.8, 2.5 * sc), true)
				_expr_overlay.draw_arc(br + Vector2(0, 4.0 * sc), bw * 0.85, PI * 1.14, PI * 1.86, 10, brow_col, maxf(1.8, 2.5 * sc), true)
			"angry":
				_draw_soft_ellipse(bl, bw * 1.15, 5.5 * sc, skin_bl)
				_draw_soft_ellipse(br, bw * 1.15, 5.5 * sc, skin_br)
				# Sharp inward-slanted furious brows + subtle shadow between brows!
				_expr_overlay.draw_line(bl + Vector2(-bw * 0.88, -3.5 * sc), bl + Vector2(bw * 0.85, 5.0 * sc), ink, maxf(2.2, 3.2 * sc), true)
				_expr_overlay.draw_line(br + Vector2(bw * 0.88, -3.5 * sc), br + Vector2(-bw * 0.85, 5.0 * sc), ink, maxf(2.2, 3.2 * sc), true)
				# Subtle upper-eye angry shadow
				if not eyes_covered:
					_draw_soft_ellipse(le + Vector2(0, -eye_r * 0.45), eye_r * 0.95, 3.8 * sc, Color(0.12, 0.14, 0.24, 0.34))
					_draw_soft_ellipse(re + Vector2(0, -eye_r * 0.45), eye_r * 0.95, 3.8 * sc, Color(0.12, 0.14, 0.24, 0.34))
			"surprised":
				_draw_soft_ellipse(bl, bw * 1.15, 5.0 * sc, skin_bl)
				_draw_soft_ellipse(br, bw * 1.15, 5.0 * sc, skin_br)
				_expr_overlay.draw_arc(bl + Vector2(0, 1.5 * sc), bw * 0.86, PI * 1.12, PI * 1.88, 10, brow_col, maxf(1.8, 2.6 * sc), true)
				_expr_overlay.draw_arc(br + Vector2(0, 1.5 * sc), bw * 0.86, PI * 1.12, PI * 1.88, 10, brow_col, maxf(1.8, 2.6 * sc), true)
			"worried":
				_draw_soft_ellipse(bl, bw * 1.15, 5.5 * sc, skin_bl)
				_draw_soft_ellipse(br, bw * 1.15, 5.5 * sc, skin_br)
				_expr_overlay.draw_line(bl + Vector2(-bw * 0.82, 4.2 * sc), bl + Vector2(bw * 0.80, -4.0 * sc), brow_col, maxf(1.9, 2.6 * sc), true)
				_expr_overlay.draw_line(br + Vector2(bw * 0.82, 4.2 * sc), br + Vector2(-bw * 0.80, -4.0 * sc), brow_col, maxf(1.9, 2.6 * sc), true)
				# Classic clean anime sweat-drop at outer temple!
				var sd := re + Vector2(eye_r * 1.45, -eye_r * 0.55)
				var sd_pts := PackedVector2Array([sd + Vector2(0, -7 * sc), sd + Vector2(4 * sc, 2 * sc), sd + Vector2(0, 6 * sc), sd + Vector2(-4 * sc, 2 * sc)])
				_expr_overlay.draw_colored_polygon(sd_pts, Color("#8CE8FF"))
				_expr_overlay.draw_polyline(PackedVector2Array([sd_pts[0], sd_pts[1], sd_pts[2], sd_pts[3], sd_pts[0]]), ink, maxf(1.2, 1.5 * sc), true)

	# 3. Feathered Seamless Mouth Cover + Smooth Curved Anime Expressions & 5-Viseme Lip-Sync!
	var draw_mouth := talking or expression in ["happy", "angry", "surprised", "worried"]
	if draw_mouth:
		var skin_m := _resolved_local_skin(fam, anc, float(anc["mx"]), float(anc["my"]) + 7.0)
		# Softly erase the painted static smile seam using feathered skin ellipses (ZERO boxy edges!)
		_draw_soft_ellipse(mp, mw * 0.64, maxf(6.0 * sc, mw * 0.28), skin_m)

		if talking:
			# Smooth organic continuous speech envelope combining 5 visemes (closed / ee / eh / ah / oh)
			var wave := sin(_talk_phase) * 0.55 + sin(_talk_phase * 2.13 + 0.7) * 0.45
			var vis_idx := int(floorf(_talk_phase * 0.65)) % 5
			var hw := mw * 0.44
			var top_d := 1.2 * sc
			var bot_d := 2.2 * sc
			match vis_idx:
				0: # Closed / soft consonant press
					hw = mw * 0.40
					bot_d = 1.6 * sc
				1: # Wide "EE" smile-talk
					hw = mw * 0.50
					top_d = 1.6 * sc
					bot_d = (5.0 + absf(wave) * 3.0) * sc
				2: # Open "AH" vowel
					hw = mw * 0.48
					top_d = 2.0 * sc
					bot_d = (8.2 + absf(wave) * 4.5) * sc
				3: # Rounded "OH / OO" vowel
					hw = mw * 0.28
					top_d = 2.8 * sc
					bot_d = (6.8 + absf(wave) * 2.8) * sc
				4: # Mid "EH"
					hw = mw * 0.42
					top_d = 1.4 * sc
					bot_d = (4.6 + absf(wave) * 3.2) * sc
			if bot_d <= 2.4 * sc:
				_expr_overlay.draw_arc(mp + Vector2(0, -hw * 0.35), hw * 0.95, 0.35, PI - 0.35, 10, ink, maxf(1.6, 2.2 * sc), true)
			else:
				_draw_curved_mouth_poly(mp, hw, top_d, bot_d, Color("#561E2E"), ink, maxf(1.5, 2.0 * sc), vis_idx != 3)
				# Subtle lower-lip shading tint beneath open mouth
				_expr_overlay.draw_arc(mp + Vector2(0, bot_d + 1.8 * sc), hw * 0.45, 0.35, PI - 0.35, 8, Color(lip_col.r, lip_col.g, lip_col.b, 0.55), maxf(1.2, 1.6 * sc), true)
		elif expression == "happy":
			_draw_curved_mouth_poly(mp + Vector2(0, -1.0 * sc), mw * 0.50, 0.4 * sc, 7.2 * sc, Color("#5C2032"), ink, maxf(1.5, 2.1 * sc), true)
		elif expression == "angry":
			# Tense gritted frown curve
			var pts_a := PackedVector2Array([
				mp + Vector2(-mw * 0.44, 3.2 * sc),
				mp + Vector2(-mw * 0.16, -1.5 * sc),
				mp + Vector2(mw * 0.16, -1.5 * sc),
				mp + Vector2(mw * 0.44, 3.2 * sc),
			])
			_expr_overlay.draw_polyline(pts_a, ink, maxf(2.0, 2.6 * sc), true)
			_expr_overlay.draw_line(mp + Vector2(-mw * 0.20, 4.5 * sc), mp + Vector2(mw * 0.20, 4.5 * sc), Color(lip_col.r, lip_col.g, lip_col.b, 0.6), maxf(1.2, 1.6 * sc), true)
		elif expression == "surprised":
			_draw_curved_mouth_poly(mp + Vector2(0, 1.0 * sc), mw * 0.26, 3.2 * sc, 6.2 * sc, Color("#521B2B"), ink, maxf(1.5, 2.1 * sc), false)
		elif expression == "worried":
			var pts_w := PackedVector2Array([
				mp + Vector2(-mw * 0.38, 3.5 * sc),
				mp + Vector2(-mw * 0.14, 0.2 * sc),
				mp + Vector2(0.0, 1.8 * sc),
				mp + Vector2(mw * 0.14, 0.2 * sc),
				mp + Vector2(mw * 0.38, 3.5 * sc),
			])
			_expr_overlay.draw_polyline(pts_w, ink, maxf(1.7, 2.3 * sc), true)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 4.0 or h <= 4.0:
		return

	if compact_card_mode:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#101D32"))
		draw_arc(Vector2(w * 0.5, h * 0.5), minf(w, h) * 0.44, 0.0, TAU, 24, Color(0.13, 0.89, 1.0, 0.22), 1.2)
		return

	var cx := w * 0.5
	var strip_h := 84.0 if show_wusel_preview else 0.0
	var cy := (h - strip_h) * 0.46
	var r := minf(w, h - strip_h) * 0.44

	var gcol := Color(0.13, 0.89, 1.0, 0.055)
	var step := 32.0
	var gx := fmod(cx, step)
	while gx < w:
		draw_line(Vector2(gx, 0), Vector2(gx, h - strip_h), gcol, 1.0)
		gx += step
	var gy := fmod(cy, step)
	while gy < h - strip_h:
		draw_line(Vector2(0, gy), Vector2(w, gy), gcol, 1.0)
		gy += step

	draw_circle(Vector2(cx, cy), r * 0.95, Color(0.13, 0.89, 1.0, 0.05))
	draw_circle(Vector2(cx, cy), r * 0.65, Color(0.13, 0.89, 1.0, 0.07))
	draw_arc(Vector2(cx, cy), r, 0.0, TAU, 72, Color(0.13, 0.89, 1.0, 0.20), 1.5)
	draw_arc(Vector2(cx, cy), r * 0.86, _anim_t * 0.25, _anim_t * 0.25 + PI * 0.75, 40, Color(0.13, 0.89, 1.0, 0.48), 2.5)
	draw_arc(Vector2(cx, cy), r * 0.86, _anim_t * 0.25 + PI, _anim_t * 0.25 + PI * 1.65, 40, Color(0.13, 0.89, 1.0, 0.35), 2.0)
	draw_arc(Vector2(cx, cy), r * 0.68, -_anim_t * 0.35, -_anim_t * 0.35 + PI * 1.2, 48, Color(1.0, 0.24, 0.54, 0.28), 1.5)
	draw_arc(Vector2(cx, cy), r * 0.50, 0.0, TAU, 48, Color(0.13, 0.89, 1.0, 0.16), 1.0)

	# Subtle live audio-wave badge at bottom of portrait when actively speaking!
	if talking:
		var wy := h - strip_h - 14.0
		for i in range(9):
			var bh := 3.0 + absf(sin(_talk_phase * 1.2 + float(i) * 0.75)) * 11.0
			draw_rect(Rect2(cx - 28.0 + float(i) * 7.0, wy - bh * 0.5, 4.0, bh), Color("#22E3FF"))

	if show_wusel_preview:
		var sy := h - strip_h + 4.0
		var box := Rect2(8.0, sy, w - 16.0, strip_h - 8.0)
		draw_rect(box, Color(0.05, 0.09, 0.17, 0.90))
		draw_rect(box, Color("#244369"), false, 1.2)
		var font := UiThemeFactory.get_mono_font()
		draw_string(font, Vector2(18, sy + 18), "TOP-DOWN DECK-SPRITE  (1x DECK  /  3x DETAIL)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7EA6C9"))
		var wtex := get_wusel_texture_for_profile(profile)
		if wtex != null:
			var p1 := Vector2(w * 0.33, sy + 46.0)
			var p3 := Vector2(w * 0.67, sy + 46.0)
			var d_sc := get_deck_size_multiplier(profile)
			var s1 := 32.0 * d_sc
			var s3 := 54.0 * clampf(d_sc, 0.78, 1.15)
			draw_texture_rect(wtex, Rect2(p1 - Vector2(s1 * 0.5, s1 * 0.5), Vector2(s1, s1)), false)
			draw_string(font, Vector2(p1.x - 9, sy + 72), "1x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8AA1BC"))
			draw_texture_rect(wtex, Rect2(p3 - Vector2(s3 * 0.5, s3 * 0.5), Vector2(s3, s3)), false)
			draw_string(font, Vector2(p3.x - 9, sy + 72), "3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#22E3FF"))


## Returns visible stature multiplier on the ship deck (0.68x tiny tinkerer -> 1.34x giant loader!).
static func get_deck_size_multiplier(prof: Dictionary) -> float:
	var bt := str(prof.get("body_type_id", ""))
	var sp := str(prof.get("species_id", ""))
	if bt == "tiny_tinkerer" or sp == "vrix_tinkerer":
		return 0.68
	if bt == "giant_loader" or sp == "goliath_bulwark":
		return 1.34
	if bt == "corpulent":
		return 1.22
	if bt == "heavy_alien" or sp == "keth_hauler":
		return 1.18
	return 1.0


static func draw_topdown_wusel(canvas: CanvasItem, pos: Vector2, scale_f: float, prof: Dictionary) -> void:
	var wtex := get_wusel_texture_for_profile(prof)
	var sz := 34.0 * get_deck_size_multiplier(prof) * scale_f
	if wtex != null:
		canvas.draw_circle(pos + Vector2(0, sz * 0.14), sz * 0.38, Color(0, 0, 0, 0.32))
		var mod := Color.WHITE
		if str(prof.get("role", "")) == "passenger" and prof.has("outfit_trim_hex"):
			mod = Color.WHITE.lerp(Color(str(prof["outfit_trim_hex"])), 0.18)
		canvas.draw_texture_rect(wtex, Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, mod)
		return
	var s := 11.0 * scale_f
	canvas.draw_circle(pos, s * 0.7, Color(str(prof.get("hair_color_hex", "#22E3FF"))))
