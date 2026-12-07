class_name UiShotProbe
extends Node
## Chế độ --ui-shots: vào game, lần lượt mở các màn hình chính và tự chụp ảnh vào user://ui_shots/
## (trên iOS là Documents/ui_shots, tải về bằng xcrun devicectl … copy from). Dùng để soát bố cục trên máy thật.

const DIR := "user://ui_shots"
var _game: Node


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    DirAccess.make_dir_recursive_absolute(DIR)
    for f: String in DirAccess.get_files_at(DIR):
        DirAccess.remove_absolute(DIR + "/" + f)
    _run.call_deferred()


func _wait(seconds: float) -> void:
    await get_tree().create_timer(seconds, true).timeout


func _run() -> void:
    await _wait(12.0)
    _game = get_tree().root.find_child("PrototypeMain", true, false)
    if _game == null:
        print("[ui_shots] no game")
        return
    var window: Vector2i = DisplayServer.window_get_size()
    var safe: Rect2i = DisplayServer.get_display_safe_area()
    var visible_rect: Rect2 = get_viewport().get_visible_rect()
    print("[ui_shots] window=%s safe=%s viewport=%s scale=%.2f" % [window, safe, visible_rect.size, DisplayServer.screen_get_scale()])
    _game.player.invulnerable_time = 9999.0
    await _shot("01_hud_village")
    # Chiến đấu: tới bãi quái đầu tiên của Rừng Lam Vụ.
    for zone: Dictionary in _game.spawn_zones:
        if str(zone.get("region", "")) == "r1_forest":
            _game.player.global_position = _game._spawn_at(zone) + Vector3(0, 1, 4)
            _game._load_forest_floor()
            _game._sync_overworld_spawns()
            break
    await _wait(3.0)
    await _shot("02_hud_combat")
    _game._toggle_quest_panel()
    await _shot("03_hud_quest_toggled")
    _game._toggle_quest_panel()
    for tab: int in CharacterMenu.TAB_NAMES.size():
        _game.character_menu = CharacterMenu.open(_game.popup_layer, _game.char_stats, _game._use_item, tab, _game._on_breakthrough_pressed)
        await _shot("1%d_bag_%s" % [tab, str(CharacterMenu.TAB_NAMES[tab])])
        await _cleanup()
    _game._open_world_map()
    await _shot("20_world_map")
    await _cleanup()
    _game._open_menu()
    await _shot("21_pause_menu")
    await _cleanup()
    _game._open_journal()
    await _shot("22_journal")
    await _cleanup()
    _game._open_shop("shop")
    await _shot("23_shop")
    await _cleanup()
    _game._open_shop("forge")
    await _shot("24_forge")
    await _cleanup()
    _game._open_dialogue()
    await _shot("25_dialogue")
    await _cleanup()
    print("[ui_shots] done %d files" % DirAccess.get_files_at(DIR).size())


func _shot(shot_name: String) -> void:
    await _wait(1.2)
    await RenderingServer.frame_post_draw
    var image: Image = get_viewport().get_texture().get_image()
    image.save_png(DIR + "/" + shot_name.replace(" ", "_") + ".png")
    print("[ui_shots] %s %s" % [shot_name, image.get_size()])


func _cleanup() -> void:
    for child: Node in _game.popup_layer.get_children():
        child.queue_free()
    if _game.dialogue_overlay != null:
        _game.dialogue_overlay.queue_free()
        _game.dialogue_overlay = null
    if is_instance_valid(_game.world_map):
        _game._close_world_map()
    _game.character_menu = null
    get_tree().paused = false
    _game._set_hud_visible(true)
    await _wait(0.6)
