extends SceneTree
## Lộ trình theo cấp: lối Rừng ↔ Đầm Lầy / Đỉnh núi đã bịt, đi bộ qua ranh giới vào vùng quá cấp bị đẩy lại,
## đò Bến Hải Phong ↔ Đầm Lầy (khoá theo chương + cấp), mũi tên chỉ đường đi qua đúng các lối nối.

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const R3 = preload("res://prototype/world/regions/r3_layout.gd")

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    for i in 3:
        await process_frame
    var world: WorldData = game.world_data
    _check_seals(game)
    # Cấp tối thiểu = cấp đầu vùng − 2.
    _expect(game._region_min_level(game.r3_map) == 20 and game._region_min_level(game.r8_map) == 30
        and game._region_min_level(game.r4_map) == 40 and game._region_min_level(game.r9_map) == 48
        and game._region_min_level(game.village_map) == 1, "Region minimum levels")
    # Đi bộ từ Đầm Lầy sang Rừng Nấm ở cấp 25 → bị đẩy lại; cấp 31 → qua được.
    game.char_stats.level = 25
    _walk(game, Vector2(-150, -142), Vector2(-150, -147))
    _expect(game._map_area_at(game.player.global_position) == game.r3_map, "Under-level player is pushed back to the swamp")
    game.char_stats.level = 31
    _walk(game, Vector2(-150, -142), Vector2(-150, -147))
    _expect(game._map_area_at(game.player.global_position) == game.r8_map, "Player at level 31 enters Glowcap Woods")
    # Đò Đầm Lầy: khoá trước chương 3, khoá dưới cấp 20.
    var landing: Vector3 = world.poi_position("swamp_landing")
    game.char_stats.level = 25
    game.player.global_position = world.poi_position("coast_swamp_boat") + Vector3.UP
    game._take_ferry("to_swamp")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, landing) > 50.0, "Boat refuses before chapter 3")
    game.quest_manager.from_dict({"states": {"ch2_epilogue": QuestManager.REWARDED}, "tracked_id": "", "current_chapter": 3})
    game.char_stats.level = 12
    game._take_ferry("to_swamp")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, landing) > 50.0, "Boat refuses an under-level player")
    game.char_stats.level = 22
    game._take_ferry("to_swamp")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, landing) < 2.0, "Boat lands at the swamp pier")
    game._take_ferry("swamp_to_coast")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, world.poi_position("coast_swamp_boat")) < 2.0, "Boat returns to the coast")
    # Mũi tên chỉ đường.
    var peak: Vector3 = world.poi_position("peak_observatory")
    var snow: Vector3 = world.poi_position("snow_village")
    var swamp: Vector3 = world.poi_position("swamp_temple")
    _expect(game._overworld_waypoint(game.village_map, peak) == world.poi_position("village_east"), "Village → Peak goes via the coast")
    _expect(game._overworld_waypoint(game.r1_map, snow) == world.poi_position("forest_entrance"), "Forest → Snowfield leaves the forest south")
    _expect(game._overworld_waypoint(game.r2_map, swamp) == world.poi_position("coast_swamp_boat"), "Coast → Swamp points at Pell")
    _expect(game._overworld_waypoint(game.r3_map, peak) == world.poi_position("mushroom_gate"), "Swamp → Peak via Glowcap Woods")
    _expect(game._overworld_waypoint(game.r8_map, snow) == world.poi_position("mushroom_pass"), "Glowcap → Snowfield via west pass")
    _expect(game._overworld_waypoint(game.r4_map, swamp) == world.poi_position("peak_west_gate"), "Peak → Swamp back through the west pass")
    _expect(game._overworld_waypoint(game.r3_map, world.poi_position("coast_lighthouse")) == world.poi_position("swamp_landing"), "Swamp → Coast by boat")
    print("[route] %s · tường bịt, khoá cấp, đò Đầm Lầy, chỉ đường" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)


func _check_seals(game: Main) -> void:
    var seals: Node3D = game.route_seals
    _expect(seals != null, "Route seals built")
    if seals == null:
        return
    for wall_name: String in ["SealForestWest", "SealForestNorth"]:
        _expect(seals.get_node_or_null(wall_name) is StaticBody3D, wall_name + " blocks the old route")
    # Tia ngang từ trong rừng ra tây (cửa Đầm Lầy cũ) và ra bắc (đèo cũ) phải chạm tường.
    var space := game.get_world_3d().direct_space_state
    for ray: Array in [[Vector3(-74, 2, -80), Vector3(-90, 2, -80)], [Vector3(42, 8, -188), Vector3(42, 8, -204)]]:
        var query := PhysicsRayQueryParameters3D.create(ray[0], ray[1])
        var hit: Dictionary = space.intersect_ray(query)
        _expect(not hit.is_empty() and str(hit.collider.name).begins_with("Seal"), "Ray %s hits a seal wall" % [ray[0]])


func _walk(game: Main, from: Vector2, to: Vector2) -> void:
    var a := Vector3(from.x, R3.height(from) + 0.5, from.y)
    game.player.global_position = a
    game._gate_safe_position = a
    game.player.global_position = Vector3(to.x, a.y, to.y)
    game._update_region_gate(0.1)


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[route] FAIL · " + message)
