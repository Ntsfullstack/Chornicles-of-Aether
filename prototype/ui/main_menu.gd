class_name MainMenu
extends Control
## Menu chính dùng cùng theme gỗ + giấy da với entry flow.

const SETTINGS_PATH := "user://settings.json"

signal new_game_requested
signal continue_requested(character_id: String)
signal training_requested
## Đợt B2: mở màn 5 Khay Nhân Vật (TIẾP TỤC khi có ≥2 nhân vật, ĐỔI NHÂN VẬT, hoặc khi đã đủ 5 khay).
signal slots_requested
## Đợt D: mở popup Tài Khoản (mã khôi phục / xoá dữ liệu tài khoản) ngay từ màn chính — prototype_entry nối.
signal account_requested

var save_data: Dictionary
var continue_button: Button
var switch_button: Button
var status_label: Label
var menu_column: VBoxContainer
var account_button: Button
## Đợt D: account_panel.gd mở popup vào `game.popup_layer` → ở màn chính chính là menu này.
var popup_layer: Node
var settings: Dictionary = {"music": 0.8, "sfx": 0.8, "vibration": true}

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme = CozyTheme.get_theme()
    process_mode = Node.PROCESS_MODE_ALWAYS
    settings = read_settings()
    popup_layer = self
    _apply_audio()
    _build()

func _build() -> void:
    var background := TextureRect.new()
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    var image_path := "res://assets/ui/menu/menu_art.png"
    for fallback_path: String in ["res://assets/ui/menu/key_art.png", "res://assets/ui/menu/menu_background.png"]:
        if not ResourceLoader.exists(image_path):
            image_path = fallback_path
    if ResourceLoader.exists(image_path):
        background.texture = load(image_path)
    else:
        var fallback := EntryBackdrop.new()
        fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        add_child(fallback)
    if background.texture != null:
        add_child(background)
    var shade := ColorRect.new()
    shade.color = Color(0.08, 0.05, 0.08, 0.28)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    var motes := Fireflies.new()
    motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(motes)
    var side := PanelContainer.new()
    side.add_theme_stylebox_override("panel", CozyTheme.wood_panel(28))
    side.set_anchors_preset(Control.PRESET_CENTER_LEFT)
    _place_side(side)
    get_viewport().size_changed.connect(_place_side.bind(side))
    # Đợt B2: thêm nút ĐỔI NHÂN VẬT → khung cao hơn chút, nút thấp hơn chút để bản PC debug (7 nút) không tràn.
    side.offset_top = -415
    side.offset_bottom = 415
    add_child(side)
    menu_column = VBoxContainer.new()
    menu_column.add_theme_constant_override("separation", 12)
    menu_column.alignment = BoxContainer.ALIGNMENT_CENTER
    side.add_child(menu_column)
    var logo := CozyTheme.label_style(Label.new(), 64, CozyTheme.CREAM, true, 12)
    logo.text = "Chronicles of Aether"
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_column.add_child(logo)
    var tagline := CozyTheme.label_style(Label.new(), 24, CozyTheme.PARCHMENT, false, 2)
    tagline.text = "Tiếng Vọng Thiên Không"
    tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_column.add_child(tagline)
    status_label = CozyTheme.label_style(Label.new(), 20, CozyTheme.PARCHMENT, false, 2)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_column.add_child(status_label)
    continue_button = _button("TIẾP TỤC", _continue_game, true)
    menu_column.add_child(continue_button)
    switch_button = _button("ĐỔI NHÂN VẬT", slots_requested.emit, false)
    switch_button.name = "SwitchCharacterButton"
    switch_button.custom_minimum_size.y = 62
    menu_column.add_child(switch_button)
    menu_column.add_child(_button("CHƠI MỚI", _new_game, true))
    if OS.is_debug_build():
        # Chỉ bản debug: Phòng Tập thử mọi kỹ năng của mọi lớp, không đụng tới bản lưu.
        menu_column.add_child(_button("PHÒNG TẬP", training_requested.emit, false))
    # Đợt D: CÀI ĐẶT + TÀI KHOẢN chung một hàng để khung không cao thêm.
    var settings_row := HBoxContainer.new()
    settings_row.name = "SettingsAccountRow"
    settings_row.add_theme_constant_override("separation", 12)
    menu_column.add_child(settings_row)
    for spec: Array in [["CÀI ĐẶT", _open_settings, "SettingsButton"], ["TÀI KHOẢN", account_requested.emit, "AccountButton"]]:
        var half := _button(str(spec[0]), spec[1], false)
        half.name = str(spec[2])
        half.custom_minimum_size = Vector2(234, 68)
        half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        half.add_theme_font_size_override("font_size", 24)
        half.clip_text = true
        settings_row.add_child(half)
        if spec[2] == "AccountButton":
            account_button = half
    menu_column.add_child(_button("GHI CÔNG", _open_credits, false))
    if not OS.has_feature("mobile"):
        menu_column.add_child(_button("THOÁT", _quit_game, false))
    _refresh_save_state()

