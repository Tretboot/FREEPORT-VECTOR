extends Control
## Rebuilt Studio-Grade Clean Neo-Anime Character Creator (v3):
##   - Cohesive, unchopped Nano Banana portraits for Bodyshapes A (Athletic M),
##     B (Athletic F), C (Androgynous), D (Corpulent/Heavy Magnate), Synth, Keth & Silt
##   - Semantic RGB-Mask Live Tinting (10 Hair Colors, 8 Skin Tones, 5 Outfit Accents)
##   - Collapsible Pronouns Drawer (collapsed cleanly by default — never pushes neo-pronouns!)
##   - Zero-clipping 3-column layout + Normal Game Start preview (`SS Zaunkönig-1` Starter Ship)!

const DECK_SCENE_PATH := "res://scenes/world/deck_and_flight.tscn"

var _profile: Dictionary = {}
var _portrait: PortraitRenderer
var _name_edit: LineEdit
var _seed_edit: LineEdit
var _pronoun_toggle_btn: Button
var _pronoun_drawer: VBoxContainer
var _pronouns_expanded: bool = false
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
var _skill_val_lbls: Dictionary = {}
var _skill_meters: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	theme = UiThemeFactory.build_global_theme()
	_profile = GameState.captain.duplicate(true)
	_build_ui()

	match QaCapture.cli_preset:
		"athletic_m", "smuggler":
			_apply_preset_athletic_m()
		"athletic_f":
			_apply_preset_athletic_f()
		"androgynous", "nova":
			_apply_preset_nova()
		"corpulent", "magnate":
			_apply_preset_corpulent()
		"robot":
			_apply_preset_robot()
		"keth":
			_apply_preset_keth()
		"tinkerer":
			_select_species("vrix_tinkerer")
			_profile["name"] = "Pip-Nik"
			_name_edit.text = "Pip-Nik"
			_refresh_all()
		"giant":
			_select_species("goliath_bulwark")
			_profile["name"] = "Bram-9"
			_name_edit.text = "Bram-9"
			_refresh_all()
		"mystic":
			_select_species("solari_optic")
			_profile["name"] = "Vela-7"
			_name_edit.text = "Vela-7"
			_refresh_all()
		"silt_morph":
			_apply_preset_athletic_m()
			_profile["species_id"] = "silt_chameleon"
			_profile["body_type_id"] = "silt_noir"
			_profile["face_width"] = 1.08
			_clamp_skills_to_budget()
			_refresh_all()
		"modular_demo":
			_apply_preset_athletic_f()
			_profile["hair_color_hex"] = "#FF4D94"
			_profile["face_id"] = "visor_shades"
			_profile["morphology_id"] = "arms_4"
			_clamp_skills_to_budget()
			_refresh_all()
		_:
			_refresh_all()

	if not QaCapture.cli_expr.is_empty() and _portrait != null:
		if QaCapture.cli_expr == "talking":
			_portrait.set_expression("happy")
			_portrait.set_talking(true)
		else:
			_portrait.set_expression(QaCapture.cli_expr)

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
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	margin.add_child(root_vbox)

	# --- HEADER BAR ---
	var header_wrap := VBoxContainer.new()
	header_wrap.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header_wrap)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	header_wrap.add_child(hbox)

	var brand := Label.new()
	brand.text = "◈  FREEPORT VECTOR"
	UiThemeFactory.style_header_label(brand, 22, "#22E3FF")
	hbox.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	for preset_cfg in [
		{"label": "Pilot (Typ A)", "fn": "_apply_preset_athletic_m"},
		{"label": "Pilotin (Typ B)", "fn": "_apply_preset_athletic_f"},
		{"label": "Nova (Typ C)", "fn": "_apply_preset_nova"},
		{"label": "Magnat (Typ D)", "fn": "_apply_preset_corpulent"},
		{"label": "Unit-09", "fn": "_apply_preset_robot"},
		{"label": "Keth-4", "fn": "_apply_preset_keth"},
		{"label": "Zufall", "fn": "_apply_random"},
	]:
		var b := Button.new()
		b.text = preset_cfg["label"]
		UiThemeFactory.style_button(b, false)
		b.pressed.connect(Callable(self, preset_cfg["fn"]))
		hbox.add_child(b)

	var fs_btn := Button.new()
	fs_btn.text = "⛶ VOLLBILD [F11]"
	UiThemeFactory.style_button(fs_btn, GameState.display_mode != "windowed", "#F2B134")
	fs_btn.pressed.connect(func():
		var m := GameState.toggle_fullscreen()
		UiThemeFactory.style_button(fs_btn, m != "windowed", "#F2B134")
	)
	hbox.add_child(fs_btn)

	if GameState.has_any_save():
		var cont_btn := Button.new()
		cont_btn.text = "▶ SPIEL FORTSETZEN"
		UiThemeFactory.style_button(cont_btn, true, "#3CE89E")
		cont_btn.pressed.connect(func():
			for s in GameState.list_save_slots():
				if bool(s.get("exists", false)):
					var res := GameState.load_game(str(s["slot_id"]))
					if bool(res.get("ok", false)):
						get_tree().change_scene_to_file(DECK_SCENE_PATH)
						return
		)
		hbox.add_child(cont_btn)

	var sub_col := VBoxContainer.new()
	sub_col.add_theme_constant_override("separation", 0)
	var title_r := Label.new()
	title_r.text = "CHARACTER CREATOR // NEW PILOT"
	title_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiThemeFactory.style_header_label(title_r, 14, "#EAF2FA")
	sub_col.add_child(title_r)
	var ver_r := Label.new()
	ver_r.text = "● ● ●  SYS.VER 3.0 // VECTOR_OS"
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
	cols.add_theme_constant_override("separation", 14)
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
	_name_edit.text = str(_profile.get("name", "Corvus"))
	_name_edit.text_changed.connect(func(t: String): _profile["name"] = t; _refresh_pronoun_sample())
	name_row.add_child(_name_edit)
	vbox.add_child(name_row)

	vbox.add_child(_sub_label("SPEZIES / CHASSIS"))
	var sp_grid := GridContainer.new()
	sp_grid.columns = 2
	sp_grid.add_theme_constant_override("h_separation", 5)
	sp_grid.add_theme_constant_override("v_separation", 5)
	for sp in DataRegistry.get_list("species"):
		var id := str(sp["id"])
		var btn := Button.new()
		btn.text = str(sp["name"])
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_species(id))
		sp_grid.add_child(btn)
		_species_btns[id] = btn
	vbox.add_child(sp_grid)

	_species_tagline_lbl = Label.new()
	_species_tagline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_species_tagline_lbl, 11, "#22E3FF")
	vbox.add_child(_species_tagline_lbl)

	vbox.add_child(_sub_label("KÖRPERFORM / BODYSHAPE (TYP A / B / C / D & CHASSIS)"))
	var body_grid := GridContainer.new()
	body_grid.columns = 2
	body_grid.add_theme_constant_override("h_separation", 5)
	body_grid.add_theme_constant_override("v_separation", 5)
	for bt in DataRegistry.get_list("appearance_presets", "body_types"):
		var id := str(bt["id"])
		var btn := Button.new()
		btn.text = str(bt["name"])
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_body_type(id))
		body_grid.add_child(btn)
		_body_btns[id] = btn
	vbox.add_child(body_grid)

	# Live Sculpting Sliders
	vbox.add_child(_sub_label("GESICHTS- & STATUR-PROPORTIONEN (LIVE-MORPH)"))
	var morph_box := PanelContainer.new()
	morph_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091222", "#1F3C61", 1, 5, 0.95))
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 4)
	morph_box.add_child(mvb)
	_sl_face_w = _add_morph_slider(mvb, "Gesichtsbreite (Schmal ↔ Breit)", 0.84, 1.18, func(v: float): _profile["face_width"] = v; _refresh_morph_only())
	_sl_face_h = _add_morph_slider(mvb, "Gesichtslänge (Kompakt ↔ Lang)", 0.88, 1.14, func(v: float): _profile["face_height"] = v; _refresh_morph_only())
	_sl_shoulder_w = _add_morph_slider(mvb, "Statur / Breite (Zierlich ↔ Massig)", 0.85, 1.22, func(v: float): _profile["shoulder_width"] = v; _refresh_morph_only())
	_morph_val_lbl = Label.new()
	UiThemeFactory.style_mono_label(_morph_val_lbl, 10, "#7EA6C9")
	mvb.add_child(_morph_val_lbl)
	vbox.add_child(morph_box)

	# --- COLLAPSIBLE PRONOUNS DRAWER (collapsed cleanly by default!) ---
	_pronoun_toggle_btn = Button.new()
	_pronoun_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pronoun_toggle_btn.pressed.connect(func():
		_pronouns_expanded = not _pronouns_expanded
		_pronoun_drawer.visible = _pronouns_expanded
		_refresh_pronoun_header()
	)
	vbox.add_child(_pronoun_toggle_btn)

	_pronoun_drawer = VBoxContainer.new()
	_pronoun_drawer.visible = false
	_pronoun_drawer.add_theme_constant_override("separation", 5)
	vbox.add_child(_pronoun_drawer)

	var pr_panel := PanelContainer.new()
	pr_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091222", "#1F3C61", 1, 5, 0.95))
	var pr_vb := VBoxContainer.new()
	pr_vb.add_theme_constant_override("separation", 5)
	pr_panel.add_child(pr_vb)
	_pronoun_drawer.add_child(pr_panel)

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
	pr_vb.add_child(pr_row)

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
	pr_vb.add_child(_custom_box)

	_pronoun_sample_lbl = Label.new()
	_pronoun_sample_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_pronoun_sample_lbl, 11, "#3CE89E")
	pr_vb.add_child(_pronoun_sample_lbl)

	vbox.add_child(_sub_label("STIMME / FUNK-PROFIL"))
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

	vbox.add_child(_sub_label("ARME / MORPHOLOGIE (POINT-BUY TRADEOFF)"))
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
	stage_col.size_flags_stretch_ratio = 1.16
	stage_col.add_theme_constant_override("separation", 8)

	var hero_wrap := Control.new()
	hero_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_wrap.size_flags_stretch_ratio = 1.38
	hero_wrap.custom_minimum_size = Vector2(360, 380)
	stage_col.add_child(hero_wrap)

	_portrait = PortraitRenderer.new()
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_wrap.add_child(_portrait)

	# Floating Glass Switch Card
	var robot_card := PanelContainer.new()
	robot_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	robot_card.offset_left = -148
	robot_card.offset_right = -6
	robot_card.offset_top = 12
	robot_card.offset_bottom = 136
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

	# Expression & Dialogue Lip-Sync Animation Preview Strip (Cutscene-Ready!)
	var expr_bar := HBoxContainer.new()
	expr_bar.add_theme_constant_override("separation", 4)
	stage_col.add_child(expr_bar)
	var ex_lbl := Label.new()
	ex_lbl.text = "MIMIK:"
	UiThemeFactory.style_mono_label(ex_lbl, 10, "#7EA6C9")
	expr_bar.add_child(ex_lbl)
	for ex_cfg in [
		{"id": "neutral", "label": "Neutral"},
		{"id": "happy", "label": "Lächeln"},
		{"id": "angry", "label": "Wütend"},
		{"id": "surprised", "label": "Erstaunt"},
		{"id": "worried", "label": "Besorgt"},
	]:
		var ex_id := str(ex_cfg["id"])
		var eb := Button.new()
		eb.text = str(ex_cfg["label"])
		eb.add_theme_font_size_override("font_size", 11)
		UiThemeFactory.style_button(eb, ex_id == "neutral", "#22E3FF")
		eb.pressed.connect(func(): _portrait.set_expression(ex_id))
		expr_bar.add_child(eb)
	var talk_btn := Button.new()
	talk_btn.text = "💬 SPRECHEN"
	talk_btn.add_theme_font_size_override("font_size", 11)
	UiThemeFactory.style_button(talk_btn, true, "#3CE89E")
	talk_btn.pressed.connect(func(): _portrait.speak_for(2.8))
	expr_bar.add_child(talk_btn)

	# Clean Scrollable Appearance Studio (zero clipped bottom labels!)
	var look_panel := PanelContainer.new()
	look_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	look_panel.size_flags_stretch_ratio = 0.96
	look_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1628", "#22446B", 1, 6, 0.90))
	stage_col.add_child(look_panel)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	look_panel.add_child(lscroll)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 5)
	lscroll.add_child(lv)

	lv.add_child(_sub_label("HAAR- & BARTFARBE (LIVE-MASKEN-FÄRBUNG)"))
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

	lv.add_child(_sub_label("HAUTTON (LIVE-MASKEN-TÖNUNG)"))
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

	lv.add_child(_sub_label("FRISUR-ÜBERLAGERUNG (STANDARD = NAHTLOSES ORIGINAL)"))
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

	return stage_col


