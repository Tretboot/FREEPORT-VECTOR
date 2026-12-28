class_name RadioWidget
extends PanelContainer
## Compact Frosted-Navy FREEPORT FM HUD Widget.
##
## Displays:
## - Current Track Title + Context/Radio badge (AUTO: POLIZEI / TENSE / DOCK / SEKTOR / FREEPORT FM)
## - Live 4-bar Amiga Paula VU meter (Cyan #22E3FF -> Amber #F2B134)
## - Compact controls: Prev, Next, AUTO/RADIO/MUTE toggle, A500-LPF toggle, Volume slider
## - Hover tooltip listing harvested MOD SFX sources

const COL_CYAN := Color("#22E3FF")
const COL_AMBER := Color("#F2B134")
const COL_RED := Color("#FF4A6E")
const COL_BG_BAR := Color("#102038")

class VuMeterBar:
	extends Control
	var levels: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

	func _init() -> void:
		custom_minimum_size = Vector2(56, 22)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var gap := 3.0
		var bw := (w - gap * 3.0) * 0.25
		for i in 4:
			var x := float(i) * (bw + gap)
			draw_rect(Rect2(x, 0.0, bw, h), COL_BG_BAR, true)
			var lv := clampf(levels[i], 0.0, 1.0)
			var bh := maxf(2.0, lv * h)
			var col := COL_AMBER if lv > 0.72 else COL_CYAN
			draw_rect(Rect2(x, h - bh, bw, bh), col, true)

var _badge_label: Label
var _title_label: Label
var _vu: VuMeterBar
var _btn_prev: Button
var _btn_next: Button
var _btn_mode: Button
var _btn_lpf: Button
var _vol_slider: HSlider
var _audio: Node = null


func _ready() -> void:
	custom_minimum_size = Vector2(280, 68)
	var style := UiThemeFactory.make_panel_style("#0C1526", "#224066", 1, 6, 0.90, "#22E3FF")
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# Top row: Badge + Track Title + VU Meter
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	root.add_child(top_row)

	_badge_label = Label.new()
	_badge_label.text = "AUTO: SEKTOR"
	_badge_label.add_theme_font_override("font", UiThemeFactory.get_mono_font())
	_badge_label.add_theme_font_size_override("font_size", 11)
	_badge_label.add_theme_color_override("font_color", COL_CYAN)
	top_row.add_child(_badge_label)

	_title_label = Label.new()
	_title_label.text = "FREEPORT FM"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.clip_text = true
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.add_theme_font_override("font", UiThemeFactory.get_ui_bold_font())
	_title_label.add_theme_font_size_override("font_size", 12)
	_title_label.add_theme_color_override("font_color", Color("#EAF2FA"))
	top_row.add_child(_title_label)

	_vu = VuMeterBar.new()
	top_row.add_child(_vu)

	# Bottom row: Prev / Next / Mode / A500-LPF / Volume
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 4)
	root.add_child(ctrl_row)

	_btn_prev = _make_compact_btn("◀", _on_prev_pressed)
	_btn_next = _make_compact_btn("▶", _on_next_pressed)
	_btn_mode = _make_compact_btn("AUTO", _on_mode_pressed)
	_btn_lpf = _make_compact_btn("A500-LPF", _on_lpf_pressed)
	ctrl_row.add_child(_btn_prev)
	ctrl_row.add_child(_btn_next)
	ctrl_row.add_child(_btn_mode)
	ctrl_row.add_child(_btn_lpf)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = 0.8
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.custom_minimum_size = Vector2(56, 16)
	_vol_slider.value_changed.connect(_on_volume_changed)
	ctrl_row.add_child(_vol_slider)

	_audio = get_node_or_null("/root/AudioManager")
	if _audio != null:
		if _audio.has_signal("audio_track_changed"):
			_audio.connect("audio_track_changed", _on_track_changed)
		if _audio.has_method("get_current_track_info"):
			_on_track_changed(_audio.call("get_current_track_info"))
		_refresh_tooltip()


func _process(_delta: float) -> void:
	if _audio != null and _audio.has_method("get_channel_levels"):
		_vu.levels = _audio.call("get_channel_levels")
		_vu.queue_redraw()


