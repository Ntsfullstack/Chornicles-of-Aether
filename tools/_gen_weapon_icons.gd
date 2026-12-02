extends SceneTree
## Sinh icon thật cho mọi vũ khí từ model 3D (CẦN cửa sổ):
##   godot --path . --resolution 640x640 --script res://tools/_gen_weapon_icons.gd
## Ghi assets/weapons/icons/<recipe_id>.png, rồi chạy `godot --headless --path . --import`.

const OUT: String = "res://assets/weapons/icons/"
const SIZE: int = 256


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var viewport: SubViewport = SubViewport.new()
    viewport.size = Vector2i(SIZE, SIZE)
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color("#FFF0DC")
    environment.environment.ambient_light_energy = 0.55
    viewport.add_child(environment)
    var light: DirectionalLight3D = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-40, -30, 0)
    light.light_energy = 0.9
    viewport.add_child(light)
    var rim: DirectionalLight3D = DirectionalLight3D.new()
    rim.rotation_degrees = Vector3(-20, 150, 0)
    rim.light_energy = 0.45
    viewport.add_child(rim)
    var camera: Camera3D = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 2.35
    camera.position = Vector3(0.0, 0.0, 5.0)
    viewport.add_child(camera)
    camera.current = true
    var count: int = 0
    for recipe: Dictionary in WeaponForge.recipes():
        var data: Dictionary = recipe.duplicate()
        data["rarity"] = "UR" if recipe.get("signature", false) else "R"
        data["material"] = str(recipe.get("material", "iron"))
        data["element"] = str(recipe.get("element", "none"))
        var model: Node3D = WeaponForge.build(data)
        if model.get_child_count() == 0:
            print("[icons] skip ", recipe.get("id"))
            model.free()
            continue
        var pivot: Node3D = Node3D.new()
        viewport.add_child(pivot)
        pivot.add_child(model)
        var mesh: MeshInstance3D = model.get_child(0) as MeshInstance3D
        var box: AABB = mesh.transform * mesh.get_aabb()
        var axis: int = box.get_longest_axis_index()
        # Dựng trục dài theo chiều dọc, rồi nghiêng chéo kiểu icon túi đồ.
        if axis == Vector3.AXIS_X:
            model.rotation.z = PI * 0.5
        elif axis == Vector3.AXIS_Z:
            model.rotation.x = PI * 0.5
        var fit: float = 2.05 if str(recipe.get("class", "")) not in ["one_hand_shield"] else 1.6
        model.scale = Vector3.ONE * (fit / box.size[axis])
        model.position = -(model.basis * box.get_center())
        pivot.rotation = Vector3(0.25, 0.35, -0.72 if not recipe.get("shield", false) else 0.0)
        await process_frame
        await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        var image: Image = viewport.get_texture().get_image()
        image.save_png(OUT + str(recipe["id"]) + ".png")
        pivot.free()
        count += 1
    print("[icons] wrote %d icons" % count)
    quit(0)