func _build_right_skills_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.94
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1628", "#22446B", 1, 6, 0.90, "#22E3FF"))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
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

	# Normal Game Start — Starter Ship Card (`SS Zaunkönig-1`!)
	var starter_def := DataRegistry.get_by_id("ships", "sc_wren_1")
	var ship_card := PanelContainer.new()
	ship_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091426", "#22E3FF", 1, 5, 0.94))
	var sh_row := HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 10)
	ship_card.add_child(sh_row)
	var hull_thumb := TextureRect.new()
	hull_thumb.texture = PortraitRenderer.load_tex(str(starter_def.get("hull_sprite", "res://assets/sprites/ships/sc_wren_1_hull.png")))
	hull_thumb.custom_minimum_size = Vector2(96, 62)
	hull_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hull_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_row.add_child(hull_thumb)
	var sh_info := VBoxContainer.new()
	sh_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_info.add_theme_constant_override("separation", 2)
	var sh_t := Label.new()
	sh_t.text = "STARTSCHIFF: " + str(starter_def.get("name", "SS Zaunkönig-1")).to_upper()
	UiThemeFactory.style_header_label(sh_t, 12, "#F2B134")
	sh_info.add_child(sh_t)
	var sh_d := Label.new()
	sh_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sh_d.text = "1x Kleiner Kurier · 1x Start-Crew · 1.200 Cr\nWeitere Crew, Triebwerke & größere Schiffe im Sektor & Raumdock!"
	UiThemeFactory.style_mono_label(sh_d, 10, "#B8D2EC")
	sh_info.add_child(sh_d)
	sh_row.add_child(sh_info)
	vbox.add_child(ship_card)

	# Procedural Seeded Galaxy Selector (Classic vs. Unique Universe every run!)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 6)
	var slbl := Label.new()
	slbl.text = "🌌 SEED:"
	UiThemeFactory.style_mono_label(slbl, 11, "#22E3FF")
	seed_row.add_child(slbl)
	_seed_edit = LineEdit.new()
	_seed_edit.text = GameState.galaxy_seed
	_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_edit.placeholder_text = "KESTREL-CLASSIC oder eigener Seed..."
	_seed_edit.tooltip_text = "Jeder Seed erzeugt ein eigenes Universum mit eigenen Systemen, Planeten, Stationen & Namen!"
	seed_row.add_child(_seed_edit)
	var rnd_seed_b := Button.new()
	rnd_seed_b.text = "🎲 NEU"
	UiThemeFactory.style_button(rnd_seed_b, false, "#F2B134")
	rnd_seed_b.pressed.connect(func(): _seed_edit.text = GalaxyGenerator.make_random_seed_code(_rng))
	seed_row.add_child(rnd_seed_b)
	vbox.add_child(seed_row)

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(filler)

	var launch_btn := Button.new()
	launch_btn.text = "»   SPIEL STARTEN   »"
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
		_apply_preset_athletic_m()
	else:
		_apply_preset_robot()


