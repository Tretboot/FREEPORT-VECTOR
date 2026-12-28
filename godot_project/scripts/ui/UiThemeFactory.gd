class_name UiThemeFactory
extends RefCounted
## Clean Neo-Anime Frosted-Navy / Cyber-Cyan / Frontier-Gold UI Theme Factory
## Powered by bundled SIL-OFL geometric Sci-Fi typography (Chakra Petch, Orbitron,
## Rajdhani, Share Tech Mono) matching locked Style C & Style A/D references.

static var _font_ui: Font
static var _font_ui_bold: Font
static var _font_display: Font
static var _font_mono: Font
static var _cached_theme: Theme


static func get_ui_font() -> Font:
	if _font_ui == null:
		_font_ui = _load_font("res://assets/fonts/ChakraPetch-SemiBold.ttf", ThemeDB.fallback_font)
	return _font_ui


static func get_ui_bold_font() -> Font:
	if _font_ui_bold == null:
		_font_ui_bold = _load_font("res://assets/fonts/ChakraPetch-Bold.ttf", get_ui_font())
	return _font_ui_bold


static func get_display_font() -> Font:
	if _font_display == null:
		_font_display = _load_font("res://assets/fonts/Orbitron-Variable.ttf", get_ui_bold_font())
	return _font_display


static func get_mono_font() -> Font:
	if _font_mono == null:
		_font_mono = _load_font("res://assets/fonts/ShareTechMono-Regular.ttf", get_ui_font())
	return _font_mono


static func _load_font(path: String, fallback: Font) -> Font:
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Font:
			return res
	return fallback


static func build_global_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var t := Theme.new()
	var f_ui := get_ui_font()
	var f_bold := get_ui_bold_font()
	t.default_font = f_ui
	t.default_font_size = 14

	t.set_font("font", "Label", f_ui)
	t.set_font("font", "Button", f_bold)
	t.set_font("font", "LineEdit", get_mono_font())
	t.set_font("font", "RichTextLabel", f_ui)
	t.set_color("font_color", "Label", Color("#EAF2FA"))
	t.set_color("font_color", "Button", Color("#C9DCF0"))
	t.set_color("font_color", "LineEdit", Color("#EAF2FA"))

	var le_normal := make_panel_style("#091120", "#2A4A70", 1, 4, 0.96)
	var le_focus := make_panel_style("#0D1B30", "#22E3FF", 2, 4, 0.98)
	t.set_stylebox("normal", "LineEdit", le_normal)
	t.set_stylebox("focus", "LineEdit", le_focus)

	_cached_theme = t
	return t


static func make_panel_style(
	bg_hex: String = "#0B1426",
	border_hex: String = "#224066",
	border_w: int = 1,
	corner: int = 6,
	alpha: float = 0.90,
	glow_hex: String = ""
) -> StyleBoxFlat:
	## Signature FREEPORT VECTOR Avionics Panel: asymmetric chamfered corners (cut top-left &
	## bottom-right), tactile left neon accent rail, and crisp recessed shadow.
	var sb := StyleBoxFlat.new()
	var c := Color(bg_hex)
	c.a = alpha
	sb.bg_color = c
	sb.border_color = Color(border_hex)
	sb.border_width_left = maxi(border_w + 2, 3)
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = maxi(1, corner / 3)
	sb.corner_radius_top_right = corner + 2
	sb.corner_radius_bottom_right = maxi(1, corner / 3)
	sb.corner_radius_bottom_left = corner + 2
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	if not glow_hex.is_empty():
		var gc := Color(glow_hex)
		gc.a = 0.24
		sb.shadow_color = gc
		sb.shadow_size = 9
	else:
		sb.shadow_color = Color(0.01, 0.03, 0.07, 0.45)
		sb.shadow_size = 5
	return sb


static func make_badge_style(accent_hex: String = "#22E3FF") -> StyleBoxFlat:
	var ac := Color(accent_hex)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ac.r * 0.16, ac.g * 0.20, ac.b * 0.26, 0.92)
	sb.border_color = Color(ac.r, ac.g, ac.b, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


static func style_button(btn: Button, active: bool = false, accent_hex: String = "#22E3FF") -> void:
	var ac := Color(accent_hex)
	var normal_bg := "#132136"
	var normal_border := "#2A4366"
	var bw := 1
	var glow := ""
	if active:
		# Crisp glowing pill look matching Style C active buttons!
		normal_bg = Color(ac.r * 0.22, ac.g * 0.26, ac.b * 0.34, 0.96).to_html(false)
		normal_border = accent_hex
		bw = 2
		glow = accent_hex
	var normal := make_panel_style("#" + normal_bg.trim_prefix("#"), normal_border, bw, 4, 0.95, glow)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	var hover := make_panel_style("#18324F", accent_hex, 2, 4, 0.98, accent_hex)
	hover.content_margin_left = 10
	hover.content_margin_right = 10
	hover.content_margin_top = 5
	hover.content_margin_bottom = 5
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_font_override("font", get_ui_bold_font())
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color("#FFFFFF") if active else Color("#B8CDE3"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))


static func style_cta_button(btn: Button, bg_hex: String = "#1AD6F5", border_hex: String = "#8BF8FF") -> void:
	var normal := make_panel_style(bg_hex, border_hex, 2, 5, 0.96, "#22E3FF")
	normal.shadow_size = 14
	var hover := make_panel_style("#4CE9FF", "#FFFFFF", 2, 5, 1.0, "#22E3FF")
	hover.shadow_size = 18
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_font_override("font", get_display_font())
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color("#071222"))
	btn.add_theme_color_override("font_hover_color", Color("#050D1A"))


static func style_header_label(lbl: Label, size_px: int = 18, color_hex: String = "#22E3FF") -> void:
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", Color(color_hex))


static func style_mono_label(lbl: Label, size_px: int = 12, color_hex: String = "#EAF2FA") -> void:
	lbl.add_theme_font_override("font", get_mono_font())
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", Color(color_hex))


static func make_label(text: String, size_px: int = 12, color_hex: String = "#EAF2FA", is_header: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	if is_header:
		style_header_label(lbl, size_px, color_hex)
	else:
		lbl.add_theme_font_override("font", get_ui_font())
		lbl.add_theme_font_size_override("font_size", size_px)
		lbl.add_theme_color_override("font_color", Color(color_hex))
	return lbl
