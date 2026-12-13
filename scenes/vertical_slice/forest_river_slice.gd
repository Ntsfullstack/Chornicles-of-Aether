extends Node3D
## Vertical Slice: Rừng Lam Vụ — Bờ Suối, Cầu Gỗ & Bãi Đá Tinh Thể
## Mục tiêu: Nâng cấp chất lượng môi trường từ Cute Low-poly lên Polished Stylized Fantasy 3D
## giữ nguyên nhân vật Chibi, góc camera, bảng màu fantasy và ngân sách mobile.

const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const DECK_TILE := "res://assets/kaykit/dungeon/models/floor_wood_large.gltf"
const LOG_A := "res://assets/kaykit/resources/models/Wood_Log_A.gltf"
const LOG_B := "res://assets/kaykit/resources/models/Wood_Log_B.gltf"
const LANTERN := "res://assets/kaykit/halloween/models/post_lantern.gltf"
const CUSTOM_ENV := "res://assets/custom/environment/"

const GROUND_SHADER := preload("res://world/shared/ground.gdshader")
const VEG_SHADER := preload("res://world/shared/vegetation.gdshader")
const SKY_SHADER := preload("res://world/shared/stylized_sky.gdshader")

const SLICE_SIZE := 64.0
const GRID_RES := 64

var _player: Node3D
var _player_anim: AnimationPlayer
var _camera: Camera3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
    _rng.seed = 20261213
    _setup_environment()
    _build_terrain()
    _build_water()
    _build_bridge()
    _build_crystal_landmark()
    _build_blender_props()
    _build_vegetation_and_rocks()
    _build_fireflies()
    _build_player()
    _setup_camera()


func _build_blender_props() -> void:
    # Biển chỉ đường gỗ thủ công (Blender 5.3) tại ngã rẽ phía đông cầu
    _add_piece_mm(CUSTOM_ENV + "wooden_signpost.glb", [
        Transform3D(Basis(Vector3.UP, 0.35), Vector3(4.2, _height_at(4.2, -2.1), -2.1)),
    ], "Signposts")
    # Thân cây đổ rêu phong + nấm rừng (Blender 5.3, gộp MultiMesh)
    var log_tfs: Array = []
    for spec: Array in [
        [Vector3(-8.2, 0.0, -4.4), 0.45, 1.05],
        [Vector3(6.8, 0.0, 5.2), -0.65, 0.95],
        [Vector3(17.0, 0.0, -2.8), 1.15, 1.0],
    ]:
        var p: Vector3 = spec[0]
        p.y = _height_at(p.x, p.z) - 0.03
        log_tfs.append(Transform3D(Basis(Vector3.UP, float(spec[1])).scaled(Vector3.ONE * float(spec[2])), p))
    _add_piece_mm(CUSTOM_ENV + "fallen_log_moss.glb", log_tfs, "FallenLogs")
    # Gốc cây rêu phong (Blender 5.3, gộp MultiMesh)
    var stump_tfs: Array = []
    for spec: Array in [
        [Vector3(-7.4, 0.0, 4.4), 0.2, 1.05],
        [Vector3(8.5, 0.0, -12.0), 1.8, 1.1],
        [Vector3(11.0, 0.0, 6.2), 2.9, 0.95],
    ]:
        var p: Vector3 = spec[0]
        p.y = _height_at(p.x, p.z) - 0.03
        stump_tfs.append(Transform3D(Basis(Vector3.UP, float(spec[1])).scaled(Vector3.ONE * float(spec[2])), p))
    _add_piece_mm(CUSTOM_ENV + "mossy_stump.glb", stump_tfs, "MossyStumps")
    # Cụm lá súng & hoa sen nổi trên mặt suối (Blender 5.3, gộp MultiMesh, tắt shadow)
    var lily_tfs: Array = []
    for spec: Array in [
        [-7.5, -0.8, 0.4, 1.1],
        [-12.0, 0.9, 1.7, 0.95],
        [-16.5, -0.5, 2.8, 1.15],
        [6.2, 0.7, 0.9, 1.05],
        [10.8, -0.9, 2.2, 1.1],
        [15.2, 0.5, 4.1, 0.92],
    ]:
        var z := float(spec[0])
        var x := _stream_center_x(z) + float(spec[1])
        lily_tfs.append(Transform3D(Basis(Vector3.UP, float(spec[2])).scaled(Vector3.ONE * float(spec[3])), Vector3(x, -0.22, z)))
    _add_piece_mm(CUSTOM_ENV + "lily_pad_cluster.glb", lily_tfs, "LilyPads", false)