func _refresh_morph_only() -> void:
	var fw := float(_profile.get("face_width", 1.0))
	var fh := float(_profile.get("face_height", 1.0))
	var sw := float(_profile.get("shoulder_width", 1.0))
	_morph_val_lbl.text = "BREITE %d%%  |  LÄNGE %d%%  |  STATUR %d%%" % [roundi(fw * 100.0), roundi(fh * 100.0), roundi(sw * 100.0)]
	_portrait.set_profile(_profile)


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
		_profile["body_type_id"] = "silt_noir"
	elif id == "vrix_tinkerer":
		_profile["body_type_id"] = "tiny_tinkerer"
	elif id == "goliath_bulwark":
		_profile["body_type_id"] = "giant_loader"
	elif id == "solari_optic":
		_profile["body_type_id"] = "holo_mystic"
	elif str(_profile["body_type_id"]) in ["synth_shell", "heavy_alien", "industrial_bot", "tiny_tinkerer", "giant_loader", "holo_mystic"]:
		_profile["body_type_id"] = "athletic_m"
	_profile["hairstyle_id"] = "standard"
	_clamp_skills_to_budget()
	_refresh_all()


func _select_body_type(id: String) -> void:
	_profile["body_type_id"] = id
	_profile["hairstyle_id"] = "standard"
	# Pick matching natural hair & default pronoun smoothly without forcing neo-pronouns
	match id:
		"athletic_m":
			_profile["hair_color_hex"] = "#6E4229"
			_profile["pronoun_id"] = "he"
			_profile["voice_id"] = "deep"
		"athletic_f":
			_profile["hair_color_hex"] = "#6E4229"
			_profile["pronoun_id"] = "she"
			_profile["voice_id"] = "soft"
		"androgynous":
			_profile["hair_color_hex"] = "#38C6FF"
			_profile["pronoun_id"] = "neutral"
			_profile["voice_id"] = "neutral"
		"corpulent":
			_profile["hair_color_hex"] = "#DCE6F2"
			_profile["pronoun_id"] = "neutral"
			_profile["voice_id"] = "deep"
		"synth_shell":
			_profile["hair_color_hex"] = "#DCE6F2"
			_profile["voice_id"] = "synth"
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


