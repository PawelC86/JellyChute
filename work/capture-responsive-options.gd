extends SceneTree
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(540,1205)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://responsive-options-capture.dat"
	game.legacy_save_path = "user://responsive-options-capture.cfg"
	viewport.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	game.ads.bridge = null
	game.sound_enabled = false
	game.music_enabled = false
	game.feedback.stop_all()
	game.responsive.update()
	game.toon_art.sync_ui()
	game.options.open()
	for page in ["settings", "privacy"]:
		if page == "privacy": game.options.show_privacy()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var panel_rect: Rect2 = game.options.panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,game.options.panel.size)
		assert(panel_rect.get_center().distance_to(Vector2(270,602.5)) < 0.1)
		var shade_rect: Rect2 = game.options.shade.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,game.options.shade.size)
		assert(shade_rect.size.distance_to(Vector2(540,1205)) < 0.1)
		viewport.get_texture().get_image().save_png("res://work/options-tall-%s.png" % page)
	game.options.close()
	game.free()
	viewport.queue_free()
	print("PASS tall-screen modal centering and full-height shade while paused")
	quit()
