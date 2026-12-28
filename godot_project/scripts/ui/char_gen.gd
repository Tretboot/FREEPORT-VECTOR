extends Control
## Interactive Clean Neo-Anime Character Creator v2 (Locked Style C & Style E!).
## Full Deep Individualization:
##   - Live Facial & Body Morphing Sliders (Face Width, Face Length, Shoulder Width!)
##   - 8 Diverse Skin Tones, 10 Natural & Neo-Anime Hair Colors, 9 Authentic Hairstyles
##   - 5 Facial Hair Styles (Stubble, Full Beard, Goatee, Mustache), 7 Face Details (Glasses, Scar, Freckles, Visor, Cyber-Eye)
##   - Classic Frontier Smuggler Preset + Capt. Nova + Unit-09 + Keth-4 + Silt + Random
##   - Starter Ship Selector (MV Kestrel-7 / FV Albatros-Mk.IV / SC Dart-9)!

const DECK_SCENE_PATH := "res://scenes/world/deck_and_flight.tscn"

var _profile: Dictionary = {}
var _portrait: PortraitRenderer
var _name_edit: LineEdit
var _custom_nom_edit: LineEdit
var _custom_dat_edit: LineEdit
var _custom_box: HBoxContainer
var _pronoun_sample_lbl: Label
var _species_tagline_lbl: Label
var _arm_warn_lbl: Label
var _points_left_lbl: Label
var _stats_summary_lbl: Label
var _cw_cap_meter: SegmentedMeter
var _cw_cap_lbl: Label
var _robot_switch_btn: Button

var _sl_face_w: HSlider
var _sl_face_h: HSlider
var _sl_shoulder_w: HSlider
var _morph_val_lbl: Label

var _species_btns: Dictionary = {}
var _body_btns: Dictionary = {}
var _pronoun_btns: Dictionary = {}
var _voice_btns: Dictionary = {}
var _arm_btns: Dictionary = {}
var _hair_style_btns: Dictionary = {}
var _hair_color_btns: Dictionary = {}
var _skin_btns: Dictionary = {}
var _beard_btns: Dictionary = {}
var _face_btns: Dictionary = {}
var _outfit_btns: Dictionary = {}
var _ship_btns: Dictionary = {}
var _skill_val_lbls: Dictionary = {}
var _skill_meters: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	theme = UiThemeFactory.build_global_theme()
	_profile = GameState.captain.duplicate(true)
	_build_ui()
	if QaCapture.cli_preset == "robot":
		_apply_preset_robot()
	elif QaCapture.cli_preset == "keth":
		_apply_preset_keth()
	elif QaCapture.cli_preset == "smuggler":
		_apply_preset_smuggler()
	elif QaCapture.cli_preset == "silt_morph":
		_apply_preset_nova()
		_profile["species_id"] = "silt_chameleon"
		_profile["body_type_id"] = "type_a"
		_profile["hairstyle_id"] = "tousled_anime"
		_profile["hair_color_hex"] = "#38B6FF"
		_profile["face_width"] = 1.12
		_profile["face_height"] = 1.00
		_profile["shoulder_width"] = 0.94
		_clamp_skills_to_budget()
		_refresh_all()
	elif QaCapture.cli_preset == "modular_demo":
		_apply_preset_nova()
		_profile["hairstyle_id"] = "long_ponytail"
		_profile["hair_color_hex"] = "#FF4D94"
		_profile["face_id"] = "visor_shades"
		_profile["morphology_id"] = "arms_4"
		_clamp_skills_to_budget()
		_refresh_all()
	else:
		_refresh_all()

	# M3.5: FREEPORT FM Start-/Menümusik (degradiert gracefully ohne AudioManager).
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_menu_music"):
		am.call("play_menu_music")


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("#08111F")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	margin.add_child(root_vbox)

	# --- STYLE C HEADER BAR ---
	var header_wrap := VBoxContainer.new()
	header_wrap.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header_wrap)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	header_wrap.add_child(hbox)

	var brand := Label.new()
	brand.text = "◈  FREEPORT VECTOR"
	UiThemeFactory.style_header_label(brand, 22, "#22E3FF")
	hbox.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	for preset_cfg in [
		{"label": "Capt. Nova", "fn": "_apply_preset_nova"},
		{"label": "Schmuggler (Klassik)", "fn": "_apply_preset_smuggler"},
		{"label": "Unit-09 (Synth)", "fn": "_apply_preset_robot"},
		{"label": "Keth-4 (4 Arme)", "fn": "_apply_preset_keth"},
		{"label": "Zufall", "fn": "_apply_random"},
	]:
		var b := Button.new()
		b.text = preset_cfg["label"]
		UiThemeFactory.style_button(b, false)
		b.pressed.connect(Callable(self, preset_cfg["fn"]))
		hbox.add_child(b)

	var sub_col := VBoxContainer.new()
	sub_col.add_theme_constant_override("separation", 0)
	var title_r := Label.new()
	title_r.text = "CHARACTER CREATOR // NEW PILOT"
	title_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiThemeFactory.style_header_label(title_r, 14, "#EAF2FA")
	sub_col.add_child(title_r)
	var ver_r := Label.new()
	ver_r.text = "● ● ●  SYS.VER 2.60 // VECTOR_OS"
	ver_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiThemeFactory.style_mono_label(ver_r, 11, "#22E3FF")
	sub_col.add_child(ver_r)
	hbox.add_child(sub_col)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 2)
	divider.color = Color(0.13, 0.89, 1.0, 0.55)
	header_wrap.add_child(divider)

	# --- MAIN 3-COLUMN STAGE ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root_vbox.add_child(cols)

	cols.add_child(_build_left_identity_column())
	cols.add_child(_build_center_preview_column())
	cols.add_child(_build_right_skills_column())


