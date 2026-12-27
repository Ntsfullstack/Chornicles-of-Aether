extends RefCounted
## Popup "Hành Trình Mùa" (Đợt C2): dải 50 cấp cuộn ngang (hàng Miễn phí + hàng Cao Cấp), thanh XP mùa,
## thời gian còn lại, tab Nhiệm Vụ (ngày/tuần), "Nhận tất cả" và nút "Mở khóa Cao Cấp" (stub, không thanh toán).
## Không class_name: preload("res://prototype/ui/season_pass_popup.gd").
##   SeasonPassPopup.open(game, season, on_change)
## `game` cần popup_layer, char_stats, _show_progress_banner(); `season` là prototype/net/season_pass.gd.

const SeasonPass := preload("res://prototype/net/season_pass.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")
const TAB_TRACK := 0
const TAB_MISSIONS := 1
const COLUMN_W := 164.0  # fixC: rộng hơn + chữ 13 (trước 15) để tên phần thưởng dài nhất (6 ngôn ngữ) không bị cắt
const TILE_H := 230.0  # fixC: +16 để đủ 5 dòng chữ 13 (FR/ES/PT/DE tên dài xuống dòng)
const LOCK_ICON := "res://assets/icons/game-icons/ui_lock.svg"


## Hàng Cao Cấp chỉ hiện khi bản phát hành có thanh toán thật (tính năng "iap" trong release.json) hoặc đã sở hữu:
## nút mua không dùng được dễ bị App Store từ chối.
static func _shows_premium(season: RefCounted) -> bool:
    return Release.feature("iap") or season.premium_owned


static func open(game: Node, season: RefCounted, on_change: Callable = Callable(), tab: int = TAB_TRACK, scroll: int = -1) -> ModalPopup:
    var popup := ModalPopup.open(game.popup_layer, "Hành Trình Mùa", 1720)
    popup.name = "SeasonPassPopup"
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    popup.body.add_theme_constant_override("separation", 12)
    popup.body.add_child(_header(season))
    var tabs := HBoxContainer.new()
    tabs.name = "Tabs"
    tabs.alignment = BoxContainer.ALIGNMENT_CENTER
    tabs.add_theme_constant_override("separation", 16)
    popup.body.add_child(tabs)
    var content := VBoxContainer.new()
    content.name = "Content"
    content.custom_minimum_size = Vector2(1640, 2 * TILE_H + 56)
    popup.body.add_child(content)
    var buttons: Array[Button] = []
    var show_tab := func(which: int) -> void:
        for child: Node in content.get_children():
            content.remove_child(child)
            child.queue_free()
        if which == TAB_TRACK:
            content.add_child(_track(game, season, popup, on_change, scroll))
        else:
            content.add_child(_missions(season))
        for i: int in buttons.size():
            buttons[i].theme_type_variation = &"PrimaryButton" if i == which else &"GhostButton"
        popup.set_meta("tab", which)
    for spec: Array in [[TAB_TRACK, "Phần Thưởng", "TabTrack"], [TAB_MISSIONS, "Nhiệm Vụ", "TabMissions"]]:
        var b := Button.new()
        b.name = str(spec[2])
        b.text = str(spec[1])
        b.custom_minimum_size = Vector2(300, 64)
        b.add_theme_font_size_override("font_size", 26)
        var which: int = int(spec[0])
        b.pressed.connect(func() -> void: show_tab.call(which))
        tabs.add_child(b)
        buttons.append(b)
    show_tab.call(tab)
    # Hàng nút: tự thêm vào popup.actions (add_action luôn đóng popup).
    var claim_all := Button.new()
    claim_all.name = "ClaimAll"
    claim_all.text = "Nhận tất cả"
    claim_all.custom_minimum_size = Vector2(260, 72)
    claim_all.theme_type_variation = &"PrimaryButton"
    claim_all.disabled = season.claimable_count() <= 0
    claim_all.pressed.connect(func() -> void:
        var n: int = season.claim_all(game.char_stats)
        _after_claim(game, season, popup, on_change, n, int(popup.get_meta("tab", TAB_TRACK))))
    popup.actions.add_child(claim_all)
    var premium := Button.new()
    premium.name = "UnlockPremium"
    premium.text = "Đã mở Cao Cấp" if season.premium_owned else "Mở khóa Cao Cấp"
    premium.custom_minimum_size = Vector2(300, 72)
    premium.theme_type_variation = &"GhostButton"
    premium.disabled = season.premium_owned
    premium.pressed.connect(func() -> void: _premium_dialog(game, season, popup, on_change))
    premium.visible = _shows_premium(season)
    popup.actions.add_child(premium)
    for b: Node in popup.actions.get_children():
        (b as Button).add_theme_font_size_override("font_size", 24)
    var close_btn := popup.add_action("Đóng", Callable(), false)
    close_btn.custom_minimum_size = Vector2(220, 72)
    close_btn.add_theme_font_size_override("font_size", 24)
    return popup


