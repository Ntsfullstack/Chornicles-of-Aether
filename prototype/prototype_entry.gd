extends Node
## Splash, menu chính, mở đầu, chọn nhân vật và vào trò chơi.

const STORY_PAGES := [
    ["VÌ SAO RƠI XUỐNG", "Gió lạnh. Cỏ cháy. Một vệt sao xanh đang tắt bên cạnh bạn.", "Bạn không nhớ mình là ai. Chỉ biết mình đã rơi từ bầu trời xuống rừng Lam Vụ."],
    ["NGƯỜI DẪN ĐƯỜNG", "Lyra tìm thấy bạn bên mảnh Aether còn cháy.", "Cô ấy đưa bạn về làng, nơi Eira đang chờ một người có thể nghe thấy tiếng gọi của Hải Đăng."],
    ["DẤU VẾT TRONG NGHĨA ĐỊA", "Bộ xương đang trồi lên từ lòng đất.", "Hãy tìm hiểu chuyện gì đang kéo chúng dậy, rồi quyết định con đường của riêng bạn."],
]

const KEY_ART := "res://assets/ui/menu/key_art.png"
var layer: CanvasLayer
var overlay: Control
var story_index := 0
var splash_active := false
var body_label: Label
var title_label: Label
var action_button: Button
const BACKGROUND_FPS := 10
var _previous_fps := -1

func _limit_background_rendering() -> void:
    if _previous_fps != -1:
        return
    var limit := Engine.max_fps
    if limit == 0 or limit > BACKGROUND_FPS:
        _previous_fps = limit
        Engine.max_fps = BACKGROUND_FPS

func _restore_frame_limit() -> void:
    if _previous_fps != -1 and Engine.max_fps == BACKGROUND_FPS:
        Engine.max_fps = _previous_fps
    _previous_fps = -1

func _exit_tree() -> void:
    _restore_frame_limit()

func _ready() -> void:
    if OS.has_feature("pc") and DisplayServer.get_name() != "headless" and not _perf_mode() and not _arg("--ui-shots"):
        var window := get_window()
        window.focus_exited.connect(_limit_background_rendering)
        window.focus_entered.connect(_restore_frame_limit)
        if not window.has_focus():
            _limit_background_rendering()
    layer = CanvasLayer.new()
    layer.layer = 200
    # Theme không truyền qua CanvasLayer -> gắn cho từng Control con.
    layer.child_entered_tree.connect(_apply_theme)
    add_child(layer)
    # Biên dịch sẵn shader trong lúc splash/menu để vào game không khựng.
    add_child(ShaderWarmup.new())
    if _arg("--ui-shots"):
        # Soát giao diện trên máy thật: vào thẳng game và tự chụp các màn hình chính.
        add_child(UiShotProbe.new())
        get_tree().create_timer(1.0).timeout.connect(func(): _start_game("knight"))
        return
    if _perf_mode():
        # Đo hiệu năng trên máy: bỏ splash/menu, vào thẳng game, in FPS mỗi 5 giây.
        add_child(PerfProbe.new())
        get_tree().create_timer(1.0).timeout.connect(func(): _start_game("knight"))
        return
    if OS.is_debug_build() and OS.has_feature("mobile"):
        # Bản debug trên điện thoại: chỉ ghi hiệu năng vào log (user://logs/godot.log), không tự chơi.
        var probe := PerfProbe.new()
        probe.tour = false
        add_child(probe)
    _show_splash()

func _arg(flag: String) -> bool:
    var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
    return args.has(flag) or args.has(flag.trim_prefix("--"))

func _perf_mode() -> bool:
    var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
    return args.has("--perf") or args.has("perf")

func _show_splash() -> void:
    splash_active = true
    overlay = _base_overlay()
    overlay.gui_input.connect(func(event: InputEvent):
        if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
            _finish_splash())
    var col := VBoxContainer.new()
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    overlay.add_child(col)
    var logo := CozyTheme.label_style(Label.new(), 104, CozyTheme.CREAM, true, 15)
    logo.text = "Chronicles of Aether"
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(logo)
    var tagline := CozyTheme.label_style(Label.new(), 32, CozyTheme.PARCHMENT, true, 5)
    tagline.text = "Tiếng Vọng Thiên Không"
    tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(tagline)
    get_tree().create_timer(2.5).timeout.connect(_finish_splash)

func _finish_splash() -> void:
    if not splash_active:
        return
    splash_active = false
    _show_menu()

func _show_menu() -> void:
    _clear_overlay()
    Sfx.area(&"menu")
    var menu := MainMenu.new()
    menu.save_data = SaveSystem.load_data()
    menu.continue_requested.connect(_start_game)
    menu.new_game_requested.connect(_begin_onboarding)
    menu.training_requested.connect(func() -> void: _start_game("rogue", true, "", true))
    layer.add_child(menu)

func _apply_theme(n: Node) -> void:
    if n is Control:
        (n as Control).theme = CozyTheme.get_theme()

