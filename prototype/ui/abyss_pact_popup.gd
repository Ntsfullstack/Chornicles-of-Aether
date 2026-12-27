extends RefCounted
## Popup "Khế Ước Vực Thẳm" (bản 2.5): trái là các trùm + Dấu đã có, phải là điều khoản tự chọn và nút đấu.
## Không class_name: preload("res://prototype/ui/abyss_pact_popup.gd").open(game, pact) với pact = prototype/world/abyss_pact.gd.

const PORTRAIT := "res://assets/ui/bestiary/%s.png"
const CARD := Vector2(148, 200)
const COLUMNS := 4
const RIGHT_W := 800.0
const INK := Color("#5B3FA8")


static func open(game: Node, pact: Node) -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Khế Ước Vực Thẳm", 1560)
	popup.name = "AbyssPactPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 24)
	popup.body.add_child(row)
	popup.add_action("Đóng", Callable(), false)
	popup.add_action("Ký và đấu", func() -> void: pact.start(), true)
	fill(popup, pact)
	return popup


static func fill(popup: ModalPopup, pact: Node) -> void:
	var row: Node = popup.body.get_node("Row")
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	row.add_child(_bosses(popup, pact))
	row.add_child(_terms(popup, pact))


static func _bosses(popup: ModalPopup, pact: Node) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var grid := GridContainer.new()
	grid.name = "Bosses"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for id: String in pact.boss_ids():
		grid.add_child(_card(popup, pact, id))
	var goal: Array = pact.milestones()
	var have: int = pact.total_marks()
	var next: int = int(goal[pact.claimed]["marks"]) if pact.claimed < goal.size() else have
	var line := _label(Loc.t("Dấu Khế Ước: %d") % have + ("  ·  " + Loc.t("mốc quà kế: %d") % next if next > have else ""), 22, CozyTheme.INK, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(line)
	var bar := ProgressBar.new()
	bar.max_value = maxi(1, next)
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 24)
	column.add_child(bar)
	var weekly: String = pact.weekly_boss()
	var gift: String = Loc.t("Quà tuần: thắng %s với sức nặng %d trở lên") % [Loc.t(str(EnemyDB.get_def(weekly).get("name", ""))), int(pact.config.get("weekly_heat", 5))] \
		if pact.weekly_ready() else Loc.t("Quà tuần: đã nhận")
	var note := _wrap(gift, 19, CozyTheme.AMBER if pact.weekly_ready() else CozyTheme.INK_SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	return column


static func _card(popup: ModalPopup, pact: Node, id: String) -> Button:
	var chosen: bool = pact.boss_id == id
	var mark: int = int(pact.marks.get(id, 0))
	var card := Button.new()
	card.name = "Boss_" + id
	card.custom_minimum_size = CARD
	var frame: StyleBoxFlat = CozyTheme.slot_box(INK if mark > 0 or chosen else CozyTheme.WOOD, chosen)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(state, frame)
	card.pressed.connect(func() -> void:
		pact.boss_id = id
		Sfx.ui(&"ui_open")
		fill(popup, pact))
	var picture := TextureRect.new()
	picture.texture = load(PORTRAIT % id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = Vector2(19, 8)
	picture.size = Vector2(110, 110)
	card.add_child(picture)
	if pact.weekly_ready() and pact.weekly_boss() == id:
		var star := _label("★", 30, CozyTheme.AMBER, true)
		star.position = Vector2(CARD.x - 38, 4)
		card.add_child(star)
	var title := _label(Loc.t(str(EnemyDB.get_def(id).get("name", ""))), 16, CozyTheme.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.add_theme_constant_override("line_spacing", -6)
	title.position = Vector2(4, 114)
	title.size = Vector2(CARD.x - 8, 54)
	card.add_child(title)
	var best := _label(Loc.t("%d Dấu") % mark if mark > 0 else Loc.t("Chưa thắng"), 16, INK if mark > 0 else CozyTheme.INK_SOFT)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best.position = Vector2(6, 168)
	best.size = Vector2(CARD.x - 12, 24)
	card.add_child(best)
	return card


static func _terms(popup: ModalPopup, pact: Node) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 18))
	panel.custom_minimum_size = Vector2(RIGHT_W, 0)
	var column := VBoxContainer.new()
	column.name = "Terms"
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	var name_text: String = Loc.t("Bóng của %s") % Loc.t(str(EnemyDB.get_def(pact.boss_id).get("name", "")))
	column.add_child(_label(name_text, 28, CozyTheme.INK, true))
	column.add_child(_wrap("Tự chọn điều khoản bất lợi. Càng nặng, càng nhiều Dấu và vàng.", 19, CozyTheme.INK_SOFT))
	for def: Dictionary in pact.pacts():
		column.add_child(_term(popup, pact, def))
	var heat: int = pact.heat_of(pact.chosen)
	var gain: int = maxi(0, heat + 1 - int(pact.marks.get(pact.boss_id, 0)))
	var foot := _label(Loc.t("Sức nặng %d/%d") % [heat, pact.max_heat()] + "  ·  " + (Loc.t("thắng được +%d Dấu") % gain if gain > 0 else Loc.t("chưa vượt kỷ lục cũ")),
		24, INK if gain > 0 else CozyTheme.INK_SOFT, true)
	foot.name = "Heat"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(foot)
	return panel


static func _term(popup: ModalPopup, pact: Node, def: Dictionary) -> Control:
	var id: String = str(def["id"])
	var level: int = pact.level_of(id)
	var top: int = (def["values"] as Array).size()
	var row := HBoxContainer.new()
	row.name = "Term_" + id
	row.add_theme_constant_override("separation", 10)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -2)
	row.add_child(words)
	words.add_child(_label(Loc.t(str(def["name"])) + "  ·  " + Loc.t("nặng %d mỗi bậc") % int(def["heat"]), 21, CozyTheme.INK if level > 0 else CozyTheme.INK_SOFT, level > 0))
	words.add_child(_wrap(pact.pact_text(id, level), 18, CozyTheme.BAD if level > 0 else CozyTheme.INK_SOFT))
	row.add_child(_step(popup, pact, id, "−", level - 1, level > 0))
	var pips := _label("◆".repeat(level) + "◇".repeat(top - level), 24, INK)
	pips.custom_minimum_size.x = 84
	pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(pips)
	row.add_child(_step(popup, pact, id, "+", level + 1, level < top))
	return row


static func _step(popup: ModalPopup, pact: Node, id: String, text: String, to: int, active: bool) -> Button:
	var b := Button.new()
	b.name = "Less" if text == "−" else "More"
	b.text = text
	b.disabled = not active
	b.theme_type_variation = &"GhostButton"
	b.custom_minimum_size = Vector2(62, 48)
	b.pressed.connect(func() -> void:
		pact.set_level(id, to)
		Sfx.ui(&"ui_open")
		fill(popup, pact))
	return b


static func _label(text: String, size: int, color: Color, display: bool = false) -> Label:
	var label := CozyTheme.label_style(Label.new(), size, color, display, 0)
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


static func _wrap(text: String, size: int, color: Color) -> Label:
	var label := _label(Loc.t(text), size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
