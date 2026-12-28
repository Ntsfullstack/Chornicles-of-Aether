extends RefCounted
## Popup "Nâng Cấp Làng" (Đợt C1): 4 thẻ công trình — tên, 5 chấm cấp, hiệu ứng hiện tại / cấp kế, chi phí
## (xanh đủ / đỏ thiếu), nút Nâng cấp. Thẻ Vườn Dược Thảo có nút Thu hoạch; thẻ Bến Thuyền có nút mở Bến.
## Không class_name: preload("res://prototype/ui/village_upgrade_popup.gd").
##   VillageUpgradePopup.open(game, village, on_change)
## `game` cần popup_layer, char_stats, _show_progress_banner(), _show_combat_text(); `village` là village_meta.gd.

const ExpeditionPopup := preload("res://prototype/ui/expedition_popup.gd")
const VillageMeta := preload("res://prototype/rpg/village_meta.gd")
const CARD_SIZE := Vector2(372, 640)
const ICON_ITEMS := {"forge": "ore_gold", "garden": "herb_silverleaf", "lighthouse": "lantern_star", "dock": "compass_aether"}


static func open(game: Node, village: RefCounted, on_change: Callable = Callable()) -> ModalPopup:
	var stats: CharacterStats = game.char_stats
	var popup := ModalPopup.open(game.popup_layer, "Nâng Cấp Làng", 1640)
	(popup.panel.get_child(0) as VBoxContainer).add_theme_constant_override("separation", 12)  # bảng cao: chừa chỗ cho vạch dưới đáy iPhone
	popup.name = "VillageUpgradePopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 42, CozyTheme.INK)
	var intro := _label(Loc.t("Góp vàng và nguyên liệu để Làng Lam Vụ lớn lên · Vàng hiện có: %d") % stats.gold, 22, CozyTheme.INK_SOFT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup.body.add_child(intro)
	var row := HBoxContainer.new()
	row.name = "VillageBuildings"
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	popup.body.add_child(row)
	for id: String in VillageMeta.BUILDINGS:
		if id == "dock" and not VillageMeta.Release.feature("expedition"):
			continue
		row.add_child(_card(game, village, stats, id, popup, on_change))
	popup.add_action("Đóng", Callable(), true)
	return popup


static func _card(game: Node, village: RefCounted, stats: CharacterStats, id: String, popup: ModalPopup, on_change: Callable) -> Control:
	var lv: int = village.level_of(id)
	var maxed: bool = village.is_max(id)
	var card := PanelContainer.new()
	card.name = "Building_" + id
	card.custom_minimum_size = CARD_SIZE
	card.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	var icon_item: ItemData = ItemDB.get_item(str(ICON_ITEMS.get(id, "")))
	if icon_item != null:
		var icon_bg := PanelContainer.new()
		icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.RARITY.get(icon_item.rarity, CozyTheme.WOOD)))
		icon_bg.add_child(ItemPortrait.make(icon_item, 44))
		head.add_child(icon_bg)
	# fixC: chữ 23 (trước 26 sát mép thẻ với "Bến Thuyền Thám Hiểm") + tự xuống dòng nếu tên dịch dài hơn,
	# nút đệm rỗng cuối hàng → thêm 1 khoảng separation (10 px) bên phải để không chạm viền thẻ.
	var title := _label(village.building_name(id), 23, CozyTheme.WOOD_DARK)
	title.add_theme_font_size_override("font_size", 23)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	head.add_child(Control.new())
	col.add_child(_pips(lv, village.max_level()))
	var lv_label := _label(Loc.t("Cấp %d/%d") % [lv, village.max_level()], 19, CozyTheme.AMBER if maxed else CozyTheme.INK_SOFT)
	lv_label.name = "Level"
	col.add_child(lv_label)
	col.add_child(_section("Hiện tại", village.effect_lines(id), CozyTheme.INK))
	if not maxed:
		col.add_child(_section("Cấp kế", village.effect_lines(id, lv + 1), CozyTheme.GOOD))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	if not maxed:
		var cost: Dictionary = village.next_cost(id)
		var costs := VBoxContainer.new()
		costs.name = "Cost"
		costs.add_theme_constant_override("separation", 0)
		col.add_child(costs)
		for key: String in cost:
			var have: int = stats.gold if key == "gold" else stats.count_of(key)
			var item: ItemData = null if key == "gold" else ItemDB.get_item(key)
			var nm: String = Loc.t("Vàng") if key == "gold" else (Loc.t(item.item_name) if item != null else key)
			var line := _label("%s  %d / %d" % [nm, have, int(cost[key])], 18, CozyTheme.GOOD if have >= int(cost[key]) else CozyTheme.BAD)
			line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			costs.add_child(line)
		var need: int = village.next_min_level(id)
		if need > 1:
			costs.add_child(_label(Loc.t("Cần nhân vật Cấp %d") % need, 18, CozyTheme.GOOD if stats.level >= need else CozyTheme.BAD))
	if id == "garden":
		col.add_child(_garden_controls(game, village, stats, popup, on_change))
	elif id == "dock":
		var trips: int = village.trips().size()
		var dock_info := _label(Loc.t("Đang thám hiểm: %d/%d") % [trips, village.expedition_crew()], 18, CozyTheme.INK_SOFT)
		col.add_child(dock_info)
		var go := _button("Mở Bến Thuyền", false)
		go.name = "OpenDock"
		go.pressed.connect(func() -> void:
			popup.close()
			ExpeditionPopup.open(game, village, on_change))
		col.add_child(go)
	var upgrade := _button("Đã tối đa" if maxed else "Nâng cấp", true)
	upgrade.name = "Upgrade"
	var reason: String = village.upgrade_block_reason(id, stats)
	upgrade.disabled = not reason.is_empty()
	if not maxed and not reason.is_empty():
		upgrade.tooltip_text = reason
	upgrade.pressed.connect(func() -> void:
		if not village.upgrade(id, stats):
			if game.has_method("_show_combat_text"):
				game._show_combat_text(village.upgrade_block_reason(id, stats))
			return
		Sfx.ui(&"quest_new")
		if game.has_method("_show_progress_banner"):
			game._show_progress_banner(Loc.t("%s đạt Cấp %d") % [Loc.t(village.building_name(id)), village.level_of(id)])
		if on_change.is_valid():
			on_change.call()
		popup.close()
		open(game, village, on_change))
	col.add_child(upgrade)
	return card


