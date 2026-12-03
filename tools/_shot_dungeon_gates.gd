extends SceneTree
## Chụp 6 cổng hầm vùng + phòng đầu + phòng boss của từng hầm (cần cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_shot_dungeon_gates.gd -- <thư_mục>


func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://dungeon_shots"
    DirAccess.make_dir_recursive_absolute(out)
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var dungeon: InstanceDungeon = game.instance_dungeon
    var player: PrototypePlayer = game.player
    for key: String in dungeon.defs:
        var data: Dictionary = dungeon.defs[key]
        game.char_stats.level = int(data["level"])
        var gate_at: Array = data["gate"]
        player.global_position = Vector3(float(gate_at[0]), 80.0, float(gate_at[1]) + 7.0)
        game._load_forest_floor()
        for frame: int in 60:
            await physics_frame
            dungeon.update_gates(1.0)
        var gate: Vector3 = dungeon.gate_position(key)
        player.global_position = gate + Vector3(0, 0.6, 6.0)
        player.velocity = Vector3.ZERO
        for frame: int in 50:
            await process_frame
        await _shot(out + "/%s_gate.png" % key)
        dungeon.enter(key)
        for frame: int in 30:
            await process_frame
        await _shot(out + "/%s_room.png" % key)
        for enemy: PrototypeEnemy in game.enemies.duplicate():
            if enemy.has_meta("instance_enemy"):
                game._remove_enemy(enemy)
        dungeon._encounter = ""
        player.global_position = dungeon.builder.rooms["boss"].global_position + Vector3(0, 1, 7.0)
        dungeon.update(0.1)
        for frame: int in 40:
            await process_frame
        await _shot(out + "/%s_boss.png" % key)
        dungeon.leave()
        for frame: int in 5:
            await process_frame
    quit(0)


func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(path)
    print("[shot] " + path)
