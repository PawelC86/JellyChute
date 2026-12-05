extends SceneTree
class AdBridge extends RefCounted:
	var active := false
	var ready := true
	var impressions := 0
	var count_impression := true
	func isAdReady() -> bool: return ready and not active
	func isFlowActive() -> bool: return active
	func getImpressionCount() -> int: return impressions
	func showAd() -> void:
		active = true
		if count_impression: impressions += 1
	func prepareAd() -> void: pass
	func prepareRewarded() -> void: pass
func _initialize() -> void: call_deferred("run")
func complete_match(game: Node2D, fail_reward: bool = false) -> void:
	game.duel.start()
	if fail_reward: game.save_path = "user://missing-duel-ad-flow-dir/save.dat"
	game.duel.scores.assign([3, 1])
	game.duel.jump_index = 1
	game.round_number = 4
	game.rounds_completed = 4
	game.duel.history.clear()
	for attempt in range(8): game.duel.history.append({"round": attempt / 2 + 1})
	game.duel.attempts.assign([{"safe": true}, {"safe": true}])
	game.state = "settle"
	game.duel.finish_tournament()
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://duel-ad-flow-%d.dat" % Time.get_ticks_usec()
	game.legacy_save_path = game.save_path + ".cfg"
	root.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	game.sound_enabled = false
	game.feedback.stop_all()
	game.ads.policy.setup({}, game.ads.now())
	game.ads_data = game.ads.policy.data
	var bridge := AdBridge.new()
	game.ads.bridge = bridge
	game.duel.toggle()
	for tournament in range(1, 4):
		complete_match(game)
		assert(game.ads.policy.session_count == tournament)
		assert(game.credits == tournament * 30)
		if tournament < 3:
			assert(game.state == "podium" and not paused and bridge.impressions == 0)
		else:
			assert(game.state == "settle" and paused and game.duel.awaiting_ad)
			assert(bridge.impressions == 1, "Ad must appear before the podium")
			game.ads._process(0.0)
			assert(game.ads.policy.session_ads == 1)
			game.duel.pay_reward()
			assert(game.ads.policy.session_count == 3 and game.credits == 90)
			bridge.active = false
			game.ads._process(0.0)
			assert(game.state == "podium" and not paused and not game.duel.awaiting_ad)
			assert(game.action.text == "PLAY AGAIN!")
	# Time accumulated in a duo tournament remains valid after switching to solo.
	assert(game.ads.policy.data.cooldown == 180.0)
	for flight_state in ["countdown", "race", "settle"]:
		game.state = flight_state
		for second in range(30): game.ads._process(1.0)
	assert(game.ads.policy.data.cooldown == 90.0)
	game._return_to_menu()
	assert(game.ads.policy.data.cooldown == 90.0)
	game.ads._process(1.0)
	assert(game.ads.policy.data.cooldown == 90.0, "Menu must not spend gameplay cooldown")
	assert(game._save_record() == OK)
	var saved := ConfigFile.new()
	assert(saved.load_encrypted_pass(game.save_path, game.SAVE_PASSWORD) == OK)
	var reloaded = load("res://ad_policy.gd").new()
	reloaded.setup(saved.get_value("ads", "data"), game.ads.now())
	assert(reloaded.data.cooldown == 90.0, "Shared gameplay time must survive reload")
	game.duel.toggle()
	assert(not game.duel.enabled and game.ads.policy.session_count == 3)
	game._action()
	assert(game.ads.policy.data.cooldown == 90.0)
	for second in range(90): game.ads._process(1.0)
	assert(game.ads.policy.data.cooldown == 0.0)
	game._return_to_menu()
	game.duel.toggle()
	assert(game.duel.enabled)
	print("PASS shared gameplay time: 90 seconds duo + 90 seconds solo, no reset on mode switch, encrypted persistence")
	# A due but unloaded ad never blocks podium; no impression is counted.
	game.ads.policy.tick(180.0)
	game.ads.policy.data.duel_ad_due = true
	bridge.ready = false
	complete_match(game)
	assert(game.state == "podium" and not paused)
	assert(bridge.impressions == 1 and game.ads.policy.data.duel_ad_due)
	assert(game.ads.policy.session_count == 4 and game.credits == 120)
	# Failed reward save must roll back both the credit and tournament counters.
	var good_path: String = game.save_path
	complete_match(game, true)
	assert(game.duel.reward_error and game.ads.policy.session_count == 4 and game.credits == 120)
	game.save_path = good_path
	game._action()
	assert(game.tournament_paid and game.ads.policy.session_count == 5 and game.credits == 150)
	game.duel.pay_reward()
	assert(game.ads.policy.session_count == 5 and game.credits == 150)
	bridge.ready = true
	bridge.count_impression = false
	complete_match(game)
	assert(paused and game.duel.awaiting_ad and game.state == "settle")
	game.ads._process(0.0)
	bridge.active = false
	game.ads._process(0.0)
	assert(game.state == "podium" and not paused)
	assert(game.ads.policy.data.duel_ad_due and bridge.impressions == 1)
	assert(game.ads.policy.session_count == 6 and game.credits == 180)
	# Four solo completions after the first ad, followed by one duo: shared
	# five-tournament threshold must show an ad even though duo streak is one.
	game.ads.policy.setup({"intro_done": true}, game.ads.now())
	game.ads_data = game.ads.policy.data
	game.ads.policy.session_ads = 1
	game.ads.policy.session_count = 0
	game.ads.policy.since_ad = 0
	for tournament in range(4): game.ads.completed()
	assert(not game.ads.policy.eligible(game.ads.now()))
	bridge.count_impression = true
	complete_match(game)
	assert(paused and game.duel.awaiting_ad and game.state == "settle")
	assert(game.ads.policy.session_count == 5 and game.ads.policy.data.duel_streak == 1)
	game.ads._process(0.0)
	bridge.active = false
	game.ads._process(0.0)
	assert(game.state == "podium" and not paused)
	print("PASS solo-to-duo threshold: four solo tournaments + one duo shows ad before podium")
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.free()
	print("PASS duo ad flow: one tournament count, third-match ad before podium, correct close callback, no duplicate reward, unavailable ad, save rollback and retry")
	quit()
