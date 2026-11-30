extends SceneTree
var viewport: SubViewport
var game: Node2D
var nudge: Node
var save_prefix: String
func _initialize() -> void: call_deferred("run")
func run() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(540,960)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	game = load("res://main.tscn").instantiate()
	save_prefix = "user://shop-nudge-check-%d" % Time.get_ticks_usec()
	game.save_path = save_prefix + ".dat"
	game.legacy_save_path = save_prefix + ".cfg"
	viewport.add_child(game)
	game.set_process(false)
	game.ads.set_process(false)
	game.ads.offer.set_process(false)
	nudge = game.shop_nudge
	nudge.set_process(false)
	game.has_visited_shop = false
	game.credits = 149
	nudge._process(0.0)
	assert(not nudge.button.visible)
	game.credits = 150
	nudge._process(0.0)
	assert(nudge.button.visible and nudge.affordable_category() == 1)
	var intro_seen := {}
	for i in range(30):
		nudge.roll()
		assert(nudge.selected_line in nudge.INTRO_LINES)
		intro_seen[nudge.selected_line] = true
	assert(intro_seen.size() == 2)
	var selected: String = nudge.selected_line
	var art: int = nudge.selected_art
	for i in range(10): nudge._process(0.016)
	assert(nudge.selected_line == selected and nudge.selected_art == art)
	nudge.button.pressed.emit()
	assert(game.state == "shop" and game.shop_category == 1 and game.has_visited_shop)
	assert(not nudge.button.visible)
	game.has_visited_shop = false
	game._load_record()
	assert(game.has_visited_shop)
	game._return_to_menu()
	game.credits = 500
	game.displayed_career_points = 500.0
	nudge._process(0.0)
	var seen_lines := {}
	var seen_art := {}
	for i in range(200):
		var previous: String = nudge.selected_line
		var previous_art: int = nudge.selected_art
		nudge.roll()
		assert(nudge.selected_line in nudge.ALL_LINES and nudge.selected_line != previous)
		assert(nudge.selected_art != previous_art)
		seen_lines[nudge.selected_line] = true
		seen_art[nudge.selected_art] = true
	assert(seen_lines.size() == 5 and seen_art.size() == 3)
	nudge.next_shake = nudge.visible_seconds
	var maximum := 0.0
	var peak_scale := 1.0
	var peak_hop := 0.0
	for tick in range(65):
		nudge._process(0.016)
		maximum = maxf(maximum, absf(nudge.icon.rotation))
		peak_scale = maxf(peak_scale,nudge.icon.scale.x)
		peak_hop = maxf(peak_hop,nudge.icon_rest_position().y-nudge.icon.position.y)
	assert(maximum > deg_to_rad(10.0) and maximum <= deg_to_rad(16.0))
	assert(is_zero_approx(nudge.icon.rotation) and nudge.icon.scale == Vector2.ONE)
	assert(peak_scale > 1.1 and peak_hop > 6.0)
	paused = true
	nudge._process(0.0)
	assert(not nudge.button.visible and is_zero_approx(nudge.icon.rotation))
	paused = false
	var mock = preload("res://editor_ad_mock.gd").new()
	game.ads.add_child(mock)
	game.ads.bridge = mock
	game.review_data["completed_tournaments"] = 2
	game.ads.offer.policy.setup({})
	for profile in [
		["16-9", Vector2i(540,960)], ["pixel", Vector2i(540,1205)],
		["19-5-9", Vector2i(432,936)], ["21-9", Vector2i(411,960)],
		["tablet", Vector2i(800,960)], ["landscape", Vector2i(960,540)]
	]:
		viewport.size = profile[1]
		await process_frame
		await process_frame
		game.responsive.update()
		game.toon_art.sync_ui()
		nudge._process(0.0)
		game.ads.offer._process(0.0)
		var bounds: Rect2 = nudge.button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,nudge.button.size)
		assert(game.responsive.safe_rect.grow(0.1).encloses(bounds), "Nudge outside safe area: " + profile[0])
		var tv_bounds: Rect2 = game.ads.offer.button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,game.ads.offer.button.size)
		assert(absf(nudge.button.position.y + nudge.button.size.y*nudge.button.scale.y - (nudge.icon_rest_position().y - 22)) < 0.1, "Use available space nearer the shop icon")
		for other in game.character_buttons + game.chute_buttons + game.menu_side_buttons + [game.action]:
			var other_bounds: Rect2 = other.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,other.size)
			assert(not bounds.intersects(other_bounds), "Invitation overlaps a button: " + profile[0])
		# Check every text/sprite pair and its physical screen-edge anchor.
		for text in nudge.ALL_LINES:
			for variant in range(3):
				nudge.selected_line = text
				nudge.selected_art = variant
				nudge.apply_selection()
				await process_frame
				assert(nudge.bubble.texture != null and nudge.bubble.size.x == 116)
				var bubble_bounds: Rect2 = nudge.bubble.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,nudge.bubble.size)
				assert(game.responsive.safe_rect.grow(0.1).encloses(bubble_bounds))
				var edge: Vector2 = nudge.actor.get_global_transform_with_canvas() * Vector2(nudge.EDGE_X[variant]*nudge.actor.size.x/nudge.actor.texture.get_width(),0)
				assert(absf(edge.x - viewport.size.x) < 0.1, "Jelly must peek from physical edge")
		if DisplayServer.get_name() != "headless" and profile[0] in ["16-9", "pixel", "tablet"]:
			for variant in range(3):
				nudge.selected_art = variant
				nudge.selected_line = nudge.INTRO_LINES[variant % 2]
				nudge.apply_selection()
				game.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				viewport.get_texture().get_image().save_png("res://work/shop-nudge-%s-%d.png" % [profile[0],variant])
		nudge.next_shake = nudge.visible_seconds
		for tick in range(65):
			nudge._process(0.016)
			var moving_icon: Rect2 = nudge.icon.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,nudge.icon.size)
			assert(game.responsive.safe_rect.grow(0.1).encloses(moving_icon), "Moving icon outside safe area")
			assert(not bounds.intersects(moving_icon), "Moving icon overlaps invitation")
		print("PASS smaller PNG bubbles, physical-edge anchor, near-shop layout and no overlap: ",profile[0])
	viewport.size = Vector2i(540,1205)
	await process_frame
	await process_frame
	game.responsive.apply_bounds(Rect2(20,40,500,1120))
	game.toon_art.sync_ui()
	nudge._process(0.0)
	var inset_bounds: Rect2 = nudge.bubble.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,nudge.bubble.size)
	assert(game.responsive.safe_rect.grow(0.1).encloses(inset_bounds))
	var physical_edge: Vector2 = nudge.actor.get_global_transform_with_canvas() * Vector2(nudge.EDGE_X[nudge.selected_art]*nudge.actor.size.x/nudge.actor.texture.get_width(),0)
	assert(absf(physical_edge.x-540.0) < 0.1, "Respect physical edge even with side safe-area insets")
	for i in range(4,game.CHARACTER_NAMES.size()): game.owned_characters.append(i)
	for i in range(4,game.CHUTE_NAMES.size()): game.owned_chutes.append(i)
	nudge._process(0.0)
	assert(not nudge.button.visible and is_zero_approx(nudge.icon.rotation))
	for texture in nudge.textures + nudge.bubble_textures:
		assert(maxi(texture.get_width(),texture.get_height()) <= 256)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	viewport.queue_free()
	await process_frame
	print("PASS affordability, owned-item exclusion, two intro lines, first-visit persistence, all 5 PNG captions/3 sprites, stable menu, strong icon wobble/scale/hop, pause, safe areas, 256px memory budget")
	quit()