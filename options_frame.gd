extends Control
## Gold, orange, cream and plum layers echo the outline of the title lettering.
func rounded(rect: Rect2, radius: int, color: Color, shadow: bool = false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	if shadow:
		style.shadow_color = Color("401333")
		style.shadow_size = 1
		style.shadow_offset = Vector2(0, 5)
	draw_style_box(style, rect)
func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	rounded(bounds, 31, Color("401333"), true)
	rounded(bounds.grow(-3), 28, Color("fff1bb"))
	rounded(bounds.grow(-5), 26, Color("f7a52b"))
	rounded(bounds.grow(-8), 23, Color("ffdc35"))
	rounded(bounds.grow(-14), 17, Color("fff1d0"))
	# A narrow upper highlight gives the gold rim the logo's glossy edge.
	draw_arc(Vector2(31,31), 20, PI, PI * 1.5, 24, Color("fff09a"), 2, true)
	draw_line(Vector2(31,11), Vector2(size.x - 31,11), Color("fff09a"), 2, true)
	draw_arc(Vector2(size.x-31,31), 20, PI*1.5, TAU, 24, Color("fff09a"), 2, true)
