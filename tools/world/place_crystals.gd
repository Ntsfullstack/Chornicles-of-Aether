extends SceneTree
## godot --headless --path . --script res://tools/world/place_crystals.gd

const GAME: PackedScene = preload("res://prototype/prototype_main.tscn")
const R1: GDScript = preload("res://prototype/world/regions/r1_layout.gd")
const R2: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const R3: GDScript = preload("res://prototype/world/regions/r3_layout.gd")
const ENTRANCES: Dictionary = {"r1_forest": "forest_entrance", "r2_coast": "coast_entrance", "r3_swamp": "swamp_road"}
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STEP: float = 2.0
const SPACING: float = 25.0
const COUNT: int = 15
const HIDDEN_COUNT: int = 3

var _space: PhysicsDirectSpaceState3D
var _bounds: Rect2
var _region: String
var _forest_height: Image
var _paths: Array[PackedVector2Array] = []
var _pois: PackedVector2Array = []
var _selected: Array[Vector2] = []


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    root.get_node("Router")._busy = true
    var heightmap: Texture2D = load(R1.DIR + "heightmap.png")
    _forest_height = heightmap.get_image()
    var game: Node3D = GAME.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.set_physics_process(false)
    game.player.set_physics_process(false)
    game.apply_graphics("high")
    game.r1_root.streamer.load_all()
    game.r2_root.streamer.load_all()
    game.r3_root.streamer.load_all()
    await physics_frame
    await physics_frame
    _space = game.get_world_3d().direct_space_state
    var output: Dictionary = {}
    for region: String in AetherCrystals.REGIONS:
        _region = region
        _bounds = game.world_data.region_bounds(region)
        _set_landmarks(game.world_data)
        var entrance: Vector3 = game.world_data.poi_position(ENTRANCES[region])
        var sites: Dictionary[Vector2i, Vector3] = _reachable_sites(Vector2(entrance.x, entrance.z))
        var positions: Array = _place(sites)
        output[region] = positions
        if positions.size() != COUNT:
            push_error("[place_crystals] %s FAIL: %d/%d placements" % [region, positions.size(), COUNT])
            quit(1)
            return
    var file: FileAccess = FileAccess.open(AetherCrystals.DATA_PATH, FileAccess.WRITE)
    if file == null:
        push_error("[place_crystals] FAIL opening output")
        quit(1)
        return
    file.store_line(JSON.stringify(output))
    file.close()
    quit()


func _set_landmarks(data: WorldData) -> void:
    _pois.clear()
    _paths.clear()
    for poi: Dictionary in data.region_pois(_region):
        _pois.append(Vector2(float(poi.pos[0]), float(poi.pos[2])))
    for route: Variant in data.routes(_region):
        var path: PackedVector2Array = []
        for id: String in route:
            var at: Vector3 = data.poi_position(id)
            path.append(Vector2(at.x, at.z))
        _paths.append(path)
    if _region == "r3_swamp":
        _paths.append(PackedVector2Array(R3.PATHS))


func _reachable_sites(entrance: Vector2) -> Dictionary[Vector2i, Vector3]:
    var grid: Dictionary[Vector2i, Vector3] = {}
    var first: Vector2i
    var nearest: float = INF
    var dimensions: Vector2i = Vector2i((_bounds.size / STEP).ceil())
    var clearance: CapsuleShape3D = CapsuleShape3D.new()
    clearance.radius = 0.5
    clearance.height = 1.6
    var shape: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    shape.shape = clearance
    shape.collision_mask = 1
    for y: int in dimensions.y:
        for x: int in dimensions.x:
            var cell: Vector2i = Vector2i(x, y)
            var at: Vector2 = _bounds.position + (Vector2(cell) + Vector2(0.5, 0.5)) * STEP
            var point: Vector3 = _ground(at)
            if not point.is_finite():
                continue
            shape.transform.origin = point + Vector3.UP * 1.02
            if not _space.intersect_shape(shape, 1).is_empty():
                continue
            grid[cell] = point
            var distance: float = at.distance_squared_to(entrance)
            if distance < nearest:
                first = cell
                nearest = distance
    var reachable: Dictionary[Vector2i, Vector3] = {}
    if grid.is_empty() or nearest > 100.0:
        return reachable
    var queue: Array[Vector2i] = [first]
    reachable[first] = grid[first]
    var cursor: int = 0
    while cursor < queue.size():
        var cell: Vector2i = queue[cursor]
        cursor += 1
        var start: Vector3 = grid[cell]
        for step: Vector2i in STEPS:
            var next: Vector2i = cell + step
            if reachable.has(next) or not grid.has(next):
                continue
            var finish: Vector3 = grid[next]
            if absf(finish.y - start.y) > STEP * 0.8:
                continue
            var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start + Vector3.UP * 0.6, finish + Vector3.UP * 0.6, 1)
            if not _space.intersect_ray(ray).is_empty():
                continue
            reachable[next] = finish
            queue.append(next)
    return reachable


