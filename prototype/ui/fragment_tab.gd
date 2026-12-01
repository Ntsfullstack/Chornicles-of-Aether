class_name FragmentTab
extends MarginContainer

const SHAPES: Dictionary = {"blade": "Lưỡi", "plate": "Phiến", "jewel": "Ngọc", "rune": "Phù văn"}
const REGIONS: Dictionary = {
    "r1_forest": "Rừng Lam Vụ", "r2_coast": "Bờ Biển Hải Đăng", "r3_swamp": "Đầm Lầy Sương Mực",
    "r4_peak": "Đỉnh Tinh Tú", "dungeon_lighthouse": "Hầm Hải Đăng",
}

var _stats: CharacterStats
var _selected_target: String = ""
var _list: VBoxContainer
var _detail: VBoxContainer
var _item_detail: Callable
var _toast: Label
var _toast_tween: Tween


static func create(stats: CharacterStats, item_detail: Callable) -> FragmentTab:
    var tab: FragmentTab = FragmentTab.new()
    tab.name = "FragmentTab"
    tab._stats = stats
    tab._item_detail = item_detail
    tab._build()
    return tab


func _build() -> void:
    var body: HBoxContainer = HBoxContainer.new()
    body.add_theme_constant_override("separation", 18)
    add_child(body)
    var left: VBoxContainer = VBoxContainer.new()
    left.custom_minimum_size.x = 422
    body.add_child(left)
    var scroll: ScrollContainer = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(scroll)
    _list = VBoxContainer.new()
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _list.add_theme_constant_override("separation", 8)
    scroll.add_child(_list)
    _toast = Label.new()
    _toast.theme_type_variation = &"GoldLabel"
    _toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _toast.hide()
    left.add_child(_toast)
    _detail = VBoxContainer.new()
    _detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _detail.add_theme_constant_override("separation", 8)
    body.add_child(_detail)
    refresh()


func refresh() -> void:
    for child: Node in _list.get_children():
        _list.remove_child(child)
        child.queue_free()
    var owned: Array[Dictionary] = []
    for entry: Dictionary in _stats.inventory:
        var fragment: ItemData = entry.item
        if fragment.category == "fragment":
            owned.append(entry)
    owned.sort_custom(_fragment_order)
    var still_owned: bool = false
    for entry: Dictionary in owned:
        if (entry.item as ItemData).id == "frag_" + _selected_target:
            still_owned = true
    # Vừa ghép hết mảnh của món đang chọn → chuyển sang món đầu danh sách.
    if not still_owned:
        _selected_target = (owned[0].item as ItemData).id.trim_prefix("frag_") if not owned.is_empty() else ""
    for entry: Dictionary in owned:
        _list.add_child(_row(entry.item, int(entry.count)))
    if owned.is_empty():
        var empty: Label = Label.new()
        empty.text = "Chưa có mảnh nào."
        empty.theme_type_variation = &"MutedLabel"
        _list.add_child(empty)
    _refresh_detail()


func _fragment_order(a: Dictionary, b: Dictionary) -> bool:
    var first: ItemData = a.item
    var second: ItemData = b.item
    var ready_a: bool = int(a.count) >= FragmentDB.required(first.id.trim_prefix("frag_"))
    var ready_b: bool = int(b.count) >= FragmentDB.required(second.id.trim_prefix("frag_"))
    if ready_a != ready_b:
        return ready_a
    return first.id < second.id


