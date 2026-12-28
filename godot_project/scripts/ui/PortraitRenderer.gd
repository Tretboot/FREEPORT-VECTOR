class_name PortraitRenderer
extends Control
## Studio-Grade Clean Neo-Anime Character Portrait & Top-Down Wusel Compositor (v3).
## Uses cohesive, unchopped Nano Banana full portraits for Bodyshapes A (Athletic M),
## B (Athletic F), C (Androgynous), D (Corpulent/Heavy Magnate), plus Synth, Keth,
## Silt & Industrial Bot — driven by semantic RGB mask textures (R=Hair, G=Skin,
## B=Outfit Trim) for artifact-free live hair/skin/trim tinting & proportion sculpting!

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

# Measured pixel anchors on the 384x448 studio canvas for exact accessory, beard,
# eye-blink, expression brow, and lip-sync mouth animation alignment!
const HEAD_ANCHORS := {
	"athletic_m": {"cx": 186.0, "eye_y": 116.0, "mouth_y": 152.0, "jaw_y": 134.0, "eye_span": 82.0, "hair_y": 10.0, "hair_s": 0.96, "arms_y": 182.0, "native_hair": "#6E4229", "native_skin": "#F4D4BC"},
	"athletic_f": {"cx": 178.0, "eye_y": 128.0, "mouth_y": 160.0, "jaw_y": 144.0, "eye_span": 80.0, "hair_y": 24.0, "hair_s": 0.94, "arms_y": 188.0, "native_hair": "#6E4229", "native_skin": "#F4D4BC"},
	"androgynous": {"cx": 186.0, "eye_y": 128.0, "mouth_y": 161.0, "jaw_y": 144.0, "eye_span": 84.0, "hair_y": 20.0, "hair_s": 0.98, "arms_y": 188.0, "native_hair": "#38C6FF", "native_skin": "#F4D4BC"},
	"corpulent": {"cx": 192.0, "eye_y": 104.0, "mouth_y": 138.0, "jaw_y": 126.0, "eye_span": 86.0, "hair_y": 8.0, "hair_s": 0.96, "arms_y": 196.0, "native_hair": "#DCE6F2", "native_skin": "#F4D4BC"},
	"unit09": {"cx": 192.0, "eye_y": 102.0, "mouth_y": 138.0, "jaw_y": 122.0, "eye_span": 78.0, "hair_y": 4.0, "hair_s": 0.90, "arms_y": 184.0, "native_hair": "#DCE6F2", "native_skin": "#E6EEF6"},
	"keth4": {"cx": 190.0, "eye_y": 86.0, "mouth_y": 120.0, "jaw_y": 106.0, "eye_span": 82.0, "hair_y": 0.0, "hair_s": 0.90, "arms_y": 180.0, "native_hair": "#7E97B0", "native_skin": "#7E97B0"},
	"silt_noir": {"cx": 196.0, "eye_y": 106.0, "mouth_y": 141.0, "jaw_y": 124.0, "eye_span": 80.0, "hair_y": 4.0, "hair_s": 0.90, "arms_y": 184.0, "native_hair": "#222B3D", "native_skin": "#DCAD88"},
	"industrial_bot": {"cx": 192.0, "eye_y": 132.0, "mouth_y": 168.0, "jaw_y": 152.0, "eye_span": 80.0, "hair_y": 12.0, "hair_s": 0.85, "arms_y": 190.0, "native_hair": "#DCE6F2", "native_skin": "#DCE6F2"},
}

static var _tex_cache: Dictionary = {}
static var _tint_shader: Shader
static var _morph_shader: Shader

var profile: Dictionary = {}
var expression: String = "neutral"  # "neutral" | "happy" | "angry" | "surprised" | "worried"
var talking: bool = false
var blink_enabled: bool = true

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


static func get_wusel_texture_for_profile(prof: Dictionary) -> Texture2D:
	var explicit_key := str(prof.get("wusel_key", ""))
	if not explicit_key.is_empty() and WUSEL_PATHS.has(explicit_key):
		return load_tex(WUSEL_PATHS[explicit_key])
	var body_type := str(prof.get("body_type_id", "athletic_m"))
	var sp_id := str(prof.get("species_id", "human"))
	var morph := str(prof.get("morphology_id", "arms_2"))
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
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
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

	# Live facial expression, eye-blink & dialogue lip-sync layer (cutscene-ready!)
	_expr_overlay = Control.new()
	_expr_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_expr_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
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