func _begin_onboarding() -> void:
    _clear_overlay()
    var intro := IntroCinematic.new()
    layer.add_child(intro)
    overlay = intro
    intro.finished.connect(func() -> void:
        # Trang chữ đầu ("Vì sao rơi xuống") đã có trong phim: vào thẳng trang Lyra.
        story_index = 1
        _show_story())

func _show_story() -> void:
    _clear_overlay()
    overlay = _base_overlay()
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", CozyTheme.wood_panel(22))
    frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    frame.offset_left = -640
    frame.offset_right = 640
    frame.offset_top = -330
    frame.offset_bottom = 330
    overlay.add_child(frame)
    var paper := PanelContainer.new()
    paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(44))
    frame.add_child(paper)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 18)
    paper.add_child(content)
    title_label = CozyTheme.label_style(Label.new(), 54, CozyTheme.WOOD_DARK, true, 0)
    content.add_child(title_label)
    var rule := ColorRect.new()
    rule.color = Color(CozyTheme.WOOD, 0.4)
    rule.custom_minimum_size = Vector2(0, 3)
    content.add_child(rule)
    body_label = CozyTheme.label_style(Label.new(), 30, CozyTheme.INK, false, 0)
    body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(body_label)
    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 16)
    content.add_child(footer)
    var dots := HBoxContainer.new()
    dots.add_theme_constant_override("separation", 10)
    dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dots.alignment = BoxContainer.ALIGNMENT_BEGIN
    footer.add_child(dots)
    for i in STORY_PAGES.size():
        var dot := Panel.new()
        dot.custom_minimum_size = Vector2(44 if i == story_index else 18, 18)
        dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var sb := StyleBoxFlat.new()
        sb.bg_color = CozyTheme.AMBER if i <= story_index else Color(CozyTheme.WOOD_DARK, 0.2)
        sb.set_corner_radius_all(9)
        dot.add_theme_stylebox_override("panel", sb)
        dots.add_child(dot)
    var skip := Button.new()
    skip.text = "BỎ QUA"
    skip.custom_minimum_size = Vector2(200, 68)
    skip.pressed.connect(_show_character_select)
    footer.add_child(skip)
    action_button = Button.new()
    action_button.text = "TIẾP TỤC"
    action_button.theme_type_variation = &"PrimaryButton"
    action_button.custom_minimum_size = Vector2(300, 72)
    action_button.pressed.connect(_next_story_page)
    footer.add_child(action_button)
    _render_story_page()

func _render_story_page() -> void:
    var page: Array = STORY_PAGES[story_index]
    title_label.text = str(page[0])
    body_label.text = "%s\n\n%s" % [str(page[1]), str(page[2])]
    action_button.text = "CHỌN NHÂN VẬT" if story_index == STORY_PAGES.size() - 1 else "TIẾP TỤC"

func _next_story_page() -> void:
    if story_index >= STORY_PAGES.size() - 1:
        _show_character_select()
        return
    story_index += 1
    _show_story()

func _show_character_select() -> void:
    _clear_overlay()
    var select := CharacterSelect.open(layer, "rogue")
    select.confirmed.connect(_on_character_confirmed)

func _on_character_confirmed(id: String) -> void:
    _clear_overlay()
    var entry := NameEntry.open(layer, str(CharacterDB.get_def(id).get("name", "")))
    entry.confirmed.connect(func(player_name: String) -> void: _start_game(id, true, player_name))

var _game_started: bool = false

## Phòng Tập: đổi lớp bằng cách dựng lại game với lớp mới (bản lưu vẫn tắt).
func restart_training(id: String) -> void:
    for child: Node in get_children():
        if child.get("training_mode") == true:
            child.queue_free()
    await get_tree().process_frame
    _game_started = false
    _start_game(id, true, "", true)

