extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://early-chute-check.dat"
	game.legacy_save_path = game.save_path + ".cfg"
	root.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.duel.enabled = true
	game.duel.start()
	game.duel.heights.assign([60.0, 60.0])
	game.duel.prepare_jump()
	game.state = "race"
	assert(game.duel.playback_speed() == 1.0)
	game._deploy(0)
	assert(game.duel.playback_speed() == 1.0)
	var frames := 0
	while not game.racers[0].done:
		game.duel.advance(1.0 / 60.0)
		frames += 1
	assert(game.racers[0].safe and frames / 60.0 < game.racers[0].time * 0.8)
	var recorded: float = game.racers[0].time
	game.duel.finish_jump()
	game.state = "race"
	# Replay must retain the exact physics result despite accelerated playback.
	game._deploy(0)
	while not game.racers[0].done or not game.racers[1].done:
		game.duel.advance(1.0 / 37.0)
	assert(is_equal_approx(game.racers[1].time, recorded))
	assert(not game.duel.winner_focus, "Equal rounded times must not trigger a winner")
	# Test certainty boundary, crash exclusion, camera reset and input protection.
	game.duel.attempts[1 - game.duel.current_player] = {"safe": true, "time": 5.0, "deploy_time": 1.0}
	game.racers[1].done = true
	game.racers[1].safe = true
	game.racers[0].done = false
	game.racers[0].flight_elapsed = 5.001
	game.duel.update_winner_focus()
	assert(not game.duel.winner_focus)
	game.duel.attempts[1 - game.duel.current_player].safe = false
	game.racers[0].flight_elapsed = 5.02
	game.duel.update_winner_focus()
	assert(not game.duel.winner_focus)
	game.duel.attempts[1 - game.duel.current_player].safe = true
	game.duel.update_winner_focus()
	assert(game.duel.winner_focus)
	game.racers[0].open = false
	assert(game.duel.playback_speed() == 1.0)
	game.racers[0].open = true
	game.racers[0].deploy = 1.0
	game.racers[0].alt = 12.0
	assert(game.duel.playback_speed() == 4.0)
	game.camera_alt = game.CAMERA_LEAD_METRES
	game.racers[1].alt = 0.0
	game.toon_art.sync_ui()
	game.queue_redraw()
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://work/early-chute-focus.png")
	# A landed second player must not wait in real time for an early replay.
	game.duel.winner_focus = false
	game.racers[0].done = true
	game.racers[0].safe = true
	game.racers[0].time = 4.0
	game.racers[1].done = false
	game.racers[1].alt = 12.0
	assert(game.duel.playback_speed() == 4.0)
	game.duel.update_winner_focus()
	assert(game.duel.winner_focus and game.duel.focus_slot == 0)
	game.racers[1].alt = 4.0
	assert(game.duel.playback_speed() == 1.0)
	game.racers[0].done = false
	game.racers[0].alt = 4.0
	game.racers[1].done = true
	assert(game.duel.playback_speed() == 1.0)
	game.duel.prepare_jump()
	assert(not game.duel.winner_focus)
	game.queue_free()
	await process_frame
	print("PASS early chute: faster wait, identical replay time, tie boundary, crashed first player, input protection, focus reset")
	quit()
