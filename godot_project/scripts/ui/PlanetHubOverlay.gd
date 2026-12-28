class_name PlanetHubOverlay
extends Control
## Atmospheric Planet Landing Cutscene + Interactive Starport Bar, Quest & Crew Hub!
##
## Phase 1 (2.4s, skippable): Atmospheric descent cutscene showing the player's actual
## spacecraft descending through planetary clouds onto an illuminated starport landing pad.
## Phase 2: Interactive Planetary Bar & Starport Hub featuring:
##   - Animated talking Bartender Portrait (PortraitRenderer with facial expressions + lip-sync!)
##   - Local Bar Drinks & Rumor Feed
##   - Inter-System Quest Board (Accept new contracts + Turn in completed contracts for Credits!)
##   - Local Bar Crew Recruits & Full Starport Hull Repair + Launch back to Orbit!

signal launched_to_orbit()
signal crew_hired(crew_def: Dictionary)
signal ship_repaired_full()

var _planet_data: Dictionary = {}
var _system_data: Dictionary = {}
var _ship_tex: Texture2D = null
var _rng := RandomNumberGenerator.new()

# Cutscene state
var _cutscene_active: bool = false
var _cutscene_t: float = 0.0
var _cutscene_canvas: Control

# Hub UI
var _hub_panel: PanelContainer
var _bar_title_lbl: Label
var _starport_lbl: Label
var _credits_lbl: Label
var _bartender_portrait: PortraitRenderer
var _dialogue_lbl: Label
var _rumor_lbl: Label
var _drink_btn: Button
var _quests_box: VBoxContainer
var _crew_box: VBoxContainer
var _local_recruits: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 1. Atmospheric Cutscene Canvas
	_cutscene_canvas = Control.new()
	_cutscene_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutscene_canvas.visible = false
	_cutscene_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_cutscene_canvas.draw.connect(_draw_landing_cutscene)
	_cutscene_canvas.gui_input.connect(_on_cutscene_input)
	add_child(_cutscene_canvas)

	# 2. Planetary Hub & Bar Panel
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.90)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_hub_panel = PanelContainer.new()
	_hub_panel.set_anchors_preset(Control.PRESET_CENTER)
	_hub_panel.offset_left = -540
	_hub_panel.offset_top = -315
	_hub_panel.offset_right = 540
	_hub_panel.offset_bottom = 315
	_hub_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#22E3FF", 2, 10, 0.97, "#22E3FF"))
	add_child(_hub_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_hub_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_left := VBoxContainer.new()
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)
	_bar_title_lbl = UiThemeFactory.make_label("BAR: ZUR ROSTIGEN DÜSE", 20, "#22E3FF", true)
	_starport_lbl = UiThemeFactory.make_label("VESPERA-IV  //  VESPERA-HAFEN SEKTOR 7", 12, "#8CA7C4")
	h_left.add_child(_bar_title_lbl)
	h_left.add_child(_starport_lbl)

	_credits_lbl = UiThemeFactory.make_label("1200 Cr", 15, "#3CE89E", true)
	hdr.add_child(_credits_lbl)

	var rep_btn := Button.new()
	rep_btn.text = "HÜLLE REPARIEREN (120 Cr)"
	rep_btn.custom_minimum_size = Vector2(205, 36)
	UiThemeFactory.style_button(rep_btn, false, "#F2B134")
	rep_btn.pressed.connect(_on_repair_ship)
	hdr.add_child(rep_btn)

	var launch_btn := Button.new()
	launch_btn.text = "🚀 ZURÜCK INS ORBIT"
	launch_btn.custom_minimum_size = Vector2(185, 36)
	UiThemeFactory.style_button(launch_btn, true, "#3CE89E")
	launch_btn.pressed.connect(_on_launch_orbit)
	hdr.add_child(launch_btn)

	# Main 3-Column Body: [Bartender & Rumors] | [Quests & Contracts] | [Bar Crew Recruits]
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root_v.add_child(cols)

	# Column 1: Animated Bartender Portrait + Drink + Rumors
	var c1 := PanelContainer.new()
	c1.custom_minimum_size = Vector2(310, 0)
	c1.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c1)
	var v1 := VBoxContainer.new()
	v1.add_theme_constant_override("separation", 8)
	c1.add_child(v1)

	_bartender_portrait = PortraitRenderer.new()
	_bartender_portrait.show_wusel_preview = false
	_bartender_portrait.custom_minimum_size = Vector2(280, 210)
	v1.add_child(_bartender_portrait)

	_dialogue_lbl = UiThemeFactory.make_label("Willkommen, Captain!", 12, "#DCE6F0")
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dialogue_lbl.custom_minimum_size = Vector2(0, 74)
	v1.add_child(_dialogue_lbl)

	_drink_btn = Button.new()
	_drink_btn.text = "DRINK BESTELLEN (35 Cr) — GERÜCHT HÖREN"
	_drink_btn.custom_minimum_size = Vector2(0, 34)
	UiThemeFactory.style_button(_drink_btn, true, "#F2B134")
	_drink_btn.pressed.connect(_on_order_drink)
	v1.add_child(_drink_btn)

	_rumor_lbl = UiThemeFactory.make_label("", 11, "#F2B134")
	_rumor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_rumor_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v1.add_child(_rumor_lbl)

	# Column 2: Inter-System Quest & Contract Board
	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c2)
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 8)
	c2.add_child(v2)
	v2.add_child(UiThemeFactory.make_label("AUFTRÄGE & STERNEN-VERTRÄGE", 13, "#22E3FF", true))
	var sc2 := ScrollContainer.new()
	sc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sc2)
	_quests_box = VBoxContainer.new()
	_quests_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_box.add_theme_constant_override("separation", 8)
	sc2.add_child(_quests_box)

	# Column 3: Bar Crew Hiring Corner
	var c3 := PanelContainer.new()
	c3.custom_minimum_size = Vector2(315, 0)
	c3.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c3)
	var v3 := VBoxContainer.new()
	v3.add_theme_constant_override("separation", 8)
	c3.add_child(v3)
	v3.add_child(UiThemeFactory.make_label("BAR-CREW ANHEUERN", 13, "#3CE89E", true))
	var sc3 := ScrollContainer.new()
	sc3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v3.add_child(sc3)
	_crew_box = VBoxContainer.new()
	_crew_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crew_box.add_theme_constant_override("separation", 8)
	sc3.add_child(_crew_box)

	# Keep cutscene canvas above dim backdrop when active
	move_child(_cutscene_canvas, get_child_count() - 1)


