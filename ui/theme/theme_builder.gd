class_name ThemeBuilder
## Sinh Theme phong cách fantasy: panel kính mờ tối, viền vàng, góc vát (chamfer).
## Các type variation dùng trong scene:
##   Button:  PrimaryButton, GhostButton, IconButton, ChoiceButton, MenuTile
##   Panel:   GlassPanel, DialoguePanel, NamePlate, TopBar
##   Label:   TitleLabel, HeaderLabel, MutedLabel, GoldLabel, NameLabel

const FONT_REGULAR := "res://assets/fonts/BeVietnamPro-Regular.ttf"
const FONT_SEMIBOLD := "res://assets/fonts/BeVietnamPro-SemiBold.ttf"
const FONT_BOLD := "res://assets/fonts/BeVietnamPro-Bold.ttf"
const FONT_DISPLAY := "res://assets/fonts/Cinzel.ttf"


static func chamfer_box(bg: Color, border: Color = Color.TRANSPARENT, border_w: int = 0,
		cut: int = 10, pad_h: int = 24, pad_v: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(cut)
	sb.corner_detail = 1  # = góc vát thay vì bo tròn
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.anti_aliasing = true
	return sb


static func display_font(weight: int = 700) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = load(FONT_DISPLAY)
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("wght"): weight}
	return fv


