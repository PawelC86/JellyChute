extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://early-flow-check.dat"
	game.legacy_save_path = game.save_path + ".cfg"
	root.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.duel.enabled = true
	for height in [35.0, 55.0]:
		for first_early in [true, false]:
			game.duel.start()
			game.duel.heights.assign([height, height])
			game.duel.prepare_jump()
			var saw_fast := false
			var saw_focus := false
			var captured := false
			for jump in range(2):
				game.state = "race"
				var early: bool = first_early if jump == 0 else not first_early
				var elapsed := 0.0
				while game.duel.history.size() <= jump:
					if game.state == "race" and not game.racers[0].open and (early or game.racers[0].alt <= 18.0): game._deploy(0)
					game._process(1.0 / 60.0)
					assert(game.toon_art.flight_transform == Transform2D.IDENTITY)
					elapsed += 1.0 / 60.0
					saw_fast = saw_fast or game.duel.fast_forward
					saw_focus = saw_focus or game.duel.winner_focus
					assert(elapsed < 20.0, "Long wait persists")
					if not captured and jump == 1 and game.duel.winner_focus and game.state == "race" and DisplayServer.get_name() != "headless":
						game.queue_redraw()
						await process_frame
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png("res://work/early-flow-%s.png" % first_early)
						captured = true
				print("PASS full jump height=", height, " early=", early, " wall=", elapsed)
			assert(saw_fast and saw_focus)
	game.queue_free()
	await process_frame
	quit()
