class_name CharacterMenu
extends Control
## Menu nhân vật 3 tab: Túi đồ · Trang bị (nhân vật 3D + chỉ số + điểm nội tại) · Kỹ năng.

signal closed

const ConstellationTabScript: GDScript = preload("res://prototype/ui/constellation_tab.gd")
const FragmentTabScript: GDScript = preload("res://prototype/ui/fragment_tab.gd")
const FRAGMENT_TAB: int = 6
const SmartBadges := preload("res://prototype/ui/smart_badges.gd")
const TAB_NAMES := ["Túi đồ", "Trang bị", "Kỹ năng", "Chiến Kỹ", "Ấn Ký", "Chòm Sao", "Ghép Đồ", "Sổ Tay", "Thành Tựu"]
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
var _last_tab := -1
var _filter := "all"
var _selected: Dictionary = {}
var _tab_buttons: Array[Button] = []
var _tab_styles: Dictionary = {}
var _content: Control
var _preview: CharacterPreview
var _gold_label: Label
var _constellation_id: String = "lion"
var _scroll_memory: Dictionary = {}
var _refresh_gen: int = 0
var _bag_detail_host: Control
var _bag_cells: Array[Dictionary] = []
var _equip_stats_scroll: ScrollContainer
var _in_place_stats_refresh: bool = false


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
    # Lề né tai thỏ / Dynamic Island / thanh home trên điện thoại.
    var margin := SafeArea.new()
    margin.base_margin = Vector4(40, 24, 40, 24)
    margin.combine_max = true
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
    head.add_theme_constant_override("separation", 4)
    root.add_child(head)
    for i in TAB_NAMES.size():
        var b := Button.new()
        b.text = TAB_NAMES[i]
        b.toggle_mode = true
        b.custom_minimum_size = Vector2(0, 88)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", 20)
        var idx := i
        b.pressed.connect(func(): _switch(idx))
        head.add_child(b)
        _tab_buttons.append(b)
    _gold_label = Label.new()
    _gold_label.theme_type_variation = &"GoldLabel"
    _gold_label.add_theme_font_size_override("font_size", 22)
    head.add_child(_gold_label)
    var close := Button.new()
    close.text = "Đóng"
    close.theme_type_variation = &"GhostButton"
    close.custom_minimum_size = Vector2(108, 88)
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
        # custom_minimum_size: preset TOP_RIGHT (PRESET_MODE_MINSIZE) co Control về min size, đặt size trước sẽ thành 0×0.
        dot.custom_minimum_size = Vector2(24, 24)
        dot.z_index = 1
        b.add_child(dot)
        dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        dot.offset_left = -26.0
        dot.offset_right = -2.0
        dot.offset_top = -6.0
        dot.offset_bottom = 18.0
    dot.visible = on


## Mũi tên/chấm sáng sau quà Eira cuối ch1_return: Chiến Kỹ trước, rồi Chòm Sao (cờ "guide" trong save).
func _guide_tab() -> int:
    match str(stats.ftue_flags.get("guide", "")):
        "martial": return SmartBadges.TAB_MARTIAL
        "stars": return SmartBadges.TAB_STARS
    return -1


## Mở đúng tab đang được chỉ thì chuyển sang bước sau (không phát changed: chỉ là cờ giao diện).
func _advance_guide() -> void:
    var guide: String = str(stats.ftue_flags.get("guide", ""))
    if guide == "martial" and _tab == SmartBadges.TAB_MARTIAL:
        stats.ftue_flags["guide"] = "stars"
    elif guide == "stars" and _tab == SmartBadges.TAB_STARS:
        stats.ftue_flags.erase("guide")


func _style_tab(button: Button, variation: StringName) -> void:
    if button.theme_type_variation == variation:
        return
    if not _tab_styles.has(variation):
        var styles: Dictionary = {}
        for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
            var style: StyleBox = get_theme_stylebox(state, variation).duplicate()
            # 9 tab phải vừa màn 1280 px: lề chữ hẹp.
            style.content_margin_left = 6
            style.content_margin_right = 6
            styles[state] = style
        _tab_styles[variation] = styles
    button.theme_type_variation = variation
    for state: String in _tab_styles[variation]:
        button.add_theme_stylebox_override(state, _tab_styles[variation][state])


func _switch(i: int) -> void:
    _tab = i
    _selected = {}
    _scroll_memory.erase(i)
    _refresh()


func _capture_scrolls(tab_index: int) -> void:
    if not is_instance_valid(_content) or tab_index < 0:
        return
    var saved: Dictionary = {}
    for node in _content.find_children("*", "ScrollContainer", true, false):
        var sc := node as ScrollContainer
        if sc != null and not sc.name.is_empty():
            saved[String(sc.name)] = sc.scroll_vertical
    if not saved.is_empty():
        _scroll_memory[tab_index] = saved