## Cutscene & Dialogue API: switches live facial expression ("neutral"|"happy"|"angry"|"surprised"|"worried").
func set_expression(expr: String) -> void:
	expression = expr
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


## Cutscene & Dialogue API: toggles continuous lip-sync speech animation.
func set_talking(is_talking: bool) -> void:
	talking = is_talking
	if not talking:
		_talk_timer = 0.0
	if _expr_overlay != null:
		_expr_overlay.queue_redraw()


## Plays timed speech lip-sync animation for `duration_s` seconds (ideal for radio comms & dialogue lines!).
func speak_for(duration_s: float = 2.4, expr: String = "") -> void:
	if not expr.is_empty():
		expression = expr
	_talk_timer = maxf(_talk_timer, duration_s)
	talking = true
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
	if talking:
		_talk_phase += delta * 15.0
	# Subtle alive breathing + dialogue micro-bob on the portrait bust!
	if _stage != null and not compact_card_mode:
		var breath := sin(_anim_t * 2.2) * 1.35
		var talk_bob := (absf(sin(_talk_phase * 0.55)) * -1.4) if talking else 0.0
		_stage.position.y = breath + talk_bob
	# Natural periodic anime eye blink (every ~3.2..5.0 seconds, crisp 120ms close)
	if blink_enabled:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_timer = 3.2 + fmod(_anim_t * 1.37, 2.2)
			_blink_amt = 1.0
		elif _blink_amt > 0.0:
			_blink_amt = maxf(0.0, _blink_amt - delta * 8.2)
	if _expr_overlay != null and (talking or _blink_amt > 0.01 or expression != "neutral"):
		_expr_overlay.queue_redraw()
	if not compact_card_mode:
		queue_redraw()