static func build() -> Theme:
	var t := Theme.new()
	var f_regular: Font = load(FONT_REGULAR)
	var f_semibold: Font = load(FONT_SEMIBOLD)
	var f_bold: Font = load(FONT_BOLD)

	t.default_font = f_regular
	t.default_font_size = 28

	# ---------- Label ----------
	t.set_color("font_color", "Label", Palette.TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)

	_label_variation(t, "TitleLabel", display_font(800), 112, Palette.GOLD_BRIGHT)
	t.set_color("font_outline_color", "TitleLabel", Color(0.10, 0.06, 0.02, 0.9))
	t.set_constant("outline_size", "TitleLabel", 10)
	_label_variation(t, "HeaderLabel", f_bold, 40, Palette.TEXT)
	_label_variation(t, "MutedLabel", f_regular, 24, Palette.TEXT_MUTED)
	_label_variation(t, "GoldLabel", f_semibold, 28, Palette.GOLD_BRIGHT)
	_label_variation(t, "NameLabel", f_bold, 32, Palette.GOLD_BRIGHT)

	# ---------- Button (mặc định = Ghost) ----------
	var ghost_n := chamfer_box(Color(0.08, 0.11, 0.22, 0.78), Palette.GOLD, 2)
	var ghost_h := chamfer_box(Color(0.14, 0.18, 0.34, 0.90), Palette.GOLD_BRIGHT, 2)
	var ghost_p := chamfer_box(Color(0.05, 0.07, 0.15, 0.95), Palette.GOLD_BRIGHT, 3)
	var ghost_d := chamfer_box(Color(0.08, 0.10, 0.16, 0.55), Palette.GOLD_DARK, 2)
	_button_styles(t, "Button", ghost_n, ghost_h, ghost_p, ghost_d)
	t.set_font("font", "Button", f_semibold)
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Button", Palette.TEXT)
	t.set_color("font_hover_color", "Button", Palette.GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", Palette.GOLD_BRIGHT)
	t.set_color("font_focus_color", "Button", Palette.TEXT)
	t.set_color("font_disabled_color", "Button", Palette.TEXT_MUTED)
	t.set_constant("h_separation", "Button", 12)
	t.set_constant("outline_size", "Button", 2)
	t.set_color("font_outline_color", "Button", Color(0.02, 0.03, 0.08, 0.7))

	t.set_type_variation("GhostButton", "Button")

	# Primary: nền vàng, chữ tối
	t.set_type_variation("PrimaryButton", "Button")
	var prim_n := chamfer_box(Palette.GOLD, Palette.GOLD_BRIGHT, 2, 12, 36, 18)
	prim_n.shadow_color = Color(0.95, 0.80, 0.45, 0.35)
	prim_n.shadow_size = 12
	var prim_h := prim_n.duplicate() as StyleBoxFlat
	prim_h.bg_color = Palette.GOLD_BRIGHT
	prim_h.shadow_size = 20
	var prim_p := prim_n.duplicate() as StyleBoxFlat
	prim_p.bg_color = Palette.GOLD_DARK.lerp(Palette.GOLD, 0.5)
	prim_p.shadow_size = 4
	_button_styles(t, "PrimaryButton", prim_n, prim_h, prim_p, ghost_d)
	t.set_font("font", "PrimaryButton", f_bold)
	t.set_font_size("font_size", "PrimaryButton", 32)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "PrimaryButton", Palette.TEXT_DARK)

	# Icon button tròn nhỏ (thanh trên, menu bên trái)
	t.set_type_variation("IconButton", "Button")
	var ic_n := chamfer_box(Color(0.06, 0.09, 0.18, 0.75), Palette.GOLD_DARK, 2, 8, 10, 10)
	var ic_h := chamfer_box(Color(0.14, 0.18, 0.34, 0.9), Palette.GOLD, 2, 8, 10, 10)
	var ic_p := chamfer_box(Color(0.04, 0.06, 0.12, 0.95), Palette.GOLD_BRIGHT, 2, 8, 10, 10)
	_button_styles(t, "IconButton", ic_n, ic_h, ic_p, ic_n)
	t.set_font_size("font_size", "IconButton", 20)

	# Lựa chọn trong hội thoại
	t.set_type_variation("ChoiceButton", "Button")
	var ch_n := chamfer_box(Color(0.05, 0.07, 0.16, 0.88), Palette.GOLD, 2, 14, 40, 20)
	var ch_h := chamfer_box(Color(0.20, 0.17, 0.10, 0.95), Palette.GOLD_BRIGHT, 3, 14, 40, 20)
	ch_h.shadow_color = Color(0.95, 0.80, 0.45, 0.30)
	ch_h.shadow_size = 16
	_button_styles(t, "ChoiceButton", ch_n, ch_h, ch_h, ch_n)
	t.set_font_size("font_size", "ChoiceButton", 30)

	# Ô menu lớn ở sảnh (Cốt truyện, Triệu hồi...)
	t.set_type_variation("MenuTile", "Button")
	var tile_n := chamfer_box(Color(0.07, 0.10, 0.22, 0.80), Color(0.79, 0.64, 0.36, 0.7), 2, 18, 28, 20)
	var tile_h := chamfer_box(Color(0.13, 0.17, 0.34, 0.92), Palette.GOLD_BRIGHT, 3, 18, 28, 20)
	tile_h.shadow_color = Color(0.43, 0.89, 1.0, 0.25)
	tile_h.shadow_size = 18
	var tile_p := chamfer_box(Color(0.04, 0.06, 0.14, 0.95), Palette.GOLD_BRIGHT, 3, 18, 28, 20)
	_button_styles(t, "MenuTile", tile_n, tile_h, tile_p, tile_n)
	t.set_font("font", "MenuTile", f_bold)
	t.set_font_size("font_size", "MenuTile", 34)
	t.set_constant("icon_max_width", "MenuTile", 64)

	# ---------- Panel ----------
	t.set_stylebox("panel", "Panel", chamfer_box(Palette.PANEL, Palette.GOLD_DARK, 2, 14))
	t.set_stylebox("panel", "PanelContainer", chamfer_box(Palette.PANEL, Palette.GOLD_DARK, 2, 14, 28, 24))

	t.set_type_variation("GlassPanel", "PanelContainer")
	var glass := chamfer_box(Palette.PANEL, Palette.GOLD, 2, 18, 32, 28)
	glass.shadow_color = Palette.SHADOW
	glass.shadow_size = 24
	t.set_stylebox("panel", "GlassPanel", glass)

	t.set_type_variation("DialoguePanel", "PanelContainer")
	var dlg := chamfer_box(Color(0.03, 0.05, 0.12, 0.86), Palette.GOLD, 2, 22, 64, 36)
	dlg.border_width_left = 0
	dlg.border_width_right = 0
	dlg.border_width_bottom = 0
	t.set_stylebox("panel", "DialoguePanel", dlg)

	t.set_type_variation("NamePlate", "PanelContainer")
	var plate := chamfer_box(Palette.GOLD, Palette.GOLD_BRIGHT, 2, 10, 32, 6)
	t.set_stylebox("panel", "NamePlate", plate)

	t.set_type_variation("TopBar", "PanelContainer")
	var bar := chamfer_box(Color(0.04, 0.06, 0.13, 0.70), Color.TRANSPARENT, 0, 0, 24, 8)
	t.set_stylebox("panel", "TopBar", bar)

	t.set_type_variation("CurrencyPill", "PanelContainer")
	t.set_stylebox("panel", "CurrencyPill",
		chamfer_box(Color(0.03, 0.05, 0.10, 0.80), Palette.GOLD_DARK, 2, 20, 14, 6))

	t.set_type_variation("StatusPanel", "PanelContainer")
	var status := chamfer_box(Palette.PANEL_SOLID, Palette.GOLD_DARK, 2, 14, 24, 16)
	status.shadow_color = Palette.SHADOW
	status.shadow_size = 16
	t.set_stylebox("panel", "StatusPanel", status)

	# ---------- ProgressBar ----------
	var pb_bg := chamfer_box(Color(0.02, 0.03, 0.08, 0.9), Palette.GOLD_DARK, 1, 4, 0, 0)
	var pb_fill := chamfer_box(Palette.AETHER, Color.TRANSPARENT, 0, 4, 0, 0)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_color("font_color", "ProgressBar", Palette.TEXT)
	t.set_font_size("font_size", "ProgressBar", 18)

	# ---------- Slider ----------
	var sl := StyleBoxFlat.new()
	sl.bg_color = Color(0.02, 0.03, 0.08, 0.9)
	sl.set_corner_radius_all(4)
	sl.content_margin_top = 6
	sl.content_margin_bottom = 6
	var sl_fill := sl.duplicate() as StyleBoxFlat
	sl_fill.bg_color = Palette.GOLD
	t.set_stylebox("slider", "HSlider", sl)
	t.set_stylebox("grabber_area", "HSlider", sl_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)
	t.set_icon("grabber", "HSlider", _diamond_icon(36, Palette.GOLD_BRIGHT))
	t.set_icon("grabber_highlight", "HSlider", _diamond_icon(40, Color.WHITE))

	# ---------- Scroll / RichText ----------
	t.set_font("normal_font", "RichTextLabel", f_regular)
	t.set_font("bold_font", "RichTextLabel", f_bold)
	t.set_font_size("normal_font_size", "RichTextLabel", 32)
	t.set_font_size("bold_font_size", "RichTextLabel", 32)
	t.set_color("default_color", "RichTextLabel", Palette.TEXT)
	t.set_constant("line_separation", "RichTextLabel", 8)
	var thin := StyleBoxFlat.new()
	thin.bg_color = Palette.GOLD_DARK
	thin.set_corner_radius_all(3)
	thin.content_margin_left = 3
	thin.content_margin_right = 3
	var thin_track := StyleBoxEmpty.new()
	t.set_stylebox("scroll", "VScrollBar", thin_track)
	t.set_stylebox("grabber", "VScrollBar", thin)
	t.set_stylebox("grabber_highlight", "VScrollBar", thin)
	t.set_stylebox("grabber_pressed", "VScrollBar", thin)

	# ---------- CheckButton / OptionButton ----------
	t.set_stylebox("normal", "OptionButton", ghost_n)
	t.set_stylebox("hover", "OptionButton", ghost_h)
	t.set_stylebox("pressed", "OptionButton", ghost_p)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())

	# ---------- Separator ----------
	var sep := StyleBoxLine.new()
	sep.color = Color(0.79, 0.64, 0.36, 0.5)
	sep.thickness = 2
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 16)

	return t


static func _label_variation(t: Theme, name: String, font: Font, size: int, color: Color) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)


static func _button_styles(t: Theme, type: String, n: StyleBox, h: StyleBox, p: StyleBox, d: StyleBox) -> void:
	t.set_stylebox("normal", type, n)
	t.set_stylebox("hover", type, h)
	t.set_stylebox("pressed", type, p)
	t.set_stylebox("hover_pressed", type, p)
	t.set_stylebox("disabled", type, d)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


static func _diamond_icon(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size / 2.0
	for y in size:
		for x in size:
			var d := absf(x + 0.5 - c) + absf(y + 0.5 - c)
			var a := clampf(c - 1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(color, a))
	return ImageTexture.create_from_image(img)
