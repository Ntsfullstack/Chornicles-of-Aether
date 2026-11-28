extends Control
## Sảnh chính kiểu gacha RPG: thanh tài nguyên, nhân vật trưng bày, menu chức năng.

const LEFT_MENU := [
	["event", "Sự kiện"],
	["quest", "Nhiệm vụ"],
	["mail", "Hộp thư"],
	["book", "Cẩm nang"],
]

@onready var showcase: CharacterPortrait = %Showcase
@onready var bubble: PanelContainer = %Bubble

var _currency_labels := {}
var _bubble_tw: Tween
var _showcase_id := "lyra"


func _ready() -> void:
	_build_top_bar()
	_build_left_rail()
	_build_right_col()
	_build_bottom()
	_build_showcase_tag()
	showcase.gui_input.connect(_on_showcase_input)
	GameState.currency_changed.connect(_on_currency_changed)
	_intro()


# ---------------- Top bar ----------------
func _build_top_bar() -> void:
	var bar: HBoxContainer = %TopBar
	var p: Dictionary = GameState.data.player

	# Thẻ người chơi
	var card := PanelContainer.new()
	card.theme_type_variation = &"CurrencyPill"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var avatar := PanelContainer.new()
	avatar.theme_type_variation = &"GlassPanel"
	avatar.add_theme_stylebox_override("panel", ThemeBuilder.chamfer_box(Palette.PANEL_LIGHT, Palette.GOLD, 2, 30, 8, 8))
	avatar.add_child(VectorIcon.make("star", 52))
	row.add_child(avatar)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var name_row := HBoxContainer.new()
	var lv := Label.new()
	lv.theme_type_variation = &"GoldLabel"
	lv.text = "Lv.%d" % p.level
	name_row.add_child(lv)
	var nm := Label.new()
	nm.text = "  " + p.name
	name_row.add_child(nm)
	info.add_child(name_row)
	var exp_bar := ProgressBar.new()
	exp_bar.custom_minimum_size = Vector2(240, 12)
	exp_bar.show_percentage = false
	exp_bar.max_value = GameState.exp_to_next(p.level)
	exp_bar.value = p.exp
	info.add_child(exp_bar)
	bar.add_child(card)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)

	for kind in [["stamina", "stamina"], ["coin", "gold"], ["gem", "crystal"]]:
		bar.add_child(_currency_pill(kind[0], kind[1]))

	bar.add_child(_icon_button("mail", func(): Router.toast("Không có thư mới")))
	bar.add_child(_icon_button("gear", func(): SettingsPanel.open(self)))


func _currency_pill(icon: String, kind: String) -> Control:
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"CurrencyPill"
	pill.custom_minimum_size.x = 230
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pill.add_child(row)
	row.add_child(VectorIcon.make(icon, 38))
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 26)
	row.add_child(l)
	_currency_labels[kind] = l
	_set_currency_text(kind)
	var plus := _icon_button("plus", func(): Router.toast("Cửa hàng sắp mở"), 36)
	row.add_child(plus)
	return pill


func _set_currency_text(kind: String) -> void:
	var v := GameState.get_currency(kind)
	_currency_labels[kind].text = ("%d/120" % v) if kind == "stamina" else _fmt(v)


func _on_currency_changed(kind: String, _v: int) -> void:
	if _currency_labels.has(kind):
		_set_currency_text(kind)


func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


