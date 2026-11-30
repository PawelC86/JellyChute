extends Node
var ads: Node
var game: Node
var policy = preload("res://reward_policy.gd").new()
var button: Button
var digits: Array[Label] = []
var dialog: Control
var shade: ColorRect
var panel: PanelContainer
var frame: Control
var wave_clock := -10.0
var visible_seconds := 0.0
var wave_started_at := -10.0
var next_wave_at := 4.0
var celebrate_reward := false
var animation_rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ads = get_parent()
	game = ads.game
	animation_rng.randomize()
	if not game.ads_data.has("rewarded"): game.ads_data["rewarded"] = {}
	policy.setup(game.ads_data.rewarded)
	_make_button()

func total() -> int:
	return int(game.review_data.get("completed_tournaments", 0))

func available() -> bool:
	if ads.bridge == null or ads.presenting or not ads.foreground: return false
	if not policy.eligible(ads.now(), total()): return false
	if not ads.bridge.isRewardedReady(): return false
	if ads.bridge.getPendingRewardId() != "": return false
	if game.reviews != null and game.reviews.busy(): return false
	if game.updates != null:
		if is_instance_valid(game.updates.dialog) or game.updates.installing: return false
		if game.updates.bridge != null and game.updates.bridge.isFlowActive(): return false
	return true

func _centered_offer_position() -> Vector2:
	var arrow: Button = game.character_buttons[0]
	var options_button: Button = game.menu_side_buttons[0]
	var gap_top := arrow.position.y + arrow.size.y
	var gap_bottom := options_button.position.y
	return Vector2(30, (gap_top + gap_bottom - 138.0) * 0.5)

