class_name PortraitRenderer
extends Control
## Procedural Clean Neo-Anime Portrait & 4-Layer Top-Down Wusel-Sprite renderer.
## Visually reflects Species, Body Type (incl. Synthetic Shell & Industrial Bot),
## Hairstyle, Hair Color, Face/Visor, Outfit Trim, and 2/3/4 Arms live without requiring
## hundreds of hand-drawn permutations.

@export var show_wusel_preview: bool = true
@export var compact_card_mode: bool = false

var profile: Dictionary = {}


func set_profile(p: Dictionary) -> void:
	profile = p.duplicate(true)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 4.0 or h <= 4.0:
		return

	var bg := Color("#0B1324")
	var frame := Color("#22E3FF")
	draw_rect(Rect2(Vector2.ZERO, size), bg)

	# Subtle concentric sci-fi halo behind character (matching locked Style C)
	var cx := w * 0.5
	var cy := h * (0.42 if show_wusel_preview and not compact_card_mode else 0.52)
	var radius := minf(w, h) * (0.34 if not compact_card_mode else 0.44)
	draw_arc(Vector2(cx, cy), radius, 0.0, TAU, 48, Color(0.13, 0.89, 1.0, 0.22), 1.5)
	draw_arc(Vector2(cx, cy), radius * 0.78, 0.2, TAU - 0.5, 40, Color(1.0, 0.24, 0.54, 0.18), 1.0)

	_draw_neo_anime_portrait(Vector2(cx, cy), radius)

	if show_wusel_preview and not compact_card_mode:
		# Bottom strip showing 1x and 3x Top-Down Wusel readability side-by-side
		var strip_y := h - 86.0
		draw_rect(Rect2(8, strip_y, w - 16, 78), Color(0.06, 0.1, 0.18, 0.92))
		draw_rect(Rect2(8, strip_y, w - 16, 78), Color("#2A4163"), false, 1.0)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(18, strip_y + 18), "WUSEL-SPRITE VORSCHAU (1x DECK / 3x DETAIL)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8AA1BC"))
		draw_topdown_wusel(self, Vector2(w * 0.34, strip_y + 48), 1.0, profile)
		draw_string(font, Vector2(w * 0.34 - 10, strip_y + 72), "1x", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8AA1BC"))
		draw_topdown_wusel(self, Vector2(w * 0.66, strip_y + 48), 2.1, profile)
		draw_string(font, Vector2(w * 0.66 - 10, strip_y + 72), "3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#22E3FF"))

	draw_rect(Rect2(Vector2.ZERO, size), Color(frame.r, frame.g, frame.b, 0.45), false, 1.5)


