extends RefCounted
## Pass-and-play tournament. Slot zero is always the human holding the phone.
const REWARD := 30
var game_ref: WeakRef
var g: Node2D:
	get: return game_ref.get_ref() as Node2D
var enabled := false
var mode_button: TextureButton
var mode_textures: Array[Texture2D] = []
var setup_player := 0
var characters: Array[int] = [1, 0]
var chutes: Array[int] = [1, 0]
var heights: Array[float] = []
var scores: Array[int] = [0, 0]
var safe_times: Array[float] = [0.0, 0.0]
var history: Array[Dictionary] = []
var attempts: Array[Dictionary] = [{}, {}]
var jump_index := 0
var current_player := 0
var deploy_time := -1.0
var accumulator := 0.0
var reward_error := false
var awaiting_ad := false

func _init(game: Node2D) -> void:
	game_ref = weakref(game)

func configure_ui() -> void:
	var sheet := load("res://assets/ui/mode-switch/phone-mode-buttons.png") as Texture2D
	# Tight atlas regions retain ink antialiasing and exclude generation padding.
	for region in [Rect2(150, 5, 1217, 499), Rect2(146, 524, 1225, 500)]:
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = region
		texture.filter_clip = true
		mode_textures.append(texture)
	mode_button = TextureButton.new()
	mode_button.name = "GameModeButton"
	mode_button.ignore_texture_size = true
	mode_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	mode_button.size = Vector2(170, 64)
	mode_button.pivot_offset = mode_button.size * 0.5
	mode_button.focus_mode = Control.FOCUS_NONE
	mode_button.mouse_entered.connect(func(): mode_button.self_modulate = Color(1.06, 1.06, 1.06))
	mode_button.mouse_exited.connect(func():
		mode_button.self_modulate = Color.WHITE
		mode_button.scale = Vector2.ONE)
	mode_button.button_down.connect(func(): mode_button.scale = Vector2.ONE * 0.95)
	mode_button.button_up.connect(func(): mode_button.scale = Vector2.ONE)
	mode_button.pressed.connect(toggle)
	g.ui.add_child(mode_button)

func sync_button() -> void:
	if not is_instance_valid(mode_button): return
	mode_button.visible = g.state == "menu"
	mode_button.texture_normal = mode_textures[1 if enabled else 0]
	mode_button.tooltip_text = "2 PLAYERS — switch to 1 PLAYER" if enabled else "1 PLAYER — switch to 2 PLAYERS"
	var extra: float = g.responsive.extra_height if g.responsive != null else 0.0
	mode_button.position = Vector2(350, 16 - extra * 0.5)

func toggle() -> void:
	if g.state != "menu": return
	enabled = not enabled
	reset_setup()
	g._feedback("ui_click")
	g._menu()
	g.queue_redraw()

func reset_setup() -> void:
	awaiting_ad = false
	history.clear()
	attempts = [{}, {}]
	setup_player = 0
	jump_index = 0
	characters[0] = g.selected_character
	chutes[0] = g.selected_chute
	g._assign_characters()

func menu_action() -> String:
	return "CONFIRM PLAYER 1" if setup_player == 0 else "START TOURNAMENT!"

func slots() -> Array[int]:
	if jump_index == 0: return [0]
	return [0, 1]

func handle_action() -> bool:
	match g.state:
		"menu":
			if not g.owns_character(g.selected_character) or not g.owns_chute(g.selected_chute):
				g._open_shop()
				return true
			characters[setup_player] = g.selected_character
			chutes[setup_player] = g.selected_chute
			if setup_player == 0:
				setup_player = 1
				if not g.owns_character(characters[1]): characters[1] = g.selected_character
				if not g.owns_chute(chutes[1]): chutes[1] = g.selected_chute
				g.selected_character = characters[1]
				g.selected_chute = chutes[1]
				g._assign_characters()
				g._menu()
			else:
				start()
			return true
		"duel_ready":
			g.state = "countdown"
			g.timer = 3.0
			g.countdown_number = 3
			g.jump_flash = 0.0
			g._feedback("countdown_3")
			g.toon_art.sync_ui()
			return true
		"podium":
			if reward_error:
				finish_tournament()
			else:
				start()
			return true
	return false

