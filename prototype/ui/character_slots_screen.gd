extends Control
## Màn "5 Khay Nhân Vật" (Đợt B2), mở từ TIẾP TỤC / ĐỔI NHÂN VẬT ở menu chính.
## Bố cục: cột 5 khay bên trái (huy hiệu lớp, tên, cấp, vùng) · bệ xem nhân vật 3D ở giữa · bảng thao tác bên phải
## (Chơi / Tạo nhân vật mới / Xoá có xác nhận) + dòng Cộng Hưởng Toàn Tài Khoản.
## Hiệu năng mobile: chỉ MỘT CharacterPreview (SubViewport) cho khay đang chọn, các khay chỉ vẽ huy hiệu 2D.
## Không class_name: preload("res://prototype/ui/character_slots_screen.gd").

signal play_requested(slot: int, character_id: String)
signal create_requested(slot: int)
signal back_requested

const ICONS := "res://assets/icons/game-icons/"
const CLASS_ICONS := {
	"rogue": "skill_jump_slash", "knight": "stat_armor", "mage": "stat_mana",
	"ranger": "skill_attack", "barbarian": "attr_str",
}
## Village meta C1: thẻ khay ghi "Đang thám hiểm" (chuyến đi vẫn tiếp tục khi chọn chơi nhân vật đó).
const VillageMetaScript := preload("res://prototype/rpg/village_meta.gd")

var slots: Array[Dictionary] = []
var selected := 0
var cards: VBoxContainer
var preview: CharacterPreview
var empty_art: Label
var title_label: Label
var detail_label: Label
var play_button: Button
var create_button: Button
var delete_button: Button
var resonance_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CozyTheme.get_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	reload()


## Đọc lại danh sách khay từ SaveSystem, giữ khay đang chọn (mặc định: khay đang chơi).
func reload(keep_selection: bool = false) -> void:
	slots = SaveSystem.list_slots()
	if not keep_selection:
		selected = clampi(SaveSystem.active_slot, 0, maxi(0, slots.size() - 1))
		if selected < slots.size() and not bool(slots[selected].get("used", false)):
			for s: Dictionary in slots:
				if bool(s.get("used", false)):
					selected = int(s["index"])
					break
	selected = clampi(selected, 0, maxi(0, slots.size() - 1))
	for child: Node in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	for s: Dictionary in slots:
		cards.add_child(_card(s))
	_update_resonance()
	_select(selected)


# ---------------------------------------------------------------- dựng khung

func _build() -> void:
	var backdrop := EntryBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margin := SafeArea.new()
	margin.base_margin = Vector4(48, 28, 48, 32)
	margin.combine_max = true
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)
	root.add_child(_header())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_card_column())
	body.add_child(_stage())
	body.add_child(_action_panel())


func _header() -> Control:
	var center := CenterContainer.new()
	var ribbon := PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", CozyTheme.wood_panel(18))
	center.add_child(ribbon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	ribbon.add_child(col)
	var heading := CozyTheme.label_style(Label.new(), 44, CozyTheme.CREAM, true, 9)
	heading.text = "KHAY NHÂN VẬT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(heading)
	var sub := CozyTheme.label_style(Label.new(), 20, CozyTheme.PARCHMENT, false, 0)
	sub.text = "Tối đa 5 nhân vật · dùng chung Rương Chung, Hành Trình 7 Ngày và Cộng Hưởng"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	return center


func _card_column() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 470
	panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(20))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	cards = VBoxContainer.new()
	cards.name = "SlotCards"
	cards.add_theme_constant_override("separation", 12)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(cards)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "Quay lại"
	back.theme_type_variation = &"GhostButton"
	back.custom_minimum_size.y = 64
	back.add_theme_font_size_override("font_size", 26)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(back_requested.emit)
	col.add_child(back)
	return panel


func _stage() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(420, 520)
	col.add_child(holder)
	preview = CharacterPreview.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(preview)
	empty_art = CozyTheme.label_style(Label.new(), 120, Color(CozyTheme.CREAM, 0.55), true, 8)
	empty_art.text = "+"
	empty_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	empty_art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(empty_art)
	title_label = CozyTheme.label_style(Label.new(), 48, CozyTheme.CREAM, true, 12)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(title_label)
	return col