func _process(delta: float) -> void:
    if _player == null or _camera == null:
        return
    var move := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
    )
    if move.length() > 0.05:
        var dir := Vector3(move.x, 0.0, move.y).normalized()
        _player.position += dir * 6.2 * delta
        _player.position.x = clampf(_player.position.x, -26.0, 26.0)
        _player.position.z = clampf(_player.position.z, -26.0, 26.0)
        _player.position.y = _surface_height(_player.position.x, _player.position.z)
        _player.look_at(_player.position + dir, Vector3.UP)
        if _player_anim != null and _player_anim.has_animation("Running_A"):
            if _player_anim.current_animation != "Running_A":
                _player_anim.play("Running_A")
    elif _player_anim != null and _player_anim.has_animation("Idle"):
        if _player_anim.current_animation != "Idle":
            _player_anim.play("Idle")
    _camera.global_position = _player.global_position + Vector3(0.0, 13.8, 16.4)
    _camera.look_at(_player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
    RenderingServer.global_shader_parameter_set("occlusion_target", _player.global_position + Vector3(0.0, 1.1, 0.0))


func _setup_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ShaderMaterial.new()
    sky_mat.shader = SKY_SHADER
    sky_mat.set_shader_parameter("top_color", Color("#5B8FE0"))
    sky_mat.set_shader_parameter("horizon_color", Color("#DDF0FA"))
    sky_mat.set_shader_parameter("cloud_color", Color("#FFFDF8"))
    sky.sky_material = sky_mat
    sky.radiance_size = Sky.RADIANCE_SIZE_256
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#8BA8D6")
    env.ambient_light_energy = 0.36
    env.fog_enabled = true
    env.fog_mode = Environment.FOG_MODE_DEPTH
    env.fog_light_color = Color("#86A8CE")
    env.fog_density = 0.42
    env.fog_depth_begin = 38.0
    env.fog_depth_end = 115.0
    env.fog_depth_curve = 1.5
    env.fog_sky_affect = 0.35
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 0.96
    env.glow_enabled = false
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.07
    env.adjustment_saturation = 1.04
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
    sun.light_color = Color("#FFF0D2")
    sun.light_energy = 1.12
    sun.shadow_enabled = true
    sun.shadow_blur = 1.8
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_max_distance = 52.0
    sun.shadow_bias = 0.03
    sun.shadow_normal_bias = 1.1
    add_child(sun)


func _stream_center_x(z: float) -> float:
    return sin(z * 0.09) * 3.2 - 1.5


func _path_center_z(x: float) -> float:
    return sin(x * 0.11) * 1.8


func _height_at(x: float, z: float) -> float:
    var sx := _stream_center_x(z)
    var dist_stream := absf(x - sx)
    var stream_carve := (1.0 - smoothstep(1.6, 5.2, dist_stream)) * -0.92
    var hill_nw := smoothstep(14.0, 32.0, length_v2(x + 18.0, z + 18.0)) * 0.0
    var edge_hills := smoothstep(18.0, 32.0, maxf(absf(x), absf(z))) * (1.2 + 0.6 * sin(x * 0.17) * cos(z * 0.19))
    var rolling := (sin(x * 0.14 + 0.5) * cos(z * 0.13) * 0.45 + sin((x + z) * 0.08) * 0.35)
    var path_flatten := 1.0 - smoothstep(1.8, 4.2, absf(z - _path_center_z(x)))
    var clearing_flatten := 1.0 - smoothstep(4.5, 9.0, length_v2(x - 13.0, z + 8.0))
    var flat_mask := maxf(path_flatten, clearing_flatten)
    var h := (rolling * (1.0 - flat_mask * 0.8) + edge_hills * (1.0 - path_flatten * 0.7) + hill_nw)
    # Đường đất + bãi đá luôn cao hơn mặt nước (-0.32) để nước không tràn ra ngoài lòng suối
    var bank_lift := smoothstep(2.2, 5.2, dist_stream) * 0.28
    return maxf(h, -0.22) * (1.0 - (1.0 - smoothstep(1.6, 5.2, dist_stream))) + stream_carve + bank_lift


func _surface_height(x: float, z: float) -> float:
    if absf(x - _stream_center_x(z)) <= 3.6 and absf(z - _path_center_z(0.0)) <= 2.3:
        return 0.06
    return maxf(_height_at(x, z), -0.32)


func length_v2(x: float, y: float) -> float:
    return sqrt(x * x + y * y)


func _build_terrain() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := SLICE_SIZE * 0.5
    var step := SLICE_SIZE / float(GRID_RES)
    var verts: Array[Vector3] = []
    var uvs: Array[Vector2] = []
    for gz in GRID_RES + 1:
        for gx in GRID_RES + 1:
            var x := -half + float(gx) * step
            var z := -half + float(gz) * step
            verts.append(Vector3(x, _height_at(x, z), z))
            uvs.append(Vector2(float(gx) / float(GRID_RES), float(gz) / float(GRID_RES)))
    var row := GRID_RES + 1
    for gz in GRID_RES:
        for gx in GRID_RES:
            var i0 := gz * row + gx
            var i1 := i0 + 1
            var i2 := i0 + row
            var i3 := i2 + 1
            for idx: int in [i0, i1, i2, i1, i3, i2]:
                st.set_uv(uvs[idx])
                st.add_vertex(verts[idx])
    st.generate_normals()
    var mesh := st.commit()

    var splat_img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
    for py in 128:
        for px in 128:
            var u := float(px) / 127.0
            var v := float(py) / 127.0
            var wx := -half + u * SLICE_SIZE
            var wz := -half + v * SLICE_SIZE
            var dist_stream := absf(wx - _stream_center_x(wz))
            var dist_path := absf(wz - _path_center_z(wx))
            var dist_clearing := length_v2(wx - 13.0, wz + 8.0)
            var sand_w := 1.0 - smoothstep(2.4, 5.2, dist_stream)
            var dirt_w := (1.0 - smoothstep(1.6, 3.0, dist_path)) * (1.0 - sand_w * 0.85)
            var rock_w := (1.0 - smoothstep(3.2, 6.2, dist_clearing)) * 0.65
            var grass_w := maxf(0.05, 1.0 - maxf(sand_w, maxf(dirt_w, rock_w)))
            splat_img.set_pixel(px, py, Color(grass_w, dirt_w, rock_w, sand_w))
    var splat_tex := ImageTexture.create_from_image(splat_img)

    var mat := ShaderMaterial.new()
    mat.shader = GROUND_SHADER
    mat.set_shader_parameter("splat", splat_tex)
    NaturePalette.apply(mat)

    var mi := MeshInstance3D.new()
    mi.name = "Terrain"
    mi.mesh = mesh
    mi.material_override = mat
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mi)