func _start_game(id: String, new_game := false, player_name: String = "", training := false) -> void:
    # Chặn bấm đúp "Tiếp tục"/"Chọn": trước đây mỗi lần bấm tạo thêm một ván chồng lên nhau.
    if _game_started:
        return
    _game_started = true
    var router := get_node_or_null("/root/Router")
    if router != null:
        router.params = {"character_id": id}
        if not player_name.is_empty():
            router.params["player_name"] = player_name
    _clear_overlay()
    var started_ms: int = Time.get_ticks_msec()
    # Màn tải: nạp scene trên luồng phụ (thanh tiến độ chạy thật), rồi dựng thế giới (chặn vài giây) sau
    # khi màn tải đã hiện — trước đây màn hình đứng im ~6 giây trên iPhone, trông như bị đơ.
    var loading: Dictionary = _show_loading()
    for i: int in 2:
        await get_tree().process_frame
    const GAME_SCENE := "res://prototype/prototype_main.tscn"
    var packed: PackedScene = null
    if ResourceLoader.load_threaded_request(GAME_SCENE) == OK:
        var progress: Array = []
        while ResourceLoader.load_threaded_get_status(GAME_SCENE, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
            (loading.bar as ProgressBar).value = 5.0 + 65.0 * float(progress[0] if not progress.is_empty() else 0.0)
            await get_tree().process_frame
        packed = ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene
    if packed == null:
        packed = load(GAME_SCENE)
    (loading.bar as ProgressBar).value = 75.0
    (loading.label as Label).text = "Đang dựng thế giới…"
    for i: int in 2:
        await get_tree().process_frame
    var game: Node = packed.instantiate()
    game.start_fresh = new_game
    game.training_mode = training
    if training:
        # Tắt lưu trước khi dựng game: Phòng Tập không được ghi đè hành trình thật.
        SaveSystem.enabled = false
    # Dựng thế giới rải qua nhiều khung hình (thanh tải chạy theo từng vùng) — chặn liền một mạch thì iPhone
    # đứng hình quá lâu và bị iOS giết app.
    game.boot_async = true
    var bar := loading.bar as ProgressBar
    game.boot_progress.connect(func(fraction: float, _step: String) -> void:
        if is_instance_valid(bar):
            bar.value = 75.0 + 23.0 * fraction)
    add_child(game)
    if not game.booted:
        await game.boot_finished
    print("[entry] game loaded in %d ms" % (Time.get_ticks_msec() - started_ms))
    if new_game and not training:
        game._save_game()
    (loading.bar as ProgressBar).value = 100.0
    # Giữ màn tải thêm chút cho vài khung đầu (biên dịch shader, dựng cỏ) rồi mờ dần.
    for i: int in 12:
        await get_tree().process_frame
    var overlay: Control = loading.root
    if is_instance_valid(overlay):
        var fade := overlay.create_tween()
        fade.tween_property(overlay, "modulate:a", 0.0, 0.45)
        fade.tween_callback(overlay.queue_free)

const LOADING_TIPS: Array[String] = [
    "Mẹo: đánh trúng nguyên tố khắc chế sẽ phá khiên quái nhanh hơn.",
    "Mẹo: dấu ! vàng trên đầu NPC là nhiệm vụ mới, dấu ? xanh là nhiệm vụ đã xong.",
    "Mẹo: nhận ủy thác ở bảng gỗ của mỗi vùng để có thêm vàng và EXP.",
    "Mẹo: điểm lưu (đền thờ) hồi đầy máu và là nơi hồi sinh.",
    "Mẹo: đồ hoạ Thấp/Vừa trong Cài đặt giúp máy mát và mượt hơn.",
]

## Màn tải: ảnh nền + chữ trạng thái + thanh tiến độ + mẹo. Trả về {root, bar, label}.
func _show_loading() -> Dictionary:
    var root := _base_overlay()
    root.name = "LoadingScreen"
    var box := VBoxContainer.new()
    box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    box.position = Vector2(-560.0, -230.0)
    box.custom_minimum_size = Vector2(1120.0, 0.0)
    box.add_theme_constant_override("separation", 14)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(box)
    var label := CozyTheme.label_style(Label.new(), 34, CozyTheme.CREAM, true, 10)
    label.text = "Đang tải…"
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(label)
    var bar := ProgressBar.new()
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(1120.0, 26.0)
    bar.max_value = 100.0
    bar.value = 2.0
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color(0.13, 0.08, 0.05, 0.85)
    bar_bg.border_color = CozyTheme.OUTLINE
    bar_bg.set_border_width_all(3)
    bar_bg.set_corner_radius_all(13)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = Color("#F2C14E")
    bar_fill.set_corner_radius_all(11)
    bar_fill.set_expand_margin_all(-3.0)
    bar.add_theme_stylebox_override("background", bar_bg)
    bar.add_theme_stylebox_override("fill", bar_fill)
    box.add_child(bar)
    var tip := CozyTheme.label_style(Label.new(), 22, CozyTheme.CREAM, false, 6)
    tip.text = LOADING_TIPS[randi() % LOADING_TIPS.size()]
    tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(tip)
    # _base_overlay() đã gắn root vào layer — gắn lần nữa sẽ báo lỗi "already has a parent".
    return {"root": root, "bar": bar, "label": label}

func _base_overlay() -> Control:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    if ResourceLoader.exists(KEY_ART):
        # Ảnh key art phủ kín màn (cắt mép theo tỉ lệ máy), phóng to chầm chậm.
        var art := TextureRect.new()
        art.texture = load(KEY_ART)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        root.add_child(art)
        art.resized.connect(func() -> void: art.pivot_offset = art.size * 0.5)
        var zoom := art.create_tween()
        zoom.tween_property(art, "scale", Vector2.ONE * 1.06, 8.0).from(Vector2.ONE).set_trans(Tween.TRANS_SINE)
        var shade := ColorRect.new()
        shade.color = Color(0.06, 0.03, 0.1, 0.18)
        shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
        shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        root.add_child(shade)
    else:
        var backdrop := EntryBackdrop.new()
        backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        root.add_child(backdrop)
    layer.add_child(root)
    return root

func _clear_overlay() -> void:
    for child in layer.get_children():
        layer.remove_child(child)
        child.queue_free()
    overlay = null
