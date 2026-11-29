extends SceneTree
const FPS := 16
const OUT := "res://work/reddit-gif-frames"
var game: Node
var scene: SubViewport
var game_view: SubViewport
var headline: Label
var caption: Label
func _initialize() -> void: call_deferred("capture")
func label_at(parent: Node, text: String, pos: Vector2, box: Vector2, font_size: int, font: Font) -> Label:
	var item := Label.new()
	item.text = text
	item.position = pos
	item.size = box
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", Color("401333"))
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item
func frame(index: int) -> void:
	game.responsive.update()
	game.toon_art.sync_ui()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(scene.get_texture().get_image().save_png(OUT + "/%04d.png" % index) == OK)
func finish_round() -> void:
	for tick in range(2000):
		if game.state == "results": return
		if game.state == "race" and not game.racers[0].open and game.racers[0].alt <= 16.5: game._deploy(0)
		game._process(1.0/60.0)
func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = SubViewport.new()
	scene.size = Vector2i(720,720)
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(scene)
	game_view = SubViewport.new()
	game_view.size = Vector2i(540,960)
	game_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(game_view)
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://reddit-promo-capture.dat"
	game.legacy_save_path = "user://reddit-promo-capture.cfg"
	game_view.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	game.ads.bridge = null
	game.ads.offer.button.hide()
	game.reviews.set_process(false)
	game.updates.set_process(false)
	game.feedback.set_process(false)
	game.feedback.stop_all()
	game.sound_enabled = false
	game.music_enabled = false
	game.rng.seed = 72931
	game.dialogue_rng.seed = 72931
	var background := ColorRect.new()
	background.size = Vector2(720,720)
	background.color = Color("fff1d0")
	scene.add_child(background)
	var image := TextureRect.new()
	image.texture = game_view.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = Vector2(405,720)
	scene.add_child(image)
	var separator := ColorRect.new()
	separator.position = Vector2(405,0)
	separator.size = Vector2(5,720)
	separator.color = Color("401333")
	scene.add_child(separator)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/toon/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(429,45)
	logo.size = Vector2(267,160)
	scene.add_child(logo)
	var font: Font = game.toon_art.bold
	headline = label_at(scene,"TINY JELLIES.\nBIG DROPS.",Vector2(432,245),Vector2(264,160),34,font)
	caption = label_at(scene,"Pick your jelly.\nQuestion your parachute.",Vector2(432,427),Vector2(264,100),22,font)
	label_at(scene,"ON GOOGLE PLAY",Vector2(432,602),Vector2(264,48),23,font)
	label_at(scene,"FREEFALL RACERS",Vector2(432,653),Vector2(264,30),16,font)
	game.credits = 1354
	game.displayed_career_points = 1354.0
	game.owned_chutes.append(4)
	game.selected_character = 1
	game.selected_chute = 4
	game._assign_characters()
	game._menu()
	for index in range(20):
		game._process(1.0/FPS)
		await frame(index)
	game._start_round()
	game._process(3.01)
	headline.text = "OPEN LATE.\nLAND FIRST."
	caption.text = "One tap.\nA lot of questionable decisions."
	for index in range(20,116):
		if game.state == "race" and not game.racers[0].open and game.racers[0].alt <= 16.5: game._deploy(0)
		game._process(1.5/FPS)
		await frame(index)
	finish_round()
	for round_index in [2,3]:
		game.round_number = round_index
		game._start_round()
		game._process(3.01)
		finish_round()
	game._podium()
	headline.text = "ZERO BONES.\nZERO DIGNITY."
	caption.text = "Meet JellyChute.\nStick the landing!"
	for index in range(116,160):
		game._process(1.0/FPS)
		await frame(index)
	for path in [game.save_path,game.save_path+".tmp",game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	print("Captured 160 frames at 720x720 for a 10-second promo")
	quit()
