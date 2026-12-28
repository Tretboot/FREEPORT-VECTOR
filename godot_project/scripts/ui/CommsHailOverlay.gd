class_name CommsHailOverlay
extends Control
## Interactive Ship-to-Ship Hailing, Diplomacy, Trade, Piracy ("Das ist ein Überfall!"),
## Rescue Aid & Physical Boarding / Teleporter Launch Overlay (v0.1.2)!

signal comms_closed()
signal physical_boarding_requested(target_contact: Dictionary, layout_id: String, shields: int)
signal trade_item_acquired(item_id: String, credits_delta: int, label: String)
signal crew_recruited_from_hail(quirky_body_id: String, captain_name: String)

var _target_contact: Dictionary = {}
var _encounter: Dictionary = {}
var _panel: PanelContainer
var _portrait: PortraitRenderer
var _title_lbl: Label
var _telemetry_lbl: Label
var _dialogue_lbl: Label
var _trade_box: VBoxContainer
var _btn_hello: Button
var _btn_trade: Button
var _btn_rob: Button
var _btn_aid: Button
var _btn_board: Button
var _btn_close: Button
var _robbed_already: bool = false
var _aided_already: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -460
	_panel.offset_right = 460
	_panel.offset_top = -295
	_panel.offset_bottom = 295
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#22E3FF", 2, 10, 0.97, "#22E3FF"))
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var hleft := VBoxContainer.new()
	hleft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hleft)
	_title_lbl = UiThemeFactory.make_label("FUNKKANAL // SCHIFF-ZU-SCHIFF", 18, "#22E3FF", true)
	_telemetry_lbl = UiThemeFactory.make_label("", 11, "#8CA7C4")
	hleft.add_child(_title_lbl)
	hleft.add_child(_telemetry_lbl)

	_btn_close = Button.new()
	_btn_close.text = "KANAL SCHLIESSEN [ESC]"
	UiThemeFactory.style_button(_btn_close, false, "#8CA7C4")
	_btn_close.pressed.connect(close_comms)
	hdr.add_child(_btn_close)

	# Portrait + Live Talking Speech Box
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 14)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)

	var pwrap := PanelContainer.new()
	pwrap.custom_minimum_size = Vector2(215, 250)
	pwrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#071020", "#22E3FF", 1, 6, 1.0))
	_portrait = PortraitRenderer.new()
	_portrait.show_wusel_preview = false
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pwrap.add_child(_portrait)
	mid.add_child(pwrap)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	mid.add_child(right_col)

	var dcard := PanelContainer.new()
	dcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dcard.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1C32", "#284A72", 1, 6, 0.95))
	_dialogue_lbl = UiThemeFactory.make_label("", 13, "#EAF2FA")
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dcard.add_child(_dialogue_lbl)
	right_col.add_child(dcard)

	_trade_box = VBoxContainer.new()
	_trade_box.visible = false
	_trade_box.add_theme_constant_override("separation", 5)
	right_col.add_child(_trade_box)

	# 5 Main Ship-to-Ship Interaction Buttons!
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	root.add_child(grid)

	_btn_hello = Button.new()
	_btn_hello.text = "👋 »Hallo! Neuigkeiten & Sektor-Infos?«"
	_btn_hello.custom_minimum_size = Vector2(0, 40)
	_btn_hello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_hello, true, "#22E3FF")
	_btn_hello.pressed.connect(_act_hello)
	grid.add_child(_btn_hello)

	_btn_trade = Button.new()
	_btn_trade.text = "💰 »Handeln — Fracht & Ersatzteile tauschen«"
	_btn_trade.custom_minimum_size = Vector2(0, 40)
	_btn_trade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_trade, true, "#3CE89E")
	_btn_trade.pressed.connect(_act_toggle_trade)
	grid.add_child(_btn_trade)

	_btn_rob = Button.new()
	_btn_rob.text = "🏴‍☠️ »DAS IST EIN ÜBERFALL! Fracht abwerfen!«"
	_btn_rob.custom_minimum_size = Vector2(0, 40)
	_btn_rob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_rob, true, "#E63956")
	_btn_rob.pressed.connect(_act_robbery)
	grid.add_child(_btn_rob)

	_btn_aid = Button.new()
	_btn_aid.text = "🛠 »Hilfe anbieten / Energie & Reparatur«"
	_btn_aid.custom_minimum_size = Vector2(0, 40)
	_btn_aid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_aid, false, "#F2B134")
	_btn_aid.pressed.connect(_act_aid)
	grid.add_child(_btn_aid)

	_btn_board = Button.new()
	_btn_board.text = "⚓ SCHLEUSENBRÜCKE KOPPELN — PHYSISCH AN BORD LAUFEN / ⚡ BEAMEN"
	_btn_board.custom_minimum_size = Vector2(0, 42)
	UiThemeFactory.style_cta_button(_btn_board, "#FF3E8A", "#FF8AC0")
	_btn_board.pressed.connect(_act_board_physically)
	root.add_child(_btn_board)