func _row(fragment: ItemData, count: int) -> Button:
    var target_id: String = fragment.id.trim_prefix("frag_")
    var target: ItemData = ItemDB.get_item(target_id)
    var required: int = FragmentDB.required(target_id)
    var color: Color = CozyTheme.RARITY.get(target.rarity, CozyTheme.INK)
    var row: Button = Button.new()
    row.custom_minimum_size.y = 88
    row.theme_type_variation = &"PrimaryButton" if target_id == _selected_target else &"GhostButton"
    row.accessibility_name = "%s, %d/%d, %s" % [target.item_name, count, required, target.rarity]
    row.pressed.connect(func() -> void:
        _selected_target = target_id
        refresh())
    var contents: HBoxContainer = HBoxContainer.new()
    contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(contents)
    contents.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    contents.offset_left = 8
    contents.offset_right = -8
    contents.add_child(ItemPortrait.make(fragment, 66))
    var column: VBoxContainer = VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    contents.add_child(column)
    var title: Label = CozyTheme.label_style(Label.new(), 20, color, true, 4)
    title.text = target.item_name + " · " + target.rarity
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    column.add_child(title)
    var status: HBoxContainer = HBoxContainer.new()
    status.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(status)
    var progress: ProgressBar = ProgressBar.new()
    progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
    progress.show_percentage = false
    progress.max_value = required
    progress.value = count
    progress.custom_minimum_size.y = 12
    progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    status.add_child(progress)
    var quantity: Label = CozyTheme.label_style(Label.new(), 17, CozyTheme.CREAM, true, 4)
    quantity.text = "%d/%d" % [count, required]
    status.add_child(quantity)
    if count >= required:
        var ready: Label = CozyTheme.label_style(Label.new(), 16, Color("#DDD0AE"), true, 4)
        ready.text = "Đủ để ghép"
        status.add_child(ready)
    return row


func _refresh_detail() -> void:
    for child: Node in _detail.get_children():
        _detail.remove_child(child)
        child.queue_free()
    if _selected_target.is_empty():
        return
    var target: ItemData = ItemDB.get_item(_selected_target)
    var fragment_id: String = "frag_" + _selected_target
    var fragment: ItemData = ItemDB.get_item(fragment_id)
    var spec: Dictionary = FragmentDB.specs()[_selected_target]
    var target_view: Control = _item_detail.call(target)
    target_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _detail.add_child(target_view)
    var regions: PackedStringArray = []
    for region: String in spec["regions"]:
        regions.append(REGIONS.get(region, region))
    var source: Label = Label.new()
    source.text = "Dạng mảnh · %s     Nguồn · %s" % [SHAPES[spec["shape"]], ", ".join(regions)]
    source.theme_type_variation = &"MutedLabel"
    source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _detail.add_child(source)
    var count: int = _stats.count_of(fragment_id)
    var missing: int = int(spec["count"]) - count
    var combine: Button = Button.new()
    combine.name = "FragmentCombine"
    combine.theme_type_variation = &"PrimaryButton"
    combine.custom_minimum_size.y = 88
    combine.disabled = missing > 0
    combine.text = "Thiếu %d mảnh" % missing if missing > 0 else "Ghép"
    combine.pressed.connect(_combine.bind(target))
    _detail.add_child(combine)
    var exchange: Button = Button.new()
    exchange.name = "FragmentExchange"
    exchange.theme_type_variation = &"GhostButton"
    exchange.text = "Đổi mảnh · %d lấy 1 mảnh cùng độ hiếm" % FragmentDB.EXCHANGE_COST
    exchange.custom_minimum_size.y = 58
    exchange.disabled = count < FragmentDB.EXCHANGE_COST or FragmentDB.exchange_options(fragment).is_empty()
    exchange.pressed.connect(_exchange.bind(fragment_id))
    _detail.add_child(exchange)


func _combine(target: ItemData) -> void:
    if _stats.combine_fragment(target.id):
        _show_toast("Đã ghép " + target.item_name)


func _exchange(fragment_id: String) -> void:
    var result: ItemData = _stats.exchange_fragment(fragment_id)
    if result != null:
        _show_toast("Nhận " + result.item_name)


func _show_toast(message: String) -> void:
    _toast.text = message
    _toast.show()
    if _toast_tween != null:
        _toast_tween.kill()
    _toast_tween = create_tween()
    _toast_tween.tween_interval(2.0)
    _toast_tween.tween_callback(_toast.hide)