func _restore_scrolls(tab_index: int, gen: int) -> void:
    if gen != _refresh_gen or tab_index != _tab or not is_instance_valid(_content):
        return
    var saved: Dictionary = _scroll_memory.get(tab_index, {})
    if saved.is_empty():
        return
    for node in _content.find_children("*", "ScrollContainer", true, false):
        var sc := node as ScrollContainer
        if sc != null and saved.has(String(sc.name)):
            var target: int = int(saved[String(sc.name)])
            sc.scroll_vertical = target
            var bar: VScrollBar = sc.get_v_scroll_bar()
            if bar != null:
                bar.value = float(target)


func _refresh() -> void:
    if not is_instance_valid(_content):
        return
    # Chấm đỏ thông minh (Đợt A7): tab Thành Tựu đang mở thì coi như đã xem.
    if _tab == SmartBadges.TAB_ACHIEVEMENTS:
        SmartBadges.mark_achievements_seen(stats)
    var badges: Dictionary = SmartBadges.tab_badges(stats)
    _advance_guide()
    for i in _tab_buttons.size():
        var b := _tab_buttons[i]
        b.set_pressed_no_signal(i == _tab)
        _style_tab(b, &"PrimaryButton" if i == _tab else &"GhostButton")
        var badge: bool = badges.has(i)
        b.text = TAB_NAMES[i]
        _set_tab_badge(b, badge)
        SmartBadges.set_glow(b, _guide_tab() == i)
    _gold_label.text = "Vàng: %d" % stats.gold

    # Cộng điểm nội tại trong tab Trang bị: chỉ cập nhật bảng chỉ số tại chỗ, giữ nguyên vị trí cuộn & mẫu 3D!
    if _in_place_stats_refresh and _tab == 1 and is_instance_valid(_equip_stats_scroll):
        var kept_y: int = _equip_stats_scroll.scroll_vertical
        for child in _equip_stats_scroll.get_children():
            _equip_stats_scroll.remove_child(child)
            child.queue_free()
        _equip_stats_scroll.add_child(_stats_panel())
        _refresh_gen += 1
        _scroll_memory[1] = {"EquipStatsScroll": kept_y}
        _restore_scrolls.call_deferred(1, _refresh_gen)
        return

    if _last_tab == _tab:
        _capture_scrolls(_tab)
    _last_tab = _tab
    _refresh_gen += 1
    _bag_detail_host = null
    _bag_cells.clear()
    _equip_stats_scroll = null

    for c in _content.get_children():
        if c is FragmentTab and _tab == FRAGMENT_TAB:
            c.refresh()
            return
        if c is ConstellationTab:
            _constellation_id = c.selected_id
        _content.remove_child(c)
        c.queue_free()
    _preview = null
    match _tab:
        0: _build_bag()
        1: _build_equipment()
        2: _build_skills()
        3: _build_martial_arts()
        4: _build_inner_arts()
        5: _content.add_child(ConstellationTabScript.create(stats, _constellation_id))
        FRAGMENT_TAB: _content.add_child(FragmentTabScript.create(stats, _fragment_item_detail))
        7: JournalTabs.build_bestiary(_content, stats)
        8: JournalTabs.build_achievements(_content, stats)
    _restore_scrolls.call_deferred(_tab, _refresh_gen)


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
            _scroll_memory.erase(0)
            _refresh())
        chips.add_child(b)
    var scroll := ScrollContainer.new()
    scroll.name = "BagScroll"
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(scroll)
    var grid := GridContainer.new()
    grid.columns = 5
    grid.add_theme_constant_override("h_separation", 14)
    grid.add_theme_constant_override("v_separation", 14)
    scroll.add_child(grid)
    var filtered: Array[Dictionary] = []
    for entry in stats.inventory:
        var item: ItemData = entry.item
        if _filter != "all" and item.category != _filter:
            continue
        filtered.append(entry)
    var sel_valid := false
    for entry in filtered:
        if is_same(entry, _selected):
            sel_valid = true
            break
    if not sel_valid:
        _selected = filtered[0] if not filtered.is_empty() else {}
    for entry in filtered:
        grid.add_child(_item_cell(entry))
    if filtered.is_empty():
        var empty := Label.new()
        empty.text = "Không có vật phẩm."
        empty.theme_type_variation = &"MutedLabel"
        grid.add_child(empty)
    _bag_detail_host = MarginContainer.new()
    _bag_detail_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_child(_bag_detail_host)
    _bag_detail_host.add_child(_item_detail(_selected))


func _select_bag_entry(entry: Dictionary) -> void:
    _selected = entry
    for cell_info: Dictionary in _bag_cells:
        var btn := cell_info["button"] as Button
        if not is_instance_valid(btn):
            continue
        var col: Color = cell_info["color"]
        var is_sel: bool = is_same(cell_info["entry"], _selected)
        var sb := CozyTheme.slot_box(col, is_sel)
        if is_sel:
            sb.shadow_color = Color(col, 0.45)
            sb.shadow_size = 14
        for st in ["normal", "hover", "pressed", "focus"]:
            btn.add_theme_stylebox_override(st, sb)
    if is_instance_valid(_bag_detail_host):
        for child in _bag_detail_host.get_children():
            _bag_detail_host.remove_child(child)
            child.queue_free()
        _bag_detail_host.add_child(_item_detail(_selected))