func begin_landing(system_def: Dictionary, ship_hull_path: String, skip_cutscene: bool = false) -> void:
	_system_data = system_def
	_planet_data = system_def.get("planet_bar", {})
	_ship_tex = PortraitRenderer.load_tex(ship_hull_path)
	_local_recruits.clear()
	var bname := str(_planet_data.get("bar_name", "Bar"))
	var q_pick: String = str(["tiny_tinkerer", "giant_loader", "holo_mystic"][_rng.randi() % 3])
	_local_recruits.append(NpcGenerator.generate_quirky_specialist(_rng, q_pick, bname, false))
	_local_recruits.append(NpcGenerator.generate_crew_candidate(_rng, bname, false))

	visible = true
	if skip_cutscene:
		_enter_hub_ui()
	else:
		_cutscene_active = true
		_cutscene_t = 0.0
		_hub_panel.visible = false
		_cutscene_canvas.visible = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_ui_motif"):
			am.call("play_ui_motif", "dock_complete")


func _process(delta: float) -> void:
	if not visible or not _cutscene_active:
		return
	_cutscene_t += delta
	_cutscene_canvas.queue_redraw()
	if _cutscene_t >= 2.55:
		_enter_hub_ui()


func _on_cutscene_input(event: InputEvent) -> void:
	if not _cutscene_active:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_enter_hub_ui()