static func _header(season: RefCounted) -> Control:
    var row := HBoxContainer.new()
    row.name = "Header"
    row.add_theme_constant_override("separation", 22)
    var prog: Dictionary = season.level_progress()
    var lv := CozyTheme.label_style(Label.new(), 34, CozyTheme.AMBER, true, 0)
    lv.name = "LevelLabel"
    lv.text = Loc.t("Cấp %d/%d") % [int(prog["level"]), SeasonPass.max_level()]
    lv.custom_minimum_size.x = 200
    row.add_child(lv)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 4)
    row.add_child(col)
    var bar := ProgressBar.new()
    bar.name = "XpBar"
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 30)
    bar.add_theme_stylebox_override("fill", CozyTheme.bar_box("yellow"))
    bar.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    var need: int = int(prog["need"])
    bar.max_value = maxf(1.0, float(need))
    bar.value = float(prog["into"]) if need > 0 else bar.max_value
    col.add_child(bar)
    var xp_text := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
    xp_text.text = Loc.t("%d/%d XP mùa") % [int(prog["into"]), need] if need > 0 else Loc.t("Đã đạt cấp tối đa")
    col.add_child(xp_text)
    var left: int = season.seconds_left()
    var time := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, true, 0)
    time.name = "TimeLeft"
    time.text = Loc.t("Mùa %s · còn %d ngày %d giờ") % [season.season_label(str(season.season_id)), left / 86400, (left % 86400) / 3600]
    time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    time.custom_minimum_size.x = 420
    row.add_child(time)
    return row


# ---------- Dải phần thưởng ----------

static func _track(game: Node, season: RefCounted, popup: ModalPopup, on_change: Callable, scroll: int) -> Control:
    var row := HBoxContainer.new()
    row.name = "TrackView"
    row.add_theme_constant_override("separation", 10)
    var heads := VBoxContainer.new()
    heads.add_theme_constant_override("separation", 8)
    heads.custom_minimum_size.x = 120
    var spacer := Control.new()
    spacer.custom_minimum_size.y = 34
    heads.add_child(spacer)
    for spec: Array in [["Miễn phí", CozyTheme.GOOD], ["Cao Cấp", CozyTheme.AMBER]]:
        var h := CozyTheme.label_style(Label.new(), 24, spec[1], true, 0)
        h.text = str(spec[0])
        h.visible = str(spec[0]) != "Cao Cấp" or _shows_premium(season)
        h.custom_minimum_size = Vector2(120, TILE_H)
        h.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        heads.add_child(h)
    row.add_child(heads)
    var scroller := ScrollContainer.new()
    scroller.name = "TrackScroll"
    scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroller.custom_minimum_size.y = 2 * TILE_H + 56
    scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    row.add_child(scroller)
    var strip := HBoxContainer.new()
    strip.name = "Levels"
    strip.add_theme_constant_override("separation", 8)
    scroller.add_child(strip)
    var current: int = season.level()
    for lv: int in range(1, SeasonPass.max_level() + 1):
        strip.add_child(_column(game, season, lv, current, popup, on_change))
    # Cuộn tới cấp hiện tại (hoặc vị trí cũ khi mở lại sau khi nhận).
    var focus: int = maxi(1, current - 2)
    for lv: int in range(1, current + 1):
        if season.can_claim(lv, SeasonPass.TRACK_FREE) or season.can_claim(lv, SeasonPass.TRACK_PREMIUM):
            focus = lv
            break
    var target: int = scroll if scroll >= 0 else maxi(0, int((focus - 1) * (COLUMN_W + 8.0)))
    scroller.set_deferred("scroll_horizontal", target)
    popup.set_meta("scroller", scroller)
    return row


static func _column(game: Node, season: RefCounted, lv: int, current: int, popup: ModalPopup, on_change: Callable) -> Control:
    var col := VBoxContainer.new()
    col.name = "Level%d" % lv
    col.add_theme_constant_override("separation", 8)
    col.custom_minimum_size.x = COLUMN_W
    var head := CozyTheme.label_style(Label.new(), 24, CozyTheme.AMBER if lv <= current else CozyTheme.INK_SOFT, true, 0)
    head.text = Loc.t("Cấp %d") % lv
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.custom_minimum_size.y = 34
    col.add_child(head)
    col.add_child(_tile(game, season, lv, SeasonPass.TRACK_FREE, current, popup, on_change))
    if _shows_premium(season):
        col.add_child(_tile(game, season, lv, SeasonPass.TRACK_PREMIUM, current, popup, on_change))
    return col


