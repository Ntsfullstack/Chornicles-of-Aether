extends SceneTree
## Chụp ảnh review bằng cửa sổ Godot.
## godot --path . --resolution 1920x1080 --script res://tools/_review_bestiary.gd -- <thu_muc>

const COLUMNS := 5
var _output: String

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Cần cửa sổ Godot và đối số thư mục ảnh.")
        quit(1)
        return
    _output = ProjectSettings.globalize_path(args[0]) if args[0].begins_with("res://") else args[0]
    if not _output.is_absolute_path():
        _output = OS.get_environment("PWD").path_join(_output)
    if DirAccess.make_dir_recursive_absolute(_output) != OK:
        push_error("Không tạo được thư mục ảnh " + _output)
        quit(1)
        return
    SaveSystem.enabled = false
    var display := _build_gallery()
    var camera := display.get_node("ReviewCamera") as Camera3D
    await create_timer(0.5).timeout
    var ok := await _shot("01_bestiary_toan_canh.png")
    camera.size = 18.0
    camera.position = Vector3(0, 5.5, 18)
    camera.look_at(Vector3(0, 1.25, 3.3))
    ok = await _shot("02_bestiary_can_canh.png") and ok
    display.queue_free()
    await process_frame
    ok = await _capture_camp() and ok
    quit(0 if ok else 1)

func _build_gallery() -> Node3D:
    var gallery := Node3D.new()
    root.add_child(gallery)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#28374A")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#E6EDFF")
    env.environment.ambient_light_energy = 0.85
    gallery.add_child(env)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-52, -35, 0)
    light.light_energy = 1.22
    light.shadow_enabled = true
    gallery.add_child(light)

    var floor := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(43, 45)
    floor.mesh = plane
    var floor_material := StandardMaterial3D.new()
    floor_material.albedo_color = Color("#56697B")
    floor.material_override = floor_material
    gallery.add_child(floor)

    var ids := EnemyDB.ids()
    for index in ids.size():
        var enemy := PrototypeEnemy.new()
        enemy.configure_archetype(ids[index], 1)
        var tier := floorf(float(index) / COLUMNS)
        enemy.position = Vector3((index % COLUMNS - 2) * 5.4, 0.05, (1.5 - tier) * 4.8)
        gallery.add_child(enemy)
        enemy.build_body()
        enemy.set_physics_process(false)
        enemy.visual.play("Idle_A")
        var caption := Label3D.new()
        var element := enemy.combat_element()
        caption.text = "%s\n%s" % [enemy.enemy_name, Elements.display_name(element)]
        caption.position.y = enemy.body_scale * 1.75 + 0.48
        caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        caption.font = CozyTheme.font(true, 800)
        caption.font_size = 55
        caption.outline_size = 12
        caption.pixel_size = 0.016
        caption.modulate = Elements.color(element).lightened(0.3)
        enemy.add_child(caption)

    var camera := Camera3D.new()
    camera.name = "ReviewCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 22
    camera.position = Vector3(0, 27, 22)
    gallery.add_child(camera)
    camera.look_at(Vector3(0, 0.8, 0))
    camera.make_current()
    return gallery

func _capture_camp() -> bool:
    var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    var player: PrototypePlayer = scene.player
    var enemies: Array[PrototypeEnemy] = []
    for enemy: PrototypeEnemy in scene.enemies:
        if enemy.archetype_id in ["bandit_axe", "bandit_archer", "cultist"]:
            enemies.append(enemy)
    if enemies.size() != 3:
        push_error("Không tìm thấy trại sơn tặc.")
        return false
    player.global_position = Vector3(-18, 0.5, -11.5)
    player.invulnerable_time = 10.0
    scene.set_process(false)
    var camera := Camera3D.new()
    camera.position = Vector3(-11.5, 8.6, -5.5)
    camera.fov = 49
    scene.add_child(camera)
    camera.look_at(Vector3(-18.2, 0.8, -14.4))
    camera.make_current()
    for enemy in enemies:
        enemy.awakened = true
    await create_timer(0.7).timeout
    enemies[0].take_damage(25, player.global_position)
    enemies[0].force_skill("combo_slash")
    enemies[1].force_skill("bandit_arrow")
    enemies[2].force_skill("support_pulse")
    await create_timer(0.42).timeout
    return await _shot("03_trai_son_tac_giao_chien.png")

func _shot(filename: String) -> bool:
    await RenderingServer.frame_post_draw
    var path := _output.path_join(filename)
    var image := root.get_texture().get_image()
    if image == null or image.save_png(path) != OK:
        push_error("Không lưu được " + path)
        return false
    print("[review_bestiary] ", path)
    return true
