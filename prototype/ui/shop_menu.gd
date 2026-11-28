class_name ShopMenu
extends Control
## Cửa hàng (Mua / Bán) và Lò rèn (cường hoá trang bị +1 → +5).

signal closed

## [id vật phẩm, giá mua]
const STOCK := [
	["stone_heal", 30], ["jar_mana", 30], ["axe_terracotta", 120],
	["lantern_star", 150], ["compass_aether", 380], ["armor_bone", 520],
]
const ORE_NAMES := {"ore_iron": "Quặng Sắt", "ore_copper": "Quặng Đồng", "ore_silver": "Quặng Bạc", "ore_gold": "Quặng Vàng"}

var stats: CharacterStats
var mode := "shop"   # shop | forge
var _tab := 0        # shop: 0 Mua, 1 Bán
var _selected: Dictionary = {}
var _content: Control
var _gold_label: Label
var _toast: Label
var _title := ""
var _npc_line := ""


static func open(host: Node, character_stats: CharacterStats, menu_mode: String) -> ShopMenu:
	var m := ShopMenu.new()
	m.stats = character_stats
	m.mode = menu_mode
	host.add_child(m)
	m._build()
	return m


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title = "Cửa Hàng Của Bram" if mode == "shop" else "Lò Rèn Của Thợ Hagan"
	_npc_line = "\"Hàng tốt, giá phải chăng. Bán gì ta cũng mua!\"" if mode == "shop" else "\"Đưa quặng đây, ta làm lưỡi kiếm của ngươi sắc gấp đôi.\""
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.06, 0.03, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 90 if side in ["left", "right"] else 50)
	add_child(margin)
	_toast = Label.new()
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.theme_type_variation = &"GoldLabel"
	_toast.add_theme_stylebox_override("normal", CozyTheme.dark_inset(16))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_left = -180.0
	_toast.offset_right = 180.0
	_toast.offset_top = -110.0
	_toast.offset_bottom = -38.0
	add_child(_toast)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(18))  # khung gỗ ngoài
	margin.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	var paper := PanelContainer.new()  # lõi giấy da
	paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(26))
	panel.add_child(paper)
	paper.add_child(root)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var t := Label.new()
	t.text = _title
	t.theme_type_variation = &"HeaderLabel"
	titles.add_child(t)
	var line := Label.new()
	line.text = _npc_line
	line.theme_type_variation = &"MutedLabel"
	titles.add_child(line)
	_gold_label = Label.new()
	_gold_label.theme_type_variation = &"GoldLabel"
	_gold_label.add_theme_font_size_override("font_size", 32)
	head.add_child(_gold_label)
	var close := Button.new()
	close.text = "Đóng"
	close.theme_type_variation = &"GhostButton"
	close.custom_minimum_size = Vector2(150, 64)
	close.pressed.connect(func():
		closed.emit()
		queue_free())
	head.add_child(close)
	root.add_child(HSeparator.new())
	_content = MarginContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content)
	stats.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(_content):
		return
	_gold_label.text = "Vàng: %d   " % stats.gold
	for c in _content.get_children():
		c.queue_free()
	if mode == "shop":
		_build_shop()
	else:
		_build_forge()


# ---------------- Cửa hàng ----------------
func _build_shop() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_content.add_child(col)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	col.add_child(tabs)
	for i in 2:
		var b := Button.new()
		b.text = ["Mua", "Bán"][i]
		b.custom_minimum_size = Vector2(180, 60)
		b.theme_type_variation = &"PrimaryButton" if _tab == i else &"GhostButton"
		var idx := i
		b.pressed.connect(func():
			_tab = idx
			_refresh())
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	if _tab == 0:
		for s in STOCK:
			var item := ItemDB.get_item(s[0])
			var price: int = s[1]
			grid.add_child(_row({"item": item, "count": 1, "plus": 0}, "%d vàng" % price, "Mua", stats.gold >= price,
				func():
					stats.buy(item, price)
					_show_toast("Đã mua %s" % item.item_name)))
	else:
		var any := false
		for entry in stats.inventory:
			any = true
			var e: Dictionary = entry
			var label := "%d vàng" % CharacterStats.sell_price(e)
			if int(e.count) > 1:
				label += "  (có %d)" % int(e.count)
			grid.add_child(_row(e, label, "Bán", true, func():
				stats.sell(e)
				_show_toast("Đã bán %s" % e.item.item_name)))
		if not any:
			var l := Label.new()
			l.text = "Túi đồ trống. Đồ đang mặc không bán được."
			l.theme_type_variation = &"MutedLabel"
			grid.add_child(l)


func _row(entry: Dictionary, price_text: String, action: String, enabled: bool, cb: Callable) -> Control:
	var item: ItemData = entry.item
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DialoguePanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(420.0, 142.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	panel.add_child(h)
	h.add_child(_icon(item, 96))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var nm := Label.new()
	nm.text = CharacterStats.entry_name(entry)
	nm.add_theme_color_override("font_color", CozyTheme.RARITY.get(item.rarity, CozyTheme.INK))
	nm.add_theme_font_size_override("font_size", 28)
	info.add_child(nm)
	var sub := Label.new()
	sub.text = "%s · %s" % [item.slot_name(), _stat_summary(entry)]
	sub.theme_type_variation = &"MutedLabel"
	sub.add_theme_font_size_override("font_size", 19)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(sub)
	var price := Label.new()
	price.text = price_text
	price.theme_type_variation = &"GoldLabel"
	info.add_child(price)
	var b := Button.new()
	b.text = action
	b.theme_type_variation = &"PrimaryButton"
	b.custom_minimum_size = Vector2(130, 70)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.pressed.connect(cb)
	h.add_child(b)
	return panel


# ---------------- Lò rèn ----------------
func _build_forge() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	_content.add_child(body)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)
	var hint := Label.new()
	hint.text = "Chọn trang bị để cường hoá. Mỗi cấp: +12% chỉ số và thêm một lượng cố định. Tối đa +5."
	hint.theme_type_variation = &"MutedLabel"
	left.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var entries: Array = []
	for slot in stats.equipped:
		if stats.equipped[slot] != null:
			entries.append([stats.equipped[slot], "Đang mặc"])
	for e in stats.inventory:
		if e.item.category == "equipment":
			entries.append([e, "Trong túi"])
	for pair in entries:
		if _selected.is_empty():
			_selected = pair[0]
		list.add_child(_forge_row(pair[0], pair[1]))
	body.add_child(_forge_detail())


