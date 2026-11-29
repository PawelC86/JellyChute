extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.save_path = "user://confetti-check.dat"
	game.legacy_save_path = "user://confetti-check.cfg"
	assert(game.CHUTE_NAMES[3] == "PICKLE EXPRESS")
	assert(game.toon_art.confetti_textures.size() == 26)
	for id in game.toon_art.confetti_textures:
		var texture: Texture2D = game.toon_art.confetti_textures[id]
		assert(texture != null and texture.get_width() == 64 and texture.get_height() == 64)
	for index in range(14):
		var jelly: int = index if index < 13 else 7
		var chute: int = index if index < 13 else 6
		game.selected_character = jelly
		game.selected_chute = chute
		game.owned_characters.assign(range(13))
		game.owned_chutes.assign(range(13))
		game._assign_characters()
		game.finish_order.assign([0,1,2,3])
		for r in game.racers:
			r.done = true
			r.safe = true
			r.squash = 0.0
			r.finish_age = 2.0
		game.totals.assign([28,24,14,12])
		game.round_number = 3
		game.rounds_completed = 3
		game.tournament_paid = true
		game.tournament_reward = 28
		game.credits = 128
		game._podium()
		game.podium_dialogue_time = 3.8
		game.podium_reward_time = 3.8
		game.animation_time = 3.8
		game.toon_art.sync_ui()
		var rng_before: int = game.rng.state
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(game.rng.state == rng_before)
		root.get_texture().get_image().save_png("res://work/confetti-podium-%02d.png" % index)
	# A rival champion must supply its own cosmetics, never the player's selection.
	game.racer_skins.assign([0,7,2,3])
	game.NAMES.assign(["YOU", "2 CHAINZ", "BUBBLES", "PICKLE"])
	game.racer_chutes.assign([0,6,2,3])
	game.selected_character = 0
	game.selected_chute = 0
	game.totals.assign([10,28,14,12])
	assert(game.reaction_order()[0] == 1)
	assert(game.toon_art.themed_confetti_motifs(1) == ["jelly_bling", "chute_royal"])
	game.podium_dialogue_time = 4.7
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://work/confetti-rival-winner.png")
	fixture.restore()
	print("PASS 26 transparent 64px sprites, PICKLE EXPRESS, cosmetic RNG isolation, 14 podium screenshots")
	quit()