func _action_panel() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 560
	col.add_theme_constant_override("separation", 14)
	var paper := PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(26))
	col.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	paper.add_child(box)
	detail_label = CozyTheme.label_style(Label.new(), 24, CozyTheme.INK, false, 0)
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(detail_label)
	var res_cap := CozyTheme.label_style(Label.new(), 19, CozyTheme.AMBER, true, 0)
	res_cap.text = "CỘNG HƯỞNG TOÀN TÀI KHOẢN"
	box.add_child(res_cap)
	resonance_label = CozyTheme.label_style(Label.new(), 19, CozyTheme.INK_SOFT, false, 0)
	resonance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resonance_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(resonance_label)
	play_button = _action_button("CHƠI", true)
	play_button.name = "PlayButton"
	play_button.pressed.connect(func() -> void:
		var s: Dictionary = _current()
		if bool(s.get("used", false)):
			play_requested.emit(int(s["index"]), str(s.get("class", "rogue"))))
	col.add_child(play_button)
	create_button = _action_button("TẠO NHÂN VẬT MỚI", true)
	create_button.name = "CreateButton"
	create_button.pressed.connect(func() -> void:
		var s: Dictionary = _current()
		if not s.is_empty() and not bool(s.get("used", false)):
			create_requested.emit(int(s["index"])))
	col.add_child(create_button)
	delete_button = _action_button("Xoá nhân vật", false)
	delete_button.name = "DeleteButton"
	delete_button.pressed.connect(_ask_delete)
	col.add_child(delete_button)
	return col