func _build_water() -> void:
    var plane := PlaneMesh.new()
    plane.size = Vector2(24.0, SLICE_SIZE)
    plane.subdivide_width = 24
    plane.subdivide_depth = 48
    var water := MeshInstance3D.new()
    water.name = "StreamWater"
    water.mesh = plane
    water.position = Vector3(-1.5, -0.32, 0.0)
    water.material_override = R1ForestBuilder.toon_water_material(Color("#4AC6DC"), Color("#1C5D88"))
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)


func _build_bridge() -> void:
    var bz := _path_center_z(0.0)
    var bx := _stream_center_x(bz)
    var center := Vector3(bx, 0.08, bz)
    var deck_tiles: Array[Transform3D] = []
    for n in 3:
        var ox := -2.8 + (float(n) + 0.5) * (5.6 / 3.0)
        var b := Basis(Vector3.UP, PI * 0.5 * float(n % 2)).scaled(Vector3(0.48, 1.0, 0.85))
        deck_tiles.append(Transform3D(b, center + Vector3(ox, -0.05, 0.0)))
    _add_piece_mm(DECK_TILE, deck_tiles, "BridgeDeck")

    # Dầm & tay vịn dọc theo trục X (Wood_Log gốc dài 1.35m theo trục Z -> xoay PI/2 quanh Y để nằm dọc X)
    var beams: Array[Transform3D] = []
    for oz: float in [-1.25, 1.25]:
        var b := Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.55, 0.55, 6.2 / 1.35))
        beams.append(Transform3D(b, center + Vector3(0.0, -0.34, oz)))
    _add_piece_mm(LOG_A, beams, "BridgeBeams")

    var posts: Array[Transform3D] = []
    var rails: Array[Transform3D] = []
    for side: float in [-1.0, 1.0]:
        var oz := side * 1.62
        for i in 4:
            var ox := -2.6 + float(i) * (5.2 / 3.0)
            var pb := Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.24, 0.24, 0.9 / 1.35))
            posts.append(Transform3D(pb, center + Vector3(ox, 0.42, oz)))
        var rb := Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.16, 0.16, 5.6 / 1.35))
        rails.append(Transform3D(rb, center + Vector3(0.0, 0.82, oz)))
    _add_piece_mm(LOG_B, posts + rails, "BridgeRails")

    var lanterns: Array[Transform3D] = []
    for end_x: float in [-3.4, 3.4]:
        var pos := center + Vector3(end_x, -0.04, -2.1)
        lanterns.append(Transform3D(Basis(Vector3.UP, 0.0 if end_x < 0.0 else PI).scaled(Vector3.ONE * 0.9), pos))
        var omni := OmniLight3D.new()
        omni.position = pos + Vector3(0.0, 1.9, 0.0)
        omni.light_color = Color("#FFBE6B")
        omni.light_energy = 1.4
        omni.omni_range = 6.5
        omni.shadow_enabled = false
        add_child(omni)
    _add_piece_mm(LANTERN, lanterns, "BridgeLanterns")


