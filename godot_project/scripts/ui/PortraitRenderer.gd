class_name PortraitRenderer
extends Control
## Modular Neo-Anime Paperdoll Portrait & Top-Down Wusel Sprite Compositor (v2).
## Supports live facial & body proportion sculpting (Face Width, Face Length, Shoulder Width),
## 8 diverse skin tones, 10 natural & Neo-Anime hair colors, 9 authentic hairstyles,
## 5 facial hair styles (stubble, full beard, goatee, mustache), 7 face details
## (glasses, scar, freckles, AR visor, cyber-eye, headset), and 3/4-arm cyber harness!

@export var show_wusel_preview: bool = true
@export var compact_card_mode: bool = false

const TINT_SHADER_PATH := "res://assets/shaders/paperdoll_tint.gdshader"
const MORPH_SHADER_PATH := "res://assets/shaders/paperdoll_skin_outfit.gdshader"

const BASE_PATHS := {
	"nova_bald": "res://assets/portraits/bases/body_nova_bald.png",
	"nova_full": "res://assets/portraits/bases/body_nova_full.png",
	"smuggler_bald": "res://assets/portraits/bases/body_smuggler_bald.png",
	"unit09_bald": "res://assets/portraits/bases/body_unit09_bald.png",
	"unit09_full": "res://assets/portraits/bases/body_unit09_full.png",
	"keth4_full": "res://assets/portraits/bases/body_keth4_full.png",
	"silt_bald": "res://assets/portraits/bases/body_silt_bald.png",
	"silt_full": "res://assets/portraits/bases/body_silt_full.png",
	"industrial_bot": "res://assets/portraits/bases/body_industrial_bot.png",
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
	"headset": "res://assets/portraits/layers/acc_headset.png",
	"extra_arms": "res://assets/portraits/layers/acc_extra_arms.png",
}

