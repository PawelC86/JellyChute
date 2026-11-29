extends Node
## Desktop editor only; implements the Android bridge contract.
var active := false
var impressions := 0
var overlay: CanvasLayer
var rewarded_impressions := 0
var pending_reward := ""

func prepareAd() -> void:
	pass

func isAdReady() -> bool:
	return not active

func isFlowActive() -> bool:
	return active

func getImpressionCount() -> int:
	return impressions

func prepareRewarded() -> void:
	pass

func isRewardedReady() -> bool:
	return not active and pending_reward.is_empty()

func getRewardedImpressionCount() -> int:
	return rewarded_impressions

func getPendingRewardId() -> String:
	return pending_reward

func acknowledgeReward(id: String) -> void:
	if pending_reward == id: pending_reward = ""

func showRewarded() -> void:
	_show_mock(true)

func showAd() -> void:
	_show_mock(false)

func _show_mock(rewarded: bool) -> void:
	if active: return
	active = true
	if rewarded: rewarded_impressions += 1
	else: impressions += 1
	overlay = CanvasLayer.new()
	overlay.layer = 100
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var background := ColorRect.new()
	background.color = Color("17243b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)
	var title := Label.new()
	title.text = "REWARDED AD — EDITOR MOCK" if rewarded else "TEST AD — EDITOR MOCK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	var detail := Label.new()
	detail.text = "Rewarded interstitial test\nComplete to earn 500 credits.\nClosing early gives no reward." if rewarded else "Interstitial ad placeholder\nGameplay is paused.\nClose to view tournament results."
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)
	var close := Button.new()
	close.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close.text = "COMPLETE AD  +500" if rewarded else "CLOSE TEST AD"
	close.custom_minimum_size = Vector2(280, 64)
	column.add_child(close)
	close.pressed.connect(func():
		if rewarded: pending_reward = "mock-%s-%s" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
		active = false
		overlay.queue_free())
	if rewarded:
		var skip := Button.new()
		skip.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		skip.text = "CLOSE EARLY — NO REWARD"
		skip.custom_minimum_size = Vector2(280, 64)
		column.add_child(skip)
		skip.pressed.connect(func():
			active = false
			overlay.queue_free())
	close.grab_focus()
