class_name TactilePanelOverlay
extends Control
## Milestone 2 Amiga/90s-Anime Tactile Detail Cut-In Panels & Inspection Choice Dialogs!
## Opens directly on LMB click of highlighted consoles/doors/cockpit/cage/bot-dock
## with Tactical Time-Stop (pauses game simulation cleanly while open!).

var _ship: ShipEntity
var _modal_box: PanelContainer
var _content_vbox: VBoxContainer
var _title_lbl: Label
var _sub_lbl: Label
var _feedback_lbl: Label
var _keypad_display: Label
var _keypad_code: String = ""
var _active_tile: Vector2i = Vector2i(-1, -1)
var _active_def: Dictionary = {}
var _paused_before_open: bool = false
var _emergency_timer_lbl: Label
var _emergency_meter: SegmentedMeter
var _emergency_seconds: float = 0.0
var _mode: String = "NONE" # "TACTILE" | "DECOY" | "MARDER_TIP" | "EMERGENCY"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiThemeFactory.build_global_theme()
	visible = false

	# Dark dimmed tactical backdrop
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.11, 0.74)
	add_child(dim)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center_wrap)

	_modal_box = PanelContainer.new()
	_modal_box.custom_minimum_size = Vector2(600, 360)
	_modal_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#22E3FF", 2, 7, 0.97, "#22E3FF"))
	center_wrap.add_child(_modal_box)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_modal_box.add_child(outer)

	var hrow := HBoxContainer.new()
	outer.add_child(hrow)
	var hcol := VBoxContainer.new()
	hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcol.add_theme_constant_override("separation", 2)
	_title_lbl = Label.new()
	UiThemeFactory.style_header_label(_title_lbl, 16, "#22E3FF")
	hcol.add_child(_title_lbl)
	_sub_lbl = Label.new()
	UiThemeFactory.style_mono_label(_sub_lbl, 11, "#7EA6C9")
	hcol.add_child(_sub_lbl)
	hrow.add_child(hcol)

	var close_x := Button.new()
	close_x.text = "✕ [ESC]"
	UiThemeFactory.style_button(close_x, false, "#E63956")
	close_x.pressed.connect(close_panel)
	hrow.add_child(close_x)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(0.13, 0.89, 1.0, 0.45)
	outer.add_child(line)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 8)
	outer.add_child(_content_vbox)

	_feedback_lbl = Label.new()
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_feedback_lbl, 12, "#3CE89E")
	outer.add_child(_feedback_lbl)


func bind_ship(ship: ShipEntity) -> void:
	_ship = ship


func open_tactile_panel(tile_pos: Vector2i, def: Dictionary) -> void:
	_begin_modal("TACTILE", bool(def.get("pauses_game", true)))
	_active_tile = tile_pos
	_active_def = def
	var accent := str(def.get("accent_color", "#22E3FF"))
	_modal_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", accent, 2, 7, 0.97, accent))
	_title_lbl.text = str(def.get("display_name", "KONSOLE")).to_upper()
	_title_lbl.add_theme_color_override("font_color", Color(accent))
	_sub_lbl.text = "TAKTIK-ZEITSTOPP AKTIV  //  SEKTOR-KACHEL (%d, %d)" % [tile_pos.x, tile_pos.y]
	_feedback_lbl.text = "Wähle einen Schalter oder gib einen Sicherheits-Code ein."

	_clear_content()
	var ptype := str(def.get("panel_type", "TERMINAL"))

	if ptype == "KEYPAD":
		_build_keypad_ui(def)
	elif ptype == "DAMPENER_SWITCH":
		_build_cockpit_ui(def)
	elif ptype == "BOT_BENCH":
		_build_bot_bench_ui(def)
	else:
		_build_generic_actions_ui(def)


