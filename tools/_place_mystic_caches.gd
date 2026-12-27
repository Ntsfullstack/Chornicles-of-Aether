extends SceneTree
## Đặt rương Bí Thuật vào data/world/mystic_caches.json.
## Đất liền: quanh POI/tuyến đường (lệch 5–18 m), dò mặt đất, bỏ dốc, đỉnh tường ẩn, dưới nước;
## cách Tinh Thể và rương khác ≥ 12 m. Rương Trôi (R5): ô nước sâu cách bờ 6–22 m.
##   godot --headless --path . --script res://tools/_place_mystic_caches.gd

const R5Layout := preload("res://prototype/world/regions/r5_layout.gd")
const REGIONS: Array[String] = ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland"]
const MIN_Y: Dictionary = {"r5_isles": 0.35, "r6_temple": 67.5, "r7_highland": 57.5}
const WALL_Y: Dictionary = {"r5_isles": 3.0, "r6_temple": 84.0, "r7_highland": 74.0}
const PLAN: Dictionary = {
    "r1_forest": {"hidden": 2, "locked": 2, "earth": 1},
    "r2_coast": {"hidden": 2, "locked": 2, "earth": 1},
    "r3_swamp": {"hidden": 2, "locked": 2, "earth": 1},
    "r4_peak": {"hidden": 2, "locked": 2, "earth": 2},
    "r5_isles": {"hidden": 2, "locked": 2, "earth": 2, "water": 5},
    "r6_temple": {"hidden": 2, "locked": 2, "earth": 2},
    "r7_highland": {"hidden": 2, "locked": 2, "earth": 2},
}
const GAP: float = 12.0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var world: WorldData = game.world_data
    var player: PrototypePlayer = game.player
    var rng := RandomNumberGenerator.new()
    rng.seed = 9133
    var blockers: Array[Vector3] = []
    var crystals: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/aether_crystals.json"))
    for region: String in crystals:
        for row: Variant in crystals[region]:
            var c: Array = row
            blockers.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
    var caches: Array = []
    for region: String in REGIONS:
        var bounds: Rect2 = world.region_bounds(region)
        var bases: Array[Vector3] = []
        for poi: Dictionary in world.region_pois(region):
            if not str(poi.get("type", "")) in ["camp", "landmark", "shrine", "spawn_zone", "viewpoint", "route_point", "wildlife"]:
                continue
            var pos: Array = poi["pos"]
            bases.append(Vector3(float(pos[0]), 0.0, float(pos[2])))
        for route: Variant in world.routes(region):
            var stops: Array = route
            for i: int in range(stops.size() - 1):
                var a: Vector3 = world.poi_position(str(stops[i]))
                var b: Vector3 = world.poi_position(str(stops[i + 1]))
                if not a.is_finite() or not b.is_finite():
                    continue
                var steps: int = maxi(1, int(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) / 14.0))
                for k: int in range(1, steps):
                    bases.append(a.lerp(b, float(k) / steps) * Vector3(1, 0, 1))
        var land: Array[Vector3] = []
        var water: Array[Vector3] = []
        for base: Vector3 in bases:
            player.global_position = base + Vector3.UP * 150.0
            game._load_forest_floor()
            for frame: int in 10:
                await physics_frame
            var anchor: Dictionary = _ground_hit(game, base, player)
            if anchor.is_empty():
                continue
            var anchor_y: float = (anchor["position"] as Vector3).y
            for attempt: int in 12:
                var angle: float = rng.randf() * TAU
                var at: Vector3 = base + Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(5.0, 18.0)
                if not bounds.has_point(Vector2(at.x, at.z)):
                    continue
                if region == "r5_isles" and R5Layout.height(Vector2(at.x, at.z)) < R5Layout.DEEP_Y - 0.4:
                    water.append(Vector3(at.x, R5Layout.WATER_Y, at.z))
                    continue
                var hit: Dictionary = _ground_hit(game, at, player)
                if hit.is_empty():
                    continue
                var ground: Vector3 = hit["position"]
                if (hit["normal"] as Vector3).y < 0.86 or absf(ground.y - anchor_y) > 2.5:
                    continue
                if ground.y < float(MIN_Y.get(region, -50.0)):
                    continue
                if WALL_Y.has(region) and absf(ground.y - float(WALL_Y[region])) < 0.08:
                    continue
                land.append(ground)
        var plan: Dictionary = PLAN[region]
        var counter: int = 0
        for kind: String in plan:
            var pool: Array[Vector3] = water if kind == "water" else land
            var want: int = int(plan[kind])
            var placed: int = 0
            pool.shuffle()
            for c: Vector3 in pool:
                if placed >= want:
                    break
                var ok: bool = true
                for b: Vector3 in blockers:
                    if Vector2(c.x, c.z).distance_to(Vector2(b.x, b.z)) < GAP:
                        ok = false
                        break
                if not ok:
                    continue
                counter += 1
                placed += 1
                blockers.append(c)
                caches.append({"id": "%s_%s_%02d" % [region.get_slice("_", 0), kind, counter], "region": region, "kind": kind,
                    "pos": [snappedf(c.x, 0.1), snappedf(c.y, 0.001), snappedf(c.z, 0.1)], "yaw": snappedf(rng.randf() * TAU, 0.01)})
            print("[caches] %s %s %d/%d (land=%d water=%d)" % [region, kind, placed, want, land.size(), water.size()])
    var file := FileAccess.open("res://data/world/mystic_caches.json", FileAccess.WRITE)
    file.store_string(JSON.stringify({"caches": caches}, "  ") + "\n")
    file.close()
    quit(0)


func _ground_hit(game: Node3D, at: Vector3, player: PrototypePlayer) -> Dictionary:
    var space := game.get_world_3d().direct_space_state
    for mask: int in [8, 1]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 300.0, at.z), Vector3(at.x, -100.0, at.z), mask)
        ray.exclude = [player.get_rid()]
        var hit: Dictionary = space.intersect_ray(ray)
        if not hit.is_empty():
            return hit
    return {}
