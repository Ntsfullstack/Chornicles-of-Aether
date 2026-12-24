extends RefCounted
## Popup "Đấu Bóng Ma" (Đợt C2): tìm đối thủ cùng tầm lực chiến (server ±15%) hoặc "Bóng Ma Aether" cục bộ khi
## offline, xem thẻ đối thủ rồi khiêu chiến 1v1 (prototype/net/ghost_arena.gd).
## Dùng: preload("res://prototype/ui/ghost_arena_popup.gd").open(game, liveops, ghost_arena)

const Liveops := preload("res://prototype/net/liveops.gd")
const GhostArena := preload("res://prototype/net/ghost_arena.gd")


static func open(game: Node, liveops: Node, arena_mode: Node) -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Đấu Bóng Ma", 980)
	popup.name = "GhostArenaPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	var intro := _label(Loc.t("Đấu 1v1 với bóng ma của một Lữ Khách khác cùng tầm lực chiến. Thắng nhận %d Điểm Đấu Trường để đổi trang phục, hào quang và đá tẩy.") % GhostArena.WIN_POINTS, 22, CozyTheme.INK_SOFT)
	popup.body.add_child(intro)
	var stats := _label(Loc.t("Lực chiến của bạn: %d · Điểm Đấu Trường: %d") % [Liveops.power_of(game.char_stats),
		game.char_stats.count_of("arena_point")], 24, CozyTheme.WOOD_DARK)
	stats.name = "PowerLabel"
	popup.body.add_child(stats)
	var left := _label(Loc.t("Trận thắng có thưởng hôm nay: còn %d/%d") % [GhostArena.rewarded_left(), GhostArena.DAILY_REWARDED_WINS], 21, CozyTheme.INK_SOFT)
	left.name = "DailyLeft"
	popup.body.add_child(left)
	preload("res://prototype/ui/endgame_shop_popup.gd").add_entry_button(game, popup.body, "arena")  # Đợt D: Cửa Hàng Đấu Trường
	if not liveops.online():
		var off := _label("Ngoại tuyến · bạn sẽ đấu với Bóng Ma Aether sinh từ chính sức mạnh của mình.", 21, Color("#7A3FB8"))
		off.name = "OfflineNote"
		popup.body.add_child(off)
	var card := PanelContainer.new()
	card.name = "OpponentCard"
	card.custom_minimum_size = Vector2(760, 210)
	card.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 18))
	popup.body.add_child(card)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	card.add_child(info)
	info.add_child(_label("Chưa chọn đối thủ", 24, CozyTheme.INK_SOFT))
	var chosen: Array = []
	var fight: Button = popup.add_action("Khiêu Chiến", Callable(), true)
	fight.name = "FightButton"
	fight.disabled = true
	# add_action tự đóng popup sau callback → nối riêng để còn khởi động trận sau khi đóng.
	fight.pressed.connect(func() -> void:
		if not chosen.is_empty():
			arena_mode.start(chosen[0]))
	var find: Button = Button.new()
	find.name = "FindButton"
	find.text = "Tìm Đối Thủ"
	find.custom_minimum_size = Vector2(300, 70)
	find.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	find.theme_type_variation = &"GhostButton"
	popup.body.add_child(find)
	popup.body.move_child(find, card.get_index())
	find.pressed.connect(func() -> void:
		find.disabled = true
		for child: Node in info.get_children():
			child.queue_free()
		info.add_child(_label("Đang tìm…", 24, CozyTheme.INK_SOFT))
		var ghost: Dictionary = await liveops.match_ghost()
		if not is_instance_valid(info):
			return
		chosen.clear()
		chosen.append(ghost)
		show_ghost(info, ghost)
		find.disabled = false
		find.text = "Đổi Đối Thủ"
		fight.disabled = false)
	popup.add_action("Đóng", Callable(), false)
	popup.actions.move_child(popup.actions.get_child(popup.actions.get_child_count() - 1), 0)
	return popup


static func show_ghost(info: VBoxContainer, ghost: Dictionary) -> void:
	for child: Node in info.get_children():
		child.queue_free()
	var snap: Dictionary = ghost.get("snapshot", {}) if ghost.get("snapshot") is Dictionary else {}
	var stats: Dictionary = snap.get("stats", {}) if snap.get("stats") is Dictionary else {}
	var title := _label(str(ghost.get("name", "Bóng Ma Aether")), 32, Color("#5B2FA8"))
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if bool(ghost.get("local", false)) else Node.AUTO_TRANSLATE_MODE_DISABLED
	info.add_child(title)
	info.add_child(_label("%s · %s · %s" % [Loc.t(CharacterDB.display_name(str(ghost.get("class_id", "rogue")))),
		Loc.t("Cấp %d") % int(ghost.get("level", 1)), Loc.t("Lực chiến %d") % int(ghost.get("power", 0))], 22, CozyTheme.INK, false))
	info.add_child(_label(Loc.t("Máu %d · Công %d · Giáp %d · Chí mạng %d%%") % [int(stats.get("hp", 0)), int(stats.get("atk", 0)),
		int(stats.get("armor", 0)), int(stats.get("crit", 0))], 21, CozyTheme.INK_SOFT, false))
	var schools: Array[String] = []
	for school: Variant in snap.get("schools", []):
		var def: Dictionary = MartialArtsDB.school(str(ghost.get("class_id", "rogue")), str(school))
		schools.append(Loc.t(str(def.get("name_vi", school))))
	if not schools.is_empty():
		info.add_child(_label(Loc.t("Trường phái: %s") % ", ".join(PackedStringArray(schools)), 21, CozyTheme.INK_SOFT, false))
	if bool(ghost.get("local", false)):
		info.add_child(_label("Bóng ma cục bộ (ngoại tuyến)", 19, Color("#7A3FB8")))


static func _label(text: String, size: int, color: Color, translate: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not translate:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	CozyTheme.label_style(l, size, color, false, 0)
	return l
