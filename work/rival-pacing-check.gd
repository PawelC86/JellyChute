extends SceneTree

var game
var fixture
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func reset_profile() -> void:
	game.player_skill = 0.5
	game.long_term_skill = 0.5
	game.learned_rounds = 0
	game.failure_streak = 0
	game.struggle_streak = 0
	game.recent_performance.clear()
	game.tournament_form.clear()

func run_checks() -> void:
	fixture = preload("res://work/save_fixture.gd").new()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.save_path = "user://rival-pacing-check.dat"
	game.legacy_save_path = "user://rival-pacing-check.cfg"
	game.rng.seed = 123456
	game.dialogue_rng.seed = 654321
	reset_profile()
	game.owned_characters.assign(range(13))
	game.owned_chutes.assign(range(13))
	var seen_characters := {}
	var seen_chutes := {}
	for tournament in range(250):
		game.selected_character = tournament % 13
		game.selected_chute = (tournament + 5) % 13
		game.state = "menu"
		game._action()
		var skins = game.racer_skins.duplicate()
		var chutes = game.racer_chutes.duplicate()
		for slot in range(1, 4):
			check(game.owns_character(skins[slot]) and skins[slot] != game.selected_character, "Invalid rival jelly")
			check(game.owns_chute(chutes[slot]) and chutes[slot] != game.selected_chute, "Invalid rival chute")
			check(skins.count(skins[slot]) == 1 and chutes.count(chutes[slot]) == 1, "Duplicate rival appearance")
			seen_characters[skins[slot]] = true
			seen_chutes[chutes[slot]] = true
		game.round_number = 2
		game._start_round()
		check(skins == game.racer_skins and chutes == game.racer_chutes, "Appearance changed mid-tournament")
	check(seen_characters.size() == 13 and seen_chutes.size() == 13, "Unlocked collection not fully sampled")
	game.owned_characters.assign([0, 1, 2, 3, 7])
	game.owned_chutes.assign([0, 1, 2, 3, 12])
	game.selected_character = 7
	game.selected_chute = 12
	for trial in range(50):
		game._assign_characters()
		for slot in range(1, 4):
			check(game.racer_skins[slot] in [0, 1, 2, 3] and game.chute_skin(slot) in [0, 1, 2, 3], "Locked or player appearance sampled")
	print("PASS tournament appearances: full and partial collections, exclusions, uniqueness, stable roster")

	var clusters := 0
	for trial in range(500):
		game.round_number = trial % 3 + 1
		game._start_round()
		var targets: Array[float] = []
		for slot in range(1, 4):
			targets.append(game.racers[slot].target)
			check(game.racers[slot].target >= game.red_altitude + 1.2, "Unsafe rival plan")
		targets.sort()
		if targets[2] - targets[0] < game.TERMINAL * 0.25:
			clusters += 1
	check(clusters > 10 and clusters < 65, "Close packs should be rare: %d/500" % clusters)
	print("PASS close packs: %d/500 rounds" % clusters)

	# Predicted baseline must agree with real non-reactive physics, not just stay immutable.
	for fps in [30, 60, 120]:
		for height in [29.4, 42.0, 63.0]:
			game.start_altitude = height
			game._reset_racers()
			game._plan_rival_openings()
			game.state = "race"
			game.racers[0].done = true
			for slot in range(1, 4):
				game.racers[slot].missed_pull = false
			for tick in range(fps * 35):
				game.race_time += 1.0 / fps
				game._advance_racers(1.0 / fps)
				if game.finish_order.size() == 3:
					break
			for slot in range(1, 4):
				check(game.racers[slot].safe, "Original plan was unsafe")
				check(absf(game.racers[slot].time - game.racers[slot].planned_time) <= 1.0 / fps + 0.0001, "Predicted baseline differs from real physics")
	print("PASS original predicted times match real physics within one frame")

	# Player input must never rewrite the rivals' independent plans, even below
	# the old 35m cutoff. Compare complete rival trajectories against no input.
	var comparisons := 0
	for fps in [30, 60, 120]:
		for skill in [0.0, 0.5, 1.0]:
			for tier in range(3):
				game.difficulty_order.assign([tier, tier, tier])
				game.round_number = 1
				game.round_player_skill = skill
				game.round_rival_adjustment = 0.0
				game.rival_round_form = 0.0
				for opening in [54.0, 35.0, 34.0, 30.0, 27.0, 24.0, 21.0, 19.0]:
					var seed_value := 4100 + comparisons
					var baseline := independent_flight(fps, opening + 12.0, -1.0, seed_value)
					var actual := independent_flight(fps, opening + 12.0, opening, seed_value)
					check(actual == baseline, "Player opening changed rival trajectory: fps=%d skill=%s tier=%d height=%s" % [fps, skill, tier, opening])
					comparisons += 1
	print("PASS %d paired races: early/normal openings preserve rival thresholds, deployment times and landing times at 30/60/120 FPS, all skills and tiers" % comparisons)
	for strong in [true, false]:
		reset_profile()
		var checkpoints := []
		for trial in range(9):
			game.racers[0].safe = strong
			game.racers[0].deploy_speed = game.TERMINAL
			game.racers[0].deploy_altitude = game.red_altitude + 1.0
			game._learn_player_round(0 if strong else 3)
			if trial % 3 == 2:
				checkpoints.append(game.player_skill)
		check(checkpoints[0] > 0.8 if strong else checkpoints[0] < 0.15, "First tournament adaptation too slow")
		print("Calibration strong=%s after tournaments 1/2/3: %s" % [strong, checkpoints])

	var masks := {}
	for frame in range(1200):
		game.animation_time = frame / 60.0
		for character in range(13):
			var left: bool = game.toon_art.eyes_are_closed("confident", character, -1)
			var right: bool = game.toon_art.eyes_are_closed("confident", character, 1)
			masks[int(left) + 2 * int(right)] = true
	check(masks.size() == 4, "Eye animation lacks left/right/both/open variants")
	for path in [game.save_path, game.save_path + ".tmp", game.legacy_save_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	fixture.restore()
	game.queue_free()
	await process_frame
	print("Rival pacing failures: %d" % failures)
	quit(1 if failures else 0)

func independent_flight(fps: int, height: float, opening: float, seed_value: int) -> Array:
	game.rng.seed = seed_value
	game.start_altitude = height
	game._reset_racers()
	game._plan_rival_openings()
	game.round_learned = true
	game.state = "race"
	var result := []
	var plans := []
	for slot in range(1, 4):
		game.racers[slot].missed_pull = false
		plans.append(float(game.racers[slot].target))
	var player_opened_at := -1.0
	for tick in range(fps * 40):
		if opening >= 0.0 and not game.racers[0].open and not game.racers[0].done and game.racers[0].alt <= opening:
			game._deploy(0)
			player_opened_at = game.race_time
			for slot in range(1, 4):
				check(game.racers[slot].target == plans[slot - 1], "Deployment rewrote rival plan")
		game.race_time += 1.0 / fps
		game._advance_racers(1.0 / fps)
		var all_done := true
		for slot in range(1, 4):
			all_done = all_done and bool(game.racers[slot].done)
		if all_done: break
	for slot in range(1, 4):
		var r: Dictionary = game.racers[slot]
		check(r.done and r.safe, "Independent rival did not land safely")
		check(r.deploy_altitude <= plans[slot - 1], "Rival opened above its own planned threshold")
		result.append([r.target, r.deploy_altitude, r.time, r.safe])
	check(opening < 0.0 or player_opened_at >= 0.0, "Test did not reach player deployment")
	return result