func _build_left_identity_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.96
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1628", "#22446B", 1, 6, 0.90, "#22E3FF"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(vbox)

	vbox.add_child(_section_header("[IDENTITY & CHASSIS]", "PILOT PROFILE CONFIGURATION"))

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	var name_lbl := Label.new()
	name_lbl.text = "NAME"
	name_lbl.custom_minimum_size = Vector2(54, 0)
	UiThemeFactory.style_mono_label(name_lbl, 12, "#7FA3C7")
	name_row.add_child(name_lbl)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text = str(_profile.get("name", "Nova"))
	_name_edit.text_changed.connect(func(t: String): _profile["name"] = t; _refresh_pronoun_sample())
	name_row.add_child(_name_edit)
	vbox.add_child(name_row)

	vbox.add_child(_sub_label("SPECIES / CHASSIS"))
	var sp_grid := GridContainer.new()
	sp_grid.columns = 2
	sp_grid.add_theme_constant_override("h_separation", 5)
	sp_grid.add_theme_constant_override("v_separation", 5)
	for sp in DataRegistry.get_list("species"):
		var id := str(sp["id"])
		var btn := Button.new()
		btn.text = str(sp["name"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_species(id))
		sp_grid.add_child(btn)
		_species_btns[id] = btn
	vbox.add_child(sp_grid)

	_species_tagline_lbl = Label.new()
	_species_tagline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_species_tagline_lbl, 11, "#22E3FF")
	vbox.add_child(_species_tagline_lbl)

	vbox.add_child(_sub_label("BODY TYPE / OUTFIT-STIL (ENTKOPPELT)"))
	var body_grid := GridContainer.new()
	body_grid.columns = 2
	body_grid.add_theme_constant_override("h_separation", 5)
	body_grid.add_theme_constant_override("v_separation", 5)
	for bt in DataRegistry.get_list("appearance_presets", "body_types"):
		var id := str(bt["id"])
		var btn := Button.new()
		btn.text = str(bt["name"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _profile["body_type_id"] = id; _refresh_all())
		body_grid.add_child(btn)
		_body_btns[id] = btn
	vbox.add_child(body_grid)

	# Live Sculpting Sliders (Face Width / Face Height / Shoulder Width!)
	vbox.add_child(_sub_label("GESICHTS- & STATUR-PROPORTIONEN (LIVE-MORPH)"))
	var morph_box := PanelContainer.new()
	morph_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091222", "#1F3C61", 1, 5, 0.95))
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 4)
	morph_box.add_child(mvb)
	_sl_face_w = _add_morph_slider(mvb, "Gesichtsbreite (Schmal ↔ Breit)", 0.84, 1.18, func(v: float): _profile["face_width"] = v; _refresh_morph_only())
	_sl_face_h = _add_morph_slider(mvb, "Gesichtslänge (Kompakt ↔ Lang)", 0.88, 1.14, func(v: float): _profile["face_height"] = v; _refresh_morph_only())
	_sl_shoulder_w = _add_morph_slider(mvb, "Schultern / Statur (Zierlich ↔ Breit)", 0.86, 1.20, func(v: float): _profile["shoulder_width"] = v; _refresh_morph_only())
	_morph_val_lbl = Label.new()
	UiThemeFactory.style_mono_label(_morph_val_lbl, 10, "#7EA6C9")
	mvb.add_child(_morph_val_lbl)
	vbox.add_child(morph_box)

	vbox.add_child(_sub_label("PRONOUNS / ANREDE (ENTKOPPELT VON STIMME)"))
	var pr_row := HFlowContainer.new()
	pr_row.add_theme_constant_override("h_separation", 5)
	pr_row.add_theme_constant_override("v_separation", 5)
	for pr in DataRegistry.get_list("appearance_presets", "pronouns"):
		var id := str(pr["id"])
		var btn := Button.new()
		btn.text = str(pr["label"])
		btn.pressed.connect(func(): _profile["pronoun_id"] = id; _refresh_all())
		pr_row.add_child(btn)
		_pronoun_btns[id] = btn
	vbox.add_child(pr_row)

	_custom_box = HBoxContainer.new()
	_custom_nom_edit = LineEdit.new()
	_custom_nom_edit.placeholder_text = "Nominativ (z.B. xier)"
	_custom_nom_edit.text = "xier"
	_custom_nom_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_nom_edit.text_changed.connect(func(t: String): _profile["custom_pronouns"]["nom"] = t; _refresh_pronoun_sample())
	_custom_dat_edit = LineEdit.new()
	_custom_dat_edit.placeholder_text = "Dativ (z.B. xiesem)"
	_custom_dat_edit.text = "xiesem"
	_custom_dat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_dat_edit.text_changed.connect(func(t: String): _profile["custom_pronouns"]["dat"] = t; _refresh_pronoun_sample())
	_custom_box.add_child(_custom_nom_edit)
	_custom_box.add_child(_custom_dat_edit)
	vbox.add_child(_custom_box)

	_pronoun_sample_lbl = Label.new()
	_pronoun_sample_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_pronoun_sample_lbl, 11, "#3CE89E")
	vbox.add_child(_pronoun_sample_lbl)

	vbox.add_child(_sub_label("VOICE / AUDIO PROFILE"))
	var vc_row := HFlowContainer.new()
	vc_row.add_theme_constant_override("h_separation", 5)
	vc_row.add_theme_constant_override("v_separation", 4)
	for vc in DataRegistry.get_list("appearance_presets", "voices"):
		var id := str(vc["id"])
		var btn := Button.new()
		btn.text = str(vc["name"])
		btn.pressed.connect(func(): _profile["voice_id"] = id; _refresh_all())
		vc_row.add_child(btn)
		_voice_btns[id] = btn
	vbox.add_child(vc_row)

	vbox.add_child(_sub_label("ARMS / MORPHOLOGY (POINT-BUY TRADEOFF)"))
	var arm_row := HBoxContainer.new()
	arm_row.add_theme_constant_override("separation", 5)
	for m in DataRegistry.get_list("morphology"):
		var id := str(m["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_morphology(id))
		arm_row.add_child(btn)
		_arm_btns[id] = btn
	vbox.add_child(arm_row)

	var warn_panel := PanelContainer.new()
	warn_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#221324", "#E63956", 1, 4, 0.90))
	_arm_warn_lbl = Label.new()
	_arm_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_arm_warn_lbl, 11, "#FF9BB0")
	warn_panel.add_child(_arm_warn_lbl)
	vbox.add_child(warn_panel)

	return panel


func _add_morph_slider(parent: VBoxContainer, label_t: String, min_v: float, max_v: float, cb: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = label_t
	l.custom_minimum_size = Vector2(215, 0)
	UiThemeFactory.style_mono_label(l, 11, "#B8D2EC")
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.02
	sl.value = 1.0
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	row.add_child(sl)
	parent.add_child(row)
	return sl


func _build_center_preview_column() -> Control:
	var stage_col := VBoxContainer.new()
	stage_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_col.size_flags_stretch_ratio = 1.18
	stage_col.add_theme_constant_override("separation", 8)

	var hero_wrap := Control.new()
	hero_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_wrap.size_flags_stretch_ratio = 1.45
	hero_wrap.custom_minimum_size = Vector2(360, 390)
	stage_col.add_child(hero_wrap)

	_portrait = PortraitRenderer.new()
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_wrap.add_child(_portrait)

	# Floating Glass Switch Card (Style C!)
	var robot_card := PanelContainer.new()
	robot_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	robot_card.offset_left = -148
	robot_card.offset_right = -6
	robot_card.offset_top = 14
	robot_card.offset_bottom = 140
	robot_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1C32", "#22E3FF", 1, 6, 0.88, "#22E3FF"))
	var rvb := VBoxContainer.new()
	rvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rvb.add_theme_constant_override("separation", 5)
	robot_card.add_child(rvb)

	var bot_icon := TextureRect.new()
	bot_icon.texture = PortraitRenderer.load_tex("res://assets/sprites/wusel/unit09.png")
	bot_icon.custom_minimum_size = Vector2(44, 44)
	bot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rvb.add_child(bot_icon)

	var r_lbl := Label.new()
	r_lbl.text = "SWITCH TO:\nAUTONOMOUS ROBOT"
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeFactory.style_mono_label(r_lbl, 10, "#B8D6F0")
	rvb.add_child(r_lbl)

	_robot_switch_btn = Button.new()
	_robot_switch_btn.text = "OFF"
	_robot_switch_btn.pressed.connect(_toggle_robot_mode)
	rvb.add_child(_robot_switch_btn)
	hero_wrap.add_child(robot_card)

	# Scrollable Rich Modular Appearance Bar (9 Hairstyles, 10 Hair Colors, 8 Skin Tones, 5 Beards, 7 Extras!)
	var look_panel := PanelContainer.new()
	look_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	look_panel.size_flags_stretch_ratio = 0.88
	look_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1628", "#22446B", 1, 6, 0.90))
	stage_col.add_child(look_panel)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	look_panel.add_child(lscroll)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 5)
	lscroll.add_child(lv)

	lv.add_child(_sub_label("FRISUR (9 MODULARE NEO-ANIME-LAYER)"))
	var hs_row := HFlowContainer.new()
	hs_row.add_theme_constant_override("h_separation", 4)
	hs_row.add_theme_constant_override("v_separation", 4)
	for hs in DataRegistry.get_list("appearance_presets", "hairstyles"):
		var id := str(hs["id"])
		var btn := Button.new()
		btn.text = str(hs["name"])
		btn.pressed.connect(func(): _profile["hairstyle_id"] = id; _refresh_all())
		hs_row.add_child(btn)
		_hair_style_btns[id] = btn
	lv.add_child(hs_row)

	lv.add_child(_sub_label("HAAR- & BARTFARBE (NATUR- & NEO-ANIME-TÖNE)"))
	var hc_row := HFlowContainer.new()
	hc_row.add_theme_constant_override("h_separation", 4)
	hc_row.add_theme_constant_override("v_separation", 4)
	for hc in DataRegistry.get_list("appearance_presets", "hair_colors"):
		var hx := str(hc["hex"])
		var btn := Button.new()
		btn.text = str(hc["name"])
		btn.pressed.connect(func(): _profile["hair_color_hex"] = hx; _refresh_all())
		hc_row.add_child(btn)
		_hair_color_btns[hx] = btn
	lv.add_child(hc_row)

	lv.add_child(_sub_label("HAUTTON (LIVE-SHADER-TÖNUNG)"))
	var sk_row := HFlowContainer.new()
	sk_row.add_theme_constant_override("h_separation", 4)
	sk_row.add_theme_constant_override("v_separation", 4)
	for sk in DataRegistry.get_list("appearance_presets", "skin_tones"):
		var hx := str(sk["hex"])
		var btn := Button.new()
		btn.text = str(sk["name"])
		btn.pressed.connect(func(): _profile["skin_hex"] = hx; _refresh_all())
		sk_row.add_child(btn)
		_skin_btns[hx] = btn
	lv.add_child(sk_row)

	lv.add_child(_sub_label("BART / GESICHTSBEHAARUNG"))
	var bd_row := HFlowContainer.new()
	bd_row.add_theme_constant_override("h_separation", 4)
	bd_row.add_theme_constant_override("v_separation", 4)
	for bd in DataRegistry.get_list("appearance_presets", "facial_hair"):
		var id := str(bd["id"])
		var btn := Button.new()
		btn.text = str(bd["name"])
		btn.pressed.connect(func(): _profile["facial_hair_id"] = id; _refresh_all())
		bd_row.add_child(btn)
		_beard_btns[id] = btn
	lv.add_child(bd_row)

	lv.add_child(_sub_label("GESICHTSDETAILS (BRILLE / NARBE / SOMMERSPROSSEN / VISIER)"))
	var fc_row := HFlowContainer.new()
	fc_row.add_theme_constant_override("h_separation", 4)
	fc_row.add_theme_constant_override("v_separation", 4)
	for fc in DataRegistry.get_list("appearance_presets", "face_presets"):
		var id := str(fc["id"])
		var btn := Button.new()
		btn.text = str(fc["name"])
		btn.pressed.connect(func(): _profile["face_id"] = id; _refresh_all())
		fc_row.add_child(btn)
		_face_btns[id] = btn
	lv.add_child(fc_row)

	lv.add_child(_sub_label("OUTFIT-AKZENTFARBE"))
	var ot_row := HFlowContainer.new()
	ot_row.add_theme_constant_override("h_separation", 4)
	ot_row.add_theme_constant_override("v_separation", 4)
	for ot in DataRegistry.get_list("appearance_presets", "outfit_colors"):
		var id := str(ot["id"])
		var btn := Button.new()
		btn.text = str(ot["name"])
		btn.pressed.connect(func():
			_profile["outfit_primary_hex"] = str(ot["primary"])
			_profile["outfit_trim_hex"] = str(ot["trim"])
			_refresh_all()
		)
		ot_row.add_child(btn)
		_outfit_btns[id] = btn
	lv.add_child(ot_row)

	return stage_col


func _build_right_skills_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.94
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1628", "#22446B", 1, 6, 0.90, "#22E3FF"))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_child(_section_header("[SKILLS & AUGMENTATION]", "NEURAL & KINETIC ALLOCATION"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)
	_points_left_lbl = Label.new()
	UiThemeFactory.style_header_label(_points_left_lbl, 14, "#F2B134")
	top_row.add_child(_points_left_lbl)
	vbox.add_child(top_row)

	for sk in DataRegistry.get_list("skills"):
		var sid := str(sk["id"])
		var sk_box := VBoxContainer.new()
		sk_box.add_theme_constant_override("separation", 3)

		var head_row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = str(sk["name"]).to_upper()
		lbl.add_theme_font_override("font", UiThemeFactory.get_ui_bold_font())
		lbl.add_theme_font_size_override("font_size", 13)
		head_row.add_child(lbl)

		var hsp := Control.new()
		hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_row.add_child(hsp)

		var v_lbl := Label.new()
		UiThemeFactory.style_mono_label(v_lbl, 13, str(sk.get("color", "#22E3FF")))
		head_row.add_child(v_lbl)
		_skill_val_lbls[sid] = v_lbl
		sk_box.add_child(head_row)

		var ctrl_row := HBoxContainer.new()
		ctrl_row.add_theme_constant_override("separation", 5)
		var minus_b := Button.new()
		minus_b.text = "-"
		minus_b.custom_minimum_size = Vector2(26, 22)
		UiThemeFactory.style_button(minus_b, false)
		minus_b.pressed.connect(func(): _adjust_skill(sid, -1))
		ctrl_row.add_child(minus_b)

		var meter := SegmentedMeter.new()
		meter.max_segments = 10
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.custom_minimum_size = Vector2(0, 16)
		ctrl_row.add_child(meter)
		_skill_meters[sid] = meter

		var plus_b := Button.new()
		plus_b.text = "+"
		plus_b.custom_minimum_size = Vector2(26, 22)
		UiThemeFactory.style_button(plus_b, false)
		plus_b.pressed.connect(func(): _adjust_skill(sid, 1))
		ctrl_row.add_child(plus_b)
		sk_box.add_child(ctrl_row)

		var desc := Label.new()
		desc.text = str(sk.get("effect_formula", ""))
		UiThemeFactory.style_mono_label(desc, 10, "#7FA3C7")
		sk_box.add_child(desc)
		vbox.add_child(sk_box)

	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#102038", "#F2B134", 1, 5, 0.94))
	_stats_summary_lbl = Label.new()
	_stats_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_stats_summary_lbl, 11, "#EAF2FA")
	stat_panel.add_child(_stats_summary_lbl)
	vbox.add_child(stat_panel)

	var cw_panel := PanelContainer.new()
	cw_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#22446B", 1, 5, 0.95))
	var cw_box := VBoxContainer.new()
	cw_box.add_theme_constant_override("separation", 4)
	cw_panel.add_child(cw_box)
	_cw_cap_lbl = Label.new()
	UiThemeFactory.style_mono_label(_cw_cap_lbl, 11, "#22E3FF")
	cw_box.add_child(_cw_cap_lbl)
	_cw_cap_meter = SegmentedMeter.new()
	_cw_cap_meter.custom_minimum_size = Vector2(0, 12)
	cw_box.add_child(_cw_cap_meter)
	vbox.add_child(cw_panel)

	# Starter Ship Selector (3 playable ships!)
	vbox.add_child(_sub_label("STARTSCHIFF WÄHLEN (3 SPIELBARE SCHIFFE)"))
	var ship_row := HBoxContainer.new()
	ship_row.add_theme_constant_override("separation", 5)
	for sh in DataRegistry.get_list("ships"):
		var sh_id := str(sh["id"])
		var sb := Button.new()
		sb.text = str(sh["name"])
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func():
			GameState.active_ship_id = sh_id
			GameState.active_livery_id = str(sh.get("default_livery", "kestrel_polar"))
			_refresh_ship_buttons()
		)
		ship_row.add_child(sb)
		_ship_btns[sh_id] = sb
	vbox.add_child(ship_row)

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(filler)

	var launch_btn := Button.new()
	launch_btn.text = "»   LAUNCH VECTOR   »"
	launch_btn.custom_minimum_size = Vector2(0, 52)
	UiThemeFactory.style_cta_button(launch_btn)
	launch_btn.pressed.connect(_on_launch_pressed)
	vbox.add_child(launch_btn)

	return panel


