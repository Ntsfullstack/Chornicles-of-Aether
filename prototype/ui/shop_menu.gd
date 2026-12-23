class_name ShopMenu
extends Control
## Cửa hàng (Mua / Bán) và Lò rèn (+0 → +15).

signal closed
## Season pass C2: mỗi lần bấm rèn/tinh luyện đã thực hiện (game ghi nhận nhiệm vụ "forge").
signal forged(refining: bool, success: bool)

## [id vật phẩm, giá mua]
const STOCK := [
    ["stone_heal", 30], ["jar_mana", 30], ["axe_terracotta", 120],
    ["lantern_star", 150], ["compass_aether", 380], ["armor_bone", 520],
    ["short_sword_r", 100], ["round_shield_r", 130], ["spear_r", 150],
    ["dagger_r", 95], ["short_bow_r", 110], ["staff_ember_r", 110],
    ["gem_fire", 85], ["gem_earth", 85], ["key_basic", 18],
    ["appraisal_scroll", 25], ["reforge_stone", 140], ["stone_affix_lock", 480],
    ["rpg_pickaxe_01", 38], ["rpg_shovel_01", 30],
]
const CRAFT_STOCK: Dictionary = {
    "greatsword_ssr": {"gold": 340, "ore_silver": 4, "ore_gold": 1},
    "trident_ssr": {"gold": 340, "ore_silver": 4, "gem_water": 1},
    "tower_shield_ssr": {"gold": 350, "ore_silver": 4, "gem_dark": 1},
    "crossbow_ssr": {"gold": 340, "ore_silver": 4, "gem_metal": 1},
    "long_bow_ur": {"gold": 610, "ore_gold": 4, "gem_water": 2},
    "floating_orb_ur": {"gold": 610, "ore_gold": 4, "gem_dark": 2},
    "twin_daggers_ur": {"gold": 610, "ore_gold": 4, "gem_wood": 2},
    "war_scythe_ur": {"gold": 610, "ore_gold": 4, "gem_light": 2},
}
const MATERIAL_LABELS: Dictionary = {
    "iron": "Sắt", "copper": "Đồng", "steel": "Thép", "silver": "Bạc", "gold": "Vàng",
    "obsidian": "Hắc thạch", "ice": "Băng", "moss": "Rêu cổ", "wood": "Gỗ"
}

var stats: CharacterStats
var mode := "shop"   # shop | forge
var _brew_id: String = "potion_heal"
var _brew_count: int = 1
var _tab := 0        # shop: 0 Mua, 1 Bán
var _selected: Dictionary = {}
var _content: Control
var _gold_label: Label
var _toast: Label
var _toast_tween: Tween
var _title := ""
var _npc_line := ""
var _forge_option: int = 0
var _material_choice: String = "silver"
var _element_choice: String = "fire"
var _craft_choice: String = "greatsword_ssr"
var _affix_line: String = ""
var _reforge_result: Dictionary = {}
var _reforge_entry: Dictionary = {}


static func open(host: Node, character_stats: CharacterStats, menu_mode: String) -> ShopMenu:
    var m := ShopMenu.new()
    m.stats = character_stats
    m.mode = menu_mode
    host.add_child(m)
    m._build()
    return m


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    process_mode = Node.PROCESS_MODE_ALWAYS
    _title = {"shop": "Cửa Hàng Của Bram", "forge": "Lò Rèn Của Thợ Hagan",
        "cook": "Bếp Quán Trọ", "fisher": "Cá Tươi Bến Hải Đăng", "alchemy": "Vạc Giả Kim Của Bà Maren"}[mode]
    _npc_line = {"shop": "Hàng đi đường và đồ rèn Lam Vụ.", "forge": "Tinh luyện, rèn vũ khí, khảm nguyên tố và giám định.",
        "cook": "Chọn món và chuẩn bị đủ nguyên liệu.", "fisher": "Cá mới lên bờ sáng nay.", "alchemy": "Pha chế bình thuốc từ thảo dược và cá hiếm."}[mode]
    var dim := ColorRect.new()
    dim.color = Color(0.10, 0.06, 0.03, 0.78)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dim)
    # Lề né tai thỏ / Dynamic Island / thanh home trên điện thoại.
    var margin := SafeArea.new()
    margin.base_margin = Vector4(90, 50, 90, 50)
    margin.combine_max = true
    add_child(margin)
    _toast = Label.new()
    _toast.z_index = 1
    _toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _toast.visible = false
    _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast.theme_type_variation = &"GoldLabel"
    _toast.add_theme_stylebox_override("normal", CozyTheme.dark_inset(16))
    _toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    _toast.offset_left = -180.0
    _toast.offset_right = 180.0
    _toast.offset_top = -110.0
    _toast.offset_bottom = -38.0
    add_child(_toast)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(18))  # khung gỗ ngoài
    margin.add_child(panel)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 14)
    var paper := PanelContainer.new()  # lõi giấy da
    paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(26))
    panel.add_child(paper)
    paper.add_child(root)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 16)
    root.add_child(head)
    var titles := VBoxContainer.new()
    titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(titles)
    var t := Label.new()
    t.text = _title
    t.theme_type_variation = &"HeaderLabel"
    titles.add_child(t)
    var line := Label.new()
    line.text = _npc_line
    line.theme_type_variation = &"MutedLabel"
    titles.add_child(line)
    _gold_label = Label.new()
    _gold_label.theme_type_variation = &"GoldLabel"
    _gold_label.add_theme_font_size_override("font_size", 32)
    head.add_child(_gold_label)
    var close := Button.new()
    close.text = "Đóng"
    close.theme_type_variation = &"GhostButton"
    close.custom_minimum_size = Vector2(150, 64)
    close.pressed.connect(func():
        closed.emit()
        queue_free())
    head.add_child(close)
    root.add_child(HSeparator.new())
    _content = MarginContainer.new()
    _content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(_content)
    stats.changed.connect(_refresh)
    _refresh()


