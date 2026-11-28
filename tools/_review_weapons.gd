extends SceneTree
## Minh hoạ đổi chất liệu vũ khí bằng bảng màu (CẦN cửa sổ).
const M := "res://assets/kaykit/weapons/models/"
const SHADER := preload("res://prototype/shaders/weapon_material.gdshader")
const TEX := preload("res://assets/kaykit/weapons/models/weapons_bits_texture.png")
const WEAPONS := ["sword_F", "sword_G", "axe_D", "hammer_D", "spear_B", "scythe", "staff_C", "staff_D", "wand_B", "bow_C_withString", "dagger_C", "shield_D"]
# [tên, metal, metal_str, grip, grip_str, gem, gem_str, glow]
const STYLES := [
    ["Gốc", Color.WHITE, 0.0, Color.WHITE, 0.0, Color.WHITE, 0.0, 0.0],
    ["Vàng ròng", Color("#F2C14E"), 1.0, Color("#5A2E1A"), 0.8, Color("#FF4B3A"), 1.0, 0.6],
    ["Hắc thạch (Ám)", Color("#3A3150"), 1.0, Color("#1B1424"), 0.9, Color("#B07CFF"), 1.0, 2.2],
    ["Băng (Thủy)", Color("#BFEFFF"), 1.0, Color("#E8F4FF"), 0.7, Color("#4FD8FF"), 1.0, 2.0],
    ["Hồng ngọc (Hỏa)", Color("#C9C2BA"), 0.6, Color("#4A1C12"), 0.8, Color("#FF6A2B"), 1.0, 2.4],
    ["Rêu cổ (Mộc)", Color("#8FA98A"), 0.9, Color("#3E5A2A"), 0.9, Color("#7CF2A8"), 1.0, 1.8],
]
func _initialize() -> void:
    _run.call_deferred()
func _mat(style: Array) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SHADER
    m.set_shader_parameter("albedo_texture", TEX)
    m.set_shader_parameter("metal_tint", style[1]); m.set_shader_parameter("metal_strength", style[2])
    m.set_shader_parameter("grip_tint", style[3]); m.set_shader_parameter("grip_strength", style[4])
    m.set_shader_parameter("gem_tint", style[5]); m.set_shader_parameter("gem_strength", style[6])
    m.set_shader_parameter("gem_glow", style[7])
    return m
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    var world := Node3D.new(); root.add_child(world)
    var env := WorldEnvironment.new(); env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#2B2A33")
    env.environment.ambient_light_color = Color("#C8C4D8"); env.environment.ambient_light_energy = 0.55
    env.environment.glow_enabled = true; env.environment.glow_intensity = 0.7
    world.add_child(env)
    var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -30, 0); world.add_child(sun)
    for r in STYLES.size():
        var style: Array = STYLES[r]
        var mat := _mat(style)
        var lab := Label3D.new(); lab.text = style[0]; lab.font_size = 44; lab.pixel_size = 0.004
        lab.position = Vector3(-7.6, 0.0, 0.0 - r * 1.25); lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; world.add_child(lab)
        for i in WEAPONS.size():
            var w := (load(M + WEAPONS[i] + ".gltf") as PackedScene).instantiate() as Node3D
            world.add_child(w)
            for mi in w.find_children("*", "MeshInstance3D", true, false):
                (mi as MeshInstance3D).material_override = mat
            var box := AABB(); var first := true
            for mi in w.find_children("*", "MeshInstance3D", true, false):
                var b: AABB = (mi as MeshInstance3D).get_aabb(); box = b if first else box.merge(b); first = false
            var s := 1.0 / maxf(box.size[box.get_longest_axis_index()], 0.01)
            w.scale = Vector3.ONE * s
            w.position = Vector3(-5.6 + i * 1.15, -box.get_center().y * s, -r * 1.25)
            if box.get_longest_axis_index() != 1:
                w.rotation_degrees = Vector3(0, 0, 90)
    var cam := Camera3D.new(); world.add_child(cam); cam.current = true; cam.fov = 40
    cam.position = Vector3(0.2, 9.0, 4.2); cam.look_at(Vector3(0.2, 0.0, -3.1), Vector3.UP)
    await create_timer(1.0).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("weapons.png"))
    quit()