func _section_header(title_t: String, sub_t: String) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	var l := Label.new()
	l.text = title_t
	UiThemeFactory.style_header_label(l, 15, "#EAF2FA")
	vb.add_child(l)
	var s := Label.new()
	s.text = sub_t
	UiThemeFactory.style_mono_label(s, 10, "#5E86AD")
	vb.add_child(s)
	return vb


func _sub_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	UiThemeFactory.style_mono_label(l, 10, "#7EA6C9")
	return l


func _toggle_robot_mode() -> void:
	if str(_profile["species_id"]) == "autonomous_robot":
		_apply_preset_nova()
	else:
		_apply_preset_robot()


func _refresh_morph_only() -> void:
	var fw := float(_profile.get("face_width", 1.0))
	var fh := float(_profile.get("face_height", 1.0))
	var sw := float(_profile.get("shoulder_width", 1.0))
	_morph_val_lbl.text = "BREITE %d%%  |  LÄNGE %d%%  |  SCHULTERN %d%%" % [roundi(fw * 100.0), roundi(fh * 100.0), roundi(sw * 100.0)]
	_portrait.set_profile(_profile)


func _refresh_ship_buttons() -> void:
	for sid in _ship_btns.keys():
		UiThemeFactory.style_button(_ship_btns[sid], sid == GameState.active_ship_id, "#F2B134")


