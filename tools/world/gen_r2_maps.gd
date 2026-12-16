@tool
extends SceneTree
## Generate the R2 heightmap, terrain weights, map texture and deterministic scatter.

const Layout: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const DIR: String = Layout.DIR
const MAP_PATH: String = "res://assets/ui/map/r2_coast_map_base.png"

func _initialize() -> void:
    var bounds: Rect2 = Layout.BOUNDS
    var world: WorldData = WorldData.new()
    var segments: Array[PackedVector2Array] = []
    for route: Array in world.routes(Layout.ID):
        for i: int in range(1, route.size()):
            var a: Vector3 = world.poi_position(route[i - 1])
            var b: Vector3 = world.poi_position(route[i])
            segments.append(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]))
    segments.append(PackedVector2Array([Vector2(35, Layout.GATE_Z), Vector2(37, Layout.GATE_Z)]))
    var extent: Vector2i = Vector2i(bounds.size / Layout.PIXEL) + Vector2i.ONE
    var heights: Image = Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGB8)
    var splat: Image = Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGBA8)
    var radar: Image = Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGB8)
    for y: int in extent.y:
        for x: int in extent.x:
            var at: Vector2 = bounds.position + Vector2(x, y) * Layout.PIXEL
            var h: float = Layout.height(at)
            var encoded: int = roundi(clampf((h + 8.0) / 24.0, 0.0, 1.0) * 65535.0)
            heights.set_pixel(x, y, Color8(encoded >> 8, encoded & 255, 0))
            var path: float = 1.0 - smoothstep(1.6, 3.2, _route_distance(at, segments))
            var bank: float = Layout.shore(at.y) - at.x
            var beach: float = (1.0 - smoothstep(1.5, 12.0, bank)) * (1.0 - smoothstep(1.8, 3.0, h))
            # Bờ cát/sỏi ven Sông Cửa Biển.
            var river_edge: float = Layout.river_edge(at)
            beach = maxf(beach, (1.0 - smoothstep(0.6, 2.8, river_edge)) * 0.9)
            var rock: float = smoothstep(2.8, 5.5, h) * (1.0 - path)
            splat.set_pixel(x, y, Color((1.0 - path) * (1.0 - beach) * (1.0 - rock), path, rock, beach * (1.0 - path)))
            var land: Color = Color("#637F53").lerp(Color("#B9A77B"), beach).lerp(Color("#6D7169"), rock)
            land = land.lightened(clampf(h / 13.0, 0.0, 0.28)).lerp(Color("#A88759"), path)
            var wet: bool = bank < 0.0 or river_edge < 0.0
            radar.set_pixel(x, y, Color("#2C6980").lerp(Color("#79B5B0"), 1.0 - smoothstep(-0.5, 9.0, maxf(-bank, -river_edge * 2.0))) if wet else land)
    var scatter: Array[Array] = _scatter(world, segments)
    for path: String in [DIR + "heightmap.png", DIR + "splat.png", MAP_PATH]:
        var image: Image = heights if path.ends_with("heightmap.png") else (splat if path.ends_with("splat.png") else radar)
        if image.save_png(path) != OK:
            push_error("Cannot write " + path)
            quit(1)
            return
    var points: FileAccess = FileAccess.open(DIR + "scatter.json", FileAccess.WRITE)
    if points == null:
        quit(1)
        return
    points.store_string(JSON.stringify(scatter, "  ") + "\n")
    print("[r2_maps] scatter=%d heightmap=%s" % [scatter.size(), extent])
    quit()

func _route_distance(at: Vector2, segments: Array[PackedVector2Array]) -> float:
    var distance: float = INF
    for segment: PackedVector2Array in segments:
        var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, segment[0], segment[1])
        distance = minf(distance, at.distance_to(closest))
    return distance

func _scatter(world: WorldData, segments: Array[PackedVector2Array]) -> Array[Array]:
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 20821
    var points: Array[Array] = []
    var species: Array[String] = ["trees_A_medium", "trees_B_medium", "trees_A_large", "trees_B_large",
        "tree_single_A", "tree_single_B", "trees_A_cut", "trees_B_cut", "tree_single_A_cut", "tree_single_B_cut",
        "rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"]
    for i: int in 180:
        var at: Vector2 = Vector2(rng.randf_range(42.0, 155.0), rng.randf_range(-32.0, 82.0))
        var cluster: bool = at.x < 65.0 or at.y > 51.0 or (at.x > 147.0 and at.y < -18.0)
        if not cluster or not Layout.walkable(at) or _route_distance(at, segments) < 5.5:
            continue
        var clear: bool = true
        for poi: Dictionary in world.region_pois(Layout.ID):
            var p: Array = poi.pos
            if at.distance_squared_to(Vector2(p[0], p[2])) < 7.0 * 7.0:
                clear = false
                break
        if clear:
            points.append(["Scatter", species[i % species.size()], snappedf(at.x, 0.1), snappedf(at.y, 0.1),
                rng.randf_range(2.6, 6.0), rng.randf_range(-PI, PI)])
    for i: int in 9:
        var name: String = ["mountain_A_grass", "mountain_B_grass_trees", "mountain_C_grass",
            "hills_A_trees", "hills_B_trees", "hills_C_trees", "hill_single_A", "hill_single_B", "hill_single_C"][i]
        points.append(["DistantRim", name, 43.0 + i * 11.0, 76.0 + i % 2 * 8.0, 12.0 + i % 3 * 4.0, i * 0.8])
    for i: int in 10:
        var z: float = 18.0 + i * 2.6
        var name: String = ["waterlily_A", "waterlily_B", "waterplant_A", "waterplant_B", "waterplant_C"][i % 5]
        points.append(["WaterPlants", name, Layout.shore(z) + 0.55, z, 4.1, i * 1.7])
    return points
