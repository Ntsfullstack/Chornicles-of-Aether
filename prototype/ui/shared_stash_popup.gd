extends RefCounted
## Popup "Rương Chung" (Đợt B2): trái = túi đồ của nhân vật đang chơi (món gửi được), phải = Rương Chung
## 40 ô của tài khoản. Bấm "Cất"/"Rút" chuyển cả chồng (trang bị: từng món). Mở từ rương ở Làng Lam Vụ.
## Không class_name: preload("res://prototype/ui/shared_stash_popup.gd").
##   SharedStashPopup.open(game)   — `game` cần popup_layer, char_stats, _save_game(), training_mode

const SharedStash := preload("res://prototype/rpg/shared_stash.gd")
const COLUMN_SIZE := Vector2(700, 520)


static func open(game: Node) -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Rương Chung", 1560)
	popup.name = "SharedStashPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 42, CozyTheme.INK)
	if bool(game.get("training_mode")) or not SaveSystem.enabled:
		popup.body.add_child(_label("Rương Chung không dùng được trong Phòng Tập.", 24, CozyTheme.INK_SOFT))
		popup.add_action("Đóng", Callable(), true)
		return popup
	var intro := _label("Đồ cất ở đây dùng chung cho mọi nhân vật trong tài khoản: trang bị, mảnh vũ khí, Trang Sách Cổ, đá rèn…", 21, CozyTheme.INK_SOFT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup.body.add_child(intro)
	var row := HBoxContainer.new()
	row.name = "StashColumns"
	row.add_theme_constant_override("separation", 28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	popup.body.add_child(row)
	var bag_col := _column(row, "BagColumn")
	var stash_col := _column(row, "StashColumn")
	# Lambda chụp biến theo giá trị → giữ hàm vẽ lại trong mảng (tham chiếu) để các nút gọi lại được nó.
	var holder: Array = []
	var refresh := func() -> void:
		if not is_instance_valid(bag_col) or holder.is_empty():
			return
		var again := func() -> void:
			if not holder.is_empty():
				(holder[0] as Callable).call_deferred()
		_fill_bag(game, bag_col, again)
		_fill_stash(game, stash_col, again)
	holder.append(refresh)
	popup.closed.connect(func() -> void: holder.clear())
	refresh.call()
	popup.add_action("Đóng", Callable(), true)
	return popup


static func _column(parent: Control, node_name: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 14))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.name = node_name
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := _label("", 26, CozyTheme.WOOD_DARK)
	head.name = "Head"
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = COLUMN_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return col


static func _list_of(col: VBoxContainer) -> VBoxContainer:
	return col.find_child("List", true, false) as VBoxContainer


static func _clear(list: Control) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()


static func _fill_bag(game: Node, col: VBoxContainer, refresh: Callable) -> void:
	var stats: CharacterStats = game.char_stats
	(col.get_node("Head") as Label).text = Loc.t("Túi của %s") % stats.display_name()
	var list := _list_of(col)
	_clear(list)
	var items: Array[Dictionary] = SharedStash.depositable(stats)
	if items.is_empty():
		list.add_child(_label("Không có món nào gửi được.", 20, CozyTheme.INK_SOFT))
	for entry: Dictionary in items:
		var can: bool = SharedStash.can_deposit(stats, entry)
		list.add_child(_row(entry["item"], int(entry.get("count", 1)), int(entry.get("plus", 0)), "Cất", can, func() -> void:
			if SharedStash.deposit(stats, entry, -1, Callable(game, "_save_game")):
				Sfx.ui(&"ui_open")
			refresh.call()))


static func _fill_stash(game: Node, col: VBoxContainer, refresh: Callable) -> void:
	var stats: CharacterStats = game.char_stats
	(col.get_node("Head") as Label).text = Loc.t("Rương Chung %d/%d ô") % [SharedStash.used_slots(), SharedStash.capacity()]
	var list := _list_of(col)
	_clear(list)
	var cells: Array[Dictionary] = SharedStash.view()
	if cells.is_empty():
		list.add_child(_label("Rương đang trống.", 20, CozyTheme.INK_SOFT))
	for cell: Dictionary in cells:
		var index: int = int(cell["index"])
		var saved: Dictionary = cell["saved"]
		list.add_child(_row(cell["item"], int(cell["count"]), int(saved.get("plus", 0)), "Rút", cell["item"] != null, func() -> void:
			if SharedStash.withdraw(stats, index, -1, Callable(game, "_save_game")):
				Sfx.ui(&"ui_open")
			refresh.call()))


static func _row(item: ItemData, count: int, plus: int, action: String, enabled: bool, on_press: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	# Fix B: dùng ItemPortrait như Túi đồ/Cửa hàng (đồ không có ảnh icon thì chụp từ model 3D), có khung màu độ hiếm.
	var icon_bg := PanelContainer.new()
	icon_bg.name = "StashIcon"
	icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.RARITY.get(item.rarity, CozyTheme.WOOD) if item != null else CozyTheme.WOOD))
	if item != null:
		icon_bg.add_child(ItemPortrait.make(item, 44))
	else:
		var blank := Control.new()
		blank.custom_minimum_size = Vector2(44, 44)
		icon_bg.add_child(blank)
	row.add_child(icon_bg)
	var name_label := _label("", 21, CozyTheme.RARITY.get(item.rarity, CozyTheme.INK) if item != null else CozyTheme.BAD)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var title: String = Loc.t(item.item_name) if item != null else Loc.t("Vật phẩm không còn tồn tại")
	if plus > 0:
		title += " +%d" % plus
	if count > 1:
		title += "  ×%d" % count
	name_label.text = title
	row.add_child(name_label)
	if item != null:
		var kind := _label(item.slot_name(), 17, CozyTheme.INK_SOFT)
		kind.custom_minimum_size.x = 110
		row.add_child(kind)
	var button := Button.new()
	button.text = action
	button.custom_minimum_size = Vector2(120, 52)
	button.theme_type_variation = &"PrimaryButton" if action == "Rút" else &"GhostButton"
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	row.add_child(button)
	return row


static func _label(text: String, size: int, color: Color) -> Label:
	var l := CozyTheme.label_style(Label.new(), size, color, false, 0)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
