extends SceneTree

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-entry-%d.json" % OS.get_process_id())
    var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
    root.add_child(entry)
    if not entry.splash_active:
        _fail("Splash did not start")
        return
    var touch := InputEventScreenTouch.new()
    touch.pressed = true
    entry.overlay.gui_input.emit(touch)
    var menu := entry.layer.get_child(0) as MainMenu
    if menu == null or not menu.continue_button.disabled:
        _fail("Menu did not start with Continue disabled")
        return
    menu._new_game()
    # Phim mở đầu thay trang chữ đầu tiên; xong phim thì vào thẳng trang 1.
    var intro := entry.overlay as IntroCinematic
    if intro == null:
        _fail("Intro cinematic missing")
        return
    intro.finished.emit()
    for page in range(1, entry.STORY_PAGES.size()):
        if entry.title_label == null or entry.story_index != page:
            _fail("Onboarding page %d missing" % page)
            return
        entry.action_button.pressed.emit()
    var select := entry.layer.get_child(0) as CharacterSelect
    if select == null or select.confirm_button.text != "BẮT ĐẦU HÀNH TRÌNH":
        _fail("Character selection missing")
        return
    select.confirm_button.pressed.emit()
    var naming := entry.layer.find_child("NameEntry", true, false) as NameEntry
    if naming == null:
        _fail("Name entry missing after character selection")
        return
    naming._input.text = "  Aren  "
    naming._submit()
    var game: Node = await _wait_game(entry)
    if game == null:
        _fail("Game never finished loading after the loading screen")
        return
    if game.char_stats.character_id != "rogue":
        _fail("New character did not enter gameplay")
        return
    if game.char_stats.player_name != "Aren" or not str(game.name_label.text).begins_with("Aren"):
        _fail("Chosen name not shown on the HUD (%s)" % game.name_label.text)
        return
    entry.queue_free()
    await process_frame

    SaveSystem.enabled = true
    var stats := CharacterStats.new()
    stats.configure_character("mage")
    stats.level = 4
    var quest := QuestManager.new()
    quest.from_dict({"accepted": true, "count": 2})
    SaveSystem.save({"stats": stats.to_dict(), "quest_manager": quest.to_dict()})
    if SaveSystem.load_data().is_empty():
        _fail("Could not write fixture to isolated save path")
        return
    entry = load("res://prototype/prototype_entry.tscn").instantiate()
    root.add_child(entry)
    await create_timer(2.6).timeout
    menu = entry.layer.get_child(0) as MainMenu
    if menu == null or menu.continue_button.disabled or not menu.status_label.text.contains("Cấp 4") or not menu.status_label.text.contains("Dấu vết trong nghĩa địa"):
        _fail("Timed splash or saved journey preview did not work")
        return
    menu._new_game()
    var popup: ModalPopup = null
    for child in menu.get_children():
        if child is ModalPopup:
            popup = child
    if popup == null or SaveSystem.load_data().is_empty():
        _fail("New game did not ask before replacing an existing save")
        return
    popup.actions.get_child(0).pressed.emit()
    await create_timer(0.2).timeout
    menu.continue_button.pressed.emit()
    game = await _wait_game(entry)
    if game == null:
        _fail("Continue never finished loading")
        return
    if game.char_stats.character_id != "mage" or game.char_stats.level != 4 or game.quest_manager.objective_progress("ch1_graveyard", 1) != 2:
        _fail("Continue did not load straight into saved gameplay")
        return
    SaveSystem.enabled = false
    SaveSystem.wipe()
    print("[entry] splash tap/timer, new game, overwrite confirmation, continue=ok")
    quit(0)

func _fail(message: String) -> void:
    SaveSystem.enabled = false
    SaveSystem.wipe()
    push_error(message)
    quit(1)


## Màn tải dựng game bất đồng bộ: chờ PrototypeMain xuất hiện (tối đa ~10 giây).
func _wait_game(entry: Node) -> Node:
    for i: int in 600:
        var game: Node = entry.get_node_or_null("PrototypeMain")
        if game != null and game.get("char_stats") != null and bool(game.get("booted")):
            return game
        await process_frame
    return null
