extends Node
## Small menu-only invitation; cosmetics are bought with earned in-game credits.
const INTRO_LINES := ["SPEND YOUR CREDITS!", "GOT CREDITS? LET’S SHOP!"]
const ALL_LINES := [
	"SHOPPING TIME!", "SPEND YOUR CREDITS!", "LET’S GO SHOPPING!",
	"READY FOR A NEW LOOK?", "GOT CREDITS? LET’S SHOP!"
]
const BUBBLE_FILES := ["shopping-time", "spend-credits", "lets-shop", "new-look", "got-credits"]
const EDGE_X := [253.0, 231.0, 231.0]
const WIDGET_SIZE := Vector2(128, 156)
const BUBBLE_WIDTH := 116.0
const ART_PATHS := [
	"res://assets/toon/shop-nudge/mango.png",
	"res://assets/toon/shop-nudge/shopkeeper.png",
	"res://assets/toon/shop-nudge/mint.png"
]
var game: Node2D
var button: Button
var actor: TextureRect
var bubble: TextureRect
var icon: Button
var random := RandomNumberGenerator.new()
var textures: Array[Texture2D] = []
var bubble_textures: Array[Texture2D] = []
var icon_base_x := 422.0
var selected_art := -1
var selected_line := ""
var last_state := ""
var was_affordable := false
var visible_seconds := 0.0
var shake_started := -10.0
var next_shake := 1.5

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	random.randomize()
	icon = game.menu_side_buttons[1]
	icon_base_x = icon.position.x
	for path in ART_PATHS:
		textures.append(load(path))
	for filename in BUBBLE_FILES:
		bubble_textures.append(load("res://assets/toon/shop-nudge/bubbles/%s.png" % filename))
	button = Button.new()
	button.name = "ShopInvitation"
	button.flat = true
	button.size = WIDGET_SIZE
	button.clip_contents = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for mode in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(mode, StyleBoxEmpty.new())
	button.pressed.connect(_open_shop)
	bubble = TextureRect.new()
	bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bubble.stretch_mode = TextureRect.STRETCH_SCALE
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(bubble)
	actor = TextureRect.new()
	actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	actor.stretch_mode = TextureRect.STRETCH_SCALE
	actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(actor)
	game.ui.add_child(button)
	button.hide()

func affordable_category() -> int:
	for character in range(4, game.CHARACTER_NAMES.size()):
		if not game.owns_character(character) and game.CHARACTER_PRICES[character] <= game.credits:
			return 0
	for chute in range(4, game.CHUTE_NAMES.size()):
		if not game.owns_chute(chute) and game.CHUTE_PRICES[chute] <= game.credits:
			return 1
	return -1

func allowed_lines() -> Array:
	return ALL_LINES.duplicate() if game.has_visited_shop else INTRO_LINES.duplicate()

func roll() -> void:
	var art_choices: Array = [0, 1, 2]
	art_choices.erase(selected_art)
	selected_art = art_choices[random.randi_range(0, art_choices.size() - 1)]
	var lines := allowed_lines()
	if lines.size() > 1: lines.erase(selected_line)
	selected_line = lines[random.randi_range(0, lines.size() - 1)]
	apply_selection()

func apply_selection() -> void:
	actor.texture = textures[selected_art]
	bubble.texture = bubble_textures[ALL_LINES.find(selected_line)]
	bubble.size = Vector2(BUBBLE_WIDTH, BUBBLE_WIDTH * bubble.texture.get_height() / bubble.texture.get_width())
	bubble.pivot_offset = bubble.size * 0.5
	actor.size = Vector2(108.0 * actor.texture.get_width() / actor.texture.get_height(), 108)
	layout()

func icon_rest_position() -> Vector2:
	return Vector2(icon_base_x, 746 + game.responsive.extra_height * 0.5)

func reset_icon() -> void:
	icon.position = icon_rest_position()
	icon.rotation = 0.0
	icon.scale = Vector2.ONE

func layout() -> void:
	var layer := game.ui.get_parent() as CanvasLayer
	var inverse := layer.transform.affine_inverse()
	var safe: Rect2 = inverse * game.responsive.safe_rect
	var screen: Rect2 = inverse * game.get_viewport_rect()
	var arrow: Button = game.character_buttons[1]
	var top: float = maxf(arrow.position.y + arrow.size.y + 6, safe.position.y + 4)
	var bottom: float = minf(icon_rest_position().y - 22, safe.end.y - 4)
	var factor := minf(1.0, maxf(0.1, (bottom - top) / WIDGET_SIZE.y))
	# The sprite's actual screen-edge line, rather than its PNG padding/hand,
	# meets the physical viewport edge. Pixels beyond it are clipped.
	var left := minf(screen.end.x - WIDGET_SIZE.x * factor, safe.end.x - (BUBBLE_WIDTH + 4) * factor)
	button.size = Vector2((screen.end.x - left) / factor, WIDGET_SIZE.y)
	button.scale = Vector2.ONE * factor
	button.position = Vector2(left, bottom - WIDGET_SIZE.y * factor)
	bubble.position = Vector2.ZERO
	if selected_art >= 0:
		var edge_offset: float = EDGE_X[selected_art] * actor.size.x / actor.texture.get_width()
		actor.position = Vector2(button.size.x - edge_offset, 48)
func _process(delta: float) -> void:
	var affordable := affordable_category() >= 0
	var menu: bool = game.state == "menu"
	if affordable and menu and (last_state != "menu" or not was_affordable):
		roll()
	var show_invitation := menu and affordable and not get_tree().paused
	button.visible = show_invitation
	last_state = game.state
	was_affordable = affordable
	if not show_invitation:
		reset_icon()
		return
	layout()
	var step := minf(delta, 0.1)
	visible_seconds += step
	# Breathe inside the existing safe bounds, without enlarging the hit target.
	bubble.scale = Vector2.ONE * (0.96 + 0.04 * sin(visible_seconds * TAU / 4.4))
	if visible_seconds >= next_shake:
		shake_started = visible_seconds
		next_shake = visible_seconds + random.randf_range(4.0, 7.0)
	var elapsed := visible_seconds - shake_started
	icon.pivot_offset = icon.size * 0.5
	reset_icon()
	if elapsed >= 0.0 and elapsed < 0.9:
		var envelope := sin(elapsed / 0.9 * PI)
		var wobble := sin(elapsed * TAU * 4.5)
		icon.rotation = wobble * envelope * deg_to_rad(16.0)
		icon.scale = Vector2.ONE * (1.0 + 0.14 * envelope)
		icon.position += Vector2(wobble * 5.0 * envelope, -8.0 * envelope)

func _open_shop() -> void:
	if game.state != "menu" or get_tree().paused: return
	var category := affordable_category()
	if category < 0: return
	game._open_shop()
	if category == 1: game._select_shop_tab(1)
	_process(0.0)