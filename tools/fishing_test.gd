extends SceneTree

var _failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var host: Node3D = Node3D.new()
    root.add_child(host)
    var fishing: Fishing = Fishing.new()
    var world: WorldData = WorldData.new()
    fishing.build(host, world.region_bounds("r1_forest").position)
    _check(fishing.interactions.size() == 7, "seven playable fishing points")
    var counts: Dictionary = {}
    for row: Array in Fishing.SPOTS:
        var region: String = row[1]
        counts[region] = int(counts.get(region, 0)) + 1
        var spot: Node3D = fishing.get_node_or_null(NodePath(str(row[0])))
        _check(spot != null and spot.get_child_count() == 1, str(row[0]) + " has a water marker")
        if spot == null:
            continue
        var marker: Node3D = spot.get_child(0)
        var at: Vector3 = marker.global_position
        var bank: Vector3 = spot.global_position
        _check(bank.distance_to(at) < 4.0, str(row[0]) + " within casting range")
        if region == "r1_forest":
            var heights: Image = (load(Fishing.R1.DIR + "heightmap.png") as Texture2D).get_image()
            var origin: Vector2 = world.region_bounds(region).position
            var below: float = Fishing.R1.baked_height(heights, Vector2(at.x, at.z) - origin)
            _check(below < at.y and bank.y > at.y, str(row[0]) + " creek and bank (water ground %.2f, bank %.2f)" % [below, bank.y])
        elif region == "r2_coast":
            _check(Fishing.R2.walkable(Vector2(bank.x, bank.z)) and Fishing.R2.baked_height(Vector2(at.x, at.z)) < at.y, str(row[0]) + " shore and sea")
        else:
            _check(Fishing.R3.water_channel(Vector2(at.x, at.z)) and bank.y > at.y, str(row[0]) + " dry swamp bank")
    _check(counts == {"r1_forest": 2, "r2_coast": 3, "r3_swamp": 2}, "regional spot counts")
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    var tables: Dictionary = FoodTreasure.data()["fishing"]
    for region: String in tables:
        var entries: Array = tables[region]
        var rolls: Dictionary = {}
        rng.seed = 17
        for attempt: int in 100:
            var roll: Array = fishing.roll_fish(region, rng)
            _check(entries.has(roll), "roll belongs to " + region)
            if not roll.is_empty():
                rolls[roll[0]] = true
        _check(rolls.size() == entries.size(), "seed samples every fish in " + region)
    var stats: CharacterStats = CharacterStats.new()
    _check(not Fishing.has_rod(stats), "rod required")
    stats.add_item(ItemDB.get_item(Fishing.ROD))
    _check(Fishing.has_rod(stats), "wooden rod permits fishing")
    var catch_row: Array = fishing.roll_fish("r2_coast", rng)
    var id: String = catch_row[0]
    stats.record_fishing_catch(id)
    _check(stats.count_of(id) == 1 and int(stats.fishing_catches.get(id, 0)) == 1, "catch added to inventory and Sổ Cá")
    var loaded: CharacterStats = CharacterStats.new()
    loaded.from_dict(JSON.parse_string(JSON.stringify(stats.to_dict())))
    _check(loaded.count_of(id) == 1 and int(loaded.fishing_catches.get(id, 0)) == 1, "catch survives save and load")
    host.free()
    if not _failed:
        print("[PASS] fishing")
    quit(1 if _failed else 0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failed = true
        print("[FAIL] " + message)
