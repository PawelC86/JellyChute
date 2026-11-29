extends SceneTree
var game: Node
var fixture: RefCounted
var render := false
func _initialize() -> void:
	call_deferred("run")
func shot(name: String) -> void:
	if not render: return
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://work/rewarded-%s.png" % name)
func run() -> void:
	render = DisplayServer.get_name() != "headless"
	var Policy = preload("res://reward_policy.gd")
	var p = Policy.new()
	var at := 2000000000
	p.setup({})
	assert(not p.eligible(at, 1))
	assert(p.eligible(at, 2))
	p.dismiss(2)
	assert(not p.eligible(at, 2))
	assert(p.eligible(at, 3))
	assert(p.claimed("one", at, 3))
	assert(not p.claimed("one", at, 3))
	assert(not p.eligible(at + 1799, 6))
	assert(not p.eligible(at + 1800, 5))
	assert(p.eligible(at + 1800, 6))
	p.claimed("two", at + 1800, 6)
	var restarted = Policy.new()
	restarted.setup(p.data.duplicate(true))
	assert(not restarted.eligible(at + 5000, 20))
	assert(restarted.eligible(at + 86401, 20))
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://rewarded-test-records.dat"
	game.legacy_save_path = "user://rewarded-test-records.cfg"
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	game.ads.policy.setup({}, game.ads.now())
	game.ads_data = game.ads.policy.data
	game.ads_data["rewarded"] = {}
	game.ads.offer.policy.setup(game.ads_data.rewarded)
	if game.ads.bridge is Node: game.ads.bridge.queue_free()
	var mock = preload("res://editor_ad_mock.gd").new()
	game.ads.add_child(mock)
	game.ads.bridge = mock
	game.review_data["completed_tournaments"] = 2
	game.credits = 270
	game.displayed_career_points = 270
	game._menu()
	game.animation_time = 1.4
	game.ads.offer._process(0.016)
	assert(game.ads.offer.button.visible)
	assert(game.ads.offer.button.position.y > game.character_buttons[0].position.y + game.character_buttons[0].size.y + 8.0)
	# Left of the name plaque (x=150) and above menu controls (y=746).
	assert(game.ads.offer.button.position.x + game.ads.offer.button.size.x < 150)
	assert(game.ads.offer.button.position.y + game.ads.offer.button.size.y < 720)
	for bounds in [Rect2(0,0,540,960), Rect2(0,0,540,1200), Rect2(0,0,800,960)]:
		game.responsive.apply_bounds(bounds)
		game.responsive.apply_ui()
		game.ads.offer._process(0.0)
		assert(game.ads.offer.button.position.y + game.ads.offer.button.size.y < 746 + game.responsive.extra_height * 0.5)
		var arrow: Button = game.character_buttons[0]
		var options_button: Button = game.menu_side_buttons[0]
		var gap_above: float = game.ads.offer.button.position.y - arrow.position.y - arrow.size.y
		var gap_below: float = options_button.position.y - game.ads.offer.button.position.y - game.ads.offer.button.size.y
		assert(absf(gap_above - gap_below) <= 3.6, "Offer must be vertically centered between arrow and options")
	game.responsive.update()
	game.ads.offer._process(0.016)
	var offer: Node = game.ads.offer
	var before_motion: Vector2 = offer.button.position
	for tick in range(20): offer._process(0.1)
	assert(not offer.button.position.is_equal_approx(before_motion))
	assert(absf(offer.button.rotation) <= deg_to_rad(1.21))
	assert(offer.digits[0].scale == Vector2.ONE, "No early wave")
	var before_hide: float = offer.visible_seconds
	game.state = "shop"
	offer._process(0.1)
	game.state = "menu"
	offer._process(0.0)
	assert(offer.visible_seconds == before_hide, "Menu return must not reset the wave timer")
	for tick in range(21): offer._process(0.1)
	assert(offer.next_wave_at - offer.wave_started_at >= 12.0 and offer.next_wave_at - offer.wave_started_at <= 16.0)
	var scheduled: float = offer.next_wave_at
	for tick in range(80): offer._process(0.1)
	assert(offer.next_wave_at == scheduled, "No repeated wave within 8 seconds")
	if render:
		for profile in [["16-9", Vector2i(540,960)], ["18-9", Vector2i(480,960)], ["19-5-9", Vector2i(432,936)], ["20-9", Vector2i(432,960)], ["21-9", Vector2i(411,960)], ["tablet-3-4", Vector2i(600,800)]]:
			DisplayServer.window_set_size(profile[1])
			await process_frame
			await process_frame
			game.responsive.update()
			game.toon_art.sync_ui()
			for tick in range(64):
				offer._process(0.1)
				var screen_rect: Rect2 = offer.button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, offer.button.size)
				assert(game.responsive.safe_rect.encloses(screen_rect), "Offer outside safe area: " + profile[0])
				for other in game.character_buttons + game.chute_buttons + game.menu_side_buttons:
					var other_rect: Rect2 = other.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, other.size)
					assert(not screen_rect.intersects(other_rect), "Offer overlaps a button: " + profile[0])
			await shot("menu-" + profile[0])
			print("PASS animated offer safe area and no button overlap: ", profile[0])
		DisplayServer.window_set_size(Vector2i(540,960))
		await process_frame
		await process_frame
		game.responsive.update()
		game.toon_art.sync_ui()
		offer._process(0.0)
	await shot("menu")
	game.ads.offer.open_dialog()
	assert(paused and is_instance_valid(game.ads.offer.dialog))
	for control in game.find_children("*", "Button", true, false):
		assert(control.has_theme_stylebox_override("focus"), "No default gray focus border: " + control.name)
	await shot("confirm")
	game.ads.offer.accept()
	assert(mock.active and paused)
	game.ads._process(0.0)
	assert(game.ads.policy.data.cooldown == 300.0)
	var ad_policy = preload("res://ad_policy.gd").new()
	ad_policy.setup(game.ads.policy.data, game.ads.now())
	assert(ad_policy.data.cooldown == 300.0)
	await shot("mock")
	var complete = mock.overlay.get_child(0).get_child(0).get_child(0).get_child(2)
	complete.pressed.emit()
	game.ads._process(0.0)
	game.ads.offer._process(0.0)
	assert(game.credits == 770 and not paused)
	assert(game.ads.offer.policy.data.claims.size() == 1)
	assert(mock.pending_reward.is_empty())
	game.displayed_career_points = 770
	await shot("earned")
	# Replayed SDK delivery must never duplicate the wallet credit.
	mock.pending_reward = str(game.ads.offer.policy.data.last_reward_id)
	game.ads.offer._process(0.0)
	assert(game.credits == 770 and mock.pending_reward.is_empty())
	# Failed wallet saves leave the SDK reward pending for retry.
	mock.pending_reward = "retry-test"
	game.save_blocked = true
	game.ads.offer._process(0.0)
	assert(game.credits == 770 and mock.pending_reward == "retry-test")
	game.save_blocked = false
	game.ads.offer._process(0.0)
	assert(game.credits == 1270 and mock.pending_reward.is_empty())
	var config := ConfigFile.new()
	assert(config.load_encrypted_pass(game.save_path, game.SAVE_PASSWORD) == OK)
	assert(config.get_value("wallet", "credits") == 1270)
	assert(config.get_value("ads", "data").rewarded.claims.size() == 2)
	assert(not game.ads.offer.available())
	# Explicit early exit produces no callback and no credits.
	mock.showRewarded()
	var skip = mock.overlay.get_child(0).get_child(0).get_child(0).get_child(3)
	skip.pressed.emit()
	game.ads.offer._process(0.0)
	assert(game.credits == 1270 and mock.pending_reward.is_empty())
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	await process_frame
	await process_frame
	print("PASS rewarded: eligibility, rolling cap=2, restart, cooldown+turns, decline, mock, wallet+500, callback replay, save retry, early exit, responsive placement")
	quit()