## Khung menu bên trái: né tai thỏ / Dynamic Island của điện thoại.
func _place_side(side: Control) -> void:
    side.offset_left = maxf(84.0, SafeArea.screen_insets(get_viewport()).x + 12.0)
    side.offset_right = side.offset_left + 660.0

func _button(caption: String, callback: Callable, primary: bool) -> Button:
    var b := Button.new()
    b.text = caption
    b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
    b.custom_minimum_size = Vector2(480, 68)
    b.add_theme_font_size_override("font_size", 28)
    b.pressed.connect(callback)
    return b

func _refresh_save_state() -> void:
    var valid := not save_data.is_empty()
    continue_button.disabled = not valid
    continue_button.modulate.a = 1.0 if valid else 0.45
    # ĐỔI NHÂN VẬT chỉ hiện khi tài khoản đã có ít nhất một nhân vật.
    switch_button.visible = SaveSystem.used_slot_count() > 0
    if not valid:
        status_label.text = "Chưa có hành trình được lưu"
        return
    var stats: Dictionary = save_data.get("stats", {})
    var quest_data: Dictionary = save_data.get("quest_manager", save_data.get("quest", save_data))
    var manager := QuestManager.new()
    manager.from_dict(quest_data)
    var tracked := str(manager.tracked_quest().get("title", "Chưa theo dõi nhiệm vụ"))
    status_label.text = "%s  ·  Cấp %d\n%s" % [CharacterDB.display_name(str(stats.get("character_id", "rogue"))), int(stats.get("level", 1)), tracked]

func _continue_game() -> void:
    if save_data.is_empty():
        return
    # Có từ 2 nhân vật trở lên: chọn nhân vật ở màn 5 Khay; chỉ 1 nhân vật thì vào thẳng như cũ.
    if SaveSystem.used_slot_count() > 1:
        slots_requested.emit()
        return
    continue_requested.emit(str(save_data.get("stats", {}).get("character_id", "rogue")))

## Chơi mới KHÔNG BAO GIỜ ghi đè nhân vật cũ: nhân vật mới luôn vào khay trống (đủ 5 khay thì mời mở màn Khay
## Nhân Vật để xoá bớt).
func _new_game() -> void:
    if SaveSystem.used_slot_count() == 0 and save_data.is_empty():
        new_game_requested.emit()
        return
    var free_slot: int = SaveSystem.first_empty_slot()
    if free_slot < 0:
        var full := ModalPopup.confirm(self, "Đã đủ nhân vật", "Mọi khay nhân vật đều đã có người. Mở Khay Nhân Vật để chọn hoặc xoá bớt một nhân vật.", func(): slots_requested.emit.call_deferred(), "Mở Khay Nhân Vật", "Đóng")
        _style_popup(full)
        return
    var message: String = Loc.t("Nhân vật mới sẽ ở Khay %d. Các hành trình hiện có vẫn được giữ nguyên.") % (free_slot + 1)
    var popup := ModalPopup.confirm(self, "Tạo nhân vật mới", message, func(): new_game_requested.emit.call_deferred(), "Tạo mới", "Hủy")
    _style_popup(popup)