const WUSEL_PATHS := {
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

const HEAD_ANCHORS := {
	"nova": {"cx": 196.0, "eye_y": 100.0, "hair_y": 8.0, "hair_s": 0.90, "arms_y": 178.0},
	"smuggler": {"cx": 206.0, "eye_y": 104.0, "hair_y": 12.0, "hair_s": 0.88, "arms_y": 186.0},
	"unit09": {"cx": 194.0, "eye_y": 96.0, "hair_y": 4.0, "hair_s": 0.88, "arms_y": 184.0},
	"keth4": {"cx": 190.0, "eye_y": 84.0, "hair_y": 0.0, "hair_s": 0.92, "arms_y": 180.0},
	"silt": {"cx": 206.0, "eye_y": 106.0, "hair_y": 12.0, "hair_s": 0.88, "arms_y": 186.0},
	"industrial_bot": {"cx": 192.0, "eye_y": 132.0, "hair_y": 12.0, "hair_s": 0.85, "arms_y": 190.0},
}

static var _tex_cache: Dictionary = {}
static var _tint_shader: Shader
static var _morph_shader: Shader

var profile: Dictionary = {}
var _stage: Control
var _tex_arms: TextureRect
var _tex_body: TextureRect
var _tex_beard: TextureRect
var _tex_acc_face: TextureRect
var _tex_hair: TextureRect
var _tex_acc_headset: TextureRect
var _body_mat: ShaderMaterial
var _hair_mat: ShaderMaterial
var _beard_mat: ShaderMaterial
var _anim_t: float = 0.0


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
	var body_type := str(prof.get("body_type_id", "androgynous"))
	var sp_id := str(prof.get("species_id", "human"))
	var face_id := str(prof.get("face_id", "sharp_smirk"))
	var morph := str(prof.get("morphology_id", "arms_2"))
	if body_type == "industrial_bot":
		return load_tex(WUSEL_PATHS["bot_pilot"])
	if body_type == "synth_shell" or sp_id == "autonomous_robot":
		return load_tex(WUSEL_PATHS["unit09"])
	if body_type == "heavy_alien" or sp_id == "keth_hauler" or morph == "arms_4":
		return load_tex(WUSEL_PATHS["keth4"])
	if body_type == "smuggler_rogue":
		return load_tex(WUSEL_PATHS["passenger_neutral"])
	if sp_id == "silt_chameleon" or face_id == "visor_shades":
		return load_tex(WUSEL_PATHS["rogue"])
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

	_tex_acc_headset = _make_layer_rect()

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


func _process(delta: float) -> void:
	if not compact_card_mode and visible:
		_anim_t += delta
		queue_redraw()


func _pick_base_family() -> String:
	var body_type := str(profile.get("body_type_id", "androgynous"))
	var sp_id := str(profile.get("species_id", "human"))
	if body_type == "industrial_bot":
		return "industrial_bot"
	if body_type == "synth_shell" or sp_id == "autonomous_robot":
		return "unit09"
	if body_type == "heavy_alien" or sp_id == "keth_hauler":
		return "keth4"
	if body_type == "smuggler_rogue" or body_type == "type_a":
		return "smuggler"
	if sp_id == "silt_chameleon":
		return "silt"
	return "nova"


func _refresh_layers() -> void:
	if _tex_body == null:
		return
	var fam := _pick_base_family()
	var hairstyle := str(profile.get("hairstyle_id", "tousled_anime"))
	var hair_hex := str(profile.get("hair_color_hex", "#38C6FF"))
	var beard_id := str(profile.get("facial_hair_id", "none"))
	var face_id := str(profile.get("face_id", "sharp_smirk"))
	var morph_id := str(profile.get("morphology_id", "arms_2"))
	var skin_hex := str(profile.get("skin_hex", "#F4D4BC"))
	var outfit_trim := Color(str(profile.get("outfit_trim_hex", "#22E3FF")))

	var fw := clampf(float(profile.get("face_width", 1.0)), 0.82, 1.20)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var sw := clampf(float(profile.get("shoulder_width", 1.0)), 0.85, 1.20)

	var use_modular_hair := (fam != "industrial_bot") and (hairstyle != "chrome_dome")
	var base_key := fam + "_bald"
	if fam == "keth4":
		base_key = "keth4_full"
	elif fam == "industrial_bot":
		base_key = "industrial_bot"
	elif fam == "nova" and hairstyle == "tousled_anime" and hair_hex.to_upper() == "#38C6FF" and beard_id == "none":
		base_key = "nova_full"
		use_modular_hair = false
	elif fam == "unit09" and hairstyle == "sleek_bob" and hair_hex.to_upper() == "#E6F0FA" and beard_id == "none":
		base_key = "unit09_full"
		use_modular_hair = false

	_tex_body.texture = load_tex(BASE_PATHS.get(base_key, BASE_PATHS["nova_full"]))

	# Live Facial/Body Morphing + Skin Tone + Outfit Trim Shader!
	if _body_mat != null:
		var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["nova"])
		_body_mat.set_shader_parameter("face_width", fw)
		_body_mat.set_shader_parameter("face_height", fh)
		_body_mat.set_shader_parameter("shoulder_width", sw)
		_body_mat.set_shader_parameter("head_center_uv", Vector2(float(anc["cx"]) / 384.0, float(anc["eye_y"]) / 448.0))
		var allow_skin_tint := fam in ["nova", "smuggler", "silt"]
		var is_default_skin := skin_hex.to_upper() == "#F4D4BC"
		_body_mat.set_shader_parameter("skin_target", Color(skin_hex))
		_body_mat.set_shader_parameter("skin_tint_strength", 0.0 if (not allow_skin_tint or is_default_skin) else 0.92)
		_body_mat.set_shader_parameter("outfit_trim_target", outfit_trim)
		_body_mat.set_shader_parameter("trim_tint_strength", 0.85 if outfit_trim.to_html(false).to_upper() != "22E3FF" else 0.0)

	# Extra Cybernetic Arms (3 or 4 arms on non-Keth)
	var show_extra_arms := (morph_id == "arms_3" or morph_id == "arms_4") and fam != "keth4"
	_tex_arms.visible = show_extra_arms
	if show_extra_arms:
		_tex_arms.texture = load_tex(ACC_PATHS["extra_arms"])

	# Facial Hair (tinted live to match chosen hair color!)
	var show_beard := (fam != "industrial_bot" and beard_id != "none" and BEARD_PATHS.has(beard_id))
	_tex_beard.visible = show_beard
	if show_beard:
		_tex_beard.texture = load_tex(BEARD_PATHS[beard_id])
		if _beard_mat != null:
			_beard_mat.set_shader_parameter("tint_color", Color(hair_hex))
			_beard_mat.set_shader_parameter("tint_strength", 0.95)

	# Modular Hair Layer
	_tex_hair.visible = use_modular_hair and HAIR_PATHS.has(hairstyle)
	if _tex_hair.visible:
		_tex_hair.texture = load_tex(HAIR_PATHS[hairstyle])
		if _hair_mat != null:
			_hair_mat.set_shader_parameter("tint_color", Color(hair_hex))
			_hair_mat.set_shader_parameter("tint_strength", 1.0)

	# Modular Face Details (AR Visor / Pilot Glasses / Cyber-Eye / Scar / Freckles)
	if fam != "industrial_bot" and ACC_PATHS.has(face_id):
		_tex_acc_face.visible = true
		_tex_acc_face.texture = load_tex(ACC_PATHS[face_id])
	elif fam != "industrial_bot" and hairstyle == "undercut_visor":
		_tex_acc_face.visible = true
		_tex_acc_face.texture = load_tex(ACC_PATHS["visor_shades"])
	else:
		_tex_acc_face.visible = false

	var show_headset := (fam != "industrial_bot" and fam != "keth4" and base_key != "nova_full" and face_id != "visor_shades" and face_id != "pilot_glasses")
	_tex_acc_headset.visible = show_headset and not compact_card_mode
	if _tex_acc_headset.visible:
		_tex_acc_headset.texture = load_tex(ACC_PATHS["headset"])

	_layout_layers()