func _refresh() -> void:
    if not is_instance_valid(_content):
        return
    _gold_label.text = "Vàng: %d   " % stats.gold
    for c: Node in _content.get_children():
        _content.remove_child(c)
        c.queue_free()
    match mode:
        "forge": _build_forge()
        "cook": _build_cooking()
        "alchemy": _build_alchemy()
        _: _build_shop()


# ---------------- Cửa hàng ----------------
func _build_shop() -> void:
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    _content.add_child(col)
    var tabs := HBoxContainer.new()
    tabs.add_theme_constant_override("separation", 10)
    col.add_child(tabs)
    for i: int in 2:
        var b := Button.new()
        b.text = ["Mua", "Bán"][i]
        b.custom_minimum_size = Vector2(180, 60)
        b.theme_type_variation = &"PrimaryButton" if _tab == i else &"GhostButton"
        var idx := i
        b.pressed.connect(func():
            _tab = idx
            _refresh())
        tabs.add_child(b)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    var grid := GridContainer.new()
    grid.columns = 2
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 16)
    grid.add_theme_constant_override("v_separation", 12)
    scroll.add_child(grid)
    if _tab == 0:
        for s: Array in (FoodTreasure.stock(mode) if mode == "fisher" else _bram_stock()):
            var item := ItemDB.get_item(s[0])
            var price: int = s[1]
            grid.add_child(_row({"item": item, "count": 1, "plus": 0}, "%d vàng" % price, "Mua", stats.gold >= price,
                func():
                    stats.buy(item, price)
                    _show_toast("Đã mua %s" % item.item_name)))
    else:
        var any := false
        for entry in stats.inventory:
            if mode == "fisher" and not (Fishing.is_catch(entry.item.id) or entry.item.id in ["food_salmon", "food_halibut"]):
                continue
            if CharacterStats.sell_price(entry) <= 0:
                continue
            any = true
            var e: Dictionary = entry
            var label := "%d vàng" % CharacterStats.sell_price(e)
            if int(e.count) > 1:
                label += "  (có %d)" % int(e.count)
            grid.add_child(_row(e, label, "Bán", true, func():
                stats.sell(e)
                _show_toast("Đã bán %s" % e.item.item_name)))
        if not any:
            var l := Label.new()
            l.text = "Chưa có cá để bán." if mode == "fisher" else "Túi đồ trống. Đồ đang mặc không bán được."
            l.theme_type_variation = &"MutedLabel"
            grid.add_child(l)


static func _bram_stock() -> Array:
    var stock: Array = STOCK + FoodTreasure.stock("shop")
    for recipe: Dictionary in WeaponForge.recipes():
        var tier: int = WeaponForge.tier_for_recipe(recipe)
        if tier in [1, 2] and not recipe.get("tool", false):
            stock.append([recipe["id"], 60 + tier * 30])
    return stock


func _build_cooking() -> void:
    var scroll: ScrollContainer = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _content.add_child(scroll)
    var list: VBoxContainer = VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 12)
    scroll.add_child(list)
    var recipes: Dictionary = FoodTreasure.data()["cooking"]
    for id: String in recipes:
        var item: ItemData = ItemDB.get_item(id)
        var cost: Dictionary = recipes[id]
        var ingredients: Array[String] = []
        for key: String in cost:
            ingredients.append("%s %d/%d" % [ItemDB.get_item(key).item_name, stats.count_of(key), int(cost[key])])
        list.add_child(_row({"item": item, "plus": 0}, " · ".join(ingredients), "Nấu", stats.has_cost(cost),
            func():
                if stats.cook(id):
                    _show_toast("Đã nấu " + item.item_name)))

func _build_alchemy() -> void:
    var columns: HBoxContainer = HBoxContainer.new()
    columns.add_theme_constant_override("separation", 32)
    _content.add_child(columns)
    var list: VBoxContainer = _alchemy_column(columns)
    var detail: VBoxContainer = _alchemy_column(columns)
    var recipes: Dictionary = FoodTreasure.data()["alchemy"]
    for id: String in recipes:
        var recipe: Dictionary = recipes[id]
        var item: ItemData = ItemDB.get_item(id)
        var choice: Button = Button.new()
        choice.text = item.item_name
        choice.custom_minimum_size.y = 72
        choice.theme_type_variation = &"PrimaryButton" if _brew_id == id else &"GhostButton"
        if not stats.alchemy_unlocked(recipe):
            choice.text += " · Cần " + ItemDB.get_item(str(recipe["unlock"])).item_name
            choice.modulate.a = 0.65
        choice.pressed.connect(func() -> void:
            _brew_id = id
            _refresh())
        list.add_child(choice)
    list.add_child(HSeparator.new())
    list.add_child(_forge_text("Nguyên liệu của Bà Maren", &"HeaderLabel"))
    for stock: Array in FoodTreasure.stock("alchemy"):
        var item: ItemData = ItemDB.get_item(stock[0])
        var price: int = stock[1]
        var already_known: bool = item.effect.get("recipe_book", false) and (stats.known_recipes.has(item.id) or stats.count_of(item.id) > 0)
        list.add_child(_row({"item": item, "plus": 0}, "%d vàng" % price, "Mua", stats.gold >= price and not already_known,
            func() -> void:
                if stats.buy(item, price):
                    _show_toast("Đã mua " + item.item_name)))
    _build_brew_detail(detail, recipes[_brew_id])


