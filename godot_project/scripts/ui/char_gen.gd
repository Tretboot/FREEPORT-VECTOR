extends Control
## Interactive Clean Neo-Anime Character Generator (locked Style C aesthetic).
## Fully data-driven from species.json, morphology.json, skills.json,
## appearance_presets.json, and cyberware.json.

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
var _cw_cap_bar: ProgressBar
var _cw_cap_lbl: Label

var _species_btns: Dictionary = {}
var _body_btns: Dictionary = {}
var _pronoun_btns: Dictionary = {}
var _voice_btns: Dictionary = {}
var _arm_btns: Dictionary = {}
var _hair_style_btns: Dictionary = {}
var _hair_color_btns: Dictionary = {}
var _face_btns: Dictionary = {}
var _outfit_btns: Dictionary = {}
var _skill_val_lbls: Dictionary = {}
var _skill_bars: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_profile = GameState.captain.duplicate(true)
	_build_ui()
	_refresh_all()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Deep midnight-blue backdrop
	var bg := ColorRect.new()
	bg.color = DataRegistry.get_color("space_void", Color("#0B1220"))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 12)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	margin.add_child(root_vbox)

	# --- TOP HEADER BAR ---
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0F192B", "#22E3FF", 1, 4, 0.96))
	root_vbox.add_child(header)
	var hbox := HBoxContainer.new()
	header.add_child(hbox)
	var title := Label.new()
	title.text = "FREEPORT VECTOR  //  CHARAKTER-GENERATOR & CREW-SETUP"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#22E3FF"))
	hbox.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Quick Archetype Presets (Nova Femboy / Unit-09 GitS / Keth 4-Arm / Random)
	for preset_cfg in [
		{"label": "Preset: Capt. Nova", "fn": "_apply_preset_nova"},
		{"label": "Preset: Unit-09 (Voll-Roboter)", "fn": "_apply_preset_robot"},
		{"label": "Preset: Keth-4 (4 Arme)", "fn": "_apply_preset_keth"},
		{"label": "Zufall", "fn": "_apply_random"},
	]:
		var b := Button.new()
		b.text = preset_cfg["label"]
		UiThemeFactory.style_button(b, false)
		b.pressed.connect(Callable(self, preset_cfg["fn"]))
		hbox.add_child(b)

	# --- MAIN 3-COLUMN BODY ---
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
	panel.size_flags_stretch_ratio = 1.05
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)

	vbox.add_child(_section_label("[IDENTITÄT & CHASSIS]"))

	# Name input
	var name_row := HBoxContainer.new()
	var name_lbl := Label.new()
	name_lbl.text = "NAME:"
	name_lbl.custom_minimum_size = Vector2(72, 0)
	name_lbl.add_theme_color_override("font_color", Color("#8AA1BC"))
	name_row.add_child(name_lbl)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text = str(_profile.get("name", "Nova"))
	_name_edit.text_changed.connect(func(t: String): _profile["name"] = t; _refresh_pronoun_sample())
	name_row.add_child(_name_edit)
	vbox.add_child(name_row)

	# Species / Chassis
	vbox.add_child(_sub_label("SPEZIES / CHASSIS (INKL. VOLL-ROBOTER)"))
	var sp_grid := GridContainer.new()
	sp_grid.columns = 2
	sp_grid.add_theme_constant_override("h_separation", 6)
	sp_grid.add_theme_constant_override("v_separation", 6)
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
	_species_tagline_lbl.add_theme_font_size_override("font_size", 12)
	_species_tagline_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
	vbox.add_child(_species_tagline_lbl)

	# Body Type (decoupled from pronouns & voice!)
	vbox.add_child(_sub_label("KÖRPERBAU / SILHOUETTE (ENTKOPPELT)"))
	var body_grid := GridContainer.new()
	body_grid.columns = 3
	body_grid.add_theme_constant_override("h_separation", 6)
	body_grid.add_theme_constant_override("v_separation", 6)
	for bt in DataRegistry.get_list("appearance_presets", "body_types"):
		var id := str(bt["id"])
		var btn := Button.new()
		btn.text = str(bt["name"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _profile["body_type_id"] = id; _refresh_all())
		body_grid.add_child(btn)
		_body_btns[id] = btn
	vbox.add_child(body_grid)

	# Pronouns (BG3-style completely decoupled!)
	vbox.add_child(_sub_label("PRONOMEN / ANREDE (FREI ENTKOPPELT VON STIMME)"))
	var pr_row := HFlowContainer.new()
	pr_row.add_theme_constant_override("h_separation", 6)
	pr_row.add_theme_constant_override("v_separation", 6)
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
	_pronoun_sample_lbl.add_theme_font_size_override("font_size", 12)
	_pronoun_sample_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
	vbox.add_child(_pronoun_sample_lbl)

	# Voice (decoupled!)
	vbox.add_child(_sub_label("STIMME / AUDIO-PROFIL"))
	var vc_row := HFlowContainer.new()
	vc_row.add_theme_constant_override("h_separation", 6)
	for vc in DataRegistry.get_list("appearance_presets", "voices"):
		var id := str(vc["id"])
		var btn := Button.new()
		btn.text = str(vc["name"])
		btn.pressed.connect(func(): _profile["voice_id"] = id; _refresh_all())
		vc_row.add_child(btn)
		_voice_btns[id] = btn
	vbox.add_child(vc_row)

	# Arms / Morphology Point-Buy Tradeoff
	vbox.add_child(_sub_label("ARME / MORPHOLOGIE (POINT-BUY-TRADEOFF)"))
	var arm_row := HBoxContainer.new()
	arm_row.add_theme_constant_override("separation", 6)
	for m in DataRegistry.get_list("morphology"):
		var id := str(m["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_morphology(id))
		arm_row.add_child(btn)
		_arm_btns[id] = btn
	vbox.add_child(arm_row)

	var warn_panel := PanelContainer.new()
	warn_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#261522", "#E63956", 1, 3, 0.9))
	_arm_warn_lbl = Label.new()
	_arm_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arm_warn_lbl.add_theme_font_size_override("font_size", 12)
	_arm_warn_lbl.add_theme_color_override("font_color", Color("#FF9BB0"))
	warn_panel.add_child(_arm_warn_lbl)
	vbox.add_child(warn_panel)

	return panel


func _build_center_preview_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.0
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style())

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	vbox.add_child(_section_label("[AUSSEHEN & WUSEL-ERKENNBARKEIT]"))

	_portrait = PortraitRenderer.new()
	_portrait.custom_minimum_size = Vector2(320, 340)
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_portrait)

	# Hairstyle
	vbox.add_child(_sub_label("FRISUR"))
	var hs_row := HFlowContainer.new()
	hs_row.add_theme_constant_override("h_separation", 5)
	hs_row.add_theme_constant_override("v_separation", 5)
	for hs in DataRegistry.get_list("appearance_presets", "hairstyles"):
		var id := str(hs["id"])
		var btn := Button.new()
		btn.text = str(hs["name"])
		btn.pressed.connect(func(): _profile["hairstyle_id"] = id; _refresh_all())
		hs_row.add_child(btn)
		_hair_style_btns[id] = btn
	vbox.add_child(hs_row)

	# Hair Color
	vbox.add_child(_sub_label("HAARFARBE (IM WUSEL-SPRITE SOFORT SICHTBAR)"))
	var hc_row := HFlowContainer.new()
	hc_row.add_theme_constant_override("h_separation", 5)
	for hc in DataRegistry.get_list("appearance_presets", "hair_colors"):
		var hx := str(hc["hex"])
		var btn := Button.new()
		btn.text = str(hc["name"])
		btn.pressed.connect(func(): _profile["hair_color_hex"] = hx; _refresh_all())
		hc_row.add_child(btn)
		_hair_color_btns[hx] = btn
	vbox.add_child(hc_row)

	# Face & Outfit
	vbox.add_child(_sub_label("GESICHT / VISIER & OUTFIT-FARBE"))
	var fc_row := HFlowContainer.new()
	fc_row.add_theme_constant_override("h_separation", 5)
	for fc in DataRegistry.get_list("appearance_presets", "face_presets"):
		var id := str(fc["id"])
		var btn := Button.new()
		btn.text = str(fc["name"])
		btn.pressed.connect(func(): _profile["face_id"] = id; _refresh_all())
		fc_row.add_child(btn)
		_face_btns[id] = btn
	vbox.add_child(fc_row)

	var ot_row := HFlowContainer.new()
	ot_row.add_theme_constant_override("h_separation", 5)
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
	vbox.add_child(ot_row)

	return panel


func _build_right_skills_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.95
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style())

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_child(_section_label("[SKILLS & AUGMENTATION]"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)
	_points_left_lbl = Label.new()
	_points_left_lbl.add_theme_font_size_override("font_size", 15)
	_points_left_lbl.add_theme_color_override("font_color", Color("#F2B134"))
	top_row.add_child(_points_left_lbl)
	vbox.add_child(top_row)

	for sk in DataRegistry.get_list("skills"):
		var sid := str(sk["id"])
		var sk_box := VBoxContainer.new()
		sk_box.add_theme_constant_override("separation", 3)

		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = str(sk["name"])
		lbl.custom_minimum_size = Vector2(120, 0)
		lbl.add_theme_color_override("font_color", Color(str(sk.get("color", "#EAF2FA"))))
		row.add_child(lbl)

		var minus_b := Button.new()
		minus_b.text = "-"
		minus_b.custom_minimum_size = Vector2(30, 0)
		UiThemeFactory.style_button(minus_b, false)
		minus_b.pressed.connect(func(): _adjust_skill(sid, -1))
		row.add_child(minus_b)

		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 10
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 18)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(str(sk.get("color", "#22E3FF")))
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", UiThemeFactory.make_panel_style("#0B1220", "#2A4163", 1, 2, 1.0))
		row.add_child(bar)
		_skill_bars[sid] = bar

		var plus_b := Button.new()
		plus_b.text = "+"
		plus_b.custom_minimum_size = Vector2(30, 0)
		UiThemeFactory.style_button(plus_b, false)
		plus_b.pressed.connect(func(): _adjust_skill(sid, 1))
		row.add_child(plus_b)

		var v_lbl := Label.new()
		v_lbl.custom_minimum_size = Vector2(42, 0)
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v_lbl)
		_skill_val_lbls[sid] = v_lbl
		sk_box.add_child(row)

		var desc := Label.new()
		desc.text = str(sk.get("effect_formula", ""))
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", Color("#8AA1BC"))
		sk_box.add_child(desc)

		vbox.add_child(sk_box)

	# Live Gameplay Impact Box
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#122138", "#F2B134", 1, 4, 0.95))
	_stats_summary_lbl = Label.new()
	_stats_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_summary_lbl.add_theme_font_size_override("font_size", 13)
	_stats_summary_lbl.add_theme_color_override("font_color", Color("#EAF2FA"))
	stat_panel.add_child(_stats_summary_lbl)
	vbox.add_child(stat_panel)

	# Cyberware Capacity Preview (Todo M5 Ripperdocs!)
	var cw_box := VBoxContainer.new()
	_cw_cap_lbl = Label.new()
	_cw_cap_lbl.add_theme_font_size_override("font_size", 12)
	_cw_cap_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
	cw_box.add_child(_cw_cap_lbl)
	_cw_cap_bar = ProgressBar.new()
	_cw_cap_bar.min_value = 0
	_cw_cap_bar.max_value = 80
	_cw_cap_bar.value = 0
	_cw_cap_bar.show_percentage = false
	_cw_cap_bar.custom_minimum_size = Vector2(0, 14)
	_cw_cap_bar.add_theme_stylebox_override("background", UiThemeFactory.make_panel_style("#0B1220", "#22E3FF", 1, 2, 1.0))
	cw_box.add_child(_cw_cap_bar)
	vbox.add_child(cw_box)

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(filler)

	# Launch Vector CTA
	var launch_btn := Button.new()
	launch_btn.text = ">>  LAUNCH VECTOR  (INS SCHIFF STARTEN)  >>"
	launch_btn.custom_minimum_size = Vector2(0, 52)
	UiThemeFactory.style_cta_button(launch_btn)
	launch_btn.pressed.connect(_on_launch_pressed)
	vbox.add_child(launch_btn)

	return panel


