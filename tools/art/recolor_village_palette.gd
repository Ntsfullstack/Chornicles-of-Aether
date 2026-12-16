extends SceneTree
## Chỉnh palette KayKit (8×4 ô gradient 128×256) của bản polish trong làng cho ăn tông MegaKit:
## xanh dương đậm (mái/cờ) -> ngói đất nung, đỏ tươi/hồng -> đỏ gạch trầm, xanh lá chói -> rêu,
## xanh nhạt (nước) giữ hue; cả bảng hạ ~10% độ rực, ấm nhẹ. Chỉ sửa bản sao trong
## assets/custom/village_polished/ (asset KayKit gốc không đổi).
## godot --headless --path . --script res://tools/art/recolor_village_palette.gd -- <in.png> <out.png> [harbor]
## harbor: mái xanh dương giữ sắc biển (xanh lam trầm, như ván sơn làng chài) thay vì đất nung — điểm nhấn khu cảng R2.

const TERRACOTTA := 0.035
const BRICK := 0.015
const MOSS := 0.24

func _initialize():
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	var harbor := args.size() > 2 and args[2] == "harbor"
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
				Vector2i(1, 1), Vector2i(0, 3) when harbor:   # xanh dương đậm -> xanh lam biển trầm
					h = 0.56
					s = clampf(0.38 + s * 0.15, 0.0, 0.55)
					v = clampf(0.2 + v * 0.45, 0.0, 0.66)
				Vector2i(1, 1), Vector2i(0, 3):   # xanh dương đậm -> ngói đất nung
					h = TERRACOTTA
					s = clampf(s * 0.72, 0.0, 0.72)
					v = clampf(0.42 + v * 0.55, 0.0, 0.92)
				Vector2i(6, 2), Vector2i(1, 3):   # đỏ tươi/đỏ tía -> đỏ gạch trầm
					h = BRICK
					s *= 0.7
					v *= 0.88
				Vector2i(7, 2):                   # hồng -> đất nung nhạt
					h = TERRACOTTA + 0.01
					s *= 0.75
				Vector2i(1, 2), Vector2i(3, 3):   # xanh lá chói -> rêu
					h = MOSS
					s *= 0.55
					v *= 0.85
				Vector2i(0, 2):                   # vàng chanh -> rơm
					h = 0.13
					s *= 0.6
				Vector2i(0, 1):                   # nước: giữ hue, dịu
					s *= 0.8
				_:
					s *= 0.9
			var out := Color.from_hsv(h, s, v, c.a)
			# ấm nhẹ: kéo về sắc kem
			out = out.lerp(Color(out.r * 1.03, out.g * 1.0, out.b * 0.95, out.a), 1.0)
			img.set_pixel(x, y, out)
	img.save_png(args[1])
	print("RECOLORED ", args[1])
	quit()
