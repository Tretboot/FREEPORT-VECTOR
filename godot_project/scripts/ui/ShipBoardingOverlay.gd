class_name ShipBoardingOverlay
extends Control
## Interactive Ship-to-Ship Exterior Docking & Stealth Boarding Heist Overlay!
##
## Allows clamping onto another ship in the sector (including ships currently undergoing
## a live CPC Customs Inspection — where the enemy bridge is distracted!), sneaking aboard
## via standard Airlock, built Exterior Docking Port, or Hidden Stealth Dock Clamp, and
## stealing real cargo crates & credits before the Noise/Alert meter hits 100%!

signal boarding_closed(alarm_triggered: bool, loot_summary: String)
signal cargo_stolen(item_id: String, credits_gained: int)

var _target_ship: Dictionary = {}
var _ship_metrics: Dictionary = {}
var _noise_pct: float = 0.0
var _cargo_looted: bool = false
var _safe_cracked: bool = false
var _comms_jammed: bool = false
var _total_credits: int = 0
var _stolen_items: Array[String] = []
var _rng := RandomNumberGenerator.new()

var _panel: PanelContainer
var _title_lbl: Label
var _status_lbl: Label
var _port_badge_lbl: Label
var _inspection_banner: PanelContainer
var _inspection_lbl: Label
var _noise_meter: SegmentedMeter
var _noise_val_lbl: Label
var _log_lbl: Label
var _btn_cargo: Button
var _btn_safe: Button
var _btn_jam: Button
var _btn_escape: Button


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -430
	_panel.offset_top = -270
	_panel.offset_right = 430
	_panel.offset_bottom = 270
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#FF3E8A", 2, 10, 0.97, "#FF3E8A"))
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var hleft := VBoxContainer.new()
	hleft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hleft)
	_title_lbl = UiThemeFactory.make_label("SCHIFF-ANDOCKEN // SCHLEICH-ENTER", 18, "#FF3E8A", true)
	_status_lbl = UiThemeFactory.make_label("Andockklammern verriegelt — Ziel-Deck ruhig", 12, "#8CA7C4")
	hleft.add_child(_title_lbl)
	hleft.add_child(_status_lbl)

	_port_badge_lbl = UiThemeFactory.make_label("STANDARD-SCHLEUSE", 11, "#22E3FF", true)
	hdr.add_child(_port_badge_lbl)

	# Special Live Inspection Distraction Banner (when target ship already has a CPC inspector docked!)
	_inspection_banner = PanelContainer.new()
	_inspection_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#1E1728", "#F2B134", 1, 6, 0.94))
	_inspection_lbl = UiThemeFactory.make_label("", 12, "#F2B134")
	_inspection_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_inspection_banner.add_child(_inspection_lbl)
	vb.add_child(_inspection_banner)

	# Noise / Detection Meter
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 10)
	vb.add_child(nrow)
	var nl := UiThemeFactory.make_label("LÄRM / ENTDECKUNG:", 12, "#E63956", true)
	nl.custom_minimum_size = Vector2(180, 0)
	nrow.add_child(nl)
	_noise_meter = SegmentedMeter.new()
	_noise_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_noise_meter.custom_minimum_size = Vector2(0, 18)
	nrow.add_child(_noise_meter)
	_noise_val_lbl = UiThemeFactory.make_label("0%", 13, "#3CE89E", true)
	_noise_val_lbl.custom_minimum_size = Vector2(54, 0)
	nrow.add_child(_noise_val_lbl)

	# Action Log / Narrative Feed
	var log_card := PanelContainer.new()
	log_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#2A4A70", 1, 6, 0.94))
	vb.add_child(log_card)
	_log_lbl = UiThemeFactory.make_label("", 13, "#DCE6F0")
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	log_card.add_child(_log_lbl)

	# Tactical Heist Buttons
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	_btn_cargo = Button.new()
	_btn_cargo.text = "📦 FRACHTBUCHT PLÜNDERN (Kiste + Credits)"
	_btn_cargo.custom_minimum_size = Vector2(0, 42)
	_btn_cargo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_cargo, true, "#22E3FF")
	_btn_cargo.pressed.connect(_act_loot_cargo)
	grid.add_child(_btn_cargo)

	_btn_safe = Button.new()
	_btn_safe.text = "🔐 KAPITÄNS-SAFE KNACKEN (Subterfuge-Check)"
	_btn_safe.custom_minimum_size = Vector2(0, 42)
	_btn_safe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_safe, true, "#F2B134")
	_btn_safe.pressed.connect(_act_crack_safe)
	grid.add_child(_btn_safe)

	_btn_jam = Button.new()
	_btn_jam.text = "📡 ZOLL-FUNK STÖREN (-22% Lärm / Ablenkung)"
	_btn_jam.custom_minimum_size = Vector2(0, 40)
	_btn_jam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_jam, false, "#FF3E8A")
	_btn_jam.pressed.connect(_act_jam_comms)
	grid.add_child(_btn_jam)

	_btn_escape = Button.new()
	_btn_escape.text = "🚀 LEISE ABDOCKEN & BEUTE SICHERN"
	_btn_escape.custom_minimum_size = Vector2(0, 40)
	_btn_escape.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_btn_escape, true, "#3CE89E")
	_btn_escape.pressed.connect(func(): _finish(false))
	grid.add_child(_btn_escape)