func _alchemy_column(parent: HBoxContainer) -> VBoxContainer:
    var scroll: ScrollContainer = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(scroll)
    var column: VBoxContainer = VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 12)
    scroll.add_child(column)
    return column


func _build_brew_detail(detail: VBoxContainer, recipe: Dictionary) -> void:
    var potion: ItemData = ItemDB.get_item(_brew_id)
    var portrait: Control = _icon(potion, 104)
    portrait.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    detail.add_child(portrait)
    detail.add_child(_forge_text(potion.item_name, &"HeaderLabel"))
    detail.add_child(_forge_text(FoodTreasure.effect_text(potion.effect)))
    var unlocked: bool = stats.alchemy_unlocked(recipe)
    if not unlocked:
        detail.add_child(_forge_text("Cần " + ItemDB.get_item(str(recipe["unlock"])).item_name))
    var picker: HBoxContainer = HBoxContainer.new()
    detail.add_child(picker)
    for count: int in [1, 5]:
        var quantity: Button = Button.new()
        quantity.text = "×%d" % count
        quantity.custom_minimum_size = Vector2(100, 88)
        quantity.theme_type_variation = &"PrimaryButton" if count == _brew_count else &"GhostButton"
        quantity.pressed.connect(func() -> void:
            _brew_count = count
            _refresh())
        picker.add_child(quantity)
    var cost: Dictionary = stats.brew_cost(recipe, _brew_count)
    for key: String in cost:
        var label: String = "Vàng" if key == "gold" else ItemDB.get_item(key).item_name
        var have: int = stats.gold if key == "gold" else stats.count_of(key)
        detail.add_child(_forge_text("%s · %d/%d" % [label, have, int(cost[key])]))
    var brew: Button = Button.new()
    brew.text = "Pha chế"
    brew.theme_type_variation = &"PrimaryButton"
    brew.custom_minimum_size.y = 96
    brew.disabled = not unlocked or not stats.has_cost(cost)
    var count_to_brew: int = _brew_count
    brew.pressed.connect(func() -> void:
        if stats.brew(potion.id, count_to_brew):
            _show_toast("Đã pha chế %s ×%d" % [potion.item_name, count_to_brew]))
    detail.add_child(brew)


func _row(entry: Dictionary, price_text: String, action: String, enabled: bool, cb: Callable) -> Control:
    var item: ItemData = entry.item
    var panel := PanelContainer.new()
    panel.theme_type_variation = &"DialoguePanel"
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.custom_minimum_size = Vector2(420.0, 142.0)
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 16)
    panel.add_child(h)
    h.add_child(_icon(item, 96))
    var info := VBoxContainer.new()
    info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    h.add_child(info)
    var nm := Label.new()
    nm.text = CharacterStats.entry_name(entry)
    nm.add_theme_color_override("font_color", CozyTheme.RARITY.get(item.rarity, CozyTheme.INK))
    nm.add_theme_font_size_override("font_size", 28)
    info.add_child(nm)
    var sub := Label.new()
    sub.text = "%s · %s" % [item.slot_name(), _stat_summary(entry)]
    sub.theme_type_variation = &"MutedLabel"
    sub.add_theme_font_size_override("font_size", 19)
    sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    info.add_child(sub)
    var price := Label.new()
    price.text = price_text
    price.theme_type_variation = &"GoldLabel"
    info.add_child(price)
    var b := Button.new()
    b.text = action
    b.theme_type_variation = &"PrimaryButton"
    b.custom_minimum_size = Vector2(130, 70)
    b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    b.disabled = not enabled
    b.pressed.connect(cb)
    h.add_child(b)
    return panel


