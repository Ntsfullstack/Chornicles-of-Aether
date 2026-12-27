class_name JournalTabs
extends RefCounted
## Hai tab trong menu nhân vật: Sổ Tay Quái Vật (lọc vùng · lưới thẻ chân dung · chi tiết)
## và Thành Tựu (tổng tiến độ + danh hiệu · nhóm · thẻ có icon, thanh tiến độ, thưởng).
## Lựa chọn (vùng/loài/nhóm) giữ qua các lần dựng lại tab.

const PORTRAITS := "res://assets/ui/bestiary/"
const ACHIEVEMENT_ICONS := "res://assets/icons/achievements/"
const Release := preload("res://prototype/rpg/release_gate.gd")
const REGION_ORDER: Array[String] = ["r1_forest", "r2_coast", "r3_swamp", "r8_mushroom", "r4_peak", "r9_snowfield", "r5_isles", "r6_temple", "r7_highland", "r10_glass", "r11_abyss", ""]
const REGION_NAMES: Dictionary = {
    "r1_forest": "Rừng Lam Vụ", "r2_coast": "Bờ Biển Hải Đăng", "r3_swamp": "Đầm Lầy Sương Mực",
    "r4_peak": "Đỉnh Tinh Tú", "r5_isles": "Quần Đảo Hải Tặc", "r6_temple": "Thánh Điện Nhật Nguyệt",
    "r7_highland": "Cao Nguyên Rồng Ngủ", "r8_mushroom": "Rừng Nấm Phát Quang", "r9_snowfield": "Đồng Tuyết Gió Bấc", "r10_glass": "Sa Mạc Gương Vỡ", "r11_abyss": "Vực Thẳm", "": "Hầm & Khác",
}
const REGION_SHORT: Dictionary = {
    "r1_forest": "Rừng Lam Vụ", "r2_coast": "Bờ Biển", "r3_swamp": "Đầm Lầy", "r4_peak": "Đỉnh Tinh Tú",
    "r5_isles": "Quần Đảo", "r6_temple": "Thánh Điện", "r7_highland": "Cao Nguyên", "r8_mushroom": "Rừng Nấm", "r9_snowfield": "Đồng Tuyết", "r10_glass": "Sa Mạc Gương", "r11_abyss": "Vực Thẳm", "": "Hầm & Khác",
}
const ROLE_NAMES: Dictionary = {"melee": "Cận chiến", "ranged": "Đánh xa", "ranged_kite": "Đánh xa, giữ khoảng cách",
    "tank": "Chịu đòn", "flank": "Đánh bọc sườn", "charger": "Lao húc", "support": "Hỗ trợ", "caster": "Phép thuật",
    "summoner": "Triệu hồi", "exploder": "Tự nổ", "boss": "Trùm", "boss_guard": "Hộ vệ trùm"}
const GOLD := Color("#D9A12B")
const PIP_OFF := Color("#CDB68A")
const CARD_SIZE := Vector2(176, 236)

static var _region: String = "all"
static var _species: String = ""
static var _category: String = "all"
static var _regions_cache: Dictionary = {}


# =====================================================================
# Thành phần dùng chung
# =====================================================================
static func _label(text: String, size: int, color: Color, bold: bool = false) -> Label:
    var label := CozyTheme.label_style(Label.new(), size, color, bold, 0)
    label.text = text
    return label


static func _wrap(label: Label) -> Label:
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return label


static func _bar(value: float, maximum: float, color: String, height: float) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.show_percentage = false
    bar.max_value = maxf(1.0, maximum)
    bar.value = clampf(value, 0.0, bar.max_value)
    bar.custom_minimum_size = Vector2(0, height)
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_theme_stylebox_override("fill", CozyTheme.bar_box(color))
    bar.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    return bar


