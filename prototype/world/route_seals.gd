extends Node3D
## Lộ trình theo cấp: bịt hai lối cũ của Rừng Lam Vụ (Lv 1–8) sang Đầm Lầy (tây) và Đỉnh Tinh Tú (bắc).
## Đầm Lầy giờ đi bằng đò từ Bến Hải Phong; Đỉnh Tinh Tú qua đèo tây Rừng Nấm. Tường vô hình dọc hai mép
## rừng, vách sương độc ở cửa Đầm Lầy cũ, đá lở ở đèo cũ, biển chỉ đường. Thêm bến đò ở Đầm Lầy.

const R1_BOUNDS := Rect2(-80, -195, 160, 160)
const R3Layout = preload("res://prototype/world/regions/r3_layout.gd")
const R4Layout = preload("res://prototype/world/regions/r4_layout.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")
const CLIFFS: Array[String] = ["res://assets/custom/environment/village/cliff_moss_tall_a.glb",
    "res://assets/custom/environment/village/cliff_moss_tall_b.glb"]
const ROCK := "res://assets/lowpoly_packs/RocksPack/split/rock_big_b_gray_2.tscn"
const BOAT := "res://assets/kaykit/hexagon_extra/boat.gltf"

var landing_marker: Node3D


func build(world: WorldData) -> void:
    name = "RouteSeals"
    var b: Rect2 = R1_BOUNDS
    _wall("SealForestWest", Vector3(b.position.x + 0.4, 30, b.position.y + b.size.y * 0.5), Vector3(3.5, 90, b.size.y))
    _wall("SealForestNorth", Vector3(b.get_center().x, 30, b.position.y - 0.6), Vector3(b.size.x, 90, 1.5))
    # Cửa Đầm Lầy cũ: vách sương độc.
    var swamp_gate: Vector3 = world.poi_position("swamp_gate")
    var seam := Vector2(-80.0, swamp_gate.z)
    _mist(Vector3(seam.x - 1.5, R3Layout.height(seam), seam.y), 18.0)
    _sign(Vector3(seam.x + 4.0, R3Layout.height(seam), seam.y + 4.0),
        "Sương Độc\nĐầm Lầy chỉ tới được bằng đò\ntừ Bến Hải Phong")
    # Hai mảnh địa hình Rừng/Đầm Lầy không khớp độ cao ở x = -80: vách đá che mép cắt, thấy rõ nhất từ bến đò.
    _cliffs("CliffSwampEast", Vector3(-79.6, -1.5, -196.0), Vector3(-79.6, -1.5, -4.0), 25, 1.35, Color(0.72, 0.76, 0.72), -PI * 0.5)
    # Đèo Đỉnh núi cũ: đá lở chắn ngang.
    var peak_gate: Vector3 = world.poi_position("peak_gate")
    var pass_at := Vector2(peak_gate.x, -195.0)
    _rockslide(pass_at, R4Layout.height(pass_at))
    _sign(Vector3(pass_at.x - 4.0, R4Layout.height(pass_at + Vector2(0, 5)), pass_at.y + 5.0),
        "Đèo Sạt Lở\nĐường lên Đỉnh Tinh Tú\nđi qua Rừng Nấm Phát Quang" if Release.region("r4_peak")
            else "Đèo Sạt Lở\nĐất đá lấp kín lối lên núi")
    # Bến đò Đầm Lầy + biển cấp ở hai lối vào mới.
    var landing: Vector3 = world.poi_position("swamp_landing")
    var land2 := Vector2(landing.x, landing.z)
    landing.y = R3Layout.height(land2)
    _sign(landing + Vector3(2.5, 0, -1.5), "Đầm Lầy Sương Mực\nVùng cấp 22–32")
    var boat: Node3D = _model(BOAT)
    if boat != null:
        boat.name = "SwampBoat"
        boat.scale = Vector3.ONE * 4.0
        boat.position = Vector3(landing.x, R3Layout.WATER_Y - 0.05, landing.z - 7.5)
        boat.rotation.y = PI * 0.5
        add_child(boat)
    landing_marker = Node3D.new()
    landing_marker.name = "SwampFerryMarker"
    landing_marker.position = landing + Vector3(0, 0, -3.0)
    add_child(landing_marker)
    _seal_unreleased(world)
    var west: Vector3 = world.poi_position("peak_west_gate")
    var west2 := Vector2(west.x, west.z)
    _sign(Vector3(west.x + 3.0, R4Layout.height(west2 + Vector2(3, 4)), west.z + 4.0), "Đỉnh Tinh Tú\nVùng cấp 42–50")