# ---------------- Lò rèn ----------------
func _build_forge() -> void:
    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 24)
    _content.add_child(body)
    var left := VBoxContainer.new()
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 10)
    body.add_child(left)
    var hint := Label.new()
    hint.text = "Chọn trang bị trong túi hoặc đang dùng."
    hint.theme_type_variation = &"MutedLabel"
    left.add_child(hint)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 10)
    scroll.add_child(list)
    var entries: Array = []
    if not stats.owns_entry(_selected):
        _selected = {}
    for slot in stats.equipped:
        if stats.equipped[slot] != null:
            entries.append([stats.equipped[slot], "Đang mặc"])
    for e in stats.inventory:
        if e.item.category == "equipment":
            entries.append([e, "Trong túi"])
    for pair in entries:
        if _selected.is_empty():
            _selected = pair[0]
        list.add_child(_forge_row(pair[0], pair[1]))
    const SHARD_PRICE: int = 900
    var shard: ItemData = ItemDB.get_item("aether_shard")
    var buy_shard: Button = Button.new()
    buy_shard.text = "Mua %s · %d vàng" % [shard.item_name, SHARD_PRICE]
    buy_shard.custom_minimum_size.y = 56
    buy_shard.theme_type_variation = &"PrimaryButton"
    buy_shard.disabled = stats.gold < SHARD_PRICE
    buy_shard.pressed.connect(func():
        if stats.buy(shard, SHARD_PRICE):
            _show_toast("Đã mua " + shard.item_name))
    left.add_child(buy_shard)
    var detail_scroll: ScrollContainer = ScrollContainer.new()
    detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    body.add_child(detail_scroll)
    detail_scroll.add_child(_forge_detail())


func _forge_row(entry: Dictionary, where: String) -> Control:
    var b := Button.new()
    b.custom_minimum_size = Vector2(0, 104)
    b.toggle_mode = true
    b.button_pressed = is_same(entry, _selected)
    var h := HBoxContainer.new()
    h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    h.offset_left = 14
    h.offset_right = -14
    h.add_theme_constant_override("separation", 14)
    h.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(h)
    h.add_child(_icon(entry.item, 80))
    var nm := Label.new()
    nm.text = CharacterStats.entry_name(entry)
    nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var refined_gold: bool = int(entry.get("plus", 0)) >= CharacterStats.SAFE_REFINE_PLUS
    nm.add_theme_color_override("font_color", CharacterMenu.REFINE_GOLD if refined_gold else CozyTheme.RARITY.get(entry.item.rarity, CozyTheme.INK))
    h.add_child(nm)
    var w := Label.new()
    w.text = where + ("  ·  Chưa giám định" if CharacterStats.needs_appraisal(entry) else "")
    w.theme_type_variation = &"MutedLabel"
    h.add_child(w)
    b.pressed.connect(func():
        _selected = entry
        _refresh())
    return b


