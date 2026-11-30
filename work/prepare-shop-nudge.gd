extends SceneTree
func _initialize() -> void:
	var sources := OS.get_cmdline_user_args()
	assert(sources.size() == 3)
	var names := ["mango", "shopkeeper", "mint"]
	DirAccess.make_dir_recursive_absolute("res://assets/toon/shop-nudge")
	for i in range(3):
		var image := Image.load_from_file(sources[i])
		assert(not image.is_empty())
		var crop := image.get_region(image.get_used_rect())
		var factor := 256.0 / maxf(crop.get_width(), crop.get_height())
		crop.resize(maxi(1, roundi(crop.get_width() * factor)), maxi(1, roundi(crop.get_height() * factor)), Image.INTERPOLATE_LANCZOS)
		var output := "res://assets/toon/shop-nudge/%s.png" % names[i]
		assert(crop.save_png(output) == OK)
		print(names[i], " ", crop.get_size(), " RGBA bytes=", crop.get_width()*crop.get_height()*4, " PNG bytes=", FileAccess.get_file_as_bytes(output).size())
	quit()