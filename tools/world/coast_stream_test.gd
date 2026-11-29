extends SceneTree

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const Layout: GDScript = preload("res://prototype/world/regions/r2_layout.gd")

var _game: Node
var _player: PrototypePlayer
var _old_save: String

func _initialize() -> void:
    _old_save = SaveSystem.path
    SaveSystem.enabled = false
    SaveSystem.path = "/tmp/fantasty-coast-%d.json" % OS.get_process_id()
    _run.call_deferred()

func _run() -> void:
    _game = MainScene.instantiate()
    root.add_child(_game)
    _player = _game.player
    var world: WorldData = _game.world_data
    var quest: QuestManager = _game.quest_manager
    _place(Vector3(30, 1, Layout.GATE_Z))
    await _push(Vector2.RIGHT, 100)
    if _player.global_position.x > 34.4 or _game.combat_label == null:
        _finish("Cổng Đông không chặn trước boss")
        return
    _game._update_npcs(0.0)
    if _game._current_npc.get("prompt") != "Kiểm tra Cổng Đông":
        _finish("Thiếu gợi ý ở Cổng Đông")
        return
    quest.states["ch1_boss"] = QuestManager.COMPLETED
    quest.reward("ch1_boss")
    quest.states["ch1_after_boss"] = QuestManager.COMPLETED
    quest.reward("ch1_after_boss")
    var route: Array[String] = world.trail(Layout.ID)
    for id: String in route:
        var at: Vector3 = world.poi_position(id)
        if not await _walk_to(Vector2(at.x, at.z)):
            _finish("Kẹt trên đường tới %s tại %s" % [id, _player.global_position])
            return
    if _game.minimap._area != _game.r2_map or not _game.r2_map.explored(_player.global_position):
        _finish("Minimap hoặc sương không theo người chơi vào R2")
        return
    _game._record_quest_location()
    _game._talk_to_quest_npc("Người gác Hải Đăng")
    if _game.dialogue_overlay == null:
        _finish("Thiếu đối thoại Hải Đăng")
        return
    _game.dialogue_overlay._accept()
    if quest.get_status("ch2_opening") != QuestManager.REWARDED or not _game.r2_root.beacon.visible:
        _finish("Nói chuyện với người gác chưa hoàn thành chương mở đầu")
        return
    for z: float in [-22.0, 0.0, 24.0, 48.0, 68.0, 83.0]:
        var edge: float = Layout.safe_edge(z)
        var start: Vector2 = Vector2(edge - 4.5, z)
        _place(Vector3(start.x, Layout.baked_height(start) + 1.0, start.y))
        _game._load_forest_floor()
        await _push(Vector2.RIGHT, 92)
        if _player.global_position.x > Layout.safe_edge(_player.global_position.z) + 0.3 \
                or not _player.is_on_floor() or _player._feet_at(_player.global_position).y < -0.6:
            _finish("Nhân vật vượt qua bờ tại %s" % _player.global_position)
            return
    var shore: Vector3 = world.poi_position("coast_shrine_harbor")
    var chest: String = "coast_chest_06"
    _place(shore + Vector3.UP)
    _game._load_forest_floor()
    _game.r2_map.reveal(shore)
    _game._use_coast_shrine("coast_shrine_harbor")
    var gold: int = _game.char_stats.gold
    _game._claim_coast_poi(chest)
    _game._claim_coast_poi(chest)
    if _game.char_stats.gold != gold + int(world.poi(chest).gold):
        _finish("Rương cần trả thưởng đúng một lần")
        return
    SaveSystem.enabled = true
    _game._save_game()
    _game.free()
    await process_frame
    _game = MainScene.instantiate()
    root.add_child(_game)
    _player = _game.player
    if _player.global_position.distance_to(shore) > 2.0 or not _game.r2_map.explored(shore) \
            or not _game._coast_claims.has(chest) or not _game.r2_root._claim_nodes[chest].get_meta("claimed") \
            or _player.respawn_point.distance_to(shore) > 3.0 or not _game.r2_root.beacon.visible:
        _finish("Save chưa khôi phục đủ vị trí, sương, rương, đền và đèn")
        return
    print("[coast_stream] Cổng Đông, đi bộ tới Hải Đăng, nhiệm vụ, bờ biển và save R2 đạt")
    _finish("")

func _walk_to(goal: Vector2) -> bool:
    for _frame: int in 600:
        var at: Vector3 = _player.global_position
        var offset: Vector2 = goal - Vector2(at.x, at.z)
        if offset.length() < 0.35:
            _player.set_move_input(Vector2.ZERO)
            return true
        _player.set_move_input(offset.normalized())
        await physics_frame
        if _player.global_position.y < -2.0 or _game.enemies.size() > PrototypeEnemy.MAX_ACTIVE:
            return false
    return false

func _place(at: Vector3) -> void:
    _player.set_move_input(Vector2.ZERO)
    _player.global_position = at
    _player.velocity = Vector3.ZERO
    _player.invulnerable_time = 90.0

func _push(input: Vector2, frames: int) -> void:
    _player.set_move_input(input)
    for _frame: int in frames:
        await physics_frame
    _player.set_move_input(Vector2.ZERO)

func _finish(error: String) -> void:
    SaveSystem.wipe()
    SaveSystem.enabled = false
    SaveSystem.path = _old_save
    _game.queue_free()
    if not error.is_empty():
        push_error(error)
    quit(0 if error.is_empty() else 1)