func _pick_base_family() -> String:
	var body_type := str(profile.get("body_type_id", "athletic_m"))
	var sp_id := str(profile.get("species_id", "human"))
	# Map legacy IDs cleanly to the brand-new cohesive studio portraits!
	match body_type:
		"athletic_m", "smuggler_rogue", "type_a":
			return "athletic_m"
		"athletic_f", "type_b":
			return "athletic_f"
		"androgynous":
			return "androgynous"
		"corpulent":
			return "corpulent"
		"silt_noir":
			return "silt_noir"
		"heavy_alien":
			return "keth4"
		"synth_shell":
			return "unit09"
		"industrial_bot":
			return "industrial_bot"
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

	# Semantic RGB Mask Shader: Zero-bleed Hair + Skin + Outfit Trim recoloring + Proportion Morphing!
	if _body_mat != null:
		var mtex: Texture2D = load_tex(MASK_PATHS[fam]) if MASK_PATHS.has(fam) else null
		_body_mat.set_shader_parameter("use_mask", mtex != null)
		if mtex != null:
			_body_mat.set_shader_parameter("mask_tex", mtex)
		_body_mat.set_shader_parameter("face_width", fw)
		_body_mat.set_shader_parameter("face_height", fh)
		_body_mat.set_shader_parameter("shoulder_width", sw)
		_body_mat.set_shader_parameter("head_center_uv", Vector2(float(anc["cx"]) / 384.0, float(anc["eye_y"]) / 448.0))

		# Hair tinting directly on the studio portrait's native hair!
		var native_hair := str(anc["native_hair"]).to_upper()
		var hair_changed := hair_hex.to_upper() != native_hair
		_body_mat.set_shader_parameter("hair_target", Color(hair_hex))
		_body_mat.set_shader_parameter("hair_tint_strength", 0.94 if (hair_changed and fam not in ["keth4", "industrial_bot"]) else 0.0)

		# Skin tinting directly on the face/neck mask (never touches eyes or jacket!)
		var native_skin := str(anc["native_skin"]).to_upper()
		var skin_changed := skin_hex.to_upper() != native_skin
		var allow_skin := fam in ["athletic_m", "athletic_f", "androgynous", "corpulent", "silt_noir"]
		_body_mat.set_shader_parameter("skin_target", Color(skin_hex))
		_body_mat.set_shader_parameter("skin_tint_strength", 0.90 if (allow_skin and skin_changed) else 0.0)

		# Outfit cyan trim tinting
		_body_mat.set_shader_parameter("outfit_trim_target", outfit_trim)
		_body_mat.set_shader_parameter("trim_tint_strength", 0.88 if outfit_trim.to_html(false).to_upper() != "22E3FF" else 0.0)

	# Extra Cybernetic Arms (3 or 4 arms on non-Keth)
	var show_extra_arms := (morph_id == "arms_3" or morph_id == "arms_4") and fam != "keth4"
	_tex_arms.visible = show_extra_arms
	if show_extra_arms:
		_tex_arms.texture = load_tex(ACC_PATHS["extra_arms"])

	# Subtle facial hair overlay (only on organic faces!)
	var show_beard := (fam in ["athletic_m", "athletic_f", "androgynous", "corpulent", "silt_noir"]) and beard_id != "none" and BEARD_PATHS.has(beard_id)
	_tex_beard.visible = show_beard
	if show_beard:
		_tex_beard.texture = load_tex(BEARD_PATHS[beard_id])
		if _beard_mat != null:
			_beard_mat.set_shader_parameter("tint_color", Color(hair_hex))
			_beard_mat.set_shader_parameter("tint_strength", 0.92)

	# Optional Modular Hair Override: "standard" uses the crisp native studio hair seamlessly!
	# Only overlay a swap hairpiece when the player explicitly selects an alternate style AND
	# not on full-headed characters where it would double-stack awkwardly.
	var show_extra_hair := false
	if fam in ["athletic_m", "athletic_f", "androgynous"] and hairstyle != "standard" and hairstyle != "chrome_dome" and HAIR_PATHS.has(hairstyle):
		# Only overlay styles that cleanly frame over the base hair (ponytail / flowing / curly volume)
		if hairstyle in ["long_ponytail", "long_flowing", "curly_volume", "tousled_anime", "smuggler_wave", "sleek_bob", "undercut_visor", "buzz_fade"]:
			show_extra_hair = (hairstyle != "standard")
	# Keep default & native matches 100% seamless with ZERO double-hair overlap!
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

	# Modular Face Accessories (Pilot Glasses / AR Visor / Cyber-Eye / Scar / Freckles)
	if fam != "industrial_bot" and ACC_PATHS.has(face_id):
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
		_position_all((w - bw) * 0.5, -bh * 0.04, sc)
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

	# Beard anchored cleanly on the lower jaw!
	var bw := eye_span * 0.96 * fw
	var bh := 56.0 * fh
	_tex_beard.position = Vector2(base_x + (cx - bw * 0.5) * sc, base_y + (jaw_y - 6.0 * fh) * sc)
	_tex_beard.size = Vector2(bw * sc, bh * sc)

	# Eye/face details anchored precisely to measured eye_y & eye_span!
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