func _item_cell(entry: Dictionary) -> Control:
    var item: ItemData = entry.item
    var b := Button.new()
    b.custom_minimum_size = Vector2(148, 148)
    var col: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.INK)
    b.tooltip_text = CharacterStats.entry_name(entry)
    b.accessibility_name = b.tooltip_text
    var selected := is_same(entry, _selected)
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
        plus.add_theme_color_override("font_color", _item_name_color(entry, CozyTheme.GOOD))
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
    var affixes: Dictionary = entry.get("affixes", {})
    var gold_name: bool = int(entry.get("plus", 0)) >= CharacterStats.SAFE_REFINE_PLUS
    if not affixes.is_empty():
        var hidden: Label = CozyTheme.label_style(Label.new(), 16, col, true, 5)
        hidden.text = ("%d chỉ số ???" if CharacterStats.needs_appraisal(entry) else "+%d chỉ số ẩn") % affixes.size()
        hidden.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        hidden.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hidden.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
        hidden.offset_top = -46.0 if gold_name else -28.0
        hidden.offset_bottom = -22.0 if gold_name else -4.0
        b.add_child(hidden)
    if gold_name:
        var caption: Label = CozyTheme.label_style(Label.new(), 15, REFINE_GOLD, true, 4)
        caption.text = CharacterStats.entry_name(entry)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
        caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
        caption.offset_left = 5
        caption.offset_right = -5
        caption.offset_top = -23
        caption.offset_bottom = -2
        b.add_child(caption)
    _bag_cells.append({"entry": entry, "button": b, "color": col})
    b.pressed.connect(func(): _select_bag_entry(entry))
    return b


func _fragment_item_detail(target: ItemData) -> Control:
    return _item_detail({"item": target}, true)


func _item_detail(entry: Dictionary, preview_only: bool = false) -> Control:
    var panel := PanelContainer.new()
    panel.theme_type_variation = &"DialoguePanel"
    panel.custom_minimum_size = Vector2(0 if preview_only else 520, 0)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 12)
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.add_child(col)
    if entry.is_empty():
        var l := Label.new()
        l.text = "Chọn một vật phẩm"
        l.theme_type_variation = &"MutedLabel"
        col.add_child(l)
        return panel
    var item: ItemData = entry.item
    var rarity_col: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.INK)
    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 16)
    col.add_child(top)
    var icon_bg := PanelContainer.new()
    icon_bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(rarity_col))
    top.add_child(icon_bg)
    var icon: ItemPortrait = ItemPortrait.make(item, 0)
    icon.custom_minimum_size = Vector2(88, 88) if preview_only else Vector2(140, 140)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon_bg.add_child(icon)
    var name_col := VBoxContainer.new()
    name_col.alignment = BoxContainer.ALIGNMENT_CENTER
    name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(name_col)
    var nm := Label.new()
    nm.text = CharacterStats.entry_name(entry)
    nm.theme_type_variation = &"HeaderLabel"
    nm.add_theme_font_size_override("font_size", 34)
    nm.add_theme_color_override("font_color", _item_name_color(entry, rarity_col))
    nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_col.add_child(nm)
    var sub := Label.new()
    sub.text = "%s  ·  %s" % [item.rarity_name(), item.slot_name()]
    if item.slot == "weapon":
        sub.text += "\n" + WeaponTypes.summary(item.weapon_class)
        sub.text += "\n" + Elements.display_name(str(entry.get("weapon_element", item.weapon_element)))
    sub.theme_type_variation = &"MutedLabel"
    if preview_only:
        sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_col.add_child(sub)
    col.add_child(HSeparator.new())
    # Chỉ số + so sánh với đồ đang mặc
    if item.category == "equipment":
        var diff := stats.compare(entry)
        for row in STAT_ROWS:
            var key: String = row[0]
            var base_val: float = CharacterStats.entry_stat(entry, key)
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
        _add_affix_lines(col, entry, rarity_col)
        var set_id: String = item.set_id
        _add_set_lines(col, set_id, int(SetDB.counts(stats.equipped).get(set_id, 0)))
        _add_unique_passive_lines(col, item)  # Items B6: nội tại vũ khí UR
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
    if Fishing.is_catch(item.id):
        desc.text += "\nSổ Cá · Đã câu %d" % int(stats.fishing_catches.get(item.id, 0))
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.theme_type_variation = &"MutedLabel"
    desc.custom_minimum_size.x = 0 if preview_only else 460
    col.add_child(desc)
    if preview_only:
        return panel
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(spacer)
    if item.category == "equipment":
        var b := Button.new()
        var compatible: bool = item.slot != "weapon" or stats.can_equip_weapon(entry)
        b.text = "Trang bị" if compatible else "Lớp nhân vật không dùng được"
        b.disabled = not compatible
        b.theme_type_variation = &"PrimaryButton"
        b.custom_minimum_size.y = 80
        b.pressed.connect(func():
            if stats.inventory_index(entry) < 0:
                return
            _selected = {}
            stats.equip(entry))
        col.add_child(b)
    elif item.category == "key" and item.effect.get("recipe_book", false):
        var read: Button = Button.new()
        read.text = "Đã học" if stats.known_recipes.has(item.id) else "Đọc"
        read.disabled = stats.known_recipes.has(item.id)
        read.theme_type_variation = &"PrimaryButton"
        read.custom_minimum_size.y = 88
        read.pressed.connect(func() -> void: stats.learn_recipe(item.id))
        col.add_child(read)
    elif item.category == "consumable":
        var b := Button.new()
        b.text = "Đọc" if item.id.begins_with("scroll_") else "Dùng"
        b.theme_type_variation = &"PrimaryButton"
        b.custom_minimum_size.y = 80
        b.pressed.connect(func():
            if stats.inventory_index(entry) < 0:
                return
            if int(entry.get("count", 1)) <= 1:
                _selected = {}
            stats.remove_entry(entry, 1)
            if on_use_item.is_valid():
                on_use_item.call(item))
        col.add_child(b)
        var slots: Array[String] = []
        for slot: String in CharacterStats.QUICK_ITEM_EFFECTS:
            if CharacterStats.can_assign_quick_item(slot, item):
                slots.append(slot)
        if not slots.is_empty():
            var assigned: Array[String] = []
            for slot: String in slots:
                if stats.quick_items[slot] == item.id:
                    assigned.append("bình HP" if slot == "health" else "bình mana")
            if not assigned.is_empty():
                var assignment: Label = Label.new()
                assignment.text = "Đang gán vào " + " và ".join(assigned)
                assignment.theme_type_variation = &"MutedLabel"
                col.add_child(assignment)
            var assign := Button.new()
            assign.text = "Gán vào ô bình"
            assign.custom_minimum_size.y = 60
            assign.pressed.connect(_assign_potion.bind(item, slots))
            col.add_child(assign)
    return panel