static func _pips(filled: int, total: int, size: float) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 6)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for i: int in total:
        var pip := Panel.new()
        pip.custom_minimum_size = Vector2(size, size)
        pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var style := StyleBoxFlat.new()
        style.bg_color = GOLD if i < filled else PIP_OFF
        style.border_color = CozyTheme.OUTLINE
        style.set_border_width_all(2)
        style.set_corner_radius_all(int(size))
        pip.add_theme_stylebox_override("panel", style)
        row.add_child(pip)
    return row


static func _side_button(text: String, active: bool, on_press: Callable) -> Button:
    var button := Button.new()
    button.text = text
    button.toggle_mode = true
    button.button_pressed = active
    button.theme_type_variation = &"PrimaryButton" if active else &"GhostButton"
    button.custom_minimum_size = Vector2(0, 72)
    button.add_theme_font_size_override("font_size", 21)
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    button.pressed.connect(on_press)
    return button


static func _panel(light: bool = true, pad: int = 18) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(light, pad))
    return panel


static func _scroll(child: Control) -> ScrollContainer:
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(child)
    return scroll


static func _clear(node: Node) -> void:
    for child: Node in node.get_children():
        node.remove_child(child)
        child.queue_free()


# =====================================================================
# Sổ Tay Quái Vật
# =====================================================================
## Loài → vùng xuất hiện (theo bãi quái trong regions.json; biến thể tính về loài gốc).
static func _species_regions() -> Dictionary:
    if not _regions_cache.is_empty():
        return _regions_cache
    var world := WorldData.new()
    for region: String in REGION_ORDER:
        if region.is_empty():
            continue
        for poi: Dictionary in world.region_pois(region):
            if str(poi.get("type", "")) != "spawn_zone":
                continue
            for id: Variant in poi.get("enemy_table", []):
                var species: String = CharacterStats.bestiary_species(str(id))
                if not _regions_cache.has(species):
                    _regions_cache[species] = region
    return _regions_cache


## Loài không có bãi quái ngoài trời (trùm...): xét theo tiền tố tên vùng, vd "peak_warden" → r4_peak.
static func _species_released(id: String) -> bool:
    var prefix: String = id.get_slice("_", 0)
    for region: String in REGION_ORDER:
        if region.length() > 3 and region.substr(3).begins_with(prefix) and not Release.region(region):
            return false
    return true


static func _all_species() -> Dictionary:
    var regions_of: Dictionary = _species_regions()
    var by_region: Dictionary = {}
    for region: String in REGION_ORDER:
        by_region[region] = []
    for id: String in EnemyDB.ids():
        var definition: Dictionary = EnemyDB.get_def(id)
        if not str(definition.get("variant_of", "")).is_empty():
            continue
        var region: String = str(regions_of.get(id, ""))
        if not by_region.has(region):
            region = ""
        if not Release.region(region) or region.is_empty() and not _species_released(id):
            continue
        (by_region[region] as Array).append(id)
    return by_region


