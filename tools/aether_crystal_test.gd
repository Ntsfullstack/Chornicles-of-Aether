extends SceneTree

const GAME: PackedScene = preload("res://prototype/prototype_main.tscn")

var _failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    root.get_node("Router")._busy = true
    SaveSystem.path = OS.get_environment("TMPDIR").path_join("aether_crystals_%d.json" % OS.get_process_id())
    SaveSystem.enabled = false
    var game: Node3D = GAME.instantiate()
    root.add_child(game)
    await process_frame
    var crystals: AetherCrystals = game.aether_crystals
    _expect(crystals.nodes.size() == AetherCrystals.REGIONS.size() * 15, "15 crystals per region loaded into the world")
    for prefix: String in ["r1_", "r2_", "r3_", "r4_", "r5_", "r6_", "r7_", "r8_", "r9_", "r10_", "r11_"]:
        var count: int = 0
        for id: String in crystals.nodes:
            count += int(id.begins_with(prefix))
        _expect(count == 15, "%s region count" % prefix)
    var ids: Array = crystals.nodes.keys()
    for i: int in ids.size():
        var a: Vector3 = crystals.nodes[ids[i]].position
        for j: int in range(i + 1, ids.size()):
            var b: Vector3 = crystals.nodes[ids[j]].position
            # Quần đảo R5 nhiều đảo nhỏ nên cho phép 20 m; các vùng khác 25 m.
            var islands: bool = str(ids[i]).begins_with("r5_") and str(ids[j]).begins_with("r5_")
            _expect(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) >= (20.0 if islands else 25.0), "crystals too close")

    var id: String = "r1_01"
    var crystal: Node3D = crystals.nodes[id]
    game._collect_aether_crystal(id)
    _expect(game.char_stats.star_points == 0 and crystal.visible, "out-of-range pickup")
    game.player.global_position = crystal.global_position + Vector3.UP
    game._update_npcs(0.0)
    _expect(game._current_npc.get("prompt") == "Nhặt Tinh Thể Aether", "interaction prompt")
    SaveSystem.enabled = true
    game._interact()
    _expect(game.char_stats.star_points == 1 and not crystal.visible, "pickup hides crystal and gives one point")
    _expect(game.r1_map.crystal_progress == "Tinh Thể 1/15" and game.r2_map.crystal_progress == "Tinh Thể 0/15", "regional map progress")
    var saved: Dictionary = SaveSystem.load_data()
    _expect(saved.get("crystals_found", []) == [id], "saved crystal ID")
    _expect(int(saved.get("stats", {}).get("star_points", -1)) == 1, "saved point")
    game.free()

    var restored: Node3D = GAME.instantiate()
    root.add_child(restored)
    var loaded: AetherCrystals = restored.aether_crystals
    _expect(restored.char_stats.star_points == 1 and loaded.crystals_found == [id], "game loaded crystal and point")
    _expect(restored.r1_map.crystal_progress == "Tinh Thể 1/15", "loaded map progress")
    loaded.refresh()
    _expect(not loaded.nodes[id].visible, "collected crystal reappeared on refresh")
    game = restored
    game.player.global_position = loaded.nodes[id].global_position + Vector3.UP
    game._collect_aether_crystal(id)
    _expect(game.char_stats.star_points == 1, "duplicate pickup")
    game.free()
    SaveSystem.wipe()
    if not _failed:
        print("[aether_crystal_test] PASS · 45 tinh thể, tương tác, bản đồ, lưu/tải, không mọc lại")
    quit(int(_failed))


func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[aether_crystal_test] FAIL " + message)
