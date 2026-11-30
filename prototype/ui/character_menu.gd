class_name CharacterMenu
extends Control
## Menu nhân vật 3 tab: Túi đồ · Trang bị (nhân vật 3D + chỉ số + điểm nội tại) · Kỹ năng.

signal closed

const TAB_NAMES := ["Túi đồ", "Trang bị", "Kỹ năng", "Chiến Kỹ", "Ấn Ký"]
const FILTERS := [["all", "Tất cả"], ["equipment", "Trang bị"], ["consumable", "Tiêu hao"], ["material", "Nguyên liệu"], ["tool", "Công cụ"], ["key", "Chìa khóa"]]
const STAT_ROWS := [
    ["hp", "HP", "attr_vit"], ["mana", "Mana", "stat_mana"], ["atk", "Tấn công", "stat_atk"],
    ["armor", "Giáp", "stat_armor"], ["dodge", "Né", "skill_dodge"], ["crit", "Chí mạng", "passive_eagle"],
]
const ICON_DIR := "res://assets/icons/game-icons/"
const SLOT_ORDER := [["weapon", "Vũ khí"], ["armor", "Giáp"], ["ring", "Nhẫn"], ["accessory_1", "Phụ kiện 1"], ["accessory_2", "Phụ kiện 2"]]

var stats: CharacterStats
var on_breakthrough: Callable
var on_use_item: Callable  # gọi khi dùng vật phẩm tiêu hao (main hồi HP/Mana)

var _tab := 0
var _filter := "all"
var _selected: Dictionary = {}
var _tab_buttons: Array[Button] = []
var _content: Control
var _preview: CharacterPreview
var _gold_label: Label
var _martial_school_id: String = ""
var _martial_selected_node: Dictionary = {}
var _martial_tree_scroll: ScrollContainer


static func open(host: Node, character_stats: CharacterStats, use_item: Callable, start_tab := 0, breakthrough: Callable = Callable()) -> CharacterMenu:
    var m := CharacterMenu.new()
    m.stats = character_stats
    m.on_use_item = use_item
    m.on_breakthrough = breakthrough
    m._tab = start_tab
    host.add_child(m)
    m._build()
    return m


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    process_mode = Node.PROCESS_MODE_ALWAYS
    var dim := ColorRect.new()
    dim.color = Color(0.10, 0.06, 0.03, 0.78)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dim)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 60 if side in ["left", "right"] else 36)
    add_child(margin)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(18))  # khung gỗ ngoài
    margin.add_child(panel)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 16)
    var paper := PanelContainer.new()  # lõi giấy da
    paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(26))
    panel.add_child(paper)
    paper.add_child(root)

    # Thanh tab
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 12)
    root.add_child(head)
    for i in TAB_NAMES.size():
        var b := Button.new()
        b.text = TAB_NAMES[i]
        b.toggle_mode = true
        b.custom_minimum_size = Vector2(200, 64)
        var idx := i
        b.pressed.connect(func(): _switch(idx))
        head.add_child(b)
        _tab_buttons.append(b)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(spacer)
    _gold_label = Label.new()
    _gold_label.theme_type_variation = &"GoldLabel"
    head.add_child(_gold_label)
    var close := Button.new()
    close.text = "Đóng"
    close.theme_type_variation = &"GhostButton"
    close.custom_minimum_size = Vector2(150, 64)
    close.pressed.connect(_close_menu)
    head.add_child(close)
    root.add_child(HSeparator.new())

    _content = MarginContainer.new()
    _content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(_content)
    stats.changed.connect(_refresh)
    _refresh()


func _close_menu() -> void:
    if is_queued_for_deletion():
        return
    closed.emit()
    queue_free()


## ESC / nút quay lại Android cũng đóng menu (không phụ thuộc focus).
func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed(&"ui_cancel") and is_visible_in_tree():
        get_viewport().set_input_as_handled()
        _close_menu()


## Chấm đỏ góc tab khi còn điểm chưa cộng.
func _set_tab_badge(b: Button, on: bool) -> void:
    var dot: Panel = b.get_node_or_null("Badge")
    if dot == null:
        dot = Panel.new()
        dot.name = "Badge"
        var sb := StyleBoxFlat.new()
        sb.bg_color = CozyTheme.BAD
        sb.border_color = CozyTheme.CREAM
        sb.set_border_width_all(3)
        sb.set_corner_radius_all(12)
        dot.add_theme_stylebox_override("panel", sb)
        dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dot.size = Vector2(24, 24)
        dot.position = Vector2(b.custom_minimum_size.x - 18, -8)
        b.add_child(dot)
    dot.visible = on


func _switch(i: int) -> void:
    _tab = i
    _selected = {}
    _refresh()


func _refresh() -> void:
    if not is_instance_valid(_content):
        return
    for i in _tab_buttons.size():
        var b := _tab_buttons[i]
        b.set_pressed_no_signal(i == _tab)
        b.theme_type_variation = &"PrimaryButton" if i == _tab else &"GhostButton"
        var badge := (i == 1 and stats.attribute_points > 0) or (i == 2 and stats.skill_points > 0)
        b.text = TAB_NAMES[i]
        _set_tab_badge(b, badge)
    _gold_label.text = "Vàng: %d    " % stats.gold
    var martial_scroll_y: int = _martial_tree_scroll.scroll_vertical if is_instance_valid(_martial_tree_scroll) else 0
    _martial_tree_scroll = null
    for c in _content.get_children():
        _content.remove_child(c)
        c.queue_free()
    _preview = null
    match _tab:
        0: _build_bag()
        1: _build_equipment()
        2: _build_skills()
        3:
            _build_martial_arts()
            _martial_tree_scroll.set_deferred("scroll_vertical", martial_scroll_y)
        4: _build_inner_arts()