func _forge_detail() -> Control:
    var panel: PanelContainer = PanelContainer.new()
    panel.theme_type_variation = &"DialoguePanel"
    panel.custom_minimum_size.x = 690
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    # Cuộn dọc: tinh luyện cao cần nhiều dòng (tỉ lệ, 4 loại nguyên liệu) — nút không bị cắt ở 720p.
    var detail_scroll: ScrollContainer = ScrollContainer.new()
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_child(detail_scroll)
    var col: VBoxContainer = VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 8)
    detail_scroll.add_child(col)
    var operations: OptionButton = OptionButton.new()
    operations.add_item("Tinh luyện")
    operations.add_item("Đổi chất liệu")
    operations.add_item("Khảm nguyên tố")
    operations.add_item("Rèn vũ khí mới")
    operations.add_item("Nâng bậc RPG")
    operations.add_item("Ghép ngọc")
    operations.add_item("Giám định")
    operations.add_item("Đổi chỉ số ẩn")
    operations.select(_forge_option)
    operations.item_selected.connect(func(index: int):
        _forge_option = index
        _refresh())
    col.add_child(operations)
    var entry: Dictionary = _selected
    var after: Dictionary = entry.duplicate()
    var cost: Dictionary = {}
    var action: Callable
    var action_title: String = operations.get_item_text(_forge_option)
    var available: bool = true
    if _forge_option == 3:
        var picker: OptionButton = OptionButton.new()
        var craft_stock: Dictionary = VillageMeta.craft_stock(CRAFT_STOCK)  # Village meta C1: Lò Rèn Cấp 5 mở thêm UR
        if not craft_stock.has(_craft_choice):
            _craft_choice = str(CRAFT_STOCK.keys()[0])
        for key: String in craft_stock:
            var item: ItemData = ItemDB.get_item(key)
            picker.add_item("%s · %s" % [item.item_name, item.rarity_name()])
            picker.set_item_metadata(picker.item_count - 1, key)
            if key == _craft_choice:
                picker.select(picker.item_count - 1)
        picker.item_selected.connect(func(index: int):
            _craft_choice = str(picker.get_item_metadata(index))
            _refresh.call_deferred())
        col.add_child(picker)
        var craft_item: ItemData = ItemDB.get_item(_craft_choice)
        cost = craft_stock[_craft_choice]
        var equipped: Variant = stats.equipped.get("weapon")
        entry = equipped if equipped is Dictionary else {}
        after = {"item": craft_item, "plus": 0}
        action = func() -> bool: return stats.craft_weapon(craft_item, cost)
    elif _forge_option == 5:
        _element_picker(col)
        var element: String = _element_choice
        var gem: ItemData = ItemDB.get_item("gem_" + element)
        entry = {}
        after = {"item": gem, "plus": 0}
        cost = {"shard_" + element: 5}
        action = func() -> bool: return stats.combine_shards(element)
    elif entry.is_empty():
        col.add_child(_forge_text("Chưa có trang bị nào."))
        return panel
    else:
        var item: ItemData = entry.item
        if _forge_option >= 6:
            _affix_panel(col, entry, _forge_option == 7)
            return panel
        match _forge_option:
            1:
                if item.slot != "weapon":
                    col.add_child(_forge_text("Chọn một vũ khí để đổi chất liệu."))
                    return panel
                _forge_picker(col, CharacterStats.MATERIAL_COSTS.keys(), MATERIAL_LABELS, _material_choice, func(key: String): _material_choice = key)
                var material: String = _material_choice
                after["material"] = material
                available = material != str(entry.get("material", item.material))
                cost = CharacterStats.MATERIAL_COSTS[material] if available else {}
                action = func() -> bool: return stats.change_weapon_material(entry, material)
            4:
                var next_item: ItemData = CharacterStats.next_weapon_tier(entry)
                if next_item == null:
                    col.add_child(_forge_text("Chọn vũ khí RPG từ bậc 1 đến bậc 6."))
                    return panel
                after["item"] = next_item
                var old_material: String = str(entry.get("material", item.material))
                var old_element: String = str(entry.get("weapon_element", item.weapon_element))
                after["material"] = next_item.material if old_material == item.material else old_material
                after["weapon_element"] = next_item.weapon_element if old_element in ["none", ""] else old_element
                cost = CharacterStats.weapon_tier_cost(entry)
                action = func() -> bool: return stats.upgrade_weapon_tier(entry)
            2:
                if item.slot != "weapon":
                    col.add_child(_forge_text("Chọn một vũ khí để khảm nguyên tố."))
                    return panel
                _element_picker(col)
                var element: String = _element_choice
                after["weapon_element"] = element
                available = element != str(entry.get("weapon_element", item.weapon_element))
                cost = {"gem_" + element: 1} if available else {}
                col.add_child(_icon(ItemDB.get_item("gem_" + element), 58))
                action = func() -> bool: return stats.imbue_weapon_element(entry, element)
            _:
                available = int(entry.get("plus", 0)) < CharacterStats.MAX_PLUS
                after["plus"] = mini(int(entry.get("plus", 0)) + 1, CharacterStats.MAX_PLUS)
                cost = CharacterStats.upgrade_cost(entry) if available else {}
                action = func() -> bool: return stats.upgrade(entry)
                # Đợt A3: lần tinh luyện đầu tiên ở Lò Rèn Hagan miễn phí.
                if available and stats.free_upgrade_available(entry):
                    cost = {}
                    action_title = "Tinh luyện · Miễn phí lần đầu"
                    action = func() -> bool: return stats.upgrade_free(entry)
                    var free_note: Label = _forge_text("Miễn phí lần đầu · Hagan tặng bạn một lần rèn +1", &"GoldLabel")
                    free_note.name = "FreeForgeNote"
                    col.add_child(free_note)
    var next: ItemData = after.item
    var heading: Label = _forge_text(CharacterStats.entry_name(after), &"HeaderLabel")
    heading.add_theme_font_size_override("font_size", 26)
    col.add_child(heading)
    if next.slot == "weapon":
        var data: Dictionary = WeaponForge.for_entry(after)
        var preview: WeaponPreview = WeaponPreview.new()
        preview.custom_minimum_size.y = 245 if _forge_option != 0 or int(after.get("plus", 0)) <= 5 else 150
        col.add_child(preview)
        preview.show_weapon(data)
        col.add_child(_forge_text("%s   ·   %s   ·   %s" % [
            next.rarity_name(), MATERIAL_LABELS.get(data["material"], ""), Elements.display_name(str(data["element"]))]))
        col.add_child(_forge_text(WeaponTypes.summary(next.weapon_class)))
    else:
        col.add_child(_icon(next, 95))
    var changes: Array[String] = []
    for key: String in ["atk", "armor", "hp", "mana", "dodge", "crit"]:
        var before: float = CharacterStats.entry_stat(entry, key) if not entry.is_empty() else 0.0
        var result: float = CharacterStats.entry_stat(after, key)
        if not is_zero_approx(before) or not is_zero_approx(result):
            var name: String = {"atk": "Tấn công", "armor": "Giáp", "hp": "HP", "mana": "Mana", "dodge": "Né", "crit": "Chí mạng"}[key]
            changes.append("%s %.1f → %.1f" % [name, before, result])
    var stat_line: Label = _forge_text("   ·   ".join(changes))
    stat_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(stat_line)
    if _forge_option == 0 and available:
        var base_rate: float = CharacterStats.refine_base_rate(int(entry.get("plus", 0)))
        var pity: int = int(entry.get("refine_fails", 0)) * 10
        var chance: String = "Tỉ lệ %d%%" % roundi(base_rate * 100.0)
        if pity > 0:
            chance += " (+%d%% bù) · %d%% thực tế" % [pity, roundi(stats.refine_rate(entry) * 100.0)]
        col.add_child(_forge_text(chance))
        _village_forge_note(col, stats.refine_rate(entry))  # Village meta C1
    _cost_lines(col, cost)
    var forge: Button = Button.new()
    if _forge_option == 0:
        forge.name = "RefineButton"
    forge.text = action_title if available else "Đã đạt mức này"
    forge.custom_minimum_size.y = 56
    forge.theme_type_variation = &"PrimaryButton"
    forge.disabled = not available or not stats.has_cost(cost)
    var refining: bool = _forge_option == 0
    forge.pressed.connect(func():
        if refining and not stats.can_upgrade(entry) and not stats.free_upgrade_available(entry):
            return
        var rate_before: float = stats.refine_rate(entry) if refining else 1.0
        var success: bool = action.call()
        if refining and not success:
            success = VillageMeta.refine_rescue(stats, entry, rate_before)  # Village meta C1: Lò Rèn cộng tỉ lệ
        if refining or success:
            forged.emit(refining, success)  # Season pass C2
        if refining:
            var plus: int = int(entry.get("plus", 0))
            _show_toast(("Tinh luyện thành công +%d" if success else "Thất bại — giữ nguyên +%d") % plus)
        elif success:
            _show_toast("Thành công · " + CharacterStats.entry_name(after)))
    col.add_child(forge)
    return panel