func _assign_potion(item: ItemData, slots: Array[String]) -> void:
    if slots.size() == 1:
        stats.assign_quick_item(slots[0], item)
        return
    var popup: ModalPopup = ModalPopup.open(self, "Gán vào ô bình", 560)
    for slot: String in slots:
        popup.add_action("Bình HP" if slot == "health" else "Bình Mana", stats.assign_quick_item.bind(slot, item))


func _add_affix_lines(parent: Control, entry: Dictionary, color: Color) -> void:
    var affixes: Dictionary = entry.get("affixes", {})
    if CharacterStats.needs_appraisal(entry):
        for i in affixes.size():
            var unknown: Label = Label.new()
            unknown.text = "???  Chưa giám định"
            unknown.add_theme_color_override("font_color", color)
            parent.add_child(unknown)
        var hint: Label = Label.new()
        hint.text = "Mang tới lò rèn hoặc dùng Cuộn Giám Định để lộ chỉ số. Chưa giám định thì chưa có hiệu lực."
        hint.theme_type_variation = &"MutedLabel"
        hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        parent.add_child(hint)
        return
    for id: String in affixes:
        var name_vi: String = AffixDB.format_line(id, float(affixes[id]))
        if not name_vi.is_empty():
            var line: Label = Label.new()
            line.text = name_vi
            line.add_theme_color_override("font_color", color)
            parent.add_child(line)


# =====================================================================
# Tab Trang bị
# =====================================================================
const REFINE_GOLD: Color = Color("#D0901C")


func _item_name_color(entry: Dictionary, rarity_color: Color) -> Color:
    return REFINE_GOLD if int(entry.get("plus", 0)) >= CharacterStats.SAFE_REFINE_PLUS else rarity_color


