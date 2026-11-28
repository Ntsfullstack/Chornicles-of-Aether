extends SceneTree

const MainScene := preload("res://prototype/prototype_main.tscn")
const FOREST := "r1_forest"
const MAX_GAP := 40.0

var _errors: Array[String] = []

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var data := WorldData.new()
    var ids := {}
    var checked := 0
    var largest_gap := 0.0
    for id in data.region_ids():
        var game: Node3D = MainScene.instantiate()
        game.set_meta("capture_region", id)
        root.add_child(game)
        await physics_frame
        await physics_frame
        for poi in data.region_pois(id):
            var poi_id := str(poi.get("id", ""))
            var at := data.poi_position(poi_id)
            if poi_id.is_empty() or ids.has(poi_id):
                _errors.append("Missing or duplicate POI ID in %s: %s" % [id, poi_id])
            ids[poi_id] = true
            var bounds := data.region_bounds(id)
            if not at.is_finite() or not bounds.has_point(Vector2(at.x, at.z)):
                _errors.append("POI outside bounds: %s" % poi_id)
                continue
            var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.1, at - Vector3.UP * 1.2)
            var hit := game.get_world_3d().direct_space_state.intersect_ray(ray)
            if hit.is_empty() or float(hit.normal.y) < 0.72:
                _errors.append("POI has no walkable floor: %s at %s" % [poi_id, at])
            checked += 1
        if id == FOREST:
            largest_gap = _check_trail(data)
        game.queue_free()
        await process_frame
    var quests := QuestManager.new(data)
    var targets := 0
    for id in quests.definitions:
        for objective: Dictionary in quests.get_quest(str(id)).get("objectives", []):
            if objective.has("target"):
                targets += 1
                if not ids.has(str(objective.target)):
                    _errors.append("Missing target in %s: %s" % [id, objective.target])
    if checked == 0 or targets == 0:
        _errors.append("Region or quest data did not load")
    print("[region_report] regions=%d POIs=%d quest_targets=%d largest_trail_gap=%.2fm" % [
        data.region_ids().size(), checked, targets, largest_gap])
    for error in _errors:
        push_error(error)
    quit(0 if _errors.is_empty() else 1)

func _check_trail(data: WorldData) -> float:
    var trail := data.trail(FOREST)
    var previous := Vector3.INF
    var previous_id := ""
    var gap := 0.0
    for id in trail:
        var poi := data.poi(id)
        if poi.get("region", "") != FOREST:
            _errors.append("Missing R1 trail point: " + id)
            continue
        if poi.type == "route_point":
            continue
        var at := data.poi_position(id)
        if previous.is_finite():
            var distance := Vector2(at.x - previous.x, at.z - previous.z).length()
            gap = maxf(gap, distance)
            if distance > MAX_GAP:
                _errors.append("Trail gap over 40 m: %s to %s" % [previous_id, id])
        previous = at
        previous_id = id
    for poi in data.map_markers(FOREST):
        if not trail.any(func(id: String): return data.poi_position(id) == poi.position):
            _errors.append("Forest POI missing from the trail: " + str(poi.label))
    return gap