func open_hail(target_ct: Dictionary) -> void:
	_target_contact = target_ct
	_robbed_already = false
	_aided_already = false
	_trade_box.visible = false

	var enc_id := str(target_ct.get("encounter_id", ""))
	if enc_id.is_empty():
		if bool(target_ct.get("under_inspection", false)):
			enc_id = "npc_inspected_freighter"
		elif str(target_ct.get("tex_key", "")).contains("raider"):
			enc_id = "npc_pirate_raider"
		elif str(target_ct.get("tex_key", "")).contains("mining"):
			enc_id = "npc_mining_barge"
		else:
			enc_id = "npc_guild_trader"
	_encounter = DataRegistry.get_by_id("npc_encounters", enc_id)
	if _encounter.is_empty():
		var all_e := DataRegistry.get_list("npc_encounters")
		_encounter = all_e[0] if not all_e.is_empty() else {}

	var cname := str(_encounter.get("captain_name", "Unbekannter Pilot"))
	var fac_id := str(_encounter.get("faction_id", "freight_guild"))
	var rep := int(GameState.faction_rep.get(fac_id, 0))
	var sh := int(_encounter.get("initial_shields", 0))
	_title_lbl.text = "FUNK-VERBINDUNG // %s" % str(target_ct.get("name", cname))
	_telemetry_lbl.text = "KAPITÄN: %s  |  FRAKTION: %s (Ruf %+d)  |  SCHILDE: %s" % [
		cname, fac_id.to_upper(), rep, "AUS (BEAMEN FREI!)" if sh <= 0 else "%d%%" % sh
	]
	_dialogue_lbl.text = "»%s«" % str(_encounter.get("greeting", "Hallo Captain!"))

	_portrait.set_profile({
		"name": cname,
		"body_type_id": str(_encounter.get("body_type", "athletic_m")),
		"hair_color_hex": str(_encounter.get("hair_hex", "#DCE6F0")),
		"outfit_trim_hex": str(target_ct.get("color", "#22E3FF")),
		"face_id": "sharp_smirk",
	})
	_portrait.speak_for(3.2, "happy", true)
	_btn_rob.disabled = false
	_btn_aid.disabled = false
	visible = true
	EventBus.npc_hailed.emit(str(target_ct.get("name", "")))


func close_comms() -> void:
	visible = false
	_portrait.set_talking(false)
	comms_closed.emit()


func _act_hello() -> void:
	_trade_box.visible = false
	var tip := str(_encounter.get("lore_tip", "Alles ruhig entlang der Handelsrouten."))
	var unlock_id := str(_encounter.get("lore_unlock_id", ""))
	if not unlock_id.is_empty():
		GameState.unlock_lore(unlock_id)
	_dialogue_lbl.text = "»%s«\n\n[📖 Neuer Eintrag im Lore-Codex freigeschaltet! Drücke L zum Lesen.]" % tip
	_portrait.speak_for(3.4, "happy", true)
	# Advance Chapter 3 if player hails ships in Valkyr-Gürtel!
	if GameState.current_system_id == "valkyr_guertel" and GameState.story_stage == 2:
		GameState.advance_story(3)


func _act_toggle_trade() -> void:
	_trade_box.visible = not _trade_box.visible
	if not _trade_box.visible:
		return
	for ch in _trade_box.get_children():
		ch.queue_free()
	var offers: Array = _encounter.get("trade_offers", [])
	for off in offers:
		var b := Button.new()
		var mode := str(off.get("mode", "buy"))
		var price := int(off.get("price", 200))
		b.text = "%s  (%s%d Cr)" % [str(off.get("label", "")), "+" if mode == "sell" else "-", price]
		UiThemeFactory.style_button(b, true, "#3CE89E" if mode == "sell" else "#22E3FF")
		var o_copy: Dictionary = off.duplicate(true)
		b.pressed.connect(func(): _execute_trade(o_copy, b))
		_trade_box.add_child(b)
	_dialogue_lbl.text = "»Schau dir an, was wir im Laderaum haben — faire Preise ohne Stations-Steuer!«"
	_portrait.speak_for(2.0, "happy", true)