func _enter_hub_ui() -> void:
	_cutscene_active = false
	_cutscene_canvas.visible = false
	_hub_panel.visible = true

	var accent := str(_planet_data.get("accent_color", "#22E3FF"))
	_hub_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", accent, 2, 10, 0.97, accent))
	_bar_title_lbl.text = "🍸 %s" % str(_planet_data.get("bar_name", "RAUMHAFEN-BAR"))
	_bar_title_lbl.add_theme_color_override("font_color", Color(accent))
	_starport_lbl.text = "%s  //  %s  (%s)" % [
		str(_planet_data.get("planet_name", "PLANET")),
		str(_planet_data.get("starport_name", "Raumhafen")),
		str(_system_data.get("name", "")),
	]
	_credits_lbl.text = "%d Cr" % GameState.credits
	_drink_btn.text = "%s (%d Cr) — GERÜCHT" % [str(_planet_data.get("drink_name", "Drink")), int(_planet_data.get("drink_price", 40))]

	var bprof := {
		"species_id": "human",
		"morphology_id": "arms_2",
		"body_type_id": str(_planet_data.get("bartender_body", "athletic_f")),
		"hairstyle_id": "standard",
		"hair_color_hex": str(_planet_data.get("bartender_hair", "#F2B134")),
		"facial_hair_id": "none",
		"face_id": "sharp_smirk",
		"skin_hex": "#EAC0A2",
		"outfit_trim_hex": accent,
	}
	_bartender_portrait.set_profile(bprof)
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(3.2)
	_dialogue_lbl.text = "%s:\n„%s“" % [str(_planet_data.get("bartender_name", "Barkeeper")), str(_planet_data.get("greeting", "Willkommen!"))]
	var rumors: Array = _planet_data.get("rumors", [])
	_rumor_lbl.text = "GERÜCHT: " + str(rumors[0]) if not rumors.is_empty() else ""

	_rebuild_quests_ui()
	_rebuild_crew_ui()
	# Story Campaign Auto-Progression on key planetary bar visits!
	var sys_id := str(_system_data.get("id", ""))
	if sys_id == "kestrel_rand" and GameState.story_stage == 1:
		GameState.advance_story(2)
		GameState.unlock_lore("valkyr_conspiracy")
		_dialogue_lbl.text = "%s:\n„Ich hab deine Vektor-Blackbox entschlüsselt! Spur führt zur Schmelze Argus-9 im VALKYR-GÜRTEL — schau ins Logbuch [L]!“" % str(_planet_data.get("bartender_name", "Maren"))
	elif sys_id == "nyx_nebel" and GameState.story_stage == 3:
		GameState.advance_story(4)
		GameState.unlock_lore("nyx_underworld")
		_dialogue_lbl.text = "%s:\n„Hier ist der Transponder-Generalschlüssel! Jetzt ab ins SOLIS-ZENTRUM — dort entscheidest du über das Schicksal des Freihafens!“" % str(_planet_data.get("bartender_name", "Lyra"))
	elif sys_id == "solis_zentrum" and GameState.story_stage == 4:
		_dialogue_lbl.text = "%s:\n„Das Vektor-Protokoll ist bereit! Öffne nach dem Start dein Logbuch [L] im Orbit, um deine finale Entscheidung zu treffen!“" % str(_planet_data.get("bartender_name", "Soren"))
	EventBus.planet_landed.emit(str(_planet_data.get("location_id", "")), str(_planet_data.get("planet_name", "")))