static func _tile(game: Node, season: RefCounted, lv: int, track: String, current: int, popup: ModalPopup, on_change: Callable) -> Control:
    var reward: Dictionary = SeasonPass.reward_for(lv, track)
    var premium: bool = track == SeasonPass.TRACK_PREMIUM
    var claimed: bool = lv in (season.claimed_premium if premium else season.claimed_free)
    var ready: bool = season.can_claim(lv, track)
    var tile := PanelContainer.new()
    tile.name = ("Premium" if premium else "Free") + str(lv)
    tile.custom_minimum_size = Vector2(COLUMN_W, TILE_H)
    tile.add_theme_stylebox_override("panel", _tile_style(premium, ready, lv <= current))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 2)
    tile.add_child(col)
    var icon := TextureRect.new()
    icon.custom_minimum_size = Vector2(0, 44)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.texture = _reward_icon(reward)
    if not (reward.get("cosmetics", []) as Array).is_empty():
        icon.modulate = CozyTheme.AMBER  # icon SVG trắng → tô màu để nổi trên nền giấy
    col.add_child(icon)
    var lines := CozyTheme.label_style(Label.new(), 13, CozyTheme.INK, false, 0)
    lines.name = "Rewards"
    lines.text = "\n".join(SeasonPass.describe(reward))
    lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lines.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
    lines.clip_text = true
    col.add_child(lines)
    var b := Button.new()
    b.name = "Claim"
    b.custom_minimum_size = Vector2(0, 44)
    b.add_theme_font_size_override("font_size", 19)
    if claimed:
        b.text = "Đã nhận"
        b.disabled = true
        tile.modulate = Color(1, 1, 1, 0.6)
    elif ready:
        b.text = "Nhận"
        b.theme_type_variation = &"PrimaryButton"
        b.pressed.connect(func() -> void:
            var got: Dictionary = season.claim(lv, track, game.char_stats)
            _after_claim(game, season, popup, on_change, 0 if got.is_empty() else 1, TAB_TRACK))
    elif premium and not season.premium_owned:
        b.text = "Cao Cấp"
        b.icon = load(LOCK_ICON) as Texture2D
        b.add_theme_color_override("icon_disabled_color", CozyTheme.INK_SOFT)
        b.expand_icon = true
        b.disabled = true
    else:
        b.text = "Khóa"
        b.disabled = true
    if lv > current:
        tile.modulate = Color(1, 1, 1, 0.78)
    col.add_child(b)
    return tile


static func _tile_style(premium: bool, ready: bool, reached: bool) -> StyleBox:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF1C8") if premium else Color("#F3E5C3")
    if not reached:
        sb.bg_color = sb.bg_color.darkened(0.12)
    sb.border_color = Color("#FFB81F") if ready else (Color("#C8741F") if premium else Color("#A88A5C"))
    sb.set_border_width_all(5 if ready else 3)
    sb.set_corner_radius_all(16)
    sb.set_content_margin_all(8)
    if ready:
        sb.shadow_color = Color(1.0, 0.75, 0.15, 0.55)
        sb.shadow_size = 8
    return sb


static func _reward_icon(reward: Dictionary) -> Texture2D:
    var cos: Array = reward.get("cosmetics", [])
    if not cos.is_empty():
        var id: String = str(cos[0])
        var path: String = "res://assets/icons/game-icons/" + ("passive_eagle.svg" if id.begins_with("title_") else ("skill_ultimate.svg" if id.begins_with("aura_") else "ui_levelup.svg"))
        return load(path) as Texture2D
    for pair: Variant in reward.get("items", []):
        var item: ItemData = ItemDB.get_item(str(pair[0]))
        if item != null and item.icon() != null:
            return item.icon()
    return null


static func _after_claim(game: Node, season: RefCounted, popup: ModalPopup, on_change: Callable, count: int, tab: int) -> void:
    if count <= 0:
        if game.has_method("_show_combat_text"):
            game._show_combat_text(str(season.last_message))
        return
    Sfx.ui(&"quest_new")
    if game.has_method("_show_progress_banner"):
        game._show_progress_banner(Loc.t("Hành Trình Mùa · đã nhận %d phần thưởng") % count)
    var scroll: int = -1
    var scroller: Variant = popup.get_meta("scroller", null) if is_instance_valid(popup) else null
    if scroller is ScrollContainer and is_instance_valid(scroller):
        scroll = (scroller as ScrollContainer).scroll_horizontal
    if on_change.is_valid():
        on_change.call()
    if is_instance_valid(popup):
        popup.close()
    open(game, season, on_change, tab, scroll)


# ---------- Cao cấp (stub) ----------

