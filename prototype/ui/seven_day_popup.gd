extends RefCounted
## Popup quà đăng nhập: "Hành Trình 7 Ngày Sao Rơi" (7 ngày đầu) rồi "Lịch Quà 30 Ngày" (lặp lại mỗi 30 ngày).
## Khung trời đêm chung; ngày có quà chọn món mở hộp chọn. Nhận xong vẽ lại ngay trong popup, không đóng mở.
## Không class_name: preload("res://prototype/ui/seven_day_popup.gd").
##   SevenDayPopup.open(game, daily, on_change)
## `game` cần popup_layer, char_stats, _show_progress_banner(); `daily` là prototype/rpg/daily_systems.gd.

const SEVEN_DAYS := 7
const MONTH_DAYS := 30
const MONTH_COLUMNS := 10

const NIGHT := Color("#2B2452")
const NIGHT_CARD := Color("#3B3270")
const NIGHT_EDGE := Color("#6457A6")
const LILAC := Color("#D9D0F7")
const GOLD := Color("#FFC93C")
const PAPER := Color("#FFF3CF")
const DONE := Color("#8BE07A")


## Nền trời sao vẽ sau nội dung popup.
class NightSky extends Control:
    func _draw() -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = 77
        for i: int in 90:
            var at := Vector2(rng.randf() * size.x, rng.randf() * size.y)
            draw_circle(at, rng.randf_range(1.2, 3.2), Color(1.0, 0.96, 0.85, rng.randf_range(0.12, 0.55)))
        for spec: Array in [[Vector2(0.10, 0.02), 170.0], [Vector2(0.83, 0.0), 210.0], [Vector2(0.94, 0.09), 130.0]]:
            var head: Vector2 = Vector2(spec[0].x * size.x, spec[0].y * size.y + 34.0)
            var tail: Vector2 = head + Vector2(0.86, -0.5) * float(spec[1])
            for step: int in 12:
                var t: float = float(step) / 12.0
                draw_line(head.lerp(tail, t), head.lerp(tail, t + 1.0 / 12.0), Color(1.0, 0.86, 0.5, 0.6 * (1.0 - t)), 5.0 * (1.0 - t) + 0.5, true)
            draw_circle(head, 5.0, Color("#FFF6D8"))


## Hình vẽ tay cho thứ không có icon vật phẩm: vàng, điểm sao, ấn ký, dấu đã nhận.
class Glyph extends Control:
    var kind: String = "coin"

    static func star_points(center: Vector2, radius: float) -> PackedVector2Array:
        var points := PackedVector2Array()
        for i: int in 10:
            points.append(center + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * (radius if i % 2 == 0 else radius * 0.48))
        return points

    func _draw() -> void:
        var c: Vector2 = size * 0.5
        var r: float = minf(size.x, size.y) * 0.42
        match kind:
            "coin":
                draw_circle(c + Vector2(0, r * 0.1), r, Color("#A8660F"))
                draw_circle(c, r, Color("#F5B324"))
                draw_circle(c, r * 0.78, Color("#FFD75E"))
                draw_colored_polygon(star_points(c, r * 0.5), Color("#D98A14"))
            "star":
                draw_colored_polygon(star_points(c + Vector2(0, 2), r * 1.12), Color("#A8660F"))
                draw_colored_polygon(star_points(c, r * 1.05), Color("#FFD24A"))
            "sigil":
                var hex := PackedVector2Array()
                var inner := PackedVector2Array()
                for i: int in 6:
                    hex.append(c + Vector2.from_angle(TAU * float(i) / 6.0 + PI / 6.0) * r * 1.05)
                    inner.append(c + Vector2.from_angle(TAU * float(i) / 6.0 + PI / 6.0) * r * 0.82)
                draw_colored_polygon(hex, Color("#5B2E9A"))
                draw_colored_polygon(inner, Color("#9A63E0"))
                draw_colored_polygon(star_points(c, r * 0.5), Color("#FFF0C0"))
            "check":
                draw_circle(c, r * 1.1, Color("#2F7D33"))
                draw_polyline(PackedVector2Array([c + Vector2(-0.5, 0.02) * r, c + Vector2(-0.12, 0.42) * r, c + Vector2(0.55, -0.4) * r]), Color.WHITE, maxf(3.0, r * 0.24), true)