func _draw_neo_anime_portrait(center: Vector2, r: float) -> void:
	var skin := Color(str(profile.get("skin_hex", "#F4D4BC")))
	var hair := Color(str(profile.get("hair_color_hex", "#38C6FF")))
	var outfit := Color(str(profile.get("outfit_primary_hex", "#DCE6F0")))
	var trim := Color(str(profile.get("outfit_trim_hex", "#22E3FF")))
	var body_type := str(profile.get("body_type_id", "androgynous"))
	var hairstyle := str(profile.get("hairstyle_id", "tousled_anime"))
	var face_id := str(profile.get("face_id", "sharp_smirk"))
	var morph_id := str(profile.get("morphology_id", "arms_2"))
	var arm_count := 4 if morph_id == "arms_4" else (3 if morph_id == "arms_3" else 2)
	var outline := Color("#0B1220")

	var shoulder_w := r * (0.95 if body_type == "heavy_alien" else (0.78 if body_type == "type_a" else 0.70))
	var torso_top := center + Vector2(0, r * 0.20)
	var torso_h := r * 0.85

	# Extra lower arms (3 or 4 arms) behind torso so morphology is immediately visible!
	if arm_count >= 3:
		var lower_l := PackedVector2Array([
			torso_top + Vector2(-shoulder_w * 0.65, torso_h * 0.28),
			torso_top + Vector2(-shoulder_w * 1.12, torso_h * 0.56),
			torso_top + Vector2(-shoulder_w * 0.96, torso_h * 0.86),
			torso_top + Vector2(-shoulder_w * 0.52, torso_h * 0.62),
		])
		draw_colored_polygon(lower_l, skin.darkened(0.08))
		draw_polyline(lower_l, outline, 2.0)
	if arm_count >= 4:
		var lower_r := PackedVector2Array([
			torso_top + Vector2(shoulder_w * 0.65, torso_h * 0.28),
			torso_top + Vector2(shoulder_w * 1.12, torso_h * 0.56),
			torso_top + Vector2(shoulder_w * 0.96, torso_h * 0.86),
			torso_top + Vector2(shoulder_w * 0.52, torso_h * 0.62),
		])
		draw_colored_polygon(lower_r, skin.darkened(0.08))
		draw_polyline(lower_r, outline, 2.0)

	# Upper Torso / Jacket / Synthetic Shell
	var is_synth := body_type == "synth_shell"
	var is_ind_bot := body_type == "industrial_bot"
	var torso_poly := PackedVector2Array([
		torso_top + Vector2(-shoulder_w, torso_h * 0.12),
		torso_top + Vector2(-shoulder_w * 0.35, -torso_h * 0.04),
		torso_top + Vector2(shoulder_w * 0.35, -torso_h * 0.04),
		torso_top + Vector2(shoulder_w, torso_h * 0.12),
		torso_top + Vector2(shoulder_w * 0.82, torso_h),
		torso_top + Vector2(-shoulder_w * 0.82, torso_h),
	])
	if is_synth:
		# Sleek synthetic humanoid chassis: pale synth-skin + tasteful armor & technical seams
		draw_colored_polygon(torso_poly, skin)
		var chest_plate := PackedVector2Array([
			torso_top + Vector2(-shoulder_w * 0.55, torso_h * 0.10),
			torso_top + Vector2(shoulder_w * 0.55, torso_h * 0.10),
			torso_top + Vector2(shoulder_w * 0.44, torso_h * 0.66),
			torso_top + Vector2(-shoulder_w * 0.44, torso_h * 0.66),
		])
		draw_colored_polygon(chest_plate, outfit)
		draw_polyline(chest_plate, outline, 1.8)
		# Cybernetic technical seam lines & glowing neck/collarband port
		draw_line(torso_top + Vector2(-shoulder_w * 0.58, torso_h * 0.12), torso_top + Vector2(-shoulder_w * 0.72, torso_h * 0.85), Color("#253752"), 2.0)
		draw_line(torso_top + Vector2(shoulder_w * 0.58, torso_h * 0.12), torso_top + Vector2(shoulder_w * 0.72, torso_h * 0.85), Color("#253752"), 2.0)
		draw_circle(torso_top + Vector2(0, torso_h * 0.32), r * 0.09, trim)
	elif is_ind_bot:
		draw_colored_polygon(torso_poly, Color("#334763"))
		draw_rect(Rect2(torso_top + Vector2(-shoulder_w * 0.45, torso_h * 0.18), Vector2(shoulder_w * 0.9, torso_h * 0.45)), outfit)
		draw_circle(torso_top + Vector2(0, torso_h * 0.40), r * 0.11, trim)
	else:
		# Clean Neo-Anime pilot jacket (dark inner shirt + crisp cropped jacket + neon collar trim)
		draw_colored_polygon(torso_poly, outfit)
		var inner_shirt := PackedVector2Array([
			torso_top + Vector2(-shoulder_w * 0.28, -torso_h * 0.02),
			torso_top + Vector2(shoulder_w * 0.28, -torso_h * 0.02),
			torso_top + Vector2(shoulder_w * 0.22, torso_h),
			torso_top + Vector2(-shoulder_w * 0.22, torso_h),
		])
		draw_colored_polygon(inner_shirt, Color("#172336"))
		# Glowing jacket collar & shoulder trim
		draw_line(torso_top + Vector2(-shoulder_w * 0.35, -torso_h * 0.04), torso_top + Vector2(-shoulder_w * 0.24, torso_h * 0.42), trim, 3.0)
		draw_line(torso_top + Vector2(shoulder_w * 0.35, -torso_h * 0.04), torso_top + Vector2(shoulder_w * 0.24, torso_h * 0.42), trim, 3.0)
	draw_polyline(torso_poly, outline, 2.0)

	# Neck
	var head_c := center + Vector2(0, -r * 0.22)
	var head_r := r * 0.38
	draw_rect(Rect2(head_c + Vector2(-head_r * 0.26, head_r * 0.72), Vector2(head_r * 0.52, head_r * 0.55)), skin.darkened(0.08))

	# Back Hair Layer (for bob / long ponytail / tousled)
	if not is_ind_bot and hairstyle != "chrome_dome":
		if hairstyle == "sleek_bob":
			draw_circle(head_c + Vector2(0, head_r * 0.05), head_r * 1.18, hair.darkened(0.15))
		elif hairstyle == "long_ponytail":
			var tail := PackedVector2Array([
				head_c + Vector2(head_r * 0.4, -head_r * 0.4),
				head_c + Vector2(head_r * 1.35, head_r * 0.3),
				head_c + Vector2(head_r * 1.05, head_r * 1.55),
				head_c + Vector2(head_r * 0.55, head_r * 0.8),
			])
			draw_colored_polygon(tail, hair.darkened(0.15))
		elif hairstyle == "tousled_anime":
			draw_circle(head_c + Vector2(0, -head_r * 0.05), head_r * 1.16, hair.darkened(0.18))

	# Head
	if is_ind_bot:
		var bot_head := Rect2(head_c - Vector2(head_r * 0.9, head_r * 0.85), Vector2(head_r * 1.8, head_r * 1.7))
		draw_rect(bot_head, outfit)
		draw_rect(bot_head, outline, false, 2.0)
		draw_rect(Rect2(head_c + Vector2(-head_r * 0.65, -head_r * 0.22), Vector2(head_r * 1.3, head_r * 0.42)), Color("#0B1220"))
		draw_circle(head_c + Vector2(-head_r * 0.28, 0), head_r * 0.14, trim)
		draw_circle(head_c + Vector2(head_r * 0.28, 0), head_r * 0.14, trim)
		return

	# Clean Neo-Anime head & chin contour
	draw_circle(head_c, head_r * 0.94, skin)
	var jaw := PackedVector2Array([
		head_c + Vector2(-head_r * 0.82, head_r * 0.15),
		head_c + Vector2(-head_r * 0.48, head_r * 0.84),
		head_c + Vector2(0, head_r * 1.02),
		head_c + Vector2(head_r * 0.48, head_r * 0.84),
		head_c + Vector2(head_r * 0.82, head_r * 0.15),
	])
	draw_colored_polygon(jaw, skin)

	# Eyes & Face Preset
	var eye_y := head_c.y + head_r * 0.08
	var eye_dx := head_r * 0.34
	var eye_col := trim if is_synth else hair.lightened(0.15)
	if face_id == "visor_shades" or hairstyle == "undercut_visor":
		var v_col := Color("#FF3E8A") if face_id == "visor_shades" else trim
		draw_rect(Rect2(head_c.x - head_r * 0.72, eye_y - head_r * 0.18, head_r * 1.44, head_r * 0.36), Color(v_col.r, v_col.g, v_col.b, 0.85))
		draw_rect(Rect2(head_c.x - head_r * 0.72, eye_y - head_r * 0.18, head_r * 1.44, head_r * 0.36), outline, false, 1.5)
	else:
		# Crisp anime eyes
		for side in [-1.0, 1.0]:
			var ec := Vector2(head_c.x + side * eye_dx, eye_y)
			draw_circle(ec, head_r * 0.15, Color("#FFFFFF"))
			draw_circle(ec, head_r * 0.10, Color("#FF3E8A") if (face_id == "cyber_eye" and side > 0) else eye_col)
			draw_circle(ec, head_r * 0.05, outline)
			draw_line(ec + Vector2(-head_r * 0.18, -head_r * 0.16), ec + Vector2(head_r * 0.18, -head_r * 0.14), outline, 2.0)

	# Mouth (smirk vs calm)
	var mouth_y := head_c.y + head_r * 0.58
	if face_id == "sharp_smirk":
		draw_line(Vector2(head_c.x - head_r * 0.18, mouth_y), Vector2(head_c.x + head_r * 0.22, mouth_y - head_r * 0.07), outline, 1.8)
	else:
		draw_line(Vector2(head_c.x - head_r * 0.16, mouth_y), Vector2(head_c.x + head_r * 0.16, mouth_y), outline, 1.8)

	# Front Hair Bangs (distinct silhouettes matching Style C & E!)
	if hairstyle != "chrome_dome":
		var bangs := PackedVector2Array([
			head_c + Vector2(-head_r * 1.05, -head_r * 0.10),
			head_c + Vector2(-head_r * 0.88, -head_r * 0.92),
			head_c + Vector2(-head_r * 0.20, -head_r * 1.18),
			head_c + Vector2(head_r * 0.55, -head_r * 1.05),
			head_c + Vector2(head_r * 1.05, -head_r * 0.15),
			head_c + Vector2(head_r * 0.65, -head_r * 0.35),
			head_c + Vector2(head_r * 0.28, -head_r * 0.08),
			head_c + Vector2(0.0, -head_r * 0.35),
			head_c + Vector2(-head_r * 0.38, -head_r * 0.05),
			head_c + Vector2(-head_r * 0.72, -head_r * 0.35),
		])
		draw_colored_polygon(bangs, hair)
		draw_polyline(bangs, outline, 1.8)

	# Slim comms headset mic
	draw_line(head_c + Vector2(head_r * 0.88, head_r * 0.15), head_c + Vector2(head_r * 0.32, head_r * 0.55), Color("#253752"), 2.0)
	draw_circle(head_c + Vector2(head_r * 0.30, head_r * 0.56), head_r * 0.06, trim)