func open_decoy_dialog(item_name: String, fine_credits: int) -> void:
	_begin_modal("DECOY", true)
	_modal_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#141926", "#F2B134", 2, 7, 0.97, "#F2B134"))
	_title_lbl.text = "KÖDER-FACH ENTDECKT // ZOLL-DIALOG"
	_title_lbl.add_theme_color_override("font_color", Color("#F2B134"))
	_sub_lbl.text = "INSP. VAREK HAT DEINE GRAUZONEN-WARE GESEHEN!"
	_feedback_lbl.text = "Tipp: Reumütiges Geständnis beendet die Inspektion sofort bei 100%!"
	_clear_content()

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "»Aha! Was haben wir denn hier? %s — unversteuert?!\nWenn Sie das sofort zugeben und das kleine Bußgeld (%d Cr) zahlen, spare ich mir den Rest der Durchsuchung!«" % [item_name, fine_credits]
	_content_vbox.add_child(info)

	var confess_btn := Button.new()
	confess_btn.text = "REUMÜTIG GESTEHEN (-%d Cr) -> INSPEKTION SOFORT 100%% BESTANDEN!" % fine_credits
	confess_btn.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_cta_button(confess_btn, "#F2B134", "#FFE08A")
	confess_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_decoy_confession(true, fine_credits)
	)
	_content_vbox.add_child(confess_btn)

	var deny_btn := Button.new()
	deny_btn.text = "ABSTREITEN (+20% VERDACHT, ZÖLLNER SUCHT WEITER)"
	UiThemeFactory.style_button(deny_btn, false, "#E63956")
	deny_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_decoy_confession(false, fine_credits)
	)
	_content_vbox.add_child(deny_btn)


func open_marder_tip_dialog(tip_credits: int) -> void:
	_begin_modal("MARDER_TIP", true)
	_modal_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0E1D28", "#3CE89E", 2, 7, 0.97, "#3CE89E"))
	_title_lbl.text = "ROST-MARDER EINGEFANGEN // TRINKGELD-TRICK"
	_title_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
	_sub_lbl.text = "DER ZÖLLNER HAT REFLEXARTIG BEIM EINFANGEN GEHOLFEN!"
	_feedback_lbl.text = "Dein Charisma verstärkt die Trinkgeld-Wirkung zusätzlich!"
	_clear_content()

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "»Puh, flinker kleiner Kerl! Hab Ihren Rost-Marder wieder sicher im Transportkäfig verstaut. Ganz schön aufregend an Bord...«"
	_content_vbox.add_child(info)

	var tip_btn := Button.new()
	tip_btn.text = "FREUNDLICHES TRINKGELD GEBEN (-%d Cr) -> -25%% VERDACHT & +20%% FORTSCHRITT!" % tip_credits
	tip_btn.custom_minimum_size = Vector2(0, 44)
	UiThemeFactory.style_cta_button(tip_btn, "#3CE89E", "#A6FFD6")
	tip_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_marder_tip(true, tip_credits)
	)
	_content_vbox.add_child(tip_btn)

	var no_tip := Button.new()
	no_tip.text = "NUR KURZ BEDANKEN (0 Cr, +10% FORTSCHRITT)"
	UiThemeFactory.style_button(no_tip, false, "#8AA1BC")
	no_tip.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_marder_tip(false, tip_credits)
	)
	_content_vbox.add_child(no_tip)


func open_emergency_window(reason: String, seconds_left: float, bribe_cost: int, bribe_chance: float) -> void:
	_begin_modal("EMERGENCY", false) # Live dramatic 7-second countdown!
	_emergency_seconds = seconds_left
	_modal_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#240E1A", "#E63956", 2, 7, 0.97, "#E63956"))
	_title_lbl.text = "ALARM! 7-SEKUNDEN-NOTFALLFENSTER!"
	_title_lbl.add_theme_color_override("font_color", Color("#E63956"))
	_sub_lbl.text = reason
	_feedback_lbl.text = "Entscheide sofort — sonst greift der Zöllner zum Funkgerät (+2 Fahndungssterne)!"
	_clear_content()

	_emergency_timer_lbl = Label.new()
	UiThemeFactory.style_header_label(_emergency_timer_lbl, 20, "#F2B134")
	_emergency_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content_vbox.add_child(_emergency_timer_lbl)

	_emergency_meter = SegmentedMeter.new()
	_emergency_meter.custom_minimum_size = Vector2(0, 18)
	_content_vbox.add_child(_emergency_meter)

	var cha := int(GameState.captain.get("skills", {}).get("charisma", 2))
	var breakdown := Label.new()
	breakdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(breakdown, 12, "#FFE08A")
	breakdown.text = "BESTECHUNGS-CHANCE (TRANSPARENT): Basis 42%% + Charisma (%d × 6%%) = %.0f%%   |   Kosten: %d Cr" % [cha, bribe_chance * 100.0, bribe_cost]
	_content_vbox.add_child(breakdown)

	var bribe_btn := Button.new()
	bribe_btn.text = "BESTECHUNG ANBIETEN (-%d Cr | %.0f%% CHANCE)" % [bribe_cost, bribe_chance * 100.0]
	bribe_btn.custom_minimum_size = Vector2(0, 42)
	UiThemeFactory.style_cta_button(bribe_btn, "#F2B134", "#FFE08A")
	bribe_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_emergency_choice("BRIBE")
	)
	_content_vbox.add_child(bribe_btn)

	var jolt_btn := Button.new()
	jolt_btn.text = "NOTFALL-SCHUB OHNE TRÄGHEITSDÄMPFER! (ZÖLLNER STOLPERT 4s)"
	UiThemeFactory.style_button(jolt_btn, true, "#22E3FF")
	jolt_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_emergency_choice("DAMPENER_ESCAPE")
	)
	_content_vbox.add_child(jolt_btn)

	var flee_btn := Button.new()
	flee_btn.text = "ANDOCKKLAMMERN SPRENGEN & FLIEHEN (+2 FAHNDUNGSSTERNE)"
	UiThemeFactory.style_button(flee_btn, false, "#E63956")
	flee_btn.pressed.connect(func():
		close_panel()
		_ship.inspector.resolve_emergency_choice("EMERGENCY_UNDOCK")
	)
	_content_vbox.add_child(flee_btn)