func _rebuild_quests_ui() -> void:
	for ch in _quests_box.get_children():
		ch.queue_free()
	_credits_lbl.text = "%d Cr" % GameState.credits
	var here_loc := str(_planet_data.get("location_id", ""))
	var here_sys := str(_system_data.get("id", ""))

	# 1. Active Quests completable RIGHT HERE!
	for q in GameState.active_quests:
		var is_turnin := (str(q.get("target_location", "")) == here_loc or str(q.get("target_system", "")) == here_sys)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#102238", "#3CE89E" if is_turnin else "#F2B134", 1, 6, 0.94))
		_quests_box.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		v.add_child(UiThemeFactory.make_label("★ AKTIV: %s (+%d Cr)" % [str(q["title"]), int(q["reward_credits"])], 12, "#3CE89E" if is_turnin else "#F2B134", true))
		var sl := UiThemeFactory.make_label(str(q.get("summary", "")), 11, "#C8DAEC")
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(sl)
		if is_turnin and str(q.get("target_location", "")) == here_loc:
			var done_btn := Button.new()
			done_btn.text = "✔ AUFTRAG ABGEBEN & +%d Cr KASSIEREN" % int(q["reward_credits"])
			done_btn.custom_minimum_size = Vector2(0, 30)
			UiThemeFactory.style_button(done_btn, true, "#3CE89E")
			var qid := str(q["id"])
			done_btn.pressed.connect(func(): _complete_quest(qid))
			v.add_child(done_btn)

	# 2. New Available Quests in this System!
	for qdef in _system_data.get("quests", []):
		var qid := str(qdef["id"])
		if qid in GameState.completed_quest_ids or _is_quest_active(qid):
			continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0E1D33", "#22E3FF", 1, 6, 0.92))
		_quests_box.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		v.add_child(UiThemeFactory.make_label("%s  (+%d Cr)" % [str(qdef["title"]), int(qdef["reward_credits"])], 12, "#22E3FF", true))
		var sl := UiThemeFactory.make_label("%s\nAuftraggeber: %s" % [str(qdef.get("summary", "")), str(qdef.get("giver", ""))], 11, "#C8DAEC")
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(sl)
		var acc_btn := Button.new()
		acc_btn.text = "AUFTRAG ANNEHMEN"
		acc_btn.custom_minimum_size = Vector2(0, 28)
		UiThemeFactory.style_button(acc_btn, true, "#22E3FF")
		acc_btn.pressed.connect(func(): _accept_quest(qdef))
		v.add_child(acc_btn)

	if _quests_box.get_child_count() == 0:
		_quests_box.add_child(UiThemeFactory.make_label("Alle lokalen Aufträge erledigt! Öffne die Galaxie-Sternenkarte [M] für neue Systeme & Verträge.", 12, "#8CA7C4"))


func _is_quest_active(qid: String) -> bool:
	for q in GameState.active_quests:
		if str(q.get("id", "")) == qid:
			return true
	return false


func _accept_quest(qdef: Dictionary) -> void:
	GameState.active_quests.append(qdef.duplicate(true))
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.2)
	_dialogue_lbl.text = "%s:\n„Abgemacht! Zielkoordinaten sind auf deiner Sternenkarte [M] markiert.“" % str(_planet_data.get("bartender_name", "Barkeeper"))
	EventBus.log_message.emit("AUFTRAG", "Neuer Vertrag angenommen: %s (+%d Cr)!" % [str(qdef["title"]), int(qdef["reward_credits"])])
	_rebuild_quests_ui()


func _complete_quest(qid: String) -> void:
	for i in range(GameState.active_quests.size()):
		if str(GameState.active_quests[i].get("id", "")) == qid:
			var q: Dictionary = GameState.active_quests[i]
			var rew := int(q.get("reward_credits", 1000))
			GameState.credits += rew
			GameState.completed_contracts += 1
			GameState.completed_quest_ids.append(qid)
			GameState.active_quests.remove_at(i)
			_bartender_portrait.set_expression("happy")
			_bartender_portrait.speak_for(2.8)
			_dialogue_lbl.text = "%s:\n„Erstklassige Arbeit, Captain! +%d Cr direkt auf dein Konto überwiesen.“" % [str(_planet_data.get("bartender_name", "Barkeeper")), rew]
			EventBus.log_message.emit("AUFTRAG", "Vertrag abgeschlossen: %s (+%d Cr)!" % [str(q["title"]), rew])
			_rebuild_quests_ui()
			return


func _rebuild_crew_ui() -> void:
	for ch in _crew_box.get_children():
		ch.queue_free()
	for i in range(_local_recruits.size()):
		var cand: Dictionary = _local_recruits[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#102238", "#2B4A6E", 1, 6, 0.92))
		_crew_box.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		card.add_child(h)
		var pr := PortraitRenderer.new()
		pr.compact_card_mode = true
		pr.show_wusel_preview = false
		pr.custom_minimum_size = Vector2(58, 66)
		pr.set_profile(cand.get("profile", {}))
		h.add_child(pr)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UiThemeFactory.make_label(str(cand.get("name", "Crew")), 12, "#DCE6F0", true))
		v.add_child(UiThemeFactory.make_label(str(cand.get("role_title", "")), 10, "#8CA7C4"))
		var cost := int(cand.get("hire_cost", 650))
		var btn := Button.new()
		btn.text = "ANHEUERN (-%d Cr)" % cost
		btn.custom_minimum_size = Vector2(0, 26)
		UiThemeFactory.style_button(btn, GameState.credits >= cost, "#3CE89E")
		var idx := i
		btn.pressed.connect(func(): _hire_local_crew(idx))
		v.add_child(btn)