static func build_bestiary(content: Control, stats: CharacterStats) -> void:
    var by_region: Dictionary = _all_species()
    var body := HBoxContainer.new()
    body.name = "BestiaryView"
    body.add_theme_constant_override("separation", 16)
    content.add_child(body)
    # --- Cột lọc vùng ---
    var side := VBoxContainer.new()
    side.custom_minimum_size.x = 250
    side.add_theme_constant_override("separation", 8)
    body.add_child(side)
    var known_total: int = 0
    var total: int = 0
    for region: String in REGION_ORDER:
        for id: Variant in by_region[region]:
            total += 1
            known_total += int(int(stats.bestiary_kills.get(str(id), 0)) > 0)
    side.add_child(_label("SỔ TAY QUÁI VẬT", 26, CozyTheme.INK, true))
    side.add_child(_label("Đã ghi %d/%d loài" % [known_total, total], 20, CozyTheme.INK_SOFT))
    side.add_child(_bar(known_total, total, "green", 16))
    if Release.feature("codex_bonus"):
        side.add_child(_codex_bonus_panel(stats))  # Items B6: tổng thưởng Codex
    # Fix B: danh sách vùng cuộn riêng + nút gọn để 11 nút vừa màn 16:9 (không bị cắt đáy).
    var region_list := VBoxContainer.new()
    region_list.name = "RegionFilterList"
    region_list.add_theme_constant_override("separation", 4)
    var region_scroll := _scroll(region_list)
    region_scroll.name = "RegionFilterScroll"
    side.add_child(region_scroll)
    side = region_list
    var rebuild: Callable = func() -> void:
        _clear(content)
        build_bestiary(content, stats)
    side.add_child(_compact_side(_side_button("Tất cả  %d/%d" % [known_total, total], _region == "all", func() -> void:
        _region = "all"
        rebuild.call())))
    for region: String in REGION_ORDER:
        var list: Array = by_region[region]
        if list.is_empty():
            continue
        var known: int = 0
        for id: Variant in list:
            known += int(int(stats.bestiary_kills.get(str(id), 0)) > 0)
        var key: String = region
        side.add_child(_compact_side(_side_button("%s  %d/%d" % [str(REGION_SHORT[region]), known, list.size()], _region == region, func() -> void:
            _region = key
            rebuild.call())))
    # --- Lưới thẻ ---
    var shown: Array[String] = []
    for region: String in REGION_ORDER:
        if _region == "all" or _region == region:
            for id: Variant in by_region[region]:
                shown.append(str(id))
    if _species.is_empty() or not _species in shown:
        _species = ""
        for id: String in shown:
            if int(stats.bestiary_kills.get(id, 0)) > 0:
                _species = id
                break
        if _species.is_empty() and not shown.is_empty():
            _species = shown[0]
    var grid := GridContainer.new()
    grid.name = "BestiaryGrid"
    grid.columns = 5
    grid.add_theme_constant_override("h_separation", 12)
    grid.add_theme_constant_override("v_separation", 12)
    body.add_child(_scroll(grid))
    var detail := VBoxContainer.new()
    detail.name = "BestiaryDetail"
    var detail_panel := _panel(true, 20)
    detail_panel.custom_minimum_size.x = 430
    detail_panel.add_child(_scroll(detail))
    body.add_child(detail_panel)
    var cards: Dictionary = {}
    for id: String in shown:
        var card: Button = _species_card(id, stats, id == _species)
        cards[id] = card
        var key: String = id
        card.pressed.connect(func() -> void:
            _species = key
            for other: String in cards:
                (cards[other] as Button).add_theme_stylebox_override("normal", _card_style(other == key, int(stats.bestiary_kills.get(other, 0)) > 0))
            _fill_species_detail(detail, key, stats))
        grid.add_child(card)
    _fill_species_detail(detail, _species, stats)


static func _card_style(selected: bool, known: bool) -> StyleBox:
    return CozyTheme.slot_box(GOLD if selected else (Color("#9C7A4F") if known else Color("#B9A27C")), selected)


static func _species_card(id: String, stats: CharacterStats, selected: bool) -> Button:
    var definition: Dictionary = EnemyDB.get_def(id)
    var kills: int = int(stats.bestiary_kills.get(id, 0))
    var known: bool = kills > 0
    var tier: int = stats.bestiary_tier(id)
    var needs: Array[int] = CharacterStats.bestiary_thresholds(id)
    var card := Button.new()
    card.name = "Species_" + id
    card.custom_minimum_size = CARD_SIZE
    for state: String in ["normal", "hover", "pressed", "focus"]:
        card.add_theme_stylebox_override(state, _card_style(selected or state == "pressed", known))
    var col := VBoxContainer.new()
    col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    col.offset_left = 8
    col.offset_right = -8
    col.offset_top = 8
    col.offset_bottom = -8
    col.add_theme_constant_override("separation", 4)
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(col)
    var portrait := TextureRect.new()
    portrait.texture = _portrait(id)
    portrait.custom_minimum_size = Vector2(0, 132)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if not known:
        portrait.modulate = Color(0.16, 0.11, 0.08, 0.7)
    col.add_child(portrait)
    var name_label := _label(str(definition.get("name", id)) if known else "???", 19, CozyTheme.INK if known else CozyTheme.INK_SOFT, true)
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(name_label)
    col.add_child(_pips(tier, needs.size(), 14.0))
    var next_need: int = needs[mini(tier, needs.size() - 1)]
    var previous: int = needs[tier - 1] if tier > 0 else 0
    var bar := _bar(float(kills - previous) if tier < needs.size() else 1.0, float(next_need - previous) if tier < needs.size() else 1.0,
        "yellow", 12)
    col.add_child(bar)
    return card


