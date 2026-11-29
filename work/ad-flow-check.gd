extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var fixture = preload("res://work/save_fixture.gd").new()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.policy.setup({}, game.ads.now())
	game.ads_data = game.ads.policy.data
	var mock = load("res://editor_ad_mock.gd").new()
	game.ads.add_child(mock)
	game.ads.bridge = mock
	for i in range(5): game.ads.completed()
	game.state = "results"
	game.round_number = 3
	game.action.disabled = true
	assert(game.ads.try_show())
	assert(paused and mock.active and mock.impressions == 1)
	game.ads._process(0.0)
	assert(game.ads.policy.session_ads == 1)
	assert(game.ads.policy.data.intro_done)
	assert(game.ads.policy.data.cooldown == 180.0)
	var button = mock.overlay.get_child(0).get_child(0).get_child(0).get_child(2)
	button.pressed.emit()
	game.ads._process(0.0)
	assert(not paused and not game.action.disabled and not game.ads.busy())
	assert(game.action.text == "SHOW PODIUM")
	var config := ConfigFile.new()
	assert(config.load_encrypted_pass(game.save_path, game.SAVE_PASSWORD) == OK)
	assert(config.get_value("ads", "data").intro_done)
	game.ads.policy.tick(180.0)
	for i in range(5): game.ads.completed()
	mock.active = true # unavailable: never block results
	assert(not game.ads.try_show())
	mock.active = false
	fixture.restore()
	game.free()
	print("PASS mock overlay, pause/close/results, callback accounting, encrypted persistence, unavailable ad")
	quit()
