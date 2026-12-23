extends RefCounted
## Popup "Hành Trình 7 Ngày Sao Rơi" (Đợt A4): 7 ô quà, nhận quà đã đủ ngày đăng nhập.
## Ngày 7 mở hộp chọn 2 món. Không class_name: preload("res://prototype/ui/seven_day_popup.gd").
##   SevenDayPopup.open(game, daily, on_change)
## `game` cần popup_layer, char_stats, _show_progress_banner(); `daily` là prototype/rpg/daily_systems.gd.

const SEVEN_DAYS := 7


static func open(game: Node, daily: RefCounted, on_change: Callable = Callable()) -> ModalPopup:
    var stats: CharacterStats = game.char_stats
    var popup := ModalPopup.open(game.popup_layer, "Hành Trình 7 Ngày Sao Rơi", 1640)
    popup.name = "SevenDayPopup"
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var days_in: int = mini(int(daily.login_days_count), SEVEN_DAYS)
    var intro := CozyTheme.label_style(Label.new(), 24, CozyTheme.INK_SOFT, false, 0)
    intro.text = Loc.t("Đã đăng nhập %d/7 ngày · mỗi ngày ghé làng mở thêm một món quà") % days_in
    intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    popup.body.add_child(intro)
    var row := HBoxContainer.new()
    row.name = "SevenDayTiles"
    row.add_theme_constant_override("separation", 12)
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    popup.body.add_child(row)
    for day: int in range(1, SEVEN_DAYS + 1):
        row.add_child(_tile(game, daily, stats, day, popup, on_change))
    popup.add_action("Đóng", Callable(), true)
    return popup


static func _tile(game: Node, daily: RefCounted, stats: CharacterStats, day: int, popup: ModalPopup, on_change: Callable) -> Control:
    var reward: Dictionary = daily.seven_day_reward(day, stats.character_id, stats)
    var claimed: bool = day in daily.seven_day_claimed
    var ready: bool = daily.seven_day_claimable(day)
    var tile := PanelContainer.new()
    tile.name = "Day%d" % day
    tile.custom_minimum_size = Vector2(212, 360)
    tile.add_theme_stylebox_override("panel", CozyTheme.inset_panel(not claimed, 14))
    if claimed:
        tile.modulate = Color(1, 1, 1, 0.62)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    tile.add_child(col)
    var head := CozyTheme.label_style(Label.new(), 26, CozyTheme.AMBER if ready else CozyTheme.WOOD, true, 0)
    head.text = Loc.t("Ngày %d") % day
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(head)
    var title := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK, true, 0)
    title.text = str(reward.get("title", ""))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(title)
    var lines := CozyTheme.label_style(Label.new(), 17, CozyTheme.INK_SOFT, false, 0)
    lines.text = "\n".join(describe(reward))
    lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(lines)
    var button := Button.new()
    button.name = "Claim"
    button.custom_minimum_size = Vector2(0, 64)
    if claimed:
        button.text = "Đã nhận"
        button.disabled = true
    elif ready:
        button.text = "Chọn quà" if int(reward.get("choose", 0)) > 0 else "Nhận"
        button.theme_type_variation = &"PrimaryButton"
        button.pressed.connect(func() -> void:
            if int(reward.get("choose", 0)) > 0:
                _open_picker(game, daily, stats, day, reward, popup, on_change)
            else:
                _claim(game, daily, stats, day, [], popup, on_change))
    else:
        var left: int = maxi(1, day - int(daily.login_days_count))
        # Mẫu số ít riêng cho 1 ngày (EN "1 day left", không phải "1 days left").
        button.text = Loc.t("Còn 1 ngày") if left == 1 else Loc.t("Còn %d ngày") % left
        button.disabled = true
    col.add_child(button)
    return tile