func _apply_preset_athletic_m() -> void:
	_profile["name"] = "Corvus"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "athletic_m"
	_profile["pronoun_id"] = "he"
	_profile["voice_id"] = "deep"
	_profile["hairstyle_id"] = "standard"
	_profile["hair_color_hex"] = "#6E4229"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "sharp_smirk"
	_profile["face_width"] = 1.0
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 1.0
	_profile["skin_hex"] = "#F4D4BC"
	_profile["outfit_primary_hex"] = "#DCE6F0"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 4, "piloting": 5, "engineering": 3, "physique": 3, "subterfuge": 3, "tactics": 1}
	_name_edit.text = "Corvus"
	_refresh_all()


func _apply_preset_athletic_f() -> void:
	_profile["name"] = "Elena"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "athletic_f"
	_profile["pronoun_id"] = "she"
	_profile["voice_id"] = "soft"
	_profile["hairstyle_id"] = "standard"
	_profile["hair_color_hex"] = "#6E4229"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "sharp_smirk"
	_profile["face_width"] = 1.0
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 1.0
	_profile["skin_hex"] = "#F4D4BC"
	_profile["outfit_primary_hex"] = "#DCE6F0"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 4, "piloting": 4, "engineering": 4, "physique": 2, "subterfuge": 3, "tactics": 2}
	_name_edit.text = "Elena"
	_refresh_all()