# =====================================================================
# Tab Túi đồ
# =====================================================================
func _build_bag() -> void:
    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 24)
    _content.add_child(body)
    var left := VBoxContainer.new()
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 14)
    body.add_child(left)
    var inventory_head := HBoxContainer.new()
    left.add_child(inventory_head)
    var inventory_title := Label.new()
    inventory_title.text = "TÚI ĐỒ"
    inventory_title.theme_type_variation = &"HeaderLabel"
    inventory_title.add_theme_font_size_override("font_size", 30)
    inventory_head.add_child(inventory_title)
    var inventory_spacer := Control.new()
    inventory_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_head.add_child(inventory_spacer)
    var capacity := Label.new()
    capacity.text = "%d/30 ô" % stats.inventory.size()
    capacity.theme_type_variation = &"MutedLabel"
    inventory_head.add_child(capacity)
    var chips := HBoxContainer.new()
    chips.add_theme_constant_override("separation", 8)
    left.add_child(chips)
    for f in FILTERS:
        var b := Button.new()
        b.text = f[1]
        b.theme_type_variation = &"PrimaryButton" if _filter == f[0] else &"GhostButton"
        b.add_theme_font_size_override("font_size", 22)
        var key: String = f[0]
        b.pressed.connect(func():
            _filter = key
            _selected = {}
            _refresh())
        chips.add_child(b)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(scroll)
    var grid := GridContainer.new()
    grid.columns = 5
    grid.add_theme_constant_override("h_separation", 14)
    grid.add_theme_constant_override("v_separation", 14)
    scroll.add_child(grid)
    var shown := 0
    for entry in stats.inventory:
        var item: ItemData = entry.item
        if _filter != "all" and item.category != _filter:
            continue
        if _selected.is_empty():
            _selected = entry
        grid.add_child(_item_cell(entry))
        shown += 1
    if shown == 0:
        var empty := Label.new()
        empty.text = "Không có vật phẩm."
        empty.theme_type_variation = &"MutedLabel"
        grid.add_child(empty)
    body.add_child(_item_detail())


func _item_cell(entry: Dictionary) -> Control:
    var item: ItemData = entry.item
    var b := Button.new()
    b.custom_minimum_size = Vector2(148, 148)
    var col: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.INK)
    var selected := entry == _selected
    var sb := CozyTheme.slot_box(col, selected)
    if selected:
        sb.shadow_color = Color(col, 0.45)
        sb.shadow_size = 14
    for st in ["normal", "hover", "pressed", "focus"]:
        b.add_theme_stylebox_override(st, sb)
    var icon: ItemPortrait = ItemPortrait.make(item, 0)
    icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    icon.offset_left = 10
    icon.offset_top = 10
    icon.offset_right = -10
    icon.offset_bottom = -10
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(icon)
    if entry.count > 1:
        var n := Label.new()
        n.text = "x%d" % entry.count
        n.add_theme_font_size_override("font_size", 20)
        n.add_theme_constant_override("outline_size", 6)
        n.add_theme_color_override("font_outline_color", Color.BLACK)
        n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
        n.offset_left = -60
        n.offset_top = -34
        n.offset_right = -8
        n.offset_bottom = -4
        n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        b.add_child(n)
    if int(entry.get("plus", 0)) > 0:
        var plus := Label.new()
        plus.text = "+%d" % int(entry.plus)
        plus.add_theme_font_size_override("font_size", 22)
        plus.add_theme_color_override("font_color", CozyTheme.GOOD)
        plus.add_theme_constant_override("outline_size", 6)
        plus.add_theme_color_override("font_outline_color", Color.BLACK)
        plus.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
        plus.offset_left = -46
        plus.offset_right = -8
        plus.offset_top = 2
        plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        b.add_child(plus)
    var tag := Label.new()
    tag.text = item.rarity
    tag.add_theme_font_size_override("font_size", 16)
    tag.add_theme_color_override("font_color", col)
    tag.position = Vector2(10, 4)
    b.add_child(tag)
    b.pressed.connect(func():
        _selected = entry
        _refresh())
    return b


func _item_detail() -> Control:
    var panel := PanelContainer.new()
    panel.theme_type_variation = &"DialoguePanel"
    panel.custom_minimum_size = Vector2(520, 0)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 12)
    panel.add_child(col)
    if _selected.is_empty():
        var l := Label.new()
        l.text = "Chọn một vật phẩm"
        l.theme_type_variation = &"MutedLabel"
        col.add_child(l)
        return panel
    var item: ItemData = _selected.item
    var rarity_col: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.INK)
    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 16)
    col.add_child(top)
    var icon_bg := PanelContainer.new()
    icon_bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(rarity_col))
    top.add_child(icon_bg)
    var icon: ItemPortrait = ItemPortrait.make(item, 0)
    icon.custom_minimum_size = Vector2(140, 140)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon_bg.add_child(icon)
    var name_col := VBoxContainer.new()
    name_col.alignment = BoxContainer.ALIGNMENT_CENTER
    top.add_child(name_col)
    var nm := Label.new()
    nm.text = CharacterStats.entry_name(_selected)
    nm.theme_type_variation = &"HeaderLabel"
    nm.add_theme_font_size_override("font_size", 34)
    nm.add_theme_color_override("font_color", rarity_col)
    name_col.add_child(nm)
    var sub := Label.new()
    sub.text = "%s  ·  %s" % [item.rarity_name(), item.slot_name()]
    if item.slot == "weapon":
        sub.text += "\n" + WeaponTypes.summary(item.weapon_class)
        sub.text += "\n" + Elements.display_name(str(_selected.get("weapon_element", item.weapon_element)))
    sub.theme_type_variation = &"MutedLabel"
    name_col.add_child(sub)
    col.add_child(HSeparator.new())
    # Chỉ số + so sánh với đồ đang mặc
    if item.category == "equipment":
        var diff := stats.compare(_selected)
        for row in STAT_ROWS:
            var key: String = row[0]
            var base_val: float = CharacterStats.entry_stat(_selected, key)
            var delta: float = float(diff.get(key, 0.0))
            if base_val == 0.0 and delta == 0.0:
                continue
            var line := HBoxContainer.new()
            col.add_child(line)
            var a := Label.new()
            a.text = "%s  %s" % [row[1], _fmt_stat(key, base_val, true)]
            a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            line.add_child(a)
            if delta != 0.0:
                var d := Label.new()
                d.text = ("+" if delta > 0 else "−") + _fmt_stat(key, absf(delta), false)
                d.add_theme_color_override("font_color", CozyTheme.GOOD if delta > 0 else CozyTheme.BAD)
                line.add_child(d)
        var slot_now = stats.equipped.get(stats.target_slot(item))
        var cmp := Label.new()
        cmp.text = "So với: %s" % (CharacterStats.entry_name(slot_now) if slot_now != null else "(trống)")
        if slot_now is Dictionary and item.slot == "weapon":
            cmp.text += "\n" + WeaponTypes.summary(CharacterStats.weapon_class_for_entry(slot_now))
        cmp.theme_type_variation = &"MutedLabel"
        cmp.add_theme_font_size_override("font_size", 20)
        col.add_child(cmp)
    elif item.category == "consumable":
        var eff := Label.new()
        eff.text = FoodTreasure.effect_text(item.effect)
        eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        eff.theme_type_variation = &"GoldLabel"
        if not eff.text.is_empty():
            col.add_child(eff)
        else:
            eff.free()
    var desc := Label.new()
    desc.text = item.description
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.theme_type_variation = &"MutedLabel"
    desc.custom_minimum_size.x = 460
    col.add_child(desc)
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(spacer)
    var entry := _selected
    if item.category == "equipment":
        var b := Button.new()
        var compatible: bool = item.slot != "weapon" or stats.can_equip_weapon(entry)
        b.text = "Trang bị" if compatible else "Lớp nhân vật không dùng được"
        b.disabled = not compatible
        b.theme_type_variation = &"PrimaryButton"
        b.custom_minimum_size.y = 80
        b.pressed.connect(func():
            stats.equip(entry)
            _selected = {})
        col.add_child(b)
    elif item.category == "consumable":
        var b := Button.new()
        b.text = "Đọc" if item.id.begins_with("scroll_") else "Dùng"
        b.theme_type_variation = &"PrimaryButton"
        b.custom_minimum_size.y = 80
        b.pressed.connect(func():
            if not stats.inventory.has(entry):
                return
            stats.remove_entry(entry, 1)
            if on_use_item.is_valid():
                on_use_item.call(item)
            if not stats.inventory.has(entry):
                _selected = {})
        col.add_child(b)
    return panel


