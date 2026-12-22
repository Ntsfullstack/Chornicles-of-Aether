extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const Layout = preload("res://prototype/world/regions/r7_layout.gd")
const Temple = preload("res://prototype/world/regions/r6_layout.gd")

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-highland-region-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    _check_terrain(game.world_data)
    _expect(game.r7_root.get_node("highland_smith").model != null, "Durgan có model Barbarian_Large")
    _expect(game.r7_root.get_node("highland_keeper").model != null, "Brann có model Barbarian")
    _expect(ResourceLoader.exists("res://assets/kaykit/adventurers_extra/barbarian_texture_alt_A.png")
        and ResourceLoader.exists("res://assets/kaykit/adventurers_extra/barbarian_texture_alt_B.png"), "Texture của hai NPC tải được")
    _expect(ResourceLoader.exists("res://assets/ui/map/r7_highland_map_base.png"), "Có bản đồ nền R7")
    await _check_gate(game)
    _check_runes(game)
    await _check_save(game)
    print("[highland_region] %s · địa hình, cổng, rune, lưu và tải" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)


func _check_terrain(world: WorldData) -> void:
    for poi: Dictionary in world.region_pois(Layout.ID):
        if poi.type == "spawn_zone":
            continue
        var at: Vector3 = world.poi_position(poi.id)
        var xz: Vector2 = Vector2(at.x, at.z)
        _expect(Layout.walkable(xz) and absf(at.y - Layout.height(xz)) <= 0.6, "Địa hình tại " + poi.id)
    var route: Array[Vector2] = [Layout.GATE, Layout.CAMP, Layout.BONES, Vector2(540, -266), Layout.CALDERA]
    for index: int in range(1, route.size()):
        var start: Vector2 = route[index - 1]
        var steps: int = ceili(start.distance_to(route[index]) / 2.0)
        for step: int in range(steps + 1):
            var at: Vector2 = start.lerp(route[index], float(step) / steps)
            _expect(Layout.walkable(at), "Đường mòn đi được tại %s" % at)
    _expect(Layout.walkable(Layout.CALDERA), "Lòng chảo đi được")
    for dir: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
        var rim: Vector2 = Layout.CALDERA + dir * Layout.CALDERA_RIM
        _expect(Layout.height(rim) >= Layout.height(Layout.CALDERA) + 5.0, "Vành chảo cao ít nhất 5 m ở hướng %s" % dir)


func _check_gate(game: Main) -> void:
    _expect(not game._highland_unlocked() and not game.r6_root._dawn_gate_veil.visible
        and not game.r6_root._dawn_gate_light.visible, "Cổng Bình Minh ban đầu tắt")
    game.quest_manager.states["ch6_epilogue"] = QuestManager.ACTIVE
    game._sync_star_gate()
    _expect(game._highland_unlocked() and game.r6_root._dawn_gate_veil.visible
        and game.r6_root._dawn_gate_light.visible, "Cổng sáng khi phần kết chương 6 bắt đầu")
    game._take_star_gate("to_highland")
    await create_timer(1.55).timeout
    var at: Vector3 = game.player.global_position
    _expect(game._current_map_area() == game.r7_map and Layout.walkable(Vector2(at.x, at.z))
        and absf(at.y - Layout.height(Vector2(at.x, at.z))) < 1.0, "Cổng đưa người chơi tới nền R7")
    game._take_star_gate("highland_to_temple")
    await create_timer(1.55).timeout
    at = game.player.global_position
    _expect(game._current_map_area() == game.r6_map and Temple.walkable(Vector2(at.x, at.z))
        and absf(at.y - Temple.height(Vector2(at.x, at.z))) < 1.0, "Cổng về đưa người chơi tới nền R6")


func _check_runes(game: Main) -> void:
    var quest: QuestManager = game.quest_manager
    var id: String = "test_highland_runes"
    quest.definitions[id] = {"id": id, "objectives": [{"type": "solve", "target": "highland_runes", "count": 1}]}
    quest.states[id] = QuestManager.ACTIVE
    quest.progress[id] = []
    var center: Vector3 = Vector3(Layout.CALDERA.x, Layout.height(Layout.CALDERA), Layout.CALDERA.y)
    _expect(game.r7_root.seal_exit_for(center).is_finite(), "Phong ấn còn đóng")
    game._touch_highland_rune("stone")
    game._touch_highland_rune("fire")
    _expect(game.r7_root.lit_rune_count() == 0 and quest.objective_progress(id, 0) == 0, "Sai thứ tự dập rune đã bật")
    for rune: String in ["stone", "wind", "fire"]:
        game._touch_highland_rune(rune)
    _expect(game.r7_root.all_runes_lit() and game.r7_root.seal_exit_for(center) == Vector3.INF
        and quest.objective_progress(id, 0) == 1, "Đá → Gió → Lửa ghi solve và mở phong ấn")


func _check_save(game: Main) -> void:
    var chest_id: String = "highland_chest_01"
    var position: Vector3 = game.r7_root.chests[chest_id].global_position + Vector3.RIGHT
    game.player.global_position = position
    game.char_stats.add_item(ItemDB.get_item("key_basic"))
    game._claim_highland_chest(chest_id)
    _expect(game.r7_root.chests[chest_id].opened, "Mở rương bằng chìa")
    var saved_at: Vector3 = game.world_data.poi_position("highland_dock") + Vector3.UP * 0.45
    game.player.global_position = saved_at
    SaveSystem.enabled = true
    game._save_game()
    game.queue_free()
    await process_frame
    var loaded: Main = GameScene.instantiate()
    root.add_child(loaded)
    _expect(loaded.r7_root.all_runes_lit() and loaded.r7_root.chests[chest_id].opened, "Lưu rune và rương qua đĩa")
    _expect(loaded.r6_root._dawn_gate_veil.visible and loaded._current_map_area() == loaded.r7_map
        and loaded._horizontal_distance(saved_at, loaded.player.global_position) < 2.0, "Khôi phục vị trí R7 và trạng thái cổng")
    SaveSystem.wipe()
    SaveSystem.enabled = false


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        print("[highland_region] FAIL · " + label)
