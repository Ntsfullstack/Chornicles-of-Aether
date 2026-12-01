extends SceneTree
## Xem thử R4 độc lập (cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r4.gd -- <out_dir>
const Builder := preload("res://prototype/world/regions/r4_peak_builder.gd")
const L := preload("res://prototype/world/regions/r4_layout.gd")

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
    var host_script := GDScript.new()
    host_script.source_code = "extends Node3D\nvar world_data := WorldData.new()\n"
    host_script.reload()
    var host := Node3D.new()
    host.set_script(host_script)
    root.add_child(host)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color("#9DB8D6")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#B8C4D6")
    e.ambient_light_energy = 0.6
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.fog_enabled = true
    e.fog_light_color = Color("#C9D6E6")
    e.fog_density = 0.004
    env.environment = e
    host.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -30, 0)
    sun.shadow_enabled = true
    host.add_child(sun)
    var b: Node3D = load("res://world/regions/r4_peak/region.tscn").instantiate()
    b.build(host, true)
    var cam := Camera3D.new()
    cam.fov = 40
    host.add_child(cam)
    for i in 10:
        await process_frame
    var shots := {
        "gate": [Vector3(42, 0, -200), Vector3(0, 13.8, 16.4)],
        "guardpost": [Vector3(33, 0, -211), Vector3(0, 13.8, 16.4)],
        "pass": [Vector3(4, 0, -229), Vector3(0, 13.8, 16.4)],
        "switchback": [Vector3(-40, 0, -250), Vector3(0, 13.8, 16.4)],
        "ruins": [Vector3(-28, 0, -266), Vector3(0, 13.8, 16.4)],
        "summit": [Vector3(6, 0, -293), Vector3(0, 13.8, 16.4)],
        "observatory_far": [Vector3(6, 0, -296), Vector3(10, 30, 60)],
        "overview": [Vector3(0, 0, -255), Vector3(0, 120, 95)],
    }
    for name: String in shots:
        var target: Vector3 = shots[name][0]
        target.y = L.height(Vector2(target.x, target.z))
        cam.global_position = target + shots[name][1]
        cam.look_at(target + Vector3.UP * 0.9, Vector3.UP)
        if name == "overview":
            cam.far = 600
        for i in 8:
            await process_frame
        root.get_viewport().get_texture().get_image().save_png(out.path_join("r4_%s.png" % name))
    print("[review_r4] done")
    quit()
