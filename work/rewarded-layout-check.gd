extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(414,896)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://reward-layout-unused.dat"
	game.legacy_save_path = "user://reward-layout-unused.cfg"
	viewport.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	var offer = game.ads.offer
	offer.set_process(false)
	var mock = preload("res://editor_ad_mock.gd").new()
	game.ads.add_child(mock)
	game.ads.bridge = mock
	game.review_data["completed_tournaments"] = 2
	offer.policy.setup({})
	offer.open_dialog()
	assert(paused and is_instance_valid(offer.dialog))
	for size in [Vector2i(414,896), Vector2i(540,1205), Vector2i(540,960), Vector2i(800,960), Vector2i(960,540)]:
		viewport.size = size
		await process_frame
		await process_frame
		game.responsive.update()
		game.toon_art.sync_ui()
		await process_frame
		var shade_rect: Rect2 = offer.shade.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,offer.shade.size)
		assert(shade_rect.position.length() < 0.1)
		assert(shade_rect.size.distance_to(Vector2(size)) < 0.1, "Shade must fill the viewport")
		var panel_rect: Rect2 = offer.panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,offer.panel.size)
		assert(panel_rect.get_center().distance_to(game.responsive.safe_rect.get_center()) < 0.1)
		assert(game.responsive.safe_rect.encloses(panel_rect))
		var frame_rect: Rect2 = offer.frame.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,offer.frame.size)
		assert(frame_rect.position.distance_to(panel_rect.position) < 0.1 and frame_rect.size.distance_to(panel_rect.size) < 0.1)
		if size == Vector2i(540,1205):
			await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png("res://work/rewarded-layout-tall.png")
		print("PASS full shade, centered panel and aligned frame while paused: ",size)
	# Safe area with a notch and bottom navigation; shade still fills the screen.
	viewport.size = Vector2i(540,1205)
	await process_frame
	game.responsive.apply_bounds(Rect2(0,40,540,1120))
	var inset_panel: Rect2 = offer.panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,offer.panel.size)
	assert(game.responsive.safe_rect.encloses(inset_panel))
	assert(inset_panel.get_center().distance_to(game.responsive.safe_rect.get_center()) < 0.1)
	offer.close_dialog()
	assert(not paused)
	game.queue_free()
	await process_frame
	viewport.queue_free()
	await process_frame
	quit()