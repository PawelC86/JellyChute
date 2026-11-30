extends SceneTree
class PrivacyBridge extends "res://editor_ad_mock.gd":
	var required := false
	var privacy_active := false
	var opens := 0
	func isPrivacyOptionsRequired() -> bool: return required
	func isPrivacyFormActive() -> bool: return privacy_active
	func showPrivacyOptions() -> void:
		opens += 1
		privacy_active = true

func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://child-privacy-check-unused.dat"
	game.legacy_save_path = "user://child-privacy-check-unused.cfg"
	root.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	var bridge := PrivacyBridge.new()
	game.ads.add_child(bridge)
	game.ads.bridge = bridge
	game.options.open()
	game.options.show_privacy()
	await process_frame
	await process_frame
	assert(game.options.policy_text.get_parsed_text().contains("players aged 7 and above"))
	assert(game.options.policy_text.get_parsed_text().contains("same child-directed"))
	assert(not game.options.ad_privacy_button.visible)
	bridge.required = true
	game.options._process(0.0)
	assert(game.options.ad_privacy_button.visible)
	assert(game.options.policy_scroll.position.y > game.options.ad_privacy_button.position.y + game.options.ad_privacy_button.size.y)
	game.options.ad_privacy_button.pressed.emit()
	assert(bridge.opens == 1 and game.ads.privacy_busy())
	game.options.close()
	assert(paused and game.options.busy(), "Keep the game paused while a native privacy form is active")
	bridge.privacy_active = false
	bridge.required = false
	game.options._process(0.0)
	assert(not game.options.ad_privacy_button.visible)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://work/child-privacy-panel.png")
	game.options.close()
	assert(not paused)
	game.queue_free()
	await process_frame
	print("PASS child privacy text, conditional UMP entry point, live status changes, native-form pause, close")
	quit()