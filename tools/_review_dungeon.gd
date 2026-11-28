extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_dungeon.gd -- <output_dir>

const Game := preload("res://prototype/prototype_main.tscn")
const Route := preload("res://tools/dungeon_test_route.gd")
var _out: String
var _game: Node
var _camera: Camera3D
var _failed := false

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    _out = args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://" + args[0])
    if DirAccess.make_dir_recursive_absolute(_out) != OK:
        push_error("Không tạo được thư mục ảnh: " + _out)
        quit(1)
        return
    _game = Game.instantiate()
    root.add_child(_game)
    _game.quest_manager.from_dict({"rewarded": true})
    _game._enter_dungeon()
    _game.set_process(false)
    _game._set_hud_visible(false)
    var hud: Control = _game.hud_root
    for child in hud.get_children():
        var control := child as Control
        if control != null:
            control.hide()
    hud.show()
    _game.player.set_physics_process(false)
    _camera = _game.camera_rig
    _freeze_enemies()
    await _shot("01_combat_small", "combat_small")
    await _shot("01a_gate_closed", "combat_small", Vector3(0, 0, -5.6))
    Route.clear_guards(_game)
    await _shot("01b_gate_open", "combat_small", Vector3(0, 0, -5.6))
    await _shot("02_corridor", "corridor")
    await _shot("03_puzzle_before", "puzzle")
    Route.enter_large_room(_game)
    _freeze_enemies()
    await _shot("04_combat_large", "combat_large")
    Route.clear_guards(_game)
    await _shot("03b_puzzle_after", "puzzle")
    await _shot("05_reward", "reward")
    Route.enter_boss_room(_game)
    _freeze_enemies()
    if is_instance_valid(_game.boss_frame):
        _game.boss_frame.hide()
    await _shot("06_boss", "boss")
    quit(1 if _failed else 0)

func _freeze_enemies() -> void:
    for enemy: PrototypeEnemy in _game.enemies:
        enemy.set_physics_process(false)

func _shot(filename: String, room_id: String, focal_offset := Vector3.ZERO) -> void:
    var room: Node3D = _game.dungeon_root.rooms[room_id]
    var at := room.global_position + focal_offset
    _game.dungeon_root.set_room_visibility(room_id)
    if is_instance_valid(_game.dungeon_puzzle_hint):
        _game.dungeon_puzzle_hint.visible = room_id == "puzzle" and not _game.dungeon_puzzle_solved
    if room_id != "boss":
        _game.player.global_position = at + Vector3.UP * 0.9
    RenderingServer.global_shader_parameter_set(&"occlusion_target", _game.player.global_position + Vector3.UP)
    _camera.global_position = at + Vector3(3.0, 12.0, 9.0)
    _camera.look_at(at + Vector3.UP * 0.6)
    await create_timer(0.7).timeout
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.save_png(_out.path_join(filename + ".png")) != OK:
        push_error("Không ghi được ảnh " + filename)
        _failed = true
    print("[review_dungeon] %s fps=%.0f calls=%.0f primitives=%.0f objects=%.0f video_mb=%.1f" % [
        filename, Performance.get_monitor(Performance.TIME_FPS),
        Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
