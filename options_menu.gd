extends Node
var game: Node
var dialog: Control
var page := ""
var sound_toggle: Button
var music_toggle: Button
var effects_slider: HSlider
var music_slider: HSlider
var effects_percent: Label
var music_percent: Label
var volume_timer: Timer
var saved_volumes := {}
var effects_preview_pending := false
var vibration_toggle: Button
var status: Label
var policy_text: RichTextLabel
var shade: ColorRect
var panel: Panel
var policy_scroll: ScrollContainer
var ad_privacy_button: Button
var touch_index := -1
var touch_start := Vector2.ZERO
var touch_last := Vector2.ZERO
var touch_dragging := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	volume_timer = Timer.new()
	volume_timer.one_shot = true
	volume_timer.wait_time = 0.3
	volume_timer.timeout.connect(_save_volumes)
	add_child(volume_timer)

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
	game.ui.add_child(dialog)
	shade = ColorRect.new()
	shade.name = "ModalShade"
	shade.color = Color(0.08, 0.02, 0.08, 0.7)
	dialog.add_child(shade)
	panel = Panel.new()
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fff1d0")
	style.border_color = Color("401333")
	style.set_border_width_all(4)
	style.set_corner_radius_all(25)
	panel.add_theme_stylebox_override("panel", style)
	dialog.add_child(panel)
	layout_dialog()
	get_tree().paused = true

func _process(_delta: float) -> void:
	if busy():
		game.responsive.update()
		if page == "privacy": _layout_ad_privacy()

func layout_dialog() -> void:
	if not busy() or not is_instance_valid(panel): return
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
	_base(Vector2(430, 730))
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var frame := preload("res://options_frame.gd").new()
	frame.size = panel.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)
	_art("res://assets/toon/headings/options.png", Rect2(95, 24, 240, 58))
	var close_button := _button("X", Rect2(359, 22, 46, 45), close)
	_paint_button(close_button, "toggle")
	_art("header", Rect2(130, 83, 170, 85))
	_label("MUSIC", Rect2(34, 178, 210, 52), 23)
	music_toggle = _speaker_button(Rect2(28, 234, 60, 56), toggle_music)
	music_percent = _label("", Rect2(329, 238, 75, 42), 18)
	music_slider = _volume_slider("music", Rect2(108, 238, 204, 48), game.music_volume)
	_label("SOUND EFFECTS", Rect2(34, 306, 240, 52), 21)
	sound_toggle = _speaker_button(Rect2(28, 362, 60, 56), toggle_sound)
	effects_percent = _label("", Rect2(329, 366, 75, 42), 18)
	effects_slider = _volume_slider("effects", Rect2(108, 366, 204, 48), game.effects_volume)
	_art("vibration", Rect2(29, 445, 52, 52))
	_label("VIBRATION", Rect2(92, 445, 180, 52), 21)
	vibration_toggle = _button("", Rect2(278, 443, 126, 56), toggle_vibration)
	status = _label("", Rect2(28, 512, 374, 32), 13)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var privacy := _button("PRIVACY POLICY", Rect2(24, 555, 382, 65), show_privacy)
	privacy.name = "PrivacyButton"
	_paint_button(privacy, "privacy-small-lock")
	for key in ["normal", "hover", "pressed"]:
		privacy.get_theme_stylebox(key).content_margin_left = 44
		privacy.get_theme_stylebox(key).content_margin_right = 24
	var bottom_close := _button("CLOSE", Rect2(24, 643, 382, 54), close)
	bottom_close.name = "BottomClose"
	_paint_button(bottom_close, "toggle")
	_refresh()
	music_toggle.grab_focus()

func _speaker_button(rect: Rect2, callback: Callable) -> Button:
	var control := _button("", rect, callback)
	control.toggle_mode = true
	var icon := preload("res://speaker_icon.gd").new()
	icon.name = "SpeakerIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control

