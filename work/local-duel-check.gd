extends SceneTree
var game: Node2D
var capture := false
func _initialize() -> void: call_deferred("run")
func shot(label: String) -> void:
	if not capture: return
	game.toon_art.sync_ui()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://work/duel-" + label + ".png") == OK)
func run() -> void:
	capture = DisplayServer.get_name() != "headless"
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://duel-check-%d.dat" % Time.get_ticks_usec()
	game.legacy_save_path = game.save_path + ".cfg"
	root.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.feedback.stop_all()
	var skill_before: float = game.player_skill
	var best_before: float = game.best_time
	await shot("menu-solo")
	game.duel.toggle()
	assert(game.duel.enabled and game.action.text == "CONFIRM PLAYER 1")
	game._select_character(1)
	game.selected_chute = 1
	await shot("menu-player1")
	game._action()
	assert(game.duel.setup_player == 1 and game.state == "menu")
	game._open_shop()
	game._return_to_menu()
	assert(game.duel.setup_player == 1, "Shop must preserve PLAYER 2 setup stage")
	game._select_character(2)
	game.selected_chute = 2
	await shot("menu-player2")
	game._action()
	assert(game.state == "duel_ready")
	assert(game.duel.characters == [1, 2] and game.duel.chutes == [1, 2])
	var sequence: Array[int] = []
	for attempt in range(8):
		assert(game.state == "duel_ready")
		assert(game.action.text == "I'M READY!" and not game.action.disabled)
		sequence.append(game.duel.current_player)
		assert(game.active_slots().size() == (1 if attempt % 2 == 0 else 2))
		var expected_height: float = game.duel.heights[0 if attempt < 4 else 1]
		assert(game.start_altitude == expected_height)
		game._process(0.5)
		assert(game.state == "duel_ready" and game.racers[0].alt == expected_height)
		if attempt == 1: await shot("ready")
		game._action()
		assert(game.state == "countdown")
		game._process(3.1)
		assert(game.state == "race")
		var good_path: String = game.save_path
		if attempt == 7: game.save_path = "user://missing-duel-test-directory/save.dat"
		var opened := false
		for frame in range(6000):
			if game.state not in ["race", "settle"]: break
			if not opened and game.racers[0].alt <= (20.0 if game.duel.current_player == 0 else 19.0):
				game._deploy(0)
				opened = true
			var delta: float = 1.0 / 60.0 if attempt % 2 == 0 else [0.011, 0.023, 0.016][frame % 3]
			var previous_state: String = game.state
			var previous_clock: float = game.race_time
			game._process(delta)
			if game.state in ["race", "settle"]:
				var expected_clock := 0.0
				for slot in game.active_slots():
					expected_clock = maxf(expected_clock, float(game.racers[slot].flight_elapsed))
				assert(is_equal_approx(game.race_time, expected_clock), "HUD clock must follow the last active flight")
				if previous_state == "settle":
					assert(is_equal_approx(game.race_time, previous_clock), "HUD clock must stay frozen throughout landing results")
			if previous_state == "race" and game.state == "settle":
				assert(game.finish_order.size() == game.active_slots().size())
				assert(game.timer >= 3.0 and game.timer <= 3.0 + game.CAMERA_SETTLE_DURATION)
				if attempt % 2 == 1:
					var first: Dictionary = game.duel.attempts[1 - game.duel.current_player]
					assert(is_equal_approx(game.racers[1].time, first.time), "Replay flight time must match across different frame rates")
					assert(game.racers[1].safe == first.safe)
				if attempt == 1: await shot("landing-results")
			if capture and attempt == 1 and frame == 85: await shot("flight")
		assert(game.duel.history.size() == attempt + 1)
		if attempt == 7:
			assert(game.state == "podium")
			assert(game.duel.reward_error and game.credits == 0 and not game.tournament_paid)
			game.save_path = good_path
			game._action()
		else:
			assert(game.state == "duel_ready", "Landing results must lead directly to next launch platform")
	assert(sequence == [0, 1, 1, 0, 0, 1, 1, 0])
	assert(game.state == "podium" and game.duel.history.size() == 8)
	assert(game.tournament_paid and game.credits == 30 and game.tournament_reward == 30)
	assert(game.player_skill == skill_before and game.best_time == best_before)
	game.duel.pay_reward()
	assert(game.credits == 30, "Reward must not be paid twice")
	game.podium_reward_time = 3.0
	await shot("podium")
	# Check the actual encrypted save by reloading through the production loader.
	game.credits = 0
	game._load_record()
	assert(game.credits == 30)
	game._return_to_menu()
	game.duel.toggle()
	assert(not game.duel.enabled and game.active_slots() == [0, 1, 2, 3])
	game._action()
	assert(game.state == "countdown")
	print("PASS: eight jumps, alternating order, two shared heights, ready gates, deterministic replay, shared wallet, one reward, solo isolation")
	# No pull must replay a crash without inventing a deployment.
	game._return_to_menu()
	game.duel.toggle()
	game.duel.start()
	game._action()
	game._process(3.1)
	for frame in range(6000):
		if game.state not in ["race", "settle"]: break
		game._process(1.0 / 60.0)
	assert(game.state == "duel_ready" and game.duel.history[0].deploy_time == -1.0)
	game._action()
	game._process(3.1)
	for frame in range(6000):
		if game.state not in ["race", "settle"]: break
		game._process(1.0 / 60.0)
	assert(game.state == "duel_ready" and game.round_number == 2)
	assert(game.duel.history[0].deploy_time == -1.0 and not game.duel.history[0].safe)
	assert(game.duel.history[1].deploy_time == -1.0 and not game.duel.history[1].safe)
	assert(game.duel.scores == [0, 0])
	assert(game.duel.tied())
	assert(game.duel.compare_attempts({"safe": true, "time": 6.0}, {"safe": true, "time": 6.0}) == -1)
	assert(game.duel.compare_attempts({"safe": false}, {"safe": true, "time": 9.0}) == 1)
	assert(game.duel.compare_attempts({"safe": true, "time": 5.0}, {"safe": true, "time": 6.0}) == 0)
	# Abandonment gives no extra credits.
	game._return_to_menu()
	assert(game.credits == 30)
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: missed-pull replay, crash scoring, ties, abandoned tournament")
	quit()