func _get_available_skill_budget() -> int:
	var base_pool := int(DataRegistry.get_catalog("skills").get("starting_pool", 18))
	var sp := DataRegistry.get_by_id("species", str(_profile["species_id"]))
	var bonus := int(sp.get("bonus_skill_points", 0))
	var arm_cost := GameState.get_arm_skill_cost(str(_profile["species_id"]), str(_profile["morphology_id"]))
	return base_pool + bonus - arm_cost


func _get_spent_points() -> int:
	var total := 0
	for v in _profile["skills"].values():
		total += int(v)
	return total


func _clamp_skills_to_budget() -> void:
	var budget := _get_available_skill_budget()
	var skills_dict: Dictionary = _profile["skills"]
	var keys: Array = skills_dict.keys()
	while _get_spent_points() > budget:
		var reduced := false
		for k in keys:
			if int(skills_dict[k]) > 1 and _get_spent_points() > budget:
				skills_dict[k] = int(skills_dict[k]) - 1
				reduced = true
		if not reduced:
			break


func _select_species(id: String) -> void:
	_profile["species_id"] = id
	var sp := DataRegistry.get_by_id("species", id)
	var skins: Array = sp.get("skin_palette", ["#F4D4BC"])
	if not skins.is_empty():
		_profile["skin_hex"] = str(skins[0])
	if id == "autonomous_robot":
		_profile["body_type_id"] = "synth_shell"
	elif id == "keth_hauler":
		_profile["body_type_id"] = "heavy_alien"
	elif id == "silt_chameleon":
		_profile["body_type_id"] = "type_a"
	elif str(_profile["body_type_id"]) in ["synth_shell", "heavy_alien", "industrial_bot"]:
		_profile["body_type_id"] = "androgynous"
	_clamp_skills_to_budget()
	_refresh_all()


