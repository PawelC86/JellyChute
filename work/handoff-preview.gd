extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var canvas := SubViewport.new()
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://handoff-preview.dat"
	game.legacy_save_path = game.save_path + ".cfg"
	canvas.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.duel.enabled = true
	game.duel.start()
	for height in [960, 1080, 1170, 1200]:
		canvas.size = Vector2i(540, height)
		await process_frame
		game.responsive.update()
		for player in [0, 1]:
			game.duel.starting_player = player
			game.duel.jump_index = 0
			game.duel.prepare_jump()
			game.toon_art.sync_ui()
			game.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(canvas.get_texture().get_image().save_png("res://work/handoff-%d-p%d.png" % [height, player + 1]) == OK)
		print("PASS handoff render 540x", height)
	canvas.queue_free()
	await process_frame
	quit()