func _apply_preset_nova() -> void:
	_profile["name"] = "Nova"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "androgynous"
	_profile["pronoun_id"] = "neutral"
	_profile["voice_id"] = "soft"
	_profile["hairstyle_id"] = "standard"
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


func _apply_preset_corpulent() -> void:
	_profile["name"] = "Orlo"
	_profile["species_id"] = "human"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "corpulent"
	_profile["pronoun_id"] = "neutral"
	_profile["voice_id"] = "deep"
	_profile["hairstyle_id"] = "standard"
	_profile["hair_color_hex"] = "#DCE6F2"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "sharp_smirk"
	_profile["face_width"] = 1.06
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 1.12
	_profile["skin_hex"] = "#F4D4BC"
	_profile["outfit_primary_hex"] = "#334763"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 6, "piloting": 2, "engineering": 3, "physique": 2, "subterfuge": 4, "tactics": 2}
	_name_edit.text = "Orlo"
	_refresh_all()


func _apply_preset_robot() -> void:
	_profile["name"] = "Unit-09"
	_profile["species_id"] = "autonomous_robot"
	_profile["morphology_id"] = "arms_2"
	_profile["body_type_id"] = "synth_shell"
	_profile["pronoun_id"] = "she"
	_profile["voice_id"] = "synth"
	_profile["hairstyle_id"] = "standard"
	_profile["hair_color_hex"] = "#DCE6F2"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "calm_focused"
	_profile["face_width"] = 1.0
	_profile["face_height"] = 1.0
	_profile["shoulder_width"] = 1.0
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
	_profile["hairstyle_id"] = "standard"
	_profile["hair_color_hex"] = "#7E97B0"
	_profile["facial_hair_id"] = "none"
	_profile["face_id"] = "calm_focused"
	_profile["face_width"] = 1.02
	_profile["face_height"] = 1.02
	_profile["shoulder_width"] = 1.08
	_profile["skin_hex"] = "#7E97B0"
	_profile["outfit_primary_hex"] = "#334763"
	_profile["outfit_trim_hex"] = "#F2B134"
	_profile["skills"] = {"charisma": 2, "piloting": 2, "engineering": 3, "physique": 6, "subterfuge": 1, "tactics": 2}
	_name_edit.text = "Keth-4"
	_refresh_all()


