extends SceneTree
## Chụp Hiệp Sĩ cầm lần lượt mọi vũ khí rèn (recipes.json), 8 vũ khí một ảnh, để soát cầm ngược.
## godot --path . --resolution 1600x720 --script res://tools/_shot_weapons_held.gd -- <out_dir> [anim]
func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var out: String = args[0] if not args.is_empty() else "/tmp"
    var anim: String = args[1] if args.size() > 1 else "Idle_A"
    var world := Node3D.new()
    root.add_child(world)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#9DB8C8")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#D0C8E0")
    world.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, 30, 0)
    world.add_child(sun)
    var cam := Camera3D.new()
    world.add_child(cam)
    var recipes: Array[Dictionary] = []
    var only: PackedStringArray = args.slice(2)
    for r: Dictionary in WeaponForge.recipes():
        if only.is_empty() or str(r.get("id")) in only:
            recipes.append(r)
    var per: int = int(OS.get_environment("PER")) if OS.get_environment("PER") != "" else 4
    var page: int = 0
    var i: int = 0
    while i < recipes.size():
        var chars: Array[Node3D] = []
        var labels: Array[String] = []
        for k: int in per:
            if i + k >= recipes.size():
                break
            var data: Dictionary = recipes[i + k].duplicate()
            var c: KayKitCharacter = KayKitCharacter.new()
            world.add_child(c)
            c.configure("res://assets/kaykit/adventurers/characters/Knight.glb")
            c.position = Vector3((k - (per - 1) * 0.5) * 1.5, 0, 0)
            c.rotation_degrees.y = float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 70.0
            c.equip_forged_weapon(data, float(data.get("hold_scale", 0.55)))
            c.play(anim)
            var lab := Label3D.new()
            lab.text = "%d %s\n%s" % [i + k, str(data.get("id")), str(data.get("class"))]
            lab.font_size = 28
            lab.pixel_size = 0.004
            lab.position = c.position + Vector3(0, 2.25, 0)
            lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
            world.add_child(lab)
            chars.append(c)
            chars.append(lab)
        cam.position = Vector3(0, 1.2, 1.2 + per * 0.8)
        cam.look_at(Vector3(0, 0.9, 0))
        for f: int in 30:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(out + "/held_%s_%02d.png" % [anim, page])
        for n: Node3D in chars:
            n.queue_free()
        await process_frame
        i += per
        page += 1
    print("[shot_weapons_held] ok pages=", page)
    quit()
