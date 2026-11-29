extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.rng.seed = 91573
	game._reset_racers()
	var counts := [0, 0, 0, 0]
	for trial in range(100000):
		for r in game.racers:
			r.missed_pull = false
		game._plan_rival_splats()
		var count := 0
		for slot in range(1, 4):
			count += int(game.racers[slot].missed_pull)
		counts[count] += 1
	assert(counts[3] == 0)
	assert(counts[2] >= 20 and counts[2] <= 90)
	var rate: float = (counts[1] + counts[2] * 2) / 3000.0
	assert(rate > 4.7 and rate < 5.3)
	print("PASS splats: counts=%s, marginal=%.3f%%" % [counts, rate])
	game.finish_order.assign([1, 2, 0, 3])
	for slot in range(4):
		game.racers[slot].done = true
		game.racers[slot].safe = true
		game.racers[slot].time = 7.53
	assert(game._ranked() == [0, 1, 2, 3])
	assert(game.live_order() == [0, 1, 2, 3])
	game.racers[0].time = 7.534
	game.racers[1].time = 7.526
	assert(game._ranked()[0] == 0)
	game.racers[1].time = 7.52
	assert(game._ranked()[0] == 1)
	game.racers[0].safe = false
	assert(game._ranked().back() == 0)
	print("PASS exact/displayed ties favor player; faster rivals and safe landings retain priority")
	fixture.restore()
	quit()