func _apply_random() -> void:
	var rnd := NpcGenerator.generate_random_profile(_rng, "captain")
	for k in rnd.keys():
		_profile[k] = rnd[k]
	_profile["hairstyle_id"] = "standard"
	_profile["face_width"] = snappedf(_rng.randf_range(0.94, 1.08), 0.02)
	_profile["face_height"] = snappedf(_rng.randf_range(0.96, 1.06), 0.02)
	_profile["shoulder_width"] = snappedf(_rng.randf_range(0.94, 1.10), 0.02)
	_profile["facial_hair_id"] = "none" if _rng.randf() < 0.72 else "stubble"
	_name_edit.text = str(_profile["name"])
	_clamp_skills_to_budget()
	_refresh_all()


func _refresh_pronoun_header() -> void:
	var pid := str(_profile.get("pronoun_id", "he"))
	var plabel := "Er / Ihm"
	for pr in DataRegistry.get_list("appearance_presets", "pronouns"):
		if str(pr["id"]) == pid:
			plabel = str(pr["label"])
			break
	var arrow := "▾" if _pronouns_expanded else "▸"
	_pronoun_toggle_btn.text = "%s  ANREDE / PRONOMEN: %s  (Klick zum Aufklappen)" % [arrow, plabel]
	UiThemeFactory.style_button(_pronoun_toggle_btn, _pronouns_expanded, "#22E3FF")


func _refresh_pronoun_sample() -> void:
	_refresh_pronoun_header()
	_pronoun_sample_lbl.text = GameState.format_pronoun_sample(_profile)