func _add_set_lines(parent: Control, set_id: String, count: int, only_active: bool = false) -> void:
    var definition: Dictionary = SetDB.definition(set_id)
    if definition.is_empty() or (only_active and count < 2):
        return
    var title: Label = CozyTheme.label_style(Label.new(), 20, CozyTheme.INK)
    title.text = "%s · %d/4" % [definition["name"], count]
    parent.add_child(title)
    for tier: int in [2, 4]:
        if only_active and count < tier:
            continue
        var color: Color = CozyTheme.GOOD if count >= tier else Color(CozyTheme.INK_SOFT, 0.75)
        var line: Label = CozyTheme.label_style(Label.new(), 18, color, false)
        line.text = "%d món · %s" % [tier, definition["two" if tier == 2 else "four"]]
        line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        parent.add_child(line)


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
    if stats.stars_open():
        title.text = "%s  ·  %s" % [CharacterDB.display_name(stats.character_id), Loc.t("Cấp Sao %d") % stats.star_level]
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    center.add_child(title)
    var xp := ProgressBar.new()
    xp.max_value = maxi(1, stats.bar_need())
    xp.value = stats.bar_exp()
    xp.custom_minimum_size = Vector2(260, 14)
    xp.show_percentage = false
    xp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    center.add_child(xp)
    var xp_label := CozyTheme.label_style(Label.new(), 17, CozyTheme.INK_SOFT, false)
    xp_label.text = "EXP %d / %d" % [stats.bar_exp(), stats.bar_need()]
    if stats.stars_open():
        xp_label.text += "  ·  " + Loc.t("Sao: +%s%% Công và Máu") % String.num(stats.star_bonus_percent(), 1)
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
    var set_counts: Dictionary = SetDB.counts(stats.equipped)
    for set_id: String in set_counts:
        _add_set_lines(center, set_id, int(set_counts[set_id]), true)

    var stats_scroll := ScrollContainer.new()
    stats_scroll.name = "EquipStatsScroll"
    stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    body.add_child(stats_scroll)
    stats_scroll.add_child(_stats_panel())
    _equip_stats_scroll = stats_scroll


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
    name_label.text = CharacterStats.entry_name(entry) if item != null else "Chưa trang bị"
    if item != null:
        name_label.add_theme_color_override("font_color", _item_name_color(entry, name_ink))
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
    popup.title_label.add_theme_color_override("font_color", _item_name_color(entry, CozyTheme.CREAM))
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
    _add_affix_lines(popup.body, entry, CozyTheme.RARITY.get(item.rarity, CozyTheme.INK))
    var set_id: String = item.set_id
    _add_set_lines(popup.body, set_id, int(SetDB.counts(stats.equipped).get(set_id, 0)))
    _add_unique_passive_lines(popup.body, item)  # Items B6: nội tại vũ khí UR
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
    var tier: int = stats.awakening_tier
    var awakening := Label.new()
    awakening.theme_type_variation = &"GoldLabel"
    awakening.text = "Chuyển Chức · Bậc %d/%d" % [tier, CharacterStats.MAX_AWAKENING_TIER]
    col.add_child(awakening)
    var next_milestone: Dictionary = CharacterStats.awakening_milestone(tier + 1)
    var milestone_label := Label.new()
    milestone_label.text = "Mốc tiếp theo · Cấp %d" % int(next_milestone["level"]) if not next_milestone.is_empty() else "Đã đạt bậc tối đa"
    col.add_child(milestone_label)
    var bonus := Label.new()
    var hp_atk: int = tier * CharacterStats.AWAKENING_HP_ATK_PER_TIER
    var crit: int = tier * CharacterStats.AWAKENING_CRIT_PER_TIER
    bonus.text = "+%d%% HP tối đa · +%d%% Tấn công\n+%d điểm %% Chí mạng" % [hp_atk, hp_atk, crit]
    col.add_child(bonus)
    col.add_child(_unlock_milestone_card())  # Items B3: thẻ Mốc Mở Khóa
    col.add_child(HSeparator.new())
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
        plus.pressed.connect(func():
            _in_place_stats_refresh = true
            stats.add_attribute(a)
            _in_place_stats_refresh = false)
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
    realm.text = "%s · Trần %d" % [stats.realm_name(), stats.shown_cap()]
    realm.theme_type_variation = &"MutedLabel"
    head.add_child(realm)
    if on_breakthrough.is_valid() and stats.level >= stats.realm_cap() and stats.level < CharacterStats.max_level():
        var breakthrough := Button.new()
        breakthrough.text = "Thăng hạng"
        breakthrough.disabled = not stats.can_breakthrough()
        breakthrough.pressed.connect(func():
            on_breakthrough.call()
            _close_menu())
        head.add_child(breakthrough)
    var note := Label.new()
    note.text = "Hệ %s  ·  Mỗi cấp +1 điểm kỹ năng, +5 điểm nội tại" % Elements.display_name(str(stats.character_def()["element"]))
    note.theme_type_variation = &"MutedLabel"
    head.add_child(note)
    var combo := Label.new()
    combo.text = SkillDB.combo_hint(stats.character_id)
    combo.theme_type_variation = &"MutedLabel"
    combo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    combo.add_theme_color_override("font_color", CozyTheme.AMBER)
    col.add_child(combo)
    var scroll := ScrollContainer.new()
    scroll.name = "SkillsScroll"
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
    var ring_col: Color = CozyTheme.RARITY.R if d.kind == "active" else CozyTheme.RARITY.SR
    # Icon v2 đã có nền + viền tròn riêng: hiện thẳng, mờ đi khi chưa học.
    var icon := TextureRect.new()
    var icon_path: String = MartialArtsDB.icon_for(stats.character_id, id)
    if icon_path.is_empty():
        icon_path = "res://assets/icons/game-icons/skill_attack.svg"
    icon.texture = load(icon_path)
    icon.custom_minimum_size = Vector2(96, 96)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    icon.modulate = Color.WHITE if lv > 0 else Color(0.55, 0.55, 0.6)
    h.add_child(icon)
    var info := VBoxContainer.new()
    info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info.add_theme_constant_override("separation", 4)
    h.add_child(info)
    # Tên một dòng riêng (trước đây chung hàng với nhãn nên bị ép xuống dòng từng chữ).
    var nm := Label.new()
    nm.text = d.name
    nm.theme_type_variation = &"HeaderLabel"
    nm.add_theme_font_size_override("font_size", 28)
    nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info.add_child(nm)
    var title := HBoxContainer.new()
    title.add_theme_constant_override("separation", 12)
    info.add_child(title)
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
    var options := stats.skill_slot_options()
    if options.size() > 1 and id in options and lv > 0:
        var slots := HBoxContainer.new()
        slots.add_theme_constant_override("separation", 6)
        actions.add_child(slots)
        for slot: int in [1, 2]:
            var assign := Button.new()
            assign.custom_minimum_size = Vector2(107, 48)
            assign.disabled = stats.class_skill_in_slot("skill_one" if slot == 1 else "skill_two", id)
            assign.text = ("Ở KN%d" if assign.disabled else "Gắn KN%d") % slot
            if slot == 1:
                assign.pressed.connect(func(): stats.equip_skill_one(id))
            else:
                assign.pressed.connect(func(): stats.equip_skill_two(id))
            slots.add_child(assign)
    return row