static func _portrait(id: String) -> Texture2D:
    var path: String = PORTRAITS + id + ".png"
    return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _fill_species_detail(detail: VBoxContainer, id: String, stats: CharacterStats) -> void:
    _clear(detail)
    detail.add_theme_constant_override("separation", 10)
    if id.is_empty():
        detail.add_child(_wrap(_label("Chưa có loài nào ở vùng này.", 22, CozyTheme.INK_SOFT)))
        return
    var definition: Dictionary = EnemyDB.get_def(id)
    var kills: int = int(stats.bestiary_kills.get(id, 0))
    var known: bool = kills > 0
    var tier: int = stats.bestiary_tier(id)
    var needs: Array[int] = CharacterStats.bestiary_thresholds(id)
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", CozyTheme.slot_box(GOLD if tier >= needs.size() else Color("#9C7A4F")))
    detail.add_child(frame)
    var portrait := TextureRect.new()
    portrait.texture = _portrait(id)
    portrait.custom_minimum_size = Vector2(0, 230)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    if not known:
        portrait.modulate = Color(0.16, 0.11, 0.08, 0.7)
    frame.add_child(portrait)
    var title := _label(str(definition.get("name", id)) if known else "Loài chưa gặp", 30, CozyTheme.INK, true)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _wrap(title)
    detail.add_child(title)
    var region: String = str(_species_regions().get(id, ""))
    var sub := _label(str(REGION_NAMES.get(region, REGION_NAMES[""])), 20, CozyTheme.INK_SOFT)
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    detail.add_child(sub)
    if not known:
        detail.add_child(_wrap(_label("Hạ loài này một lần để mở trang Sổ Tay: chân dung, hệ, cách đánh và phần thưởng săn đuổi.", 21, CozyTheme.INK_SOFT)))
        return
    var tags := HBoxContainer.new()
    tags.alignment = BoxContainer.ALIGNMENT_CENTER
    tags.add_theme_constant_override("separation", 8)
    tags.add_child(CozyTheme.element_pill(str(definition.get("element", "none")), 18))
    tags.add_child(_label(str(ROLE_NAMES.get(str(definition.get("role", "")), definition.get("role", ""))), 20, CozyTheme.INK))
    detail.add_child(tags)
    detail.add_child(_label("Đã hạ: %d" % kills, 24, CozyTheme.INK, true))
    detail.add_child(_pips(tier, needs.size(), 20.0))
    for index: int in needs.size():
        var reached: bool = tier > index
        var bonus: String = "+%d%% sát thương lên loài này" % int(CharacterStats.BESTIARY_DAMAGE[index] * 100.0)
        if index == needs.size() - 1:
            bonus += " · +1 điểm Chòm Sao"
        var line := _wrap(_label("%s Bậc %d · %d lần hạ\n    %s" % ["[ĐẠT]" if reached else "", index + 1, needs[index], bonus],
            20, CozyTheme.GOOD if reached else CozyTheme.INK_SOFT, reached))
        detail.add_child(line)
    if tier < needs.size():
        var previous: int = needs[tier - 1] if tier > 0 else 0
        detail.add_child(_bar(kills - previous, needs[tier] - previous, "yellow", 18))
        detail.add_child(_label("Còn %d lần hạ tới bậc %d" % [needs[tier] - kills, tier + 1], 19, CozyTheme.INK_SOFT))