func _select_morphology(id: String) -> void:
	_profile["morphology_id"] = id
	_clamp_skills_to_budget()
	_refresh_all()


func _adjust_skill(sid: String, delta: int) -> void:
	var cur := int(_profile["skills"].get(sid, 1))
	var nxt := clampi(cur + delta, 1, 10)
	if delta > 0 and _get_spent_points() >= _get_available_skill_budget():
		return
	_profile["skills"][sid] = nxt
	_refresh_all()


func _apply_preset_nova() -> void:
	_profile["name"] = "Nova"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "androgynous"
	_profile["pronoun_id"] = "they"
	_profile["voice_id"] = "soft"
	_profile["hairstyle_id"] = "tousled_anime"
	_profile["hair_color_hex"] = "#38C6FF"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "sharp_smirk"
	_profile["face_width"] = 1.0
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 1.0
	_profile["skin_hex"] = "#F4D4BC"
	_profile["outfit_primary_hex"] = "#DCE6F0"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 4, "piloting": 4, "engineering": 3, "physique": 2, "subterfuge": 4, "tactics": 2}
	_name_edit.text = "Nova"
	_refresh_all()


func _apply_preset_smuggler() -> void:
	# Classic roguish frontier smuggler preset (broad jaw, swept chestnut hair, 3-day stubble!)
	_profile["name"] = "Corvus"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "smuggler_rogue"
	_profile["pronoun_id"] = "he"
	_profile["voice_id"] = "deep"
	_profile["hairstyle_id"] = "smuggler_wave"
	_profile["hair_color_hex"] = "#6E4229"
	_profile["facial_hair_id"] = "stubble"
	_profile["face_id"] = "sharp_smirk"
	_profile["face_width"] = 1.08
	_profile["face_height"] = 1.04
	_profile["shoulder_width"] = 1.12
	_profile["skin_hex"] = "#DCAD88"
	_profile["outfit_primary_hex"] = "#334763"
	_profile["outfit_trim_hex"] = "#F2B134"
	_profile["skills"] = {"charisma": 5, "piloting": 5, "engineering": 2, "physique": 3, "subterfuge": 3, "tactics": 1}
	_name_edit.text = "Corvus"
	_refresh_all()


