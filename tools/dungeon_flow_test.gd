extends SceneTree

func _initialize() -> void:
    SaveSystem.enabled = false
    var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    scene.quest_manager.from_dict({"rewarded": true})
    scene._enter_dungeon()
    await process_frame
    var guards: Array = scene.enemies.filter(func(e): return is_instance_valid(e) and bool(e.get_meta("dungeon_enemy", false)))
    print("[dungeon] in_dungeon=", scene.in_dungeon, " room=", scene.dungeon_room, " guards=", guards.size())
    if not scene.in_dungeon or scene.dungeon_room != 1 or guards.size() != 2:
        push_error("dungeon did not spawn first room")
        quit(1)
        return
    if scene.player.global_position.distance_to(scene.DUNGEON_ORIGIN) > 15.0 or scene.player.open_world:
        push_error("Dungeon did not use the relocated arena and its movement bounds")
        quit(1)
        return
    for guard in guards:
        guard.take_damage(99999.0, scene.player.global_position)
    await create_timer(1.0).timeout
    guards = scene.enemies.filter(func(e): return is_instance_valid(e) and bool(e.get_meta("dungeon_enemy", false)))
    for guard in guards:
        guard.take_damage(99999.0, scene.player.global_position)
    await create_timer(1.0).timeout
    var bosses: Array = scene.enemies.filter(func(e): return is_instance_valid(e) and e.rank == "boss")
    print("[dungeon] room=", scene.dungeon_room, " bosses=", bosses.size())
    if bosses.size() != 1:
        push_error("dungeon did not unlock boss room")
        quit(1)
        return
    bosses[0].take_damage(99999.0, scene.player.global_position)
    await create_timer(0.2).timeout
    print("[dungeon] cleared=", scene.dungeon_cleared)
    if not scene.dungeon_cleared:
        push_error("dungeon did not clear after boss defeat")
        quit(1)
        return
    scene._leave_dungeon()
    await create_timer(0.3).timeout
    var back: bool = scene.player.global_position.distance_to(scene.dungeon_gate_position) < 8.0 and scene.player.open_world
    print("[dungeon] returned_to_forest_gate=", back)
    if not back:
        push_error("player did not return to the forest gate")
        quit(1)
        return
    quit(0)