func start() -> void:
	scores.assign([0, 0])
	safe_times.assign([0.0, 0.0])
	history.clear()
	attempts = [{}, {}]
	g.round_number = 1
	g.rounds_completed = 0
	g.tournament_paid = false
	g.tournament_reward = 0
	g.totals.assign([0, 0, 0, 0])
	reward_error = false
	jump_index = 0
	# Two distinct lengths, shared by both players; the second starts in round three.
	heights.assign([g.rng.randf_range(31.0, 38.0), g.rng.randf_range(49.0, 60.0)])
	prepare_jump()

func prepare_jump() -> void:
	var first: int = (g.round_number - 1) % 2
	current_player = first if jump_index == 0 else 1 - first
	g.selected_character = characters[current_player]
	g.selected_chute = chutes[current_player]
	g._assign_characters()
	g.racer_skins[0] = characters[current_player]
	g.racer_skins[1] = characters[1 - current_player]
	g.racer_chutes[0] = chutes[current_player]
	g.racer_chutes[1] = chutes[1 - current_player]
	for slot in range(2):
		var player := current_player if slot == 0 else 1 - current_player
		g.NAMES[slot] = "PLAYER %d" % (player + 1)
		g.COLORS[slot] = g.CHARACTER_COLORS[characters[player]]
	g.start_altitude = heights[0 if g.round_number <= 2 else 1]
	g._reset_racers()
	for r in g.racers:
		r.flight_elapsed = 0.0
	deploy_time = -1.0
	accumulator = 0.0
	g.timer = 0.0
	g.state = "duel_ready"
	g._roll_platform_sign()
	g.toon_art.sync_ui()
	g.queue_redraw()

func advance(delta: float) -> void:
	accumulator += delta
	while accumulator + 0.0000001 >= g.PHYSICS_STEP:
		accumulator -= g.PHYSICS_STEP
		for slot in slots():
			var r: Dictionary = g.racers[slot]
			if r.done: continue
			if slot == 1:
				var recorded: float = attempts[1 - current_player].deploy_time
				if recorded >= 0.0 and float(r.flight_elapsed) + 0.0000001 >= recorded and not r.open:
					g._deploy(slot)
			var step: float = g.PHYSICS_STEP
			if r.open:
				r.deploy = minf(1.0, r.deploy + step / 0.65)
				r.speed = move_toward(r.speed, 8.0 if r.alt > 35.0 else 2.0, 8.0 * r.deploy * step)
			else:
				r.speed = minf(g.TERMINAL, r.speed + g.GRAVITY * step)
			r.alt = maxf(0.0, r.alt - r.speed * step)
			r.flight_elapsed += step
			if r.alt <= 0.0:
				g._land(slot)
				r.time = r.flight_elapsed
	# The HUD follows the actual active flights, including the final physics tick.
	# Finished racers keep their elapsed time while landing results remain visible.
	g.race_time = 0.0
	for slot in slots():
		g.race_time = maxf(g.race_time, float(g.racers[slot].flight_elapsed))

func finish_jump() -> void:
	if g.round_scored: return
	g.round_scored = true
	var r: Dictionary = g.racers[0]
	attempts[current_player] = {"player": current_player, "round": g.round_number,
		"height": g.start_altitude, "deploy_time": deploy_time, "time": float(r.time), "safe": bool(r.safe)}
	history.append(attempts[current_player].duplicate(true))
	if jump_index == 1:
		var winner := compare_attempts(attempts[0], attempts[1])
		for player in range(2):
			if attempts[player].safe:
				scores[player] += 10 if winner == -1 or winner == player else 7
				safe_times[player] += float(attempts[player].time)
		g.rounds_completed += 1
	if jump_index == 0:
		jump_index = 1
		prepare_jump()
	elif g.round_number < 4:
		g.round_number += 1
		jump_index = 0
		attempts = [{}, {}]
		prepare_jump()
	else:
		finish_tournament()

func compare_attempts(a: Dictionary, b: Dictionary) -> int:
	if a.safe != b.safe: return 0 if a.safe else 1
	if not a.safe: return -1
	var ta := roundi(float(a.time) * 100.0)
	var tb := roundi(float(b.time) * 100.0)
	return -1 if ta == tb else (0 if ta < tb else 1)

func tied() -> bool:
	return scores[0] == scores[1] and roundi(safe_times[0] * 100) == roundi(safe_times[1] * 100)