## Các dòng mô tả quà (dùng chung cho popup và test).
static func describe(reward: Dictionary) -> Array[String]:
    var out: Array[String] = []
    if int(reward.get("gold", 0)) > 0:
        out.append(Loc.t("%d vàng") % int(reward["gold"]))
    for pair: Variant in reward.get("items", []):
        var item: ItemData = ItemDB.get_item(str(pair[0]))
        if item != null:
            out.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(pair[1])] if int(pair[1]) > 1 else
                Loc.t("%s (%s)") % [Loc.t(item.item_name), item.rarity])
    if int(reward.get("star_points", 0)) > 0:
        out.append(Loc.t("+%d Điểm Sao") % int(reward["star_points"]))
    var art: String = str(reward.get("inner_art", ""))
    if not art.is_empty():
        var book: Dictionary = InnerArtsDB.get_book(art)
        out.append(Loc.t("Mở khóa Ấn Ký: %s") % Loc.t(str(book.get("name_vi", art))))
    if int(reward.get("choose", 0)) > 0:
        out.append(Loc.t("Chọn %d món SSR theo lớp") % int(reward["choose"]))
    return out


static func _claim(game: Node, daily: RefCounted, stats: CharacterStats, day: int, picks: Array, popup: ModalPopup, on_change: Callable) -> bool:
    var result: Dictionary = daily.claim_seven_day(day, stats, picks)
    if result.is_empty():
        if game.has_method("_show_combat_text"):
            game._show_combat_text("Chưa nhận được quà này")
        return false
    Sfx.ui(&"quest_new")
    if game.has_method("_show_progress_banner"):
        game._show_progress_banner(Loc.t("Quà Ngày %d đã nhận") % day)
    if on_change.is_valid():
        on_change.call()
    if is_instance_valid(popup):
        popup.close()
    # Mở lại để thấy trạng thái mới (trừ khi đã nhận hết 7 ngày).
    if not daily.seven_day_finished():
        open(game, daily, on_change)
    return true


static func _open_picker(game: Node, daily: RefCounted, stats: CharacterStats, day: int, reward: Dictionary, parent: ModalPopup, on_change: Callable) -> ModalPopup:
    var need: int = int(reward.get("choose", 2))
    var picker := ModalPopup.open(game.popup_layer, Loc.t("Rương Sao Rơi · Chọn %d món") % need, 1100)
    picker.name = "SevenDayPicker"
    picker.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var counter := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK_SOFT, false, 0)
    counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    picker.body.add_child(counter)
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 14)
    grid.add_theme_constant_override("v_separation", 10)
    picker.body.add_child(grid)
    var picks: Array = []
    var refresh := func() -> void:
        counter.text = Loc.t("Đã chọn %d/%d") % [picks.size(), need]
    for id: Variant in reward.get("choices", []):
        var item: ItemData = ItemDB.get_item(str(id))
        if item == null:
            continue
        var b := Button.new()
        b.name = "Pick_" + str(id)
        b.toggle_mode = true
        b.custom_minimum_size = Vector2(500, 70)
        var label: String = Loc.t("%s (%s)") % [Loc.t(item.item_name), item.rarity]
        b.text = label
        _style_pick(b)
        b.toggled.connect(func(on: bool) -> void:
            if on and picks.size() >= need:
                b.set_pressed_no_signal(false)
                return
            if on:
                picks.append(str(id))
            else:
                picks.erase(str(id))
            b.text = ("✓  " + label) if on else label
            refresh.call())
        grid.add_child(b)
    refresh.call()
    picker.add_action("Huỷ", Callable(), false)
    var confirm := func() -> void:
        _claim(game, daily, stats, day, picks.duplicate(), parent, on_change)
    picker.add_action("Nhận quà", confirm, true)
    return picker


## Món đã chọn trong hộp quà Ngày 7: nền sáng + viền vàng dày + chữ đậm (dấu ✓ thêm ở text). Bấm lại để bỏ chọn.
static func _style_pick(b: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#E2CB98")
    normal.border_color = Color("#A88A5C")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(16)
    normal.set_content_margin_all(12)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#EBD7A8")
    var chosen := StyleBoxFlat.new()
    chosen.bg_color = Color("#FFF1C2")
    chosen.border_color = Color("#FFB81F")
    chosen.set_border_width_all(6)
    chosen.set_corner_radius_all(16)
    chosen.shadow_color = Color(1.0, 0.75, 0.15, 0.6)
    chosen.shadow_size = 10
    chosen.set_content_margin_all(12)
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", chosen)
    b.add_theme_stylebox_override("hover_pressed", chosen)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
    b.add_theme_color_override("font_hover_color", CozyTheme.INK)
    b.add_theme_color_override("font_pressed_color", CozyTheme.INK)
    b.add_theme_color_override("font_hover_pressed_color", CozyTheme.INK)