# =====================================================================
# Tab Trang bị
# =====================================================================
const EMPTY_SLOT_ICONS := {
    "weapon": preload("res://assets/icons/game-icons/skill_attack.svg"),
    "armor": preload("res://assets/icons/game-icons/stat_armor.svg"),
    "accessory_1": preload("res://assets/icons/equipment/ring.svg"),
    "accessory_2": preload("res://assets/icons/equipment/amulet.svg"),
    "ring": preload("res://assets/icons/equipment/ring.svg"),
}

func _build_equipment() -> void:
    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 24)
    _content.add_child(body)

    var display := HBoxContainer.new()
    display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    display.add_theme_constant_override("separation", 12)
    body.add_child(display)
    var left := VBoxContainer.new()
    display.add_child(left)
    var center := VBoxContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    center.custom_minimum_size.x = 360
    display.add_child(center)
    var right := VBoxContainer.new()
    display.add_child(right)
    for column in [left, right]:
        column.alignment = BoxContainer.ALIGNMENT_CENTER
        column.add_theme_constant_override("separation", 14)
    for i in SLOT_ORDER.size():
        var column: VBoxContainer = left if i < 3 else right
        column.add_child(_equip_slot(SLOT_ORDER[i][0], SLOT_ORDER[i][1]))

    var title := CozyTheme.label_style(Label.new(), 29, CozyTheme.WOOD_DARK)
    title.text = "%s  ·  Cấp %d" % [CharacterDB.display_name(stats.character_id), stats.level]
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    center.add_child(title)
    var xp := ProgressBar.new()
    xp.max_value = CharacterStats.exp_to_next(stats.level)
    xp.value = stats.xp
    xp.custom_minimum_size = Vector2(260, 14)
    xp.show_percentage = false
    xp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    center.add_child(xp)
    var xp_label := CozyTheme.label_style(Label.new(), 17, CozyTheme.INK_SOFT, false)
    xp_label.text = "EXP %d / %d" % [stats.xp, CharacterStats.exp_to_next(stats.level)]
    xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    center.add_child(xp_label)
    _preview = CharacterPreview.new()
    _preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _preview.custom_minimum_size.y = 260
    center.add_child(_preview)
    var profile := CharacterDB.get_def(stats.character_id)
    _preview.setup(profile.model, profile.texture)
    var held: Variant = stats.equipped.get("weapon")
    _preview.set_weapon(stats.equipped_item("weapon"), held if held is Dictionary else {})
    var hint := CozyTheme.label_style(Label.new(), 17, CozyTheme.INK_SOFT, false)
    hint.text = "Kéo để xoay · Chạm ô để xem chi tiết"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    center.add_child(hint)

    var stats_scroll := ScrollContainer.new()
    stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    body.add_child(stats_scroll)
    stats_scroll.add_child(_stats_panel())