func _build_keypad_ui(def: Dictionary) -> void:
	_keypad_code = ""
	var default_pin := str(def.get("default_pin", "7409"))
	var locked := _ship.grid.is_door_locked(_active_tile)

	var status_row := HBoxContainer.new()
	var st_lbl := Label.new()
	st_lbl.text = "SCHOTT-STATUS: " + ("VERRIEGELT [ROT]" if locked else "ENTRIEGELT [CYAN]")
	UiThemeFactory.style_mono_label(st_lbl, 13, "#E63956" if locked else "#3CE89E")
	status_row.add_child(st_lbl)
	_content_vbox.add_child(status_row)

	var body_h := HBoxContainer.new()
	body_h.add_theme_constant_override("separation", 16)
	_content_vbox.add_child(body_h)

	# Left: Tactile Amiga-style 3x4 Numeric Keypad
	var kp_box := VBoxContainer.new()
	kp_box.add_theme_constant_override("separation", 6)
	body_h.add_child(kp_box)

	var disp_panel := PanelContainer.new()
	disp_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#06101B", "#F2B134", 1, 3, 1.0))
	_keypad_display = Label.new()
	_keypad_display.text = "CODE: ----  (PIN: %s)" % default_pin
	UiThemeFactory.style_mono_label(_keypad_display, 14, "#F2B134")
	disp_panel.add_child(_keypad_display)
	kp_box.add_child(disp_panel)

	var grid_kp := GridContainer.new()
	grid_kp.columns = 3
	grid_kp.add_theme_constant_override("h_separation", 6)
	grid_kp.add_theme_constant_override("v_separation", 6)
	for key_t in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
		var b := Button.new()
		b.text = key_t
		b.custom_minimum_size = Vector2(58, 36)
		UiThemeFactory.style_button(b, key_t == "OK", "#3CE89E" if key_t == "OK" else "#F2B134")
		b.pressed.connect(func(): _on_keypad_press(key_t, default_pin))
		grid_kp.add_child(b)
	kp_box.add_child(grid_kp)

	# Right: Mechanical Lock & Subterfuge Bypass
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	body_h.add_child(right_v)
	_append_action_buttons(right_v, def)


func _on_keypad_press(k: String, expected: String) -> void:
	if k == "CLR":
		_keypad_code = ""
	elif k == "OK":
		if _keypad_code == expected:
			_feedback_lbl.text = _ship.execute_tactile_action("LOCK_DOOR", _active_tile)
		else:
			_feedback_lbl.text = "CODE UNGÜLTIG! Korrekter Bord-PIN: %s (oder Subterfuge-Bypass nutzen)." % expected
		_keypad_code = ""
	else:
		if _keypad_code.length() < 4:
			_keypad_code += k
	_keypad_display.text = "CODE: %s" % (_keypad_code if not _keypad_code.is_empty() else "----")


