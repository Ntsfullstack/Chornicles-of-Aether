extends SceneTree
## So sánh nhân vật mới của gói KayKit EXTRA (CẦN cửa sổ).
const E := "res://assets/kaykit/adventurers_extra/"
const S := "res://assets/kaykit/skeletons_extra/"
const A := "res://assets/kaykit/adventurers/characters/"
const ROW1 := [
    ["Druid", E + "Druid.glb", ""], ["Druid alt A", E + "Druid.glb", E + "druid_texture_alt_A.png"],
    ["Druid alt B", E + "Druid.glb", E + "druid_texture_alt_B.png"], ["Druid alt C", E + "Druid.glb", E + "druid_texture_alt_C.png"],
    ["Engineer", E + "Engineer.glb", ""], ["Engineer alt A", E + "Engineer.glb", E + "engineer_texture_alt_A.png"],
    ["Engineer alt B", E + "Engineer.glb", E + "engineer_texture_alt_B.png"], ["Engineer alt C", E + "Engineer.glb", E + "engineer_texture_alt_C.png"],
]
const ROW2 := [
    ["Barbarian Large", E + "Barbarian_Large.glb", ""], ["Necromancer", S + "Necromancer.glb", ""],
    ["Skeleton Golem", S + "Skeleton_Golem.glb", ""],
    ["Knight alt A", A + "Knight.glb", E + "knight_texture_alt_A.png"], ["Mage alt B", A + "Mage.glb", E + "mage_texture_alt_B.png"],
    ["Ranger alt C", A + "Ranger.glb", E + "ranger_texture_alt_C.png"], ["Rogue alt A", A + "Rogue.glb", E + "rogue_texture_alt_A.png"],
    ["Barbarian alt B", A + "Barbarian.glb", E + "barbarian_texture_alt_B.png"],
]
func _initialize() -> void:
    _run.call_deferred()
func _row(world: Node3D, items: Array, z: float) -> void:
    var x := -float(items.size() - 1) * 1.6
    for it in items:
        var ch := KayKitCharacter.new()
        world.add_child(ch)
        ch.configure(it[1], it[2])
        ch.position = Vector3(x, 0, z)
        if ch.has_method("play"):
            ch.play("Idle_A")
        var lab := Label3D.new(); lab.text = it[0]; lab.font_size = 40; lab.pixel_size = 0.004
        lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lab.position = Vector3(x, -0.25, z + 0.9); world.add_child(lab)
        x += 3.2
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    var world := Node3D.new(); root.add_child(world)
    var env := WorldEnvironment.new(); env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#9DB4C8")
    env.environment.ambient_light_color = Color("#B0B4D0"); env.environment.ambient_light_energy = 0.6
    world.add_child(env)
    var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -25, 0); sun.shadow_enabled = true; world.add_child(sun)
    var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 20); ground.mesh = pm; world.add_child(ground)
    _row(world, ROW1, 0.0)
    _row(world, ROW2, 6.0)
    var cam := Camera3D.new(); world.add_child(cam); cam.current = true; cam.fov = 42
    for shot in [["row1", Vector3(0, 3.0, 13.5), Vector3(0, 1.0, 0)], ["row2", Vector3(0, 3.0, 19.5), Vector3(0, 1.0, 6)]]:
        cam.position = shot[1]; cam.look_at(shot[2], Vector3.UP)
        await create_timer(0.8).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join(shot[0] + ".png"))
    quit()