func _style_popup(popup: ModalPopup) -> void:
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(24))
    CozyTheme.label_style(popup.title_label, 42, CozyTheme.INK)

func _open_settings() -> void:
    var popup := ModalPopup.open(self, "CÀI ĐẶT", 760)
    _style_popup(popup)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 18)
    grid.add_theme_constant_override("v_separation", 14)
    popup.body.add_child(grid)
    _setting_slider(grid, "Âm lượng nhạc", "music")
    _setting_slider(grid, "Âm lượng hiệu ứng", "sfx")
    for slider: Node in grid.find_children("*", "HSlider", true, false):
        style_slider(slider as HSlider)
    var label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, false, 0)
    label.text = "Rung khi trúng đòn"
    grid.add_child(label)
    var check := CheckButton.new()
    check.button_pressed = bool(settings.get("vibration", true))
    check.toggled.connect(func(v: bool):
        settings["vibration"] = v
        _save_settings())
    grid.add_child(check)
    grid.add_child(Control.new())
    var graphics_label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, false, 0)
    graphics_label.text = "Đồ hoạ"
    grid.add_child(graphics_label)
    grid.add_child(GraphicsSettings.picker(func(level: String):
        settings["graphics"] = level
        GraphicsSettings.apply_viewport(get_viewport(), level)))
    grid.add_child(Control.new())
    var language_label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, false, 0)
    language_label.text = "Ngôn ngữ"
    grid.add_child(language_label)
    grid.add_child(language_picker(func(code: String) -> void:
        settings["language"] = code
        _save_settings()))
    grid.add_child(Control.new())
    popup.add_action("Đóng", Callable(), true)

## Chọn ngôn ngữ (đổi ngay; chữ đang hiện tự dịch lại). Tên ngôn ngữ luôn hiện bằng chính ngôn ngữ đó.
static func language_picker(on_pick: Callable = Callable()) -> OptionButton:
    var picker := OptionButton.new()
    picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
    picker.custom_minimum_size = Vector2(300, 46)
    var current: String = Loc.current()
    for i: int in Loc.LANGUAGES.size():
        picker.add_item(str(Loc.LANGUAGES[i][1]), i)
        if Loc.LANGUAGES[i][0] == current:
            picker.select(i)
    picker.item_selected.connect(func(index: int) -> void:
        var code: String = str(Loc.LANGUAGES[index][0])
        if on_pick.is_valid():
            on_pick.call(code)
        else:
            Loc.save_choice(code)
        Loc.apply(code))
    return picker

## Ghi công tác giả asset/nhạc/font (bắt buộc với icon CC BY của game-icons.net). Nội dung: data/credits.json.
func _open_credits() -> void:
    var popup := ModalPopup.open(self, "GHI CÔNG", 900)
    _style_popup(popup)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(840, 420)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    popup.body.add_child(scroll)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 6)
    scroll.add_child(column)
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
    var sections: Array = parsed.get("sections", []) if parsed is Dictionary else []
    for section: Dictionary in sections:
        var title := CozyTheme.label_style(Label.new(), 26, CozyTheme.WOOD_DARK, true, 0)
        title.text = str(section.get("title", ""))
        title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        column.add_child(title)
        for line: Variant in section.get("lines", []):
            var text := CozyTheme.label_style(Label.new(), 19, CozyTheme.INK, false, 0)
            text.text = str(line)
            text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            text.custom_minimum_size.x = 800
            text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
            column.add_child(text)
        column.add_child(Control.new())
    popup.add_action("Đóng", Callable(), true)