func _make_compact_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_button(b, false, "#22E3FF")
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(cb)
	return b


func _on_prev_pressed() -> void:
	if _audio != null and _audio.has_method("prev_track"):
		_audio.call("prev_track")


func _on_next_pressed() -> void:
	if _audio != null and _audio.has_method("next_track"):
		_audio.call("next_track")


func _on_mode_pressed() -> void:
	if _audio != null and _audio.has_method("cycle_mode"):
		_audio.call("cycle_mode")


func _on_lpf_pressed() -> void:
	if _audio != null and _audio.has_method("set_paula_filter"):
		var cur := bool(_audio.get("paula_filter_enabled"))
		_audio.call("set_paula_filter", not cur)
		_refresh_lpf_btn(not cur)


func _on_volume_changed(val: float) -> void:
	if _audio != null and _audio.has_method("set_master_volume"):
		_audio.call("set_master_volume", val)


func _on_track_changed(info: Dictionary) -> void:
	var mode_str := String(info.get("mode", "AUTO"))
	var mood_str := String(info.get("mood", "SECTOR"))
	var title_str := String(info.get("title", "NO SIGNAL"))
	_title_label.text = title_str
	_btn_mode.text = mode_str

	# M3.5 Gefahr-Reaktivitaet: Rahmen glueht rot bei POLICE / amber bei TENSE.
	var border_hex := "#224066"
	var glow_hex := "#22E3FF"
	if mode_str == "AUTO":
		match mood_str:
			"POLICE":
				border_hex = "#E63956"
				glow_hex = "#E63956"
			"TENSE":
				border_hex = "#F2B134"
				glow_hex = "#F2B134"
	var st := UiThemeFactory.make_panel_style("#0C1526", border_hex, 1, 6, 0.90, glow_hex)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	add_theme_stylebox_override("panel", st)
	_refresh_tooltip()

	var badge := "FREEPORT FM"
	var badge_col := COL_CYAN
	if mode_str == "MUTE":
		badge = "MUTED"
		badge_col = Color("#7A92AD")
	elif mode_str == "AUTO":
		match mood_str:
			"POLICE":
				badge = "AUTO: POLIZEI"
				badge_col = COL_RED
			"TENSE":
				badge = "AUTO: TENSE"
				badge_col = COL_AMBER
			"DOCKED":
				badge = "AUTO: DOCK"
				badge_col = COL_CYAN
			_:
				badge = "AUTO: SEKTOR"
				badge_col = COL_CYAN
	_badge_label.text = badge
	_badge_label.add_theme_color_override("font_color", badge_col)
	UiThemeFactory.style_button(_btn_mode, mode_str != "MUTE", "#F2B134" if mode_str == "RADIO" else "#22E3FF")
	_refresh_lpf_btn(bool(info.get("paula_filter", true)))
	_vol_slider.set_value_no_signal(float(info.get("master_volume", 0.8)))


func _refresh_lpf_btn(enabled: bool) -> void:
	UiThemeFactory.style_button(_btn_lpf, enabled, "#22E3FF")


func _refresh_tooltip() -> void:
	if _audio == null or not _audio.has_method("get_harvest_report"):
		return
	var report: Dictionary = _audio.call("get_harvest_report")
	var archived := 0
	var total := 0
	for slot in report.keys():
		total += 1
		var entry: Dictionary = report[slot]
		if String(entry.get("source", "")) == "mod":
			archived += 1
	var info: Dictionary = {}
	if _audio.has_method("get_current_track_info"):
		info = _audio.call("get_current_track_info")
	# In-Fiction-Tooltip: keine Dateinamen/Mod-Details — nur Sender-Flavor & Stimmung.
	tooltip_text = "FREEPORT FM ARCHIV\\nSendung: %s\\nStimmung: %s  |  Paula-Filter: %s\\nSFX-Matching: %d von %d Slots aus dem Archiv — Rest: 8-Bit-Synth" % [
		String(info.get("title", "NO SIGNAL")),
		String(info.get("mood", "SECTOR")),
		"AN" if bool(info.get("paula_filter", true)) else "AUS",
		archived,
		total,
	]
