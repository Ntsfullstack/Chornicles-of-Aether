extends SceneTree
## Chụp chân dung từng loài quái (archetype gốc, bỏ variant_of) → assets/ui/bestiary/<id>.png (256×256, nền trong).
## Cần cửa sổ: godot --path . --resolution 1280x720 --script res://tools/_render_bestiary_portraits.gd [-- id...]

const OUT := "res://assets/ui/bestiary/"
const SIZE := 256


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var viewport := SubViewport.new()
    viewport.size = Vector2i(SIZE, SIZE)
    viewport.transparent_bg = true
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_CLEAR_COLOR
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#B9B3C8")
    env.environment.ambient_light_energy = 0.9
    viewport.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, 35, 0)
    sun.light_energy = 1.25
    viewport.add_child(sun)
    var camera := Camera3D.new()
    camera.fov = 30.0
    viewport.add_child(camera)
    var count: int = 0
    var only: PackedStringArray = OS.get_cmdline_user_args()
    for id: String in EnemyDB.ids():
        if not only.is_empty() and not only.has(id):
            continue
        var definition: Dictionary = EnemyDB.get_def(id)
        if not str(definition.get("variant_of", "")).is_empty():
            continue
        var enemy := PrototypeEnemy.new()
        enemy.configure_archetype(id, 10)
        viewport.add_child(enemy)
        enemy.build_body()
        enemy.set_physics_process(false)
        enemy.set_process(false)
        for node: Node in enemy.find_children("*", "", true, false):
            if node is Label3D or node is Sprite3D or node is GPUParticles3D or node is CPUParticles3D or node is Decal:
                (node as Node3D).visible = false
        if enemy.visual != null and enemy.visual.has_method("play"):
            enemy.visual.play("Skeletons_Idle" if enemy._is_bone() else "Idle_A", 0.0)
        for frame: int in 8:
            await process_frame
        var box := AABB()
        var first: bool = true
        for node: Node in enemy.find_children("*", "MeshInstance3D", true, false):
            var mesh := node as MeshInstance3D
            if not mesh.is_visible_in_tree() or mesh.mesh == null:
                continue
            var world: AABB = mesh.global_transform * mesh.get_aabb()
            box = world if first else box.merge(world)
            first = false
        if first:
            enemy.queue_free()
            continue
        var center: Vector3 = box.get_center()
        var radius: float = maxf(box.size.y * 0.62, maxf(box.size.x, box.size.z) * 0.6)
        var distance: float = radius / tan(deg_to_rad(camera.fov * 0.5)) * 1.12
        # Mô hình quái quay 180° (mặt hướng −Z): đặt máy ảnh phía trước, lệch 28°.
        camera.global_position = center + Vector3(0.0, radius * 0.25, -distance).rotated(Vector3.UP, deg_to_rad(28.0))
        camera.look_at(center, Vector3.UP)
        for frame: int in 3:
            await process_frame
        await RenderingServer.frame_post_draw
        var image: Image = viewport.get_texture().get_image()
        image.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
        count += 1
        enemy.queue_free()
        await process_frame
    print("[portraits] %d" % count)
    quit()