# =====================================================================
# Thành Tựu
# =====================================================================
static func _categories() -> Array:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(Achievements.DATA_PATH))
    return (parsed as Dictionary).get("categories", []) if parsed is Dictionary else []


static func build_achievements(content: Control, stats: CharacterStats) -> void:
    var defs: Array = Achievements.defs()
    var metrics: Dictionary = Achievements.last_metrics
    var root := VBoxContainer.new()
    root.name = "AchievementsView"
    root.add_theme_constant_override("separation", 12)
    content.add_child(root)
    # --- Đầu tab: tổng tiến độ + danh hiệu ---
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 18)
    root.add_child(head)
    var trophy := TextureRect.new()
    trophy.texture = load(ACHIEVEMENT_ICONS + "trophy-cup.svg")
    trophy.custom_minimum_size = Vector2(64, 64)
    trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    trophy.modulate = GOLD
    head.add_child(trophy)
    var summary := VBoxContainer.new()
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(summary)
    summary.add_child(_label("THÀNH TỰU · %d/%d" % [stats.achievements_done.size(), defs.size()], 28, CozyTheme.INK, true))
    summary.add_child(_bar(stats.achievements_done.size(), defs.size(), "yellow", 18))
    var titles: Array[String] = Achievements.titles(stats)
    var title_box := VBoxContainer.new()
    title_box.custom_minimum_size.x = 520
    head.add_child(title_box)
    title_box.add_child(_label("Danh hiệu", 20, CozyTheme.INK_SOFT, true))
    title_box.add_child(_wrap(_label(", ".join(PackedStringArray(titles)) if not titles.is_empty() else "Chưa có · đạt thành tựu lớn để nhận danh hiệu",
        21, CozyTheme.AMBER if not titles.is_empty() else CozyTheme.INK_SOFT, not titles.is_empty())))
    # --- Thân: nhóm + danh sách ---
    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 16)
    root.add_child(body)
    var side := VBoxContainer.new()
    side.custom_minimum_size.x = 250
    side.add_theme_constant_override("separation", 8)
    body.add_child(side)
    var rebuild: Callable = func() -> void:
        _clear(content)
        build_achievements(content, stats)
    var groups: Array = [{"id": "all", "name": "Tất cả"}] + _categories()
    for group: Variant in groups:
        var g: Dictionary = group
        var gid: String = str(g["id"])
        var done: int = 0
        var count: int = 0
        for value: Variant in defs:
            var definition: Dictionary = value
            if gid == "all" or str(definition.get("category", "")) == gid:
                count += 1
                done += int(str(definition["id"]) in stats.achievements_done)
        side.add_child(_side_button("%s  %d/%d" % [str(g["name"]), done, count], _category == gid, func() -> void:
            _category = gid
            rebuild.call()))
    var list := VBoxContainer.new()
    list.name = "AchievementList"
    list.add_theme_constant_override("separation", 10)
    body.add_child(_scroll(list))
    # Chưa đạt (gần xong trước) rồi tới đã đạt.
    var rows: Array = []
    for value: Variant in defs:
        var definition: Dictionary = value
        if _category != "all" and str(definition.get("category", "")) != _category:
            continue
        var done: bool = str(definition["id"]) in stats.achievements_done
        var ratio: float = float(Achievements.progress(definition, metrics)) / maxf(1.0, float(definition["target"]))
        rows.append({"def": definition, "done": done, "ratio": ratio})
    rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if bool(a["done"]) != bool(b["done"]):
            return not bool(a["done"])
        return float(a["ratio"]) > float(b["ratio"]))
    for row: Dictionary in rows:
        list.add_child(_achievement_card(row["def"], bool(row["done"]), metrics))