func _apply_preset_robot() -> void:
	_profile["name"] = "Unit-09"
	_profile["species_id"] = "autonomous_robot"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "synth_shell"
	_profile["pronoun_id"] = "she"
	_profile["voice_id"] = "synth"
	_profile["hairstyle_id"] = "sleek_bob"
	_profile["hair_color_hex"] = "#E6F0FA"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "calm_focused"
	_profile["face_width"] = 0.96
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 0.96
	_profile["skin_hex"] = "#E6EEF6"
	_profile["outfit_primary_hex"] = "#E4ECF5"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 1, "piloting": 3, "engineering": 6, "physique": 3, "subterfuge": 2, "tactics": 3}
	_name_edit.text = "Unit-09"
	_refresh_all()


func _apply_preset_keth() -> void:
	_profile["name"] = "Keth-4"
	_profile["species_id"] = "keth_hauler"
	_profile["morphology_id"] = "arms_4"
	_profile["body_type_id"] = "heavy_alien"
	_profile["pronoun_id"] = "he"
	_profile["voice_id"] = "deep"
	_profile["hairstyle_id"] = "chrome_dome"
	_profile["hair_color_hex"] = "#F2B134"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "calm_focused"
	_profile["face_width"] = 1.05
	_profile["face_height"] = 1.04
	_profile["shoulder_width"] = 1.14
	_profile["skin_hex"] = "#7E97B0"
	_profile["outfit_primary_hex"] = "#334763"
	_profile["outfit_trim_hex"] = "#F2B134"
	_profile["skills"] = {"charisma": 2, "piloting": 2, "engineering": 3, "physique": 5, "subterfuge": 2, "tactics": 2}
	_name_edit.text = "Keth-4"
	_refresh_all()


