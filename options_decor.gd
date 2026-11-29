extends Control
## Small decorations built from the same painted atlas and ink palette as the menu.
var art: RefCounted
const INK := Color("401333")
const CREAM := Color("fff1d0")
func box(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)
func star(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in range(10):
		var angle := -PI / 2 + i * PI / 5
		points.append(center + Vector2(cos(angle), sin(angle)) * radius * (1.0 if i % 2 == 0 else 0.45))
	draw_colored_polygon(points, Color("ffca39"))
	points.append(points[0])
	draw_polyline(points, INK, 1.5, true)
func _draw() -> void:
	box(Rect2(17, 16, 396, 101), Color("a5eadb"), 22)
	# A tiny real parachute and jelly echo the main-screen hero.
	draw_texture_rect(art.canopies[0], Rect2(251, 24, 77, 54), false)
	draw_line(Vector2(260, 67), Vector2(284, 94), INK, 1.5, true)
	draw_line(Vector2(317, 67), Vector2(299, 94), INK, 1.5, true)
	draw_texture_rect(art.bodies[0], Rect2(280, 83, 24, 28), false)
	for x in [287, 296]:
		draw_circle(Vector2(x, 92), 3.1, CREAM, true, -1, true)
		draw_circle(Vector2(x, 92), 1.4, INK, true, -1, true)
	star(Vector2(233, 40), 6)
	star(Vector2(337, 92), 7)
	box(Rect2(20, 142, 390, 84), Color("fff6df"), 20)
	box(Rect2(20, 240, 390, 84), Color("fff6df"), 20)
	draw_circle(Vector2(52, 184), 25, Color("ffdf83"), true, -1, true)
	draw_circle(Vector2(52, 282), 25, Color("a5eadb"), true, -1, true)
	# Speaker, with quiet curved sound waves.
	var speaker := PackedVector2Array([Vector2(38,178),Vector2(45,178),Vector2(53,170),Vector2(53,198),Vector2(45,190),Vector2(38,190),Vector2(38,178)])
	draw_colored_polygon(speaker, INK)
	draw_arc(Vector2(52,184), 9, -0.8, 0.8, 14, INK, 2.5, true)
	draw_arc(Vector2(52,184), 16, -0.8, 0.8, 18, INK, 2.5, true)
	# Phone and vibration marks.
	box(Rect2(43,268,18,28), CREAM, 4)
	draw_line(Vector2(48,291),Vector2(56,291), INK, 2, true)
	for side in [-1,1]:
		var x: float = 52 + side * 16
		draw_polyline(PackedVector2Array([Vector2(x,271),Vector2(x+side*3,278),Vector2(x,285),Vector2(x+side*3,292)]), INK, 2, true)
	# A restrained wind trail above the bottom action.
	draw_arc(Vector2(337,353), 12, -PI, 0.5, 24, Color("8ccfc1"), 2, true)
	draw_line(Vector2(288,353),Vector2(325,353), Color("8ccfc1"), 2, true)
	star(Vector2(88,353), 5)
