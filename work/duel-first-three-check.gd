extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://duel-first-three-%d.dat" % Time.get_ticks_usec()
	game.legacy_save_path = game.save_path + ".cfg"
	root.add_child(game)
	game.set_process(false)
	game.sound_enabled = false
	game.duel.enabled = true
	game.duel_last_starter = -1
	game.duel.start()
	var first: int = game.duel.current_player
	assert(first in [0, 1])
	game._load_record()
	assert(game.duel_last_starter == first)
	# A draw consumes two jumps and awards no point; then three wins end the match.
	for round_idx in range(4):
		assert(game.duel.current_player == (first + round_idx) % 2)
		for jump in range(2):
			assert(game.duel.jump_index == jump)
			var player: int = game.duel.current_player
			game.racers[0].safe = round_idx > 0
			game.racers[0].time = 5.0 if player == 0 else 6.0
			game.duel.finish_jump()
			assert(game.duel.history.size() == round_idx * 2 + jump + 1)
			if jump == 0:
				assert(game.duel.scores[0] == maxi(0, round_idx - 1))
	assert(game.duel.scores == [3, 0])
	assert(game.state == "podium" and game.tournament_paid and game.credits == 30)
	game.duel.pay_reward()
	assert(game.credits == 30)
	game.duel.start()
	assert(game.duel.current_player == 1 - first)
	game._load_record()
	assert(game.duel_last_starter == 1 - first)
	# Five decisive rounds, with a second-jump win at 2:2.
	var winners := [0, 1, 0, 1, 1]
	for winner in winners:
		for jump in range(2):
			game.racers[0].safe = true
			game.racers[0].time = 5.0 if game.duel.current_player == winner else 6.0
			game.duel.finish_jump()
	assert(game.duel.scores == [2, 3] and game.duel.history.size() == 10)
	assert(game.state == "podium" and game.credits == 60)
	game.duel.start()
	assert(game.duel.current_player == first)
	assert(game.duel.compare_attempts({"safe": true, "time": 5.0}, {"safe": true, "time": 5.0}) == -1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("PASS first to three: two jumps, draw, 3:0, 2:3, exactly-once reward, alternating round and persisted tournament starters")
	quit()