## Đường sao nối các ngày, một đoạn trên đầu mỗi ô.
class StarNode extends Control:
    var reached: bool
    var next_reached: bool
    var first: bool
    var last: bool

    func _draw() -> void:
        var c: Vector2 = size * 0.5
        var on := Color("#FFC93C")
        var off := Color("#6457A6")
        if not first:
            draw_line(Vector2(-8.0, c.y), Vector2(c.x, c.y), on if reached else off, 6.0)
        if not last:
            draw_line(Vector2(c.x, c.y), Vector2(size.x + 8.0, c.y), on if next_reached else off, 6.0)
        var r: float = 28.0 if last else 20.0
        draw_colored_polygon(Glyph.star_points(c, r + 5.0), Color("#2B2452"))
        draw_colored_polygon(Glyph.star_points(c, r), on if reached else off)


static func open(game: Node, daily: RefCounted, on_change: Callable = Callable()) -> ModalPopup:
    var popup := ModalPopup.open(game.popup_layer, "", 1700)
    popup.name = "SevenDayPopup"
    var frame := StyleBoxFlat.new()
    frame.bg_color = NIGHT
    frame.border_color = GOLD
    frame.set_border_width_all(5)
    frame.set_corner_radius_all(34)
    frame.shadow_color = Color(0.05, 0.03, 0.12, 0.6)
    frame.shadow_size = 18
    frame.set_content_margin_all(28)
    popup.panel.add_theme_stylebox_override("panel", frame)
    var sky := NightSky.new()
    sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
    popup.panel.add_child(sky)
    popup.panel.move_child(sky, 0)
    CozyTheme.label_style(popup.title_label, 48, PAPER, true, 8)
    var column: Node = popup.title_label.get_parent()
    column.add_theme_constant_override("separation", 12)
    (column.get_child(1) as Control).hide()  # vạch ngăn dưới tiêu đề của ModalPopup
    popup.body.add_theme_constant_override("separation", 14)
    popup.add_action("Đóng", Callable(), false)
    _fill(game, daily, popup, on_change)
    return popup


## Vẽ (lại) nội dung theo trạng thái hiện tại: còn quà 7 ngày thì hiện hành trình, hết thì hiện lịch 30 ngày.
static func _fill(game: Node, daily: RefCounted, popup: ModalPopup, on_change: Callable) -> void:
    for child: Node in popup.body.get_children():
        popup.body.remove_child(child)
        child.queue_free()
    if daily.seven_day_finished():
        popup.title_label.text = "Lịch Quà 30 Ngày"
        _fill_month(game, daily, popup, on_change)
    else:
        popup.title_label.text = "Hành Trình 7 Ngày Sao Rơi"
        _fill_week(game, daily, popup, on_change)


# ---------- 7 ngày đầu ----------

static func _fill_week(game: Node, daily: RefCounted, popup: ModalPopup, on_change: Callable) -> void:
    var days_in: int = mini(int(daily.login_days_count), SEVEN_DAYS)
    popup.body.add_child(_text(Loc.t("Đã đăng nhập %d/7 ngày · mỗi ngày ghé làng mở thêm một món quà") % days_in, 24, LILAC))
    var row := HBoxContainer.new()
    row.name = "SevenDayTiles"
    row.add_theme_constant_override("separation", 12)
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    popup.body.add_child(row)
    for day: int in range(1, SEVEN_DAYS + 1):
        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation", 4)
        var node := StarNode.new()
        node.custom_minimum_size = Vector2(0, 62)
        node.mouse_filter = Control.MOUSE_FILTER_IGNORE
        node.reached = day <= days_in
        node.next_reached = day < days_in
        node.first = day == 1
        node.last = day == SEVEN_DAYS
        column.add_child(node)
        column.add_child(_tile(game, daily, day, popup, on_change))
        row.add_child(column)
    popup.body.add_child(_text("Nhận đủ 7 ngày sẽ mở Lịch Quà 30 Ngày", 22, GOLD))


