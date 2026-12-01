extends SceneTree
class PreviewCanvas extends Node2D:
	func _star(center: Vector2, radius: float, color: Color) -> void:
		var points := PackedVector2Array()
		for k in range(10):
			var angle := k * TAU / 10.0 - PI / 2
			points.append(center + Vector2(cos(angle), sin(angle)) * radius * (1.0 if k % 2 == 0 else 0.45))
		draw_colored_polygon(points, color)
var game: Node2D
var preview: Node2D
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1100, 900)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hide()
	game.ui.hide()
	preview = PreviewCanvas.new()
	root.add_child(preview)
	game.toon_art.portrait_target = preview
	assert(game.toon_art.canopy_anchors.size() == 13)
	for anchors in game.toon_art.canopy_anchors:
		assert(anchors.size() == 4)
	preview.draw.connect(draw_grid)
	preview.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://work/chute-attachments.png") == OK)
	print("PASS: four silhouette attachment points for all 13 parachutes")
	quit()
func draw_grid() -> void:
	preview.draw_rect(Rect2(0, 0, 1100, 900), Color("a0dfe5"))
	for i in range(13):
		var origin := Vector2(110 + (i % 5) * 220, 280 + (i / 5) * 290)
		preview.draw_set_transform(origin, 0, Vector2.ONE * 1.3)
		game.toon_art.chute_at(i, 1.0, 1.4)
		preview.draw_circle(Vector2(-21,-27), 4, Color("ff4466"))
		preview.draw_circle(Vector2(21,-27), 4, Color("ff4466"))
		preview.draw_string(ThemeDB.fallback_font, Vector2(-40, 0), str(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("401333"))
	preview.draw_set_transform(Vector2.ZERO)