func _build_cockpit_ui(def: Dictionary) -> void:
	var abuse := _ship.grid.dampener_abuse_count
	var warn_col := "#3CE89E" if abuse == 0 else ("#F2B134" if abuse == 1 else "#E63956")
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(status, 12, warn_col)
	status.text = "TRANSPONDER: %s   |   TRÄGHEITSDÄMPFER-ESKALATION: %d / 3   |   AUSSEN-PODS: %d" % [
		"AKTIV (LEGAL)" if GameState.transponder_active else "AUS (SILENT)",
		abuse,
		_count_attached_pods(),
	]
	_content_vbox.add_child(status)
	_append_action_buttons(_content_vbox, def)


func _build_bot_bench_ui(def: Dictionary) -> void:
	var heads := _ship.grid.count_item_on_ship("spare_bot_head")
	var head_lbl := Label.new()
	UiThemeFactory.style_mono_label(head_lbl, 12, "#22E3FF")
	head_lbl.text = "ERSATZ-BOT-KÖPFE AN BORD: %d   |   PROGRAMM-CHIP-WECHSEL DIREKT MÖGLICH" % heads
	_content_vbox.add_child(head_lbl)
	_append_action_buttons(_content_vbox, def)


func _build_generic_actions_ui(def: Dictionary) -> void:
	var st := Label.new()
	UiThemeFactory.style_mono_label(st, 12, "#7EA6C9")
	st.text = "RAUMLICHT: %s  |  KAMERA-LOOP: %s  |  ROST-MARDER: %s" % [
		"AUS (TARNUNG!)" if _ship.grid.lights_off else "AN",
		"AKTIV" if _ship.grid.cameras_looped else "AUS",
		"FREIGELASSEN!" if _ship.grid.marder_released else "IM KÄFIG",
	]
	_content_vbox.add_child(st)
	_append_action_buttons(_content_vbox, def)


func _append_action_buttons(target_vbox: VBoxContainer, def: Dictionary) -> void:
	for act in def.get("actions", []):
		var aid := str(act["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#112038", "#27476E", 1, 5, 0.94))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var btn := Button.new()
		btn.text = str(act["label"])
		var accent := "#E63956" if ("DAMPENER" in aid or "EXPLODING" in aid or "SHORT_CIRCUIT" in aid) else "#22E3FF"
		UiThemeFactory.style_button(btn, true, accent)
		btn.pressed.connect(func():
			_feedback_lbl.text = _ship.execute_tactile_action(aid, _active_tile)
			EventBus.log_message.emit("KONSOLE", _feedback_lbl.text)
			if aid in ["PULSE_THRUSTERS_NO_DAMPENERS", "TRIGGER_EXPLODING_HEAD", "RELEASE_ROST_MARDER", "TRIGGER_SHORT_CIRCUIT"]:
				close_panel()
		)
		vb.add_child(btn)

		var d_lbl := Label.new()
		d_lbl.text = str(act.get("desc", ""))
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeFactory.style_mono_label(d_lbl, 11, "#8EB0D1")
		vb.add_child(d_lbl)
		target_vbox.add_child(card)


func _count_attached_pods() -> int:
	var n := 0
	for hp in _ship.grid.hardpoints.values():
		if not str(hp.get("cargo_uid", "")).is_empty():
			n += 1
	return n


func _begin_modal(mode_name: String, pause_sim: bool) -> void:
	_mode = mode_name
	_paused_before_open = GameState.game_paused
	if pause_sim:
		GameState.game_paused = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = true


func close_panel() -> void:
	if not visible:
		return
	visible = false
	if _mode != "EMERGENCY":
		GameState.game_paused = _paused_before_open
	_mode = "NONE"
	EventBus.tactile_panel_closed.emit()


func _clear_content() -> void:
	for ch in _content_vbox.get_children():
		ch.queue_free()


func _process(delta: float) -> void:
	if visible and _mode == "EMERGENCY":
		_emergency_seconds = maxf(0.0, _emergency_seconds - delta)
		if _emergency_timer_lbl != null:
			_emergency_timer_lbl.text = "VERBLEIBEND: %.1f SEKUNDEN" % _emergency_seconds
		if _emergency_meter != null:
			_emergency_meter.set_values(int(ceilf(_emergency_seconds * 2.0)), 14, Color("#E63956"))
		if _emergency_seconds <= 0.0:
			close_panel()