func _execute_trade(off: Dictionary, btn: Button) -> void:
	var mode := str(off.get("mode", "buy"))
	var price := int(off.get("price", 200))
	var iid := str(off.get("item_id", ""))
	if mode == "buy":
		if GameState.credits < price:
			_dialogue_lbl.text = "»Nicht genug Credits (%d Cr benötigt), Captain!«" % price
			_portrait.speak_for(1.8, "worried", true)
			return
		trade_item_acquired.emit(iid, -price, str(off.get("label", "")))
		_dialogue_lbl.text = "»Deal! 1x %s direkt per Fracht-Drohne in deinen Laderaum geliefert!«" % str(off.get("label", ""))
	else:
		trade_item_acquired.emit("", price, str(off.get("label", "")))
		_dialogue_lbl.text = "»Besten Dank! +%d Cr sind sofort auf deinem Konto.«" % price
	btn.disabled = true
	_portrait.speak_for(2.2, "happy", true)


func _act_robbery() -> void:
	if _robbed_already:
		return
	_robbed_already = true
	_btn_rob.disabled = true
	_trade_box.visible = false
	var tactics := int(GameState.captain.get("skills", {}).get("tactics", 2))
	var charisma := int(GameState.captain.get("skills", {}).get("charisma", 3))
	var crew_pow := 1 + GameState.hired_crew.size()
	var player_score := tactics + int(charisma / 2) + crew_pow
	var target_pow := int(_encounter.get("robbery_power", 3))
	var fac_id := str(_encounter.get("faction_id", "freight_guild"))
	GameState.add_faction_rep(fac_id, -18)
	GameState.wanted_stars = mini(4, GameState.wanted_stars + 1)

	if player_score >= target_pow:
		var bribe := int(_encounter.get("robbery_bribe", 500))
		var item_id := str(_encounter.get("robbery_loot_item", "legal_reactor_coils"))
		trade_item_acquired.emit(item_id, bribe, "Überfall-Beute")
		_dialogue_lbl.text = "»%s«\n\n[✓ ÜBERFALL ERFOLGREICH! Macht %d vs %d -> +%d Cr & Fracht erbeutet! +1 Fahndungsstern, Ruf %s -18]" % [
			str(_encounter.get("robbery_panic_line", "Nimm alles!")),
			player_score, target_pow, bribe, fac_id.to_upper()
		]
		_portrait.speak_for(3.2, "worried", true)
	else:
		_dialogue_lbl.text = "»%s«\n\n[✗ EINSCHÜCHTERUNG GESCHEITERT (%d vs %d)! Ziel setzt Schilde hoch — kopple die Schleuse zum Entern oder flieh!]" % [
			str(_encounter.get("robbery_defiant_line", "Niemals!")),
			player_score, target_pow
		]
		_encounter["initial_shields"] = 100
		_portrait.speak_for(3.2, "angry", true)


func _act_aid() -> void:
	if _aided_already:
		return
	_trade_box.visible = false
	var cost := int(_encounter.get("aid_cost", 150))
	if GameState.credits < cost:
		_dialogue_lbl.text = "»%s«\n\n(Du brauchst mindestens %d Cr für Not-Ersatzteile.)" % [str(_encounter.get("aid_request", "")), cost]
		_portrait.speak_for(2.2, "worried", true)
		return
	_aided_already = true
	_btn_aid.disabled = true
	var rew := int(_encounter.get("aid_reward_credits", 420))
	var fac_id := str(_encounter.get("faction_id", "freight_guild"))
	var rep_d := int(_encounter.get("aid_rep_delta", 12))
	GameState.add_faction_rep(fac_id, rep_d)
	trade_item_acquired.emit("", rew - cost, "Hilfe-Prämie")

	var quirky_rec := str(_encounter.get("recruit_quirky", ""))
	if not quirky_rec.is_empty():
		crew_recruited_from_hail.emit(quirky_rec, str(_encounter.get("captain_name", "Pip-Nik")))
		_dialogue_lbl.text = "»JAAA!! Danke für die Hilfe, Captain! Weißt du was — ich schließ mich direkt deiner Crew an! (+%d Cr Netto, Ruf +%d)«" % [rew - cost, rep_d]
	else:
		_dialogue_lbl.text = "»Lebensretter!! Unsere Systeme laufen wieder. Hier ist dein Finderlohn (+%d Cr Netto) und ein dickes Lob bei %s (+%d Ruf)!«" % [rew - cost, fac_id.to_upper(), rep_d]
	_portrait.speak_for(3.2, "happy", true)


func _act_board_physically() -> void:
	var lid := str(_encounter.get("boarding_layout", "freighter_heist_deck"))
	var sh := int(_encounter.get("initial_shields", 0))
	visible = false
	_portrait.set_talking(false)
	physical_boarding_requested.emit(_target_contact, lid, sh)
