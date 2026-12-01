extends SceneTree
## Bảng xem nhanh model trong một thư mục: godot --path . --resolution 1280x720 --script res://tools/_preview_models.gd -- <out.png> <res dir>
func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var dir: String = args[1] if args.size() > 1 else "res://assets/custom/items/"
    var files: Array[String] = []
    var only: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray()
    for f in DirAccess.get_files_at(dir):
        if (f.ends_with(".glb") or f.ends_with(".gltf")) and (only.is_empty() or only.has(f.get_basename().get_slice("_", 0))):
            files.append(f)
    files.sort()
    var scene := Node3D.new()
    root.add_child(scene)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color("#2A2F3A")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#9AA6B8")
    e.ambient_light_energy = 0.7
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    scene.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-35, 150, 0)
    sun.light_energy = 1.3
    scene.add_child(sun)
    var cols := 4
    for i in files.size():
        var node: Node3D = (load(dir + files[i]) as PackedScene).instantiate()
        var holder := Node3D.new()
        holder.add_child(node)
        scene.add_child(holder)
        var box := AABB()
        var first := true
        for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
            var b: AABB = m.transform * m.get_aabb()
            box = b if first else box.merge(b)
            first = false
        var s: float = 1.6 / maxf(box.size.x, maxf(box.size.y, box.size.z))
        node.scale = Vector3.ONE * s
        node.position = -box.get_center() * s
        holder.position = Vector3((i % cols) * 2.4 - 3.6, -(i / cols) * 2.2 + 2.2, 0)
        holder.rotation_degrees = Vector3(12, 28, 0)
        var label := Label3D.new()
        label.text = files[i].get_basename()
        label.font_size = 40
        label.pixel_size = 0.004
        label.position = holder.position + Vector3(0, -1.0, 0.5)
        scene.add_child(label)
    var cam := Camera3D.new()
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = 7.4
    cam.position = Vector3(0, 0.1, 10)
    scene.add_child(cam)
    for i in 6:
        await process_frame
    root.get_viewport().get_texture().get_image().save_png(out)
    print("[preview] ", files.size())
    quit()
