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
    world.free()
    await _review_forge(out)
    await _review_rpg_hands(out)
    quit()


func _review_forge(out: String) -> void:
    var stage: Node3D = Node3D.new()
    root.add_child(stage)
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_COLOR
    environment.environment.background_color = Color("#2B2A33")
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color("#E6D4CC")
    environment.environment.ambient_light_energy = 0.75
    stage.add_child(environment)
    var sun: DirectionalLight3D = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -30, 0)
    stage.add_child(sun)
    var camera: Camera3D = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    stage.add_child(camera)
    camera.current = true
    var grid: Node3D = Node3D.new()
    stage.add_child(grid)
    var samples: Dictionary = {}
    var recipes: Array[Dictionary] = WeaponForge.recipes().filter(func(entry: Dictionary) -> bool: return WeaponForge.tier_for_recipe(entry) == 0)
    for i in recipes.size():
        var data: Dictionary = recipes[i].duplicate()
        data["rarity"] = "SSR"
        var weapon: Node3D = WeaponForge.build(data)
        var mesh: MeshInstance3D = weapon.get_child(0) as MeshInstance3D
        var box: AABB = mesh.transform * mesh.get_aabb()
        var axis: int = box.get_longest_axis_index()
        if axis == Vector3.AXIS_X:
            weapon.rotation.z = PI * 0.5
        elif axis == Vector3.AXIS_Z:
            weapon.rotation.x = PI * 0.5
        weapon.scale = Vector3.ONE * 1.05 / box.size[axis]
        var cell: Vector3 = Vector3((i % 8 - 3.5) * 2.0, (2.0 - float(i / 8)) * 1.61, 0.0)
        grid.add_child(weapon)
        weapon.position = cell - weapon.basis * box.get_center()
        _add_label(grid, str(data["name"]), cell + Vector3.DOWN * 0.62, 0.0028)
        var weapon_class: String = str(data["class"])
        if not samples.has(weapon_class) or data["id"] == "round_shield":
            samples[weapon_class] = data
    camera.size = 17.1
    camera.position = Vector3(0, 0, 13)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("weapon_recipes.png"))
    grid.free()
    var index: int = 0
    for weapon_class: String in samples:
        var data: Dictionary = samples[weapon_class]
        var character_id: String = str(WeaponTypes.profile(weapon_class)["classes"][0])
        var profile: Dictionary = CharacterDB.get_def(character_id)
        var character: KayKitCharacter = KayKitCharacter.new()
        stage.add_child(character)
        character.configure(str(profile["model"]), str(profile["texture"]))
        var item: ItemData = ItemDB.get_item(str(data["id"]) + "_ssr")
        character.equip_forged_weapon(WeaponForge.for_entry({"item": item}), item.hold_scale)
        var pos: Vector3 = Vector3((index % 6 - 2.5) * 2.2, 2.25 if index < 6 else -0.5, 0.0)
        character.position = pos
        character.rotation.y = -0.75 if weapon_class in ["polearm", "dagger"] else 0.32
        var clip: String = PrototypePlayer.attack_animation(weapon_class, 1)
        if weapon_class == "one_hand_shield":
            clip = "Melee_Block_Attack"
        character.play(clip, 0.0)
        character.animation_player.advance(0.32)
        character.animation_player.pause()
        _add_label(stage, str(WeaponTypes.profile(weapon_class)["name"]), pos + Vector3.DOWN * 0.26, 0.004)
        index += 1
    camera.size = 14.1
    camera.position = Vector3(0, 1.55, 13)
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("weapon_classes.png"))
    stage.free()


func _review_rpg_hands(out: String) -> void:
    var stage: Node3D = Node3D.new()
    root.add_child(stage)
    var env: WorldEnvironment = WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#2B2A33")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#F1E2DA")
    env.environment.ambient_light_energy = 0.8
    stage.add_child(env)
    var light: DirectionalLight3D = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-42, -30, 0)
    stage.add_child(light)
    var camera: Camera3D = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    stage.add_child(camera)
    camera.current = true
    camera.size = maxf(8.5, 17.0 / (float(root.size.x) / root.size.y))
    camera.position = Vector3(0, 3.4, 18)
    var families: Array[String] = ["axe", "dagger", "hammer", "long_sword", "mace", "sabre", "short_sword", "spear", "pickaxe", "shovel"]
    for tier: int in range(1, 8):
        var models: Node3D = Node3D.new()
        stage.add_child(models)
        for i: int in families.size():
            var item: ItemData = ItemDB.get_item("rpg_%s_%02d" % [families[i], tier])
            var actor: KayKitCharacter = KayKitCharacter.new()
            models.add_child(actor)
            var character: String = str(WeaponTypes.profile(item.weapon_class)["classes"][0])
            var profile: Dictionary = CharacterDB.get_def(character)
            actor.configure(profile.model, profile.texture, "tools")
            actor.position = Vector3((i % 5 - 2) * 3.05, 3.5 if i < 5 else 0.0, 0)
            actor.rotation.y = -0.55
            var clip: String = PrototypePlayer.attack_animation(item.weapon_class, 1)
            if item.category == "tool":
                ItemModels.hold(actor, item.id)
                clip = "Digging" if families[i] == "shovel" else "Pickaxing"
            else:
                actor.equip_forged_weapon(WeaponForge.for_entry({"item": item}), item.hold_scale)
            actor.play(clip, 0.0)
            actor.animation_player.advance(0.32)
            actor.animation_player.pause()
            _add_label(models, item.item_name, actor.position + Vector3.DOWN * 0.3, 0.005)
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("rpg_hands_%02d.png" % tier))
        models.free()
    stage.free()


func _add_label(parent: Node3D, title: String, at: Vector3, pixel_size: float) -> void:
    var label: Label3D = Label3D.new()
    label.text = title
    label.font = preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
    label.font_size = 29
    label.pixel_size = pixel_size
    label.position = at
    parent.add_child(label)