static func _tile(game: Node, daily: RefCounted, day: int, popup: ModalPopup, on_change: Callable) -> Control:
    var stats: CharacterStats = game.char_stats
    var reward: Dictionary = daily.seven_day_reward(day, stats.character_id, stats)
    var claimed: bool = day in daily.seven_day_claimed
    var ready: bool = daily.seven_day_claimable(day)
    var grand: bool = day == SEVEN_DAYS
    var ink: Color = CozyTheme.INK if ready else LILAC
    var tile := PanelContainer.new()
    tile.name = "Day%d" % day
    tile.custom_minimum_size = Vector2(340 if grand else 202, 440)
    tile.add_theme_stylebox_override("panel", _card_style(claimed, ready, grand))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    tile.add_child(col)
    col.add_child(_text(Loc.t("Ngày %d") % day, 30 if grand else 27, CozyTheme.AMBER if ready else GOLD, true))
    col.add_child(_reward_art(reward, 92 if grand else 100, 3))
    col.add_child(_text(str(reward.get("title", "")), 23 if grand else 20, ink, true))
    var lines: Label = _text("\n".join(describe(reward)), 18, CozyTheme.INK_SOFT if ready else LILAC)
    lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(lines)
    var left: int = maxi(1, day - int(daily.login_days_count))
    # Mẫu số ít riêng cho 1 ngày (EN "1 day left", không phải "1 days left").
    var wait: String = Loc.t("Còn 1 ngày") if left == 1 else Loc.t("Còn %d ngày") % left
    col.add_child(_claim_button(claimed, ready, wait, int(reward.get("choose", 0)) > 0, func() -> void:
        if int(reward.get("choose", 0)) > 0:
            _open_picker(game, daily, reward, popup, on_change)
        else:
            _claim(game, daily, day, [], popup, on_change)))
    if claimed:
        _stamp(tile, 60.0, 0.24)
    if ready:
        _pulse(tile)
    return tile


# ---------- Lịch 30 ngày ----------

static func _fill_month(game: Node, daily: RefCounted, popup: ModalPopup, on_change: Callable) -> void:
    var done: int = daily.month_done()
    var pending: int = daily.month_pending_count()
    popup.body.add_child(_text(Loc.t("Vòng %d · đã nhận %d/30 · mỗi ngày đăng nhập mở một ô, không cần liên tiếp") % [daily.month_round() + 1, done], 24, LILAC))
    var grid := GridContainer.new()
    grid.name = "MonthGrid"
    grid.columns = MONTH_COLUMNS
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    popup.body.add_child(grid)
    var claim_next := func() -> void:
        var reward: Dictionary = daily.month_reward(int(daily.month_claimed) % MONTH_DAYS + 1, game.char_stats)
        if int(reward.get("choose", 0)) > 0:
            _open_picker(game, daily, reward, popup, on_change)
        else:
            _claim_month(game, daily, [], popup, on_change)
    for day: int in range(1, MONTH_DAYS + 1):
        grid.add_child(_month_cell(game, daily, day, day <= done, day == done + 1 and pending > 0, claim_next))
    var claim := Button.new()
    claim.name = "ClaimMonth"
    claim.custom_minimum_size = Vector2(420, 76)
    claim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    claim.theme_type_variation = &"PrimaryButton"
    claim.disabled = pending <= 0
    claim.text = Loc.t("Nhận quà Ngày %d") % (done + 1) if pending > 0 else Loc.t("Mai quay lại nhận quà tiếp")
    claim.pressed.connect(claim_next)
    popup.body.add_child(claim)


static func _month_cell(game: Node, daily: RefCounted, day: int, claimed: bool, ready: bool, claim_next: Callable) -> Control:
    var reward: Dictionary = daily.month_reward(day, game.char_stats)
    var grand: bool = day % 10 == 0
    var cell := PanelContainer.new()
    cell.name = "MonthDay%d" % day
    cell.custom_minimum_size = Vector2(152, 186)
    var style: StyleBoxFlat = _card_style(claimed, ready, grand)
    style.set_content_margin_all(8)
    cell.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 2)
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cell.add_child(col)
    col.add_child(_text(Loc.t("Ngày %d") % day, 20, CozyTheme.AMBER if ready else (GOLD if grand else LILAC), true))
    col.add_child(_reward_art(reward, 72, 2, 54))
    var amount: Label = _text(Loc.t("Chọn 1 món SSR") if int(reward.get("choose", 0)) > 0 else "\n".join(describe(reward)), 16, CozyTheme.INK if ready else PAPER)
    amount.size_flags_vertical = Control.SIZE_EXPAND_FILL
    amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    col.add_child(amount)
    if claimed:
        _stamp(cell, 50.0, 0.4)
    if ready:
        _pulse(cell)
        cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
        cell.gui_input.connect(func(e: InputEvent) -> void:
            if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
                claim_next.call())
    return cell