static func draw_topdown_wusel(canvas: CanvasItem, pos: Vector2, scale_f: float, prof: Dictionary) -> void:
	## Reusable 4-layer Top-Down Wusel sprite renderer so every crew member & NPC
	## looks immediately recognizable on the ship deck (matching Style E!).
	var s := 11.0 * scale_f
	var skin := Color(str(prof.get("skin_hex", "#F4D4BC")))
	var hair := Color(str(prof.get("hair_color_hex", "#38C6FF")))
	var outfit := Color(str(prof.get("outfit_primary_hex", "#DCE6F0")))
	var trim := Color(str(prof.get("outfit_trim_hex", "#22E3FF")))
	var body_type := str(prof.get("body_type_id", "androgynous"))
	var morph_id := str(prof.get("morphology_id", "arms_2"))
	var face_id := str(prof.get("face_id", "sharp_smirk"))
	var hairstyle := str(prof.get("hairstyle_id", "tousled_anime"))
	var outline := Color("#0B1220")

	# Soft ground shadow
	canvas.draw_circle(pos + Vector2(0, s * 0.25), s * 0.95, Color(0, 0, 0, 0.32))

	# Layer 1: Extra Arms (immediately readable 3- or 4-arm silhouette!)
	if morph_id == "arms_4" or morph_id == "arms_3":
		canvas.draw_circle(pos + Vector2(-s * 0.95, s * 0.15), s * 0.30, skin)
		canvas.draw_arc(pos + Vector2(-s * 0.95, s * 0.15), s * 0.30, 0, TAU, 12, outline, 1.2)
	if morph_id == "arms_4":
		canvas.draw_circle(pos + Vector2(s * 0.95, s * 0.15), s * 0.30, skin)
		canvas.draw_arc(pos + Vector2(s * 0.95, s * 0.15), s * 0.30, 0, TAU, 12, outline, 1.2)

	# Layer 2: Shoulders / Jacket / GitS Spine Port
	var sh_rect := Rect2(pos + Vector2(-s * 0.78, -s * 0.32), Vector2(s * 1.56, s * 0.76))
	canvas.draw_rect(sh_rect, outfit)
	canvas.draw_rect(sh_rect, outline, false, 1.4)
	# Shoulder accent stripes
	canvas.draw_rect(Rect2(pos + Vector2(-s * 0.76, -s * 0.26), Vector2(s * 0.28, s * 0.62)), trim)
	canvas.draw_rect(Rect2(pos + Vector2(s * 0.48, -s * 0.26), Vector2(s * 0.28, s * 0.62)), trim)

	if body_type == "synth_shell":
		# Signature glowing cyan spine/neck port (instantly identifies synthetic android!)
		canvas.draw_circle(pos + Vector2(0, s * 0.15), s * 0.28, Color("#0B1220"))
		canvas.draw_circle(pos + Vector2(0, s * 0.15), s * 0.18, trim)

	# Layer 3: Head + Layer 4: Signature Hair / Visor
	var head_p := pos + Vector2(0, -s * 0.22)
	if body_type == "industrial_bot":
		var hr := Rect2(head_p - Vector2(s * 0.48, s * 0.45), Vector2(s * 0.96, s * 0.9))
		canvas.draw_rect(hr, outfit)
		canvas.draw_rect(hr, outline, false, 1.4)
		canvas.draw_rect(Rect2(head_p + Vector2(-s * 0.32, -s * 0.1), Vector2(s * 0.64, s * 0.22)), trim)
	else:
		canvas.draw_circle(head_p, s * 0.56, skin)
		if hairstyle != "chrome_dome":
			canvas.draw_circle(head_p + Vector2(0, -s * 0.08), s * 0.58, hair)
			canvas.draw_arc(head_p + Vector2(0, -s * 0.08), s * 0.58, 0, TAU, 16, outline, 1.3)
		else:
			canvas.draw_arc(head_p, s * 0.56, 0, TAU, 16, outline, 1.3)
		if face_id == "visor_shades" or hairstyle == "undercut_visor":
			canvas.draw_rect(Rect2(head_p + Vector2(-s * 0.42, s * 0.18), Vector2(s * 0.84, s * 0.20)), Color("#FF3E8A"))