func _setting_slider(parent: GridContainer, caption: String, key: String) -> void:
    var label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, false, 0)
    label.text = caption
    parent.add_child(label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = float(settings.get(key, 0.8))
    slider.custom_minimum_size = Vector2(300, 42)
    parent.add_child(slider)
    var value := CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD_DARK, true, 0)
    value.text = "%d%%" % roundi(slider.value * 100.0)
    parent.add_child(value)
    slider.value_changed.connect(func(v: float):
        settings[key] = v
        value.text = "%d%%" % roundi(v * 100.0)
        _save_settings())

## Thanh âm lượng dùng chung cho menu chính và menu tạm dừng trong game: đổi là nghe ngay và lưu vào settings.json.
static func volume_row(caption: String, key: String) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    var label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, false, 0)
    label.text = caption
    label.custom_minimum_size = Vector2(230, 0)
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = float(read_settings().get(key, 0.8))
    slider.custom_minimum_size = Vector2(300, 42)
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    style_slider(slider)
    row.add_child(slider)
    var value := CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD_DARK, true, 0)
    value.text = "%d%%" % roundi(slider.value * 100.0)
    value.custom_minimum_size = Vector2(70, 0)
    row.add_child(value)
    slider.value_changed.connect(func(v: float) -> void:
        value.text = "%d%%" % roundi(v * 100.0)
        store_setting(key, v))
    return row

## Ray gỗ tối + phần đã kéo màu vàng, đủ dày để thấy và bấm trên điện thoại
## (style thanh trượt của theme có ray cao 0 px nên chỉ còn núm hình thoi).
static func style_slider(slider: HSlider) -> void:
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#5A3519")
    track.set_corner_radius_all(8)
    track.content_margin_top = 8
    track.content_margin_bottom = 8
    var fill := track.duplicate() as StyleBoxFlat
    fill.bg_color = Color("#F2B632")
    slider.add_theme_stylebox_override("slider", track)
    slider.add_theme_stylebox_override("grabber_area", fill)
    slider.add_theme_stylebox_override("grabber_area_highlight", fill)

## Ghi một khoá cài đặt (giữ nguyên các khoá khác) và áp âm lượng ngay.
static func store_setting(key: String, value: Variant) -> void:
    var current := read_settings()
    current[key] = value
    var tree := Engine.get_main_loop() as SceneTree
    var state: Node = tree.root.get_node_or_null("GameState") if tree != null else null
    if state != null and key in ["music", "sfx"]:
        state.set_setting(key, clampf(float(value), 0.0, 1.0))
    if not SaveSystem.enabled:
        return
    var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(current, "\t"))

static func read_settings() -> Dictionary:
    var defaults := {"music": 0.8, "sfx": 0.8, "vibration": true}
    if FileAccess.file_exists(SETTINGS_PATH):
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
        if parsed is Dictionary:
            defaults.merge(parsed, true)
    return defaults

func _apply_audio() -> void:
    var state := get_node_or_null("/root/GameState")
    if state != null:
        for key in ["music", "sfx"]:
            state.set_setting(key, clampf(float(settings[key]), 0.0, 1.0))

func _save_settings() -> void:
    _apply_audio()
    if not SaveSystem.enabled:
        return
    var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(settings, "\t"))

func _quit_game() -> void:
    get_tree().quit()


class Fireflies extends Control:
    var elapsed := 0.0

    func _process(delta: float) -> void:
        elapsed += delta
        queue_redraw()

    func _draw() -> void:
        for i in 22:
            var phase := float(i) * 2.399
            var origin := Vector2(0.35 + fposmod(phase, 0.65), 0.37 + fposmod(phase * 0.69, 0.6)) * size
            var p := origin + Vector2(sin(phase + elapsed * 0.73) * 26.0, cos(phase * 1.2 + elapsed * 0.54) * 16.0)
            var glow := 0.35 + 0.3 * sin(phase + elapsed * 1.48)
            draw_circle(p, 9.0, Color(1.0, 0.8, 0.43, glow * 0.12), true, -1.0, true)
            draw_circle(p, 2.3, Color(1.0, 0.9, 0.62, glow), true, -1.0, true)