# ---------------- Giám định / đổi chỉ số ẩn ----------------
func _affix_panel(col: VBoxContainer, entry: Dictionary, reforge: bool) -> void:
    var item: ItemData = entry.item
    var color: Color = CozyTheme.RARITY.get(item.rarity, CozyTheme.INK)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 14)
    col.add_child(head)
    head.add_child(_icon(item, 88))
    var titles := VBoxContainer.new()
    titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(titles)
    var name_label: Label = _forge_text(CharacterStats.entry_name(entry), &"HeaderLabel")
    name_label.add_theme_font_size_override("font_size", 26)
    name_label.add_theme_color_override("font_color", color)
    titles.add_child(name_label)
    var rule: Dictionary = AffixDB.rule(item.rarity)
    titles.add_child(_forge_text("%s · %d chỉ số ẩn · đã rèn lại %d lần" % [item.rarity_name(), int(rule["count"]), int(entry.get("reforges", 0))]))
    var affixes: Dictionary = entry.get("affixes", {})
    if affixes.is_empty():
        col.add_child(_forge_text("Món này không có chỉ số ẩn."))
        return
    var hidden: bool = CharacterStats.needs_appraisal(entry)
    if not is_same(_reforge_entry, entry):
        _reforge_entry = entry
        _reforge_result = {}
        _affix_line = ""
    if _affix_line.is_empty() or not affixes.has(_affix_line):
        _affix_line = str(affixes.keys()[0])
    for id: String in affixes:
        col.add_child(_affix_row(id, float(affixes[id]), hidden, reforge and not hidden))
    if not reforge:
        if not hidden:
            col.add_child(_forge_text("Đã giám định. Chỉ số ẩn đang có hiệu lực."))
            return
        var cost: Dictionary = stats.appraise_cost(entry)
        _cost_lines(col, cost)
        var button: Button = Button.new()
        button.name = "AppraiseButton"
        button.text = "Giám định"
        button.custom_minimum_size.y = 56
        button.theme_type_variation = &"PrimaryButton"
        button.disabled = not stats.has_cost(cost)
        button.pressed.connect(func():
            if stats.appraise(entry):
                _show_toast("Đã giám định · " + CharacterStats.entry_name(entry)))
        col.add_child(button)
        return
    if hidden:
        col.add_child(_forge_text("Cần giám định trước khi rèn lại chỉ số ẩn."))
        return
    if not _reforge_result.is_empty():
        _reforge_choice(col, entry)
        return
    col.add_child(_forge_text("Chọn một dòng rồi rèn lại. Các dòng khác giữ nguyên; dòng mới khác nhóm và vừa ngân sách độ hiếm."))
    var reforge_cost: Dictionary = stats.reforge_cost(entry)
    # Fix B: chi phí gọn một hàng + nút Rèn lại và Khóa Dòng cạnh nhau → vũ khí 4 dòng vẫn thấy cả hai nút
    # mà không phải cuộn.
    var costs := HFlowContainer.new()
    costs.name = "ReforgeCosts"
    costs.add_theme_constant_override("h_separation", 22)
    col.add_child(costs)
    _cost_lines(costs, reforge_cost)
    var actions := HBoxContainer.new()
    actions.name = "ReforgeActions"
    actions.add_theme_constant_override("separation", 12)
    var forge: Button = Button.new()
    forge.name = "ReforgeButton"
    forge.text = "Rèn lại dòng đã chọn"
    forge.custom_minimum_size.y = 56
    forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    forge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    forge.theme_type_variation = &"PrimaryButton"
    forge.disabled = not stats.can_reforge(entry, _affix_line)
    forge.pressed.connect(func():
        var paid_gold: int = int(stats.reforge_cost(entry).get("gold", 0))
        _reforge_result = stats.reforge_affix(entry, _affix_line)
        if not _reforge_result.is_empty():
            _village_reforge_refund(paid_gold)  # Village meta C1: Lò Rèn hoàn một phần vàng
        _refresh())
    actions.add_child(forge)
    _affix_lock_controls(col, entry, costs, actions)  # Items B6: Khóa 1 Dòng Affix khi tẩy lại


