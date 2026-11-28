extends SceneTree
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _aabb(n: Node3D) -> AABB:
    var box := AABB(); var first := true
    for m in n.find_children("*", "MeshInstance3D", true, false):
        var mi := m as MeshInstance3D
        var b: AABB = mi.global_transform * mi.get_aabb()
        box = b if first else box.merge(b); first = false
    return box
func _run() -> void:
    for p in ["res://assets/kaykit/hexagon/buildings/neutral/building_bridge_A.gltf", "res://assets/kaykit/hexagon/buildings/neutral/building_bridge_B.gltf"]:
        var n := (load(p) as PackedScene).instantiate() as Node3D
        root.add_child(n)
        print(p.get_file(), " aabb=", _aabb(n))
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.0).timeout
    var at: Vector3 = s.world_data.poi_position("forest_bridge")
    print("bridge poi=", at)
    s.player.global_position = at + Vector3(0, 1.2, 7)
    await create_timer(2.0).timeout
    print("player y after settle=", s.player.global_position.y)
    var cam := Camera3D.new(); s.add_child(cam); cam.current = true
    cam.global_position = at + Vector3(9, 7, 9); cam.look_at(at, Vector3.UP)
    var prev := (load("res://assets/kaykit/hexagon/buildings/neutral/building_bridge_A.gltf") as PackedScene).instantiate() as Node3D
    s.add_child(prev); prev.global_position = at + Vector3(5, 0.2, 0); prev.scale = Vector3.ONE * 2.5
    var prev2 := (load("res://assets/kaykit/hexagon/buildings/neutral/building_bridge_B.gltf") as PackedScene).instantiate() as Node3D
    s.add_child(prev2); prev2.global_position = at + Vector3(5, 0.2, 5.5); prev2.scale = Vector3.ONE * 2.5
    await create_timer(0.5).timeout
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("/private/tmp/claude-501/-Users-apple-fantasty/28e693c4-a4c3-4a13-8b89-37cd482fd2b8/scratchpad/bridge_probe.png")
    var space: PhysicsDirectSpaceState3D = (s as Node3D).get_world_3d().direct_space_state
    for dz in [-8.0, -6.0, -4.6, -3.0, 0.0, 3.0, 4.6, 6.0, 8.0]:
        var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, dz), at + Vector3(0, -30, dz))
        var hit: Dictionary = space.intersect_ray(q)
        print("dz=", dz, " ground=", (hit.get("position", Vector3.ZERO) as Vector3).y, " collider=", hit.get("collider"))
    quit()
