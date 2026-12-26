class_name UiThemeFactory
extends RefCounted
## Builds clean Frosted-Navy / Cyber-Cyan / WC4-Gold StyleBoxFlat panels
## matching our locked Clean Neo-Anime UI aesthetic (sharp at 1080p-4K, zero texture bloat).


static func make_panel_style(
	bg_hex: String = "#0F192B",
	border_hex: String = "#2A4163",
	border_w: int = 1,
	corner: int = 4,
	alpha: float = 0.92
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var c := Color(bg_hex)
	c.a = alpha
	sb.bg_color = c
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func style_button(btn: Button, active: bool = false, accent_hex: String = "#22E3FF") -> void:
	var normal := make_panel_style("#142238" if not active else "#16354D", accent_hex if active else "#2A4163", 2 if active else 1, 3, 0.95)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	var hover := make_panel_style("#1B314E", accent_hex, 2, 3, 0.98)
	hover.content_margin_left = 8
	hover.content_margin_right = 8
	hover.content_margin_top = 5
	hover.content_margin_bottom = 5
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#EAF2FA") if active else Color("#B8CBE0"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))


static func style_cta_button(btn: Button, bg_hex: String = "#176B87", border_hex: String = "#22E3FF") -> void:
	var normal := make_panel_style(bg_hex, border_hex, 2, 4, 0.96)
	var hover := make_panel_style("#1E88A8", "#7CF3FF", 2, 4, 1.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_font_size_override("font_size", 16)