func _build_martial_arts() -> void:
    # Cây Chiến Kỹ vẽ tay: prototype/ui/martial_tab.gd (tự giữ trường phái/ô đang chọn).
    _content.add_child(MartialTab.create(stats))

const INNER_SYSTEM_COLORS := {"Bền": Color("#8C8F99"), "Mềm": Color("#3F9FB8"), "Ảo": Color("#7B5BC4"),
    "Lửa": Color("#D9572B"), "Nước": Color("#2F7FC4"), "Rừng": Color("#3E8E3A")}
const INNER_STAT_LABELS := {"hp": "Máu", "mana": "Mana", "atk": "Tấn công", "armor": "Giáp", "crit": "Chí mạng",
    "crit_dmg": "Sát thương chí mạng", "dodge": "Né", "mana_regen": "Hồi mana/giây", "skill_power": "Sức mạnh kỹ năng"}


func _inner_effect_text(effect: Dictionary) -> String:
    var stat: String = str(effect.get("stat", ""))
    var value: float = float(effect.get("value", 0.0))
    if stat.begins_with("resist_"):
        return "+%d%% kháng hệ %s" % [roundi(value), {"cương": "Bền", "nhu": "Mềm", "ảo": "Ảo", "hỏa": "Lửa", "thủy": "Nước", "mộc": "Rừng"}.get(stat.trim_prefix("resist_"), stat)]
    if stat in ["skill_power", "crit_dmg"]:
        return "+%d%% %s" % [roundi(value * 100.0), INNER_STAT_LABELS.get(stat, stat)]
    var unit: String = "%" if stat in ["crit", "dodge"] else ""
    return "+%s%s %s" % [String.num(value, 1), unit, INNER_STAT_LABELS.get(stat, stat)]


func _inner_icon(book: Dictionary, px: int, lit: bool) -> Control:
    var color: Color = INNER_SYSTEM_COLORS.get(str(book.get("system", "")), CozyTheme.WOOD)
    var socket := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = color.darkened(0.55) if lit else Color(0.2, 0.15, 0.1, 0.35)
    sb.border_color = color if lit else CozyTheme.WOOD
    sb.set_border_width_all(4)
    sb.set_corner_radius_all(px)
    sb.set_content_margin_all(px * 0.14)
    socket.add_theme_stylebox_override("panel", sb)
    socket.custom_minimum_size = Vector2(px, px)
    socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var icon := TextureRect.new()
    var path: String = str(book.get("icon", ""))
    icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = Color.WHITE if lit else Color(0.75, 0.7, 0.65)
    socket.add_child(icon)
    return socket