# ---------- Mảnh dựng chung ----------

static func _text(value: String, size: int, color: Color, display: bool = false) -> Label:
    var label := CozyTheme.label_style(Label.new(), size, color, display, 0)
    label.text = value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    return label


static func _card_style(claimed: bool, ready: bool, grand: bool) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = PAPER if ready else (Color("#322A5E") if claimed else (Color("#54409C") if grand else NIGHT_CARD))
    style.border_color = GOLD if ready or (grand and not claimed) else NIGHT_EDGE
    style.set_border_width_all(6 if ready else 3)
    style.set_corner_radius_all(20)
    style.set_content_margin_all(12)
    if ready:
        style.shadow_color = Color(1.0, 0.8, 0.25, 0.6)
        style.shadow_size = 14
    return style


## Hình quà: tối đa `limit` ô; quà chọn món thì bày các món được chọn. Nhiều ô thì thu nhỏ cho vừa một hàng.
static func _reward_art(reward: Dictionary, size: int, limit: int, small: int = 52) -> Control:
    var icons: Array[Control] = []
    var shown: Array = []
    if int(reward.get("choose", 0)) > 0:
        shown = (reward.get("choices", []) as Array).map(func(id: Variant) -> Array: return [id, 1])
    else:
        shown = reward.get("items", [])
        if not str(reward.get("inner_art", "")).is_empty():
            icons.append(_glyph("sigil"))
    for pair: Variant in shown:
        var item: ItemData = ItemDB.get_item(str(pair[0]))
        if item == null:
            continue
        var slot := PanelContainer.new()
        slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        slot.add_theme_stylebox_override("panel", _slot_style(CozyTheme.RARITY.get(item.rarity, NIGHT_EDGE)))
        slot.add_child(ItemPortrait.make(item, 10))
        icons.append(slot)
    if int(reward.get("choose", 0)) == 0:
        if int(reward.get("gold", 0)) > 0:
            icons.append(_glyph("coin"))
        if int(reward.get("star_points", 0)) > 0:
            icons.append(_glyph("star"))
    icons = icons.slice(0, limit if int(reward.get("choose", 0)) == 0 or limit < 3 else 6)
    var row := HFlowContainer.new()
    row.alignment = FlowContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("h_separation", 6)
    row.add_theme_constant_override("v_separation", 6)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.custom_minimum_size.y = size
    for icon: Control in icons:
        var px: int = size if icons.size() == 1 or icons.size() > 3 else small
        icon.custom_minimum_size = Vector2(px, px)
        row.add_child(icon)
    var center := CenterContainer.new() if icons.size() == 1 else null
    if center == null:
        return row
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.remove_child(icons[0])
    row.free()
    center.add_child(icons[0])
    return center


static func _slot_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#F6EACB")
    style.border_color = color
    style.set_border_width_all(3)
    style.set_corner_radius_all(14)
    style.set_content_margin_all(5)
    return style


static func _glyph(kind: String) -> Glyph:
    var glyph := Glyph.new()
    glyph.kind = kind
    glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return glyph


## Dấu đã nhận đè lên hình quà (`at_y` = tỉ lệ chiều cao thẻ), phần còn lại mờ đi.
static func _stamp(card: PanelContainer, size: float, at_y: float) -> void:
    (card.get_child(0) as Control).modulate.a = 0.5
    var holder := Control.new()
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(holder)
    var check: Glyph = _glyph("check")
    check.set_anchors_preset(Control.PRESET_CENTER)
    check.anchor_top = at_y
    check.anchor_bottom = at_y
    check.offset_left = -size * 0.5
    check.offset_right = size * 0.5
    check.offset_top = -size * 0.5
    check.offset_bottom = size * 0.5
    holder.add_child(check)


