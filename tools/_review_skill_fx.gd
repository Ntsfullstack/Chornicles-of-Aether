extends SceneTree
## Chụp từng asset/biến thể hiệu ứng kỹ năng (CẦN cửa sổ):
##   godot --path . --resolution 960x540 --script res://tools/_review_skill_fx.gd -- <thư_mục_ảnh> [assets|variants|all] [lọc]

const ELEMENTS := ["fire", "water", "wood", "metal", "earth", "light", "dark"]

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0] if args.size() > 0 else "user://skill_fx_review"
    var mode: String = args[1] if args.size() > 1 else "all"
    var filter: String = args[2] if args.size() > 2 else ""
    DirAccess.make_dir_recursive_absolute(out)
    var world := Node3D.new()
    root.add_child(world)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#1d2430")
    env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
    env.environment.ambient_light_energy = 0.7
    env.environment.glow_enabled = true
    env.environment.glow_intensity = 0.6
    world.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -35, 0)
    world.add_child(sun)
    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(14, 14)
    floor_mesh.mesh = plane
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color("#3a4a3c")
    floor_mesh.material_override = floor_mat
    world.add_child(floor_mesh)
    var hero := (load("res://assets/kaykit/adventurers/characters/Knight.glb") as PackedScene).instantiate() as Node3D
    world.add_child(hero)
    hero.position = Vector3(-1.6, 0, 1.2)
    hero.rotation.y = PI
    var cam := Camera3D.new()
    world.add_child(cam)
    cam.position = Vector3(3.6, 3.4, 5.2)
    cam.look_at(Vector3(0, 1.0, -0.5))
    var stage := Node3D.new()
    world.add_child(stage)
    var label := Label.new()
    label.add_theme_font_size_override("font_size", 22)
    label.position = Vector2(12, 8)
    var layer := CanvasLayer.new()
    layer.add_child(label)
    root.add_child(layer)
    var items: Array = []
    if mode != "variants":
        for id in SkillFxKit.asset_ids():
            items.append(["a", id])
    if mode != "assets":
        for id in SkillFxKit.variant_ids():
            items.append(["v", id])
    var n := 0
    for item: Array in items:
        var id: String = item[1]
        if filter != "" and not id.contains(filter):
            continue
        var element: String = ELEMENTS[n % ELEMENTS.size()]
        var info := SkillFxKit.info(id)
        var wait := 0.3
        if item[0] == "a":
            var fx := SkillFxKit.spawn(stage, id, Vector3.ZERO, Elements.color(element), 0.0)
            var life := float(info.get("lifetime", 0.8))
            wait = clampf(life * 0.4, 0.18, 0.6) if life > 0.0 else 0.6
            if fx != null and fx.travel_speed > 0.0:
                wait = 0.15
            label.text = "%s  [%s] %s" % [id, element, str(info.get("desc", ""))]
        else:
            SkillFxKit.play(stage, id, Vector3.ZERO, 0.0, str(info.get("element", element)))
            var max_delay := 0.0
            for l: Dictionary in info.get("layers", []):
                max_delay = maxf(max_delay, float(l.get("delay", 0.0)))
            wait = max_delay + 0.3
            label.text = "%s — %s" % [id, str(info.get("name", ""))]
        await create_timer(wait).timeout
        await RenderingServer.frame_post_draw
        var path := out.path_join("%s_%03d_%s.png" % [item[0], n, id])
        root.get_texture().get_image().save_png(path)
        for c in stage.get_children():
            c.queue_free()
        await process_frame
        n += 1
    print("[review_skill_fx] shots=", n, " -> ", out)
    quit()
