extends SceneTree
var game: Node
var canvas: SubViewport
const OUT := "res://marketing/google-play/screenshots"
func _initialize() -> void:
	call_deferred("capture")
func shot(filename: String) -> void:
	game.responsive.update()
	game.toon_art.sync_ui()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := canvas.get_texture().get_image()
	assert(image.get_size() == Vector2i(1080, 1920))
	assert(image.save_png(OUT + "/" + filename + ".png") == OK)
	print("Captured ", filename, " ", image.get_size())
func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	canvas = SubViewport.new()
	canvas.size = Vector2i(1080, 1920)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://store-capture-records.dat"
	game.legacy_save_path = "user://store-capture-records.cfg"
	canvas.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	game.ads.bridge = null
	game.ads.offer.button.hide()
	game.reviews.set_process(false)
	game.updates.set_process(false)
	game.sound_enabled = false
	game.music_enabled = false
	game.rng.seed = 72931
	game.dialogue_rng.seed = 72931
	game._menu()
	game._select_character(0)
	game.animation_time = 1.4
	game._process(0.6)
	await shot("01-choose-your-jelly")
	for round_index in range(1, 4):
		game.round_number = round_index
		game._start_round()
		var captured_flight := false
		var after_deploy := 0.0
		for frame in range(6000):
			if game.state == "race" and not game.racers[0].open and game.racers[0].alt <= 18.5:
				game._deploy(0)
			game._process(1.0 / 60.0)
			if game.racers[0].open: after_deploy += 1.0 / 60.0
			if round_index == 1 and after_deploy >= 0.65 and not captured_flight:
				await shot("02-parachute-race")
				captured_flight = true
			if game.state == "results": break
		assert(game.state == "results")
		if round_index == 3:
			game._process(0.3)
			await shot("03-round-results")
	game._podium()
	game._process(2.95)
	await shot("04-victory-podium")
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	canvas.queue_free()
	quit()
