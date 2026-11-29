extends Node
var game: Node
var dialog: Control
var page := ""
var sound_toggle: Button
var vibration_toggle: Button
var status: Label
var policy_text: RichTextLabel
var panel: Panel
var policy_scroll: ScrollContainer
var touch_index := -1
var touch_start := Vector2.ZERO
var touch_last := Vector2.ZERO
var touch_dragging := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()

func busy() -> bool:
	return is_instance_valid(dialog)

func open() -> void:
	if busy() or game.state != "menu" or get_tree().paused: return
	if game.ads != null and game.ads.busy(): return
	if game.updates != null and (is_instance_valid(game.updates.dialog) or game.updates.installing): return
	_show_options()

func _base(size: Vector2) -> void:
	if busy(): dialog.queue_free()
	dialog = Control.new()
	dialog.name = "OptionsDialog"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.ui.add_child(dialog)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.02, 0.08, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.add_child(shade)
	panel = Panel.new()
	panel.position = (Vector2(540, 960) - size) * 0.5
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fff1d0")
	style.border_color = Color("401333")
	style.set_border_width_all(4)
	style.set_corner_radius_all(25)
	panel.add_theme_stylebox_override("panel", style)
	dialog.add_child(panel)
	get_tree().paused = true

func _label(text: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", game.toon_art.bold)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("401333"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return label

func _button(text: String, rect: Rect2, callback: Callable, gold: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_override("font", game.toon_art.bold)
	button.add_theme_font_size_override("font_size", 21)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color("401333"))
	button.add_theme_stylebox_override("normal", game.toon_art._flight_button_style(Color("ffca39") if gold else Color("fff1d0")))
	button.add_theme_stylebox_override("hover", game.toon_art._flight_button_style(Color("ffe49b")))
	button.add_theme_stylebox_override("pressed", game.toon_art._flight_button_style(Color("ffb86b")))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(callback)
	panel.add_child(button)
	return button

func _painted_texture(asset: String) -> Texture2D:
	var path := asset if asset.begins_with("res://") else "res://assets/toon/options/%s.png" % asset
	return preload("res://painted_assets.gd").texture(path)

func _art(asset: String, rect: Rect2) -> void:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = _painted_texture(asset)
	image.position = rect.position
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(image)
	image.size = rect.size
	image.set_deferred("size", rect.size)

func _paint_button(control: Button, asset: String, tint: Color = Color.WHITE) -> void:
	var style := StyleBoxTexture.new()
	style.texture = _painted_texture(asset)
	style.modulate_color = tint
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 6
	control.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxTexture
	hover.modulate_color = tint.lightened(0.12)
	control.add_theme_stylebox_override("hover", hover)
	var pressed := style.duplicate() as StyleBoxTexture
	pressed.modulate_color = tint.darkened(0.08)
	control.add_theme_stylebox_override("pressed", pressed)
	control.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _show_options() -> void:
	game._feedback("ui_open")
	page = "options"
	_base(Vector2(430, 600))
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var frame := preload("res://options_frame.gd").new()
	frame.size = panel.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)
	_art("header", Rect2(110, 91, 210, 108))
	_art("res://assets/toon/headings/options.png", Rect2(95, 24, 240, 58))
	var close_button := _button("X", Rect2(359, 22, 46, 45), close)
	_paint_button(close_button, "toggle")
	_art("sound", Rect2(29, 226, 62, 62))
	_label("SOUND", Rect2(106, 229, 165, 56), 23)
	sound_toggle = _button("", Rect2(278, 226, 126, 61), toggle_sound)
	_art("vibration", Rect2(29, 326, 62, 62))
	_label("VIBRATION", Rect2(106, 329, 165, 56), 21)
	vibration_toggle = _button("", Rect2(278, 326, 126, 61), toggle_vibration)
	status = _label("", Rect2(28, 397, 374, 32), 13)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var privacy := _button("PRIVACY POLICY", Rect2(24, 438, 382, 65), show_privacy)
	privacy.name = "PrivacyButton"
	privacy.add_theme_font_size_override("font_size", 21)
	privacy.add_theme_constant_override("outline_size", 0)
	_paint_button(privacy, "privacy-small-lock")
	# Keep the runtime title clear of the painted padlock at the left end.
	for key in ["normal", "hover", "pressed"]:
		privacy.get_theme_stylebox(key).content_margin_left = 44
		privacy.get_theme_stylebox(key).content_margin_right = 24
	var bottom_close := _button("CLOSE", Rect2(24, 521, 382, 54), close)
	bottom_close.name = "BottomClose"
	_paint_button(bottom_close, "toggle")
	_refresh()
	sound_toggle.grab_focus()

