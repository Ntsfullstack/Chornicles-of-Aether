extends RefCounted
## Popup "Thú Đồng Hành" (bản 2.3): lưới thú bên trái, chi tiết + cho ăn bên phải. Chọn món nào vẽ lại ngay.
## Không class_name: preload("res://prototype/ui/pets_popup.gd").open(game, id := "")
## `game` cần popup_layer, char_stats, daily, pets (prototype/world/pets.gd).

const Pets := preload("res://prototype/rpg/pets_db.gd")
const GRID_COLUMNS := 4
const CARD := Vector2(196, 206)
const DETAIL_W := 620.0
const MAX_FOODS := 5
const HEART := Color("#E0566A")


static func open(game: Node, id: String = "") -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Thú Đồng Hành", 1560)
	popup.name = "PetsPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 22)
	popup.body.add_child(row)
	var start: String = id
	if start.is_empty():
		start = Pets.active() if not Pets.active().is_empty() else (Pets.ids()[0] if not Pets.ids().is_empty() else "")
	popup.add_action("Đóng", Callable(), true)
	_fill(game, popup, start)
	return popup


static func _fill(game: Node, popup: ModalPopup, chosen: String) -> void:
	var row: Node = popup.body.get_node("Row")
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	popup.set_meta("chosen", chosen)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	row.add_child(left)
	var mine: int = Pets.ids().filter(func(id: String) -> bool: return Pets.owns(id)).size()
	var count := _label(Loc.t("Đã kết bạn %d/%d · mỗi lần một con đi cùng") % [mine, Pets.ids().size()], 21, CozyTheme.INK_SOFT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(count)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	left.add_child(grid)
	for id: String in Pets.ids():
		grid.add_child(_card(game, popup, id, id == chosen))
	var detail := PanelContainer.new()
	detail.name = "Detail"
	detail.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 20))
	detail.custom_minimum_size = Vector2(DETAIL_W, 640)
	row.add_child(detail)
	if not chosen.is_empty():
		detail.add_child(_detail(game, popup, chosen))


