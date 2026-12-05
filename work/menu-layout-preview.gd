extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var canvas := SubViewport.new()
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://menu-layout-preview.dat"
	game.legacy_save_path = game.save_path + ".cfg"
	canvas.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.animation_time = 1.4
	game._menu()
	for height in [960, 1080, 1170, 1200]:
		canvas.size = Vector2i(540, height)
		await process_frame
		game.responsive.update()
		for duo in [false, true]:
			game.duel.enabled = duo
			game.toon_art.sync_ui()
			var h: Dictionary = game.responsive.menu_header()
			assert(h.logo.end.y + 4 < h.mode.position.y)
			assert(h.mode.end.y + 12 < h.title)
			assert(h.subtitle + 8 < 350)
			game.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(canvas.get_texture().get_image().save_png("res://work/menu-layout-%d-%s.png" % [height, "duo" if duo else "solo"]) == OK)
		print("PASS menu layout 540x", height)
	quit()