func open_boarding(target_contact: Dictionary, ship_metrics: Dictionary) -> void:
	_target_ship = target_contact
	_ship_metrics = ship_metrics
	_noise_pct = 8.0
	_cargo_looted = false
	_safe_cracked = false
	_comms_jammed = false
	_total_credits = 0
	_stolen_items.clear()

	var tname := str(target_contact.get("name", "FREMDES SCHIFF"))
	var has_insp := bool(target_contact.get("under_inspection", false))
	var stealth_b := float(ship_metrics.get("stealth_boarding_bonus", 0.0))
	var extra_p := int(ship_metrics.get("extra_dock_ports", 0))

	_title_lbl.text = "SCHLEICH-ENTER // " + tname
	if stealth_b >= 0.35:
		_port_badge_lbl.text = "★ TARN-DOCK-PORT AKTIV (-42% LÄRM)"
		_port_badge_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
		_noise_pct = 4.0
	elif extra_p >= 1:
		_port_badge_lbl.text = "⚓ AUSSEN-DOCKINGPORT (-15% LÄRM)"
		_port_badge_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
		_noise_pct = 10.0
	else:
		_port_badge_lbl.text = "STANDARD-LUFTSCHLEUSE (BAUE TARN-PORT FÜR STEALTH!)"
		_port_badge_lbl.add_theme_color_override("font_color", Color("#F2B134"))
		_noise_pct = 16.0

	_inspection_banner.visible = has_insp
	if has_insp:
		_inspection_lbl.text = "⚡ LIVE-CHANCE: An diesem Schiff ist gerade ein CPC-ZOLLKREUZER angedockt! Die komplette Besatzung wird auf der Brücke kontrolliert — der Frachtraum am Heck ist unbewacht (-25% Risiko, extra Schmuggelware)!"
	_btn_jam.visible = has_insp or int(GameState.captain.get("skills", {}).get("subterfuge", 2)) >= 3

	var sub := int(GameState.captain.get("skills", {}).get("subterfuge", 2))
	_status_lbl.text = "Enter-Team bereit (Subterfuge %d | Crew an Bord: %d)  •  Tipp: Docke rechtzeitig ab bevor Lärm 100%% erreicht!" % [sub, 1 + GameState.hired_crew.size()]
	_log_lbl.text = "Du hast deinen Außen-Dockingport lautlos an die Heck-Wartungsschleuse von %s angelegt.\nWähle dein Vorgehen:" % tname

	_btn_cargo.disabled = false
	_btn_safe.disabled = false
	_btn_jam.disabled = false
	_refresh_meter()
	visible = true