func _build_crystal_landmark() -> void:
    var cx := 13.0
    var cz := -8.0
    var cy := _height_at(cx, cz)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#5CE6FF")
    mat.emission_enabled = true
    mat.emission = Color("#34C8F5")
    mat.emission_energy_multiplier = 1.25
    mat.roughness = 0.25
    var root := Node3D.new()
    root.name = "AetherCrystalCluster"
    root.position = Vector3(cx, cy + 0.55, cz)
    add_child(root)
    for spec: Array in [
        [Vector3(0.0, 1.35, 0.0), Vector3(0.55, 2.7, 0.55), Vector3(0.04, 0.2, -0.05)],
        [Vector3(-0.55, 0.85, 0.35), Vector3(0.36, 1.7, 0.36), Vector3(0.22, 0.8, 0.28)],
        [Vector3(0.52, 0.75, -0.28), Vector3(0.32, 1.5, 0.32), Vector3(-0.24, 1.5, -0.22)],
    ]:
        var m := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.03
        cyl.bottom_radius = 0.48
        cyl.height = 1.0
        cyl.radial_segments = 5
        m.mesh = cyl
        m.material_override = mat
        m.position = spec[0]
        m.scale = spec[1]
        m.rotation = spec[2]
        m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(m)
    var light := OmniLight3D.new()
    light.position = Vector3(0.0, 2.1, 0.0)
    light.light_color = Color("#6CE8FF")
    light.light_energy = 1.6
    light.omni_range = 8.0
    light.shadow_enabled = false
    root.add_child(light)


