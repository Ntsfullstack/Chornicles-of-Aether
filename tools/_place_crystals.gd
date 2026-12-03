extends SceneTree
## Đặt 15 Tinh Thể Aether cho mỗi vùng R4–R7, ghi vào data/world/aether_crystals.json.
## Ứng viên: quanh địa danh/rương/trại/điểm lưu/bãi quái của vùng (lệch 7–16 m), dò mặt đất,
## loại dốc > ~30°, dưới nước (R5), rơi khỏi đảo (R6/R7) hoặc lệch cao so với POI > 2,5 m.
## Chọn trải đều (điểm xa nhất trước), cách nhau ≥ 25 m.
##   godot --headless --path . --script res://tools/_place_crystals.gd

const REGIONS: Dictionary = {"r4_peak": -100.0, "r5_isles": 0.35, "r6_temple": 67.5, "r7_highland": 57.5}
const PER_REGION: int = 15
## Đỉnh tường vô hình (nước sâu R5, mép đảo trời R6/R7) cũng nằm trên lớp địa hình: bỏ qua.
## Điểm đi bộ không tới (tools/_crystal_reach.gd) — cấm trong bán kính 6 m.
const BANNED: Array[Vector2] = [Vector2(58.0, -201.9), Vector2(3.8, -305.5), Vector2(-95.6, 179.9), Vector2(56.9, -239.3), Vector2(-130.0, 196.0)]
const WALL_Y: Dictionary = {"r5_isles": 3.0, "r6_temple": 84.0, "r7_highland": 74.0}
const MIN_GAP: float = 25.2
## Quần đảo R5 nhiều đảo nhỏ: cho phép gần hơn.
const GAP_OVERRIDE: Dictionary = {"r5_isles": 20.2}


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var world: WorldData = game.world_data
    var player: PrototypePlayer = game.player
    var path: String = "res://data/world/aether_crystals.json"
    var contents: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
    var rng := RandomNumberGenerator.new()
    rng.seed = 7041
    for region: String in REGIONS:
        var min_y: float = REGIONS[region]
        var bounds: Rect2 = world.region_bounds(region)
        var candidates: Array[Vector3] = []
        var bases: Array[Vector3] = []
        for poi: Dictionary in world.region_pois(region):
            if str(poi.get("type", "")) in ["npc", "dungeon_gate"]:
                continue
            var pos: Array = poi["pos"]
            bases.append(Vector3(float(pos[0]), 0.0, float(pos[2])))
        # Điểm dọc tuyến đường giữa các POI (mỗi ~12 m) để tinh thể trải khắp vùng.
        for route: Variant in world.routes(region):
            var stops: Array = route
            for i: int in range(stops.size() - 1):
                var a: Vector3 = world.poi_position(str(stops[i]))
                var b: Vector3 = world.poi_position(str(stops[i + 1]))
                if not a.is_finite() or not b.is_finite():
                    continue
                var steps: int = maxi(1, int(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) / 12.0))
                for k: int in range(1, steps):
                    var t: Vector3 = a.lerp(b, float(k) / steps)
                    bases.append(Vector3(t.x, 0.0, t.z))
        for base: Vector3 in bases:
            player.global_position = base + Vector3.UP * 120.0
            game._load_forest_floor()
            for frame: int in 12:
                await physics_frame
            var anchor: Vector3 = _ground(game, base)
            if not anchor.is_finite():
                continue
            var wide: bool = region == "r4_peak"
            for attempt: int in (30 if wide else 14):
                var angle: float = rng.randf() * TAU
                var radius: float = rng.randf_range(4.0, 30.0 if wide else 20.0)
                var at: Vector3 = base + Vector3(cos(angle), 0.0, sin(angle)) * radius
                if not bounds.has_point(Vector2(at.x, at.z)):
                    continue
                var hit: Dictionary = _ground_hit(game, at)
                if hit.is_empty():
                    continue
                var ground: Vector3 = hit["position"]
                var normal: Vector3 = hit["normal"]
                if BANNED.any(func(b: Vector2) -> bool: return b.distance_to(Vector2(ground.x, ground.z)) < 6.0):
                    continue
                if WALL_Y.has(region) and absf(ground.y - float(WALL_Y[region])) < 0.08:
                    continue
                var mountain: bool = region == "r4_peak"
                if normal.y < (0.8 if mountain else 0.86) or ground.y < min_y or absf(ground.y - anchor.y) > (4.0 if mountain else 2.5):
                    continue
                candidates.append(ground)
        # Tham lam "điểm xa nhất", thử 40 điểm khởi đầu và giữ cách xếp được nhiều nhất.
        var blockers: Array[Vector3] = []
        for other: String in contents:
            if other == region:
                continue
            for row: Variant in contents[other]:
                var coords: Array = row
                blockers.append(Vector3(float(coords[0]), float(coords[1]), float(coords[2])))
        candidates = candidates.filter(func(c: Vector3) -> bool:
            for b: Vector3 in blockers:
                if Vector2(c.x, c.z).distance_to(Vector2(b.x, b.z)) < MIN_GAP:
                    return false
            return true)
        var region_gap: float = float(GAP_OVERRIDE.get(region, MIN_GAP))
        var chosen: Array[Vector3] = []
        for restart: int in 200:
            if candidates.is_empty():
                break
            var pick: Array[Vector3] = [candidates[rng.randi_range(0, candidates.size() - 1)]]
            while pick.size() < PER_REGION:
                var best: Vector3 = Vector3.INF
                var best_gap: float = region_gap
                for c: Vector3 in candidates:
                    var gap: float = INF
                    for p: Vector3 in pick:
                        gap = minf(gap, Vector2(c.x, c.z).distance_to(Vector2(p.x, p.z)))
                    if gap >= best_gap:
                        best_gap = gap
                        best = c
                if not best.is_finite():
                    break
                pick.append(best)
            if pick.size() > chosen.size():
                chosen = pick
            if chosen.size() >= PER_REGION:
                break
        var rows: Array = []
        for p: Vector3 in chosen:
            rows.append([snappedf(p.x, 0.1), snappedf(p.y, 0.001), snappedf(p.z, 0.1)])
        contents[region] = rows
        print("[crystals] %s candidates=%d chosen=%d" % [region, candidates.size(), chosen.size()])
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_string(JSON.stringify(contents))
    file.close()
    quit(0)


func _ground_hit(game: Node3D, at: Vector3) -> Dictionary:
    var space := game.get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 300.0, at.z), Vector3(at.x, -100.0, at.z), 8)
    return space.intersect_ray(ray)


func _ground(game: Node3D, at: Vector3) -> Vector3:
    var hit: Dictionary = _ground_hit(game, at)
    return hit["position"] if not hit.is_empty() else Vector3.INF