func _hire_local_crew(idx: int) -> void:
	if idx < 0 or idx >= _local_recruits.size():
		return
	var cand: Dictionary = _local_recruits[idx]
	var cost := int(cand.get("hire_cost", 650))
	if GameState.credits < cost:
		_bartender_portrait.set_expression("worried")
		_bartender_portrait.speak_for(1.8)
		_dialogue_lbl.text = "Nicht genug Credits (%d Cr benötigt)!" % cost
		return
	GameState.credits -= cost
	_local_recruits.remove_at(idx)
	crew_hired.emit(cand)
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.0)
	_dialogue_lbl.text = "%s geht direkt an Bord deines Schiffs!" % str(cand.get("name", "Crew"))
	_credits_lbl.text = "%d Cr" % GameState.credits
	_rebuild_crew_ui()


func _on_order_drink() -> void:
	var price := int(_planet_data.get("drink_price", 40))
	if GameState.credits < price:
		_bartender_portrait.set_expression("worried")
		_bartender_portrait.speak_for(1.6)
		_dialogue_lbl.text = "Sorry Captain, ohne Credits bleibt das Glas leer!"
		return
	GameState.credits -= price
	_credits_lbl.text = "%d Cr" % GameState.credits
	var rumors: Array = _planet_data.get("rumors", [])
	var rtxt := str(rumors[_rng.randi_range(0, rumors.size() - 1)]) if not rumors.is_empty() else "Alles ruhig im Sektor."
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.6)
	_dialogue_lbl.text = "%s schenkt ein:\n„Auf einen guten Flug, Captain!“" % str(_planet_data.get("bartender_name", "Barkeeper"))
	_rumor_lbl.text = "NEUES GERÜCHT:\n" + rtxt


func _on_repair_ship() -> void:
	if GameState.credits < 120:
		_dialogue_lbl.text = "Raumhafen-Mechaniker brauchen 120 Cr für die Komplett-Reparatur."
		return
	GameState.credits -= 120
	_credits_lbl.text = "%d Cr" % GameState.credits
	ship_repaired_full.emit()
	_dialogue_lbl.text = "Raumhafen-Crew hat alle Hüllenschäden behoben (-120 Cr)!"


func _on_launch_orbit() -> void:
	visible = false
	launched_to_orbit.emit()