static func _pulse(card: Control) -> void:
    card.ready.connect(func() -> void:
        var tween: Tween = card.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
        tween.tween_property(card, "self_modulate", Color(1.12, 1.08, 0.94), 0.7)
        tween.tween_property(card, "self_modulate", Color.WHITE, 0.7), CONNECT_ONE_SHOT)


static func _claim_button(claimed: bool, ready: bool, wait: String, choose: bool, on_press: Callable) -> Button:
    var button := Button.new()
    button.name = "Claim"
    button.custom_minimum_size = Vector2(0, 66)
    button.add_theme_font_size_override("font_size", 24)
    if ready:
        button.text = "Chọn quà" if choose else "Nhận"
        button.theme_type_variation = &"PrimaryButton"
        button.pressed.connect(on_press)
        return button
    button.text = "Đã nhận" if claimed else wait
    button.disabled = true
    button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
    button.add_theme_color_override("font_disabled_color", DONE if claimed else LILAC)
    return button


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


# ---------- Nhận quà ----------

static func _claim(game: Node, daily: RefCounted, day: int, picks: Array, popup: ModalPopup, on_change: Callable) -> bool:
    return _after_claim(game, daily, daily.claim_seven_day(day, game.char_stats, picks), popup, on_change)


static func _claim_month(game: Node, daily: RefCounted, picks: Array, popup: ModalPopup, on_change: Callable) -> bool:
    return _after_claim(game, daily, daily.claim_month(game.char_stats, picks), popup, on_change)


static func _after_claim(game: Node, daily: RefCounted, result: Dictionary, popup: ModalPopup, on_change: Callable) -> bool:
    if result.is_empty():
        if game.has_method("_show_combat_text"):
            game._show_combat_text("Chưa nhận được quà này")
        return false
    Sfx.ui(&"quest_new")
    if game.has_method("_show_progress_banner"):
        game._show_progress_banner(Loc.t("Quà Ngày %d đã nhận") % int(result["day"]))
    if on_change.is_valid():
        on_change.call()
    if is_instance_valid(popup):
        _fill(game, daily, popup, on_change)
    return true


static func _open_picker(game: Node, daily: RefCounted, reward: Dictionary, parent: ModalPopup, on_change: Callable) -> ModalPopup:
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
    var confirm_button: Array[Button] = []
    var refresh := func() -> void:
        counter.text = Loc.t("Đã chọn %d/%d") % [picks.size(), need]
        for button: Button in confirm_button:
            button.disabled = picks.size() != need
    for id: Variant in reward.get("choices", []):
        var item: ItemData = ItemDB.get_item(str(id))
        if item == null:
            continue
        var b := Button.new()
        b.name = "Pick_" + str(id)
        b.toggle_mode = true
        b.custom_minimum_size = Vector2(500, 92)
        var label: String = Loc.t("%s (%s)") % [Loc.t(item.item_name), item.rarity]
        b.text = label
        _style_pick(b)
        var portrait: ItemPortrait = ItemPortrait.make(item, 72)
        portrait.position = Vector2(14, 10)
        portrait.size = Vector2(72, 72)
        b.add_child(portrait)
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
    picker.add_action("Huỷ", Callable(), false)
    confirm_button.append(picker.add_action("Nhận quà", func() -> void:
        if daily.seven_day_finished():
            _claim_month(game, daily, picks.duplicate(), parent, on_change)
        else:
            _claim(game, daily, int(reward["day"]), picks.duplicate(), parent, on_change), true))
    refresh.call()
    return picker


## Món đã chọn trong hộp quà: nền sáng + viền vàng dày + chữ đậm (dấu ✓ thêm ở text). Bấm lại để bỏ chọn.
static func _style_pick(b: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#E2CB98")
    normal.border_color = Color("#A88A5C")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(16)
    normal.set_content_margin_all(12)
    normal.content_margin_left = 92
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
    chosen.content_margin_left = 92
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", chosen)
    b.add_theme_stylebox_override("hover_pressed", chosen)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
    b.add_theme_color_override("font_hover_color", CozyTheme.INK)
    b.add_theme_color_override("font_pressed_color", CozyTheme.INK)
    b.add_theme_color_override("font_hover_pressed_color", CozyTheme.INK)
