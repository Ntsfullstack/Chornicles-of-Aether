extends SceneTree
## Chỉnh palette KayKit Halloween (8×4 ô gradient 128×256) cho bản polish ở rừng R1, cho ăn tông
## với làng: đá xám lạnh (xanh dương) -> đá cát ấm như "đá vàng", xanh lá/teal chói -> rêu trầm,
## đỏ/cam/hồng hạ rực; cả bảng hạ ~10% độ rực. Chỉ sửa bản sao trong assets/custom/forest_polished/.
## godot --headless --path . --script res://tools/art/recolor_forest_palette.gd -- <in.png> <out.png>

const SAND := 0.095
const MOSS := 0.24

func _initialize():
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	var cw := img.get_width() / 8
	var ch := img.get_height() / 4
	for y in img.get_height():
		for x in img.get_width():
			var cell := Vector2i(x / cw, y / ch)
			var c := img.get_pixel(x, y)
			var h := c.h
			var s := c.s
			var v := c.v
			match cell:
				Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(6, 1):
					# đá xám lạnh -> đá cát ấm, sáng hơn chút (như ENV đá vàng ở làng)
					h = SAND
					s = clampf(0.16 + s * 0.3, 0.0, 0.3)
					v = clampf(0.1 + v * 0.85, 0.0, 0.84)
				Vector2i(0, 0):                       # đen -> nâu sẫm
					h = 0.07
					s = 0.3
					v = clampf(0.08 + v * 0.9, 0.0, 1.0)
				Vector2i(0, 2), Vector2i(1, 2), Vector2i(3, 2):  # xanh lá/teal -> rêu
					h = MOSS + (0.04 if cell.x != 0 else 0.0)
					s *= 0.5
					v *= 0.85
				Vector2i(2, 2):                       # vàng chanh -> rêu vàng
					h = 0.17
					s *= 0.6
				Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2):  # hồng/đỏ/đỏ tía -> đỏ gạch trầm
					h = 0.015
					s *= 0.65
					v *= 0.85
				_:
					s *= 0.9
			img.set_pixel(x, y, Color.from_hsv(h, s, v, c.a))
	img.save_png(args[1])
	print("RECOLORED ", args[1])
	quit()
