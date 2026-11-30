extends SceneTree

class CloudProbe extends "res://main.gd":
	var clouds: Array[Vector2] = []
	func _ready() -> void: pass
	func _cloud(pos: Vector2, _size: float) -> void: clouds.append(pos)
	func _bird(_pos: Vector2, _phase: float) -> void: pass

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var prefix := "user://startup-shop-check-%d" % Time.get_ticks_usec()
	var game = load("res://main.tscn").instantiate()
	game.save_path = prefix + ".dat"
	game.legacy_save_path = prefix + ".cfg"
	root.add_child(game)
	game.set_process(false)
	assert(game.selected_character == 1 and game.selected_chute == 1)
	assert(game.racer_skins[0] == 1 and game.chute_skin(0) == 1)
	# Saving options before the first game must retain the new-install defaults.
	assert(game._save_record() == OK)
	game._load_record()
	assert(game.selected_character == 1 and game.selected_chute == 1)
	game._open_shop()
	game.credits = 2000
	game.save_blocked = true
	game._shop_character_action(4)
	assert(game.selected_character == 1 and not game.character_confirmed)
	assert(game.credits == 2000 and not game.owns_character(4))
	game._select_shop_tab(1)
	game._shop_chute_action(4)
	assert(game.selected_chute == 1 and not game.character_confirmed)
	assert(game.credits == 2000 and not game.owns_chute(4))
	game.save_blocked = false
	game._select_shop_tab(0)
	game._shop_character_action(4)
	assert(game.selected_character == 4 and game.racer_skins[0] == 4)
	assert(game.credits == 1500 and game.owns_character(4))
	assert(game.toon_art.shop_buy_buttons[0].text == "EQUIPPED")
	game._select_shop_tab(1)
	game._shop_chute_action(4)
	assert(game.selected_chute == 4 and game.credits == 1350)
	assert(game.toon_art.shop_chute_buttons[0].text == "EQUIPPED")
	game.selected_character = 1
	game.selected_chute = 1
	game._load_record()
	assert(game.selected_character == 4 and game.selected_chute == 4)
	assert(game.credits == 1350)
	# Preserve an existing player's saved choice.
	game.selected_character = 0
	game.selected_chute = 2
	assert(game._save_record() == OK)
	game._load_record()
	assert(game.selected_character == 0 and game.selected_chute == 2)
	var probe := CloudProbe.new()
	probe.racers.assign([{"done": false, "speed": 0.0}])
	for altitude in [29.4, 48.0, 63.0]:
		probe.camera_alt = altitude
		probe.state = "countdown"
		probe.clouds.clear()
		probe._draw_flight_world()
		var waiting := probe.clouds.duplicate()
		assert(not waiting.is_empty())
		probe.state = "race"
		probe.clouds.clear()
		probe._draw_flight_world()
		assert(probe.clouds == waiting, "Cloud banks must not pop in when countdown ends")
	probe.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	print("PASS Mango/Sunny Side defaults, first-save reload, immediate buy/equip, wallet, rollback, saved selections, countdown/race cloud continuity")
	quit()