func _action_button(caption: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	b.custom_minimum_size.y = 80 if primary else 62
	b.add_theme_font_size_override("font_size", 32 if primary else 24)
	b.focus_mode = Control.FOCUS_NONE
	return b


# ---------------------------------------------------------------- khay

func _current() -> Dictionary:
	return slots[selected] if selected >= 0 and selected < slots.size() else {}


func _card(s: Dictionary) -> Button:
	var used: bool = bool(s.get("used", false))
	var cls: String = str(s.get("class", ""))
	var d: Dictionary = CharacterDB.get_def(cls) if used else {}
	var card := Button.new()
	card.name = "Slot%d" % int(s["index"])
	card.custom_minimum_size = Vector2(0, 104)
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(_select.bind(int(s["index"])))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -14
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var accent: Color = d.get("accent", CozyTheme.WOOD) if used else Color(CozyTheme.WOOD_DARK, 0.45)
	var icon_id: String = str(CLASS_ICONS.get(cls, "skill_attack")) if used else "skill_attack"
	row.add_child(_badge(ICONS + icon_id + ".svg", accent.darkened(0.35), 64, used))
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", -2)
	row.add_child(text)
	var n := CozyTheme.label_style(Label.new(), 24, CozyTheme.WOOD_DARK, true, 0)
	n.name = "Name"
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(n)
	var sub := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
	sub.name = "Sub"
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(sub)
	if used:
		n.text = _hero_name(s)
		if str(s.get("name", "")).strip_edges().is_empty():
			sub.text = Loc.t("Cấp %d") % int(s.get("level", 1))  # chưa đặt tên: dòng trên đã là tên lớp
		else:
			sub.text = Loc.t("Cấp %d · %s") % [int(s.get("level", 1)), Loc.t(str(d.get("name", cls)))]
		if VillageMetaScript.slot_on_expedition(int(s["index"])):
			sub.text += "  ·  " + Loc.t("Đang thám hiểm")
	else:
		n.text = Loc.t("Khay %d · trống") % (int(s["index"]) + 1)
		sub.text = Loc.t("Tạo nhân vật mới")
	return card


func _hero_name(s: Dictionary) -> String:
	var player_name: String = str(s.get("name", "")).strip_edges()
	if not player_name.is_empty():
		return player_name
	return Loc.t(str(CharacterDB.get_def(str(s.get("class", "rogue"))).get("name", "")))


func _style_card(card: Button, is_selected: bool, used: bool) -> void:
	var normal := CozyTheme.slot_box(CozyTheme.AMBER.darkened(0.2) if is_selected else Color(CozyTheme.WOOD_DARK, 0.55), is_selected)
	normal.bg_color = Color("#FFF4DC") if is_selected else (Color("#E9D7AE") if used else Color("#CDBB94"))
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#F6E8C8")
	for state: String in ["normal", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", normal)
	card.modulate = Color.WHITE if (is_selected or used) else Color(1, 1, 1, 0.85)


func _select(index: int) -> void:
	selected = clampi(index, 0, maxi(0, slots.size() - 1))
	var s: Dictionary = _current()
	var used: bool = bool(s.get("used", false))
	for card: Node in cards.get_children():
		var i: int = int(String(card.name).trim_prefix("Slot"))
		_style_card(card as Button, i == selected, i < slots.size() and bool(slots[i].get("used", false)))
	play_button.visible = used
	delete_button.visible = used
	create_button.visible = not used and not s.is_empty()
	empty_art.visible = not used
	preview.visible = used
	if not used:
		title_label.text = Loc.t("Khay %d") % (selected + 1)
		detail_label.text = Loc.t("Khay trống. Tạo nhân vật mới để thử một lối chơi khác — các nhân vật cũ vẫn được giữ nguyên.")
		return
	var cls: String = str(s.get("class", "rogue"))
	var d: Dictionary = CharacterDB.get_def(cls)
	title_label.text = _hero_name(s)
	var lines: PackedStringArray = []
	lines.append(Loc.t("Lớp: %s") % Loc.t(str(d.get("name", cls))))
	lines.append(Loc.t("Cấp %d") % int(s.get("level", 1)))
	lines.append(Loc.t("Vùng: %s") % Loc.t(SaveSystem.region_display_name(str(s.get("region", "r0_village")))))
	var when: String = str(s.get("saved_at", ""))
	if not when.is_empty():
		lines.append(Loc.t("Lưu lần cuối: %s") % when.replace("T", " "))
	detail_label.text = "\n".join(lines)
	preview.setup(str(d.get("model", "")), str(d.get("texture", "")))
	var weapon: ItemData = ItemDB.get_item(str(s.get("weapon", "")))
	if weapon == null:
		weapon = ItemDB.get_item(str(d.get("starter_item", "")))
	preview.set_weapon(weapon)
	# Khung xem cao hơn ở màn chọn lớp → lùi camera để thấy trọn người + vũ khí.
	preview.camera.position = Vector3(0, 1.3, 10.5)


func _update_resonance() -> void:
	var levels: Dictionary = SaveSystem.resonance_levels()
	var totals: Dictionary = SaveSystem.resonance_totals(levels)
	resonance_label.text = Loc.t("+%d%% Tấn công · +%d%% Máu · +%d%% Chí mạng\nMỗi lớp đạt Cấp 30 / 60 / 100 cộng thêm cho mọi nhân vật (tối đa 5 lớp).") % [
		int(totals["atk_percent"]), int(totals["hp_percent"]), int(totals["crit"])]


func _ask_delete() -> void:
	var s: Dictionary = _current()
	if not bool(s.get("used", false)):
		return
	var index: int = int(s["index"])
	var message: String = Loc.t("Xoá vĩnh viễn %s (Cấp %d)? Chỉ khay này bị xoá; các nhân vật khác, Rương Chung và Cộng Hưởng đã đạt vẫn giữ nguyên.") % [_hero_name(s), int(s.get("level", 1))]
	var popup := ModalPopup.confirm(self, "Xoá nhân vật", message, func() -> void:
		SaveSystem.delete_slot(index)
		reload.call_deferred(true), "Xoá", "Huỷ")
	popup.name = "DeleteConfirm"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(24))
	CozyTheme.label_style(popup.title_label, 42, CozyTheme.INK)
	_danger_style(popup.actions.get_child(popup.actions.get_child_count() - 1) as Button)


## Fix B: nút xoá dùng kiểu nguy hiểm (nền đỏ, chữ kem) thay cho vàng "Chơi".
static func _danger_style(button: Button) -> void:
	if button == null:
		return
	button.name = "DeleteYes"
	var margin := Vector4(26, 22, 26, 32)
	var pad := Vector4(30, 14, 30, 22)
	var normal: StyleBoxTexture = CozyTheme.box("btn_red", margin, pad)
	var pressed: StyleBoxTexture = CozyTheme.box("btn_red", margin, pad + Vector4(0, 6, 0, -6))
	pressed.modulate_color = Color(0.85, 0.85, 0.85)
	for state: String in ["normal", "hover", "focus"]:
		button.add_theme_stylebox_override(state, normal if state != "focus" else StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(c, CozyTheme.CREAM)
	button.add_theme_color_override("font_outline_color", Color("#7A1620"))
	button.add_theme_constant_override("outline_size", 6)


## Huy hiệu tròn màu + biểu tượng trắng ở giữa (giống thẻ ở màn chọn lớp).
func _badge(icon_path: String, color: Color, size: float, filled: bool) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(size / 2.0))
	sb.border_color = CozyTheme.OUTLINE
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	if filled and ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pad := size * 0.2
		icon.offset_left = pad
		icon.offset_top = pad
		icon.offset_right = -pad
		icon.offset_bottom = -pad
		p.add_child(icon)
	elif not filled:
		var plus := CozyTheme.label_style(Label.new(), int(size * 0.6), CozyTheme.CREAM, true, 0)
		plus.text = "+"
		plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(plus)
	return p