func _refresh() -> void:
	for item in [[sound_toggle, game.sound_enabled], [vibration_toggle, game.vibration_enabled]]:
		var control: Button = item[0]
		control.text = "ON" if item[1] else "OFF"
		_paint_button(control, "toggle" if item[1] else "toggle-off")

func toggle_sound() -> void:
	var old: bool = game.sound_enabled
	game.sound_enabled = not old
	if game._save_record() != OK:
		game.sound_enabled = old
		status.text = "Couldn't save. Please try again."
	else:
		status.text = ""
		if game.sound_enabled: game._feedback("ui_toggle")
		else: game.feedback.stop_all()
		if game.ads != null and game.ads.bridge != null and game.ads.bridge.has_method("setSoundEnabled"):
			game.ads.bridge.setSoundEnabled(game.sound_enabled)
	_refresh()

func toggle_vibration() -> void:
	var old: bool = game.vibration_enabled
	game.vibration_enabled = not old
	if game._save_record() != OK:
		game.vibration_enabled = old
		status.text = "Couldn't save. Please try again."
	else:
		status.text = ""
		game._feedback("ui_toggle")
		if game.vibration_enabled: game._vibrate(45, 0.4)
	_refresh()

func show_privacy() -> void:
	game._feedback("ui_click")
	page = "privacy"
	_base(Vector2(480, 820))
	_label("PRIVACY POLICY", Rect2(26, 18, 428, 52), 28)
	var scroll := ScrollContainer.new()
	policy_scroll = scroll
	touch_index = -1
	touch_dragging = false
	scroll.name = "PrivacyScroll"
	scroll.position = Vector2(26, 84)
	scroll.size = Vector2(428, 638)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	policy_text = RichTextLabel.new()
	policy_text.name = "PrivacyText"
	policy_text.bbcode_enabled = true
	policy_text.fit_content = true
	policy_text.scroll_active = false
	policy_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy_text.selection_enabled = true
	policy_text.add_theme_font_size_override("normal_font_size", 16)
	policy_text.add_theme_color_override("default_color", Color("401333"))
	policy_text.text = FileAccess.get_file_as_string("res://assets/legal/privacy-policy.txt")
	policy_text.meta_clicked.connect(func(meta):
		var url := str(meta)
		if url.begins_with("https://") or url.begins_with("mailto:"): OS.shell_open(url))
	scroll.add_child(policy_text)
	_button("BACK", Rect2(26, 746, 428, 52), _show_options).grab_focus()

func close() -> void:
	game._feedback("ui_back")
	if busy(): dialog.queue_free()
	dialog = null
	page = ""
	get_tree().paused = game.ads != null and not game.ads.foreground

func _input(event: InputEvent) -> void:
	if busy() and page == "privacy" and is_instance_valid(policy_scroll):
		if event is InputEventScreenTouch:
			var local: Vector2 = policy_scroll.get_global_transform_with_canvas().affine_inverse() * event.position
			if event.pressed and touch_index < 0 and Rect2(Vector2.ZERO, policy_scroll.size).has_point(local):
				policy_text.selection_enabled = false
				touch_index = event.index
				touch_start = local
				touch_last = local
				touch_dragging = false
			elif not event.pressed and event.index == touch_index:
				touch_index = -1
				if touch_dragging: get_viewport().set_input_as_handled()
				touch_dragging = false
		elif event is InputEventScreenDrag and event.index == touch_index:
			var local: Vector2 = policy_scroll.get_global_transform_with_canvas().affine_inverse() * event.position
			if not touch_dragging and absf(local.y - touch_start.y) >= 8.0:
				touch_dragging = true
			if touch_dragging:
				policy_scroll.scroll_vertical -= int(round(local.y - touch_last.y))
				get_viewport().set_input_as_handled()
			touch_last = local
	if busy() and event.is_action_pressed("ui_cancel"):
		if page == "privacy": _show_options()
		else: close()
		get_viewport().set_input_as_handled()