## Vùng đã có trong bản này giáp vùng chưa có: tường vô hình dọc ranh giới, cảnh chắn ở lối đi và biển báo.
func _seal_unreleased(world: WorldData) -> void:
    if Release.region("r3_swamp") and not Release.region("r8_mushroom"):
        var gate: Vector3 = world.poi_position("mushroom_gate")
        var seam := Vector2(gate.x, -145.0)
        _cliffs("CliffSwampNorth", Vector3(-238, -3.5, -151.0), Vector3(-82, -3.5, -151.0), 9, 2.9, Color(0.5, 0.54, 0.52))
        _wall("SealSwampNorth", Vector3(-150, 30, -144.4), Vector3(140, 90, 1.5))
        _rockslide(seam, R3Layout.height(seam + Vector2(0, 2)))
        _sign(Vector3(seam.x + 4.0, R3Layout.height(seam + Vector2(4, 6)), seam.y + 6.0),
            "Đường Bắc Sạt Lở\nĐất đá lấp kín lối đi,\ndân làng đang dọn dần")
    if not Release.region("r4_peak"):
        _cliffs("CliffForestNorth", Vector3(20, 2.0, -201.0), Vector3(64, 2.0, -201.0), 3, 2.8, Color(0.9, 0.9, 0.9))
    if Release.region("r4_peak") and not Release.region("r9_snowfield"):
        _cliffs("CliffPeakEast", Vector3(87, 4.0, -310), Vector3(87, 4.0, -200), 7, 2.7, Color(0.9, 0.9, 0.9), -PI * 0.5)
        var pass_at: Vector3 = world.poi_position("snow_gate")
        _wall("SealPeakEast", Vector3(79.4, 60, -255), Vector3(1.5, 160, 120))
        _sign(Vector3(76.0, R4Layout.height(Vector2(76, pass_at.z)), pass_at.z), "Đèo Gió Bấc\nBão tuyết phủ kín, chưa qua được")


## Dãy vách đá rêu (mẫu của làng, MultiMesh) che khoảng trống phía sau ranh giới vùng chưa dựng.
func _cliffs(node_name: String, from: Vector3, to: Vector3, count: int, size: float, tint: Color, yaw: float = 0.0) -> void:
    # Màu + AO của vách nằm trong vertex color: cùng shader với vách viền làng.
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://world/shared/vegetation.gdshader")
    mat.set_shader_parameter("wind", 0.0)
    mat.set_shader_parameter("use_vertex_color", true)
    mat.set_shader_parameter("sun_wrap", 0.35)
    mat.set_shader_parameter("color", tint)
    for k: int in CLIFFS.size():
        var model: Node3D = _model(CLIFFS[k])
        if model == null:
            return
        var source: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = source.mesh
        multi.instance_count = (count + 1 - k) / 2
        for i: int in multi.instance_count:
            var index: int = i * 2 + k
            var turn := Basis(Vector3.UP, yaw + sin(index * 2.4) * 0.16)
            multi.set_instance_transform(i, Transform3D(turn.scaled(Vector3(size, size * (1.0 + 0.16 * sin(index * 1.7)), size)),
                from.lerp(to, float(index) / float(count - 1))))
        var row := MultiMeshInstance3D.new()
        row.name = "%s_%d" % [node_name, k]
        row.multimesh = multi
        row.material_override = mat
        add_child(row)
        model.free()


func _wall(node_name: String, at: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = at
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)


func _model(path: String) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var scene: PackedScene = load(path)
    return scene.instantiate() as Node3D