func _affix_row(id: String, value: float, hidden: bool, selectable: bool) -> Control:
    var b: Button = Button.new()
    b.name = "AffixRow_" + id
    b.custom_minimum_size = Vector2(0, 52)
    b.toggle_mode = selectable
    b.button_pressed = selectable and id == _affix_line
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    var q: float = AffixDB.quality(id, value)
    if hidden:
        b.text = "   ???   Chưa giám định"
    else:
        b.text = "%s%s      %s" % ["  ▶  " if selectable and id == _affix_line else "      ", AffixDB.format_line(id, value), _quality_name(q)]
        b.add_theme_color_override("font_color", _quality_color(q))
        b.add_theme_color_override("font_pressed_color", _quality_color(q))
        b.add_theme_color_override("font_hover_color", _quality_color(q))
    if selectable and id == _affix_line:
        var picked := StyleBoxFlat.new()
        picked.bg_color = Color("#FFF1CC")
        picked.border_color = CozyTheme.AMBER
        picked.set_border_width_all(3)
        picked.set_corner_radius_all(10)
        for state in ["normal", "hover", "pressed", "focus"]:
            b.add_theme_stylebox_override(state, picked)
    if selectable:
        b.pressed.connect(func():
            _affix_line = id
            _refresh())
    else:
        b.focus_mode = Control.FOCUS_NONE
        b.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return b


func _reforge_choice(col: VBoxContainer, entry: Dictionary) -> void:
    var affixes: Dictionary = entry.get("affixes", {})
    var old_value: float = float(affixes.get(_affix_line, 0.0))
    var new_id: String = str(_reforge_result["id"])
    var new_value: float = float(_reforge_result["value"])
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 16))
    col.add_child(card)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)
    card.add_child(box)
    box.add_child(_forge_text("Kết quả rèn lại", &"HeaderLabel"))
    var old_line: Label = _forge_text("Cũ:   " + AffixDB.format_line(_affix_line, old_value))
    old_line.add_theme_color_override("font_color", _quality_color(AffixDB.quality(_affix_line, old_value)))
    box.add_child(old_line)
    var new_line: Label = _forge_text("Mới:  " + AffixDB.format_line(new_id, new_value) + "   " + _quality_name(AffixDB.quality(new_id, new_value)))
    new_line.add_theme_font_size_override("font_size", 24)
    new_line.add_theme_color_override("font_color", _quality_color(AffixDB.quality(new_id, new_value)))
    box.add_child(new_line)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    box.add_child(row)
    var keep_new: Button = Button.new()
    keep_new.name = "KeepNewAffix"
    keep_new.text = "Giữ dòng mới"
    keep_new.custom_minimum_size = Vector2(200, 56)
    keep_new.theme_type_variation = &"PrimaryButton"
    keep_new.pressed.connect(func():
        var old_id: String = _affix_line
        _affix_line = new_id
        _reforge_result = {}
        stats.apply_reforge(entry, old_id, {"id": new_id, "value": new_value})
        _show_toast("Đã đổi · " + AffixDB.format_line(new_id, new_value)))
    row.add_child(keep_new)
    var keep_old: Button = Button.new()
    keep_old.name = "KeepOldAffix"
    keep_old.text = "Giữ dòng cũ"
    keep_old.custom_minimum_size = Vector2(200, 56)
    keep_old.pressed.connect(func():
        _reforge_result = {}
        _refresh())
    row.add_child(keep_old)


func _cost_lines(col: Container, cost: Dictionary) -> void:
    for key: String in cost:
        var have: int = stats.gold if key == "gold" else stats.count_of(key)
        var label: Label = _forge_text("%s   %d / %d" % ["Vàng" if key == "gold" else ItemDB.get_item(key).item_name, have, int(cost[key])])
        label.add_theme_color_override("font_color", CozyTheme.GOOD if have >= int(cost[key]) else CozyTheme.BAD)
        if col is FlowContainer:  # hàng chi phí gọn: mỗi mục giữ trên một dòng
            label.autowrap_mode = TextServer.AUTOWRAP_OFF
        col.add_child(label)


func _quality_name(q: float) -> String:
    return "Tuyệt phẩm" if q >= 0.85 else ("Tốt" if q >= 0.5 else "Thường")


func _quality_color(q: float) -> Color:
    return Color("#C8741F") if q >= 0.85 else (Color("#3E8E3A") if q >= 0.5 else CozyTheme.INK_SOFT)


func _element_picker(col: Control) -> void:
    var names: Dictionary = {}
    for key: String in FoodTreasure.GEM_ELEMENTS:
        names[key] = Elements.display_name(key)
    _forge_picker(col, FoodTreasure.GEM_ELEMENTS, names, _element_choice, func(key: String): _element_choice = key)


func _forge_picker(parent: Control, keys: Array, labels: Dictionary, selected: String, choose: Callable) -> void:
    var picker: OptionButton = OptionButton.new()
    for key: String in keys:
        picker.add_item(str(labels[key]))
        picker.set_item_metadata(picker.item_count - 1, key)
        if key == selected:
            picker.select(picker.item_count - 1)
    picker.item_selected.connect(func(index: int):
        choose.call(str(picker.get_item_metadata(index)))
        _refresh.call_deferred())
    parent.add_child(picker)


func _forge_text(value: String, variation: StringName = &"MutedLabel") -> Label:
    var label: Label = Label.new()
    label.text = value
    label.theme_type_variation = variation
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label