static func _achievement_card(definition: Dictionary, done: bool, metrics: Dictionary) -> PanelContainer:
    var card := PanelContainer.new()
    card.name = "Achievement_" + str(definition["id"])
    card.add_theme_stylebox_override("panel", CozyTheme.slot_box(CozyTheme.GOOD if done else Color("#B9A27C"), false))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    card.add_child(row)
    var badge := PanelContainer.new()
    var badge_style := StyleBoxFlat.new()
    badge_style.bg_color = GOLD if done else Color("#8C7354")
    badge_style.border_color = CozyTheme.OUTLINE
    badge_style.set_border_width_all(3)
    badge_style.set_corner_radius_all(40)
    badge_style.set_content_margin_all(12)
    badge.add_theme_stylebox_override("panel", badge_style)
    badge.custom_minimum_size = Vector2(80, 80)
    badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var icon := TextureRect.new()
    var icon_path: String = ACHIEVEMENT_ICONS + str(definition.get("icon", "trophy-cup")) + ".svg"
    icon.texture = load(icon_path) if ResourceLoader.exists(icon_path) else load(ACHIEVEMENT_ICONS + "trophy-cup.svg")
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size = Vector2(56, 56)
    icon.modulate = Color("#FFF6DE") if done else Color("#F1E2C2")
    badge.add_child(icon)
    row.add_child(badge)
    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.add_theme_constant_override("separation", 4)
    row.add_child(text)
    text.add_child(_label(str(definition["name"]), 24, CozyTheme.INK, true))
    text.add_child(_wrap(_label(str(definition["description"]), 20, CozyTheme.INK_SOFT)))
    var target: int = int(definition["target"])
    var current: int = mini(Achievements.progress(definition, metrics), target) if not done else target
    var progress_row := HBoxContainer.new()
    progress_row.add_theme_constant_override("separation", 10)
    progress_row.add_child(_bar(current, target, "green" if done else "yellow", 16))
    var count := _label("%d/%d" % [current, target], 19, CozyTheme.INK, true)
    count.custom_minimum_size.x = 110
    count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    progress_row.add_child(count)
    text.add_child(progress_row)
    var reward: Dictionary = definition.get("reward", {})
    var reward_col := VBoxContainer.new()
    reward_col.custom_minimum_size.x = 250
    reward_col.alignment = BoxContainer.ALIGNMENT_CENTER
    reward_col.add_theme_constant_override("separation", 2)
    row.add_child(reward_col)
    if done:
        var stamp := _label("ĐÃ ĐẠT", 24, CozyTheme.GOOD, true)
        stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        reward_col.add_child(stamp)
    reward_col.add_child(_label("%d vàng" % int(reward.get("gold", 0)), 20, CozyTheme.AMBER, true))
    var items: Array = reward.get("items", [])
    if not items.is_empty():
        var names: PackedStringArray = []
        for item_id: Variant in items:
            var item: ItemData = ItemDB.get_item(str(item_id))
            names.append(item.item_name if item != null else str(item_id))
        reward_col.add_child(_wrap(_label(", ".join(names), 18, CozyTheme.INK_SOFT)))
    if not str(definition.get("title", "")).is_empty():
        reward_col.add_child(_wrap(_label("Danh hiệu «%s»" % str(definition["title"]), 18, CozyTheme.AMBER)))
    return card