## Vách sương: vài tấm sương mờ dựng đứng (billboard theo trục Y) + hạt bụi độc trôi chậm.
func _mist(at: Vector3, width: float) -> void:
    var mat := StandardMaterial3D.new()
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
    mat.albedo_texture = _soft_texture()
    mat.albedo_color = Color(0.42, 0.72, 0.38, 0.32)
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.disable_receive_shadows = true
    for i in 7:
        var quad := MeshInstance3D.new()
        var mesh := QuadMesh.new()
        mesh.size = Vector2(7.0, 5.0)
        quad.mesh = mesh
        quad.material_override = mat
        quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        quad.position = at + Vector3(randf_range(-1.5, 1.5), 2.2 + randf_range(-0.4, 0.6), (i - 3) * width / 7.0)
        add_child(quad)
    var particles := GPUParticles3D.new()
    particles.name = "PoisonMist"
    particles.amount = 40
    particles.lifetime = 6.0
    particles.position = at + Vector3.UP * 1.5
    particles.visibility_aabb = AABB(Vector3(-6, -3, -width * 0.6), Vector3(12, 10, width * 1.2))
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(2.0, 1.0, width * 0.5)
    process.direction = Vector3(0.3, 1, 0)
    process.initial_velocity_min = 0.2
    process.initial_velocity_max = 0.5
    process.gravity = Vector3.ZERO
    process.scale_min = 1.5
    process.scale_max = 3.0
    particles.process_material = process
    var puff := QuadMesh.new()
    puff.size = Vector2(1.6, 1.6)
    var puff_mat: StandardMaterial3D = mat.duplicate()
    puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    puff_mat.albedo_color = Color(0.6, 0.8, 0.5, 0.35)
    puff.material = puff_mat
    particles.draw_pass_1 = puff
    add_child(particles)


func _soft_texture() -> GradientTexture2D:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
    var texture := GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(0.5, 0.0)
    texture.width = 64
    texture.height = 64
    return texture


func _rockslide(center: Vector2, y: float) -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#6F6A64")
    mat.roughness = 0.95
    for i in 13:
        var rock: Node3D = _model(ROCK)
        if rock == null:
            return
        var meshes: Array[Node] = rock.find_children("*", "MeshInstance3D", true, false)
        var box := AABB()
        for k: int in meshes.size():
            var mesh_node: MeshInstance3D = meshes[k]
            var part: AABB = mesh_node.mesh.get_aabb() if mesh_node.mesh != null else AABB()
            box = part if k == 0 else box.merge(part)
            mesh_node.material_override = mat
        var target: float = randf_range(2.6, 4.2)
        var factor: float = target / maxf(0.05, box.size.y)
        var at := center + Vector2((i - 6) * 1.9 + randf_range(-0.4, 0.4), randf_range(-1.2, 1.2))
        rock.scale = Vector3.ONE * factor
        rock.rotation.y = randf() * TAU
        rock.position = Vector3(at.x, y - 0.5 - box.position.y * factor, at.y)
        add_child(rock)


func _sign(at: Vector3, caption: String) -> void:
    var post := Node3D.new()
    post.position = at
    add_child(post)
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color("#6B4A2E")
    var pole := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.08
    cyl.bottom_radius = 0.08
    cyl.height = 2.2
    pole.mesh = cyl
    pole.material_override = wood
    pole.position.y = 1.1
    post.add_child(pole)
    var plank := MeshInstance3D.new()
    var board := BoxMesh.new()
    board.size = Vector3(1.6, 0.6, 0.08)
    plank.mesh = board
    var plank_mat := StandardMaterial3D.new()
    plank_mat.albedo_color = Color("#8C6A44")
    plank.material_override = plank_mat
    plank.position.y = 1.9
    post.add_child(plank)
    var label := Label3D.new()
    label.text = caption
    label.position.y = 2.9
    label.font_size = 26
    label.modulate = CozyTheme.CREAM
    label.outline_size = 8
    label.outline_modulate = CozyTheme.OUTLINE
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.visibility_range_end = 30.0
    post.add_child(label)
