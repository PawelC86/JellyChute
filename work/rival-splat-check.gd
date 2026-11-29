extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.rng.seed = 741853
	var crashes := 0
	var assigned := 0
	for trial in range(1000):
		game.start_altitude = 54.0
		game._reset_racers()
		game._plan_rival_openings()
		game.state = "race"
		game.racers[0].done = true
		for slot in range(1, 4):
			if game.racers[slot].missed_pull:
				assigned += 1
		# Check missed pulls even when opponents react to an early player opening.
		if trial % 2 == 0:
			for r in game.racers:
				r.alt = 34.0
				r.speed = game.TERMINAL
			game._react_to_early_deployment()
		for tick in range(2400):
			game.race_time += 1.0 / 60.0
			game._advance_racers(1.0 / 60.0)
			if game.finish_order.size() == 3:
				break
		assert(game.finish_order.size() == 3)
		for slot in range(1, 4):
			assert(game.racers[slot].safe != game.racers[slot].missed_pull)
			if not game.racers[slot].safe:
				crashes += 1
	assert(crashes == assigned)
	assert(crashes >= 110 and crashes <= 190)
	assert(not game.racers[0].missed_pull)
	print("PASS %d / 3000 rival splats (%.2f%%), normal physics, reactive and normal rounds, player excluded" % [crashes, crashes / 30.0])
	fixture.restore()
	quit()
