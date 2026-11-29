extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://music-audio-test.dat"
	game.legacy_save_path = "user://music-audio-test.cfg"
	for path in [game.save_path, game.save_path + ".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(game)
	game.set_process(false)
	assert(game.music_volume == 1.0 and game.effects_volume == 1.0, "Fresh settings default to 100 percent")
	var audio = game.feedback
	audio.set_process(false)
	audio._process(1.0)
	assert(audio.music.playing and audio.music.stream.loop)
	var stream = audio.music.stream
	game.options.open()
	audio._process(1.0)
	assert(paused and audio.music.playing and audio.music.stream == stream)
	var preview_events: Array[String] = []
	audio.sound_played.connect(func(event: String): preview_events.append(event))
	game.options.effects_slider.value = 30
	game.options._save_volumes()
	assert(preview_events == ["volume_preview"], "Effects volume previews a bright two-note cue")
	var preview_voice = audio.voices[(audio.voice_index - 1) % audio.voices.size()]
	assert(is_equal_approx(preview_voice.volume_db, 1.0 + linear_to_db(0.3)))
	audio.update_effects_volume()
	assert(is_equal_approx(preview_voice.volume_db, 1.0 + linear_to_db(0.3)), "Preview boost survives volume refresh")
	preview_events.clear()
	game.options.music_slider.value = 65
	game.options._save_volumes()
	assert(preview_events.is_empty(), "Music slider must not preview effects")
	game.options._flush_volumes()
	assert(is_equal_approx(game.effects_volume, 0.3) and is_equal_approx(game.music_volume, 0.65))
	game._feedback("land")
	var voice = audio.voices[(audio.voice_index - 1) % audio.voices.size()]
	assert(is_equal_approx(voice.volume_db, -5.0 + linear_to_db(0.3)))
	game.options.toggle_sound()
	preview_events.clear()
	game.options.effects_slider.value = 25
	game.options._save_volumes()
	assert(preview_events.is_empty(), "Muted effects must stay silent during preview")
	game.options.effects_slider.value = 30
	game.options._save_volumes()
	audio._process(1.0)
	assert(not game.sound_enabled and audio.music.playing)
	game.options.toggle_music()
	audio._process(1.0)
	assert(not audio.music.playing)
	game.options.toggle_sound()
	game._feedback("land")
	assert(audio.voices[(audio.voice_index - 1) % audio.voices.size()].playing)
	game.effects_volume = 1.0
	game.music_volume = 1.0
	game.music_enabled = true
	game._load_record()
	assert(is_equal_approx(game.effects_volume, 0.3) and is_equal_approx(game.music_volume, 0.65) and not game.music_enabled)
	game.options.toggle_music()
	game.save_blocked = true
	game.options.music_slider.value = 10
	game.options.effects_slider.value = 10
	game.options._flush_volumes()
	assert(is_equal_approx(game.music_volume, 0.65) and is_equal_approx(game.effects_volume, 0.3))
	game.save_blocked = false
	game.options.close()
	game.state = "shop"
	audio._process(1.0)
	assert(audio.music.playing)
	game.state = "results"
	game.round_accent_played = false
	game.sound_enabled = false
	game._finish_results()
	assert(audio.round_accent.playing and not audio.round_accent.stream.loop)
	assert(is_equal_approx(audio.round_accent.volume_db, linear_to_db(game.music_volume) - 12.0))
	audio.round_accent.stop()
	game._finish_results()
	assert(not audio.round_accent.playing, "Results refresh must not replay the accent")
	game.round_accent_played = false
	game.music_enabled = false
	game._finish_results()
	assert(not audio.round_accent.playing)
	game.music_enabled = true
	game.round_accent_played = false
	game._finish_results()
	assert(audio.round_accent.playing)
	game.state = "podium"
	audio._process(1.0)
	assert(audio.music.playing and audio.music.stream == audio.music_tracks["mission-wobble-complete"] and audio.music.stream.loop)
	assert(not audio.round_accent.playing, "Podium must stop the round accent")
	game.music_volume = 0.4
	audio._process(1.0)
	assert(is_equal_approx(audio.music.volume_db, linear_to_db(0.4) - 12.0))
	game.music_enabled = false
	audio._process(1.0)
	assert(not audio.music.playing)
	game.music_enabled = true
	game.state = "menu"
	audio._process(1.0)
	assert(audio.music.playing and audio.music.stream == audio.music_tracks["cloud-cocktail"])
	game.state = "countdown"
	audio._process(1.0)
	assert(not audio.music.playing)
	game.state = "menu"
	audio._process(1.0)
	assert(audio.music.playing)
	audio._notification(NOTIFICATION_APPLICATION_PAUSED)
	assert(not audio.music.playing)
	audio._notification(NOTIFICATION_APPLICATION_RESUMED)
	audio._process(1.0)
	assert(audio.music.playing)
	assert(game._valid_audio_volume("bad", 0.55) == 0.55)
	assert(game._valid_audio_volume(4.0, 0.55) == 1.0)
	for path in [game.save_path, game.save_path + ".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	await process_frame
	print("PASS effects volume preview with selected gain/mute, looping music in menu/options/shop, round and background stop, independent mute/volume, save/reload and rollback")
	quit()
