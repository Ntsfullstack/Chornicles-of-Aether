extends RefCounted
## Popup xung đột Cloud Save (Đợt C2): bản máy vs bản đám mây (cấp, vùng, lúc lưu, thời gian chơi).
## Bắt buộc chọn (chạm nền mờ không đóng). Quyết định tự động nằm ở liveops.gd → decide().
## Dùng: preload("res://prototype/ui/cloud_save_conflict_popup.gd").open(layer, info, on_keep_local, on_use_cloud)
##   info = {local: Dictionary save, cloud: Dictionary save, server_updated_at: int, local_unix: int}

const Liveops := preload("res://prototype/net/liveops.gd")


static func open(host: Node, info: Dictionary, on_keep_local: Callable, on_use_cloud: Callable) -> ModalPopup:
	var popup := ModalPopup.open(host, "Bản Lưu Đám Mây Mới Hơn", 1180)
	popup.name = "CloudSaveConflictPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	var dim: Control = popup.get_child(0) as Control
	if dim != null:
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var intro := Label.new()
	intro.text = "Bản lưu trên đám mây khác với bản trên máy này. Chọn bản muốn giữ — bản còn lại sẽ bị ghi đè."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CozyTheme.label_style(intro, 22, CozyTheme.INK_SOFT, false, 0)
	popup.body.add_child(intro)
	var newer: String = str(Liveops.decide(int(info.get("local_unix", 0)), 0, int(info.get("server_updated_at", 0)), true)["newer"])
	var row := HBoxContainer.new()
	row.name = "Columns"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	popup.body.add_child(row)
	row.add_child(_column("LocalColumn", "Bản máy", info.get("local", {}), int(info.get("local_unix", 0)), newer == "local"))
	row.add_child(_column("CloudColumn", "Bản đám mây", info.get("cloud", {}), int(info.get("server_updated_at", 0)), newer == "cloud"))
	popup.add_action("Giữ bản máy", on_keep_local, newer == "local")
	popup.add_action("Dùng bản đám mây", on_use_cloud, newer == "cloud")
	return popup


## Các dòng tóm tắt một bản lưu (dùng cả trong test).
static func summary_lines(data: Variant, unix: int) -> Array[String]:
	var d: Dictionary = data if data is Dictionary else {}
	var lines: Array[String] = []
	if d.is_empty():
		lines.append(Loc.t("Không có dữ liệu"))
		return lines
	var s: Dictionary = SaveSystem.summarize(d)
	var name: String = str(s.get("name", ""))
	lines.append("%s · %s" % [name if not name.is_empty() else Loc.t("Lữ Khách"), Loc.t(CharacterDB.display_name(str(s.get("class", "rogue"))))])
	lines.append(Loc.t("Cấp %d") % int(s.get("level", 1)))
	lines.append(Loc.t("Vùng: %s") % Loc.t(SaveSystem.region_display_name(str(s.get("region", "r0_village")))))
	var stats: Dictionary = d.get("stats", {}) if d.get("stats") is Dictionary else {}
	var played: float = float(stats.get("play_time", stats.get("playtime", 0.0)))
	if played > 0.0:
		lines.append(Loc.t("Thời gian chơi: %dh %02dm") % [int(played) / 3600, (int(played) / 60) % 60])
	var when: String = Time.get_datetime_string_from_unix_time(unix, true) if unix > 0 else str(s.get("saved_at", ""))
	lines.append(Loc.t("Lưu lúc: %s") % when.replace("T", " "))
	return lines


static func _column(node_name: String, title: String, data: Variant, unix: int, is_newer: bool) -> Control:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.custom_minimum_size = Vector2(500, 300)
	panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 18))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := Label.new()
	head.text = title
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CozyTheme.label_style(head, 30, CozyTheme.WOOD_DARK)
	col.add_child(head)
	if is_newer:
		var tag := Label.new()
		tag.name = "NewerTag"
		tag.text = "Mới hơn"
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		CozyTheme.label_style(tag, 22, Color("#2E8B57"), false, 0)
		col.add_child(tag)
	for line: String in summary_lines(data, unix):
		var l := Label.new()
		l.text = line
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		CozyTheme.label_style(l, 22, CozyTheme.INK, false, 0)
		col.add_child(l)
	return panel
