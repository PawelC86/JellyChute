extends Control
## Drawn speaker stays crisp at all UI scales.
var muted := false
func _draw() -> void:
	var ink := Color("401333")
	var offset := (size - Vector2(40, 40)) * 0.5
	draw_set_transform(offset)
	var body := PackedVector2Array([Vector2(5, 15), Vector2(12, 15), Vector2(22, 7), Vector2(22, 33), Vector2(12, 25), Vector2(5, 25)])
	draw_colored_polygon(body, ink)
	if muted:
		draw_line(Vector2(5, 4), Vector2(36, 36), Color("fff1d0"), 7.0, true)
		draw_line(Vector2(5, 4), Vector2(36, 36), ink, 3.5, true)
	else:
		draw_arc(Vector2(22, 20), 8, -0.9, 0.9, 18, ink, 2.5, true)
		draw_arc(Vector2(22, 20), 14, -0.9, 0.9, 24, ink, 2.5, true)