func _layout_layers() -> void:
	if _tex_body == null:
		return
	var w := size.x
	var h := size.y
	if w <= 8.0 or h <= 8.0:
		return

	var strip_h := 88.0 if (show_wusel_preview and not compact_card_mode) else 0.0
	var avail_h := maxf(32.0, h - strip_h - 8.0)
	var avail_w := maxf(32.0, w - 12.0)

	var sc := minf(avail_w / 384.0, avail_h / 448.0)
	if compact_card_mode:
		sc = maxf(w / 240.0, h / 240.0)
		var bw := 384.0 * sc
		var bh := 448.0 * sc
		_position_all((w - bw) * 0.5, -bh * 0.04, sc)
		return

	var body_w := 384.0 * sc
	var body_h := 448.0 * sc
	_position_all((w - body_w) * 0.5, (h - strip_h) - body_h, sc)


func _position_all(base_x: float, base_y: float, sc: float) -> void:
	var fam := _pick_base_family()
	var anc: Dictionary = HEAD_ANCHORS.get(fam, HEAD_ANCHORS["nova"])
	var cx := float(anc["cx"])
	var eye_y := float(anc["eye_y"])
	var hair_y := float(anc["hair_y"])
	var hair_s := float(anc["hair_s"])
	var arms_y := float(anc["arms_y"])
	var hairstyle := str(profile.get("hairstyle_id", "tousled_anime"))
	var face_id := str(profile.get("face_id", "sharp_smirk"))

	var fw := clampf(float(profile.get("face_width", 1.0)), 0.82, 1.20)
	var fh := clampf(float(profile.get("face_height", 1.0)), 0.88, 1.14)
	var sw := clampf(float(profile.get("shoulder_width", 1.0)), 0.85, 1.20)

	_tex_body.position = Vector2(base_x, base_y)
	_tex_body.size = Vector2(384.0 * sc, 448.0 * sc)

	var arms_w := 432.0 * sw
	_tex_arms.position = Vector2(base_x + (192.0 - arms_w * 0.5) * sc, base_y + (arms_y + 16.0) * sc)
	_tex_arms.size = Vector2(arms_w * sc, 290.0 * sc)

	# Hair tracks face_width & face_height live!
	var is_pony := hairstyle == "long_ponytail"
	var h_w := (196.0 if is_pony else 166.0) * hair_s * fw
	var h_h := (196.0 if is_pony else 166.0) * hair_s * fh
	var hx := cx - h_w * 0.5 + (14.0 if is_pony else 0.0)
	var hy := maxf(-6.0, hair_y - (8.0 if is_pony else 0.0) - (fh - 1.0) * 18.0)
	_tex_hair.position = Vector2(base_x + hx * sc, base_y + hy * sc)
	_tex_hair.size = Vector2(h_w * sc, h_h * sc)

	# Beard tracks lower jaw width & height!
	var bw := 76.0 * fw
	var bh := 56.0 * fh
	_tex_beard.position = Vector2(base_x + (cx - bw * 0.5) * sc, base_y + (eye_y + 6.0 * fh) * sc)
	_tex_beard.size = Vector2(bw * sc, bh * sc)

	# Face extras track eyes cleanly!
	if face_id == "visor_shades" or hairstyle == "undercut_visor":
		var vw := 88.0 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - vw * 0.5) * sc, base_y + (eye_y - 22.0) * sc)
		_tex_acc_face.size = Vector2(vw * sc, 52.0 * fh * sc)
	elif face_id == "pilot_glasses":
		var gw := 80.0 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - gw * 0.5) * sc, base_y + (eye_y - 20.0) * sc)
		_tex_acc_face.size = Vector2(gw * sc, 50.0 * fh * sc)
	elif face_id == "scar" or face_id == "freckles":
		var dw := 78.0 * fw
		_tex_acc_face.position = Vector2(base_x + (cx - dw * 0.5) * sc, base_y + (eye_y - 18.0) * sc)
		_tex_acc_face.size = Vector2(dw * sc, 54.0 * fh * sc)
	else:
		_tex_acc_face.position = Vector2(base_x + (cx + 2.0 * fw) * sc, base_y + (eye_y - 12.0) * sc)
		_tex_acc_face.size = Vector2(30.0 * sc, 24.0 * sc)

	_tex_acc_headset.position = Vector2(base_x + (cx + 4.0 * fw) * sc, base_y + (eye_y - 6.0) * sc)
	_tex_acc_headset.size = Vector2(58.0 * sc, 48.0 * sc)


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
	var strip_h := 88.0 if show_wusel_preview else 0.0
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
		draw_string(font, Vector2(18, sy + 18), "TOP-DOWN WUSEL-SPRITE  (1x DECK  /  3x DETAIL)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7EA6C9"))
		var wtex := get_wusel_texture_for_profile(profile)
		if wtex != null:
			var p1 := Vector2(w * 0.33, sy + 48.0)
			var p3 := Vector2(w * 0.67, sy + 48.0)
			draw_texture_rect(wtex, Rect2(p1 - Vector2(16, 16), Vector2(32, 32)), false)
			draw_string(font, Vector2(p1.x - 9, sy + 76), "1x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8AA1BC"))
			draw_texture_rect(wtex, Rect2(p3 - Vector2(28, 28), Vector2(56, 56)), false)
			draw_string(font, Vector2(p3.x - 9, sy + 76), "3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#22E3FF"))


static func draw_topdown_wusel(canvas: CanvasItem, pos: Vector2, scale_f: float, prof: Dictionary) -> void:
	var wtex := get_wusel_texture_for_profile(prof)
	var sz := 34.0 * scale_f
	if wtex != null:
		canvas.draw_circle(pos + Vector2(0, sz * 0.14), sz * 0.36, Color(0, 0, 0, 0.32))
		var mod := Color.WHITE
		if str(prof.get("role", "")) == "passenger" and prof.has("outfit_trim_hex"):
			mod = Color.WHITE.lerp(Color(str(prof["outfit_trim_hex"])), 0.18)
		canvas.draw_texture_rect(wtex, Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, mod)
		return
	var s := 11.0 * scale_f
	canvas.draw_circle(pos, s * 0.7, Color(str(prof.get("hair_color_hex", "#22E3FF"))))
