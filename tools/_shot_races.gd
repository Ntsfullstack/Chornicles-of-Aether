extends SceneTree
## Chụp thử nhân vật chủng tộc (Elf/Orc + trang phục + animation chuyển khung) cạnh nhân vật KayKit.
## godot --path . --resolution 1280x720 --script res://tools/_shot_races.gd -- <out_dir>
func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
    var world := Node3D.new()
    root.add_child(world)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#9DB8C8")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#C8C0D8")
    world.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, 30, 0)
    sun.shadow_enabled = true
    world.add_child(sun)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(30, 30)
    ground.mesh = plane
    world.add_child(ground)
    var cam := Camera3D.new()
    world.add_child(cam)
    var configs: Array = [
        ["kaykit", "", "Idle_A"], ["Elf_Male", "Male_Ranger", "Idle_A"], ["Elf_Female", "Female_Ranger", "Walking_A"],
        ["Elf_Male", "Male_Peasant", "Working_A"], ["Elf_Female", "Female_Peasant", "Waving"], ["Orc_Male", "Male_Peasant", "Hammering"],
        ["Orc_Female", "Female_Ranger", "Idle_B"],
    ]
    var chars: Array = []
    for i: int in configs.size():
        var c: KayKitCharacter = KayKitCharacter.new()
        world.add_child(c)
        if configs[i][0] == "kaykit":
            c.configure("res://assets/kaykit/adventurers_extra/Druid.glb")
        else:
            c.configure_race(configs[i][0], configs[i][1])
            c.scale = Vector3.ONE * 1.15
        c.position = Vector3((i - 3) * 1.9, 0, 0)
        c.play(configs[i][2])
        chars.append(c)
    for pose: int in 2:
        cam.position = Vector3(-2.8, 1.4, 4.2) if pose == 0 else Vector3(2.8, 1.4, 4.2)
        cam.look_at(Vector3(-2.8 if pose == 0 else 2.8, 1.0, 0))
        for f: int in 40 + pose * 13:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(out + "/races_%d.png" % pose)
    print("[shot_races] ok")
    quit()
