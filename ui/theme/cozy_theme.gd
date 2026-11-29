class_name CozyTheme
## Theme phong cách "gỗ + giấy da" khớp thế giới KayKit (chibi, khối mập, màu ấm).
## Asset: Kenney UI Pack RPG / UI Pack 2.0 / Mobile Controls (CC0) — res://assets/ui/cozy/
## Font: Baloo 2 (tiêu đề, nút, số) + Nunito (chữ thường) — OFL, đủ dấu tiếng Việt.
##
## Giữ NGUYÊN tên các type variation của theme cũ (PrimaryButton, GhostButton, IconButton,
## ChoiceButton, MenuTile, GlassPanel, DialoguePanel, NamePlate, CurrencyPill,
## TitleLabel, HeaderLabel, MutedLabel, GoldLabel, NameLabel) để code hiện có tự đổi giao diện.

const DIR := "res://assets/ui/cozy/"

# ---- Màu ----
const INK := Color("#4A2E17")        # chữ trên giấy da
const INK_SOFT := Color("#7A5A3A")   # chữ phụ trên giấy da
const WOOD := Color("#8B5A2B")
const WOOD_DARK := Color("#5A3519")
const OUTLINE := Color("#3B2314")    # viền chữ / viền nút
const CREAM := Color("#FFF4DC")      # chữ trên nền gỗ / trên cảnh
const PARCHMENT := Color("#E9D7AE")
const AMBER := Color("#C8741F")      # nhấn (giá, tiêu đề phụ)
const GOOD := Color("#3E8E3A")       # tăng chỉ số / đủ nguyên liệu (đọc được trên giấy da)
const BAD := Color("#B8352E")
const RARITY := {"R": Color("#2F7FC4"), "SR": Color("#8A4FD0"), "SSR": Color("#D0901C"), "UR": Color("#BC5A37")}

const FONT_DISPLAY := "res://assets/fonts/Baloo2.ttf"
const FONT_BODY := "res://assets/fonts/Nunito.ttf"

static var _theme: Theme
static var _fonts := {}
static var _tex := {}


static func get_theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(DIR + name + ".png")
	return _tex[name]


## Font biến thiên theo độ đậm (Baloo 2: 400–800, Nunito: 200–1000).
static func font(display: bool, weight: int) -> FontVariation:
	var key := "%s%d" % [display, weight]
	if not _fonts.has(key):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_DISPLAY if display else FONT_BODY)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[key] = fv
	return _fonts[key]