# =====================================================================
# Items (Đợt B6): Codex Stat Bonus — tổng thưởng vĩnh viễn từ Sổ Tay
# =====================================================================
static func _codex_bonus_panel(stats: CharacterStats) -> PanelContainer:
    # Fix B: gọn 3 dòng chữ mực đậm (cùng màu chữ cột trái); luật đầy đủ ẩn sau nút "?".
    var bonus: Dictionary = stats.codex_bonus()
    var panel := _panel(false, 10)
    panel.name = "CodexBonusPanel"
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 1)
    panel.add_child(box)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 6)
    box.add_child(head)
    var title := _label("THƯỞNG CODEX", 17, CozyTheme.AMBER.darkened(0.15), true)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    head.add_child(title)
    var help := Button.new()
    help.name = "CodexBonusHelp"
    help.text = "?"
    help.toggle_mode = true
    help.focus_mode = Control.FOCUS_NONE
    help.theme_type_variation = &"GhostButton"
    _compact_side(help, 34.0, 17)
    help.custom_minimum_size.x = 40
    head.add_child(help)
    var hunted: int = int(bonus.get("bestiary_species", 0))
    var fish: int = int(bonus.get("fish_species", 0))
    var regions: int = int(bonus.get("regions_complete", 0))
    var lines: Array[String] = [
        Loc.t("+%d%% Tấn công · +%d%% HP") % [roundi(float(bonus.get("atk_percent", 0.0))), roundi(float(bonus.get("hp_percent", 0.0)))],
        Loc.t("+%d%% Kỹ năng · +%d%% Chí mạng") % [roundi(float(bonus.get("skill_power", 0.0))), roundi(float(bonus.get("crit", 0.0)))],
        Loc.t("%d loài săn · %d loài cá · %d vùng") % [hunted, fish, regions],
    ]
    # Hai dòng tổng thưởng luôn hiện; dòng đếm tiến độ + luật đầy đủ chỉ hiện khi bấm "?" (giữ cột trái gọn).
    var details := VBoxContainer.new()
    details.name = "CodexBonusDetails"
    details.add_theme_constant_override("separation", 2)
    details.visible = false
    for i: int in lines.size():
        var line := _wrap(_label(lines[i], 16 if i < 2 else 14, CozyTheme.INK if i < 2 else CozyTheme.INK_SOFT, i < 2))
        line.name = "CodexBonusLine%d" % i
        (box if i < 2 else details).add_child(line)
    var rule: String = "Mỗi 10 loài đạt mốc săn +1% Tấn công · mỗi 5 loài cá +2% HP · mỗi vùng đủ Tinh Thể Aether và Rương Bí Thuật +1% Sức mạnh kỹ năng, +1% Chí mạng."
    panel.tooltip_text = rule
    var hint := _wrap(_label(rule, 14, CozyTheme.INK_SOFT))
    hint.name = "CodexBonusRule"
    details.add_child(hint)
    box.add_child(details)
    help.toggled.connect(func(on: bool) -> void: details.visible = on)
    return panel


## Nút lọc vùng gọn hơn (Sổ Tay có tới 11 nút).
## Khung nút thấp hơn (lề trên/dưới nhỏ) để 11 nút vừa khung 1920×1080 logic (1600×900, 1280×720).
static func _compact_side(button: Button, height: float = 46.0, font_size: int = 18) -> Button:
    button.custom_minimum_size = Vector2(0, height)
    button.add_theme_font_size_override("font_size", font_size)
    var theme: Theme = CozyTheme.get_theme()
    var variation: String = str(button.theme_type_variation) if not str(button.theme_type_variation).is_empty() else "Button"
    for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        var type: String = variation if theme.has_stylebox(state, variation) else "Button"
        var source: StyleBox = theme.get_stylebox(state, type)
        if not source is StyleBoxTexture:
            continue
        var sb := source.duplicate() as StyleBoxTexture
        var shift: float = 3.0 if state.contains("pressed") else 0.0
        sb.texture_margin_top = minf(sb.texture_margin_top, 14.0)
        sb.texture_margin_bottom = minf(sb.texture_margin_bottom, 20.0)
        sb.content_margin_top = 4.0 + shift
        sb.content_margin_bottom = 10.0 - shift
        button.add_theme_stylebox_override(state, sb)
    return button