func _build_inner_arts() -> void:
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 10)
    _content.add_child(root)
    var equipped_count: int = stats.inner_arts.size()
    var rules: Dictionary = InnerArtsDB.data().get("slot_rules", {})
    var max_slots: int = int(rules.get("max", 6))
    # --- Bàn khắc ấn: các ô đang trang bị + mốc cộng hưởng ---
    var board := PanelContainer.new()
    board.add_theme_stylebox_override("panel", CozyTheme.dark_inset(16))
    root.add_child(board)
    var board_row := HBoxContainer.new()
    board_row.add_theme_constant_override("separation", 26)
    board.add_child(board_row)
    var slots_box := VBoxContainer.new()
    board_row.add_child(slots_box)
    var title := CozyTheme.label_style(Label.new(), 26, CozyTheme.CREAM, true, 3)
    title.text = "BÀN KHẮC ẤN · %d/%d ô" % [equipped_count, stats.inner_art_slots]
    slots_box.add_child(title)
    var sockets := HBoxContainer.new()
    sockets.add_theme_constant_override("separation", 12)
    slots_box.add_child(sockets)
    for index: int in max_slots:
        var cell := VBoxContainer.new()
        cell.add_theme_constant_override("separation", 2)
        sockets.add_child(cell)
        var caption := CozyTheme.label_style(Label.new(), 15, CozyTheme.CREAM, false, 2)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.custom_minimum_size = Vector2(86, 0)
        if index < equipped_count:
            var book_id: String = stats.inner_arts[index]
            var book: Dictionary = InnerArtsDB.get_book(book_id)
            var socket := _inner_icon(book, 78, true)
            socket.tooltip_text = "Bấm để tháo"
            socket.mouse_filter = Control.MOUSE_FILTER_STOP
            socket.gui_input.connect(func(event: InputEvent):
                if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
                    stats.unequip_inner_art(book_id))
            cell.add_child(socket)
            caption.text = str(book.get("name_vi", "")).trim_prefix("Ấn ")
        else:
            var empty := PanelContainer.new()
            var sb := StyleBoxFlat.new()
            sb.bg_color = Color(0, 0, 0, 0.25)
            sb.border_color = CozyTheme.WOOD if index < stats.inner_art_slots else Color(0.3, 0.22, 0.15)
            sb.set_border_width_all(3)
            sb.set_corner_radius_all(78)
            empty.add_theme_stylebox_override("panel", sb)
            empty.custom_minimum_size = Vector2(78, 78)
            var mark := CozyTheme.label_style(Label.new(), 30, CozyTheme.PARCHMENT, true, 0)
            mark.text = "+" if index < stats.inner_art_slots else ""
            mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            empty.add_child(mark)
            if index >= stats.inner_art_slots:
                var lock := _svg_icon("ui_lock", 30, Color(0.7, 0.6, 0.5))
                lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
                empty.add_child(lock)
            cell.add_child(empty)
            caption.text = "Trống" if index < stats.inner_art_slots else "Thăng hạng"
        cell.add_child(caption)
    # Mốc cộng hưởng: mỗi ấn đang khắc nhận thêm hiệu ứng khi đủ 2/4/6 ô.
    var milestones := VBoxContainer.new()
    milestones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    milestones.add_theme_constant_override("separation", 4)
    board_row.add_child(milestones)
    var head := CozyTheme.label_style(Label.new(), 20, CozyTheme.CREAM, true, 2)
    head.text = "MỐC KHẮC ẤN"
    milestones.add_child(head)
    for count: int in [2, 4, 6]:
        var reached: bool = equipped_count >= count
        var line := CozyTheme.label_style(Label.new(), 17, Color("#FFD36B") if reached else Color(0.75, 0.68, 0.58), false, 2)
        var parts := PackedStringArray()
        for book_id: String in stats.inner_arts:
            parts.append(_inner_effect_text(InnerArtsDB.milestone_effect(book_id, count)))
        line.text = "%s %d ô: %s" % ["★" if reached else "☆", count,
            ", ".join(parts) if not parts.is_empty() else "mỗi ấn mở hiệu ứng thứ %d" % (count / 2)]
        line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        milestones.add_child(line)
    var resonance: Dictionary = stats.derived().get("inner_resonance", {})
    var res_line := CozyTheme.label_style(Label.new(), 17, CozyTheme.CREAM, false, 2)
    var res_parts := PackedStringArray()
    for system: String in resonance:
        res_parts.append("%s ×%d" % [system, int((resonance[system] as Dictionary).get("count", 0))])
    res_line.text = "Cộng hưởng: " + (" · ".join(res_parts) if not res_parts.is_empty() else "khắc 2 ấn cùng hệ để tăng sát thương hệ đó")
    res_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    milestones.add_child(res_line)
    # --- Sách ấn ---
    var scroll := ScrollContainer.new()
    scroll.name = "InnerArtsScroll"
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
        var book_id: String = str(book.get("id", ""))
        var equipped: bool = book_id in stats.inner_arts
        if not InnerArtsDB.released(book_id) and not equipped and not stats.owns_inner_art(book_id):
            continue
        var system: String = str(book.get("system", ""))
        var color: Color = INNER_SYSTEM_COLORS.get(system, CozyTheme.WOOD)
        var card := PanelContainer.new()
        card.custom_minimum_size = Vector2(300, 170)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var panel: StyleBox = CozyTheme.slot_box(color, equipped) if equipped else CozyTheme.parchment_panel(12)
        if panel is StyleBoxFlat:
            (panel as StyleBoxFlat).set_content_margin_all(12)
        card.add_theme_stylebox_override("panel", panel)
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        card.add_child(row)
        row.add_child(_inner_icon(book, 72, true))
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.add_theme_constant_override("separation", 3)
        row.add_child(info)
        var name_row := HBoxContainer.new()
        info.add_child(name_row)
        var name_label := CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD_DARK, true, 0)
        name_label.text = str(book.get("name_vi", book_id))
        name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        name_row.add_child(name_label)
        var tier := CozyTheme.label_style(Label.new(), 16, color.darkened(0.2), true, 0)
        tier.text = "%s · %s" % [system, "★".repeat(int(book.get("tier", 1)))]
        name_row.add_child(tier)
        var desc := CozyTheme.label_style(Label.new(), 16, CozyTheme.INK, false, 0)
        desc.text = str(book.get("description", ""))
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.add_child(desc)
        var effects := CozyTheme.label_style(Label.new(), 15, CozyTheme.INK_SOFT, false, 0)
        var lines := PackedStringArray()
        for count: int in [2, 4, 6]:
            var active: bool = equipped and equipped_count >= count
            lines.append("%s%d ô: %s" % ["✔ " if active else "", count, _inner_effect_text(InnerArtsDB.milestone_effect(book_id, count))])
        effects.text = "\n".join(lines)
        info.add_child(effects)
        var owned: bool = stats.owns_inner_art(book_id)
        if not owned:
            card.modulate = Color(1, 1, 1, 0.55)
        var toggle := Button.new()
        toggle.text = "Tháo" if equipped else ("Khắc ấn" if owned else "Cấp %d · %s" % [InnerArtsDB.unlock_level(book_id), InnerArtsDB.source_name(book_id)])
        toggle.custom_minimum_size = Vector2(130, 44)
        toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
        toggle.disabled = not equipped and not stats.can_equip_inner_art(book_id)
        toggle.pressed.connect(func():
            if equipped:
                stats.unequip_inner_art(book_id)
            else:
                stats.equip_inner_art(book_id))
        info.add_child(toggle)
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