static func _garden_controls(game: Node, village: RefCounted, stats: CharacterStats, popup: ModalPopup, on_change: Callable) -> Control:
	var box := VBoxContainer.new()
	box.name = "Garden"
	box.add_theme_constant_override("separation", 4)
	var elapsed: int = village.garden_elapsed()
	var preview: Dictionary = village.garden_preview()
	box.add_child(_label(Loc.t("Đã tích %d giờ %d phút / %d giờ") % [floori(elapsed / 3600.0), floori((elapsed % 3600) / 60.0), village.garden_cap_hours()], 18, CozyTheme.INK_SOFT))
	var harvest := _button(Loc.t("Thu hoạch (%d)") % int(preview["units"]), false)
	harvest.name = "Harvest"
	harvest.disabled = int(preview["units"]) <= 0
	harvest.pressed.connect(func() -> void:
		var got: Dictionary = village.claim_garden(stats)
		if got.is_empty():
			return
		Sfx.ui(&"quest_new")
		if game.has_method("_show_progress_banner"):
			game._show_progress_banner(Loc.t("Vườn Dược Thảo · %s") % " · ".join(describe_items(got.get("items", {}))))
		if on_change.is_valid():
			on_change.call()
		popup.close()
		open(game, village, on_change))
	box.add_child(harvest)
	return box


static func describe_items(items: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in items:
		var item: ItemData = ItemDB.get_item(id)
		if item != null:
			out.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(items[id])])
	return out


static func _pips(lv: int, max_lv: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Pips"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for i: int in max_lv:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(34, 14)
		var box := StyleBoxFlat.new()
		box.bg_color = CozyTheme.AMBER if i < lv else Color(CozyTheme.WOOD_DARK, 0.22)
		box.border_color = CozyTheme.WOOD_DARK
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		pip.add_theme_stylebox_override("panel", box)
		row.add_child(pip)
	return row


static func _section(title: String, lines: Array[String], color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(_label(title, 19, CozyTheme.WOOD))
	for line: String in lines:
		var l := _label("• " + line, 18, color)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(l)
	return box


static func _button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 58)
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	b.focus_mode = Control.FOCUS_NONE
	return b


static func _label(text: String, size: int, color: Color) -> Label:
	var l := CozyTheme.label_style(Label.new(), size, color, false, 0)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
