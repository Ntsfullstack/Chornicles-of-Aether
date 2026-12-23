extends RefCounted
## Popup "Bến Thuyền Thám Hiểm" (Đợt C1): chọn 1–2 nhân vật phụ (khay khác khay đang chơi) + chuyến 4 giờ / 8 giờ,
## xem đồng hồ đếm ngược các chuyến đang đi và nhận thưởng khi về.
## Không class_name: preload("res://prototype/ui/expedition_popup.gd").
##   ExpeditionPopup.open(game, village, on_change)
## `game` cần popup_layer, char_stats, _show_progress_banner(), _show_combat_text(); `village` là village_meta.gd.

const COLUMN_SIZE := Vector2(700, 340)


## `result`: dòng kết quả (vừa khởi hành / vừa nhận thưởng) hiện ngay trong popup mở lại — banner HUD
## sẽ nằm sau popup nên không dùng (fixC).
static func open(game: Node, village: RefCounted, on_change: Callable = Callable(), result: String = "") -> ModalPopup:
	var stats: CharacterStats = game.char_stats
	var popup := ModalPopup.open(game.popup_layer, "Bến Thuyền Thám Hiểm", 1560)
	popup.name = "ExpeditionPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 42, CozyTheme.INK)
	var intro := _label("Cử nhân vật phụ đi thám hiểm. Họ vẫn chơi được bình thường, chuyến đi vẫn tiếp tục; EXP được cộng khi bạn chơi lại nhân vật đó.", 21, CozyTheme.INK_SOFT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup.body.add_child(intro)
	if not result.is_empty():
		var res := _label(result, 22, CozyTheme.GOOD)
		res.name = "ResultLine"
		res.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # đã dịch sẵn bằng Loc.t
		res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		res.custom_minimum_size.x = 1400
		popup.body.add_child(res)
	var row := HBoxContainer.new()
	row.name = "ExpeditionColumns"
	row.add_theme_constant_override("separation", 28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	popup.body.add_child(row)
	var send_col := _column(row, "SendColumn", Loc.t("Cử đi · Bến Thuyền Cấp %d") % village.level_of("dock"))
	var trip_col := _column(row, "TripColumn", Loc.t("Đang thám hiểm %d/%d") % [village.trips().size(), village.expedition_crew()])
	_fill_send(game, village, stats, send_col, popup, on_change)
	_fill_trips(game, village, stats, trip_col, popup, on_change)
	popup.add_action("Đóng", Callable(), true)
	return popup


static func _reopen(game: Node, village: RefCounted, popup: ModalPopup, on_change: Callable, result: String = "") -> void:
	if on_change.is_valid():
		on_change.call()
	if is_instance_valid(popup):
		popup.close()
	open(game, village, on_change, result)


static func _fill_send(game: Node, village: RefCounted, stats: CharacterStats, col: VBoxContainer, popup: ModalPopup, on_change: Callable) -> void:
	var list: VBoxContainer = col.get_node("Scroll/List")
	var alts: Array[Dictionary] = village.alt_slots()
	if alts.is_empty():
		var none := _label("Chưa có nhân vật phụ. Tạo thêm nhân vật ở màn Khay Nhân Vật để cử đi thám hiểm.", 20, CozyTheme.INK_SOFT)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(none)
		return
	var picks: Array = []
	var hours: Array = [village.expedition_hours()[0]]
	var holder: Array = []  # [Callable] cập nhật nút Khởi hành + xem trước
	var toggles: Array = []  # [[Button, slot | giờ, "alt" | "hours"]] tô nút đang chọn
	for s: Dictionary in alts:
		var i: int = int(s.get("index", -1))
		var busy: bool = bool(s.get("busy", false))
		var b := Button.new()
		b.name = "Alt%d" % i
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = busy
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.text = _hero_line(s) + ("  ·  " + Loc.t("Đang thám hiểm") if busy else "")
		b.toggled.connect(func(on: bool) -> void:
			if on and i not in picks:
				picks.append(i)
			elif not on:
				picks.erase(i)
			if not holder.is_empty():
				(holder[0] as Callable).call())
		list.add_child(b)
		toggles.append([b, i, "alt"])
	var hour_row := HBoxContainer.new()
	hour_row.name = "Hours"
	hour_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hour_row.add_theme_constant_override("separation", 12)
	col.add_child(hour_row)
	var group := ButtonGroup.new()
	for h: int in [4, 8]:
		var hb := Button.new()
		hb.name = "H%d" % h
		hb.text = Loc.t("%d giờ") % h
		hb.toggle_mode = true
		hb.button_group = group
		hb.custom_minimum_size = Vector2(150, 54)
		hb.focus_mode = Control.FOCUS_NONE
		hb.disabled = h not in village.expedition_hours()
		if hb.disabled:
			hb.tooltip_text = Loc.t("Bến Thuyền cấp %d chưa mở chuyến %d giờ") % [village.level_of("dock"), h]
		hb.button_pressed = h == int(hours[0])
		hb.pressed.connect(func() -> void:
			hours[0] = h
			if not holder.is_empty():
				(holder[0] as Callable).call())
		hour_row.add_child(hb)
		toggles.append([hb, h, "hours"])
	var preview := _label("", 19, CozyTheme.INK)
	preview.name = "Preview"
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(preview)
	var start := Button.new()
	start.name = "Start"
	start.text = "Khởi hành"
	start.custom_minimum_size = Vector2(0, 62)
	start.theme_type_variation = &"PrimaryButton"
	start.focus_mode = Control.FOCUS_NONE
	col.add_child(start)
	var refresh := func() -> void:
		for t: Array in toggles:
			var tb: Button = t[0]
			var on: bool = int(t[1]) in picks if t[2] == "alt" else int(t[1]) == int(hours[0])
			tb.theme_type_variation = &"PrimaryButton" if on and not tb.disabled else &""
		var reason: String = village.start_block_reason(picks, int(hours[0]))
		start.disabled = not reason.is_empty()
		if picks.is_empty():
			preview.text = Loc.t("Chọn nhân vật phụ để cử đi")
			return
		var spec: Dictionary = {"hours": int(hours[0]), "mult": village.expedition_mult(), "level": 1, "seed": 0}
		var rewards: Dictionary = village.trip_rewards(spec)
		var text: String = Loc.t("Mỗi người mang về: %d vàng · Trang Sách Cổ ×%d · có thể có Đá Khóa Dòng · EXP cho chính họ") % [int(rewards["gold"]), int(rewards["items"].get("martial_tome_fragment", 0))]
		preview.text = text if reason.is_empty() else text + "\n" + reason
	holder.append(refresh)
	popup.closed.connect(func() -> void: holder.clear())
	refresh.call()
	start.pressed.connect(func() -> void:
		var err: String = village.start_expedition(picks.duplicate(), int(hours[0]))
		if not err.is_empty():
			if game.has_method("_show_combat_text"):
				game._show_combat_text(err)
			return
		Sfx.ui(&"quest_new")
		_reopen(game, village, popup, on_change, Loc.t("Thuyền đã rời bến · %d giờ") % int(hours[0])))


static func _fill_trips(game: Node, village: RefCounted, stats: CharacterStats, col: VBoxContainer, popup: ModalPopup, on_change: Callable) -> void:
	var list: VBoxContainer = col.get_node("Scroll/List")
	var trips: Array = village.trips()
	if trips.is_empty():
		list.add_child(_label("Bến đang trống. Thuyền chờ ở cổng Đông.", 20, CozyTheme.INK_SOFT))
	var timers: Array = []  # [[Label, trip]]
	for trip: Variant in trips:
		if not (trip is Dictionary):
			continue
		var t: Dictionary = trip
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.WOOD))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		panel.add_child(box)
		var who := _label(_hero_line(t) + "  ·  " + Loc.t("%d giờ") % int(t.get("hours", 4)), 21, CozyTheme.WOOD_DARK)
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(who)
		var left := _label("", 20, CozyTheme.INK)
		left.name = "Timer"
		left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(left)
		var reward: Dictionary = village.trip_rewards(t)
		var parts: Array[String] = [Loc.t("%d vàng") % int(reward["gold"])]
		for id: String in reward["items"]:
			var item: ItemData = ItemDB.get_item(id)
			if item != null:
				parts.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(reward["items"][id])])
		parts.append(Loc.t("+%d EXP") % int(reward["exp"]))
		var r := _label(" · ".join(parts), 18, CozyTheme.INK_SOFT)
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(r)
		list.add_child(panel)
		timers.append([left, t])
	var claim := Button.new()
	claim.name = "Claim"
	claim.custom_minimum_size = Vector2(0, 62)
	claim.theme_type_variation = &"PrimaryButton"
	claim.focus_mode = Control.FOCUS_NONE
	col.add_child(claim)
	var tick := func() -> void:
		var at: int = village.now_unix()
		var ready: int = 0
		for pair: Array in timers:
			var label: Label = pair[0]
			if not is_instance_valid(label):
				continue
			var remain: int = village.trip_remaining(pair[1], at)
			if remain <= 0:
				ready += 1
				label.text = Loc.t("Đã về bến · nhận thưởng được rồi")
				label.add_theme_color_override("font_color", CozyTheme.GOOD)
			else:
				label.text = Loc.t("Còn %s") % format_time(remain)
		if is_instance_valid(claim):
			claim.disabled = ready == 0
			claim.text = Loc.t("Nhận thưởng (%d)") % ready
	tick.call()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.autostart = true
	timer.timeout.connect(tick)
	popup.add_child(timer)
	claim.pressed.connect(func() -> void:
		var got: Dictionary = village.claim_expeditions(stats)
		if got.is_empty():
			return
		Sfx.ui(&"quest_new")
		_reopen(game, village, popup, on_change, Loc.t("Thám hiểm trở về · %s") % describe_claim(got)))