func _equip_slot(slot: String, label: String) -> Control:
    var equipped_value: Variant = stats.equipped.get(slot)
    var entry: Dictionary = equipped_value if equipped_value is Dictionary else {}
    var item: ItemData = entry.get("item")
    var rarity: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.WOOD) if item != null else CozyTheme.WOOD
    var name_ink := rarity.darkened(0.33) if item != null else CozyTheme.INK_SOFT

    var column := VBoxContainer.new()
    column.name = "Equipment_" + slot
    column.custom_minimum_size.x = 168
    column.add_theme_constant_override("separation", 3)
    var ribbon := _equipment_tag(label.to_upper(), 17, CozyTheme.WOOD_DARK, CozyTheme.CREAM)
    ribbon.custom_minimum_size.x = 132
    ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    column.add_child(ribbon)

    var button := Button.new()
    button.custom_minimum_size = Vector2(132, 132)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.tooltip_text = CharacterStats.entry_name(entry) if item != null else label + " · Chưa trang bị"
    button.accessibility_name = button.tooltip_text
    var tray := StyleBoxFlat.new()
    tray.bg_color = Color("#F3E5C3")
    tray.border_color = Color("#987343")
    tray.set_border_width_all(2)
    tray.set_corner_radius_all(10)
    tray.shadow_color = Color(rarity, 0.26 if item != null else 0.14)
    tray.shadow_size = 5
    tray.shadow_offset = Vector2(0, 3)
    var hover: StyleBoxFlat = tray.duplicate()
    hover.bg_color = Color("#FFF1D0")
    hover.border_color = Color("#BE8D51")
    hover.shadow_size = 8
    var pressed: StyleBoxFlat = tray.duplicate()
    pressed.bg_color = Color("#E7D3A9")
    pressed.shadow_offset = Vector2(0, 1)
    var focus: StyleBoxFlat = hover.duplicate()
    focus.draw_center = false
    focus.shadow_size = 0
    button.add_theme_stylebox_override("normal", tray)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("focus", focus)
    button.add_theme_stylebox_override("pressed", pressed)
    column.add_child(button)

    var icon: TextureRect = ItemPortrait.make(item, 0) if item != null else TextureRect.new()
    if item == null:
        icon.texture = EMPTY_SLOT_ICONS[slot]
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var inset := 26.0 if item != null else 42.0
    icon.position = Vector2.ONE * inset
    icon.size = Vector2.ONE * (132.0 - inset * 2.0)
    if item == null:
        icon.modulate = Color(CozyTheme.WOOD_DARK, 0.40)
    button.add_child(icon)
    if item != null:
        var strip := ColorRect.new()
        strip.color = Color(rarity, 0.78)
        strip.position = Vector2(13, 120)
        strip.size = Vector2(28, 3)
        strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(strip)
        var rarity_tag := _equipment_tag(item.rarity, 14, rarity.lightened(0.78), name_ink)
        rarity_tag.position = Vector2(8, 7)
        button.add_child(rarity_tag)
        var plus := int(entry.get("plus", 0))
        if plus > 0:
            var badge := _equipment_tag("+%d" % plus, 17, CozyTheme.WOOD_DARK, CozyTheme.CREAM)
            badge.position = Vector2(95, 7)
            button.add_child(badge)
        button.pressed.connect(func(): _show_equipment_detail(slot, label, entry))
    else:
        button.pressed.connect(func():
            _filter = "equipment"
            _switch(0))

    var name_label := CozyTheme.label_style(Label.new(), 18, name_ink, false)
    name_label.text = item.item_name if item != null else "Chưa trang bị"
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    name_label.custom_minimum_size.y = 43
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.max_lines_visible = 2
    name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    column.add_child(name_label)
    return column


func _equipment_tag(text: String, px: int, background: Color, ink: Color) -> PanelContainer:
    var tag := PanelContainer.new()
    tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.set_corner_radius_all(5)
    style.content_margin_left = 7
    style.content_margin_right = 7
    tag.add_theme_stylebox_override("panel", style)
    var caption := CozyTheme.label_style(Label.new(), px, ink)
    caption.text = text
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tag.add_child(caption)
    return tag


func _show_equipment_detail(slot: String, label: String, entry: Dictionary) -> void:
    var item: ItemData = entry.item
    var popup := ModalPopup.open(self, CharacterStats.entry_name(entry), 700)
    popup.theme = CozyTheme.get_theme()
    var desc := Label.new()
    desc.text = "%s · %s\n\n%s" % [label, item.rarity_name(), item.description]
    if item.slot == "weapon":
        desc.text += "\n" + WeaponTypes.summary(item.weapon_class)
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.body.add_child(desc)
    var parts: Array[String] = []
    for row in STAT_ROWS:
        var key: String = row[0]
        if item.stats.has(key):
            parts.append("%s %s" % [row[1], _fmt_stat(key, CharacterStats.entry_stat(entry, key), true)])
    if not parts.is_empty():
        var stats_line := Label.new()
        stats_line.text = "  ·  ".join(parts)
        stats_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        stats_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        popup.body.add_child(stats_line)
    popup.add_action("Đóng", Callable())
    var unequip := func():
        if is_same(stats.equipped.get(slot), entry):
            stats.unequip(slot)
    popup.add_action("Tháo", unequip, true)


func _stats_panel() -> Control:
    var panel := PanelContainer.new()
    panel.theme_type_variation = &"DialoguePanel"
    panel.custom_minimum_size = Vector2(560, 0)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    panel.add_child(col)
    var h := Label.new()
    h.text = "CHỈ SỐ"
    h.theme_type_variation = &"GoldLabel"
    col.add_child(h)
    var d := stats.derived()
    for row in STAT_ROWS:
        var line := HBoxContainer.new()
        line.add_theme_constant_override("separation", 12)
        col.add_child(line)
        line.add_child(_svg_icon(row[2], 30, CozyTheme.AMBER))
        var n := Label.new()
        n.text = row[1]
        n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        line.add_child(n)
        var v := Label.new()
        v.text = _fmt_stat(row[0], d[row[0]], false)
        if row[0] == "armor":
            v.text += "  (−%d%% ST)" % roundi(d.damage_reduction * 100.0)
        elif row[0] == "crit":
            v.text += "  (×%.2f)" % d.crit_dmg
        v.theme_type_variation = &"GoldLabel"
        line.add_child(v)
    col.add_child(HSeparator.new())
    var pts := Label.new()
    pts.text = "ĐIỂM NỘI TẠI: %d" % stats.attribute_points
    pts.theme_type_variation = &"GoldLabel"
    if stats.attribute_points > 0:
        pts.add_theme_color_override("font_color", CozyTheme.GOOD)
    col.add_child(pts)
    var icons := {"str": "attr_str", "vit": "attr_vit", "int": "attr_int", "agi": "attr_agi"}
    for attr in CharacterStats.ATTRIBUTES:
        var line := HBoxContainer.new()
        line.add_theme_constant_override("separation", 12)
        col.add_child(line)
        line.add_child(_svg_icon(icons[attr], 34, CozyTheme.RARITY.R))
        var names := VBoxContainer.new()
        names.add_theme_constant_override("separation", 0)
        names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        line.add_child(names)
        var n := Label.new()
        n.text = CharacterStats.ATTRIBUTE_NAMES[attr]
        names.add_child(n)
        var hint := Label.new()
        hint.text = CharacterStats.ATTRIBUTE_HINTS[attr]
        hint.theme_type_variation = &"MutedLabel"
        hint.add_theme_font_size_override("font_size", 17)
        names.add_child(hint)
        var v := Label.new()
        v.text = str(stats.attributes[attr])
        v.theme_type_variation = &"HeaderLabel"
        v.add_theme_font_size_override("font_size", 30)
        line.add_child(v)
        var plus := Button.new()
        plus.text = "+"
        plus.theme_type_variation = &"PrimaryButton"
        plus.custom_minimum_size = Vector2(64, 56)
        plus.disabled = stats.attribute_points <= 0
        var a: String = attr
        plus.pressed.connect(func(): stats.add_attribute(a))
        line.add_child(plus)
    return panel


