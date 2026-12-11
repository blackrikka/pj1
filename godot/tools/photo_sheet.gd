extends SceneTree
func _init() -> void:
	var keys := ["flower","drawing","meal","bag","uniform","glove","bread","umbrella","flyer","books","bus","factory","garden","concert","rally","city"]
	var sheet := Image.create(4 * 64 * 4 + 50, 4 * 48 * 4 + 50, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for i in keys.size():
		var img: Image = PixelArt.make(keys[i], 1).get_image()
		img.resize(256, 192, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(img, Rect2i(0, 0, 256, 192), Vector2i((i % 4) * 266, (i / 4) * 202))
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
