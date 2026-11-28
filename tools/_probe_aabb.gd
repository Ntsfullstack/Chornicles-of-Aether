extends SceneTree
func _initialize() -> void:
    for p in OS.get_cmdline_user_args():
        var n := (load(p) as PackedScene).instantiate() as Node3D
        root.add_child(n)
        var box := AABB(); var first := true
        for m in n.find_children("*", "MeshInstance3D", true, false):
            var mi := m as MeshInstance3D
            var b: AABB = mi.global_transform * mi.get_aabb()
            box = b if first else box.merge(b); first = false
        print(p.get_file(), " pos=", box.position, " size=", box.size)
    quit()
