extends Control
## Mango's actual default canopy, attached to the TV rather than a new ad illustration.
var canopy: Texture2D
func _draw() -> void:
	var ink := Color("401333")
	draw_line(Vector2(10, 35), Vector2(29, 76), ink, 1.5, true)
	draw_line(Vector2(30, 45), Vector2(39, 76), ink, 1.5, true)
	draw_line(Vector2(62, 45), Vector2(53, 76), ink, 1.5, true)
	draw_line(Vector2(82, 35), Vector2(63, 76), ink, 1.5, true)
	draw_texture_rect(canopy, Rect2(4, 0, 84, 50), false)