## StyleBox 9-slice từ texture Kenney. margin = phần góc giữ nguyên, pad = lề nội dung.
static func box(name: String, margin: Vector4 = Vector4(24, 24, 24, 24), pad: Vector4 = Vector4(22, 18, 22, 18)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(name)
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


## Các khung dùng nhiều (gọi trực tiếp từ code menu).
static func wood_panel(pad := 26) -> StyleBoxTexture:
	return box("panel_brown", Vector4(26, 26, 26, 26), Vector4(pad, pad, pad, pad))

static func parchment_panel(pad := 24) -> StyleBoxTexture:
	return box("panel_beige", Vector4(26, 26, 26, 26), Vector4(pad, pad, pad, pad))

static func inset_panel(light := true, pad := 18) -> StyleBoxTexture:
	return box("panelInset_beigeLight" if light else "panelInset_beige", Vector4(22, 22, 22, 22), Vector4(pad, pad, pad, pad))

static func dark_inset(pad := 14) -> StyleBoxTexture:
	return box("panelInset_brown", Vector4(22, 22, 22, 22), Vector4(pad, pad, pad, pad))

static func bar_box(color: String) -> StyleBoxTexture:
	return box("bar_" + color, Vector4(18, 0, 18, 0), Vector4(0, 0, 0, 0))


## Ô vật phẩm: lõi giấy da sáng + viền màu độ hiếm (viền vẽ thêm bằng StyleBoxFlat bo tròn).
static func slot_box(rarity_color: Color, selected := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#F3E5C3")
	sb.border_color = rarity_color
	sb.set_border_width_all(6 if selected else 4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.23, 0.14, 0.08, 0.45)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 5)
	if selected:
		sb.shadow_color = Color(rarity_color, 0.55)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2.ZERO
	sb.set_content_margin_all(8)
	return sb


static func label_style(l: Label, size: int, color: Color, display := true, outline := 0) -> Label:
	l.add_theme_font_override("font", font(display, 800 if display else 700))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", OUTLINE)
	return l


static func element_pill(element: String, font_size: int) -> Control:
	var pill := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Elements.color(element)
	style.border_color = OUTLINE
	style.set_border_width_all(2)
	style.set_corner_radius_all(font_size + 4)
	style.content_margin_left = font_size * 0.55
	style.content_margin_right = font_size * 0.55
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = Elements.display_name(element)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", OUTLINE)
	pill.add_child(label)
	return pill


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font(false, 700)
	t.default_font_size = 26

	# ---------- Label ----------
	t.set_color("font_color", "Label", INK)
	t.set_constant("line_spacing", "Label", 2)
	_label(t, "TitleLabel", font(true, 800), 96, CREAM, 14)
	_label(t, "HeaderLabel", font(true, 800), 40, WOOD_DARK, 0)
	_label(t, "MutedLabel", font(false, 600), 22, INK_SOFT, 0)
	_label(t, "GoldLabel", font(true, 700), 28, AMBER, 0)
	_label(t, "NameLabel", font(true, 800), 32, CREAM, 8)

	# ---------- Button ----------
	var btn_m := Vector4(24, 20, 24, 28)
	var btn_p := Vector4(28, 12, 28, 18)
	_buttons(t, "Button", box("buttonLong_beige", btn_m, btn_p), box("buttonLong_beige_pressed", btn_m, btn_p + Vector4(0, 4, 0, -4)), box("buttonLong_grey", btn_m, btn_p))
	t.set_font("font", "Button", font(true, 700))
	t.set_font_size("font_size", "Button", 28)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	t.set_type_variation("GhostButton", "Button")

	t.set_type_variation("PrimaryButton", "Button")
	var y_m := Vector4(26, 22, 26, 32)
	var y_p := Vector4(30, 14, 30, 22)
	_buttons(t, "PrimaryButton", box("btn_yellow", y_m, y_p), box("btn_yellow_pressed", Vector4(26, 22, 26, 22), y_p + Vector4(0, 6, 0, -6)), box("btn_disabled", y_m, y_p))
	t.set_font("font", "PrimaryButton", font(true, 800))
	t.set_font_size("font_size", "PrimaryButton", 30)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "PrimaryButton", OUTLINE)

	t.set_type_variation("IconButton", "Button")
	var s_m := Vector4(20, 20, 20, 28)
	_buttons(t, "IconButton", box("buttonSquare_brown", s_m, Vector4(10, 8, 10, 14)), box("buttonSquare_brown_pressed", Vector4(20, 20, 20, 20), Vector4(10, 12, 10, 10)), box("buttonSquare_grey", s_m, Vector4(10, 8, 10, 14)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "IconButton", CREAM)
	t.set_font_size("font_size", "IconButton", 22)

	t.set_type_variation("ChoiceButton", "Button")
	_buttons(t, "ChoiceButton", box("buttonLong_beige", btn_m, Vector4(40, 18, 40, 24)), box("buttonLong_beige_pressed", btn_m, Vector4(40, 22, 40, 20)), box("buttonLong_grey", btn_m, btn_p))
	t.set_font_size("font_size", "ChoiceButton", 30)

	t.set_type_variation("MenuTile", "Button")
	_buttons(t, "MenuTile", parchment_panel(24), inset_panel(true, 24), inset_panel(false, 24))

	# ---------- Panel ----------
	t.set_stylebox("panel", "Panel", parchment_panel())
	t.set_stylebox("panel", "PanelContainer", parchment_panel())
	t.set_type_variation("GlassPanel", "PanelContainer")
	t.set_stylebox("panel", "GlassPanel", parchment_panel(30))
	t.set_type_variation("DialoguePanel", "PanelContainer")
	t.set_stylebox("panel", "DialoguePanel", inset_panel(true, 22))
	t.set_type_variation("NamePlate", "PanelContainer")
	t.set_stylebox("panel", "NamePlate", box("buttonLong_brown", btn_m, Vector4(28, 6, 28, 14)))
	t.set_type_variation("CurrencyPill", "PanelContainer")
	t.set_stylebox("panel", "CurrencyPill", dark_inset(12))
	t.set_type_variation("TopBar", "PanelContainer")
	t.set_stylebox("panel", "TopBar", wood_panel(14))

	# ---------- ProgressBar ----------
	t.set_stylebox("background", "ProgressBar", bar_box("back"))
	t.set_stylebox("fill", "ProgressBar", bar_box("yellow"))
	t.set_color("font_color", "ProgressBar", CREAM)
	t.set_font_size("font_size", "ProgressBar", 16)

	# ---------- Slider / Separator / Scroll ----------
	t.set_stylebox("slider", "HSlider", bar_box("back"))
	t.set_stylebox("grabber_area", "HSlider", bar_box("yellow"))
	t.set_stylebox("grabber_area_highlight", "HSlider", bar_box("yellow"))
	var sep := StyleBoxLine.new()
	sep.color = Color(WOOD, 0.6)
	sep.thickness = 3
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 18)
	var grab := StyleBoxFlat.new()
	grab.bg_color = WOOD
	grab.set_corner_radius_all(6)
	grab.content_margin_left = 5
	grab.content_margin_right = 5
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, "VScrollBar", grab)

	# ---------- RichText ----------
	t.set_font("normal_font", "RichTextLabel", font(false, 700))
	t.set_font("bold_font", "RichTextLabel", font(true, 800))
	t.set_font_size("normal_font_size", "RichTextLabel", 30)
	t.set_font_size("bold_font_size", "RichTextLabel", 30)
	t.set_color("default_color", "RichTextLabel", INK)
	return t


static func _label(t: Theme, name: String, f: Font, size: int, color: Color, outline: int) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, f)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)
	if outline > 0:
		t.set_constant("outline_size", name, outline)
		t.set_color("font_outline_color", name, OUTLINE)


static func _buttons(t: Theme, type: String, normal: StyleBox, pressed: StyleBox, disabled: StyleBox) -> void:
	t.set_stylebox("normal", type, normal)
	t.set_stylebox("hover", type, normal)
	t.set_stylebox("pressed", type, pressed)
	t.set_stylebox("hover_pressed", type, pressed)
	t.set_stylebox("disabled", type, disabled)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