# ---------------- Tiện ích ----------------
func _icon(item: ItemData, px: int) -> Control:
    var bg := PanelContainer.new()
    bg.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.RARITY.get(item.rarity, CozyTheme.WOOD)))
    var t: ItemPortrait = ItemPortrait.make(item, px)
    bg.add_child(t)
    return bg


func _stat_summary(entry: Dictionary) -> String:
    var item: ItemData = entry.item
    if item.category == "consumable":
        return FoodTreasure.effect_text(item.effect)
    if item.category == "material":
        return item.description
    var parts: Array[String] = []
    if item.slot == "weapon":
        parts.append(Loc.t(str(WeaponTypes.profile(item.weapon_class).name)))
    for key in ["atk", "hp", "mana", "armor", "dodge", "crit"]:
        var v := CharacterStats.entry_stat(entry, key)
        if v != 0.0:
            # Fix B: chữ viết tắt qua bản dịch (chuỗi ghép bằng ", " nên nhãn không tự dịch được từng phần).
            var n: String = Loc.t({"hp": "HP", "mana": "Mana", "atk": "TC", "armor": "Giáp", "dodge": "Né", "crit": "CM"}[key])
            parts.append("%s %s%s" % [n, ("+" if v > 0 else ""), ("%.1f%%" % v) if key in ["dodge", "crit"] else str(roundi(v))])
    return ", ".join(parts)


func _show_toast(message: String) -> void:
    if _toast == null:
        return
    _toast.text = message
    _toast.visible = true
    _toast.modulate.a = 1.0
    if _toast_tween != null:
        _toast_tween.kill()
    _toast_tween = create_tween()
    _toast_tween.tween_interval(1.5)
    _toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.25)
    _toast_tween.tween_callback(func(): _toast.visible = false)


# ---------------- Items (Đợt B6): Khóa 1 Dòng Affix khi tẩy lại ----------------
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")


## Giữ nguyên dòng đang chọn (▶), tung lại mọi dòng còn lại; tốn thêm 1 Đá Khóa Dòng.
## Fix B: đá khóa thêm vào hàng chi phí, nút Khóa đứng cạnh nút Rèn lại, mô tả ngắn ngay dưới hai nút.
func _affix_lock_controls(col: VBoxContainer, entry: Dictionary, costs: Container, actions: HBoxContainer) -> void:
    col.add_child(actions)
    var affixes: Dictionary = entry.get("affixes", {})
    if affixes.size() < 2 or not affixes.has(_affix_line):
        return
    var reforge_cost: Dictionary = stats.reforge_cost(entry)
    var cost: Dictionary = ItemsItemization.lock_reforge_cost(stats, entry)
    var extra: Dictionary = {}  # phần chỉ Khóa Dòng mới cần (Đá Khóa Dòng)
    for key: String in cost:
        if int(cost[key]) != int(reforge_cost.get(key, 0)):
            extra[key] = cost[key]
    _cost_lines(costs, extra)
    var lock: Button = Button.new()
    lock.name = "LockRerollButton"
    lock.text = "Khóa dòng & tẩy lại"
    lock.custom_minimum_size.y = 56
    lock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lock.disabled = not ItemsItemization.can_lock_reforge(stats, entry, _affix_line)
    lock.pressed.connect(func():
        var kept: String = _affix_line
        var paid_gold: int = int(ItemsItemization.lock_reforge_cost(stats, entry).get("gold", 0))
        if not ItemsItemization.lock_reforge(stats, entry, kept).is_empty():
            _village_reforge_refund(paid_gold)  # Village meta C1
            _show_toast(Loc.t("Đã tẩy lại · giữ %s") % Loc.t(AffixDB.format_line(kept, float((entry.get("affixes", {}) as Dictionary).get(kept, 0.0))))))
    actions.add_child(lock)
    var info: Label = _forge_text(Loc.t("Khóa Dòng: giữ nguyên %s, tẩy lại %d dòng còn lại.") % [Loc.t(AffixDB.format_line(_affix_line, float(affixes[_affix_line]))), affixes.size() - 1])
    info.name = "AffixLockInfo"
    col.add_child(info)


# ---------- Village meta (Đợt C1): hiệu ứng Lò Rèn Hagan ----------
## Cấp Lò Rèn của nhân vật đang chơi (prototype/rpg/village_meta.gd, VillageMeta.active):
## + tỉ lệ tinh luyện từ +10 (refine_rescue), hoàn % vàng tẩy dòng, Cấp 5 mở thêm công thức UR (craft_stock).
const VillageMeta := preload("res://prototype/rpg/village_meta.gd")

func _village_forge_note(col: Control, rate: float) -> void:
    var bonus: float = VillageMeta.active_refine_bonus()
    if bonus <= 0.0 or rate >= 1.0:
        return
    var note: Label = _forge_text(Loc.t("Lò Rèn Hagan Cấp %d: +%d%% · tổng %d%%") % [VillageMeta.active_forge_level(),
        roundi(bonus * 100.0), roundi(minf(1.0, rate + bonus) * 100.0)], &"GoldLabel")
    note.name = "VillageForgeNote"
    col.add_child(note)

func _village_reforge_refund(paid_gold: int) -> void:
    var refund: int = VillageMeta.reforge_refund(stats, paid_gold)
    if refund > 0:
        _show_toast(Loc.t("Lò Rèn Hagan hoàn %d vàng") % refund)
