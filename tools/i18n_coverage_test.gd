extends SceneTree
## Quét chữ còn tiếng Việt khi chạy tiếng Anh: mở các màn hình chính, đọc chữ hiển thị (đã qua dịch) của
## mọi Control/Label3D đang hiện, in chuỗi gốc còn dấu tiếng Việt. Ghi danh sách vào <out>/i18n_missing.json.
## godot --headless --path . --script res://tools/i18n_coverage_test.gd -- <out_dir> [lang]
const GameScene = preload("res://prototype/prototype_main.tscn")
const VI := "ăắằẳẵặạảấầẩẫậđẹẻẽếềểễệỉịĩọỏốồổỗộơớờởỡợụủũưứừửữựỳỵỷỹĂẮẰẲẴẶẠẢẤẦẨẪẬĐẸẺẼẾỀỂỄỆỈỊĨỌỎỐỒỔỖỘƠỚỜỞỠỢỤỦŨƯỨỪỬỮỰỲỴỶỸ"  # chỉ chữ riêng tiếng Việt (é/à/ô… cũng có ở Pháp/Tây Ban Nha/Bồ Đào Nha)
var missing: Dictionary = {}
var shown: int = 0
var unchanged: Dictionary = {}

func _initialize() -> void:
    _run.call_deferred()

static func _is_language_name(text: String) -> bool:
    for entry: Array in Loc.LANGUAGES:
        if str(entry[1]) == text:
            return true
    return false

static func _has_vi(text: String) -> bool:
    for c: String in text:
        if VI.contains(c):
            return true
    return false

func _scan(node: Node, where: String) -> void:
    var text: String = ""
    if node is Label or node is Button or node is RichTextLabel or node is Label3D or node is LineEdit:
        var visible: bool = (node as CanvasItem).is_visible_in_tree() if node is CanvasItem else (node as Node3D).is_visible_in_tree()
        if visible:
            text = str(node.get("text"))
    if not text.is_empty():
        shown += 1
        var display: String = node.atr(text) if node.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else text
        # Tên ngôn ngữ trong bộ chọn ("Tiếng Việt") cố ý giữ tên gốc — không phải chữ sót dịch.
        if _has_vi(display) and not missing.has(text) and not _is_language_name(text):
            missing[text] = where
        elif display == text and RegEx.create_from_string("[A-Za-z]{2,}").search(text) != null:
            unchanged[text] = where
    if node is OptionButton:
        for i: int in (node as OptionButton).item_count:
            var item: String = (node as OptionButton).get_item_text(i)
            if _has_vi(node.atr(item)) and node.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED:
                missing[item] = where
    for child: Node in node.get_children():
        _scan(child, where)

func _settle(n: int = 8) -> void:
    for i in n:
        await process_frame

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var out: String = args[0] if args.size() > 0 else OS.get_temp_dir()
    Loc.apply(args[1] if args.size() > 1 and not args[1].begins_with("--") else Loc.current())
    SaveSystem.enabled = false
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await _settle(10)
    _scan(root, "hud")
    # Menu nhân vật: từng tab.
    game._open_inventory()
    await _settle()
    var menu: Node = game.character_menu
    if menu != null:
        for i: int in menu.TAB_NAMES.size():
            menu._switch(i)
            await _settle(4)
            _scan(root, "menu_tab_%d" % i)
        menu._close_menu()
        await _settle()
    get_root_tree_unpause(game)
    game._open_world_map()
    await _settle()
    _scan(root, "world_map")
    game._close_world_map()
    await _settle()
    game._talk_to_quest_npc("Eira")
    await _settle()
    _scan(root, "dialogue")
    if game.dialogue_overlay != null:
        game.dialogue_overlay.queue_free()
        game.dialogue_overlay = null
    await _settle()
    game._open_menu()
    await _settle()
    _scan(root, "pause_menu")
    for child: Node in game.popup_layer.get_children():
        child.queue_free()
    await _settle()
    game._open_journal()
    await _settle()
    _scan(root, "journal")
    for child: Node in game.popup_layer.get_children():
        child.queue_free()
    await _settle()
    # Mọi nhiệm vụ: bảng theo dõi trên HUD + hội thoại nhận/trả của người giao.
    var qm: QuestManager = game.quest_manager
    var saved_states: Dictionary = qm.states.duplicate()
    for id: String in qm.definitions:
        qm.states[id] = QuestManager.ACTIVE
        qm.tracked_id = id
        game._update_progress_hud()
        await _settle(2)
        _scan(game.hud_layer, "quest_hud:" + id)
        var giver: String = str(qm.get_quest(id).get("giver_npc", ""))
        for status: String in [QuestManager.AVAILABLE, QuestManager.COMPLETED]:
            if giver.is_empty():
                break
            qm.states[id] = status
            game._quest_mark_clock = 0.0
            game._talk_to_quest_npc(giver)
            await _settle(2)
            _scan(game.hud_layer, "dialogue:" + id)
            if game.dialogue_overlay != null:
                game.dialogue_overlay.queue_free()
                game.dialogue_overlay = null
            await _settle(1)
        qm.states[id] = saved_states.get(id, QuestManager.LOCKED)
    qm.states = saved_states
    for mode: String in ["shop", "forge", "alchemy", "fisher"]:
        game._open_shop(mode)
        await _settle()
        _scan(game.popup_layer, "shop:" + mode)
        if game.shop_menu != null:
            game.shop_menu.queue_free()
            game.shop_menu = null
        paused = false
        await _settle()
    if game.bounty_boards != null:
        for region: String in ["r1_forest", "r2_coast", "r5_isles", "r7_highland"]:
            game.bounty_boards.open(region)
            await _settle()
            _scan(game.popup_layer, "bounty:" + region)
            for child: Node in game.popup_layer.get_children():
                child.queue_free()
            paused = false
            await _settle()
    for id: String in qm.definitions:
        qm.states[id] = QuestManager.ACTIVE if qm.get_quest(id).get("type") == "side" else QuestManager.LOCKED
    game._update_progress_hud()
    await _settle()
    _scan(game.hud_layer, "side_quests")
    qm.states = saved_states
    game._toggle_quest_panel()
    await _settle()
    _scan(root, "quest_panel")
    var main_menu: Control = load("res://prototype/ui/main_menu.gd").new()
    root.add_child(main_menu)
    await _settle()
    _scan(main_menu, "main_menu")
    main_menu._open_settings()
    await _settle()
    _scan(main_menu, "settings")
    main_menu.queue_free()
    # Màn chọn nhân vật: đủ mọi lớp (chữ kỹ năng khác nhau từng lớp).
    var select: CharacterSelect = load("res://prototype/ui/character_select.gd").new()
    root.add_child(select)
    await _settle()
    for id: String in CharacterDB.ORDER:
        select._select(id)
        await _settle()
        _scan(select, "select_" + id)
    select.queue_free()
    var same := FileAccess.open(out + "/i18n_unchanged.json", FileAccess.WRITE)
    same.store_string(JSON.stringify(unchanged, "\t"))
    var file := FileAccess.open(out + "/i18n_missing.json", FileAccess.WRITE)
    file.store_string(JSON.stringify(missing, "\t"))
    for text: String in missing:
        print("[i18n] SÓT (%s): %s" % [missing[text], text.replace("\n", "⏎").left(120)])
    print("[i18n] %d chữ hiển thị, %d còn tiếng Việt" % [shown, missing.size()])
    print("[i18n] " + ("PASS" if missing.is_empty() else "FAIL"))
    quit(0 if missing.is_empty() else 1)

func get_root_tree_unpause(_game: Node) -> void:
    paused = false
