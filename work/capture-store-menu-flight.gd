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
	game.credits = 1354
	game.displayed_career_points = 1354.0
	game.owned_chutes.append(4)
	game.selected_character = 1
	game.selected_chute = 4
	game._assign_characters()
	game._menu()
	game.animation_time = 1.4
	game._process(0.6)
	await shot("01-choose-your-jelly")
	game.owned_characters.append(4)
	game.owned_chutes.append(11)
	game.selected_character = 4
	game.selected_chute = 11
	game._assign_characters()
	game.racer_skins.assign([4, 11, 12, 5])
	game.racer_chutes.assign([11, 9, 7, 12])
	for i in range(4):
		game.COLORS[i] = game.CHARACTER_COLORS[game.racer_skins[i]]
		game.NAMES[i] = "YOU" if i == 0 else game.CHARACTER_NAMES[game.racer_skins[i]]
	game._start_round()
	game._process(3.01)
	for i in range(1, 4):
		game.racers[i].target = [0.0, 24.0, 10.5, 17.8][i]
		game.racers[i].missed_pull = false
	var since_deploy := 0.0
	for frame in range(2000):
		if not game.racers[0].open and game.racers[0].alt <= 20.0:
			game._deploy(0)
		if game.racers[0].open: since_deploy += 1.0 / 60.0
		game._process(1.0 / 60.0)
		if since_deploy >= 0.6: break
	assert(game.racers[0].open and game.racers[1].open and not game.racers[2].open)
	await shot("02-parachute-race")
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	canvas.queue_free()
	quit()

