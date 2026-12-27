extends SceneTree
## Kiểm tra tinh thể R4–R7 tới được bằng chân: đặt nhân vật ở điểm đường/POI gần nhất rồi
## đi thẳng (có lách trái/phải khi kẹt) tới tinh thể. In các viên không tới được.
##   godot --headless --path . --script res://tools/_crystal_reach.gd

const REGIONS: Array[String] = ["r4_peak", "r5_isles", "r6_temple", "r7_highland"]


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    Engine.time_scale = 3.0
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var world: WorldData = game.world_data
    var player: PrototypePlayer = game.player
    player.invulnerable_time = 9999.0
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/aether_crystals.json"))
    var bad: Array[String] = []
    for region: String in REGIONS:
        var bases: Array[Vector3] = []
        for poi: Dictionary in world.region_pois(region):
            if str(poi.get("type", "")) in ["npc"]:
                continue
            var pos: Array = poi["pos"]
            bases.append(Vector3(float(pos[0]), 0.0, float(pos[2])))
        var rows: Array = data.get(region, [])
        for index: int in rows.size():
            var coords: Array = rows[index]
            var target := Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
            bases.sort_custom(func(a: Vector3, b: Vector3) -> bool:
                return Vector2(a.x, a.z).distance_to(Vector2(target.x, target.z)) < Vector2(b.x, b.z).distance_to(Vector2(target.x, target.z)))
            var ok: bool = false
            for base: Vector3 in bases.slice(0, 3):
                player.global_position = Vector3(base.x, 150.0, base.z)
                game._load_forest_floor()
                for frame: int in 8:
                    await physics_frame
                var ground: Dictionary = _ground_hit(game, base)
                if ground.is_empty():
                    continue
                player.global_position = (ground["position"] as Vector3) + Vector3.UP * 0.6
                player.velocity = Vector3.ZERO
                ok = await _walk(player, target)
                if ok:
                    break
            player.set_move_input(Vector2.ZERO)
            if not ok:
                bad.append("%s_%02d %s" % [region.get_slice("_", 0), index + 1, target])
    Engine.time_scale = 1.0
    print("[reach] unreachable=%d" % bad.size())
    for line: String in bad:
        print("[reach]   " + line)
    quit(0)


func _walk(player: PrototypePlayer, target: Vector3) -> bool:
    var stuck: float = 0.0
    var last: Vector3 = player.global_position
    var detour: float = 0.0
    for frame: int in 900:
        await physics_frame
        var to: Vector2 = Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
        if to.length() < 1.8 and absf(player.global_position.y - target.y) < 2.2:
            return true
        var dir: Vector2 = to.normalized()
        if detour != 0.0:
            dir = dir.rotated(detour)
        player.set_move_input(dir)
        if frame % 30 == 29:
            if player.global_position.distance_to(last) < 0.6:
                stuck += 1.0
                detour = [0.9, -0.9, 1.4, -1.4][int(stuck) % 4]
            else:
                detour = 0.0
            last = player.global_position
            if stuck > 6.0:
                return false
    return false


func _ground_hit(game: Node3D, at: Vector3) -> Dictionary:
    var space := game.get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 300.0, at.z), Vector3(at.x, -100.0, at.z), 8)
    return space.intersect_ray(ray)