# ---------- Items (Đợt B3 + B6): Mốc Mở Khóa · nội tại vũ khí UR ----------
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")


## Dòng nội tại đổi cơ chế của vũ khí UR trong chi tiết vật phẩm (không có nội tại thì không thêm gì).
func _add_unique_passive_lines(parent: Control, item: ItemData) -> void:
    var passive: Dictionary = ItemsItemization.unique_passive_for_item(item)
    if passive.is_empty():
        return
    var title := Label.new()
    title.name = "UniquePassiveTitle"
    title.text = Loc.t("Nội tại: %s") % Loc.t(str(passive.get("name", "")))
    title.theme_type_variation = &"GoldLabel"
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(title)
    var body := Label.new()
    body.name = "UniquePassiveText"
    body.text = str(passive.get("description", ""))
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_color_override("font_color", CozyTheme.RARITY.get("UR", CozyTheme.AMBER))
    parent.add_child(body)


## Thẻ nhỏ "Mốc Mở Khóa" trong tab Trang bị: mốc cấp kế tiếp (5/10/20/30/50/70) sẽ mở những gì.
func _unlock_milestone_card() -> Control:
    var card := PanelContainer.new()
    card.name = "UnlockMilestoneCard"
    card.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 14))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 4)
    card.add_child(box)
    var head := Label.new()
    head.name = "UnlockMilestoneTitle"
    head.theme_type_variation = &"GoldLabel"
    box.add_child(head)
    var next: Dictionary = ItemsItemization.next_milestone(stats)
    if next.is_empty():
        head.text = "MỐC MỞ KHÓA · Đã qua mọi mốc"
        return card
    head.text = Loc.t("MỐC MỞ KHÓA · Cấp %d (còn %d cấp)") % [int(next["level"]), int(next["level"]) - stats.level]
    var items: Array = next.get("items", [])
    if items.is_empty():
        var none := Label.new()
        none.text = "Tăng sức mạnh chỉ số và điểm kỹ năng."
        none.theme_type_variation = &"MutedLabel"
        box.add_child(none)
        return card
    var shown: int = mini(items.size(), 5)
    for i: int in shown:
        var item: Dictionary = items[i]
        var line := Label.new()
        line.name = "UnlockMilestoneLine%d" % i
        line.text = Loc.t("Cấp %d · %s") % [int(item["level"]), str(item["text"])]
        line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        line.add_theme_font_size_override("font_size", 18)
        box.add_child(line)
    if items.size() > shown:
        var more := Label.new()
        more.text = Loc.t("… và %d mục khác") % (items.size() - shown)
        more.theme_type_variation = &"MutedLabel"
        box.add_child(more)
    return card
