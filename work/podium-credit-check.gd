extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.save_path = "user://podium-credit-check.dat"
	game.legacy_save_path = "user://podium-credit-check.cfg"
	game.finish_order.assign([0, 1, 2, 3])
	for r in game.racers:
		r.done = true
		r.safe = true
	game.rounds_completed = 3
	game.round_number = 3
	game.totals.assign([28, 24, 14, 12])
	game.credits = 100
	game.tournament_paid = false
	game._podium()
	assert(game.credits == 128)
	for sample in [[0.0, 100], [2.11, 100], [2.52, 114], [2.92, 128], [8.0, 128]]:
		game.podium_reward_time = sample[0]
		assert(game.podium_displayed_credits() == sample[1])
	for shot in [["reveal", 0.35], ["hold", 0.75], ["flight", 1.5], ["impact", 2.17], ["complete", 3.0]]:
		game.podium_reward_time = shot[1]
		game.toon_art.sync_ui()
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://work/podium-credits-" + shot[0] + ".png")
	game._podium()
	assert(game.credits == 128)
	game.tournament_reward = 0
	game._podium()
	assert(game.podium_credit_reward == 0 and game.podium_displayed_credits() == 128)
	fixture.restore()
	print("PASS flight timing, animated counter 100 -> 128, zero reward, no duplicate payment; captured podium")
	quit()
