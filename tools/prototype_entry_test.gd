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
    # Phim mở đầu 3 shot (~15–18 giây), xong phim vào thẳng màn chọn lớp (không còn trang giấy da).
    var intro := entry.overlay as IntroCinematic
    if intro == null:
        _fail("Intro cinematic missing")
        return
    if IntroCinematic.SHOTS.size() != 3:
        _fail("Intro should have 3 shots, has %d" % IntroCinematic.SHOTS.size())
        return
    var intro_seconds: float = IntroCinematic.total_duration()
    if intro_seconds < 15.0 or intro_seconds > 18.0:
        _fail("Intro length %.1fs outside 15–18s" % intro_seconds)
        return
    if (entry.get_script() as Script).get_script_constant_map().has("STORY_PAGES"):
        _fail("Parchment story pages still present in entry")
        return
    await process_frame
    if intro._index != 0:
        _fail("Intro did not start on shot 1")
        return
    intro._gui_input(touch)
    if intro._index != 1:
        _fail("Tapping the intro did not advance to shot 2")
        return
    var intro_done: Array[bool] = [false]
    intro.finished.connect(func() -> void: intro_done[0] = true)
    (intro.find_child("IntroSkip", true, false) as Button).pressed.emit()
    for i: int in 120:
        if intro_done[0]:
            break
        await process_frame
    await process_frame
    var select := entry.layer.get_child(0) as CharacterSelect
    if not intro_done[0] or select == null or select.confirm_button.text != "BẮT ĐẦU HÀNH TRÌNH":
        _fail("Skipping the intro did not open character selection directly")
        return
    # Nút "Thử chiêu" ngay dưới bệ xoay 3D: bấm phát chiêu, bấm lại phát lại, đổi lớp thì dừng.
    var try_button := select.try_button
    if try_button == null or not try_button.is_inside_tree() or try_button.text != "Thử chiêu":
        _fail("Try-skill button missing")
        return
    var stage := select.preview.get_parent()
    if try_button.get_parent().get_parent() != stage or try_button.get_parent().get_index() != select.preview.get_index() + 1:
        _fail("Try-skill button is not right under the 3D preview")
        return
    for id: String in CharacterDB.ORDER:
        select._select(id)
        try_button.pressed.emit()
        if not select.preview.showcase_playing or select.preview.showcase_fx.get_child_count() == 0:
            _fail("Try-skill did not start (anim + VFX) for %s" % id)
            return
        await create_timer(0.35).timeout
        try_button.pressed.emit()
        await create_timer(0.3).timeout
    select._select("mage")
    if select.preview.showcase_playing or select.preview.showcase_fx.get_children().any(func(n: Node) -> bool: return not n.is_queued_for_deletion()):
        _fail("Changing class did not stop the try-skill showcase")
        return
    try_button.pressed.emit()
    await create_timer(3.5).timeout
    if select.preview.showcase_playing or select.preview.character.current_animation != "Idle_A":
        _fail("Try-skill did not return to idle (%s)" % select.preview.character.current_animation)
        return
    select._select("rogue")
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
    print("[entry] splash tap/timer, 3-shot intro (%.1fs) -> select, try-skill, new game, overwrite confirmation, continue=ok" % IntroCinematic.total_duration())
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
