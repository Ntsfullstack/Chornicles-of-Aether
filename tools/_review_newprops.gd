extends SceneTree
## Lưới xem trước bộ RPG Weapons + Treasure cạnh nhân vật KayKit (CẦN cửa sổ):
##   godot --path . --resolution 1920x1080 --script res://tools/_review_newprops.gd -- <file.png> <thư_mục_asset>

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var dir: String = args[1]
    var files: Array[String] = []
    _collect(dir, files)
    files.sort()
    var world := Node3D.new()
    root.add_child(world)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#d9c9a3")
    env.environment.ambient_light_color = Color.WHITE
    env.environment.ambient_light_energy = 0.6
    world.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, -30, 0)
    world.add_child(sun)
    var cols := 12 if files.size() <= 96 else 18
    var spacing := 1.1
    for i in files.size():
        var res: Resource = load(files[i])
        var node: Node3D = null
        if res is PackedScene:
            node = (res as PackedScene).instantiate() as Node3D
        elif res is Mesh:
            var mi := MeshInstance3D.new()
            mi.mesh = res as Mesh
            node = mi
        if node == null:
            continue
        world.add_child(node)
        var aabb := _aabb(node)
        var longest := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
        var s := 0.9 / maxf(longest, 0.001)
        node.scale = Vector3.ONE * s
        node.position = Vector3((i % cols) * spacing, -(i / cols) * spacing * 1.1, 0) - (aabb.get_center() * s)
        print(files[i].get_file(), " size=", aabb.size)
    var hero := (load("res://assets/kaykit/adventurers/characters/Knight.glb") as PackedScene).instantiate() as Node3D
    world.add_child(hero)
    hero.scale = Vector3.ONE * 0.45
    hero.position = Vector3(-1.2, -1.0, 0)
    var cam := Camera3D.new()
    world.add_child(cam)
    var rows := int(ceil(files.size() / float(cols)))
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = maxf(rows * spacing * 1.1 + 1.0, 7.5)
    cam.position = Vector3(cols * spacing * 0.5 - 0.9, -rows * spacing * 0.55 + 0.6, 20)
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out)
    print("[review] ", out)
    quit()

func _collect(path: String, files: Array[String]) -> void:
    for sub in DirAccess.get_directories_at(path):
        _collect(path.path_join(sub), files)
    for f in DirAccess.get_files_at(path):
        if f.get_extension().to_lower() in ["glb", "gltf", "fbx", "dae", "obj"]:
            files.append(path.path_join(f))

func _aabb(node: Node3D) -> AABB:
    var box := AABB()
    var first := true
    for m in node.find_children("*", "MeshInstance3D", true, false):
        var mi := m as MeshInstance3D
        var b: AABB = mi.transform * mi.get_aabb()
        box = b if first else box.merge(b)
        first = false
    return box
