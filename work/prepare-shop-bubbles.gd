extends SceneTree
func _initialize() -> void:
	var names := ["shopping-time","spend-credits","lets-shop","new-look","got-credits"]
	var paths := OS.get_cmdline_user_args()
	assert(paths.size() == names.size())
	DirAccess.make_dir_recursive_absolute("res://assets/toon/shop-nudge/bubbles")
	for i in range(names.size()):
		var image := Image.load_from_file(paths[i])
		image = image.get_region(image.get_used_rect())
		var factor := 256.0 / image.get_width()
		image.resize(256, roundi(image.get_height()*factor), Image.INTERPOLATE_LANCZOS)
		assert(image.save_png("res://assets/toon/shop-nudge/bubbles/%s.png" % names[i]) == OK)
		print(names[i], " ", image.get_size())
	for name in ["mango","shopkeeper","mint"]:
		var image := Image.load_from_file("res://assets/toon/shop-nudge/%s.png" % name)
		var scores: Array = []
		for x in range(int(image.get_width()*0.7),image.get_width()):
			var count := 0
			for y in range(int(image.get_height()*0.05),int(image.get_height()*0.95)):
				var color := image.get_pixel(x,y)
				if color.a > 0.8 and color.r < 0.4 and color.g < 0.16 and color.b < 0.3:
					count += 1
			scores.append([count,x])
		scores.sort_custom(func(a,b): return a[0]>b[0])
		print(name," edge candidates ",scores.slice(0,5))
	quit()