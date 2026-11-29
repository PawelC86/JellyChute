extends SceneTree
var heard: Array[String] = []
var pulses := 0
func _initialize() -> void:
	call_deferred("run")
func pulse(_duration: int, _amplitude: float) -> void:
	pulses += 1
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://feedback-test-records.dat"
	game.legacy_save_path = "user://feedback-test-records.cfg"
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(game)
	game.set_process(false)
	game.feedback.sound_played.connect(func(event): heard.append(event))
	game.feedback.haptic_requested.connect(pulse)
	assert(game.sound_enabled and not game.vibration_enabled)
	for event in game.feedback.EVENTS:
		assert(game.feedback.streams[event] != null and game.feedback.streams[event].get_length() > 0.05)
	game._start_round()
	game._process(1.01)
	game._process(1.01)
	game._process(1.01)
	assert(heard == ["countdown_3", "countdown_2", "countdown_1", "go"])
	assert(pulses == 0)
	game._deploy(0)
	assert(heard.back() == "deploy")
	game.racers[0].alt = 0.0
	game.racers[0].speed = 2.0
	game.racers[0].deploy_altitude = 18.0
	game._land(0)
	assert(heard.back() == "land")
	var count := heard.size()
	game.racers[1].speed = 2.0
	game._land(1)
	assert(heard.size() == count, "Opponent landing must not trigger player feedback")
	game._reset_racers()
	game.racers[0].speed = game.TERMINAL
	game._land(0)
	assert(heard.back() == "crash")
	game._return_to_menu()
	game.feedback.last_ui_at = -1000
	game._cycle_character(1)
	assert(heard.back() == "browse")
	game.feedback.last_ui_at = -1000
	game._cycle_chute(1)
	assert(heard.back() == "browse")
	game.sound_enabled = false
	game.vibration_enabled = false
	count = heard.size()
	game._feedback("land")
	assert(heard.size() == count and pulses == 0)
	game.vibration_enabled = true
	game.feedback.last_haptic_at = -1000
	game._feedback("land")
	assert(heard.size() == count and pulses == 1, "Haptics work independently of sound")
	game.sound_enabled = true
	game.vibration_enabled = false
	game._feedback("land")
	assert(heard.size() == count + 1 and pulses == 1)
	game.options.open()
	game.options.toggle_sound()
	assert(not game.sound_enabled)
	for voice in game.feedback.voices: assert(not voice.playing)
	game.options.close()
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	await process_frame
	await process_frame
	print("PASS 18 loaded clips, 3/2/1/GO, deploy, safe/crash, player-only landings, browse, independent mute/haptics, stop all voices")
	quit()
