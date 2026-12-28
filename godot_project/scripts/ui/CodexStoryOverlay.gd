class_name CodexStoryOverlay
extends Control
## Multi-Chapter Story Campaign Tracker ("DAS KESTREL-VEKTOR-PROTOKOLL"), Faction Reputation
## Monitor & Unlockable Sci-Fi Lore Codex Overlay (`[L]` Key — v0.1.2)!

signal codex_closed()
signal finale_choice_made(choice_id: String, summary: String)

var _panel: PanelContainer
var _story_title_lbl: Label
var _story_obj_lbl: Label
var _story_summary_lbl: Label
var _story_meter: SegmentedMeter
var _rep_box: VBoxContainer
var _lore_list: VBoxContainer
var _finale_box: HBoxContainer
var _active_cat: String = "ALLE"
var _cat_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -490
	_panel.offset_right = 490
	_panel.offset_top = -310
	_panel.offset_bottom = 310
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#F2B134", 2, 10, 0.97, "#F2B134"))
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var hleft := VBoxContainer.new()
	hleft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hleft)
	var t_lbl := UiThemeFactory.make_label("📖 LOGBUCH, HAUPTSTORY & LORE-CODEX [L]", 18, "#F2B134", true)
	var s_lbl := UiThemeFactory.make_label("DAS KESTREL-VEKTOR-PROTOKOLL  •  Fraktions-Ruf & freigeschaltete Sektor-Archive", 11, "#8CA7C4")
	hleft.add_child(t_lbl)
	hleft.add_child(s_lbl)
	var close_b := Button.new()
	close_b.text = "SCHLIESSEN [ESC / L]"
	UiThemeFactory.style_button(close_b, false, "#8CA7C4")
	close_b.pressed.connect(close_codex)
	hdr.add_child(close_b)

	# Top Story Campaign Briefing Card
	var scard := PanelContainer.new()
	scard.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0E1D34", "#22E3FF", 1, 7, 0.95, "#22E3FF"))
	root.add_child(scard)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	scard.add_child(sv)

	var st_row := HBoxContainer.new()
	_story_title_lbl = UiThemeFactory.make_label("KAPITEL 1", 15, "#22E3FF", true)
	_story_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_row.add_child(_story_title_lbl)
	_story_meter = SegmentedMeter.new()
	_story_meter.custom_minimum_size = Vector2(160, 14)
	st_row.add_child(_story_meter)
	sv.add_child(st_row)

	_story_summary_lbl = UiThemeFactory.make_label("", 12, "#DCE6F0")
	_story_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	sv.add_child(_story_summary_lbl)

	_story_obj_lbl = UiThemeFactory.make_label("", 12, "#3CE89E", true)
	_story_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	sv.add_child(_story_obj_lbl)

	# Interactive Chapter 5 Finale Choice Buttons (visible when player reaches Stage 4 in Solis-Zentrum!)
	_finale_box = HBoxContainer.new()
	_finale_box.add_theme_constant_override("separation", 8)
	_finale_box.visible = false
	for pair in [
		["freeport_publish", "📢 BEWEISE VERÖFFENTLICHEN (Freihafen frei! +4500 Cr)", "#3CE89E"],
		["cartel_sell", "💀 AN KOBAL-KARTELL VERKAUFEN (+7000 Cr, Kartell +40)", "#FF3E8A"],
		["cpc_charter", "⚖ CPC-FREIBRIEF AUSHANDELN (+5000 Cr, 0 Sterne!)", "#22E3FF"],
	]:
		var fb := Button.new()
		fb.text = str(pair[1])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_button(fb, true, str(pair[2]))
		var cid := str(pair[0])
		fb.pressed.connect(func(): _choose_finale(cid))
		_finale_box.add_child(fb)
	sv.add_child(_finale_box)

	# Bottom Split: Left = Faction Reputation | Right = Filterable Lore Codex
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root.add_child(split)

	var rcard := PanelContainer.new()
	rcard.custom_minimum_size = Vector2(265, 0)
	rcard.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B172B", "#26466B", 1, 6, 0.94))
	split.add_child(rcard)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rcard.add_child(rv)
	rv.add_child(UiThemeFactory.make_label("FRAKTIONS-RUF", 13, "#F2B134", true))
	_rep_box = VBoxContainer.new()
	_rep_box.add_theme_constant_override("separation", 8)
	rv.add_child(_rep_box)

	var lcol := VBoxContainer.new()
	lcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lcol.add_theme_constant_override("separation", 6)
	split.add_child(lcol)

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 5)
	for cat in ["ALLE", "STORY", "FRAKTIONEN", "SYSTEME", "SPEZIES", "TECHNIK"]:
		var cb := Button.new()
		cb.text = str(cat)
		cb.add_theme_font_size_override("font_size", 11)
		UiThemeFactory.style_button(cb, cat == _active_cat, "#22E3FF")
		var c_id := str(cat)
		cb.pressed.connect(func():
			_active_cat = c_id
			_refresh_lore()
		)
		crow.add_child(cb)
		_cat_btns[cat] = cb
	lcol.add_child(crow)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lcol.add_child(scroll)
	_lore_list = VBoxContainer.new()
	_lore_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_lore_list)