func _ground(at: Vector2) -> Vector3:
    var expected: float
    match _region:
        "r1_forest":
            expected = R1.baked_height(_forest_height, at - _bounds.position)
        "r2_coast":
            if not R2.walkable(at):
                return Vector3.INF
            expected = R2.baked_height(at)
        "r3_swamp":
            if not R3.walkable(at):
                return Vector3.INF
            expected = R3.height(at)
    var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        Vector3(at.x, expected + 16.0, at.y), Vector3(at.x, expected - 2.0, at.y), 1)
    var hit: Dictionary = _space.intersect_ray(ray)
    if hit.is_empty() or hit.normal.y < 0.72:
        return Vector3.INF
    var point: Vector3 = hit.position
    var bridge: bool = _region == "r1_forest" and absf(at.x) <= R1.BRIDGE_HALF_WIDTH and absf(at.y - R1.BRIDGE_CENTER.z) <= R1.BRIDGE_END
    if absf(point.y - expected) > 0.35 and not bridge:
        return Vector3.INF
    return point


func _place(sites: Dictionary[Vector2i, Vector3]) -> Array:
    var candidates: Array[Vector3] = []
    var hidden: Dictionary[Vector3, bool] = {}
    for point: Vector3 in sites.values():
        var at: Vector2 = Vector2(point.x, point.z)
        if not _bounds.grow(-4.0).has_point(at) or (_region == "r1_forest" and R1.is_wading(point)):
            continue
        if (_region == "r2_coast" and point.y < R2.WATER_Y + 0.15) or (_region == "r3_swamp" and point.y < R3.WATER_Y):
            continue
        if _poi_distance(at) < 5.0:
            continue
        candidates.append(point)
        hidden[point] = _poi_distance(at) >= 16.0 and _path_distance(at) >= 16.0

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = hash(_region)
    var jitter: Dictionary[Vector3, float] = {}
    for point: Vector3 in candidates:
        jitter[point] = rng.randf_range(0.0, 11.0)
    var result: Array = []
    var hidden_placed: int = 0
    for index: int in COUNT:
        var best: Vector3 = Vector3.INF
        var best_score: float = -INF
        for point: Vector3 in candidates:
            if index < HIDDEN_COUNT and not hidden[point]:
                continue
            var at: Vector2 = Vector2(point.x, point.z)
            var distance: float = 45.0
            for other: Vector2 in _selected:
                distance = minf(distance, at.distance_to(other))
            if distance < SPACING:
                continue
            var score: float = distance + jitter[point]
            if score > best_score:
                best_score = score
                best = point
        if not best.is_finite():
            break
        hidden_placed += int(hidden[best])
        _selected.append(Vector2(best.x, best.z))
        result.append([snappedf(best.x, 0.001), snappedf(best.y, 0.001), snappedf(best.z, 0.001)])
    print("[place_crystals] %s: %d sites, %d hidden, %d reachable samples" % [_region, result.size(), hidden_placed, sites.size()])
    return result


func _poi_distance(at: Vector2) -> float:
    var best: float = INF
    for poi: Vector2 in _pois:
        best = minf(best, at.distance_to(poi))
    return best


func _path_distance(at: Vector2) -> float:
    var best: float = INF
    for path: PackedVector2Array in _paths:
        for i: int in range(1, path.size()):
            best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[i - 1], path[i])))
    return best
