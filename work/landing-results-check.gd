extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game._action()
	game.state = "race"
	game.round_learned = true
	for tick in range(12000):
		if not game.racers[0].open and game.racers[0].alt <= 19.0:
			game._deploy(0)
		game.race_time += game.PHYSICS_STEP
		game._advance_racers(game.PHYSICS_STEP)
		if game.finish_order.size() == 4:
			break
	assert(game.finish_order.size() == 4)
	game._results()
	for r in game.racers:
		r.finish_age = 1.4
		r.squash = 0.0
	game.animation_time = 5.3
	game.particles.clear()
	game.dust.clear()
	game.toon_art.sync_ui()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://work/landing-results.png")
	assert(game.state == "results" and not game.action.disabled)
	game._action()
	assert(game.round_number == 2 and game.state == "countdown")
	game.round_number = 3
	game.state = "results"
	game._action()
	assert(game.state == "podium")
	fixture.restore()
	print("PASS landing results, next round directly, final podium; screenshot saved")
	quit()