static func _premium_dialog(game: Node, season: RefCounted, parent: ModalPopup, on_change: Callable) -> ModalPopup:
    if game.has_method("_analytics_track"): game._analytics_track("purchase_stub_tapped", {"product": "season_premium"})  # Analytics (Đợt D)
    var ok: bool = season.purchase_premium()
    var dialog := ModalPopup.open(game.popup_layer, "Hành Trình Cao Cấp", 900)
    dialog.name = "SeasonPremiumDialog"
    dialog.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var msg := CozyTheme.label_style(Label.new(), 28, CozyTheme.BAD if not ok else CozyTheme.GOOD, true, 0)
    msg.name = "Message"
    msg.text = str(season.last_message)
    msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dialog.body.add_child(msg)
    var info := CozyTheme.label_style(Label.new(), 21, CozyTheme.INK_SOFT, false, 0)
    info.text = "Nhánh Cao Cấp chỉ gồm trang trí (khung avatar, hào quang, danh hiệu) và tiện lợi nhỏ như Cuộn Giám Định. Không tăng sức mạnh."
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dialog.body.add_child(info)
    dialog.add_action("Đóng", func() -> void:
        if ok:
            if on_change.is_valid():
                on_change.call()
            if is_instance_valid(parent):
                parent.close()
            open(game, season, on_change), true)
    return dialog


# ---------- Nhiệm vụ ----------

static func _missions(season: RefCounted) -> Control:
    var row := HBoxContainer.new()
    row.name = "MissionsView"
    row.add_theme_constant_override("separation", 24)
    var now: int = season.effective_now()
    var day_left: int = _seconds_to_next_day(season, now)
    var week_left: int = _seconds_to_next_week(now)
    row.add_child(_mission_column("Nhiệm Vụ Ngày", Loc.t("Làm mới sau %d giờ %d phút") % [day_left / 3600, (day_left % 3600) / 60],
        season, season.daily_ids, "DailyMissions"))
    var wrap := VBoxContainer.new()
    wrap.name = "Missions"
    wrap.add_theme_constant_override("separation", 14)
    wrap.add_child(row)
    var hint := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
    hint.text = "Nhiệm vụ hoàn thành tự cộng XP mùa · lên cấp để nhận quà ở tab Phần Thưởng"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row.add_child(_mission_column("Nhiệm Vụ Tuần", Loc.t("Làm mới sau %d ngày %d giờ") % [week_left / 86400, (week_left % 86400) / 3600],
        season, season.weekly_ids, "WeeklyMissions"))
    wrap.add_child(hint)
    return wrap


static func _mission_column(title: String, reset: String, season: RefCounted, ids: Array[String], node_name: String) -> Control:
    var panel := PanelContainer.new()
    panel.name = node_name
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 16))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    panel.add_child(col)
    var head := HBoxContainer.new()
    col.add_child(head)
    var t := CozyTheme.label_style(Label.new(), 28, CozyTheme.WOOD, true, 0)
    t.text = title
    t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(t)
    var r := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
    r.text = reset
    r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    head.add_child(r)
    if ids.is_empty():
        var none := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
        none.text = "Chưa có nhiệm vụ"
        col.add_child(none)
    for id: String in ids:
        col.add_child(_mission_row(season, id))
    return panel


static func _mission_row(season: RefCounted, id: String) -> Control:
    var def: Dictionary = SeasonPass.mission_def(id)
    var target: int = maxi(1, int(def.get("target", 1)))
    var have: int = mini(target, season.mission_progress(id))
    var done: bool = have >= target
    var row := HBoxContainer.new()
    row.name = "Mission_" + id
    row.add_theme_constant_override("separation", 12)
    var name_col := VBoxContainer.new()
    name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    name_col.add_theme_constant_override("separation", 2)
    row.add_child(name_col)
    var n := CozyTheme.label_style(Label.new(), 20, CozyTheme.GOOD if done else CozyTheme.INK, true, 0)
    n.text = ("✓ " if done else "") + Loc.t(str(def.get("name", id)))
    n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_col.add_child(n)
    var bar := ProgressBar.new()
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 18)
    bar.add_theme_stylebox_override("fill", CozyTheme.bar_box("green"))
    bar.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    bar.max_value = target
    bar.value = have
    name_col.add_child(bar)
    var count := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
    count.text = "%d/%d" % [have, target]
    count.custom_minimum_size.x = 76
    count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(count)
    var xp := CozyTheme.label_style(Label.new(), 20, CozyTheme.AMBER, true, 0)
    xp.text = Loc.t("+%d XP") % int(def.get("xp", 0))
    xp.custom_minimum_size.x = 96
    xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(xp)
    if done:
        row.modulate = Color(1, 1, 1, 0.7)
    return row


static func _seconds_to_next_day(season: RefCounted, now: int) -> int:
    var bias: int = season._bias_minutes() * 60
    return 86400 - posmod(now + bias, 86400)


static func _seconds_to_next_week(now: int) -> int:
    var days: int = floori(now / 86400.0)
    var weekday: int = posmod(days + 3, 7)
    return (7 - weekday) * 86400 - posmod(now, 86400)