func _build_vegetation_and_rocks() -> void:
    # 1. Đá đa dạng (3 mẫu Rock_Medium khác nhau quanh bãi tinh thể & mố cầu)
    var rock_spots := [
        [0, Vector3(9.4, 0.0, -9.8), 1.45, 0.2],
        [1, Vector3(16.6, 0.0, -9.4), 1.6, 1.7],
        [2, Vector3(15.4, 0.0, -4.3), 1.35, 2.9],
        [0, Vector3(10.1, 0.0, -5.2), 1.25, 4.1],
        [1, Vector3(-5.0, 0.0, 3.0), 0.85, 0.9],
        [2, Vector3(2.2, 0.0, 3.2), 0.85, 2.4],
        [0, Vector3(-7.4, 0.0, 8.6), 1.35, 3.5],
        [2, Vector3(8.5, 0.0, 12.2), 1.4, 1.1],
    ]
    var rock_lists: Array[Array] = [[], [], []]
    for r: Array in rock_spots:
        var p: Vector3 = r[1]
        p.y = _height_at(p.x, p.z) - 0.12
        rock_lists[int(r[0])].append(Transform3D(Basis(Vector3.UP, float(r[3])).scaled(Vector3.ONE * float(r[2])), p))
    for i in 3:
        _add_nature_mm("Rock_Medium_%d.gltf" % (i + 1), rock_lists[i], false, 0.0, 0.0, Color.WHITE, 0.0, true, 75.0)

    # 2. Đá cuội dọc bờ suối (Pebble_Round_1..3)
    var peb_a: Array[Transform3D] = []
    var peb_b: Array[Transform3D] = []
    for i in 48:
        var z := _rng.randf_range(-28.0, 28.0)
        if absf(z - _path_center_z(0.0)) < 2.8:
            continue
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := _stream_center_x(z) + side * _rng.randf_range(2.3, 3.8)
        var y := _height_at(x, z) - 0.04
        var t := Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.75, 1.45)), Vector3(x, y, z))
        if i % 2 == 0:
            peb_a.append(t)
        else:
            peb_b.append(t)
    _add_nature_mm("Pebble_Round_1.gltf", peb_a, false, 0.0, 0.0, Color.WHITE, 0.0, false, 40.0)
    _add_nature_mm("Pebble_Round_3.gltf", peb_b, false, 0.0, 0.0, Color.WHITE, 0.0, false, 40.0)

    # 3. Cây đa tầng (tán xanh + tán thu cam + thông) rải theo cụm tự nhiên
    var tree_buckets: Dictionary = {
        "CommonTree_1.gltf": [], "CommonTree_2.gltf": [], "CommonTree_4.gltf": [],
        "CommonTree_5.gltf": [], "Pine_1.gltf": [], "Pine_3.gltf": [], "Pine_5.gltf": [],
    }
    var autumn_trees: Array[Transform3D] = []
    var shrub_clusters: Array[Vector3] = []
    var tree_keys := tree_buckets.keys()
    for i in 42:
        var x := _rng.randf_range(-29.0, 29.0)
        var z := _rng.randf_range(-29.0, 29.0)
        if absf(x - _stream_center_x(z)) < 5.0 or absf(z - _path_center_z(x)) < 3.6:
            continue
        if length_v2(x - 13.0, z + 8.0) < 6.0 or length_v2(x, z) < 5.5:
            continue
        var y := _height_at(x, z)
        var sc := _rng.randf_range(0.85, 1.25)
        var tf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(x, y, z))
        if i % 6 == 0:
            autumn_trees.append(tf)
        else:
            var key: String = tree_keys[i % tree_keys.size()]
            tree_buckets[key].append(tf)
        shrub_clusters.append(Vector3(x, y, z))

    for key: String in tree_buckets:
        _add_nature_mm(key, tree_buckets[key], true, 0.006, 0.0, Color.WHITE, 0.0, true, 85.0)
    _add_nature_mm("CommonTree_3.gltf", autumn_trees, true, 0.006, 0.72, Color("#E88A38"), 0.0, true, 85.0)

    # 4. Bụi cây thường + bụi có hoa + dương xỉ tụ quanh gốc cây & bờ suối
    var bushes: Array[Transform3D] = []
    var flower_bushes: Array[Transform3D] = []
    var ferns: Array[Transform3D] = []
    for c: Vector3 in shrub_clusters:
        for k in 2:
            var ang := _rng.randf_range(0.0, TAU)
            var rad := _rng.randf_range(1.6, 3.6)
            var px := c.x + cos(ang) * rad
            var pz := c.z + sin(ang) * rad
            if absf(px - _stream_center_x(pz)) < 3.4 or absf(pz - _path_center_z(px)) < 2.2:
                continue
            var py := _height_at(px, pz)
            var tf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.75, 1.15)), Vector3(px, py, pz))
            if k == 0 and _rng.randf() < 0.45:
                flower_bushes.append(tf)
            elif _rng.randf() < 0.65:
                bushes.append(tf)
            else:
                ferns.append(tf)
    for i in 18:
        var z := _rng.randf_range(-26.0, 26.0)
        if absf(z - _path_center_z(0.0)) < 3.0:
            continue
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := _stream_center_x(z) + side * _rng.randf_range(3.2, 4.8)
        var y := _height_at(x, z)
        ferns.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)), Vector3(x, y, z)))
    _add_nature_mm("Bush_Common.gltf", bushes, true, 0.014, 0.65, Color("#5F9432"), 0.0, false, 55.0)
    _add_nature_mm("Bush_Common_Flowers.gltf", flower_bushes, true, 0.014, 0.0, Color.WHITE, 0.0, false, 55.0)
    _add_nature_mm("Fern_1.gltf", ferns, false, 0.03, 0.0, Color.WHITE, 0.4, false, 45.0)

    # 5. Cỏ 2 tầng + hoa + cỏ ba lá theo cụm tự nhiên
    var grass_short: Array[Transform3D] = []
    var grass_tall: Array[Transform3D] = []
    var grass_wispy: Array[Transform3D] = []
    var flowers_a: Array[Transform3D] = []
    var flowers_b: Array[Transform3D] = []
    var clovers: Array[Transform3D] = []
    for i in 260:
        var x := _rng.randf_range(-28.0, 28.0)
        var z := _rng.randf_range(-28.0, 28.0)
        var d_stream := absf(x - _stream_center_x(z))
        if d_stream < 3.2 or absf(z - _path_center_z(x)) < 2.1:
            continue
        var y := _height_at(x, z)
        var sc := _rng.randf_range(0.75, 1.25)
        var tf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), Vector3(x, y, z))
        if d_stream < 5.6 and i % 3 == 0:
            grass_tall.append(tf)
        elif i % 9 == 0:
            flowers_a.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.5, 0.85)), Vector3(x, y, z)))
        elif i % 11 == 0:
            flowers_b.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.45, 0.78)), Vector3(x, y, z)))
        elif i % 7 == 0:
            clovers.append(tf)
        elif i % 4 == 0:
            grass_wispy.append(tf)
        else:
            grass_short.append(tf)
    _add_nature_mm("Grass_Common_Short.gltf", grass_short, false, 0.09, 0.0, Color.WHITE, 0.65, false, 36.0)
    _add_nature_mm("Grass_Common_Tall.gltf", grass_tall, false, 0.08, 0.0, Color.WHITE, 0.65, false, 38.0)
    _add_nature_mm("Grass_Wispy_Short.gltf", grass_wispy, false, 0.1, 0.0, Color.WHITE, 0.65, false, 34.0)
    _add_nature_mm("Flower_3_Group.gltf", flowers_a, false, 0.05, 0.0, Color.WHITE, 0.45, false, 34.0)
    _add_nature_mm("Flower_4_Group.gltf", flowers_b, false, 0.05, 0.0, Color.WHITE, 0.45, false, 34.0)
    _add_nature_mm("Clover_1.gltf", clovers, false, 0.04, 0.0, Color.WHITE, 0.55, false, 30.0)