func _risk_multiplier() -> float:
	var sub := float(GameState.captain.get("skills", {}).get("subterfuge", 2))
	var stealth_b := float(_ship_metrics.get("stealth_boarding_bonus", 0.0))
	var insp_b := 0.25 if bool(_target_ship.get("under_inspection", false)) else 0.0
	var mult := 1.0 - stealth_b - insp_b - sub * 0.035
	return clampf(mult, 0.25, 1.15)


func _refresh_meter() -> void:
	var c_hex := "#E63956" if _noise_pct >= 70.0 else ("#F2B134" if _noise_pct >= 40.0 else "#3CE89E")
	_noise_meter.set_values(int(round(_noise_pct / 10.0)), 10, Color(c_hex))
	_noise_val_lbl.text = "%d%%" % int(round(_noise_pct))
	_noise_val_lbl.add_theme_color_override("font_color", Color(c_hex))


func _add_noise(base_noise: float) -> bool:
	_noise_pct = clampf(_noise_pct + base_noise * _risk_multiplier(), 0.0, 100.0)
	_refresh_meter()
	if _noise_pct >= 100.0:
		_finish(true)
		return true
	return false


func _act_loot_cargo() -> void:
	if _cargo_looted:
		return
	_cargo_looted = true
	_btn_cargo.disabled = true
	var has_insp := bool(_target_ship.get("under_inspection", false))
	var pool := ["contra_data_cores", "contra_ai_shards", "grey_unmarked_booze"] if has_insp else ["legal_reactor_coils", "legal_med_supplies", "grey_unmarked_booze"]
	var item_id := str(pool[_rng.randi_range(0, pool.size() - 1)])
	var idef := DataRegistry.get_by_id("items", item_id)
	var iname := str(idef.get("name", item_id))
	var bonus_cr := _rng.randi_range(380, 680) if has_insp else _rng.randi_range(220, 420)
	_total_credits += bonus_cr
	_stolen_items.append(iname)
	cargo_stolen.emit(item_id, bonus_cr)
	_log_lbl.text = "📦 BEUTE GEZOGEN: 1x %s direkt durch die Schleuse auf dein Deck geschafft (+%d Cr lose Wertchips)!\nWillst du noch den Kapitäns-Safe wagen oder leise abdocken?" % [iname, bonus_cr]
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "pod_release", 1.05, -4.0)
	_add_noise(42.0)


func _act_crack_safe() -> void:
	if _safe_cracked:
		return
	_safe_cracked = true
	_btn_safe.disabled = true
	var sub := int(GameState.captain.get("skills", {}).get("subterfuge", 2))
	var cr := 750 + sub * 110 + (350 if bool(_target_ship.get("under_inspection", false)) else 0)
	_total_credits += cr
	cargo_stolen.emit("", cr)
	_log_lbl.text = "🔐 SAFE GEKNACKT! +%d Cr verschlüsselte Hafen-Anleihen erbeutet (Subterfuge %d)!\nLärm steigt — jetzt besser sauber abdocken!" % [cr, sub]
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_note"):
		am.call("play_note", "synth_lead", 7, -6.0)
	_add_noise(56.0)


func _act_jam_comms() -> void:
	if _comms_jammed:
		return
	_comms_jammed = true
	_btn_jam.disabled = true
	_noise_pct = maxf(0.0, _noise_pct - 24.0)
	_refresh_meter()
	_log_lbl.text = "📡 FUNK-STÖRSENDER AKTIV: Du schleust falsches Prüf-Rauschen ins interne Schiffsfunknetz (-24% Entdeckungsrisiko)!"
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "comms_blip", 0.9, -4.0)


func _finish(alarm: bool) -> void:
	visible = false
	var loot_txt := ""
	if _total_credits > 0 or not _stolen_items.is_empty():
		loot_txt = "+%d Cr" % _total_credits + ("" if _stolen_items.is_empty() else " & " + ", ".join(_stolen_items))
	else:
		loot_txt = "ohne Beute abgedockt"
	if alarm:
		GameState.wanted_stars = mini(4, GameState.wanted_stars + 1)
	boarding_closed.emit(alarm, loot_txt)
