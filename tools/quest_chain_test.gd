extends SceneTree

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = "/tmp/fantasty-quest-%d.json" % OS.get_process_id()
    var scene: Node = _new_scene()
    scene._open_dialogue()
    scene.dialogue_overlay._accept()
    var quest: QuestManager = scene.quest_manager
    if quest.tracked_id != "ch1_graveyard":
        _fail("Eira did not assign the graveyard quest")
        return
    scene.player.global_position = scene.world_data.poi_position("graveyard") + Vector3.UP
    scene._record_quest_location()
    scene.enemies[0].take_damage(99999, scene.player.global_position)
    SaveSystem.enabled = true
    scene._save_game()
    var snapshot := SaveSystem.load_data()
    scene.queue_free()
    await process_frame

    scene = _new_scene()
    SaveSystem.enabled = false
    SaveSystem.wipe()
    quest = scene.quest_manager
    if snapshot.is_empty() or quest.tracked_id != "ch1_graveyard" or quest.objective_progress("ch1_graveyard", 0) != 1 or quest.objective_progress("ch1_graveyard", 1) != 1:
        _fail("Save did not restore the tracked quest and both objectives")
        return
    for i in 2:
        scene.enemies[0].take_damage(99999, scene.player.global_position)
    if not is_instance_valid(scene.graveyard_trace):
        _fail("Graveyard clue did not drop")
        return
    scene.player.global_position = scene.graveyard_trace.global_position
    scene._update_loot_pickup()
    if quest.get_status("ch1_graveyard") != QuestManager.COMPLETED:
        _fail("Collecting the clue did not complete the graveyard quest")
        return
    scene._open_dialogue()
    scene.dialogue_overlay._accept()
    scene._open_dialogue()
    scene.dialogue_overlay._accept()
    if quest.tracked_id != "ch1_gate" or scene.char_stats.count_of("sword_mistblue") != 1:
        _fail("Eira did not reward the player and open the gate")
        return
    var gate: Vector3 = scene.quest_manager.objective_position(quest.get_quest("ch1_gate")["objectives"][0])
    if gate != scene.dungeon_gate_position or not scene.r1_map.bounds.has_point(Vector2(gate.x, gate.z)):
        _fail("Chapter 1 gate objective does not resolve to the forest")
        return
    scene.player.global_position = gate + Vector3.UP
    scene._load_forest_floor()
    scene._update_npcs(0.0)
    if scene._current_npc.get("prompt", "") != "Vào Hầm Hải Đăng":
        _fail("The relocated gate cannot be interacted with")
        return
    scene._enter_dungeon()
    for room in 2:
        for enemy in scene.enemies.duplicate():
            if enemy.has_meta("dungeon_enemy"):
                enemy.take_damage(99999, scene.player.global_position)
        await create_timer(0.9).timeout
    var bosses: Array = scene.enemies.filter(func(enemy: PrototypeEnemy): return enemy.rank == "boss")
    if bosses.size() != 1:
        _fail("Dungeon did not spawn the boss after both rooms")
        return
    var chapters: Array[int] = []
    quest.chapter_started.connect(func(chapter: int): chapters.append(chapter))
    bosses[0].take_damage(99999, scene.player.global_position)
    scene._leave_dungeon()
    if quest.tracked_id != "ch1_after_boss" or not chapters.is_empty():
        _fail("Chapter 2 started before the closing dialogue")
        return
    scene._open_dialogue()
    scene.dialogue_overlay._accept()
    if chapters != [2] or quest.get_status("ch2_opening") != QuestManager.ACTIVE:
        _fail("Closing dialogue did not emit chapter_started(2) and assign the next quest")
        return
    print("[quest_chain] gameplay through chapter_started(2), save/load, rewards=ok")
    quit(0)

func _new_scene() -> Node:
    var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(scene)
    return scene

func _fail(message: String) -> void:
    SaveSystem.enabled = false
    SaveSystem.wipe()
    push_error(message)
    quit(1)
