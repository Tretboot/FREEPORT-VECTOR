class_name SegmentedMeter
extends Control
## Crisp 10-to-20-segment glowing Sci-Fi LED bar matching locked Style C aesthetic.

@export var max_segments: int = 10
@export var filled_segments: int = 4
@export var active_color: Color = Color("#22E3FF")
@export var empty_color: Color = Color("#132238")
@export var show_glow: bool = true


func set_values(filled: int, maximum: int, col: Color) -> void:
	filled_segments = clampi(filled, 0, maxi(1, maximum))
	max_segments = maxi(1, maximum)
	active_color = col
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 4.0 or h <= 2.0 or max_segments <= 0:
		return
	var gap := 3.0
	var seg_w := (w - gap * float(max_segments - 1)) / float(max_segments)
	if seg_w < 2.0:
		seg_w = 2.0
		gap = 1.0
	var y_pad := 2.0
	var seg_h := maxf(4.0, h - y_pad * 2.0)

	for i in range(max_segments):
		var rx := float(i) * (seg_w + gap)
		var r := Rect2(rx, y_pad, seg_w, seg_h)
		if i < filled_segments:
			if show_glow:
				draw_rect(r.grow(1.5), Color(active_color.r, active_color.g, active_color.b, 0.22))
			draw_rect(r, active_color)
			draw_rect(Rect2(rx, y_pad, seg_w, maxf(1.5, seg_h * 0.28)), Color(1, 1, 1, 0.35))
		else:
			draw_rect(r, empty_color)
			draw_rect(r, Color("#243A59"), false, 1.0)
