extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://champion-panel-check.dat"
	game.legacy_save_path = "user://champion-panel-check.cfg"
	root.add_child(game)
	game.set_process(false)
	game.finish_order.assign([0, 1, 2, 3])
	for r in game.racers:
		r.done = true
		r.safe = true
	game.totals.assign([30, 20, 10, 0])
	for winner in range(4):
		for attempt in range(40):
			var previous: String = game.champion_line
			game._roll_champion_line(winner)
			assert(game.champion_line != previous)
			var allowed: Array = game.CHAMPION_LINES.duplicate()
			if winner == 0: allowed.append_array(game.PLAYER_CHAMPION_LINES)
			else:
				for line in game.RIVAL_CHAMPION_LINES: allowed.append(line % game.NAMES[winner])
			assert(game.champion_line in allowed)
	game.state = "results"
	game._podium()
	var selected: String = game.champion_line
	game._podium()
	assert(game.champion_line == selected)
	for name in game.CHARACTER_NAMES:
		for template in game.RIVAL_CHAMPION_LINES:
			var line: String = template % name
			assert(game.toon_art.bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= 440)
	game.champion_line = "A LITTLE JELLY. A LOT OF GLORY!"
	game.toon_art.sync_ui()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://work/champion-panel-check.png")
	game.queue_free()
	await process_frame
	print("PASS winner-aware pools, no consecutive repeats, stable podium headline, longest names fit panel")
	quit()