func _section_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("#22E3FF"))
	return l


func _sub_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color("#8AA1BC"))
	return l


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
	_profile["face_id"] = "sharp_smirk"
	_profile["skin_hex"] = "#F4D4BC"
	_profile["outfit_primary_hex"] = "#DCE6F0"
	_profile["outfit_trim_hex"] = "#22E3FF"
	_profile["skills"] = {"charisma": 4, "piloting": 4, "engineering": 3, "physique": 2, "subterfuge": 4, "tactics": 2}
	_name_edit.text = "Nova"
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
	_profile["face_id"] = "calm_focused"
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
	_profile["face_id"] = "calm_focused"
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
		UiThemeFactory.style_button(_hair_color_btns[hx], hx == str(_profile["hair_color_hex"]), hx)
	for id in _face_btns.keys():
		UiThemeFactory.style_button(_face_btns[id], id == str(_profile["face_id"]))
	for ot in DataRegistry.get_list("appearance_presets", "outfit_colors"):
		var oid := str(ot["id"])
		var active := str(ot["primary"]) == str(_profile["outfit_primary_hex"]) and str(ot["trim"]) == str(_profile["outfit_trim_hex"])
		UiThemeFactory.style_button(_outfit_btns[oid], active, str(ot["trim"]))

	for m in DataRegistry.get_list("morphology"):
		var mid := str(m["id"])
		var cost := GameState.get_arm_skill_cost(sp_id, mid)
		var btn: Button = _arm_btns[mid]
		btn.text = "%d Arme (%s)" % [int(m["arm_count"]), "0 Pkt" if cost == 0 else "-%d Pkt" % cost]
		UiThemeFactory.style_button(btn, mid == morph_id, "#F2B134" if mid != "arms_2" else "#22E3FF")

	_arm_warn_lbl.text = "%s — %s" % [str(morph.get("name", "")), str(morph.get("summary", ""))]
	_custom_box.visible = str(_profile["pronoun_id"]) == "custom"
	_refresh_pronoun_sample()

	# Skills & Live Totals
	var budget := _get_available_skill_budget()
	var spent := _get_spent_points()
	var left := budget - spent
	_points_left_lbl.text = "PUNKTE FREI: %d / %d" % [left, budget]
	var bonuses: Dictionary = sp.get("starting_skill_bonuses", {})
	for sid in _skill_bars.keys():
		var base_v := int(_profile["skills"].get(sid, 1))
		var sp_b := int(bonuses.get(sid, 0))
		var eff := maxi(0, base_v + sp_b)
		(_skill_bars[sid] as ProgressBar).value = eff
		var lbl: Label = _skill_val_lbls[sid]
		lbl.text = "%d (%+d)" % [eff, sp_b] if sp_b != 0 else "%d" % eff

	# Preview derived gameplay impact via GameState helpers
	var prev_saved := GameState.captain
	GameState.captain = _profile
	var max_carry := GameState.get_captain_max_carry_kg()
	var cw_cap := GameState.get_captain_cyberware_cap()
	var heat_pct := roundi(GameState.get_captain_customs_heat() * 100.0)
	GameState.captain = prev_saved

	var pod_tag := "  [SOLO SCHWERE AUSSEN-PODS!]" if max_carry >= 110.0 else "  (Schwere Pods: Logistik-Bot nötig)"
	_stats_summary_lbl.text = "MAX TRAGLAST: %.0f kg%s\nZOLL-AUFFÄLLIGKEIT: %+d%%   |   SPEZIES-TRAITS: %s" % [
		max_carry,
		pod_tag,
		heat_pct,
		", ".join(sp.get("traits", [])),
	]
	_cw_cap_lbl.text = "CYBERWARE-KAPAZITÄT (RIPPERDOC M5):  0 / %d CAP  (+20 OVERCLOCK-ZONE)" % cw_cap
	_cw_cap_bar.max_value = maxf(40.0, float(cw_cap))

	_portrait.set_profile(_profile)


func _on_launch_pressed() -> void:
	# Bake species bonuses into effective captain skills cleanly for gameplay
	var sp := DataRegistry.get_by_id("species", str(_profile["species_id"]))
	var bonuses: Dictionary = sp.get("starting_skill_bonuses", {})
	var final_prof := _profile.duplicate(true)
	for sid in bonuses.keys():
		final_prof["skills"][sid] = maxi(0, int(final_prof["skills"].get(sid, 1)) + int(bonuses[sid]))
	GameState.set_captain_profile(final_prof)
	get_tree().change_scene_to_file(DECK_SCENE_PATH)