func _build_fireflies() -> void:
    var p := GPUParticles3D.new()
    p.name = "Fireflies"
    p.position = Vector3(2.0, 1.4, 0.0)
    p.amount = 36
    p.lifetime = 3.2
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    pm.emission_box_extents = Vector3(18.0, 1.2, 18.0)
    pm.gravity = Vector3(0.0, 0.08, 0.0)
    pm.initial_velocity_min = 0.2
    pm.initial_velocity_max = 0.5
    p.process_material = pm
    var quad := QuadMesh.new()
    quad.size = Vector2(0.14, 0.14)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    mat.albedo_color = Color("#E8FF96")
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    quad.material = mat
    p.draw_pass_1 = quad
    add_child(p)


func _build_player() -> void:
    var packed := load("res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb") as PackedScene
    if packed == null:
        return
    _player = Node3D.new()
    _player.name = "SlicePlayer"
    var start := Vector3(-6.0, 0.0, _path_center_z(-6.0))
    start.y = _surface_height(start.x, start.z)
    _player.position = start
    add_child(_player)
    var model := packed.instantiate() as Node3D
    model.rotation.y = PI
    _player.add_child(model)
    var tex := load("res://assets/kaykit/adventurers/characters/Rogue_Hooded_rogue_texture.png") as Texture2D
    if tex != null:
        var mat := StandardMaterial3D.new()
        mat.albedo_texture = tex
        mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        for mi in model.find_children("*", "MeshInstance3D", true, false):
            (mi as MeshInstance3D).material_override = mat
    _player_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if _player_anim != null and _player_anim.has_animation("Idle"):
        _player_anim.play("Idle")


