extends RefCounted
## Bảng Xếp Hạng Tuần (Đợt C2): tab theo bảng (Rạn Nứt Tuần / Tháp Aether) và theo lớp; top 50 + "Top X%".
## Offline (hoặc tải lỗi): thông báo "Ngoại tuyến" thân thiện + kỷ lục cục bộ của bạn.
## Dùng: preload("res://prototype/ui/leaderboard_popup.gd").open(game, liveops, "rift_week")

const Liveops := preload("res://prototype/net/liveops.gd")
const Week := preload("res://prototype/net/week.gd")
const LIST_SIZE := Vector2(980, 440)


static func open(game: Node, liveops: Node, board: String = "rift_week") -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Bảng Xếp Hạng Tuần", 1100)
	popup.name = "LeaderboardPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	var state := {"board": board if board in Liveops.BOARDS else "rift_week",
		"class_id": str(game.char_stats.character_id) if game.get("char_stats") != null else "rogue", "ticket": 0}
	var boards := HBoxContainer.new()
	boards.name = "BoardTabs"
	boards.alignment = BoxContainer.ALIGNMENT_CENTER
	boards.add_theme_constant_override("separation", 14)
	popup.body.add_child(boards)
	var classes := HBoxContainer.new()
	classes.name = "ClassTabs"
	classes.alignment = BoxContainer.ALIGNMENT_CENTER
	classes.add_theme_constant_override("separation", 10)
	popup.body.add_child(classes)
	var week := Label.new()
	week.name = "WeekLabel"
	week.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	week.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	CozyTheme.label_style(week, 20, CozyTheme.INK_SOFT, false, 0)
	popup.body.add_child(week)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 14))
	popup.body.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = LIST_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "Entries"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var me := Label.new()
	me.name = "MeLabel"
	me.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	me.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	CozyTheme.label_style(me, 24, CozyTheme.WOOD_DARK, false, 0)
	popup.body.add_child(me)
	var holder: Array = []
	var refresh := func() -> void:
		if holder.is_empty():
			return
		_refresh(popup, liveops, state, boards, classes, week, list, me, holder[0])
	holder.append(refresh)
	popup.closed.connect(func() -> void: holder.clear())
	refresh.call()
	popup.add_action("Đóng", Callable(), true)
	return popup


static func _tab(parent: Control, text: String, selected: bool, on_press: Callable, font_size: int = 24) -> void:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", font_size)
	b.text = text
	b.toggle_mode = true
	b.button_pressed = selected
	b.custom_minimum_size = Vector2(0, 54)
	b.theme_type_variation = &"PrimaryButton" if selected else &"GhostButton"
	b.pressed.connect(on_press)
	parent.add_child(b)


static func _refresh(popup: ModalPopup, liveops: Node, state: Dictionary, boards: Control, classes: Control,
		week: Label, list: VBoxContainer, me: Label, again: Callable) -> void:
	state["ticket"] = int(state["ticket"]) + 1
	var ticket: int = state["ticket"]
	for child: Node in boards.get_children() + classes.get_children() + list.get_children():
		child.queue_free()
	for id: String in Liveops.BOARDS:
		if id == "spire" and not preload("res://prototype/rpg/release_gate.gd").feature("spire"):
			continue
		_tab(boards, str(Liveops.BOARD_NAMES[id]), id == state["board"], func() -> void:
			state["board"] = id
			again.call_deferred())
	for class_id: String in CharacterDB.ORDER:
		if not preload("res://prototype/rpg/release_gate.gd").character(class_id):
			continue
		_tab(classes, CharacterDB.display_name(class_id), class_id == state["class_id"], func() -> void:
			state["class_id"] = class_id
			again.call_deferred(), 19)
	week.text = "%s · %s" % [Loc.t("Tuần"), Week.current_week_id()]
	me.text = ""
	var board: String = state["board"]
	if not liveops.online():
		_offline(list, me, liveops, board, Loc.t("Ngoại tuyến — bảng xếp hạng sẽ hiện khi có mạng."))
		return
	list.add_child(_line(Loc.t("Đang tải…"), CozyTheme.INK_SOFT))
	var res: Dictionary = await liveops.fetch_leaderboard(board, str(state["class_id"]))
	if not is_instance_valid(popup) or not is_instance_valid(list) or ticket != int(state["ticket"]):
		return
	for child: Node in list.get_children():
		child.queue_free()
	if not bool(res.get("ok", false)):
		_offline(list, me, liveops, board, Loc.t("Ngoại tuyến — không tải được bảng xếp hạng lúc này."))
		return
	var entries: Array = res.get("entries", []) if res.get("entries") is Array else []
	if entries.is_empty():
		list.add_child(_line(Loc.t("Chưa có ai trên bảng tuần này. Hãy là người đầu tiên!"), CozyTheme.INK_SOFT))
	for value: Variant in entries.slice(0, 50):
		if value is Dictionary:
			list.add_child(_entry_row(value, board))
	var mine: Variant = res.get("me")
	if mine is Dictionary:
		me.text = Loc.t("Hạng của bạn: #%d · Top %s%%") % [int((mine as Dictionary).get("rank", 0)),
			_pct(float((mine as Dictionary).get("percentile", 100.0)))]
	else:
		me.text = local_best_text(liveops, board)


static func _pct(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".")


static func _offline(list: VBoxContainer, me: Label, liveops: Node, board: String, message: String) -> void:
	var l := _line(message, CozyTheme.INK)
	l.name = "OfflineMessage"
	list.add_child(l)
	me.text = local_best_text(liveops, board)


## Kỷ lục cục bộ (hiện khi offline hoặc chưa có hạng).
static func local_best_text(liveops: Node, board: String) -> String:
	var best: Dictionary = liveops.local_best(board)
	var this_week: bool = str(best.get("week_id", "")) == Week.current_week_id()
	if board == "spire":
		var floor_now: int = int(best.get("floor", 0)) if this_week else 0
		return Loc.t("Kỷ lục của bạn: tầng %d tuần này · cao nhất %d") % [floor_now, int(best.get("best_ever", 0))]
	if not this_week or int(best.get("score", 0)) <= 0:
		return Loc.t("Kỷ lục của bạn: chưa có ván Rạn Nứt Tuần nào tuần này")
	var secs: int = int(best.get("duration_s", 0))
	return Loc.t("Kỷ lục của bạn: %d điểm (%d:%02d)") % [int(best["score"]), secs / 60, secs % 60]


static func _line(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	CozyTheme.label_style(l, 22, color, false, 0)
	return l


static func _entry_row(entry: Dictionary, board: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var rank: int = int(entry.get("rank", 0))
	var tint: Color = Color("#B8860B") if rank == 1 else (Color("#7D8A99") if rank == 2 else (Color("#A0522D") if rank == 3 else CozyTheme.INK))
	var cells: Array = [["#%d" % rank, 90, tint], [str(entry.get("name", "")), 520, CozyTheme.INK],
		[(Loc.t("Tầng %d") % int(entry.get("score", 0))) if board == "spire" else str(int(entry.get("score", 0))), 200, CozyTheme.WOOD_DARK],
		[Loc.t("Cấp %d") % int(entry.get("level", 1)), 120, CozyTheme.INK_SOFT]]
	for cell: Array in cells:
		var l := Label.new()
		l.text = str(cell[0])
		l.custom_minimum_size.x = float(cell[1])
		l.clip_text = true
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		CozyTheme.label_style(l, 22, cell[2], false, 0)
		row.add_child(l)
	return row
