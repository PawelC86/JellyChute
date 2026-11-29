extends RefCounted
static var cache: Dictionary = {}
static func texture(path: String) -> Texture2D:
	if cache.has(path): return cache[path]
	var source := load(path) as Texture2D
	var image := source.get_image()
	# Trim only transparent padding in memory; source PNGs stay untouched.
	# StyleBoxTexture nine-patch drawing needs a standalone texture, not an atlas region.
	var bounds := image.get_used_rect()
	var first := bounds.end
	var last := bounds.position
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			if image.get_pixel(x, y).a > 0.15:
				first = first.min(Vector2i(x, y))
				last = last.max(Vector2i(x + 1, y + 1))
	if last.x > first.x and last.y > first.y: bounds = Rect2i(first, last - first)
	var texture := ImageTexture.create_from_image(image.get_region(bounds))
	cache[path] = texture
	return texture