static func describe_claim(got: Dictionary) -> String:
	var parts: Array[String] = [Loc.t("+%d vàng") % int(got.get("gold", 0))]
	var items: Dictionary = got.get("items", {})
	for id: String in items:
		var item: ItemData = ItemDB.get_item(id)
		if item != null:
			parts.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(items[id])])
	return " · ".join(parts)


static func format_time(seconds: int) -> String:
	var s: int = maxi(0, seconds)
	return "%d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]


static func _hero_line(s: Dictionary) -> String:
	var cls: String = str(s.get("class", ""))
	var def: Dictionary = CharacterDB.get_def(cls) if CharacterDB.exists(cls) else {}
	var cls_name: String = Loc.t(str(def.get("name", cls)))
	var nm: String = str(s.get("name", "")).strip_edges()
	var title: String = cls_name if nm.is_empty() else "%s · %s" % [nm, cls_name]
	return "%s  ·  %s" % [title, Loc.t("Cấp %d") % int(s.get("level", 1))]


static func _column(parent: Control, node_name: String, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 14))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.name = node_name
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := _label(heading, 26, CozyTheme.WOOD_DARK)
	head.name = "Head"
	head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = COLUMN_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	return col


static func _label(text: String, size: int, color: Color) -> Label:
	var l := CozyTheme.label_style(Label.new(), size, color, false, 0)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
