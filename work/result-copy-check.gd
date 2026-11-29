extends SceneTree
func _initialize() -> void:
	var game = load("res://main.gd").new()
	assert(game.RESULT_LINES.size() == 20)
	var seen := {}
	game.dialogue_rng.seed = 72931
	for i in range(500):
		var previous: String = game.result_line
		game._roll_result_line()
		assert(game.result_line != previous)
		assert(game.result_line in game.RESULT_LINES)
		seen[game.result_line] = true
	assert(seen.size() == 20)
	game.free()
	print("PASS 20 result lines, random selection, no consecutive repeats")
	quit()