func _make_button() -> void:
	button = Button.new()
	button.name = "RewardedAdOffer"
	button.flat = true
	button.position = _centered_offer_position()
	button.size = Vector2(92, 138)
	button.pivot_offset = button.size * 0.5
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var rig := preload("res://reward_parachute.gd").new()
	rig.canopy = game.toon_art.canopies[1]
	rig.size = button.size
	rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(rig)
	var art := TextureRect.new()
	art.texture = load("res://assets/toon/rewards/reward-tv.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.position = Vector2(10, 50)
	art.size = Vector2(72, 88)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	for i in range(4):
		var digit := Label.new()
		digit.text = "+500"[i]
		digit.position = Vector2(23 + i * 12, 113)
		digit.size = Vector2(12, 20)
		digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		digit.add_theme_font_override("font", game.toon_art.bold)
		digit.add_theme_font_size_override("font_size", 14)
		digit.add_theme_color_override("font_color", Color("401333"))
		digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		digit.pivot_offset = digit.size * 0.5
		button.add_child(digit)
		digits.append(digit)
	button.pressed.connect(open_dialog)
	game.ui.add_child(button)
	button.hide()

func _process(delta: float) -> void:
	if is_instance_valid(dialog): game.responsive.update()
	if ads.bridge != null: _collect_reward()
	if celebrate_reward and not ads.presenting and ads.foreground and not get_tree().paused:
		celebrate_reward = false
		game._feedback("reward")
	var show_offer: bool = game.state == "menu" and not get_tree().paused and not is_instance_valid(dialog) and available()
	button.visible = show_offer
	if not show_offer: return
	# Count only visible menu time; returning from another screen does not
	# restart the first-wave delay and repeatedly draw attention to the offer.
	var step := minf(delta, 0.1)
	visible_seconds += step
	button.position = _centered_offer_position() + Vector2(0, sin(visible_seconds * TAU / 3.8) * 1.8)
	button.rotation = deg_to_rad(1.2) * sin(visible_seconds * TAU / 5.5)
	if visible_seconds >= next_wave_at:
		wave_started_at = visible_seconds
		next_wave_at = visible_seconds + animation_rng.randf_range(12.0, 16.0)
	wave_clock = visible_seconds - wave_started_at
	for i in range(digits.size()):
		var t := wave_clock - i * 0.1
		var pulse := sin(t / 0.4 * PI) if t >= 0.0 and t <= 0.4 else 0.0
		digits[i].scale = Vector2.ONE * (1.0 + 0.2 * pulse)
		digits[i].position.y = 113 - 2.0 * pulse
	button.modulate = Color("ffe9a0") if button.is_hovered() else Color.WHITE

func _collect_reward() -> void:
	var id: String = ads.bridge.getPendingRewardId()
	if id.is_empty(): return
	if id == str(policy.data.get("last_reward_id", "")):
		ads.bridge.acknowledgeReward(id)
		return
	var old: Dictionary = policy.data.duplicate(true)
	var credits: int = game.credits
	policy.claimed(id, ads.now(), total())
	game.credits += policy.AMOUNT
	if game._save_record() == OK:
		celebrate_reward = true
		ads.bridge.acknowledgeReward(id)
	else:
		game.credits = credits
		policy.data.clear()
		policy.data.merge(old, true)

func open_dialog() -> void:
	if game.state != "menu" or is_instance_valid(dialog) or not available(): return
	game._feedback("ui_open")
	dialog = Control.new()
	dialog.name = "RewardAdConfirmation"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	game.ui.add_child(dialog)
	shade = ColorRect.new()
	shade.color = Color(0.08, 0.02, 0.08, 0.7)
	dialog.add_child(shade)
	panel = PanelContainer.new()
	panel.size = Vector2(430, 450)
	frame = preload("res://options_frame.gd").new()
	frame.position = panel.position
	frame.size = panel.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(frame)
	panel.resized.connect(layout_dialog)
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.border_color = Color.TRANSPARENT
	style.set_border_width_all(4)
	style.set_corner_radius_all(24)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	dialog.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title := Label.new()
	title.text = "WATCH & EARN 500 CREDITS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", game.toon_art.bold)
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("401333"))
	column.add_child(title)
	var mascot := TextureRect.new()
	mascot.name = "RewardBlingBling"
	mascot.texture = load("res://assets/toon/rewards/bling-reward-v2.png")
	mascot.custom_minimum_size = Vector2(0, 154)
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(mascot)
	var message := Label.new()
	message.text = "Watch the ad to the end to earn\n500 credits. You can skip this offer."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_color", Color("401333"))
	column.add_child(message)
	var watch := Button.new()
	watch.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	watch.text = "WATCH AD  +500"
	watch.custom_minimum_size.y = 58
	column.add_child(watch)
	var cancel := Button.new()
	cancel.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	cancel.text = "NOT NOW"
	cancel.custom_minimum_size.y = 48
	column.add_child(cancel)
	for control in [watch, cancel]:
		control.add_theme_font_override("font", game.toon_art.bold)
		control.add_theme_font_size_override("font_size", 19)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			control.add_theme_color_override(state, Color("401333"))
		var fill := Color("ffca39") if control == watch else Color("fff1d0")
		control.add_theme_stylebox_override("normal", game.toon_art._flight_button_style(fill))
		control.add_theme_stylebox_override("hover", game.toon_art._flight_button_style(Color("ffe49b")))
		control.add_theme_stylebox_override("pressed", game.toon_art._flight_button_style(Color("ffb86b")))
	watch.pressed.connect(accept)
	cancel.pressed.connect(decline)
	game.responsive.update()
	layout_dialog()
	layout_dialog.call_deferred()
	get_tree().paused = true
	watch.grab_focus()

func layout_dialog() -> void:
	if not is_instance_valid(dialog) or not is_instance_valid(panel): return
	var layer := game.ui.get_parent() as CanvasLayer
	var inverse := layer.transform.affine_inverse()
	var viewport_rect: Rect2 = inverse * game.get_viewport_rect()
	var safe: Rect2 = inverse * game.responsive.safe_rect
	dialog.position = viewport_rect.position
	dialog.size = viewport_rect.size
	shade.position = Vector2.ZERO
	shade.size = dialog.size
	var factor := minf(1.0, minf((safe.size.x - 32.0) / panel.size.x, (safe.size.y - 32.0) / panel.size.y))
	panel.scale = Vector2.ONE * maxf(factor, 0.1)
	panel.position = safe.get_center() - dialog.position - panel.size * panel.scale * 0.5
	frame.position = panel.position
	frame.size = panel.size
	frame.scale = panel.scale
func close_dialog() -> void:
	if is_instance_valid(dialog):
		dialog.queue_free()
		dialog = null
	get_tree().paused = not ads.foreground

func decline() -> void:
	game._feedback("ui_back")
	policy.dismiss(total())
	game._save_record()
	close_dialog()

func accept() -> void:
	if not is_instance_valid(dialog): return
	close_dialog()
	if game.state == "menu" and available(): ads.begin_rewarded()

func _input(event: InputEvent) -> void:
	if is_instance_valid(dialog) and event.is_action_pressed("ui_cancel"):
		decline()
		get_viewport().set_input_as_handled()