# =====================================================================
# Tab Kỹ năng
# =====================================================================
func _build_skills() -> void:
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    _content.add_child(col)
    var head := HBoxContainer.new()
    col.add_child(head)
    var pts := Label.new()
    pts.text = "ĐIỂM KỸ NĂNG: %d" % stats.skill_points
    pts.theme_type_variation = &"HeaderLabel"
    pts.add_theme_color_override("font_color", CozyTheme.GOOD if stats.skill_points > 0 else CozyTheme.INK)
    pts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(pts)
    var realm := Label.new()
    realm.text = "%s · Trần %d" % [stats.realm_name(), stats.realm_cap()]
    realm.theme_type_variation = &"MutedLabel"
    head.add_child(realm)
    if on_breakthrough.is_valid() and stats.level >= stats.realm_cap() and stats.level < CharacterStats.MAX_LEVEL:
        var breakthrough := Button.new()
        breakthrough.text = "Thức tỉnh"
        breakthrough.disabled = not stats.can_breakthrough()
        breakthrough.pressed.connect(func():
            on_breakthrough.call()
            _close_menu())
        head.add_child(breakthrough)
    var note := Label.new()
    note.text = "Hành %s  ·  Mỗi cấp +1 điểm kỹ năng, +5 điểm nội tại" % Elements.display_name(str(stats.character_def()["element"]))
    note.theme_type_variation = &"MutedLabel"
    head.add_child(note)
    var combo := Label.new()
    combo.text = SkillDB.combo_hint(stats.character_id)
    combo.theme_type_variation = &"MutedLabel"
    combo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    combo.add_theme_color_override("font_color", CozyTheme.AMBER)
    col.add_child(combo)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    # Các nhánh xếp DỌC, mỗi nhánh một lưới 2 thẻ/hàng vừa bề ngang màn hình; vuốt dọc để xem.
    # (Trước: 3 cột ngang ~900 px/cột → khung menu bị kéo ra ngoài màn hình, mất nút Đóng.)
    var tree := VBoxContainer.new()
    tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tree.add_theme_constant_override("separation", 12)
    scroll.add_child(tree)
    var ids := stats.skill_ids()
    var branch_names := ["MỞ ĐẦU", "LỐI CHƠI", "TỐI THƯỢNG"]
    for branch in 3:
        var from := 0 if branch == 0 else (2 if branch == 1 else 4)
        var to := 2 if branch == 0 else (4 if branch == 1 else ids.size())
        if from >= ids.size():
            continue
        var branch_label := CozyTheme.label_style(Label.new(), 22, CozyTheme.AMBER, true, 0)
        branch_label.text = branch_names[branch]
        tree.add_child(branch_label)
        var grid := GridContainer.new()
        grid.columns = 2
        grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        grid.add_theme_constant_override("h_separation", 14)
        grid.add_theme_constant_override("v_separation", 12)
        tree.add_child(grid)
        for index in range(from, mini(to, ids.size())):
            var card := _skill_row(str(ids[index]))
            card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            grid.add_child(card)


func _skill_row(id: String) -> Control:
    var d := stats.skill_definition(id)
    var lv := stats.skill_level(id)
    var locked: bool = d.is_empty() or stats.level < int(d.get("unlock_level", 1))
    var row := PanelContainer.new()
    row.theme_type_variation = &"DialoguePanel"
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 22)
    row.add_child(h)
    var icon_bg := PanelContainer.new()
    var ring_col: Color = CozyTheme.RARITY.R if d.kind == "active" else CozyTheme.RARITY.SR
    var sb := CozyTheme.slot_box(ring_col if lv > 0 else CozyTheme.WOOD)
    sb.set_corner_radius_all(60)
    sb.set_content_margin_all(14)
    icon_bg.add_theme_stylebox_override("panel", sb)
    icon_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # giữ hình tròn, không kéo dọc theo hàng
    h.add_child(icon_bg)
    var icon := TextureRect.new()
    var icon_path := str(d.get("icon", "res://assets/icons/game-icons/skill_attack.svg"))
    icon.texture = load(icon_path)
    icon.custom_minimum_size = Vector2(68, 68)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = ring_col if lv > 0 else Color(0.5, 0.5, 0.6)
    icon_bg.add_child(icon)
    var info := VBoxContainer.new()
    info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info.add_theme_constant_override("separation", 4)
    h.add_child(info)
    var title := HBoxContainer.new()
    title.add_theme_constant_override("separation", 14)
    info.add_child(title)
    var nm := Label.new()
    nm.text = d.name
    nm.theme_type_variation = &"HeaderLabel"
    nm.add_theme_font_size_override("font_size", 30)
    nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_child(nm)
    var kind := Label.new()
    kind.text = "Chủ động" if d.kind == "active" else "Nội tại"
    kind.add_theme_font_size_override("font_size", 18)
    kind.add_theme_color_override("font_color", ring_col)
    title.add_child(kind)
    title.add_child(CozyTheme.element_pill(str(d.get("element", "none")), 18))
    var pips := Label.new()
    pips.text = "Cấp %d/%d" % [lv, SkillDB.MAX_LEVEL]
    pips.add_theme_color_override("font_color", CozyTheme.AMBER)
    title.add_child(pips)
    var desc := Label.new()
    desc.text = d.desc
    desc.theme_type_variation = &"MutedLabel"
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_child(desc)
    var now := Label.new()
    now.text = "Hiện tại: " + SkillDB.effect_text_for(id, lv, stats.character_id)
    now.add_theme_font_size_override("font_size", 21)
    now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_child(now)
    if lv < SkillDB.MAX_LEVEL:
        var nxt := Label.new()
        nxt.text = "Cấp %d: %s" % [lv + 1, SkillDB.effect_text_for(id, lv + 1, stats.character_id)]
        nxt.add_theme_font_size_override("font_size", 21)
        nxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        nxt.add_theme_color_override("font_color", CozyTheme.GOOD)
        info.add_child(nxt)
    var b := Button.new()
    b.custom_minimum_size = Vector2(220, 80)
    b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    if locked:
        b.text = "Mở ở cấp %d" % int(d.unlock_level)
        b.disabled = true
    elif lv >= SkillDB.MAX_LEVEL:
        b.text = "Tối đa"
        b.disabled = true
    else:
        b.text = "Học" if lv == 0 else "Nâng cấp"
        b.theme_type_variation = &"PrimaryButton"
        b.disabled = not stats.can_upgrade_skill(id)
        b.pressed.connect(func(): stats.upgrade_skill(id))
    var actions := VBoxContainer.new()
    actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    h.add_child(actions)
    actions.add_child(b)
    var options := stats.skill_two_options()
    if options.size() > 1 and id in options and (lv > 0 or id == stats.equipped_skill_two()):
        var assign := Button.new()
        assign.custom_minimum_size = Vector2(220, 54)
        assign.disabled = id == stats.equipped_skill_two()
        assign.text = "Đang ở ô KN2" if assign.disabled else "Gắn vào ô KN2"
        assign.pressed.connect(func(): stats.equip_skill_two(id))
        actions.add_child(assign)
    return row

