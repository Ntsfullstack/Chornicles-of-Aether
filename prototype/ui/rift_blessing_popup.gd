extends RefCounted
## Popup chọn 1/3 Chúc Phúc Đột Biến sau mỗi phòng Rạn Nứt Aether (B4).
## Không đóng khi chạm nền mờ (bắt buộc chọn). Dùng: RiftBlessingPopup.open(layer, cards, groups, on_pick).

const GROUP_COLORS := {
    "skill": Color("#6FB8FF"), "reaction": Color("#7CF2A8"),
    "dodge": Color("#F3D58A"), "cursed": Color("#FF6F7A"),
}


static func open(host: Node, cards: Array, groups: Dictionary, on_pick: Callable, room_text: String = "") -> ModalPopup:
    var popup := ModalPopup.open(host, "Chúc Phúc Đột Biến", 1180)
    popup.name = "RiftBlessingPopup"
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    # Nền mờ không đóng popup: phải chọn một chúc phúc để đi tiếp.
    var dim: Control = popup.get_child(0) as Control
    if dim != null:
        dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if not room_text.is_empty():
        var head := Label.new()
        head.text = room_text
        head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        head.theme_type_variation = &"MutedLabel"
        popup.body.add_child(head)
    var row := HBoxContainer.new()
    row.name = "Cards"
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 18)
    popup.body.add_child(row)
    for value: Variant in cards:
        var card: Dictionary = value
        row.add_child(_card(popup, card, groups, on_pick))
    return popup


static func _card(popup: ModalPopup, card: Dictionary, groups: Dictionary, on_pick: Callable) -> Control:
    var group: String = str(card.get("group", "skill"))
    var tint: Color = GROUP_COLORS.get(group, CozyTheme.CREAM)
    var panel := PanelContainer.new()
    panel.name = "Card_" + str(card["id"])
    panel.custom_minimum_size = Vector2(350, 330)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.12, 0.09, 0.16, 0.92)
    style.border_color = tint
    style.set_border_width_all(4)
    style.set_corner_radius_all(18)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 16
    style.content_margin_bottom = 16
    panel.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    panel.add_child(col)
    var group_label := CozyTheme.label_style(Label.new(), 20, tint, false)
    group_label.text = str(groups.get(group, group))
    group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(group_label)
    var title := CozyTheme.label_style(Label.new(), 28, CozyTheme.CREAM, true, 6)
    title.text = str(card.get("name", ""))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(title)
    var desc := CozyTheme.label_style(Label.new(), 21, Color("#E8DCC8"), false)
    desc.text = str(card.get("description", ""))
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(desc)
    var pick := Button.new()
    pick.name = "Pick"
    pick.text = "Chọn"
    pick.custom_minimum_size = Vector2(0, 72)
    pick.theme_type_variation = &"PrimaryButton"
    var id: String = str(card["id"])
    pick.pressed.connect(func() -> void:
        if popup.has_meta("picked"):
            return
        popup.set_meta("picked", id)
        if on_pick.is_valid():
            on_pick.call(id)
        popup.close())
    col.add_child(pick)
    return panel
