extends SceneTree
## Chuẩn bị asset UI phong cách "gỗ + giấy da" từ các gói Kenney (CC0) đã giải nén.
##   godot --headless --path . --script res://tools/prep_cozy_assets.gd -- <thư mục chứa UIpack_RPG, kenney_ui-pack, mobile-controls-1>
## Kết quả: res://assets/ui/cozy/*.png (phóng 2x Lanczos để sắc trên 1080p) + License.

const OUT := "res://assets/ui/cozy/"

const RPG := [
	"panel_brown", "panel_beige", "panel_beigeLight", "panel_blue",
	"panelInset_beige", "panelInset_beigeLight", "panelInset_brown", "panelInset_blue",
	"buttonLong_beige", "buttonLong_beige_pressed", "buttonLong_brown", "buttonLong_brown_pressed",
	"buttonLong_blue", "buttonLong_blue_pressed", "buttonLong_grey", "buttonLong_grey_pressed",
	"buttonSquare_beige", "buttonSquare_beige_pressed", "buttonSquare_brown", "buttonSquare_brown_pressed",
	"buttonSquare_blue", "buttonSquare_blue_pressed", "buttonSquare_grey", "buttonSquare_grey_pressed",
	"buttonRound_beige", "buttonRound_brown", "buttonRound_blue", "buttonRound_grey",
	"arrowBeige_left", "arrowBeige_right", "arrowBrown_left", "arrowBrown_right",
]
## Thanh: ghép Left + Mid + Right thành 1 ảnh để làm 9-slice.
const BARS := {"back": "barBack", "red": "barRed", "blue": "barBlue", "green": "barGreen", "yellow": "barYellow"}
const KENNEY2 := [
	["Yellow/Double/button_rectangle_depth_gradient.png", "btn_yellow"],
	["Yellow/Double/button_rectangle_gradient.png", "btn_yellow_pressed"],
	["Green/Double/button_rectangle_depth_gradient.png", "btn_green"],
	["Green/Double/button_rectangle_gradient.png", "btn_green_pressed"],
	["Red/Double/button_rectangle_depth_gradient.png", "btn_red"],
	["Grey/Double/button_rectangle_depth_flat.png", "btn_disabled"],
]
const CONTROLS := ["joystick_circle_pad_a", "joystick_circle_nub_a", "button_circle"]


func _initialize() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var n := 0
	for name in RPG:
		n += int(_save(_load(src.path_join("UIpack_RPG/PNG/%s.png" % name)), name, 2.0))
	for key in BARS:
		var base: String = BARS[key]
		var mid := "barBlue_horizontalBlue" if base == "barBlue" else base + "_horizontalMid"
		var l := _load(src.path_join("UIpack_RPG/PNG/%s_horizontalLeft.png" % base))
		var m := _load(src.path_join("UIpack_RPG/PNG/%s.png" % mid))
		var r := _load(src.path_join("UIpack_RPG/PNG/%s_horizontalRight.png" % base))
		if l == null or m == null or r == null:
			continue
		var img := Image.create(l.get_width() + m.get_width() + r.get_width(), m.get_height(), false, Image.FORMAT_RGBA8)
		img.blit_rect(l, Rect2i(Vector2i.ZERO, l.get_size()), Vector2i(0, 0))
		img.blit_rect(m, Rect2i(Vector2i.ZERO, m.get_size()), Vector2i(l.get_width(), 0))
		img.blit_rect(r, Rect2i(Vector2i.ZERO, r.get_size()), Vector2i(l.get_width() + m.get_width(), 0))
		n += int(_save(img, "bar_" + key, 2.0))
	for pair in KENNEY2:
		n += int(_save(_load(src.path_join("kenney_ui-pack/PNG/" + pair[0])), pair[1], 1.0))
	for name in CONTROLS:
		n += int(_save(_load(src.path_join("mobile-controls-1/Sprites/Style B/Large (2×)/%s.png" % name)), name, 1.0))
	for lic in [["UIpack_RPG/license.txt", "License_Kenney_UIpack_RPG.txt"], ["kenney_ui-pack/License.txt", "License_Kenney_UIpack.txt"], ["mobile-controls-1/License.txt", "License_Kenney_MobileControls.txt"]]:
		var txt := FileAccess.get_file_as_string(src.path_join(lic[0]))
		if txt != "":
			FileAccess.open(OUT + lic[1], FileAccess.WRITE).store_string(txt)
	print("[cozy] saved %d images to %s" % [n, OUT])
	quit()


func _load(path: String) -> Image:
	var img := Image.load_from_file(path)
	if img == null:
		push_warning("missing " + path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, name: String, scale: float) -> bool:
	if img == null:
		return false
	if scale != 1.0:
		img.resize(int(img.get_width() * scale), int(img.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	return true