func _build_martial_arts() -> void:
    if _martial_school_id.is_empty():
        var first_school: Array = MartialArtsDB.schools(stats.character_id)
        if not first_school.is_empty() and first_school[0] is Dictionary:
            _martial_school_id = str((first_school[0] as Dictionary).get("id", ""))
    var root := HBoxContainer.new()
    root.add_theme_constant_override("separation", 18)
    root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _content.add_child(root)
    var selector_scroll := ScrollContainer.new()
    selector_scroll.custom_minimum_size = Vector2(250, 0)
    selector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    selector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root.add_child(selector_scroll)
    var selector := VBoxContainer.new()
    selector.add_theme_constant_override("separation", 10)
    selector_scroll.add_child(selector)
    var selector_title := CozyTheme.label_style(Label.new(), 24, CozyTheme.WOOD, true, 0)
    selector_title.text = "TRƯỜNG PHÁI"
    selector.add_child(selector_title)
    for school_value: Variant in MartialArtsDB.schools(stats.character_id):
        var school: Dictionary = school_value if school_value is Dictionary else {}
        var school_id: String = str(school.get("id", ""))
        var card := Button.new()
        card.name = "School_" + school_id
        card.custom_minimum_size = Vector2(236, 100)
        card.alignment = HORIZONTAL_ALIGNMENT_LEFT
        var weapon: String = str(school.get("weapon", ""))
        card.text = "%s\n%s · %s\nThành thạo %d/30" % [str(school.get("name_vi", school_id)), weapon.left(1).to_upper() + weapon.substr(1), Elements.display_name(str(school.get("element", "none"))), stats.martial_mastery_level(school_id)]
        card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        card.add_theme_font_size_override("font_size", 20)
        var card_color: Color = _martial_color(school).darkened(0.55)
        for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
            card.add_theme_color_override(color_name, card_color)
        card.theme_type_variation = &"PrimaryButton" if school_id == _martial_school_id else &"GhostButton"
        card.pressed.connect(func():
            _martial_school_id = school_id
            _martial_selected_node = {}
            _martial_tree_scroll = null
            _refresh())
        selector.add_child(card)
        var equip := Button.new()
        equip.name = "Equip_" + school_id
        var school_equipped: bool = school_id in stats.equipped_martial_arts
        equip.text = "✓ Tháo trường phái" if school_equipped else "Trang bị"
        equip.custom_minimum_size = Vector2(236, 48)
        equip.disabled = not school_equipped and stats.equipped_martial_arts.size() >= 2
        equip.pressed.connect(func():
            if school_equipped:
                stats.unequip_martial_art(school_id)
            else:
                stats.equip_martial_art(school_id))
        selector.add_child(equip)
    var right := VBoxContainer.new()
    right.custom_minimum_size = Vector2(400, 0)
    right.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 8)
    root.add_child(right)
    var school := MartialArtsDB.school(stats.character_id, _martial_school_id)
    var heading := CozyTheme.label_style(Label.new(), 28, CozyTheme.WOOD, true, 0)
    heading.text = "%s · Cây Chiến Kỹ" % str(school.get("name_vi", _martial_school_id))
    right.add_child(heading)
    var tree_scroll := ScrollContainer.new()
    tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _martial_tree_scroll = tree_scroll
    right.add_child(tree_scroll)
    var graph := Control.new()
    graph.name = "MartialSkillTree"
    graph.custom_minimum_size = Vector2(384, 560)
    tree_scroll.add_child(graph)
    var points: Dictionary = {}
    var nodes: Array = school.get("nodes", [])
    for value: Variant in nodes:
        if not value is Dictionary:
            continue
        var node: Dictionary = value
        var slot: int = clampi(int(node.get("slot", 1)), 1, 13) - 1
        var col: int = slot % 3 if slot < 12 else 1
        var row: int = floori(float(slot) / 3.0)
        var point := Vector2(64.0 + col * 128.0, 56.0 + row * 112.0)
        points[str(node.get("id", ""))] = point
        var button := _martial_node_button(node, _martial_school_id)
        button.position = point - Vector2(50, 50)
        button.size = Vector2(100, 100)
        graph.add_child(button)
    graph.draw.connect(func(): _draw_martial_links(graph, nodes, points))
    var detail_scroll := ScrollContainer.new()
    detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root.add_child(detail_scroll)
    var detail := _martial_detail_panel(_martial_school_id, _martial_selected_node)
    detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.add_child(detail)

