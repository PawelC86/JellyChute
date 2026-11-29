extends RefCounted
const AMOUNT := 500
const DAY := 86400
const COOLDOWN := 1800
const LIMIT := 2
var data: Dictionary = {}

func setup(saved: Dictionary) -> void:
	data = saved

func eligible(at: int, total: int) -> bool:
	if total < 2 or total < int(data.get("dismiss_until", 0)): return false
	var recent := 0
	for entry in data.get("claims", []):
		if int(entry.at) > at - DAY: recent += 1
	if recent >= LIMIT: return false
	if data.has("last_claim_at"):
		if at - int(data.last_claim_at) < COOLDOWN: return false
		if total - int(data.get("last_claim_total", total)) < 3: return false
	return true

func dismiss(total: int) -> void:
	data["dismiss_until"] = total + 1

func claimed(id: String, at: int, total: int) -> bool:
	if id == str(data.get("last_reward_id", "")): return false
	var recent: Array = []
	for entry in data.get("claims", []):
		if int(entry.at) > at - DAY: recent.append(entry)
	recent.append({"at": at, "total": total})
	data["claims"] = recent
	data["last_claim_at"] = at
	data["last_claim_total"] = total
	data["last_reward_id"] = id
	return true
