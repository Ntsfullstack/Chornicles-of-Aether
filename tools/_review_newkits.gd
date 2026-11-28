extends SceneTree
## Xếp hàng nhân vật KayKit cạnh kit Quaternius mới để so style (CẦN cửa sổ).
const MODELS := [
    ["KayKit Rogue", "res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb"],
    ["KayKit Skeleton", "res://assets/kaykit/skeletons/characters/Skeleton_Warrior.glb"],
    ["Imp", "res://assets/quaternius/bestiary/Imp.glb"],
    ["Puglin", "res://assets/quaternius/bestiary/Puglin.glb"],
    ["Orc Male", "res://assets/quaternius/fantasy_races/Orc_Male.glb"],
    ["Elf Female", "res://assets/quaternius/fantasy_races/Elf_Female.glb"],
    ["Peasant", "res://assets/quaternius/outfits_fantasy/Outfits/Male_Peasant.gltf"],
    ["Ranger", "res://assets/quaternius/outfits_fantasy/Outfits/Female_Ranger.gltf"],
    ["Wolf", "res://assets/quaternius/animals/Wolf.gltf"],
    ["Stag", "res://assets/quaternius/animals/Stag.gltf"],
]
func _initialize() -> void:
    _run.call_deferred()
func _aabb(n: Node3D) -> AABB:
    var box := AABB(); var first := true
    for m in n.find_children("*", "MeshInstance3D", true, false):
        var mi := m as MeshInstance3D
        var b: AABB = mi.global_transform * mi.get_aabb()
        box = b if first else box.merge(b); first = false
    return box
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    var world := Node3D.new(); root.add_child(world)
    var env := WorldEnvironment.new(); env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#8FA9C2")
    env.environment.ambient_light_color = Color("#8C91B8"); env.environment.ambient_light_energy = 0.5
    world.add_child(env)
    var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); sun.shadow_enabled = true; world.add_child(sun)
    var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 10); ground.mesh = pm; world.add_child(ground)
    var x := -MODELS.size() * 1.25
    for entry in MODELS:
        var packed := load(entry[1]) as PackedScene
        if packed == null:
            print("[kits] missing ", entry[1]); continue
        var n := packed.instantiate() as Node3D
        world.add_child(n)
        if OS.get_environment("TOON") == "1" and not str(entry[0]).begins_with("KayKit"):
            KayKitCharacter.apply_toon(n, null, true, 0.012)
            for sk in n.find_children("*", "Skeleton3D", true, false):
                var skel := sk as Skeleton3D
                for name in ["Head", "head", "DEF-head", "mixamorig:Head"]:
                    var b := skel.find_bone(name)
                    if b >= 0:
                        skel.set_bone_pose_scale(b, Vector3.ONE * 1.55)
        if str(entry[0]) in ["Wolf", "Stag"]:
            n.scale = Vector3.ONE * 0.35
        var box := _aabb(n)
        print("[kits] ", entry[0], " size=", box.size, " meshes=", n.find_children("*", "MeshInstance3D", true, false).size(), " anims=", (n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_list().size() if not n.find_children("*", "AnimationPlayer", true, false).is_empty() else 0)
        n.position = Vector3(x, 0, 0)
        x += 2.5
        var lab := Label3D.new(); lab.text = entry[0]; lab.font_size = 48; lab.pixel_size = 0.004; lab.position = Vector3(n.position.x, -0.3, 1.2); lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; world.add_child(lab)
    var cam := Camera3D.new(); world.add_child(cam); cam.current = true
    cam.position = Vector3(0, 3.2, 14); cam.look_at(Vector3(0, 1.0, 0), Vector3.UP); cam.fov = 50
    await create_timer(1.0).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("lineup.png"))
    cam.position = Vector3(-6, 2.0, 6); cam.look_at(Vector3(-6, 1.0, 0), Vector3.UP)
    await create_timer(0.3).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("lineup_left.png"))
    cam.position = Vector3(4, 2.0, 6); cam.look_at(Vector3(4, 1.0, 0), Vector3.UP)
    await create_timer(0.3).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("lineup_right.png"))
    quit()
