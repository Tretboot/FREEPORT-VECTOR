class_name DockingHudOverlay
extends CanvasLayer
## Andock-Manöver-HUD (M3): Glasklare 3-Werte-Telemetrie BRG / VCRS / VREL,
## ein einziges intuitives Ausrichtungs-Instrument (Anflugachse +
## Relativgeschwindigkeits-Vektor im Fadenkreuz), Fangzellen-Ampel,
## PROX-ALARM AN/AUS-Schalter (abschaltbar — häufiger Spielerwunsch!) sowie
## Schlepper-/Schnelldock-/Drift-Bremen-Buttons.

const COL_CYAN := Color("#22E3FF")
const COL_AMBER := Color("#F2B134")
const COL_RED := Color("#E63956")
const COL_GREEN := Color("#3CE89E")

var _controller: DockingController = null
var _panel: PanelContainer
var _title_lbl: Label
var _state_lbl: Label
var _badges_row: HBoxContainer
var _transponder_lbl: Label
var _coldcoast_lbl: Label
var _instrument: Control
var _brg_lbl: Label
var _vcrs_lbl: Label
var _vrel_lbl: Label
var _dist_lbl: Label
var _window_lbl: Label
var _btn_alarm: Button
var _btn_brake: Button
var _btn_tug: Button
var _btn_express: Button
var _btn_abort: Button


