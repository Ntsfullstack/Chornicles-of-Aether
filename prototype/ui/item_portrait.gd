class_name ItemPortrait
extends TextureRect

static var _portraits: Dictionary = {}


static func make(item: ItemData, pixels: int) -> ItemPortrait:
    var icon: ItemPortrait = ItemPortrait.new()
    icon.texture = item.icon()
    icon.custom_minimum_size = Vector2(pixels, pixels)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var source: ItemData = item
    if item.category == "fragment":
        source = ItemDB.get_item(item.id.trim_prefix("frag_"))
        var badge: Label = CozyTheme.label_style(Label.new(), 14, CozyTheme.CREAM, true, 5)
        badge.text = "Mảnh"
        badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.add_child(badge)
        badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        badge.offset_right = -3
    if icon.texture == null and source != null and not source.model_path.is_empty():
        icon.ready.connect(func(): icon._render(source), CONNECT_ONE_SHOT)
    return icon


func _render(item: ItemData) -> void:
    if _portraits.has(item.id):
        texture = _portraits[item.id]
        return
    if DisplayServer.get_name() == "headless":
        return
    var viewport: SubViewport = SubViewport.new()
    viewport.size = Vector2i(152, 152)
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(viewport)
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color("#FFF0DC")
    environment.environment.ambient_light_energy = 0.75
    viewport.add_child(environment)
    var light: DirectionalLight3D = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45, -38, 0)
    viewport.add_child(light)
    var camera: Camera3D = Camera3D.new()
    viewport.add_child(camera)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 1.6
    camera.position = Vector3(1.8, 1.25, 2.8) if item.recipe_id.is_empty() else Vector3(0.4, 0.18, 2.8)
    camera.look_at(Vector3.ZERO)
    camera.current = true
    var model: Node3D = ItemModels.model(item.model_path, 1.18, item.model_tint, false, 0.0)
    viewport.add_child(model)
    if not item.recipe_id.is_empty():
        model.rotation.z = -0.55
    texture = viewport.get_texture()
    await RenderingServer.frame_post_draw
    if is_queued_for_deletion():
        return
    var snapshot: Image = viewport.get_texture().get_image()
    if snapshot == null or snapshot.is_empty():
        viewport.queue_free()
        texture = null
        return
    var result: ImageTexture = ImageTexture.create_from_image(snapshot)
    _portraits[item.id] = result
    texture = result
    viewport.queue_free()