static func _card(game: Node, popup: ModalPopup, id: String, selected: bool) -> Button:
	var owned: bool = Pets.owns(id)
	var card := Button.new()
	card.name = "Pet_" + id
	card.custom_minimum_size = CARD
	var frame: StyleBoxFlat = CozyTheme.slot_box(HEART if owned else CozyTheme.WOOD, selected)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(state, frame)
	card.pressed.connect(func() -> void: _fill(game, popup, id))
	var picture := _portrait(id, owned)
	picture.position = Vector2(28, 8)
	picture.size = Vector2(140, 140)
	card.add_child(picture)
	var title := _label(Loc.t(str(Pets.def_of(id)["name"])) if owned else "???", 21, CozyTheme.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.position = Vector2(6, 144)
	title.size = Vector2(CARD.x - 12, 30)
	card.add_child(title)
	var under: String = Loc.t("Độ thân %d") % Pets.level(id) if owned else Loc.t(_region_name(game, id))
	if Pets.active() == id:
		under = "♥ " + Loc.t("Đang đi cùng")
	var state_line := _label(under, 17, HEART.darkened(0.2) if Pets.active() == id else CozyTheme.INK_SOFT)
	state_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	state_line.position = Vector2(6, 173)
	state_line.size = Vector2(CARD.x - 12, 26)
	card.add_child(state_line)
	return card


static func _detail(game: Node, popup: ModalPopup, id: String) -> Control:
	var owned: bool = Pets.owns(id)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	column.add_child(head)
	var picture := _portrait(id, owned)
	picture.custom_minimum_size = Vector2(190, 190)
	head.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	words.add_child(_label(Loc.t(str(Pets.def_of(id)["name"])) if owned else "???", 36, CozyTheme.INK, true))
	words.add_child(_wrap(Loc.t(str(Pets.def_of(id)["desc"])) if owned else Loc.t("Có dấu chân lạ ở %s.") % Loc.t(_region_name(game, id)), 20, CozyTheme.INK_SOFT))
	var food: ItemData = ItemDB.get_item(str(Pets.def_of(id)["food"]))
	words.add_child(_wrap(Loc.t("Thích ăn: %s") % Loc.t(food.item_name), 20, CozyTheme.AMBER))

	var level: int = Pets.level(id)
	var perk := VBoxContainer.new()
	perk.add_theme_constant_override("separation", 2)
	column.add_child(perk)
	perk.add_child(_label(Loc.t("Tài lẻ") + " · " + Loc.t(Pets.perk_name(id)), 24, CozyTheme.INK, true))
	perk.add_child(_wrap(Pets.perk_text(id, level), 21, CozyTheme.GOOD))
	if level < Pets.max_level():
		perk.add_child(_wrap(Loc.t("Độ thân %d") % Pets.max_level() + ": " + Pets.perk_text(id, Pets.max_level()), 18, CozyTheme.INK_SOFT))

	if not owned:
		var need: int = Pets.need_of(id)
		var how: String = Loc.t("Tìm nó và cho ăn %d lần để kết bạn (%d/%d).") % [need, Pets.tamed(id), need] if need > 0 \
			else Loc.t("Lại gần và làm quen là được.")
		column.add_child(_wrap(how, 22, CozyTheme.INK))
		return column

	var step: Vector2i = Pets.progress(id)
	var full: bool = level >= Pets.max_level()
	var bond := HBoxContainer.new()
	bond.add_theme_constant_override("separation", 14)
	column.add_child(bond)
	bond.add_child(_label("♥ " + Loc.t("Độ thân %d") % level, 24, HEART.darkened(0.15), true))
	var bar := ProgressBar.new()
	bar.name = "Bond"
	bar.max_value = step.y
	bar.value = step.x
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(230, 26)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bond.add_child(bar)
	bond.add_child(_label(Loc.t("Tối đa") if full else "%d/%d" % [step.x, step.y], 20, CozyTheme.INK_SOFT))

	if not full:
		var left: int = Pets.feeds_left(id, game.daily.today())
		column.add_child(_label(Loc.t("Cho ăn hôm nay: còn %d lượt") % left, 20, CozyTheme.INK))
		column.add_child(_foods(game, popup, id, left))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var walk := Button.new()
	walk.name = "Walk"
	var with_me: bool = Pets.active() == id
	walk.text = "Cho nghỉ" if with_me else "Đi cùng"
	walk.theme_type_variation = &"GhostButton" if with_me else &"PrimaryButton"
	walk.custom_minimum_size = Vector2(280, 66)
	walk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	walk.pressed.connect(func() -> void:
		Pets.set_active("" if with_me else id)
		game.pets.sync()
		Sfx.ui(&"ui_open")
		_fill(game, popup, id))
	column.add_child(walk)
	return column


## Món đang có trong túi, món thích đứng đầu rồi tới món nhiều nhất.
static func foods_in_bag(stats: CharacterStats, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in stats.inventory:
		if Pets.is_food(entry.item.id):
			out.append({"item": entry.item, "count": int(entry.count), "value": Pets.feed_value(id, entry.item.id)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["value"] > b["value"] if a["value"] != b["value"] else a["count"] > b["count"])
	return out.slice(0, MAX_FOODS)


static func _foods(game: Node, popup: ModalPopup, id: String, left: int) -> Control:
	var foods: Array[Dictionary] = foods_in_bag(game.char_stats, id)
	if foods.is_empty():
		return _wrap(Loc.t("Trong túi chưa có món ăn nào. Hái ở nông trại, câu cá hoặc mua ở quán làng."), 19, CozyTheme.BAD)
	var row := HBoxContainer.new()
	row.name = "Foods"
	row.add_theme_constant_override("separation", 10)
	for food: Dictionary in foods:
		var item: ItemData = food["item"]
		var b := Button.new()
		b.name = "Food_" + item.id
		b.custom_minimum_size = Vector2(106, 122)
		b.disabled = left <= 0
		b.tooltip_text = item.item_name
		var loved: bool = int(food["value"]) > 1
		var frame: StyleBoxFlat = CozyTheme.slot_box(HEART if loved else CozyTheme.WOOD, loved)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, frame)
		var picture: ItemPortrait = ItemPortrait.make(item, 72)
		picture.position = Vector2(17, 8)
		picture.size = Vector2(72, 72)
		b.add_child(picture)
		var amount := _label("×%d" % int(food["count"]), 17, CozyTheme.INK, true)
		amount.position = Vector2(66, 62)
		b.add_child(amount)
		var gain := _label("+%d ♥" % int(food["value"]), 19, HEART.darkened(0.15), true)
		gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gain.position = Vector2(0, 88)
		gain.size = Vector2(106, 26)
		b.add_child(gain)
		if left <= 0:
			b.modulate = Color(1, 1, 1, 0.5)
		b.pressed.connect(func() -> void:
			var before: int = Pets.level(id)
			if Pets.feed(id, item.id, game.char_stats, game.daily.today()) <= 0:
				return
			Sfx.ui(&"item_pickup")
			if game.pets.companion != null and game.pets.companion.id == id:
				game.pets.companion.eat()
			if Pets.level(id) > before:
				game._show_progress_banner(Loc.t("%s · Độ thân %d") % [Loc.t(str(Pets.def_of(id)["name"])), Pets.level(id)])
			game._pets_changed()
			game._queue_save()
			_fill(game, popup, id))
		row.add_child(b)
	return row


static func _portrait(id: String, owned: bool) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load(Pets.PORTRAIT % id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not owned:
		picture.self_modulate = Color(0.16, 0.11, 0.08, 0.55)  # bóng đen: chưa gặp
	return picture


static func _region_name(game: Node, id: String) -> String:
	return game.world_data.region_name(str(Pets.def_of(id)["region"]))


static func _label(text: String, size: int, color: Color, display: bool = false) -> Label:
	var label := CozyTheme.label_style(Label.new(), size, color, display, 0)
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _wrap(text: String, size: int, color: Color) -> Label:
	var label := _label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