class InstrumentView:
	extends Control
	var tel: Dictionary = {}

	func _init() -> void:
		custom_minimum_size = Vector2(240, 118)

	func _draw() -> void:
		var w := size.x
		var cx := w * 0.5
		var collar_y := 16.0
		# Kragen-Ring oben (Ziel), Anflugachse nach unten.
		draw_arc(Vector2(cx, collar_y), 11.0, 0.0, TAU, 28, COL_CYAN, 2.0)
		draw_line(Vector2(cx, collar_y + 11.0), Vector2(cx, size.y - 6.0), Color(0.13, 0.89, 1.0, 0.4), 1.4)
		if tel.is_empty():
			return
		var max_safe := float(tel.get("max_safe", 24.0))
		var lat_lim := float(tel.get("capture_lateral", 36.0))
		var ang_lim := float(tel.get("angle_limit_deg", 15.0))
		# Fangkorridor (zwei senkrechte Schienen) — gruen wenn lateral im Fenster.
		var lat := float(tel.get("lateral", 999.0))
		var rail_col := COL_GREEN if lat <= lat_lim else COL_AMBER
		var rail_x := 34.0
		draw_line(Vector2(cx - rail_x, collar_y + 16.0), Vector2(cx - rail_x, size.y - 6.0), Color(rail_col.r, rail_col.g, rail_col.b, 0.55), 1.4)
		draw_line(Vector2(cx + rail_x, collar_y + 16.0), Vector2(cx + rail_x, size.y - 6.0), Color(rail_col.r, rail_col.g, rail_col.b, 0.55), 1.4)
		# Schiff-Marker: seitlicher Versatz skaliert, Hoehe = Axialdistanz.
		var axial := float(tel.get("axial", 999.0))
		var ship_y := clampf(size.y - 10.0 - axial * 0.24, collar_y + 20.0, size.y - 10.0)
		var signed_lat := float(tel.get("lateral_signed", 0.0))
		var ship_x := cx + clampf(signed_lat * 0.55, -rail_x - 26.0, rail_x + 26.0)
		var ang_err := float(tel.get("angle_err_deg", 90.0))
		var ship_col := COL_GREEN if (lat <= lat_lim and ang_err <= ang_lim) else (COL_RED if ang_err > ang_lim * 2.0 else COL_AMBER)
		var tilt_dir := 1.0 if signed_lat >= 0.0 else -1.0
		var tilt := clampf(float(tel.get("angle_err_deg", 0.0)) * 0.012, -0.35, 0.35) * tilt_dir
		var body := PackedVector2Array([
			Vector2(0, -9), Vector2(6, 7), Vector2(0, 3), Vector2(-6, 7),
		])
		var rot := _body_tilt(body, tilt)
		var pts := PackedVector2Array()
		for v in rot:
			pts.append(Vector2(v.x, v.y) + Vector2(ship_x, ship_y))
		draw_colored_polygon(pts, Color(ship_col.r, ship_col.g, ship_col.b, 0.92))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.04, 0.07, 0.12, 0.9), 1.2)
		# Relativgeschwindigkeits-Vektor (VREL nach oben = Annaeherung, VCRS seitlich).
		var vrel := float(tel.get("vrel", 0.0))
		var vcrs := float(tel.get("vcrs", 0.0))
		var vcol := COL_GREEN if absf(vrel) <= max_safe else COL_RED
		var vlen := clampf(vrel * 0.5, -34.0, 34.0)
		var vstart := Vector2(ship_x, ship_y - 12.0)
		var vend := vstart + Vector2(clampf(vcrs * 0.5, -20.0, 20.0), -vlen)
		draw_line(vstart, vend, Color(vcol.r, vcol.g, vcol.b, 0.9), 2.0)
		draw_circle(vend, 2.6, vcol)

	static func _body_tilt(body: PackedVector2Array, tilt: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var s := sin(tilt)
		var c := cos(tilt)
		for v in body:
			out.append(Vector2(v.x * c - v.y * s, v.x * s + v.y * c))
		return out


func bind(controller: DockingController) -> void:
	_controller = controller
	layer = 20
	_build()
	refresh_state()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -330
	_panel.offset_right = 330
	_panel.offset_top = -238
	_panel.offset_bottom = -84
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0A1728", "#22E3FF", 2, 7, 0.95, "#22E3FF"))
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	_panel.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	_title_lbl = Label.new()
	UiThemeFactory.style_header_label(_title_lbl, 14, "#22E3FF")
	head.add_child(_title_lbl)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_state_lbl = Label.new()
	UiThemeFactory.style_mono_label(_state_lbl, 12, "#F2B134")
	head.add_child(_state_lbl)

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	_instrument = InstrumentView.new()
	mid.add_child(_instrument)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	mid.add_child(right)

	_brg_lbl = Label.new()
	UiThemeFactory.style_mono_label(_brg_lbl, 13, "#EAF2FA")
	right.add_child(_brg_lbl)
	_vcrs_lbl = Label.new()
	UiThemeFactory.style_mono_label(_vcrs_lbl, 13, "#EAF2FA")
	right.add_child(_vcrs_lbl)
	_vrel_lbl = Label.new()
	UiThemeFactory.style_mono_label(_vrel_lbl, 13, "#EAF2FA")
	right.add_child(_vrel_lbl)
	_dist_lbl = Label.new()
	UiThemeFactory.style_mono_label(_dist_lbl, 12, "#8AA1BC")
	right.add_child(_dist_lbl)

	_window_lbl = Label.new()
	UiThemeFactory.style_header_label(_window_lbl, 12, "#3CE89E")
	right.add_child(_window_lbl)

	_badges_row = HBoxContainer.new()
	_badges_row.add_theme_constant_override("separation", 8)
	right.add_child(_badges_row)
	_transponder_lbl = Label.new()
	UiThemeFactory.style_mono_label(_transponder_lbl, 11, "#F2B134")
	_badges_row.add_child(_transponder_lbl)
	_coldcoast_lbl = Label.new()
	UiThemeFactory.style_mono_label(_coldcoast_lbl, 11, "#3CE89E")
	_badges_row.add_child(_coldcoast_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	root.add_child(btn_row)
	_btn_alarm = _make_btn("PROX-ALARM: AN", COL_AMBER, _on_alarm_toggled)
	_btn_brake = _make_btn("[R] DRIFT-BREMSE", COL_CYAN, _on_brake)
	_btn_tug = _make_btn("[T] SCHLEPPER", COL_GREEN, _on_tug)
	_btn_express = _make_btn("[X] SCHNELLDOCK", COL_CYAN, _on_express)
	_btn_abort = _make_btn("[E] ABBRECHEN", COL_RED, _on_abort)
	for b in [_btn_alarm, _btn_brake, _btn_tug, _btn_express, _btn_abort]:
		btn_row.add_child(b)


func _make_btn(txt: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(b, true, col.to_html(false))
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(cb)
	return b


func refresh_state() -> void:
	if _controller == null or _panel == null:
		return
	var st := _controller.state
	var active := _controller.is_docking_ui_active()
	_panel.visible = active
	if not active:
		return
	var fee := int(_controller.telemetry.get("tug_fee", 120))
	var express := int(_controller.telemetry.get("express_fee", 180))
	_btn_tug.text = "[T] SCHLEPPER %d Cr" % fee
	_btn_express.text = "[X] SCHNELLDOCK %d Cr" % express
	_btn_alarm.text = "PROX-ALARM: " + ("AN" if _controller.prox_alarm_enabled else "AUS")
	match st:
		DockingController.STATE_MANEUVER:
			_state_lbl.text = "MANUELLER ANFLUG"
			UiThemeFactory.style_mono_label(_state_lbl, 12, "#F2B134")
		DockingController.STATE_TUG:
			_state_lbl.text = "SCHLEPPER ZIEHT AN (PD-REGLER)"
			UiThemeFactory.style_mono_label(_state_lbl, 12, "#3CE89E")
		DockingController.STATE_CAPTURED:
			_state_lbl.text = "MAG-CLAMPS ZIEHEN INS SCHLOSS..."
			UiThemeFactory.style_mono_label(_state_lbl, 12, "#22E3FF")
		_:
			_state_lbl.text = st


func _process(_delta: float) -> void:
	if _controller == null or _panel == null or not _panel.visible:
		return
	var tel: Dictionary = _controller.telemetry
	if tel.is_empty():
		return
	_instrument.tel = tel
	_instrument.queue_redraw()
	_title_lbl.text = "ANDOCK-MANÖVER — " + str(tel.get("location_name", ""))
	var ang_lim := float(tel.get("angle_limit_deg", 15.0))
	var max_safe := float(tel.get("max_safe", 24.0))
	var lat_lim := float(tel.get("capture_lateral", 36.0))
	var ang := float(tel.get("angle_err_deg", 0.0))
	var vcrs := float(tel.get("vcrs", 0.0))
	var vrel := float(tel.get("vrel", 0.0))
	var lat := float(tel.get("lateral", 0.0))
	_brg_lbl.text = "BRG  %5.1f°  (Lim %4.1f°)  %s" % [ang, ang_lim, "OK" if ang <= ang_lim else ">>"]
	_brg_lbl.add_theme_color_override("font_color", COL_GREEN if ang <= ang_lim else COL_RED)
	_vcrs_lbl.text = "VCRS %5.1f m/s (Lim %4.1f)  %s" % [vcrs, lat_lim * 0.55, "OK" if vcrs <= lat_lim * 0.55 else ">>"]
	_vcrs_lbl.add_theme_color_override("font_color", COL_GREEN if vcrs <= lat_lim * 0.55 else COL_RED)
	_vrel_lbl.text = "VREL %5.1f m/s (Lim %4.1f)  %s" % [vrel, max_safe, "OK" if absf(vrel) <= max_safe else "ZU SCHNELL"]
	_vrel_lbl.add_theme_color_override("font_color", COL_GREEN if absf(vrel) <= max_safe else COL_RED)
	_dist_lbl.text = "DIST %4.0f m  |  LAT %4.0f m  |  Axial %4.0f m" % [float(tel.get("dist", 0.0)), lat, float(tel.get("axial", 0.0))]
	var in_win := bool(tel.get("in_window", false))
	_window_lbl.text = "FANGZONE GRÜN — HALTE KURS!" if in_win else "ANGLEICHEN: BRG + VCRS + VREL INS FENSTER"
	_window_lbl.add_theme_color_override("font_color", COL_GREEN if in_win else COL_AMBER)
	var trsp := bool(tel.get("transponder", false))
	_transponder_lbl.text = "TRANSPO: " + ("AN" if trsp else "AUS")
	_transponder_lbl.add_theme_color_override("font_color", COL_GREEN if trsp else COL_AMBER)
	if bool(tel.get("cold_coast", false)):
		_coldcoast_lbl.text = "COLD-COAST AKTIV (SIG. 35%)"
		_coldcoast_lbl.add_theme_color_override("font_color", COL_GREEN)
		_coldcoast_lbl.visible = true
	else:
		_coldcoast_lbl.visible = false


func _on_alarm_toggled() -> void:
	if _controller != null:
		_controller.prox_alarm_enabled = not _controller.prox_alarm_enabled
		EventBus.ui_click.emit()
		refresh_state()


func _on_brake() -> void:
	if _controller != null:
		_controller.request_rcs_brake()


func _on_tug() -> void:
	if _controller != null:
		_controller.request_tug()


func _on_express() -> void:
	if _controller != null:
		_controller.skip_tug_express()


func _on_abort() -> void:
	if _controller != null:
		_controller.abort_docking()
		EventBus.ui_click.emit()