func _draw_martial_links(graph: Control, nodes: Array, points: Dictionary) -> void:
    for node: Dictionary in nodes:
        var to: Vector2 = points.get(str(node.get("id", "")), Vector2.ZERO)
        for req: Dictionary in node.get("requires", []):
            var from_id: String = str(req.get("skill", ""))
            if not points.has(from_id):
                continue
            var from: Vector2 = points[from_id]
            var lit: bool = stats.skill_level(from_id) >= int(req.get("level", 1))
            graph.draw_line(from, to, CozyTheme.GOOD if lit else Color("#9B8C76"), 4.0, true)

func _martial_color(school: Dictionary) -> Color:
    var colors: Variant = school.get("colors", [])
    if colors is Array and not (colors as Array).is_empty():
        return Color(str((colors as Array)[0]))
    return CozyTheme.AMBER

func _martial_kind_name(kind: String) -> String:
    return {"active": "Chủ động", "passive": "Bị động", "ultimate": "Tối thượng", "variant": "Biến thể"}.get(kind, "Kỹ năng")

func _martial_node_button(node: Dictionary, school_id: String) -> Button:
    var b := Button.new()
    b.name = "MartialNode_" + str(node.get("id", "empty"))
    b.custom_minimum_size = Vector2(100, 100)
    b.tooltip_text = str(node.get("description", ""))
    var node_id: String = str(node.get("id", ""))
    var level: int = stats.martial_node_level(node_id)
    var kind: String = str(node.get("kind", "active"))
    var frame := CozyTheme.AMBER if kind == "ultimate" else (Color("#B98BE8") if kind == "variant" else (Color("#B9C0C8") if kind == "passive" else _martial_color(MartialArtsDB.school(stats.character_id, school_id))))
    var icon := TextureRect.new()
    var path: String = str(node.get("icon", ""))
    icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else preload("res://assets/icons/game-icons/ui_skills.svg")
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    icon.offset_left = 12
    icon.offset_top = 8
    icon.offset_right = -12
    icon.offset_bottom = -28
    var open: bool = level > 0 or _martial_requirements_met(node)
    icon.modulate = Color.WHITE if level > 0 else (Color(0.8, 0.8, 0.8) if open else Color(0.38, 0.4, 0.45))
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(icon)
    var badge := Label.new()
    badge.name = "LevelBadge"
    badge.text = "%d/10" % level
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    badge.offset_top = -25
    badge.add_theme_font_size_override("font_size", 16)
    badge.add_theme_color_override("font_color", CozyTheme.AMBER)
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(badge)
    var selected: bool = node == _martial_selected_node
    var style := CozyTheme.slot_box(frame, level > 0 or selected)
    style.border_color = frame
    style.set_corner_radius_all(50)
    for state in ["normal", "hover", "pressed", "focus", "disabled"]:
        b.add_theme_stylebox_override(state, style)
    if not open:
        var lock := _svg_icon("ui_lock", 28, CozyTheme.CREAM)
        lock.position = Vector2(36, 30)
        lock.size = Vector2(28, 28)
        lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.add_child(lock)
    b.pressed.connect(func():
        _martial_selected_node = node
        _refresh())
    return b

func _martial_requirements_met(node: Dictionary) -> bool:
    for requirement_value: Variant in node.get("requires", []):
        var req: Dictionary = requirement_value if requirement_value is Dictionary else {}
        if req.has("skill") and stats.skill_level(str(req.get("skill", ""))) < int(req.get("level", 1)):
            return false
        if req.has("realm") and stats.realm_cap() < int(req.get("realm", 1)):
            return false
    return true

func _martial_detail_panel(school_id: String, node: Dictionary) -> Control:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(12))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 4)
    panel.add_child(box)
    if node.is_empty():
        var hint := Label.new()
        hint.text = "Chạm một ô Chiến Kỹ để xem chi tiết"
        hint.theme_type_variation = &"MutedLabel"
        box.add_child(hint)
        return panel
    var node_id: String = str(node.get("id", ""))
    var level: int = stats.martial_node_level(node_id)
    var kind: String = str(node.get("kind", "active"))
    var title := CozyTheme.label_style(Label.new(), 24, CozyTheme.WOOD, true, 0)
    title.text = "%s · %s · Cấp %d/10" % [str(node.get("name_vi", node_id)), _martial_kind_name(kind), level]
    box.add_child(title)
    var description := Label.new()
    description.text = str(node.get("description", ""))
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(description)
    for requirement_value: Variant in node.get("requires", []):
        var req: Dictionary = requirement_value if requirement_value is Dictionary else {}
        var ok := true
        var text := "Điều kiện"
        if req.has("skill"):
            var required_id := str(req.get("skill", ""))
            var required_level := int(req.get("level", 1))
            ok = stats.skill_level(required_id) >= required_level
            var required_node := MartialArtsDB.node(stats.character_id, school_id, required_id)
            text = "%s Lv%d" % [str(required_node.get("name_vi", required_id)), required_level]
        elif req.has("realm"):
            var realm := int(req.get("realm", 1))
            ok = stats.realm_cap() >= realm
            text = "Bậc thức tỉnh ≥ %d" % realm
        var req_label := Label.new()
        req_label.text = ("✓ " if ok else "✗ ") + text
        req_label.add_theme_color_override("font_color", CozyTheme.GOOD if ok else CozyTheme.BAD)
        box.add_child(req_label)
    var stats_by_level: Dictionary = node.get("stats_by_level", {})
    var current: Dictionary = stats_by_level.get(str(maxi(level, 1)), stats_by_level.get("1", {}))
    var next_level: Dictionary = stats_by_level.get(str(mini(level + 1, 10)), current)
    var stats_label := Label.new()
    stats_label.text = "Hiện tại · %s" % _martial_level_text(node, current, level)
    if level < SkillDB.MAX_LEVEL:
        stats_label.text += "\nTiếp theo · %s" % _martial_level_text(node, next_level, level + 1)
    stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(stats_label)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    var learn := Button.new()
    learn.text = "Tối đa" if level >= SkillDB.MAX_LEVEL else ("Học" if level == 0 else "Nâng cấp")
    if level >= 5 and level < SkillDB.MAX_LEVEL:
        learn.text += " · 1 trang sách cổ"
    learn.name = "LearnMartialNode"
    learn.custom_minimum_size = Vector2(150, 52)
    learn.disabled = not stats.can_learn_martial_node(school_id, node_id)
    learn.pressed.connect(func(): stats.learn_martial_node(school_id, node_id))
    actions.add_child(learn)
    if kind in ["active", "ultimate", "variant"] and level > 0 and (school_id in stats.equipped_martial_arts or stats.equipped_martial_arts.size() < 2):
        var assign := Button.new()
        assign.text = "Gắn vào ô"
        assign.custom_minimum_size = Vector2(150, 52)
        assign.pressed.connect(func(): _show_martial_assign_popup(school_id, node_id, kind))
        actions.add_child(assign)
    var points := Label.new()
    points.text = "Điểm kỹ năng: %d · Trang sách cổ: %d" % [stats.skill_points, stats.count_of("martial_tome_fragment")]
    if learn.disabled and level < SkillDB.MAX_LEVEL:
        if not _martial_requirements_met(node):
            points.text += " · Chưa đủ điều kiện"
        elif stats.skill_points <= 0:
            points.text += " · Cần thêm điểm kỹ năng (lên cấp)"
        elif level >= 5:
            points.text += " · Cần trang sách cổ"
    points.theme_type_variation = &"MutedLabel"
    points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(points)
    return panel