# ---------------- Left rail ----------------
func _build_left_rail() -> void:
	var rail: VBoxContainer = %LeftRail
	for item in LEFT_MENU:
		var b := Button.new()
		b.theme_type_variation = &"IconButton"
		b.custom_minimum_size = Vector2(112, 112)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 4)
		var ic := VectorIcon.make(item[0], 48)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		var l := Label.new()
		l.text = item[1]
		l.add_theme_font_size_override("font_size", 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		b.add_child(col)
		var label_text: String = item[1]
		b.pressed.connect(func(): Router.toast("%s — đang phát triển" % label_text))
		rail.add_child(b)
	# Chấm đỏ thông báo trên "Nhiệm vụ"
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", ThemeBuilder.chamfer_box(Palette.DANGER, Color.WHITE, 2, 9, 0, 0))
	dot.custom_minimum_size = Vector2(18, 18)
	dot.position = Vector2(88, 6)
	dot.size = Vector2(18, 18)
	rail.get_child(1).add_child(dot)


# ---------------- Right column ----------------
func _build_right_col() -> void:
	var col: VBoxContainer = %RightCol

	# Ô lớn: Cốt truyện
	var story := _menu_tile("book", "Cốt Truyện", _next_chapter_hint(), Vector2(0, 250), true)
	story.pressed.connect(func(): Router.go("chapters"))
	col.add_child(story)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	col.add_child(grid)
	for t in [["summon", "Triệu Hồi", "Biểu ngữ giới hạn"], ["sword", "Đội Hình", "4 / 4 thành viên"],
			["bag", "Túi Đồ", "Vật phẩm & trang bị"], ["shop", "Cửa Hàng", "Ưu đãi hằng ngày"]]:
		var tile := _menu_tile(t[0], t[1], t[2], Vector2(331, 150))
		var label_text: String = t[1]
		tile.pressed.connect(func(): Router.toast("%s — đang phát triển" % label_text))
		grid.add_child(tile)


func _next_chapter_hint() -> String:
	for c in GameData.chapters():
		if GameState.is_chapter_unlocked(c.id) and not GameState.is_chapter_cleared(c.id):
			return "Chương %d · %s" % [c.number, c.title]
	return "Ôn lại những chương đã qua"


func _menu_tile(icon: String, title: String, sub: String, min_size: Vector2, hero := false) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"MenuTile"
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 28 if side in ["left", "right"] else 18)
	b.add_child(m)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	m.add_child(row)
	var ic := VectorIcon.make(icon, 92 if hero else 56)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var txt := VBoxContainer.new()
	txt.alignment = BoxContainer.ALIGNMENT_CENTER
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(txt)
	var t := Label.new()
	t.text = title
	t.theme_type_variation = &"HeaderLabel"
	t.add_theme_font_size_override("font_size", 56 if hero else 34)
	txt.add_child(t)
	var s := Label.new()
	s.text = sub
	s.theme_type_variation = &"GoldLabel" if hero else &"MutedLabel"
	s.add_theme_font_size_override("font_size", 26 if hero else 20)
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	txt.add_child(s)
	if hero:
		var go := Label.new()
		go.text = "Tiếp tục  ›"
		go.theme_type_variation = &"MutedLabel"
		go.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(go)
	return b


# ---------------- Bottom ----------------
func _build_bottom() -> void:
	var bottom: HBoxContainer = %Bottom
	var news := PanelContainer.new()
	news.theme_type_variation = &"CurrencyPill"
	news.custom_minimum_size.x = 760
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	news.add_child(row)
	row.add_child(VectorIcon.make("event", 32))
	var l := Label.new()
	l.text = "Sự kiện: Lễ Hội Đèn Trời — đăng nhập 7 ngày nhận 1 lượt triệu hồi SSR"
	l.add_theme_font_size_override("font_size", 22)
	row.add_child(l)
	bottom.add_child(news)


func _build_showcase_tag() -> void:
	var tag: VBoxContainer = %ShowcaseTag
	var c := GameData.character(_showcase_id)
	var rarity := Label.new()
	rarity.text = c.get("rarity", "R")
	rarity.add_theme_color_override("font_color", Palette.RARITY.get(c.get("rarity", "R"), Palette.TEXT))
	rarity.add_theme_font_override("font", ThemeBuilder.display_font(900))
	rarity.add_theme_font_size_override("font_size", 40)
	tag.add_child(rarity)
	var nm := Label.new()
	nm.text = c.name
	nm.theme_type_variation = &"TitleLabel"
	nm.add_theme_font_size_override("font_size", 84)
	tag.add_child(nm)
	var tl := Label.new()
	tl.text = c.title
	tl.theme_type_variation = &"GoldLabel"
	tag.add_child(tl)
	showcase.tint = Color(c.color)


# ---------------- Interaction ----------------
func _on_showcase_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var lines: Array = GameData.character(_showcase_id).get("lines", [])
		if lines.is_empty():
			return
		_say(lines.pick_random())


func _say(text: String) -> void:
	var l: Label = bubble.get_node("Text")
	l.text = text
	bubble.visible = true
	bubble.modulate.a = 0.0
	if _bubble_tw:
		_bubble_tw.kill()
	_bubble_tw = create_tween()
	_bubble_tw.tween_property(bubble, "modulate:a", 1.0, 0.2)
	_bubble_tw.tween_interval(2.6)
	_bubble_tw.tween_property(bubble, "modulate:a", 0.0, 0.4)
	_bubble_tw.tween_callback(bubble.hide)


func _intro() -> void:
	var right: Control = %RightCol
	right.modulate.a = 0.0
	showcase.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(right, "modulate:a", 1.0, 0.5).set_delay(0.15)
	tw.tween_property(showcase, "modulate:a", 1.0, 0.7)


func _icon_button(icon: String, cb: Callable, px := 64) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"IconButton"
	b.custom_minimum_size = Vector2(px, px)
	var ic := VectorIcon.make(icon, int(px * 0.6))
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	b.pressed.connect(cb)
	return b