func _refresh_all() -> void:
	var sp_id := str(_profile.get("species_id", "human"))
	var bt_id := str(_profile.get("body_type_id", "athletic_m"))
	var pr_id := str(_profile.get("pronoun_id", "he"))
	var vc_id := str(_profile.get("voice_id", "deep"))
	var mr_id := str(_profile.get("morphology_id", "arms_2"))
	var hs_id := str(_profile.get("hairstyle_id", "standard"))
	var hc_hex := str(_profile.get("hair_color_hex", "#6E4229"))
	var sk_hex := str(_profile.get("skin_hex", "#F4D4BC"))
	var bd_id := str(_profile.get("facial_hair_id", "none"))
	var fc_id := str(_profile.get("face_id", "sharp_smirk"))
	var ot_trim := str(_profile.get("outfit_trim_hex", "#22E3FF"))

	for id in _species_btns.keys():
		UiThemeFactory.style_button(_species_btns[id], id == sp_id)
	for id in _body_btns.keys():
		UiThemeFactory.style_button(_body_btns[id], id == bt_id, "#FF3E8A")
	for id in _pronoun_btns.keys():
		UiThemeFactory.style_button(_pronoun_btns[id], id == pr_id)
	for id in _voice_btns.keys():
		UiThemeFactory.style_button(_voice_btns[id], id == vc_id)
	for id in _hair_style_btns.keys():
		UiThemeFactory.style_button(_hair_style_btns[id], id == hs_id)
	for hx in _hair_color_btns.keys():
		UiThemeFactory.style_button(_hair_color_btns[hx], hx.to_upper() == hc_hex.to_upper(), hx)
	for hx in _skin_btns.keys():
		UiThemeFactory.style_button(_skin_btns[hx], hx.to_upper() == sk_hex.to_upper(), "#F2B134")
	for id in _beard_btns.keys():
		UiThemeFactory.style_button(_beard_btns[id], id == bd_id, "#F2B134")
	for id in _face_btns.keys():
		UiThemeFactory.style_button(_face_btns[id], id == fc_id)
	for ot in DataRegistry.get_list("appearance_presets", "outfit_colors"):
		var oid := str(ot["id"])
		if _outfit_btns.has(oid):
			UiThemeFactory.style_button(_outfit_btns[oid], str(ot["trim"]).to_upper() == ot_trim.to_upper(), str(ot["trim"]))

	_custom_box.visible = (pr_id == "custom")
	_refresh_pronoun_sample()

	var sp := DataRegistry.get_by_id("species", sp_id)
	_species_tagline_lbl.text = str(sp.get("tagline", ""))

	var is_robot := (sp_id == "autonomous_robot")
	_robot_switch_btn.text = "ON (ROBOT)" if is_robot else "OFF"
	UiThemeFactory.style_button(_robot_switch_btn, is_robot, "#3CE89E" if is_robot else "#22E3FF")

	for m in DataRegistry.get_list("morphology"):
		var mid := str(m["id"])
		var cost := GameState.get_arm_skill_cost(sp_id, mid)
		var btn: Button = _arm_btns[mid]
		var short_nm := str(m["name"]).split("(")[0].strip_edges()
		btn.text = "%s (%s)" % [short_nm, "-%d Pkt" % cost if cost > 0 else "0 Pkt"]
		btn.clip_text = true
		UiThemeFactory.style_button(btn, mid == mr_id, "#E63956" if mid == "arms_4" else "#22E3FF")

	var morph := DataRegistry.get_by_id("morphology", mr_id)
	_arm_warn_lbl.text = str(morph.get("tradeoff_note", ""))

	_sl_face_w.set_value_no_signal(float(_profile.get("face_width", 1.0)))
	_sl_face_h.set_value_no_signal(float(_profile.get("face_height", 1.0)))
	_sl_shoulder_w.set_value_no_signal(float(_profile.get("shoulder_width", 1.0)))
	_refresh_morph_only()

	var budget := _get_available_skill_budget()
	var spent := _get_spent_points()
	_points_left_lbl.text = "FREI: %d / %d" % [maxi(0, budget - spent), budget]

	for sk in DataRegistry.get_list("skills"):
		var sid := str(sk["id"])
		var val := int(_profile["skills"].get(sid, 1))
		_skill_val_lbls[sid].text = "%02d / 10" % val
		_skill_meters[sid].set_values(val, 10, Color(str(sk.get("color", "#22E3FF"))))

	# Live derived stats summary
	var old_cap := GameState.captain
	GameState.captain = _profile
	var carry := GameState.get_captain_max_carry_kg()
	var cw_cap := GameState.get_captain_cyberware_cap()
	var heat := roundi(GameState.get_captain_customs_heat() * 100.0)
	GameState.captain = old_cap

	var traits: Array = sp.get("traits", [])
	_stats_summary_lbl.text = "MAX TRAGLAST: %.0f kg  |  ZOLL-HEAT: %+d%%\nTRAITS: %s" % [
		carry, heat, ", ".join(traits) if not traits.is_empty() else "STANDARD"
	]
	_cw_cap_lbl.text = "CYBERWARE CAPACITY: 0 / %d CAP (+20 OVERCLOCK)" % cw_cap
	_cw_cap_meter.set_values(0, cw_cap, Color("#22E3FF"))


func _on_launch_pressed() -> void:
	if _seed_edit != null and not _seed_edit.text.strip_edges().is_empty():
		GameState.galaxy_seed = _seed_edit.text.strip_edges()
	GameState.set_captain_profile(_profile)
	GameState.start_new_career()
	get_tree().change_scene_to_file(DECK_SCENE_PATH)