func _martial_level_text(node: Dictionary, values: Dictionary, level: int) -> String:
    if level <= 0:
        return "Chưa học"
    if node.get("kind") != "passive":
        return "Sát thương ×%.2f · Hồi %.1f giây · %d mana" % [float(values.get("power", 0.0)), float(values.get("cooldown", 0.0)), int(values.get("mana", 0))]
    var labels: Dictionary = {"atk": "Tấn công", "hp": "Máu", "skill_power": "Sức mạnh kỹ năng", "crit": "Chí mạng", "mana_regen": "Hồi mana", "armor": "Giáp", "damage_reduction": "Giảm sát thương", "crit_dmg": "Sát thương chí mạng", "dodge": "Né", "mana": "Nội lực", "int": "Trí tuệ"}
    var entries := PackedStringArray()
    var bonuses: Dictionary = node.get("bonus_per_level", {})
    for key: String in bonuses:
        entries.append("%s +%.2f" % [str(labels.get(key, "Chỉ số")), float(bonuses[key]) * level])
    return " · ".join(entries)

func _show_martial_assign_popup(school_id: String, node_id: String, kind: String) -> void:
    var popup := PopupMenu.new()
    popup.name = "MartialAssignPopup"
    if kind == "ultimate":
        popup.add_item("Tối thượng", 2)
    else:
        popup.add_item("Kỹ năng 1", 0)
        popup.add_item("Kỹ năng 2", 1)
    popup.popup_hide.connect(popup.queue_free)
    popup.id_pressed.connect(func(slot: int):
        stats.equip_martial_node(school_id, node_id, ["skill_one", "skill_two", "ultimate"][slot])
        popup.queue_free())
    add_child(popup)
    popup.popup_centered(Vector2(260, 180))

func _build_inner_arts() -> void:
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 10)
    _content.add_child(root)
    var title := CozyTheme.label_style(Label.new(), 27, CozyTheme.WOOD, true, 0)
    var equipped_count: int = stats.inner_arts.size()
    title.text = "Ô Ấn Ký %d/%d" % [equipped_count, stats.inner_art_slots]
    root.add_child(title)
    var milestone_status := Label.new()
    var thresholds := PackedStringArray()
    for count: int in [2, 4, 6]:
        thresholds.append(("%s Mốc %d" % ["✓" if equipped_count >= count else "✗", count]))
    milestone_status.text = " · ".join(thresholds)
    root.add_child(milestone_status)
    var resonance: Dictionary = stats.derived().get("inner_resonance", {})
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root.add_child(scroll)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 12)
    grid.add_theme_constant_override("v_separation", 12)
    scroll.add_child(grid)
    for value: Variant in InnerArtsDB.books():
        var book: Dictionary = value if value is Dictionary else {}
        var card := PanelContainer.new()
        card.custom_minimum_size = Vector2(300, 150)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(12))
        var row := VBoxContainer.new()
        row.add_theme_constant_override("separation", 4)
        card.add_child(row)
        var book_id: String = str(book.get("id", ""))
        var equipped: bool = book_id in stats.inner_arts
        var name_label := CozyTheme.label_style(Label.new(), 21, CozyTheme.WOOD, true, 0)
        name_label.text = "%s · Bậc %d" % [str(book.get("name_vi", book_id)), int(book.get("tier", 1))]
        name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        row.add_child(name_label)
        var label := CozyTheme.label_style(Label.new(), 19, CozyTheme.INK, false, 0)
        label.size_flags_vertical = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        var milestones: String = "Đang cộng hưởng" if resonance.has(str(book.get("system", ""))) and equipped else "Cộng hưởng mốc 2/4/6: chưa đủ"
        label.text = "%s\n%s" % [str(book.get("description", "")), milestones]
        row.add_child(label)
        var toggle := Button.new()
        toggle.text = "Tháo" if equipped else "Trang bị"
        toggle.custom_minimum_size = Vector2(140, 48)
        toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
        toggle.disabled = not equipped and not stats.can_equip_inner_art(book_id)
        toggle.pressed.connect(func():
            if equipped:
                stats.unequip_inner_art(book_id)
            else:
                stats.equip_inner_art(book_id))
        row.add_child(toggle)
        grid.add_child(card)

# =====================================================================
func _svg_icon(name: String, px: int, tint: Color) -> TextureRect:
    var t := TextureRect.new()
    t.texture = load(ICON_DIR + name + ".svg")
    t.custom_minimum_size = Vector2(px, px)
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    t.modulate = tint
    return t


func _fmt_stat(key: String, value: float, signed: bool) -> String:
    var prefix := "+" if signed and value > 0 else ""
    if key in ["dodge", "crit"]:
        return "%s%.1f%%" % [prefix, value]
    if key == "armor":
        return "%s%.1f" % [prefix, value]
    return "%s%d" % [prefix, roundi(value)]
