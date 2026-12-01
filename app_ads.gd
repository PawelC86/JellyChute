extends Node
var game: Node
var bridge: Object
var policy = preload("res://ad_policy.gd").new()
var foreground := true
var presenting := false
var rewarded_flow := false
var observed_rewarded_impressions := 0
var offer: Node
var observed_impressions := 0
var retry_seconds := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	policy.setup(game.ads_data, now())
	game.ads_data = policy.data
	if Engine.has_singleton("JellyChuteAdMob"):
		bridge = Engine.get_singleton("JellyChuteAdMob")
		bridge.setSoundEnabled(game.sound_enabled)
		bridge.prepareAd()
		bridge.prepareRewarded()
	elif OS.has_feature("editor") and DisplayServer.get_name() != "headless" and bool(ProjectSettings.get_setting("jellychute/ads/editor_mock", true)):
		bridge = preload("res://editor_ad_mock.gd").new()
		add_child(bridge)

	offer = preload("res://reward_offer.gd").new()
	add_child(offer)

func now() -> int:
	return int(Time.get_unix_time_from_system())

func completed(local_duel: bool = false) -> void:
	policy.completed(now(), local_duel)

func busy() -> bool:
	return presenting or (offer != null and is_instance_valid(offer.dialog)) or (game.options != null and game.options.busy())

func try_show() -> bool:
	if busy() or bridge == null or not foreground or not policy.eligible(now()): return false
	if game.reviews != null and game.reviews.busy(): return false
	if game.updates != null:
		if is_instance_valid(game.updates.dialog) or game.updates.installing: return false
		if game.updates.bridge != null and game.updates.bridge.isFlowActive(): return false
	if not bridge.isAdReady(): return false
	presenting = true
	game.feedback.stop_all()
	get_tree().paused = true
	bridge.showAd()
	return true

func begin_rewarded() -> void:
	if presenting or bridge == null or not bridge.isRewardedReady(): return
	rewarded_flow = true
	presenting = true
	game.feedback.stop_all()
	get_tree().paused = true
	bridge.showRewarded()

func _process(delta: float) -> void:
	if presenting:
		if rewarded_flow:
			var shown: int = bridge.getRewardedImpressionCount()
			if shown > observed_rewarded_impressions:
				observed_rewarded_impressions = shown
				policy.data["cooldown"] = 300.0
				policy.data["duel_streak"] = 0
				policy.data["duel_ad_due"] = false
				policy.since_ad = 0
				policy.session_count = 0
				game._save_record()
		var count: int = bridge.getImpressionCount()
		if count > observed_impressions:
			observed_impressions = count
			policy.shown(now())
			game._save_record()
		if not bridge.isFlowActive():
			presenting = false
			get_tree().paused = not foreground
			if not rewarded_flow:
				if game.duel.enabled and game.duel.awaiting_ad:
					game.duel.awaiting_ad = false
					game.duel.show_podium()
				else:
					game._finish_results()
			rewarded_flow = false
		return
	# Both modes share one gameplay cooldown; menu mode switches never reset it.
	if foreground and not get_tree().paused and game.state in ["countdown", "race", "settle"]:
		policy.tick(minf(delta, 1.0))
	if bridge != null and foreground:
		retry_seconds += minf(delta, 1.0)
		if retry_seconds >= 60.0:
			retry_seconds = 0.0
			bridge.prepareAd()
			bridge.prepareRewarded()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: foreground = false
	elif what == NOTIFICATION_APPLICATION_RESUMED: foreground = true
