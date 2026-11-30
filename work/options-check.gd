extends SceneTree
var game: Node
func _initialize() -> void:
	call_deferred("run")
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://work/options-%s.png" % name)
func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://options-test-records.dat"
	game.legacy_save_path = "user://options-test-records.cfg"
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(game)
	game.set_process(false)
	assert(game.sound_enabled and not game.vibration_enabled)
	game.menu_side_buttons[0].pressed.emit()
	assert(game.options.busy() and paused)
	assert(game.options.sound_toggle.text.is_empty() and game.options.music_toggle.text.is_empty())
	assert(not game.options.sound_toggle.get_node("SpeakerIcon").muted and not game.options.music_toggle.get_node("SpeakerIcon").muted)
	assert(game.options.vibration_toggle.text == "OFF")
	assert(game.options.sound_toggle.position.x + game.options.sound_toggle.size.x < game.options.effects_slider.position.x)
	assert(game.options.music_toggle.position.x + game.options.music_toggle.size.x < game.options.music_slider.position.x)
	var privacy_button: Button = game.options.panel.get_node("PrivacyButton")
	var close_button: Button = game.options.panel.get_node("BottomClose")
	assert(close_button.size.x == privacy_button.size.x and close_button.position.x == privacy_button.position.x)
	assert(close_button.text == "CLOSE" and close_button.position.y > privacy_button.position.y + privacy_button.size.y)
	for bounds in [Rect2(0,0,540,960),Rect2(0,0,432,960),Rect2(0,0,411,960),Rect2(0,0,600,800),Rect2(0,42,540,1098)]:
		game.responsive.apply_bounds(bounds)
		var layer := game.ui.get_parent() as CanvasLayer
		var panel_rect: Rect2 = layer.transform * game.options.panel.get_global_rect()
		assert(bounds.encloses(panel_rect))
		assert(panel_rect.get_center().distance_to(bounds.get_center()) < 0.01)
		var shade_rect: Rect2 = game.options.shade.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, game.options.shade.size)
		assert(shade_rect.position.distance_to(root.get_visible_rect().position) < 0.01)
		assert(shade_rect.size.distance_to(root.get_visible_rect().size) < 0.01)
	game.responsive.update()
	for control in game.find_children("*", "Button", true, false):
		assert(control.has_theme_stylebox_override("focus"), "No default gray focus border: " + control.name)
	await shot("settings")
	for child in game.options.panel.get_children():
		if child is TextureRect:
			assert(child.size.x <= 240 and child.size.y <= 108, "Artwork must fit its intended slot")
	game.options.sound_toggle.pressed.emit()
	var haptics: Array = []
	game.feedback.haptic_requested.connect(func(duration, amplitude): haptics.append([duration, amplitude]))
	game.feedback.last_haptic_at = Time.get_ticks_msec()
	game.options.vibration_toggle.pressed.emit()
	assert(haptics == [[180, 1.0]], "ON must emit a strong preview even during haptic cooldown")
	assert(not game.sound_enabled and game.vibration_enabled)
	assert(game.options.sound_toggle.get_node("SpeakerIcon").muted)
	game.sound.stop()
	var old_stream = game.sound.stream
	game._tone(440.0, 0.1)
	assert(not game.sound.playing and game.sound.stream == old_stream)
	var config := ConfigFile.new()
	assert(config.load_encrypted_pass(game.save_path, game.SAVE_PASSWORD) == OK)
	assert(not config.get_value("settings", "sound_enabled"))
	assert(config.get_value("settings", "vibration_enabled"))
	game.sound_enabled = true
	game.vibration_enabled = false
	game._load_record()
	assert(not game.sound_enabled and game.vibration_enabled)
	game.save_blocked = true
	game.options.toggle_sound()
	assert(not game.sound_enabled and not game.options.status.text.is_empty())
	game.options.toggle_vibration()
	assert(game.vibration_enabled)
	game.save_blocked = false
	game.options.show_privacy()
	await process_frame
	await process_frame
	assert(paused and game.options.page == "privacy")
	assert(not game.options.policy_text.selection_enabled and not game.options.policy_text.context_menu_enabled)
	assert(game.options.panel.get_child(game.options.panel.get_child_count() - 1).text == "BACK")
	assert(game.options.panel.get_child(game.options.panel.get_child_count() - 1).get_theme_stylebox("focus") is StyleBoxEmpty)
	assert(game.options.policy_text.get_parsed_text().contains("JellyChute: Freefall Racers"))
	assert(game.options.policy_text.get_parsed_text().contains("9. Contact"))
	var scroll = game.options.panel.get_node("PrivacyScroll")
	assert(scroll.get_v_scroll_bar().max_value > scroll.size.y)
	for bounds in [Rect2(0,0,540,960),Rect2(0,0,432,960),Rect2(0,0,411,960),Rect2(0,0,600,800),Rect2(0,42,540,1098)]:
		game.responsive.apply_bounds(bounds)
		var layer := game.ui.get_parent() as CanvasLayer
		var panel_rect: Rect2 = layer.transform * game.options.panel.get_global_rect()
		assert(bounds.encloses(panel_rect))
		assert(panel_rect.get_center().distance_to(bounds.get_center()) < 0.01)
		var shade_rect: Rect2 = game.options.shade.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, game.options.shade.size)
		assert(shade_rect.position.distance_to(root.get_visible_rect().position) < 0.01)
		assert(shade_rect.size.distance_to(root.get_visible_rect().size) < 0.01)
	game.responsive.update()
	await shot("privacy")
	var start: Vector2 = scroll.get_global_transform_with_canvas() * Vector2(180, 450)
	var end: Vector2 = scroll.get_global_transform_with_canvas() * Vector2(180, 180)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = start
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = end
	root.push_input(drag, true)
	assert(scroll.scroll_vertical >= 260, "Finger swipe must scroll the policy")
	drag.position = start
	root.push_input(drag, true)
	assert(scroll.scroll_vertical <= 10, "Reverse swipe must return to the top")
	touch.pressed = false
	touch.position = start
	root.push_input(touch, true)
	assert(game.options.touch_index == -1)

	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	game.options._input(back)
	assert(game.options.page == "options" and paused)
	game.options._input(back)
	assert(not game.options.busy() and not paused and game.state == "menu")
	game.options.open()
	game.options.panel.get_node("BottomClose").pressed.emit()
	assert(not game.options.busy() and not paused)
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	print("PASS options: defaults, gear, toggles, mute, encrypted save/reload, rollback, offline policy/scroll, Escape, safe bounds")
	quit()
