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
    if "--ui-faces" in OS.get_cmdline_args():
        await _faces_sheet()
        print("[ui_shots] done faces")
        return
    var only_tab: int = -1
    for arg: String in OS.get_cmdline_args():
        if arg.begins_with("--ui-tab="):
            only_tab = int(arg.trim_prefix("--ui-tab="))
    if only_tab >= 0:
        _game.character_menu = CharacterMenu.open(_game.popup_layer, _game.char_stats, _game._use_item, only_tab, _game._on_breakthrough_pressed)
        await _shot("1%d_bag_%s" % [only_tab, str(CharacterMenu.TAB_NAMES[only_tab])])
        print("[ui_shots] done 1 files")
        return
    if "--ui-quick" in OS.get_cmdline_args() or "--ui-quick" in OS.get_cmdline_user_args():
        await _dialogues()
        print("[ui_shots] done %d files" % DirAccess.get_files_at(DIR).size())
        return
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
    await _dialogues()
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


func _dialogues() -> void:
    # Hội thoại thật: tới cạnh NPC đang có nhiệm vụ (ưu tiên Hagan/Bram) rồi bấm tương tác như người chơi.
    var talked := 0
    for entry: Dictionary in _game.npcs:
        var npc_name: String = str(entry.get("npc_name", ""))
        if npc_name.is_empty() or _game._npc_quest(npc_name).is_empty() or not is_instance_valid(entry.get("node")):
            continue
        var node: Node3D = entry["node"]
        _game.player.global_position = node.global_position + node.global_transform.basis.z * 2.2 + Vector3.UP * 0.5
        await _wait(1.0)
        _game._current_npc = entry
        (entry["action"] as Callable).call()
        await _wait(1.2)
        await _shot("2%d_dialogue_%s" % [5 + talked, npc_name])
        await _cleanup()
        talked += 1
        if talked >= 3:
            break


## Bảng ảnh mặt mọi NPC có tên (kiểm tra cắt mặt): mỗi trang 40 ô, chụp lần lượt.
func _faces_sheet() -> void:
    var entries: Array = []
    var seen: Dictionary = {}
    for entry: Dictionary in _game.npcs:
        var npc_name: String = str(entry.get("npc_name", ""))
        if npc_name.is_empty() or seen.has(npc_name) or not is_instance_valid(entry.get("node")):
            continue
        seen[npc_name] = true
        entries.append(entry)
    print("[ui_shots] faces: %d NPC" % entries.size())
    var page := 0
    while page * 40 < entries.size():
        var layer := CanvasLayer.new()
        layer.layer = 50
        add_child(layer)
        var bg := ColorRect.new()
        bg.color = Color("#3A2A1E")
        bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        layer.add_child(bg)
        var grid := GridContainer.new()
        grid.columns = 10
        grid.position = Vector2(20, 20)
        grid.add_theme_constant_override("h_separation", 12)
        grid.add_theme_constant_override("v_separation", 8)
        layer.add_child(grid)
        for i: int in range(page * 40, mini(entries.size(), page * 40 + 40)):
            var entry: Dictionary = entries[i]
            var cell := VBoxContainer.new()
            var ring := Panel.new()
            ring.custom_minimum_size = Vector2(200, 200)
            var style := StyleBoxFlat.new()
            style.bg_color = Color("#F3E5C3")
            style.set_corner_radius_all(100)
            ring.add_theme_stylebox_override("panel", style)
            var rect := TextureRect.new()
            rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
            rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            var mask := ShaderMaterial.new()
            mask.shader = preload("res://ui/components/circle_mask.gdshader")
            rect.material = mask
            ring.add_child(rect)
            cell.add_child(ring)
            var label := Label.new()
            label.text = str(entry["npc_name"])
            label.custom_minimum_size = Vector2(200, 0)
            label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            label.clip_text = true
            label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
            cell.add_child(label)
            grid.add_child(cell)
            NpcFace.apply(rect, str(entry["npc_name"]), entry["node"])
        await _wait(4.0)
        await _shot("30_faces_%d" % page)
        layer.queue_free()
        page += 1