func _forge_row(entry: Dictionary, where: String) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 104)
	b.toggle_mode = true
	b.button_pressed = entry == _selected
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(_icon(entry.item, 80))
	var nm := Label.new()
	nm.text = CharacterStats.entry_name(entry)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_theme_color_override("font_color", CozyTheme.RARITY.get(entry.item.rarity, CozyTheme.INK))
	h.add_child(nm)
	var w := Label.new()
	w.text = where
	w.theme_type_variation = &"MutedLabel"
	h.add_child(w)
	b.pressed.connect(func():
		_selected = entry
		_refresh())
	return b


func _forge_detail() -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DialoguePanel"
	panel.custom_minimum_size = Vector2(600, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	if _selected.is_empty():
		var l := Label.new()
		l.text = "Chưa có trang bị nào."
		l.theme_type_variation = &"MutedLabel"
		col.add_child(l)
		return panel
	var entry := _selected
	var plus := int(entry.get("plus", 0))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	top.add_child(_icon(entry.item, 140))
	var nm := Label.new()
	nm.text = CharacterStats.entry_name(entry) + ("   →   +%d" % (plus + 1) if plus < CharacterStats.MAX_PLUS else "   (Tối đa)")
	nm.theme_type_variation = &"HeaderLabel"
	nm.add_theme_font_size_override("font_size", 32)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	col.add_child(HSeparator.new())
	# Chỉ số trước → sau
	var after := entry.duplicate()
	after.plus = mini(plus + 1, CharacterStats.MAX_PLUS)
	for key in ["hp", "mana", "atk", "armor", "dodge", "crit"]:
		var a := CharacterStats.entry_stat(entry, key)
		if a == 0.0:
			continue
		var b := CharacterStats.entry_stat(after, key)
		var line := Label.new()
		var stat_name: String = {"hp": "HP", "mana": "Mana", "atk": "Tấn công", "armor": "Giáp", "dodge": "Né", "crit": "Chí mạng"}[key]
		var unit := "%" if key in ["dodge", "crit"] else ""
		line.text = "%s   %.1f%s  →  %.1f%s" % [stat_name, a, unit, b, unit]
		if b > a:
			line.add_theme_color_override("font_color", CozyTheme.GOOD)
		col.add_child(line)
	if plus >= CharacterStats.MAX_PLUS:
		return panel
	col.add_child(HSeparator.new())
	var need := Label.new()
	need.text = "CẦN"
	need.theme_type_variation = &"GoldLabel"
	col.add_child(need)
	var cost := CharacterStats.upgrade_cost(entry)
	for k in cost:
		var have := stats.gold if k == "gold" else stats.count_of(k)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		col.add_child(row)
		if k != "gold":
			row.add_child(_icon(ItemDB.get_item(k), 44))
		var l := Label.new()
		l.text = "%s:  %d / %d" % ["Vàng" if k == "gold" else ORE_NAMES.get(k, k), have, int(cost[k])]
		l.add_theme_color_override("font_color", CozyTheme.GOOD if have >= int(cost[k]) else CozyTheme.BAD)
		row.add_child(l)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var forge := Button.new()
	forge.text = "Rèn"
	forge.theme_type_variation = &"PrimaryButton"
	forge.custom_minimum_size.y = 84
	forge.disabled = not stats.can_upgrade(entry)
	forge.pressed.connect(func():
		stats.upgrade(entry)
		_show_toast("Cường hóa thành công  +%d" % int(entry.get("plus", 0))))
	col.add_child(forge)
	return panel


# ---------------- Tiện ích ----------------
func _icon(item: ItemData, px: int) -> Control:
	var bg := PanelContainer.new()
	bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.RARITY.get(item.rarity, CozyTheme.WOOD)))
	var t := TextureRect.new()
	t.texture = item.icon()
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.add_child(t)
	return bg


func _stat_summary(entry: Dictionary) -> String:
	var item: ItemData = entry.item
	if item.category == "consumable":
		return ("Hồi %d HP" % int(item.effect.heal)) if item.effect.has("heal") else ("Hồi %d Mana" % int(item.effect.get("mana", 0)))
	if item.category == "material":
		return "Nguyên liệu rèn"
	var parts: Array[String] = []
	for key in ["atk", "hp", "mana", "armor", "dodge", "crit"]:
		var v := CharacterStats.entry_stat(entry, key)
		if v != 0.0:
			var n: String = {"hp": "HP", "mana": "Mana", "atk": "TC", "armor": "Giáp", "dodge": "Né", "crit": "CM"}[key]
			parts.append("%s %s%s" % [n, ("+" if v > 0 else ""), ("%.1f%%" % v) if key in ["dodge", "crit"] else str(roundi(v))])
	return ", ".join(parts)


func _show_toast(message: String) -> void:
	if _toast == null:
		return
	_toast.text = message
	_toast.visible = true
	_toast.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func(): _toast.visible = false)
