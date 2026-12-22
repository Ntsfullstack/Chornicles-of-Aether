extends SceneTree

const Game := preload("res://prototype/prototype_main.tscn")
const Template := preload("res://world/rooms/room_library.gd")
const Route := preload("res://tools/dungeon_test_route.gd")

var _game: Node
var _player: PrototypePlayer

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    _game = Game.instantiate()
    root.add_child(_game)
    _player = _game.player
    _player.invulnerable_time = 99.0
    _game.quest_manager.from_dict({"rewarded": true})
    _game._enter_dungeon()
    _player.invulnerable_time = 99.0
    var dungeon: Node3D = _game.dungeon_root
    if not _check_layout(dungeon):
        _fail("Expected six rooms with aligned doors, non-overlapping floors and map bounds")
        return
    if not _check_visibility(["combat_small", "corridor"]) or _game.dungeon_puzzle_hint.visible:
        _fail("Dungeon entry should show only the first room and corridor, without the puzzle hint")
        return
    _freeze_guards()
    if not await _verify_blocked("combat_small", 0.0):
        return
    Route.clear_guards(_game)
    await create_timer(0.8).timeout
    if not await _walk_to(Vector3(600, 0.9, 590), 240):
        _fail("Could not walk through the cleared first encounter into the corridor")
        return
    if not _check_visibility(["combat_small", "corridor", "puzzle"]):
        _fail("Visibility did not update when entering the corridor")
        return
    if not await _walk_to(Vector3(600, 0.9, 580), 180):
        _fail("Could not walk from the corridor into the puzzle room")
        return
    if not _check_visibility(["corridor", "puzzle", "combat_large"]) or not _game.dungeon_puzzle_hint.visible:
        _fail("Visibility or HUD hint did not update when entering the puzzle")
        return
    if not await _verify_blocked("puzzle", 0.0):
        return
    if not await _strike(0, "fire") or dungeon.puzzle_progress != 0 or dungeon.gate_open("puzzle"):
        _fail("Wrong element opened or advanced the puzzle")
        return
    if not await _strike(0, "") or dungeon.puzzle_progress != 1 or not dungeon.puzzle_flames[0].visible:
        _fail("The first correct attack did not leave a torch lit")
        return
    if not await _strike(2, "") or dungeon.puzzle_progress != 0 or dungeon.gate_open("puzzle"):
        _fail("Wrong torch order did not reset progress and keep the gate locked")
        return
    for flame: Sprite3D in dungeon.puzzle_flames:
        if flame.visible:
            _fail("Wrong torch order left a torch lit")
            return
    if not _game._dungeon_puzzle_feedback.visible or _game._dungeon_puzzle_feedback.text != "Sai thứ tự":
        _fail("Wrong torch order did not show feedback")
        return
    for i in 3:
        if not await _strike(i, "") or dungeon.puzzle_progress != i + 1:
            _fail("An actual player attack did not light torch %d" % (i + 1))
            return
    if not dungeon.gate_open("puzzle") or _game.dungeon_puzzle_hint.visible:
        _fail("Finishing the sequence did not open the gate and hide the hint")
        return
    if not await _walk_to(Vector3(600, 0.9, 577), 230)             or not await _walk_to(Vector3(600, 0.9, 570), 180):
        _fail("Could not walk from the puzzle into the large encounter")
        return
    if _game.enemies.size() != 6 or dungeon.gate_open("puzzle") or dungeon.gate_open("combat_large"):
        _fail("Both large encounter doors must lock while the enemies are alive")
        return
    _freeze_guards()
    Route.clear_guards(_game)
    await create_timer(0.8).timeout
    if not dungeon.gate_open("puzzle") or not dungeon.gate_open("combat_large"):
        _fail("Both large encounter doors must unlock after the enemies are defeated")
        return
    if not await _walk_to(Vector3(600, 0.9, 554), 250)             or not await _walk_to(Vector3(602, 0.9, 553.5), 100):
        _fail("Could not walk into the reward room")
        return
    _game._update_npcs(0.0)
    var previous: int = _game.char_stats.count_of("sword_ancient")
    _game._interact()
    _game._interact()
    if _game.char_stats.count_of("sword_ancient") != previous + 1:
        _fail("Rare chest did not award exactly one item through the interact action")
        return
    if not await _walk_to(Vector3(600, 0.9, 547), 180):
        _fail("Could not walk into the original boss arena")
        return
    if _game.enemies.size() != 1 or _game.enemies[0].rank != "boss" or dungeon.gate_open("reward"):
        _fail("Expected the boss and locked approach after entering the arena")
        return
    if not await _check_save():
        return
    print("[dungeon_rooms] six rooms, adjacent visibility, locked gates, puzzle reset and solve, rare chest and legacy entry passed")
    quit(0)

