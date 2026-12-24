extends Node
## Splash, menu chính, mở đầu, chọn nhân vật và vào trò chơi.

const KEY_ART := "res://assets/ui/menu/key_art.png"
## Đợt B2: màn 5 Khay Nhân Vật (không class_name).
const CharacterSlotsScreen := preload("res://prototype/ui/character_slots_screen.gd")
var layer: CanvasLayer
var overlay: Control
var splash_active := false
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
    # Save v2: migrate save v1 → slot_0 (một lần, có bản .bak) và chọn khay đang chơi trước khi đọc save.
    SaveSystem.boot()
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
    menu.slots_requested.connect(_show_slots)
    menu.training_requested.connect(func() -> void: _start_game("rogue", true, "", true))
    menu.account_requested.connect(_open_menu_account.bind(menu))  # Đợt D: Tài Khoản ở màn chính
    layer.add_child(menu)
    if NetClientScript.live_allowed():
        ask_analytics_once(menu)
        _menu_liveops(menu).account_sync()  # nền; vào game giữa chừng thì bỏ dở, lần sau làm lại

const NetClientScript := preload("res://prototype/net/net_client.gd")

## Hỏi MỘT lần có gửi số liệu ẩn danh không. Không trả lời / đóng popup = không gửi.
static func ask_analytics_once(host: Node) -> ModalPopup:
    if bool(SaveSystem.account_get(NetClientScript.ANALYTICS_ASKED_KEY, false)):
        return null
    var popup := ModalPopup.confirm(host, "Giúp cải thiện trò chơi?",
        "Cho phép gửi số liệu chơi ẩn danh (như cấp độ, chương đã qua, thời gian chơi) để cân bằng game tốt hơn? Không gửi tên hay bản lưu. Bạn có thể đổi bất cứ lúc nào trong mục Tài Khoản.",
        func() -> void: NetClientScript.set_analytics_enabled(true), "Đồng ý", "Không, cảm ơn")
    popup.name = "AnalyticsConsentPopup"
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
    CozyTheme.label_style(popup.body.get_child(0) as Label, 24, CozyTheme.INK, false, 0)
    popup.closed.connect(func() -> void: SaveSystem.account_set(NetClientScript.ANALYTICS_ASKED_KEY, true))
    return popup

## Đợt D: popup Tài Khoản ở màn chính (không có cảnh game). LiveOps + NetClient riêng, sống cùng menu;
## offline thì panel tự báo "Cần kết nối mạng". Xoá tài khoản (yêu cầu Apple/Google) vào được mà không cần vào game.
## Xung đột bản lưu đám mây (nếu có sau khi khôi phục) để game xử lý ở lần vào sau.
func _open_menu_account(menu: MainMenu) -> void:
    if not is_instance_valid(menu):
        return
    var panel: ModalPopup = preload("res://prototype/net/account_panel.gd").open(menu, _menu_liveops(menu))
    # Vừa tải nhân vật về: dựng lại menu để nút Tiếp Tục / Khay nhận ra.
    panel.closed.connect(func() -> void:
        if is_instance_valid(menu) and menu.has_meta("slots_restored"):
            _show_menu.call_deferred())

func _menu_liveops(menu: MainMenu) -> Node:
    var lo: Node = menu.get_node_or_null("MenuLiveOps")
    if lo == null:
        lo = preload("res://prototype/net/liveops.gd").new()
        lo.name = "MenuLiveOps"
        lo.process_mode = Node.PROCESS_MODE_ALWAYS
        menu.add_child(lo)
        lo.setup(menu)
        var saved: Variant = SaveSystem.load_data().get("liveops", {})
        lo.restore(saved if saved is Dictionary else {})
        lo.conflict_handler = func(_info: Dictionary) -> void: pass
        lo.slots_restored.connect(func(_count: int) -> void: menu.set_meta("slots_restored", true))
    return lo

func _apply_theme(n: Node) -> void:
    if n is Control:
        (n as Control).theme = CozyTheme.get_theme()

# ---------- Slots (Đợt B2): màn 5 Khay Nhân Vật ----------
func _show_slots() -> void:
    _clear_overlay()
    var screen: Control = CharacterSlotsScreen.new()
    screen.name = "CharacterSlots"
    layer.add_child(screen)
    overlay = screen
    screen.back_requested.connect(_show_menu)
    screen.play_requested.connect(func(slot: int, character_id: String) -> void:
        SaveSystem.select_slot(slot)
        _start_game(character_id))
    screen.create_requested.connect(func(slot: int) -> void:
        _begin_onboarding(slot))

## Tạo nhân vật mới ở khay `slot` (-1 = khay trống đầu tiên). Không bao giờ dùng khay đã có nhân vật.
## Phim mở đầu chỉ chiếu cho nhân vật đầu tiên của tài khoản (nhân vật sau vào thẳng màn chọn lớp);
## vào game vẫn là ván mới (start_fresh → cảnh mở đầu ch0, tutorial_stage 0).
func _begin_onboarding(slot: int = -1) -> void:
    var target: int = slot if slot >= 0 and not SaveSystem.slot_used(slot) else SaveSystem.first_empty_slot()
    if target < 0:
        _show_slots()
        return
    var first_hero: bool = SaveSystem.used_slot_count() == 0
    SaveSystem.select_slot(target)
    _clear_overlay()
    if not first_hero:
        _show_character_select()
        return
    var intro := IntroCinematic.new()
    layer.add_child(intro)
    overlay = intro
    # Phim 3 shot đã kể đủ "vì sao rơi": xong phim (hoặc bấm Bỏ qua) vào thẳng màn chọn lớp.
    intro.finished.connect(_show_character_select)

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