func _apply_random() -> void:
	var rnd := NpcGenerator.generate_random_profile(_rng, "captain")
	for k in rnd.keys():
		if k != "role":
			_profile[k] = rnd[k]
	var skins := DataRegistry.get_list("appearance_presets", "skin_tones")
	if not skins.is_empty():
		_profile["skin_hex"] = str(skins[_rng.randi_range(0, skins.size() - 1)]["hex"])
	var beards := DataRegistry.get_list("appearance_presets", "facial_hair")
	if not beards.is_empty():
		_profile["facial_hair_id"] = str(beards[_rng.randi_range(0, beards.size() - 1)]["id"])
	_profile["face_width"] = snappedf(_rng.randf_range(0.88, 1.14), 0.02)
	_profile["face_height"] = snappedf(_rng.randf_range(0.92, 1.10), 0.02)
	_profile["shoulder_width"] = snappedf(_rng.randf_range(0.90, 1.16), 0.02)
	_name_edit.text = str(_profile["name"])
	_clamp_skills_to_budget()
	_refresh_all()


func _refresh_pronoun_sample() -> void:
	_pronoun_sample_lbl.text = GameState.format_pronoun_sample(_profile)


func _refresh_all() -> void:
	var sp_id := str(_profile["species_id"])
	var sp := DataRegistry.get_by_id("species", sp_id)
	var morph_id := str(_profile["morphology_id"])
	var morph := DataRegistry.get_by_id("morphology", morph_id)

	_species_tagline_lbl.text = str(sp.get("tagline", ""))
	var is_robot := sp_id == "autonomous_robot"
	_robot_switch_btn.text = "AKTIV [ON]" if is_robot else "OFF"
	UiThemeFactory.style_button(_robot_switch_btn, is_robot, "#22E3FF")

	_sl_face_w.set_value_no_signal(float(_profile.get("face_width", 1.0)))
	_sl_face_h.set_value_no_signal(float(_profile.get("face_height", 1.0)))
	_sl_shoulder_w.set_value_no_signal(float(_profile.get("shoulder_width", 1.0)))

	for id in _species_btns.keys():
		UiThemeFactory.style_button(_species_btns[id], id == sp_id)
	for id in _body_btns.keys():
		UiThemeFactory.style_button(_body_btns[id], id == str(_profile["body_type_id"]), "#FF3E8A")
	for id in _pronoun_btns.keys():
		UiThemeFactory.style_button(_pronoun_btns[id], id == str(_profile["pronoun_id"]))
	for id in _voice_btns.keys():
		UiThemeFactory.style_button(_voice_btns[id], id == str(_profile["voice_id"]))
	for id in _hair_style_btns.keys():
		UiThemeFactory.style_button(_hair_style_btns[id], id == str(_profile["hairstyle_id"]))
	for hx in _hair_color_btns.keys():
		UiThemeFactory.style_button(_hair_color_btns[hx], hx.to_upper() == str(_profile["hair_color_hex"]).to_upper(), hx)
	for hx in _skin_btns.keys():
		UiThemeFactory.style_button(_skin_btns[hx], hx.to_upper() == str(_profile["skin_hex"]).to_upper(), hx)
	for id in _beard_btns.keys():
		UiThemeFactory.style_button(_beard_btns[id], id == str(_profile.get("facial_hair_id", "none")), "#F2B134")
	for id in _face_btns.keys():
		UiThemeFactory.style_button(_face_btns[id], id == str(_profile["face_id"]), "#FF3E8A" if id == "visor_shades" else "#22E3FF")
	for ot in DataRegistry.get_list("appearance_presets", "outfit_colors"):
		var oid := str(ot["id"])
		var active := str(ot["primary"]) == str(_profile["outfit_primary_hex"]) and str(ot["trim"]) == str(_profile["outfit_trim_hex"])
		UiThemeFactory.style_button(_outfit_btns[oid], active, str(ot["trim"]))
	_refresh_ship_buttons()

	for m in DataRegistry.get_list("morphology"):
		var mid := str(m["id"])
		var cost := GameState.get_arm_skill_cost(sp_id, mid)
		var btn: Button = _arm_btns[mid]
		btn.text = "%d Arme (%s)" % [int(m["arm_count"]), "0 Pkt" if cost == 0 else "-%d Pkt" % cost]
		UiThemeFactory.style_button(btn, mid == morph_id, "#F2B134" if mid != "arms_2" else "#22E3FF")

	_arm_warn_lbl.text = "%s — %s" % [str(morph.get("name", "")), str(morph.get("summary", ""))]
	_custom_box.visible = str(_profile["pronoun_id"]) == "custom"
	_refresh_pronoun_sample()

	var budget := _get_available_skill_budget()
	var spent := _get_spent_points()
	var left := budget - spent
	_points_left_lbl.text = "FREI: %d / %d" % [left, budget]
	var bonuses: Dictionary = sp.get("starting_skill_bonuses", {})
	for sk in DataRegistry.get_list("skills"):
		var sid := str(sk["id"])
		var base_v := int(_profile["skills"].get(sid, 1))
		var sp_b := int(bonuses.get(sid, 0))
		var eff := maxi(0, base_v + sp_b)
		var col := Color("#FF3E8A") if eff <= 2 else Color(str(sk.get("color", "#22E3FF")))
		(_skill_meters[sid] as SegmentedMeter).set_values(eff, 10, col)
		var lbl: Label = _skill_val_lbls[sid]
		lbl.text = "%02d / 10 (%+d)" % [eff, sp_b] if sp_b != 0 else "%02d / 10" % eff
		lbl.add_theme_color_override("font_color", col)

	var prev_saved := GameState.captain
	GameState.captain = _profile
	var max_carry := GameState.get_captain_max_carry_kg()
	var cw_cap := GameState.get_captain_cyberware_cap()
	var heat_pct := roundi(GameState.get_captain_customs_heat() * 100.0)
	GameState.captain = prev_saved

	var pod_tag := " [SOLO AUSSEN-PODS!]" if max_carry >= 110.0 else " (Pods: Logistik-Bot)"
	_stats_summary_lbl.text = "MAX TRAGLAST: %.0f kg%s\nZOLL-HEAT: %+d%%  |  TRAITS: %s" % [
		max_carry,
		pod_tag,
		heat_pct,
		", ".join(sp.get("traits", [])),
	]
	_cw_cap_lbl.text = "CYBERWARE CAPACITY (RIPPERDOC M5)       0 / %d CAP (+20 OVERCLOCK)" % cw_cap
	_cw_cap_meter.set_values(0, clampi(cw_cap / 2, 12, 24), Color("#22E3FF"))

	_refresh_morph_only()


func _on_launch_pressed() -> void:
	var sp := DataRegistry.get_by_id("species", str(_profile["species_id"]))
	var bonuses: Dictionary = sp.get("starting_skill_bonuses", {})
	var final_prof := _profile.duplicate(true)
	for sid in bonuses.keys():
		final_prof["skills"][sid] = maxi(0, int(final_prof["skills"].get(sid, 1)) + int(bonuses[sid]))
	GameState.set_captain_profile(final_prof)
	get_tree().change_scene_to_file(DECK_SCENE_PATH)