func podium_order() -> Array[int]:
	if scores[0] != scores[1]:
		if scores[0] > scores[1]: return [0, 1]
		return [1, 0]
	if safe_times[0] <= safe_times[1]: return [0, 1]
	return [1, 0]

func pay_reward() -> void:
	if g.tournament_paid or history.size() != 8 or g.rounds_completed != 4: return
	var previous_career: int = g.career_points
	var previous_ads: Dictionary = g.ads_data.duplicate(true)
	var previous_session: int = g.ads.policy.session_count if g.ads != null else 0
	var previous_since: int = g.ads.policy.since_ad if g.ads != null else 0
	if g.ads != null: g.ads.completed(true)
	g.credits += REWARD
	g.career_points += REWARD
	if g._save_record() == OK:
		g.tournament_paid = true
		g.tournament_reward = REWARD
		reward_error = false
	else:
		g.credits -= REWARD
		g.career_points = previous_career
		g.ads_data = previous_ads
		if g.ads != null:
			g.ads.policy.data = g.ads_data
			g.ads.policy.session_count = previous_session
			g.ads.policy.since_ad = previous_since
			if g.ads.offer != null: g.ads.offer.policy.setup(g.ads_data.get("rewarded", {}))
		reward_error = true
	g.podium_credit_reward = g.tournament_reward
	g.podium_credit_start = g.credits - g.tournament_reward
	g.podium_reward_time = 0.0

func finish_tournament() -> void:
	pay_reward()
	if g.tournament_paid and g.ads != null:
		awaiting_ad = true
		if g.ads.try_show(): return
		awaiting_ad = false
	show_podium()

func show_podium() -> void:
	g.state = "podium"
	for player in range(2):
		g.racer_skins[player] = characters[player]
		g.racer_chutes[player] = chutes[player]
		g.NAMES[player] = "PLAYER %d" % (player + 1)
		g.racers[player].safe = attempts[player].safe
		g.racers[player].done = true
		g.racers[player].finish_age = 2.0
	g._feedback("podium")
	g.toon_art.sync_ui()
	g.queue_redraw()

func sync_ui(art: RefCounted) -> void:
	for label in [g.heading, g.detail, g.badge, g.stats]: label.visible = false
	g.action.disabled = false
	g.action.position = Vector2(130, 866)
	g.action.size = Vector2(382, 70)
	g.action.add_theme_font_size_override("font_size", 22)
	art.set_action_style(art.CORAL)
	g.action.text = "RETRY REWARD SAVE" if reward_error else "PLAY AGAIN!"

func render(art: RefCounted) -> void:
	g.draw_texture_rect(art.sky, g.responsive.background_rect(), false)
	art.responsive_landscape(Rect2(0, 255, 540, 780))
	render_podium(art)

func render_podium(art: RefCounted) -> void:
	var order := podium_order()
	art.ink_box(Rect2(30, 28, 480, 110), art.CORAL, 25)
	art.text_at(Vector2(270, 60), "TWO-PLAYER TOURNAMENT", 18, art.INK)
	art.text_at(Vector2(270, 101), "IT'S A DRAW!" if tied() else "PLAYER %d WINS!" % (order[0] + 1), 30, art.INK)
	for rank in range(2):
		var player := order[rank]
		var x := 180.0 + rank * 180.0
		var top := 470.0 + rank * 42.0
		if tied(): top = 470.0
		art.ink_box(Rect2(x - 70, top, 140, 600 - top), art.PLACE_COLORS[0 if tied() else rank], 14)
		art.text_at(Vector2(x, top + 32), "1" if tied() else str(rank + 1), 29, art.INK)
		art.jelly(Vector2(x, top), player, false, false, 1.35)
		art.text_at(Vector2(x, 630), "PLAYER %d" % (player + 1), 23, art.INK)
		art.text_at(Vector2(x, 662), "%d PTS" % scores[player], 25, art.INK)
	art.ink_box(Rect2(50, 700, 440, 113), art.CREAM, 22)
	art.text_at(Vector2(270, 739), "+30 CREDITS • TOURNAMENT COMPLETE" if not reward_error else "SAVE FAILED • TAP RETRY BELOW", 17, art.INK)
	art.text_at(Vector2(270, 775), "WALLET: %d" % g.podium_displayed_credits(), 27, art.INK)