func _setup_camera() -> void:
    _camera = Camera3D.new()
    _camera.fov = 50.0
    _camera.current = true
    add_child(_camera)
    if _player != null:
        _camera.global_position = _player.global_position + Vector3(0.0, 13.8, 16.4)
        _camera.look_at(_player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _add_piece_mm(path: String, transforms: Array, node_name: String, cast_shadow: bool = true) -> void:
    if transforms.is_empty():
        return
    var mesh := _load_first_mesh(path)
    if mesh == null:
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.instance_count = transforms.size()
    mm.mesh = mesh
    for i in transforms.size():
        mm.set_instance_transform(i, transforms[i])
    var inst := MultiMeshInstance3D.new()
    inst.name = node_name
    inst.multimesh = mm
    inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(inst)


func _add_nature_mm(file_name: String, transforms: Array, occlude: bool, wind: float,
        tint_amount: float, tint_col: Color, ground_blend: float, cast_shadow: bool, fade_dist: float) -> void:
    if transforms.is_empty():
        return
    var mesh := _load_merged_nature_mesh(NATURE + file_name, occlude, wind, tint_amount, tint_col, ground_blend, fade_dist)
    if mesh == null:
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.instance_count = transforms.size()
    mm.mesh = mesh
    for i in transforms.size():
        mm.set_instance_transform(i, transforms[i])
    var inst := MultiMeshInstance3D.new()
    inst.name = file_name.get_basename()
    inst.multimesh = mm
    inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    inst.visibility_range_end = fade_dist
    inst.visibility_range_end_margin = 4.0
    add_child(inst)


func _load_first_mesh(path: String) -> Mesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var root := packed.instantiate()
    var found := root.find_children("*", "MeshInstance3D", true, false)
    var mesh: Mesh = null
    if not found.is_empty():
        mesh = (found[0] as MeshInstance3D).mesh
    root.free()
    return mesh


func _load_merged_nature_mesh(path: String, occlude: bool, wind: float, tint_amount: float,
        tint_col: Color, ground_blend: float, fade_dist: float) -> ArrayMesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var root := packed.instantiate()
    var out := ArrayMesh.new()
    for node in root.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        if mi.mesh == null:
            continue
        var st := SurfaceTool.new()
        for s_idx in mi.mesh.get_surface_count():
            var src_mat := mi.get_active_material(s_idx)
            var mat := ShaderMaterial.new()
            mat.shader = VEG_SHADER
            mat.set_shader_parameter("occlude", occlude)
            mat.set_shader_parameter("wind", wind)
            mat.set_shader_parameter("fade_distance", fade_dist)
            mat.set_shader_parameter("ground_blend", ground_blend)
            mat.set_shader_parameter("ground_color", NaturePalette.GRASS_A)
            mat.set_shader_parameter("tint_amount", tint_amount)
            mat.set_shader_parameter("tint", tint_col)
            if src_mat is BaseMaterial3D:
                var bm := src_mat as BaseMaterial3D
                mat.set_shader_parameter("color", bm.albedo_color)
                if bm.albedo_texture != null:
                    mat.set_shader_parameter("textured", true)
                    mat.set_shader_parameter("albedo", bm.albedo_texture)
                if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                    mat.set_shader_parameter("alpha_cutout", true)
            st.create_from(mi.mesh, s_idx)
            var arrays := st.commit_to_arrays()
            out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
            out.surface_set_material(out.get_surface_count() - 1, mat)
    root.free()
    return out