func _draw_expression_and_lipsync() -> void:
	if _expr_overlay == null or _last_scale <= 0.05:
		return
	var fam := _pick_base_family()
	var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["athletic_m"])
	var sc := _last_scale
	var fw := clampf(float(profile.get("face_width", 1.0)), 0.84, 1.18)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var cx := _last_base_x + float(anc["cx"]) * sc
	var eye_y := _last_base_y + float(anc["eye_y"]) * sc
	var mouth_y := _last_base_y + (float(anc["eye_y"]) + (float(anc.get("mouth_y", 150.0)) - float(anc["eye_y"])) * fh) * sc
	var eye_dx := float(anc.get("eye_span", 80.0)) * 0.28 * fw * sc
	var skin_col := Color(str(profile.get("skin_hex", str(anc["native_skin"]))))
	if fam == "unit09":
		skin_col = Color("#E4EEF7")
	elif fam == "keth4":
		skin_col = Color("#7E97B0")
	var ink := Color("#0B1220")
	var brow_col := Color(str(profile.get("hair_color_hex", "#222B3D"))).darkened(0.32)

	# Industrial bot uses glowing digital LED expressions instead of organic eyelids/mouth!
	if fam == "industrial_bot":
		if talking:
			var bars := 3 + int(absf(sin(_talk_phase)) * 4.0)
			for i in range(bars):
				var bx := cx - 18.0 * sc + float(i) * 6.0 * sc
				var bh := (4.0 + absf(sin(_talk_phase + float(i) * 0.9)) * 10.0) * sc
				_expr_overlay.draw_rect(Rect2(bx, mouth_y - bh * 0.5, 4.0 * sc, bh), Color("#22E3FF"))
		elif expression == "angry":
			_expr_overlay.draw_line(Vector2(cx - 24 * sc, eye_y - 12 * sc), Vector2(cx - 4 * sc, eye_y - 4 * sc), Color("#E63956"), 3.0 * sc)
			_expr_overlay.draw_line(Vector2(cx + 24 * sc, eye_y - 12 * sc), Vector2(cx + 4 * sc, eye_y - 4 * sc), Color("#E63956"), 3.0 * sc)
		return

	# 1. Natural Eye Blink (soft skin-matched eyelid cover + crisp dark anime lash arc)
	var face_id := str(profile.get("face_id", "sharp_smirk"))
	var eyes_covered := (face_id == "visor_shades") or (fam == "silt_noir")
	if not eyes_covered and _blink_amt > 0.15:
		var lid_h := 13.0 * sc * _blink_amt
		var lid_w := 24.0 * sc * fw
		for sx: float in [-1.0, 1.0]:
			var ex := cx + sx * eye_dx
			_expr_overlay.draw_rect(Rect2(ex - lid_w * 0.5, eye_y - lid_h * 0.55, lid_w, lid_h), skin_col)
			_expr_overlay.draw_line(
				Vector2(ex - lid_w * 0.45, eye_y + lid_h * 0.25),
				Vector2(ex + lid_w * 0.45, eye_y + lid_h * 0.25),
				ink, maxf(1.6, 2.2 * sc)
			)

	# 2. Expressive Eyebrows & Cheek Blush (for Cutscenes / Dialogues!)
	var brow_y := eye_y - 15.0 * sc * fh
	var bw := 19.0 * sc * fw
	match expression:
		"happy":
			for sx: float in [-1.0, 1.0]:
				_expr_overlay.draw_circle(Vector2(cx + sx * (eye_dx * 1.08), eye_y + 15.0 * sc), 10.0 * sc, Color(1.0, 0.42, 0.55, 0.20))
				var bx := cx + sx * eye_dx
				_expr_overlay.draw_arc(Vector2(bx, brow_y + 4.0 * sc), bw * 0.55, PI * 1.15, PI * 1.85, 10, brow_col, maxf(1.5, 2.2 * sc))
		"angry":
			for sx: float in [-1.0, 1.0]:
				var bx := cx + sx * eye_dx
				# Cover brow strip softly then draw sharp furrowed brow!
				_expr_overlay.draw_rect(Rect2(bx - bw * 0.55, brow_y - 5.0 * sc, bw * 1.1, 10.0 * sc), Color(skin_col.r, skin_col.g, skin_col.b, 0.85))
				_expr_overlay.draw_line(
					Vector2(bx - sx * bw * 0.52, brow_y + 4.5 * sc),
					Vector2(bx + sx * bw * 0.52, brow_y - 5.5 * sc),
					ink, maxf(2.0, 3.0 * sc)
				)
		"surprised":
			for sx: float in [-1.0, 1.0]:
				var bx := cx + sx * eye_dx
				_expr_overlay.draw_arc(Vector2(bx, brow_y - 2.0 * sc), bw * 0.58, PI * 1.12, PI * 1.88, 10, ink, maxf(1.8, 2.5 * sc))
		"worried":
			for sx: float in [-1.0, 1.0]:
				var bx := cx + sx * eye_dx
				_expr_overlay.draw_rect(Rect2(bx - bw * 0.55, brow_y - 5.0 * sc, bw * 1.1, 10.0 * sc), Color(skin_col.r, skin_col.g, skin_col.b, 0.82))
				_expr_overlay.draw_line(
					Vector2(bx - sx * bw * 0.50, brow_y - 4.0 * sc),
					Vector2(bx + sx * bw * 0.50, brow_y + 4.5 * sc),
					ink, maxf(1.8, 2.6 * sc)
				)

	# 3. Animated Lip-Sync Mouth & Non-Neutral Mouth Shapes!
	var draw_mouth := talking or expression in ["happy", "angry", "surprised", "worried"]
	if draw_mouth:
		var mw := 24.0 * sc * fw
		# Softly patch over the static painted mouth seam with live skin tone
		_expr_overlay.draw_rect(Rect2(cx - mw * 0.62, mouth_y - 6.0 * sc, mw * 1.24, 13.0 * sc), Color(skin_col.r, skin_col.g, skin_col.b, 0.94))
		if talking:
			var viseme := int(floorf(_talk_phase)) % 4
			var open_h := 2.0 * sc
			var open_w := mw * 0.72
			match viseme:
				0:
					open_h = 2.0 * sc
					open_w = mw * 0.65
				1:
					open_h = 8.5 * sc
					open_w = mw * 0.85
				2:
					open_h = 13.5 * sc
					open_w = mw * 0.92
				3:
					open_h = 9.5 * sc
					open_w = mw * 0.56  # O-shape viseme!
			var mrect := Rect2(cx - open_w * 0.5, mouth_y - open_h * 0.35, open_w, open_h)
			if open_h <= 3.0 * sc:
				_expr_overlay.draw_line(Vector2(mrect.position.x, mouth_y), Vector2(mrect.end.x, mouth_y), ink, maxf(1.6, 2.2 * sc))
			else:
				_expr_overlay.draw_rect(mrect, Color("#5A1F2C"))
				_expr_overlay.draw_rect(Rect2(mrect.position.x + 2.0 * sc, mrect.position.y + 1.0 * sc, maxf(1.0, mrect.size.x - 4.0 * sc), minf(3.2 * sc, mrect.size.y * 0.32)), Color("#F4F8FC"))
				_expr_overlay.draw_rect(Rect2(mrect.position.x + 3.0 * sc, mrect.end.y - 3.0 * sc, maxf(1.0, mrect.size.x - 6.0 * sc), minf(2.8 * sc, mrect.size.y * 0.28)), Color("#C95E6E"))
				_expr_overlay.draw_rect(mrect, ink, false, maxf(1.4, 2.0 * sc))
		elif expression == "happy":
			_expr_overlay.draw_arc(Vector2(cx, mouth_y - 5.0 * sc), mw * 0.50, 0.25, PI - 0.25, 12, ink, maxf(1.8, 2.4 * sc))
		elif expression == "angry":
			_expr_overlay.draw_line(Vector2(cx - mw * 0.45, mouth_y + 2.0 * sc), Vector2(cx + mw * 0.45, mouth_y + 2.0 * sc), ink, maxf(1.8, 2.6 * sc))
		elif expression == "surprised":
			_expr_overlay.draw_circle(Vector2(cx, mouth_y + 2.0 * sc), 6.2 * sc, Color("#5A1F2C"))
			_expr_overlay.draw_arc(Vector2(cx, mouth_y + 2.0 * sc), 6.2 * sc, 0.0, TAU, 16, ink, maxf(1.5, 2.0 * sc))
		elif expression == "worried":
			_expr_overlay.draw_arc(Vector2(cx, mouth_y + 9.0 * sc), mw * 0.44, PI * 1.18, PI * 1.82, 10, ink, maxf(1.6, 2.2 * sc))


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
			draw_texture_rect(wtex, Rect2(p1 - Vector2(16, 16), Vector2(32, 32)), false)
			draw_string(font, Vector2(p1.x - 9, sy + 72), "1x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8AA1BC"))
			draw_texture_rect(wtex, Rect2(p3 - Vector2(28, 28), Vector2(56, 56)), false)
			draw_string(font, Vector2(p3.x - 9, sy + 72), "3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#22E3FF"))


static func draw_topdown_wusel(canvas: CanvasItem, pos: Vector2, scale_f: float, prof: Dictionary) -> void:
	var wtex := get_wusel_texture_for_profile(prof)
	var is_corp := str(prof.get("body_type_id", "")) == "corpulent"
	var sz := (42.0 if is_corp else 34.0) * scale_f
	if wtex != null:
		canvas.draw_circle(pos + Vector2(0, sz * 0.14), sz * 0.38, Color(0, 0, 0, 0.32))
		var mod := Color.WHITE
		if str(prof.get("role", "")) == "passenger" and prof.has("outfit_trim_hex"):
			mod = Color.WHITE.lerp(Color(str(prof["outfit_trim_hex"])), 0.18)
		canvas.draw_texture_rect(wtex, Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, mod)
		return
	var s := 11.0 * scale_f
	canvas.draw_circle(pos, s * 0.7, Color(str(prof.get("hair_color_hex", "#22E3FF"))))