func open_codex() -> void:
	_refresh_story()
	_refresh_reputation()
	_refresh_lore()
	visible = true


func close_codex() -> void:
	visible = false
	codex_closed.emit()


func _refresh_story() -> void:
	var st := clampi(GameState.story_stage, 0, 5)
	var ch := DataRegistry.get_by_id("story_lore", "chapter_%d" % st)
	_story_title_lbl.text = "★ %s" % str(ch.get("title", "Kapitel %d" % (st + 1)))
	_story_summary_lbl.text = str(ch.get("summary", ""))
	_story_obj_lbl.text = "AKTUELLES ZIEL: " + str(ch.get("objective", ""))
	_story_meter.set_values(st + 1, 6, Color("#3CE89E") if st >= 5 else Color("#22E3FF"))
	_finale_box.visible = (st == 4 and GameState.current_system_id == "solis_zentrum")


func _refresh_reputation() -> void:
	for ch in _rep_box.get_children():
		ch.queue_free()
	var defs := [
		["freight_guild", "Frachtführer-Gilde", "#3CE89E"],
		["cpc_customs", "CPC-Zollkommando", "#22E3FF"],
		["kobal_cartel", "Kobal-Kartell", "#FF3E8A"],
	]
	for d in defs:
		var fid := str(d[0])
		var rep := int(GameState.faction_rep.get(fid, 0))
		var lbl := UiThemeFactory.make_label("%s: %+d" % [str(d[1]), rep], 12, str(d[2]), true)
		_rep_box.add_child(lbl)
		var bar := SegmentedMeter.new()
		bar.custom_minimum_size = Vector2(0, 12)
		var segs := clampi(int(round(float(rep + 100) / 20.0)), 0, 10)
		bar.set_values(segs, 10, Color(str(d[2])))
		_rep_box.add_child(bar)


func _refresh_lore() -> void:
	for cat in _cat_btns.keys():
		UiThemeFactory.style_button(_cat_btns[cat], cat == _active_cat, "#22E3FF")
	for ch in _lore_list.get_children():
		ch.queue_free()
	var entries: Array = DataRegistry.get_list("story_lore", "lore_entries")
	for ent in entries:
		var eid := str(ent.get("id", ""))
		var cat := str(ent.get("category", "STORY"))
		if _active_cat != "ALLE" and cat != _active_cat:
			continue
		var unlocked := (eid in GameState.unlocked_lore)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30" if unlocked else "#0A111D", "#2B4D76" if unlocked else "#1B2A40", 1, 5, 0.94))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)
		var h := UiThemeFactory.make_label("[%s] %s" % [cat, str(ent.get("title", "")) if unlocked else "??? (Durch Erkunden & Funk-Kontakte freischalten)"], 12, "#F2B134" if unlocked else "#5D7490", true)
		vb.add_child(h)
		if unlocked:
			var b := UiThemeFactory.make_label(str(ent.get("body", "")), 11, "#DCE6F0")
			b.autowrap_mode = TextServer.AUTOWRAP_WORD
			vb.add_child(b)
		_lore_list.add_child(card)


func _choose_finale(choice_id: String) -> void:
	var summary := ""
	match choice_id:
		"freeport_publish":
			GameState.credits += 4500
			GameState.add_faction_rep("freight_guild", 35)
			summary = "Du hast das Vektor-Protokoll über FREEPORT FM veröffentlicht! Die Handelsrouten bleiben frei (+4500 Cr, Gilde +35)!"
		"cartel_sell":
			GameState.credits += 7000
			GameState.add_faction_rep("kobal_cartel", 40)
			summary = "Das Kobal-Kartell hat den Datensatz teuer bezahlt — du bist der reichste Schmuggler am Rand (+7000 Cr)!"
		_:
			GameState.credits += 5000
			GameState.wanted_stars = 0
			GameState.add_faction_rep("cpc_customs", 35)
			summary = "Der Kernrat gewährt dir einen dauerhaften Freihafen-Freibrief — alle Fahndungssterne gelöscht (+5000 Cr)!"
	GameState.advance_story(5, "finale", choice_id)
	_refresh_story()
	_refresh_reputation()
	finale_choice_made.emit(choice_id, summary)