func _volume_slider(kind: String, rect: Rect2, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.name = "MusicVolume" if kind == "music" else "EffectsVolume"
	slider.position = rect.position
	slider.size = rect.size
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = round(value * 100)
	for key in ["slider", "grabber_area", "grabber_area_highlight"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ffca39") if key != "slider" else Color("d6bfa0")
		style.set_corner_radius_all(5)
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		slider.add_theme_stylebox_override(key, style)
	var image := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in range(30):
		for x in range(30):
			var distance := Vector2(x - 14.5, y - 14.5).length()
			image.set_pixel(x, y, Color("401333") if distance <= 14 and distance > 10 else (Color("ffca39") if distance <= 10 else Color.TRANSPARENT))
	var knob := ImageTexture.create_from_image(image)
	for key in ["grabber", "grabber_highlight", "grabber_disabled"]: slider.add_theme_icon_override(key, knob)
	panel.add_child(slider)
	saved_volumes[kind] = value
	slider.value_changed.connect(func(percent: float):
		if kind == "music": game.music_volume = percent / 100.0
		else:
			game.effects_volume = percent / 100.0
			effects_preview_pending = true
		game.feedback.update_effects_volume()
		_refresh()
		volume_timer.start())
	return slider

func _save_volumes(preview: bool = true) -> void:
	var preview_effects := effects_preview_pending and preview
	effects_preview_pending = false
	if saved_volumes.is_empty(): return
	if game._save_record() != OK:
		game.music_volume = saved_volumes.get("music", game.music_volume)
		game.effects_volume = saved_volumes.get("effects", game.effects_volume)
		if is_instance_valid(status): status.text = "Couldn't save. Please try again."
	else:
		saved_volumes = {"music": game.music_volume, "effects": game.effects_volume}
		if is_instance_valid(status): status.text = ""
		if preview_effects and page == "options" and busy() and game.feedback.foreground:
			game.feedback.play_event("volume_preview", false, 6.0)
	if page == "options" and busy(): _refresh()

func toggle_music() -> void:
	var old: bool = game.music_enabled
	game.music_enabled = not old
	if game._save_record() != OK:
		game.music_enabled = old
		status.text = "Couldn't save. Please try again."
	else:
		status.text = ""
		game._feedback("ui_toggle")
	_refresh()

func _refresh() -> void:
	for item in [[sound_toggle, game.sound_enabled, "sound effects"], [music_toggle, game.music_enabled, "music"]]:
		var control: Button = item[0]
		control.set_pressed_no_signal(item[1])
		control.tooltip_text = ("Mute " if item[1] else "Unmute ") + item[2]
		_paint_button(control, "toggle" if item[1] else "toggle-off")
		var icon = control.get_node("SpeakerIcon")
		icon.muted = not item[1]
		icon.queue_redraw()
	vibration_toggle.text = "ON" if game.vibration_enabled else "OFF"
	_paint_button(vibration_toggle, "toggle" if game.vibration_enabled else "toggle-off")

	music_percent.text = "%d%%" % roundi(game.music_volume * 100)
	effects_percent.text = "%d%%" % roundi(game.effects_volume * 100)
	music_slider.set_value_no_signal(round(game.music_volume * 100))
	effects_slider.set_value_no_signal(round(game.effects_volume * 100))

func toggle_sound() -> void:
	var old: bool = game.sound_enabled
	game.sound_enabled = not old
	if game._save_record() != OK:
		game.sound_enabled = old
		status.text = "Couldn't save. Please try again."
	else:
		status.text = ""
		if game.sound_enabled: game._feedback("ui_toggle")
		else: game.feedback.stop_effects()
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
		if game.vibration_enabled: game.feedback.preview_vibration()
	_refresh()

func show_privacy() -> void:
	_flush_volumes()
	game._feedback("ui_click")
	page = "privacy"
	_base(Vector2(480, 820))
	_label("PRIVACY POLICY", Rect2(26, 18, 428, 52), 28)
	var protection := _label("CHILD PROTECTION • NO PERSONALIZED ADS", Rect2(26, 72, 428, 26), 14)
	protection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll := ScrollContainer.new()
	policy_scroll = scroll
	touch_index = -1
	touch_dragging = false
	scroll.name = "PrivacyScroll"
	scroll.position = Vector2(26, 114)
	scroll.size = Vector2(428, 608)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	policy_text = RichTextLabel.new()
	policy_text.name = "PrivacyText"
	policy_text.bbcode_enabled = true
	policy_text.fit_content = true
	policy_text.scroll_active = false
	policy_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy_text.selection_enabled = false
	policy_text.context_menu_enabled = false
	policy_text.add_theme_font_size_override("normal_font_size", 16)
	policy_text.add_theme_color_override("default_color", Color("401333"))
	policy_text.text = FileAccess.get_file_as_string("res://assets/legal/privacy-policy.txt")
	policy_text.meta_clicked.connect(func(meta):
		var url := str(meta)
		if url.begins_with("https://") or url.begins_with("mailto:"): OS.shell_open(url))
	scroll.add_child(policy_text)
	ad_privacy_button = _button("AD PRIVACY OPTIONS", Rect2(26, 112, 428, 46), _open_ad_privacy)
	ad_privacy_button.name = "AdPrivacyOptions"
	_layout_ad_privacy()
	_button("BACK", Rect2(26, 746, 428, 52), _show_options).grab_focus()

func _layout_ad_privacy() -> void:
	if not is_instance_valid(ad_privacy_button) or not is_instance_valid(policy_scroll): return
	var bridge: Object = game.ads.bridge if game.ads != null else null
	var required: bool = bridge != null and bridge.has_method("isPrivacyOptionsRequired") and bridge.isPrivacyOptionsRequired()
	ad_privacy_button.visible = required
	policy_scroll.position.y = 174 if required else 114
	policy_scroll.size.y = 548 if required else 608

func _open_ad_privacy() -> void:
	var bridge: Object = game.ads.bridge if game.ads != null else null
	if bridge != null and bridge.has_method("isPrivacyOptionsRequired") and bridge.isPrivacyOptionsRequired():
		game._feedback("ui_click")
		bridge.showPrivacyOptions()
func close() -> void:
	if game.ads != null and game.ads.privacy_busy(): return
	_flush_volumes()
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

func _flush_volumes() -> void:
	if not volume_timer.is_stopped():
		volume_timer.stop()
		_save_volumes(false)
