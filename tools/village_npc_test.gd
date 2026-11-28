extends SceneTree

const Game := preload("res://prototype/prototype_main.tscn")
const Resident := preload("res://prototype/world/village_resident.gd")
var _failed := false

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[village_npc] " + message)

func _run() -> void:
    var game := Game.instantiate()
    game.start_fresh = true
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    await physics_frame
    await physics_frame
    var village = game.village_root
    var residents: Array[Resident] = village.residents
    _expect(residents.size() >= 12 and residents.size() <= 15, "expected 12–15 residents")
    for npc: Resident in residents:
        var route: Array = npc.waypoints if not npc.waypoints.is_empty() else [npc.position]
        _expect(npc.before_boss.size() >= 2 and npc.after_boss.size() >= 2, String(npc.name) + " lacks dialogue")
        _expect(npc.animation_player.is_playing(), String(npc.name) + " lacks its activity clip")
        _expect(npc.find_children("*", "CollisionObject3D", true, false).is_empty(),
            String(npc.name) + " has player-blocking collision")
        for at: Vector3 in route:
            _expect(absf(at.x) >= village.VILLAGE_ROAD_HALF + 0.55,
                String(npc.name) + " enters the main road")
            var ground_query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.65, at - Vector3.UP * 0.2)
            ground_query.exclude = [game.player.get_rid()]
            var hit: Dictionary = village.get_world_3d().direct_space_state.intersect_ray(ground_query)
            _expect(not hit.is_empty() and absf((hit.get("position", Vector3.INF) as Vector3).y) < 0.1,
                "%s has an obstructed or unsupported waypoint at %s" % [npc.name, at])
    var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 0.8, 31), Vector3(0, 0.8, -36))
    ray.exclude = [game.player.get_rid()]
    _expect(village.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "main road is obstructed")
    if residents.is_empty():
        quit(1)
        return
    var first := residents[0]
    game.player.global_position = first.global_position + Vector3.RIGHT * 4.1
    game._update_npcs(0.0)
    _expect(not first.speech.visible, "speech appears outside 4 m")
    game.player.global_position = first.global_position + Vector3.RIGHT * 3.9
    game._update_npcs(0.0)
    _expect(first.speech.visible and first.speech.text == first.before_boss[0], "missing nearby speech")
    game._update_npcs(Resident.LINE_SECONDS + 0.1)
    _expect(first.speech.text == first.before_boss[1], "speech did not rotate")
    game.quest_manager.states["ch1_boss"] = QuestManager.COMPLETED
    game._update_npcs(0.0)
    _expect(first.speech.visible and first.speech.text == first.after_boss[0], "missing post-boss speech")
    game.player.global_position = first.global_position + Vector3.RIGHT * 25.2
    game._update_npcs(0.1)
    _expect(not first.speech.visible and not first.animation_player.is_playing(), "distant resident did not pause")
    game.player.global_position = first.global_position + Vector3.RIGHT * 24.8
    game._update_npcs(0.1)
    _expect(first.animation_player.is_playing(), "resident did not resume inside 25 m")
    var child := village.get_node("Toma") as Resident
    game.player.global_position = child.global_position
    var old_position := child.position
    game._update_npcs(0.25)
    _expect(child.position.distance_to(old_position) > 0.4 and child.current_animation == "Running_A",
        "child did not run around the well")
    game.player.global_position = village.shrine_respawn_point()
    game.player.health = 7.0
    game._update_npcs(0.0)
    game._interact()
    _expect(is_equal_approx(game.player.health, game.player.max_health)
        and game.player.respawn_point.is_equal_approx(village.shrine_respawn_point()), "shrine did not heal and set checkpoint")
    for id: String in ["shrine", "stables", "tavern", "townhall", "well"]:
        var at: Vector3 = game.world_data.poi_position(id)
        _expect(game.village_map.landmarks.any(func(marker: Dictionary) -> bool: return marker.position == at),
            "map is missing " + id)
    print("[village_npc] residents=", residents.size(), " routes, dialogue, distance pause, shrine and map checked")
    game.free()
    quit(1 if _failed else 0)