func _draw_landing_cutscene() -> void:
	## Atmospheric Planetary Descent Cutscene: Sky Gradient -> Cloud Bands -> Illuminated Starport Pad -> Descending Player Ship!
	var vp := _cutscene_canvas.size
	var mono := UiThemeFactory.get_mono_font()
	var disp := UiThemeFactory.get_display_font()
	var atmo := Color(str(_planet_data.get("atmosphere_color", "#1E4C78")))
	var accent := Color(str(_planet_data.get("accent_color", "#22E3FF")))
	var t := clampf(_cutscene_t / 2.55, 0.0, 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 2.4)

	# 1. Atmospheric Sky Horizon Gradient
	for i in range(28):
		var f0 := float(i) / 28.0
		var f1 := float(i + 1) / 28.0
		var col := Color(0.02, 0.04, 0.09).lerp(atmo, pow(f0, 1.35))
		_cutscene_canvas.draw_rect(Rect2(0, f0 * vp.y * 0.78, vp.x, (f1 - f0) * vp.y * 0.78 + 2.0), col)

	# 2. Starport Ground Plateau & Perspective Landing Pad
	var ground_y := vp.y * 0.74
	_cutscene_canvas.draw_rect(Rect2(0, ground_y, vp.x, vp.y - ground_y), atmo.darkened(0.68))
	_cutscene_canvas.draw_line(Vector2(0, ground_y), Vector2(vp.x, ground_y), accent, 2.5)
	# Distant starport city skyline silhouettes
	var cx := vp.x * 0.5
	for bx in [-420, -340, -250, 220, 310, 395]:
		var bh := 48.0 + absf(sin(float(bx) * 0.03)) * 68.0
		_cutscene_canvas.draw_rect(Rect2(cx + bx, ground_y - bh, 52, bh), atmo.darkened(0.55))
		_cutscene_canvas.draw_rect(Rect2(cx + bx + 8, ground_y - bh + 10, 36, 4), accent)

	# Illuminated Landing Pad Ellipse + Beacon Lights
	var pad_pos := Vector2(cx, ground_y + 74.0)
	for r_ring in [190.0, 130.0]:
		var pts := PackedVector2Array()
		for k in range(37):
			var a := TAU * float(k) / 36.0
			pts.append(pad_pos + Vector2(cos(a) * r_ring, sin(a) * r_ring * 0.30))
		_cutscene_canvas.draw_polyline(pts, Color(accent.r, accent.g, accent.b, 0.72), 2.4)
	for lx in [-165, -90, 90, 165]:
		var blink := 0.5 + 0.5 * sin(_cutscene_t * 10.0 + float(lx))
		_cutscene_canvas.draw_circle(pad_pos + Vector2(lx, 0), 5.0 + blink * 3.0, Color("#F2B134"))

	# 3. Drifting Atmospheric Clouds
	for ci in range(6):
		var cy := vp.y * (0.20 + float(ci) * 0.09)
		var cx_cloud := fmod(float(ci) * 290.0 + _cutscene_t * (55.0 + float(ci) * 18.0), vp.x + 360.0) - 180.0
		_cutscene_canvas.draw_rect(Rect2(cx_cloud, cy, 240.0, 14.0), Color(0.85, 0.94, 1.0, 0.14))

	# 4. Player Ship descending onto the Starport Pad with Retro-Thruster Plumes!
	var ship_y := lerpf(vp.y * 0.16, pad_pos.y - 34.0, ease_t)
	var ship_scale := lerpf(0.65, 1.15, ease_t)
	var ship_sz := Vector2(260.0, 170.0) * ship_scale
	# Ground shadow growing sharper as ship touches down
	var sh_w := lerpf(70.0, 145.0, ease_t)
	_cutscene_canvas.draw_rect(Rect2(pad_pos.x - sh_w, pad_pos.y - 12, sh_w * 2.0, 24.0), Color(0.01, 0.02, 0.05, 0.25 + 0.45 * ease_t))
	# Retro-thruster glow under hull during descent
	if t < 0.88:
		var fl := (1.0 - t) * 58.0 + sin(_cutscene_t * 36.0) * 8.0
		_cutscene_canvas.draw_circle(Vector2(cx - 50, ship_y + 38), 18.0 + fl * 0.35, Color(accent.r, accent.g, accent.b, 0.45))
		_cutscene_canvas.draw_circle(Vector2(cx + 50, ship_y + 38), 18.0 + fl * 0.35, Color(accent.r, accent.g, accent.b, 0.45))

	if _ship_tex != null:
		_cutscene_canvas.draw_texture_rect(_ship_tex, Rect2(Vector2(cx, ship_y) - ship_sz * 0.5, ship_sz), false)

	# 5. Cinematic Caption Strip
	var stage_txt := "ATMOSPHÄREN-EINTRITT: %s" % str(_planet_data.get("planet_name", "PLANET")) if t < 0.45 else ("LANDEANFLUG: %s" % str(_planet_data.get("starport_name", "RAUMHAFEN")) if t < 0.82 else "TOUCHDOWN — WILLKOMMEN IN '%s'!" % str(_planet_data.get("bar_name", "BAR")))
	_cutscene_canvas.draw_string(disp, Vector2(cx - 340, 68), stage_txt, HORIZONTAL_ALIGNMENT_CENTER, 680, 22, accent)
	_cutscene_canvas.draw_string(mono, Vector2(cx - 340, vp.y - 26), "[KLICK / TASTE] ZWISCHENSEQUENZ ÜBERSPRINGEN", HORIZONTAL_ALIGNMENT_CENTER, 680, 12, Color("#8CA7C4"))
