extends RefCounted
const DAY := 86400
const HOURS := 336
var data: Dictionary = {}
var session_count := 0
var session_ads := 0
var since_ad := 0
var interval := 5

func setup(saved: Dictionary, at: int) -> void:
	data = saved.duplicate(true)
	if not data.has("started"): data["started"] = at
	data["cooldown"] = clampf(float(data.get("cooldown", 0.0)), 0.0, 300.0)
	prune(at)
	var age := maxf(1.0, float(at - int(data.started)) / DAY)
	if age >= 3.0:
		var activity := 0.6 * average(3, at, age) + 0.4 * average(14, at, age)
		interval = 8 if activity >= 25.0 else (6 if activity >= 10.0 else 5)

func prune(at: int) -> void:
	var hour := int(at / 3600)
	var buckets: Dictionary = data.get("hours", {})
	for key in buckets.keys():
		if int(key) <= hour - HOURS or int(key) > hour: buckets.erase(key)
	data["hours"] = buckets
	var recent: Array = []
	for stamp in data.get("impressions", []):
		if int(stamp) > at - DAY: recent.append(stamp)
	data["impressions"] = recent

func average(days: int, at: int, age: float) -> float:
	var count := 0
	var hour := int(at / 3600)
	for key in data.hours:
		if int(key) > hour - days * 24: count += int(data.hours[key])
	return float(count) / minf(float(days), age)

func completed(at: int, local_duel: bool = false) -> void:
	prune(at)
	var key := str(int(at / 3600))
	data.hours[key] = int(data.hours.get(key, 0)) + 1
	data["intro_count"] = mini(5, int(data.get("intro_count", 0)) + 1)
	data["duel_streak"] = mini(3, int(data.get("duel_streak", 0)) + 1) if local_duel else 0
	if int(data.duel_streak) >= 3: data["duel_ad_due"] = true
	session_count += 1
	since_ad += 1

func tick(seconds: float) -> void:
	data["cooldown"] = maxf(0.0, float(data.get("cooldown", 0.0)) - seconds)

func eligible(at: int) -> bool:
	prune(at)
	if data.impressions.size() >= 6 or float(data.cooldown) > 0.0: return false
	if bool(data.get("duel_ad_due", false)): return true
	if not bool(data.get("intro_done", false)):
		return int(data.get("intro_count", 0)) >= 5
	if session_ads == 0: return session_count >= 3
	return since_ad >= (5 if session_ads == 1 else interval)

func shown(at: int) -> void:
	prune(at)
	data.impressions.append(at)
	data["intro_done"] = true
	data["cooldown"] = 180.0
	data["duel_streak"] = 0
	data["duel_ad_due"] = false
	session_ads += 1
	since_ad = 0