func _check_layout(dungeon: Node) -> bool:
    if dungeon.rooms.size() != 6 or dungeon.gates.size() != 5:
        return false
    var footprints: Array[Rect2] = []
    for spec: Dictionary in dungeon.room_specs:
        var room: Template = dungeon.rooms[str(spec["id"])]
        var coords := Vector2(room.position.x, room.position.z)
        var floor_area := Rect2(coords - room.size * 0.5, room.size)
        if not _game.dungeon_map.bounds.encloses(floor_area):
            return false
        for other in footprints:
            if floor_area.intersects(other):
                return false
        footprints.append(floor_area)
        for side: String in spec["doors"]:
            var next: Template = dungeon.rooms[str(spec["doors"][side])]
            var opposite: String = Template.OPPOSITE[side]
            if not room.to_global(room.connector(side)).is_equal_approx(next.to_global(next.connector(opposite))):
                return false
    return true

func _freeze_guards() -> void:
    for enemy: PrototypeEnemy in _game.enemies:
        enemy.set_physics_process(false)
        enemy.collision_layer = 0

func _check_visibility(shown: Array[String]) -> bool:
    for id: String in _game.dungeon_root.rooms:
        var room: Node3D = _game.dungeon_root.rooms[id]
        if room.is_visible_in_tree() != (id in shown):
            return false
        for node in room.find_children("*", "OmniLight3D", true, false):
            var lamp := node as OmniLight3D
            if lamp.shadow_enabled or lamp.is_visible_in_tree() != (id in shown):
                return false
    return true

func _verify_blocked(id: String, x: float) -> bool:
    var gate: Dictionary = _game.dungeon_root.gates[id]
    var collision: CollisionShape3D = gate["collision"]
    var z := collision.global_position.z
    if await _walk_to(Vector3(600 + x, 0.9, z - 1.0), 180) or _player.global_position.z < z + 0.45:
        _fail("Player crossed a locked gate: " + id)
        return false
    return true

func _strike(index: int, override: String) -> bool:
    var torch: Node3D = _game.dungeon_root.torches[index]
    var pos := torch.global_position + Vector3(0.0, 0.92, 1.15)
    if not await _walk_to(pos, 240):
        return false
    _player.look_at(_player.global_position + Vector3.FORWARD)
    _game.char_stats.weapon_element = override
    _player.attack_cooldown = 0.0
    _player.attack()
    await create_timer(0.28).timeout
    return true

func _walk_to(at: Vector3, frames: int) -> bool:
    for frame in frames:
        var offset := Vector2(at.x - _player.global_position.x, at.z - _player.global_position.z)
        if offset.length() < 0.28:
            _player.set_move_input(Vector2.ZERO)
            return true
        _player.set_move_input(offset.normalized())
        await physics_frame
    _player.set_move_input(Vector2.ZERO)
    print("[dungeon_rooms] stopped at ", _player.global_position, " toward ", at)
    return false

func _check_save() -> bool:
    var quest: QuestManager = _game.quest_manager
    var current_data := quest.to_dict()
    _game.free()
    SaveSystem.enabled = true
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-dungeon-rooms-%d.json" % OS.get_process_id())
    SaveSystem.save({"stats": {}, "quest_manager": current_data, "dungeon_room": 2,
        "world_position": [597, 1, 597]})
    var resumed: Node = Game.instantiate()
    root.add_child(resumed)
    await process_frame
    if not resumed.in_dungeon or resumed.player.global_position.distance_to(resumed.world_data.poi_position("dungeon_entry")) > 2.0             or resumed.quest_manager.get_status("ch1_room_2") != QuestManager.REWARDED:
        _fail("A legacy dungeon save did not resume at the new entrance with its quest progress")
        return false
    SaveSystem.wipe()
    SaveSystem.enabled = false
    return true

func _fail(message: String) -> void:
    if SaveSystem.enabled:
        SaveSystem.wipe()
        SaveSystem.enabled = false
    push_error(message)
    quit(1)
