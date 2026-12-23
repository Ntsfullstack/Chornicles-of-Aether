extends "res://prototype/world/regions/region_builder.gd"
## Đỉnh Tinh Tú (R4): địa hình chunk + cây thông MegaKit + trạm gác, tàn tích thiên văn, đài thiên văn.

const Layout := preload("res://prototype/world/regions/r4_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/mountain_ground.gdshader")
const TEMPLE := "res://assets/quaternius/modular_temple/"
const PROPS := "res://assets/quaternius/fantasy_props/"
const PEAK_CUSTOM := "res://assets/custom/environment/peak/"
const VEGETATION: Shader = preload("res://world/shared/vegetation.gdshader")
const VFX := preload("res://prototype/vfx.gd")
const Resident := preload("res://prototype/world/village_resident.gd")
## Đá tàn tích: đá xám lạnh, phủ tuyết nhẹ (thay màu gốc vàng cát của Modular Temple).
const STONE_TINT: Dictionary = {
    "dec3a5": "#737A85", "f1e5d9": "#868D98", "cca070": "#777E88",
    "d5b28b": "#858C96", "c28f56": "#5F6670",
}

var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
var observatory_ring: Node3D
## Đống lửa sưởi (chống Gió Lạnh): vị trí thế giới, bán kính ấm WARM_RADIUS.
var warm_points: Array[Vector3] = []
const WARM_RADIUS: float = 6.0
var _snow: GPUParticles3D

## Câu đố Gương Ánh Sao ở tàn tích: xoay 3 gương để dẫn tia sáng từ Pha Lê Mặt Trời tới pha lê trên cổng sao.
signal mirrors_solved
var mirror_solved: bool = false
## Toạ độ cục bộ (x, z) quanh tâm tàn tích. Hướng gương k ∈ 0..7, pháp tuyến góc k·45° trong mặt phẳng xz.
const MIRROR_EMITTER := Vector2(-9.0, 2.5)
const MIRROR_EMIT_DIR := Vector2(1.0, 0.0)
const MIRROR_SPOTS: Array[Vector2] = [Vector2(2.5, 2.5), Vector2(2.5, -2.5), Vector2(0.0, -2.5)]
const MIRROR_SOLUTION: Array[int] = [5, 3, 7]
const MIRROR_TARGET := Vector2(0.0, -7.2)
const BEAM_HEIGHT: float = 1.35
var mirror_states: Array[int] = [1, 6, 4]
var _mirror_nodes: Array[Node3D] = []
var _beam_root: Node3D
var _beam_material: StandardMaterial3D
var _ruins_base: Vector3
var _target_crystal: MeshInstance3D
var _target_light: OmniLight3D
var _seal: MeshInstance3D
var _seal_light: OmniLight3D
var _seal_body: StaticBody3D
const SEAL_RADIUS: float = 9.0


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    _ground.set_shader_parameter("snow_line", Layout.SNOW_LINE)
    streamer.name = "PeakStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _build_guardpost()
    _build_ruins()
    _build_observatory()
    _build_shrines_and_flags()
    _build_snowfall()
    _campfire("RuinsFire", Vector2(-17, -258))
    _campfire("SummitFire", Vector2(15, -283))
    add_child(NatureVegetation.new().setup(Layout.ID))
    _build_chests(host, capture)
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    _build_mirror_puzzle(capture)
    _build_summit_seal()
    _build_edge_walls()
    if capture:
        streamer.load_all()


func _process(delta: float) -> void:
    if observatory_ring != null and visible:
        observatory_ring.rotate_y(delta * 0.35)


## Tuyết rơi theo người chơi khi ở trên đường tuyết.
func follow(at: Vector3) -> void:
    if _snow == null:
        return
    var high: bool = _bounds.has_point(Vector2(at.x, at.z)) and at.y > Layout.SNOW_LINE - 4.0
    _snow.emitting = high
    if high:
        _snow.global_position = at + Vector3(0, 9.0, -2.0)


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "PeakChunk_%d_%d" % [coord.x, coord.y]
    var origin := _bounds.position + Vector2(coord * Layout.CHUNK_SIZE)
    chunk.position = Vector3(origin.x, 0.0, origin.y)
    var ground := MeshInstance3D.new()
    ground.mesh = (data as Chunk).mesh
    ground.material_override = _ground
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(ground)
    var body := StaticBody3D.new()
    body.collision_layer = 1 | Layout.TERRAIN_LAYER
    var shape := CollisionShape3D.new()
    var hm := (data as Chunk).ground as HeightMapShape3D
    shape.shape = hm
    shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk


func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, Layout.height(at), at.y)


func _poi2(id: String) -> Vector2:
    var p: Vector3 = _world.poi_position(id)
    return Vector2(p.x, p.z)


func _flat_material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission
    return material


## Gộp các mảnh Modular Temple thành 1 mesh, mỗi màu gốc 1 surface.
## part = [file, x, y, z (đơn vị module), yaw độ, nghiêng độ]
func _merge_parts(node_name: String, parts: Array[Array], scale_value: float, base: Vector3, range_end: float = 90.0) -> MeshInstance3D:
    var tools: Dictionary = {}
    var materials: Dictionary = {}
    for part: Array in parts:
        var mesh := load(TEMPLE + str(part[0]) + ".obj") as Mesh
        if mesh == null:
            continue
        var aabb: AABB = mesh.get_aabb()
        var pivot := Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z) if part.size() < 7 else Vector3.ZERO
        var basis := Basis(Vector3.UP, deg_to_rad(float(part[4]))) * Basis(Vector3.RIGHT, deg_to_rad(float(part[5])))
        basis = basis.scaled(Vector3.ONE * scale_value)
        var origin := Vector3(float(part[1]), float(part[2]), float(part[3])) * scale_value
        var xf := Transform3D(basis, origin) * Transform3D(Basis.IDENTITY, -pivot)
        for i in mesh.get_surface_count():
            var src := mesh.surface_get_material(i) as StandardMaterial3D
            var key: String = src.albedo_color.to_html(false) if src != null else "a9aeb5"
            if not tools.has(key):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                tools[key] = st
                materials[key] = _flat_material(Color(str(STONE_TINT.get(key, "#" + key))))
            (tools[key] as SurfaceTool).append_from(mesh, i, xf)
    var merged := ArrayMesh.new()
    for key: String in tools:
        var st: SurfaceTool = tools[key]
        st.generate_normals()
        st.commit(merged)
        merged.surface_set_material(merged.get_surface_count() - 1, materials[key])
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = merged
    node.position = base
    node.visibility_range_end = range_end
    add_child(node)
    return node


func _collider(node_name: String, shape: Shape3D, at: Vector3, yaw: float = 0.0) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    var col := CollisionShape3D.new()
    col.shape = shape
    body.position = at
    body.rotation.y = yaw
    body.add_child(col)
    add_child(body)


func _box(size: Vector3) -> BoxShape3D:
    var b := BoxShape3D.new()
    b.size = size
    return b


func _cylinder(radius: float, height: float) -> CylinderShape3D:
    var c := CylinderShape3D.new()
    c.radius = radius
    c.height = height
    return c


func _add_prop(node_name: String, path: String, at: Vector3, yaw: float, scale_value: float) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var node := packed.instantiate() as Node3D
    node.name = node_name
    node.position = at
    node.rotation.y = yaw
    node.scale = Vector3.ONE * scale_value
    add_child(node)
    for g: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
        g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        g.visibility_range_end = 55.0
    return node


func _campfire(node_name: String, at2: Vector2) -> void:
    var at: Vector3 = _grounded(at2)
    warm_points.append(at)
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.name = node_name
        fire.position = at + Vector3.UP * 0.15
        fire.scale = Vector3.ONE * 0.5
        add_child(fire)
    var light := OmniLight3D.new()
    light.name = node_name + "Light"
    light.light_color = Color("#FFB066")
    light.light_energy = 1.4
    light.omni_range = 7.0
    light.position = at + Vector3.UP * 1.0
    add_child(light)
    var ring: Array[Array] = []
    for i in 7:
        var a: float = TAU * float(i) / 7.0
        ring.append(["Prop_Rubble_1", cos(a) * 0.55, 0.0, sin(a) * 0.55, rad_to_deg(a) * 2.0, 0.0])
    _merge_parts(node_name + "Stones", ring, 1.0, at, 50.0)


## Còn ấm? (gần đống lửa)
func is_warm(at: Vector3) -> bool:
    for p: Vector3 in warm_points:
        if Vector2(p.x - at.x, p.z - at.z).length() < WARM_RADIUS:
            return true
    return false


func _peak_mesh(file_name: String, occlude: bool) -> Dictionary:
    var path: String = PEAK_CUSTOM + file_name
    if not ResourceLoader.exists(path):
        return {}
    var packed := load(path) as PackedScene
    if packed == null:
        return {}
    var model := packed.instantiate() as Node3D
    if model == null:
        return {}
    var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        meshes.push_front(model)
    var chosen: MeshInstance3D = null
    for item: Node in meshes:
        var mi := item as MeshInstance3D
        if mi != null and mi.mesh != null:
            chosen = mi
            break
    if chosen == null:
        model.free()
        return {}
    var mesh := chosen.mesh.duplicate() as Mesh
    var local_xf := Transform3D.IDENTITY
    var cur: Node = chosen
    while cur != null and cur != model:
        if cur is Node3D:
            local_xf = (cur as Node3D).transform * local_xf
        cur = cur.get_parent()
    for s in mesh.get_surface_count():
        var mat := ShaderMaterial.new()
        mat.shader = VEGETATION
        mat.set_shader_parameter("wind", 0.0)
        mat.set_shader_parameter("occlude", occlude)
        mat.set_shader_parameter("use_vertex_color", true)
        mat.set_shader_parameter("sun_wrap", 0.35)
        mat.set_shader_parameter("color", Color.WHITE)
        mesh.surface_set_material(s, mat)
    model.free()
    return {"mesh": mesh, "local": local_xf}


func _place_peak_batch(label: String, file_name: String, transforms: Array[Transform3D],
        occlude: bool, range_end: float, cast_shadow: bool = false) -> MultiMeshInstance3D:
    if transforms.is_empty():
        return null
    var loaded: Dictionary = _peak_mesh(file_name, occlude)
    if loaded.is_empty():
        return null
    var mesh := loaded["mesh"] as Mesh
    var local_xf: Transform3D = loaded["local"]
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    var bounds := AABB()
    var mesh_aabb: AABB = mesh.get_aabb()
    for i in transforms.size():
        var xf: Transform3D = transforms[i] * local_xf
        multi.set_instance_transform(i, xf)
        var box: AABB = xf * mesh_aabb
        bounds = box if i == 0 else bounds.merge(box)
    multi.custom_aabb = bounds.grow(0.4)
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = multi
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if range_end > 0.0:
        node.visibility_range_end = range_end + bounds.size.length() * 0.5
        node.visibility_range_end_margin = 4.0
    add_child(node)
    return node


func _peak_xform(at2: Vector2, yaw: float = 0.0, scale_v: Vector3 = Vector3.ONE, y_off: float = 0.0) -> Transform3D:
    return Transform3D(Basis(Vector3.UP, yaw).scaled(scale_v), _grounded(at2) + Vector3.UP * y_off)


# --- 1. Trạm gác bỏ hoang ở chân núi ---------------------------------------------------------
func _build_guardpost() -> void:
    var center: Vector2 = _poi2("peak_guardpost")
    if ResourceLoader.exists(PEAK_CUSTOM + "peak_guardpost.glb"):
        # Đặt nhà gác ở góc đông bắc sân trạm gác trên thềm đá (tránh chắn camera +X/+Z của Điểm Lưu 44,-221,
        # chừa Bảng Ủy Thác 40,-217, Durza 53,-217 và rương 52,-212).
        var post_at := center + Vector2(1.8, -6.6)
        var post_yaw := deg_to_rad(-22.0)
        var post_base := _grounded(post_at) + Vector3.UP * 0.10
        _place_peak_batch("PeakGuardpost", "peak_guardpost.glb", [
            Transform3D(Basis(Vector3.UP, post_yaw), post_base),
        ], true, 95.0, true)
        var b := Basis(Vector3.UP, post_yaw)
        # Va chạm khối nhà đá phía tây + 4 góc sàn canh phía đông.
        _collider("PeakGuardpostHut", _box(Vector3(4.3, 4.2, 4.1)), post_base + b * Vector3(-1.45, 2.1, -0.15), post_yaw)
        _collider("PeakGuardpostWatch", _box(Vector3(2.8, 3.6, 3.2)), post_base + b * Vector3(2.15, 1.8, -0.25), post_yaw)
        # Lửa trại đặt trước sân trạm gác (tách khỏi rương peak_chest_01 ở 52,-212 và vị trí đứng 48,-212).
        _campfire("GuardpostFire", center + Vector2(-0.5, -1.2))
        _add_prop("GuardBarrel", PROPS + "Barrel.gltf", _grounded(center + Vector2(1.4, -2.0)), 0.4, 1.0)
        _add_prop("GuardCrate", PROPS + "Crate_Wooden.gltf", _grounded(center + Vector2(2.3, -1.4)), 0.1, 0.9)
        return
    var base: Vector3 = _grounded(center) + Vector3.UP * 0.05
    var parts: Array[Array] = []
    # Tường đổ hình chữ U quay về đường mòn (mở phía đông nam).
    for x in [-1.5, -0.5, 0.5, 1.5]:
        parts.append(["Wall_Ruined_Full_1" if x != 0.5 else "Wall_Ruined_Half_1", x, 0.0, -2.0, 0.0, 0.0])
    for z in [-1.0, 0.0, 1.0]:
        parts.append(["Wall_Ruined_Half_2" if z == 1.0 else "Wall_Ruined_Full_2", -2.0, 0.0, z, 90.0, 0.0])
    parts.append(["Pillar_Large_Base", -2.0, 0.0, -2.0, 0.0, 0.0])
    parts.append(["Pillar_Large_Middle", -2.0, 1.0, -2.0, 0.0, 0.0])
    parts.append(["Pillar_Large_Base", 2.0, 0.0, -2.0, 0.0, 0.0])
    parts.append(["Prop_Rubble_1", 1.2, 0.0, 0.6, 40.0, 0.0])
    parts.append(["Prop_Rubble_2", -1.0, 0.0, 1.6, 0.0, 0.0])
    parts.append(["Prop_Flag_Moon", 0.0, 0.0, -1.75, 0.0, 6.0])
    var post := _merge_parts("PeakGuardpost", parts, 1.7, base)
    post.rotation.y = deg_to_rad(-25.0)
    _collider("PeakGuardpostWallN", _box(Vector3(6.8, 3.0, 0.5)), base + Basis(Vector3.UP, post.rotation.y) * Vector3(0, 1.5, -2.9))
    _collider("PeakGuardpostWallW", _box(Vector3(0.5, 3.0, 5.2)), base + Basis(Vector3.UP, post.rotation.y) * Vector3(-3.3, 1.5, -0.2), post.rotation.y)
    # Lửa trại + đồ của lính gác cũ.
    _campfire("GuardpostFire", center + Vector2(2.6, 2.2))
    _add_prop("GuardBarrel", PROPS + "Barrel.gltf", _grounded(center + Vector2(-1.6, -1.2)), 0.4, 1.0)
    _add_prop("GuardCrate", PROPS + "Crate_Wooden.gltf", _grounded(center + Vector2(-0.2, -1.8)), 0.1, 0.9)
    _add_prop("GuardBanner", PROPS + "Banner_1.gltf", _grounded(center + Vector2(3.6, -1.6)), -0.6, 1.0)


# --- 2. Tàn tích thiên văn trên cao nguyên ----------------------------------------------------
func _build_ruins() -> void:
    var center: Vector2 = Layout.PLATEAU
    var base: Vector3 = Vector3(center.x, Layout.PLATEAU_HEIGHT + 0.04, center.y)
    if ResourceLoader.exists(PEAK_CUSTOM + "peak_ruins_dais.glb"):
        # Sàn la bàn sao tròn nguyên khối (không thủng tâm).
        _place_peak_batch("PeakRuinsDais", "peak_ruins_dais.glb", [
            Transform3D(Basis.IDENTITY, Vector3(center.x, Layout.PLATEAU_HEIGHT, center.y)),
        ], false, 95.0)
        # Cổng sao phía bắc sau pha lê đích (chỉ đặt va chạm 2 trụ bên).
        var gate_pos := Vector3(center.x, Layout.PLATEAU_HEIGHT, center.y - 8.5)
        _place_peak_batch("PeakRuinsStarGate", "peak_ruin_arch.glb", [
            Transform3D(Basis.IDENTITY, gate_pos),
        ], true, 105.0, true)
        _collider("RuinStarGateW", _box(Vector3(1.2, 4.2, 1.2)), gate_pos + Vector3(-1.6, 2.1, 0.0))
        _collider("RuinStarGateE", _box(Vector3(1.2, 4.2, 1.2)), gate_pos + Vector3(1.6, 2.1, 0.0))
        # Hai vòm đá gãy ở rìa tây bắc & đông bắc (không chắn camera +X/+Z).
        var broken_arches: Array[Transform3D] = [
            Transform3D(Basis(Vector3.UP, 0.62), _grounded(center + Vector2(-8.6, -5.8))),
            Transform3D(Basis(Vector3.UP, -0.68), _grounded(center + Vector2(8.4, -5.4))),
        ]
        _place_peak_batch("PeakRuinsBrokenArches", "peak_ruin_arch_broken.glb", broken_arches, true, 95.0)
        for idx in broken_arches.size():
            var xf: Transform3D = broken_arches[idx]
            _collider("RuinBrokenArchPier_%d" % idx, _box(Vector3(1.2, 3.6, 1.2)), xf * Vector3(-1.6, 1.8, 0.0), xf.basis.get_euler().y)
        # Vòng cột thiên văn: bỏ cột bắc (i=6) để mở trục tia sáng tới Pha Lê Đích & Cổng Sao;
        # cột cao ở nửa bắc/tây (phông nền), cột gãy thấp ở nửa nam/đông (mở góc camera).
        var tall_xfs: Array[Transform3D] = []
        var short_xfs: Array[Transform3D] = []
        for i in 8:
            if i == 6:
                continue
            var a: float = TAU * float(i) / 8.0
            var at := Vector3(center.x + cos(a) * 6.3, Layout.PLATEAU_HEIGHT, center.y + sin(a) * 6.3)
            var is_tall: bool = i in [4, 5, 7]
            var sc: float = 0.92 + 0.12 * sin(float(i) * 1.9)
            var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3.ONE * sc), at)
            if is_tall:
                tall_xfs.append(xf)
            else:
                short_xfs.append(xf)
            var h: float = 4.2 * sc if is_tall else 2.0 * sc
            _collider("RuinPillar_%d" % i, _cylinder(0.75, h), at + Vector3.UP * (h * 0.5))
        _place_peak_batch("PeakRuinsTallPillars", "peak_ruin_pillar.glb", tall_xfs, true, 95.0)
        _place_peak_batch("PeakRuinsShortPillars", "peak_ruin_pillar_short.glb", short_xfs, false, 90.0)
        # Đồng hồ vòng thiên văn cổ (tây bắc quảng trường, ngoài đường tia gương) + bia bản đồ sao gần Học Giả Orin.
        var dial_pos := _grounded(center + Vector2(-6.2, -6.2))
        _place_peak_batch("PeakRuinsRingDial", "peak_ring_dial.glb", [
            Transform3D(Basis(Vector3.UP, 0.42), dial_pos),
        ], false, 90.0)
        _collider("RuinsRingDialCol", _cylinder(1.25, 3.2), dial_pos + Vector3.UP * 1.6)
        # Ánh sáng sao lơ lửng giữa vòng cột.
        VFX.fireflies(self, base + Vector3.UP * 1.6, Vector3(4, 1.5, 4)).amount = 18
        return
    var parts: Array[Array] = []
    # Sàn đá vỡ hình tròn.
    for gx in range(-3, 4):
        for gz in range(-3, 4):
            var d := Vector2(gx, gz).length()
            if d > 3.3 or (gx * 5 + gz * 3) % 7 == 0:
                continue
            var file: String = "Floor_Normal_Square" if d < 2.4 else "Floor_Ruined_Straight_1"
            parts.append([file, gx, 0.0, gz, 90.0 * float((gx * 3 + gz) % 4), 0.0])
    parts.append(["Prop_Rug_Stars", 0.0, 0.02, 0.0, 0.0, 0.0])
    # Vòng 8 cột, gãy ở nhiều độ cao.
    var heights: Array[int] = [4, 2, 3, 1, 4, 3, 1, 2]
    for i in 8:
        var a: float = TAU * float(i) / 8.0
        var x: float = cos(a) * 4.2
        var z: float = sin(a) * 4.2
        parts.append(["Pillar_Large_Base", x, 0.0, z, 0.0, 0.0])
        for k in range(1, heights[i]):
            parts.append(["Pillar_Large_Middle", x, float(k), z, 22.0 * k, 0.0])
        if heights[i] >= 4:
            parts.append(["Pillar_Large_Top", x, float(heights[i]), z, 0.0, 0.0])
    # Cổng sao phía bắc + cờ, gạch vụn.
    parts.append(["Wall_Straight_Door_Stars", 0.0, 0.0, -5.4, 0.0, 0.0])
    parts.append(["Pillar_Large_Middle", 3.4, 0.15, 5.0, 60.0, 88.0])
    parts.append(["Prop_Flag_Stars", -1.4, 0.0, -5.0, 0.0, 0.0])
    parts.append(["Prop_Flag_Sun", 1.4, 0.0, -5.0, 0.0, 8.0])
    parts.append(["Prop_Rubble_1", 2.6, 0.0, 2.0, 30.0, 0.0])
    parts.append(["Prop_Rubble_2", -3.0, 0.0, -1.0, 0.0, 0.0])
    parts.append(["Prop_Rubble_1", -1.5, 0.0, 3.6, 110.0, 0.0])
    parts.append(["Prop_Vase_2", 1.2, 0.0, -3.4, 0.0, 0.0])
    _merge_parts("PeakRuins", parts, 1.5, base)
    for i in 8:
        var a: float = TAU * float(i) / 8.0
        var at := base + Vector3(cos(a), 0, sin(a)) * 4.2 * 1.5
        _collider("RuinPillar_%d" % i, _cylinder(0.75, float(heights[i]) * 1.5 + 0.4), at + Vector3.UP * (float(heights[i]) * 0.75))
    _collider("RuinStarGate", _box(Vector3(1.4, 2.6, 0.5)), base + Vector3(0, 1.3, -5.4 * 1.5))
    # Ánh sáng sao lơ lửng giữa vòng cột.
    VFX.fireflies(self, base + Vector3.UP * 1.6, Vector3(4, 1.5, 4)).amount = 18


# --- 3. Đài thiên văn trên đỉnh ---------------------------------------------------------------
func _build_observatory() -> void:
    var has_custom: bool = ResourceLoader.exists(PEAK_CUSTOM + "peak_observatory.glb")
    if has_custom:
        # Đài thiên văn mái vòm đá + kính thiên văn đồng đặt sát bắc sân đấu (chừa vòm phong ấn SEAL_RADIUS=9 ở 6,-293).
        var at := Vector2(Layout.SUMMIT.x + 2.0, Layout.SUMMIT.y - 9.8)
        var base := Vector3(at.x, Layout.SUMMIT_HEIGHT - 0.15, at.y)
        _place_peak_batch("Observatory", "peak_observatory.glb", [
            Transform3D(Basis.IDENTITY, base),
        ], true, 220.0, true)
        _collider("ObservatoryBody", _cylinder(3.65, 13.0), base + Vector3.UP * 6.5)
        # Vòng Aether phát sáng quay chậm phía trên chóp mái vòm (mốc nhìn thấy từ Rừng Lam Vụ).
        var ring_top := base + Vector3.UP * 13.6
        observatory_ring = Node3D.new()
        observatory_ring.name = "AetherRing"
        observatory_ring.position = ring_top
        add_child(observatory_ring)
        var glow := _flat_material(Color("#7FE3FF"), 2.6)
        for i in 2:
            var torus := MeshInstance3D.new()
            var mesh := TorusMesh.new()
            mesh.inner_radius = 3.2 + i * 1.4
            mesh.outer_radius = 3.45 + i * 1.4
            mesh.rings = 32
            mesh.ring_segments = 6
            torus.mesh = mesh
            torus.material_override = glow
            torus.rotation = Vector3(deg_to_rad(18.0 + i * 22.0), 0.0, deg_to_rad(i * 35.0))
            torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            torus.visibility_range_end = 240.0
            observatory_ring.add_child(torus)
        var star_light := OmniLight3D.new()
        star_light.name = "ObservatoryLight"
        star_light.light_color = Color("#9FE8FF")
        star_light.light_energy = 2.0
        star_light.omni_range = 18.0
        star_light.position = base + Vector3.UP * 12.0
        add_child(star_light)
        # Đồng hồ vòng thiên văn đặt hai bên thềm trước đài thiên văn (ngoài vòm phong ấn).
        var dial_pos := Vector3(Layout.SUMMIT.x - 4.4, Layout.SUMMIT_HEIGHT - 0.1, Layout.SUMMIT.y - 6.8)
        _place_peak_batch("SummitRingDial", "peak_ring_dial.glb", [
            Transform3D(Basis(Vector3.UP, 0.35), dial_pos),
        ], false, 120.0)
        _collider("SummitRingDialCol", _cylinder(1.2, 3.2), dial_pos + Vector3.UP * 1.6)
        # Sân đấu đỉnh: vòng trụ đá thiên văn phủ tuyết (cột cao ở nửa bắc, trụ gãy thấp ở nửa nam để không chắn camera).
        var arena: Vector2 = _poi2("peak_boss")
        var arena_tall: Array[Transform3D] = []
        var arena_short: Array[Transform3D] = []
        for i in 12:
            if i in [5, 6]:
                continue  # lối vào từ đường mòn phía nam
            var a: float = TAU * float(i) / 12.0
            var p_at := Vector3(arena.x + cos(a) * 8.68, Layout.SUMMIT_HEIGHT, arena.y + sin(a) * 8.68)
            var is_tall: bool = i in [8, 9, 10] and i % 2 == 0
            var sc: float = 0.92 + 0.10 * sin(float(i) * 1.7)
            var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3.ONE * sc), p_at)
            if is_tall:
                arena_tall.append(xf)
            else:
                arena_short.append(xf)
            var h: float = 4.0 * sc if is_tall else 2.0 * sc
            _collider("ArenaPillar_%d" % i, _cylinder(0.7, h), p_at + Vector3.UP * (h * 0.5))
        _place_peak_batch("SummitArenaTall", "peak_ruin_pillar.glb", arena_tall, true, 120.0)
        _place_peak_batch("SummitArenaShort", "peak_ruin_pillar_short.glb", arena_short, false, 110.0)
        return
    var at := Vector2(Layout.SUMMIT.x + 2.0, Layout.SUMMIT.y - 7.0)
    var base: Vector3 = Vector3(at.x, Layout.SUMMIT_HEIGHT - 0.1, at.y)
    var s: float = 1.9
    var parts: Array[Array] = []
    parts.append(["Tower_Bottom", 0.0, 0.0, 0.0, 0.0, 0.0, true])
    var y: float = 3.0
    for ring in 2:
        for k in 8:
            var file: String = "Tower_Wall_Tall_Doorway" if ring == 0 and k == 0 else ("Tower_Wall_Normal_Windows" if ring == 1 else "Tower_Wall_Normal_Plain")
            parts.append([file, 0.0, y, 0.0, 180.0 + 45.0 * k, 0.0, true])
        y += 2.0 if ring == 0 else 1.0
    parts.append(["Tower_Parapet_Braced_Crowned", 0.0, y, 0.0, 0.0, 0.0, true])
    var tower := _merge_parts("Observatory", parts, s, base, 160.0)
    tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    _collider("ObservatoryBody", _cylinder(1.6 * s, (y + 1.0) * s), base + Vector3.UP * (y + 1.0) * s * 0.5)
    # Mái vòm + kính thiên văn + vòng Aether quay chậm (mốc nhìn thấy từ Rừng Lam Vụ).
    var top: Vector3 = base + Vector3.UP * (y + 0.6) * s
    var dome := MeshInstance3D.new()
    dome.name = "ObservatoryDome"
    var sphere := SphereMesh.new()
    sphere.radius = 1.55 * s
    sphere.height = 1.55 * s
    sphere.is_hemisphere = true
    sphere.radial_segments = 16
    sphere.rings = 6
    dome.mesh = sphere
    dome.material_override = _flat_material(Color("#5C6F8C"))
    dome.position = top
    dome.visibility_range_end = 160.0
    add_child(dome)
    var scope := MeshInstance3D.new()
    scope.name = "ObservatoryTelescope"
    var tube := CylinderMesh.new()
    tube.top_radius = 0.28 * s
    tube.bottom_radius = 0.42 * s
    tube.height = 3.2 * s
    tube.radial_segments = 10
    scope.mesh = tube
    scope.material_override = _flat_material(Color("#B48A4A"))
    scope.position = top + Vector3(0.6, 1.1, 0.4) * s
    scope.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(25.0), 0.0)
    add_child(scope)
    observatory_ring = Node3D.new()
    observatory_ring.name = "AetherRing"
    observatory_ring.position = top + Vector3.UP * 3.4 * s
    add_child(observatory_ring)
    var glow := _flat_material(Color("#7FE3FF"), 2.6)
    for i in 2:
        var torus := MeshInstance3D.new()
        var mesh := TorusMesh.new()
        mesh.inner_radius = (2.3 + i * 0.9) * s
        mesh.outer_radius = (2.45 + i * 0.9) * s
        mesh.rings = 32
        mesh.ring_segments = 6
        torus.mesh = mesh
        torus.material_override = glow
        torus.rotation = Vector3(deg_to_rad(18.0 + i * 22.0), 0.0, deg_to_rad(i * 35.0))
        torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        torus.visibility_range_end = 220.0
        observatory_ring.add_child(torus)
    var star_light := OmniLight3D.new()
    star_light.name = "ObservatoryLight"
    star_light.light_color = Color("#9FE8FF")
    star_light.light_energy = 2.0
    star_light.omni_range = 16.0
    star_light.position = top + Vector3.UP * 2.0
    add_child(star_light)
    # Sân đấu đỉnh: vòng bệ đá thấp quanh khoảng phẳng (boss Người Giữ Sao).
    var arena: Vector2 = _poi2("peak_boss")
    var parts_arena: Array[Array] = []
    for i in 12:
        if i in [5, 6]:
            continue  # lối vào từ đường mòn phía nam
        var a: float = TAU * float(i) / 12.0
        parts_arena.append(["Pillar_Large_Base", cos(a) * 6.2, 0.0, sin(a) * 6.2, 0.0, 0.0])
        if i % 3 == 0:
            parts_arena.append(["Pillar_Large_Middle", cos(a) * 6.2, 1.0, sin(a) * 6.2, 30.0, 0.0])
    _merge_parts("SummitArena", parts_arena, 1.4, Vector3(arena.x, Layout.SUMMIT_HEIGHT, arena.y))
    for i in 12:
        if i in [5, 6]:
            continue
        var a: float = TAU * float(i) / 12.0
        var h: float = 2.8 if i % 3 == 0 else 1.4
        _collider("ArenaPillar_%d" % i, _cylinder(0.7, h), Vector3(arena.x + cos(a) * 6.2 * 1.4, Layout.SUMMIT_HEIGHT + h * 0.5, arena.y + sin(a) * 6.2 * 1.4))


# --- 3b. Điểm lưu bản đồ sao & cờ cầu nguyện dọc đèo gió ----------------------------------------
func _build_shrines_and_flags() -> void:
    # Bia bản đồ sao tại 2 Điểm Lưu + cạnh Học Giả Orin + mốc đường Trinh Sát Bren + thềm Đài Thiên Văn.
    if ResourceLoader.exists(PEAK_CUSTOM + "peak_starchart_plinth.glb"):
        var plinths: Array[Array] = [
            [_poi2("peak_shrine_1") + Vector2(-0.8, -2.0), 0.28, true],   # Điểm Lưu Trạm Gác (chừa 44,-221 và Bảng Ủy Thác 40,-217)
            [_poi2("peak_shrine_2") + Vector2(-1.4, -2.0), 0.22, true],   # Điểm Lưu Tàn Tích (chừa -19,-262 và Orin -15,-255)
            [Vector2(-17.8, -254.0), 0.42, false],                        # Bệ đọc bản đồ sao cạnh Học Giả Orin
            [Vector2(-54.2, -251.5), -0.22, false],                       # Mốc đường gần Trinh Sát Bren
            [Vector2(14.2, -301.8), -0.35, false],                        # Bia bản đồ sao phía đông thềm Đài Thiên Văn
        ]
        var p_xfs: Array[Transform3D] = []
        for idx in plinths.size():
            var spec: Array = plinths[idx]
            var at2: Vector2 = spec[0]
            var yaw: float = float(spec[1])
            p_xfs.append(_peak_xform(at2, yaw))
            var base := _grounded(at2)
            _collider("StarchartPlinthCol_%d" % idx, _box(Vector3(1.5, 2.8, 1.3)), base + Vector3.UP * 1.4, yaw)
            if bool(spec[2]):
                var light := OmniLight3D.new()
                light.name = "PeakShrineLight_%d" % idx
                light.light_color = Color("#A8DEFF")
                light.light_energy = 0.65
                light.omni_range = 5.5
                light.position = base + Vector3.UP * 2.4
                add_child(light)
        _place_peak_batch("PeakStarchartPlinths", "peak_starchart_plinth.glb", p_xfs, false, 85.0)

    # Dây cờ cầu nguyện gió bào ven đèo (đặt mép bắc/rìa đường mòn, không chắn lối đi hay camera +X/+Z).
    if ResourceLoader.exists(PEAK_CUSTOM + "peak_prayer_flags.glb"):
        var spans: Array[Array] = [
            [Vector2(2.5, -234.0), 0.24],    # Đèo Gió Bấc
            [Vector2(-66.5, -256.8), 0.14],  # Đèo Tây (phía bắc lối vào)
            [Vector2(-14.0, -278.0), 0.48],  # Lối tuyết từ Tàn Tích lên đỉnh
            [Vector2(18.0, -289.5), -0.55],  # Gió bấc ven đường lên Đài Thiên Văn
        ]
        var span_xfs: Array[Transform3D] = []
        for idx in spans.size():
            var spec: Array = spans[idx]
            var at2: Vector2 = spec[0]
            var yaw: float = float(spec[1])
            span_xfs.append(_peak_xform(at2, yaw))
            var b := Basis(Vector3.UP, yaw)
            var base := _grounded(at2)
            for sx: float in [-1.9, 1.9]:
                _collider("PrayerSpanPost_%d_%d" % [idx, int(sx + 2)], _cylinder(0.45, 3.2), base + b * Vector3(sx, 1.6, 0.0))
        _place_peak_batch("PeakPrayerFlags", "peak_prayer_flags.glb", span_xfs, false, 85.0)

    # Cột cờ cầu nguyện đơn + đèn lồng dọc các đoạn đèo hẹp và trạm gác.
    if ResourceLoader.exists(PEAK_CUSTOM + "peak_prayer_post.glb"):
        var posts: Array[Array] = [
            [Vector2(37.5, -203.0), 0.35],   # Đèo Sạt Lở (tây lối mòn)
            [Vector2(45.8, -204.2), -0.45],  # Đèo Sạt Lở (đông lối mòn)
            [Vector2(43.2, -212.5), 0.25],   # Rìa sân Trạm Gác
            [Vector2(41.5, -222.5), 0.30],   # Cạnh Điểm Lưu Trạm Gác
            [Vector2(10.5, -231.5), -0.45],  # Đèo Gió Bấc (đông)
            [Vector2(-3.5, -232.0), 0.55],   # Đèo Gió Bấc (tây)
            [Vector2(-72.0, -255.8), 0.20],  # Đèo Tây (mép bắc, chừa biển chỉ đường)
            [Vector2(-60.5, -251.2), 0.40],  # Sau lưng Trinh Sát Bren
            [Vector2(-45.2, -252.5), 0.65],  # Khúc cua lên cao nguyên
            [Vector2(-33.8, -259.5), 0.35],  # Rìa tây nam lối vào Tàn Tích
            [Vector2(2.5, -282.5), 0.22],    # Dốc tuyết lên đỉnh
            [Vector2(16.8, -285.8), -0.42],  # Cạnh đống lửa SummitFire
        ]
        var post_xfs: Array[Transform3D] = []
        for idx in posts.size():
            var spec: Array = posts[idx]
            var at2: Vector2 = spec[0]
            var yaw: float = float(spec[1])
            post_xfs.append(_peak_xform(at2, yaw))
            _collider("PrayerPostCol_%d" % idx, _cylinder(0.42, 3.2), _grounded(at2) + Vector3.UP * 1.6)
        _place_peak_batch("PeakPrayerPosts", "peak_prayer_post.glb", post_xfs, false, 80.0)


## Tường vô hình ở 3 cạnh đông/tây/bắc (cạnh nam do tường biên R1 lo, chừa khe đèo).
func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    # Mép tây/đông chừa khe 14 m ở đèo nối R8 Rừng Nấm (tây) và R9 Đồng Tuyết (đông).
    _edge_wall_with_gap("PeakEdgeWest", b.position.x + 0.8, b.position.y, b.end.y, Layout.WEST_PASS.y, 7.0)
    _edge_wall_with_gap("PeakEdgeEast", b.end.x - 0.8, b.position.y, b.end.y, Layout.EAST_PASS.y, 7.0)
    _collider("PeakEdgeNorth", _box(Vector3(b.size.x, 90, 1.5)), Vector3(b.get_center().x, 30, b.position.y + 0.8))


## Tường dọc theo x cố định từ z0 tới z1, bỏ đoạn [gap_z - half, gap_z + half].
func _edge_wall_with_gap(node_name: String, x: float, z0: float, z1: float, gap_z: float, half: float) -> void:
    var a_len: float = (gap_z - half) - z0
    var b_len: float = z1 - (gap_z + half)
    if a_len > 0.5:
        _collider(node_name + "A", _box(Vector3(1.5, 90, a_len)), Vector3(x, 30, z0 + a_len * 0.5))
    if b_len > 0.5:
        _collider(node_name + "B", _box(Vector3(1.5, 90, b_len)), Vector3(x, 30, gap_z + half + b_len * 0.5))


func _build_snowfall() -> void:
    _snow = GPUParticles3D.new()
    _snow.name = "Snowfall"
    _snow.amount = 220
    _snow.lifetime = 5.0
    _snow.emitting = false
    _snow.visibility_aabb = AABB(Vector3(-16, -14, -16), Vector3(32, 18, 32))
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(15, 0.5, 13)
    process.direction = Vector3(0.25, -1, 0)
    process.spread = 12.0
    process.initial_velocity_min = 1.4
    process.initial_velocity_max = 2.2
    process.gravity = Vector3(0.3, -0.4, 0)
    process.turbulence_enabled = true
    process.turbulence_noise_strength = 0.6
    process.scale_min = 0.6
    process.scale_max = 1.2
    _snow.process_material = process
    var quad := QuadMesh.new()
    quad.size = Vector2(0.09, 0.09)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1, 1, 1, 0.85)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    quad.material = mat
    _snow.draw_pass_1 = quad
    add_child(_snow)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "peak_chest_%02d" % i
        var at: Vector3 = _world.poi_position(id)
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(Vector2(at.x, at.z))
        add_child(chest)
        chest.build(Color("#B9C3CF"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_peak_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương trên núi", "action": Callable(host, "_claim_peak_chest").bind(id)})


# --- 4. NPC chương 4 ----------------------------------------------------------------------------
func _build_npcs(host: Node3D, capture: bool) -> void:
    var people: Array[Array] = [
        # id, model, texture, nghề, anim, câu nói vu vơ
        ["peak_scout", "Knight", "B", "Trinh sát làng", "Idle_A", "Gió trên đèo lạnh thấu xương. Đứng gần lửa mà thở."],
        ["peak_scholar", "Mage", "A", "Học giả thiên văn", "Idle_B", "Những tấm gương này từng dẫn ánh sao lên tận đỉnh núi."],
    ]
    for entry: Array in people:
        var id: String = entry[0]
        var npc_name: String = str(_world.poi(id).get("name", id))
        var npc: Resident = Resident.new()
        npc.name = id
        npc.position = _grounded(_poi2(id))
        npc.activity = entry[4]
        npc.before_boss = [entry[5]]
        npc.after_boss = [entry[5]]
        add_child(npc)
        var model: String = entry[1]
        npc.configure("res://assets/kaykit/adventurers/characters/%s.glb" % model,
            "res://assets/kaykit/adventurers_extra/%s_texture_alt_%s.png" % [model.to_lower(), entry[2]], "")
        npc.setup_speech()
        if id == "peak_scholar":
            ItemModels.hold(npc, "book_alchemy_2")
        var label: Label3D = _npc_label(npc, "%s\n%s" % [npc_name, entry[3]], 2.75, 24)
        label.visibility_range_end = 25.0
        npc.speech_offset = 3.55
        var marker: Label3D = _npc_label(npc, "!", 4.28, 44)
        marker.modulate = CozyTheme.AMBER
        marker.hide()
        if not capture:
            npcs.append({"node": npc, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
                "quest_marker": marker, "action": Callable(host, "_talk_peak_npc").bind(id)})


func _npc_label(parent: Node3D, caption: String, y: float, size_px: int) -> Label3D:
    var label: Label3D = Label3D.new()
    label.text = caption
    label.position.y = y
    label.font_size = size_px
    label.modulate = CozyTheme.CREAM
    label.outline_size = 8
    label.outline_modulate = CozyTheme.OUTLINE
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)
    return label


# --- 5. Câu đố Gương Ánh Sao ------------------------------------------------------------------
func _build_mirror_puzzle(capture: bool) -> void:
    _ruins_base = Vector3(Layout.PLATEAU.x, Layout.PLATEAU_HEIGHT, Layout.PLATEAU.y)
    _beam_material = StandardMaterial3D.new()
    _beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _beam_material.albedo_color = Color(1.0, 0.86, 0.5, 0.85)
    _beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    var pedestal_mat := _flat_material(Color("#6A717C"))
    var gold := _flat_material(Color("#C9A25A"))
    gold.metallic = 0.3
    gold.roughness = 0.45
    var use_custom_mirror: bool = ResourceLoader.exists(PEAK_CUSTOM + "peak_star_mirror.glb") and ResourceLoader.exists(PEAK_CUSTOM + "peak_mirror_pedestal.glb")
    var mirror_loaded: Dictionary = _peak_mesh("peak_star_mirror.glb", false) if use_custom_mirror else {}
    var ped_xfs: Array[Transform3D] = []
    # Pha Lê Mặt Trời: nguồn sáng, trên bệ đá phía tây tàn tích.
    var emitter_at: Vector3 = _mirror_world(MIRROR_EMITTER)
    emitter_at.y = Layout.height(MIRROR_EMITTER + Layout.PLATEAU)
    if use_custom_mirror:
        ped_xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.05, 1.72, 1.05)), emitter_at))
    else:
        _pedestal("SunCrystalPedestal", emitter_at, 0.55, 1.0, pedestal_mat)
    var sun := _crystal("SunCrystal", Color("#FFC861"), 3.2)
    sun.position = Vector3(emitter_at.x, _ruins_base.y + BEAM_HEIGHT, emitter_at.z)
    var sun_light := OmniLight3D.new()
    sun_light.light_color = Color("#FFC861")
    sun_light.light_energy = 1.2
    sun_light.omni_range = 5.0
    sun_light.position = sun.position
    add_child(sun_light)
    # 3 gương xoay được trên bệ.
    for i in MIRROR_SPOTS.size():
        var at: Vector3 = _mirror_world(MIRROR_SPOTS[i])
        if use_custom_mirror:
            ped_xfs.append(Transform3D(Basis.IDENTITY, at))
        else:
            _pedestal("MirrorPedestal_%d" % i, at, 0.5, 0.55, pedestal_mat)
        var pivot := Node3D.new()
        pivot.name = "Mirror_%d" % i
        pivot.position = at + Vector3.UP * 0.55
        add_child(pivot)
        if not mirror_loaded.is_empty():
            var m_node := MeshInstance3D.new()
            m_node.name = "StarMirrorMesh"
            m_node.mesh = mirror_loaded["mesh"] as Mesh
            m_node.transform = mirror_loaded["local"] as Transform3D
            m_node.visibility_range_end = 85.0
            pivot.add_child(m_node)
        else:
            var frame := MeshInstance3D.new()
            var frame_mesh := BoxMesh.new()
            frame_mesh.size = Vector3(1.3, 1.45, 0.12)
            frame.mesh = frame_mesh
            frame.material_override = gold
            frame.position = Vector3(0, BEAM_HEIGHT - 0.55, -0.02)
            pivot.add_child(frame)
            var glass := MeshInstance3D.new()
            var glass_mesh := BoxMesh.new()
            glass_mesh.size = Vector3(1.1, 1.25, 0.04)
            glass.mesh = glass_mesh
            var silver := StandardMaterial3D.new()
            silver.albedo_color = Color("#C8D8E8")
            silver.metallic = 0.6
            silver.roughness = 0.12
            silver.emission_enabled = true
            silver.emission = Color("#6E8FB0")
            silver.emission_energy_multiplier = 0.35
            glass.material_override = silver
            glass.position = Vector3(0, BEAM_HEIGHT - 0.55, 0.05)
            pivot.add_child(glass)
        pivot.rotation.y = _mirror_yaw(mirror_states[i])
        _mirror_nodes.append(pivot)
        _collider("MirrorBody_%d" % i, _cylinder(0.55, 2.0), at + Vector3.UP * 1.0)
        if not capture:
            npcs.append({"node": pivot, "prompt": "Xoay gương", "action": Callable(self, "rotate_mirror").bind(i)})
    # Pha lê đích trước cổng sao.
    var target_at: Vector3 = _mirror_world(MIRROR_TARGET)
    if use_custom_mirror:
        ped_xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.95, 1.68, 0.95)), target_at))
        _place_peak_batch("PeakMirrorPedestals", "peak_mirror_pedestal.glb", ped_xfs, false, 85.0)
    else:
        _pedestal("TargetPedestal", target_at, 0.45, 0.9, pedestal_mat)
    _target_crystal = _crystal("StarGateCrystal", Color("#7FA8D8"), 0.4)
    _target_crystal.position = Vector3(target_at.x, _ruins_base.y + BEAM_HEIGHT, target_at.z)
    _target_light = OmniLight3D.new()
    _target_light.light_color = Color("#9FE8FF")
    _target_light.light_energy = 0.0
    _target_light.omni_range = 9.0
    _target_light.position = _target_crystal.position + Vector3.UP * 0.6
    add_child(_target_light)
    _beam_root = Node3D.new()
    _beam_root.name = "MirrorBeams"
    add_child(_beam_root)
    _update_beam()


func _mirror_world(local: Vector2) -> Vector3:
    return _ruins_base + Vector3(local.x, 0.0, local.y)


func _mirror_yaw(state: int) -> float:
    # Pháp tuyến (cos θ, sin θ) trên (x, z) = trục +z cục bộ quay quanh Y một góc 90° − θ.
    return deg_to_rad(90.0 - 45.0 * float(state))


func _pedestal(node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius * 0.85
    mesh.bottom_radius = radius
    mesh.height = height + 0.3
    mesh.radial_segments = 8
    mesh_node.mesh = mesh
    mesh_node.material_override = material
    mesh_node.position = at + Vector3.UP * (height - 0.3) * 0.5
    mesh_node.visibility_range_end = 70.0
    add_child(mesh_node)


func _crystal(node_name: String, color: Color, emission: float) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    var mesh := SphereMesh.new()
    mesh.radius = 0.32
    mesh.height = 0.95
    mesh.radial_segments = 6
    mesh.rings = 2
    node.mesh = mesh
    node.material_override = _flat_material(color, emission)
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node


func rotate_mirror(index: int) -> void:
    if mirror_solved or index < 0 or index >= _mirror_nodes.size():
        return
    mirror_states[index] = (mirror_states[index] + 1) % 8
    var pivot: Node3D = _mirror_nodes[index]
    var tween := pivot.create_tween()
    var target_yaw: float = pivot.rotation.y + _angle_step(pivot.rotation.y, _mirror_yaw(mirror_states[index]))
    tween.tween_property(pivot, "rotation:y", target_yaw, 0.25).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(_update_beam)
    if is_inside_tree():
        Sfx.at(&"ui_click", pivot.global_position)


func _angle_step(from: float, to: float) -> float:
    return wrapf(to - from, -PI, PI)


## Trả về true nếu tia sáng tới được pha lê đích với các hướng gương hiện tại.
func trace_beam(states: Array[int] = mirror_states) -> Array[Vector2]:
    var points: Array[Vector2] = [MIRROR_EMITTER]
    var pos: Vector2 = MIRROR_EMITTER
    var dir: Vector2 = MIRROR_EMIT_DIR
    for _bounce in 8:
        var best_t: float = 18.0
        var hit: int = -2  # -2 = không trúng gì, -1 = pha lê đích, ≥0 = gương
        var nodes: Array[Vector2] = MIRROR_SPOTS.duplicate()
        nodes.append(MIRROR_TARGET)
        for k in nodes.size():
            var rel: Vector2 = nodes[k] - pos
            var t: float = rel.dot(dir)
            if t < 0.3 or t >= best_t or absf(rel.cross(dir)) > 0.45:
                continue
            best_t = t
            hit = k if k < MIRROR_SPOTS.size() else -1
        pos = pos + dir * best_t
        points.append(pos)
        if hit == -1:
            points.append(Vector2(INF, INF))  # dấu: đã trúng đích
            return points
        if hit == -2:
            return points
        var theta: float = deg_to_rad(45.0 * float(states[hit]))
        var n := Vector2(cos(theta), sin(theta))
        if dir.dot(n) > -0.1:
            return points  # chiếu vào lưng gương: tắt
        dir = (dir - 2.0 * dir.dot(n) * n).normalized()
        dir = Vector2(roundf(dir.x), roundf(dir.y)).normalized()
    return points


func _update_beam() -> void:
    for child: Node in _beam_root.get_children():
        child.queue_free()
    var points: Array[Vector2] = trace_beam()
    var solved: bool = points.size() > 0 and points[-1] == Vector2(INF, INF)
    if solved:
        points.remove_at(points.size() - 1)
    var y: float = _ruins_base.y + BEAM_HEIGHT
    for i in range(1, points.size()):
        var a: Vector3 = _mirror_world(points[i - 1])
        var b: Vector3 = _mirror_world(points[i])
        a.y = y
        b.y = y
        var length: float = a.distance_to(b)
        if length < 0.05:
            continue
        var seg := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(0.09, 0.09, length)
        seg.mesh = box
        seg.material_override = _beam_material
        seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _beam_root.add_child(seg)
        seg.position = (a + b) * 0.5
        seg.basis = Basis.looking_at(b - a, Vector3.UP)
    if solved and not mirror_solved:
        set_mirrors_solved(true)
        if is_inside_tree():
            Sfx.at(&"magic_cast", _target_crystal.global_position)
            VFX.fireflies(self, _target_crystal.position, Vector3(1.5, 1.5, 1.5)).amount = 24
        mirrors_solved.emit()


## Khôi phục từ save (không phát signal).
func set_mirrors_solved(value: bool) -> void:
    mirror_solved = value
    if value:
        for i in _mirror_nodes.size():
            mirror_states[i] = MIRROR_SOLUTION[i]
            _mirror_nodes[i].rotation.y = _mirror_yaw(MIRROR_SOLUTION[i])
    if _target_crystal != null:
        _target_crystal.material_override = _flat_material(Color("#BFF2FF") if value else Color("#7FA8D8"), 4.0 if value else 0.4)
        _target_light.light_energy = 2.4 if value else 0.0
    if value and _beam_root != null:
        _update_beam()


# --- 6. Phong ấn sao trên đỉnh (mở khi tới nhiệm vụ boss) ---------------------------------------
func _build_summit_seal() -> void:
    var arena: Vector2 = _poi2("peak_boss")
    _seal = MeshInstance3D.new()
    _seal.name = "SummitSeal"
    var dome := SphereMesh.new()
    dome.radius = SEAL_RADIUS
    dome.height = 8.0
    dome.is_hemisphere = true
    dome.radial_segments = 32
    dome.rings = 10
    _seal.mesh = dome
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.45, 0.85, 1.0, 1.0);
void fragment() {
    float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
    float bands = smoothstep(0.92, 1.0, sin(UV.y * 60.0 + TIME * 1.5) * 0.5 + 0.5);
    float stars = step(0.985, fract(sin(dot(floor(UV * vec2(90.0, 30.0)), vec2(12.9898, 78.233))) * 43758.5453));
    ALBEDO = tint.rgb;
    ALPHA = clamp(rim * 0.55 + bands * 0.12 + stars * 0.6 + 0.03, 0.0, 1.0);
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    _seal.material_override = mat
    _seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _seal.position = Vector3(arena.x, Layout.SUMMIT_HEIGHT - 0.2, arena.y)
    _seal.visibility_range_end = 220.0
    add_child(_seal)
    _seal_light = OmniLight3D.new()
    _seal_light.light_color = Color("#7FD8FF")
    _seal_light.light_energy = 1.2
    _seal_light.omni_range = 14.0
    _seal_light.position = _seal.position + Vector3.UP * 4.0
    add_child(_seal_light)
    # Vòng tường vô hình theo mép vòm: chặn người chơi vào sân đấu khi phong ấn còn.
    _seal_body = StaticBody3D.new()
    _seal_body.name = "SummitSealBody"
    _seal_body.position = _seal.position
    add_child(_seal_body)
    var sides: int = 20
    for i in sides:
        var a: float = TAU * (float(i) + 0.5) / float(sides)
        var col := CollisionShape3D.new()
        # Cao 16 m, đáy thấp hơn đỉnh 9 m: mép nam (đường mòn) thấp hơn sân đấu vài mét.
        col.shape = _box(Vector3(TAU * SEAL_RADIUS / float(sides) + 0.4, 16.0, 0.6))
        col.position = Vector3(cos(a), 0.0, sin(a)) * SEAL_RADIUS + Vector3.DOWN * 1.0
        col.rotation.y = -a + PI * 0.5
        _seal_body.add_child(col)


## Phong ấn chỉ là hình ảnh: đóng = vòm sao phát sáng phủ sân đấu, mở = tan dần.
func set_summit_seal(open: bool) -> void:
    if _seal == null:
        return
    if open == not _seal.visible:
        return
    _seal_body.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
    if not open:
        _seal.visible = true
        _seal.scale = Vector3.ONE
        _seal_light.visible = true
        return
    _seal_light.visible = false
    if not is_inside_tree():
        _seal.visible = false
        return
    var tween := _seal.create_tween()
    tween.tween_property(_seal, "scale", Vector3(1.15, 0.05, 1.15), 1.2).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(_seal.hide)


## Người chơi đang kẹt trong vòm phong ấn (vd. tải save)? Trả về điểm ngay ngoài lối vào phía nam, ngược lại INF.
func seal_exit_for(at: Vector3) -> Vector3:
    if _seal_body == null or _seal_body.process_mode == Node.PROCESS_MODE_DISABLED:
        return Vector3.INF
    var center: Vector2 = Vector2(_seal.position.x, _seal.position.z)
    if Vector2(at.x, at.z).distance_to(center) > SEAL_RADIUS + 0.5:
        return Vector3.INF
    var out: Vector2 = center + Vector2(0.0, SEAL_RADIUS + 2.5)
    return _grounded(out) + Vector3.UP * 0.3


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Học Giả Orin (Chương 5 · tàn tích Đỉnh Tinh Tú).
## Fix B: quanh Orin toàn sườn dốc + bãi Golem (peak_spawn_2) ở bắc → chốt thềm phẳng đông nam Orin
## (4 góc chân lệch ~0.2 m, cách mép bãi quái ~11.6 m, cách điểm tương tác ≥ 5 m, cách Orin ~11 m).
const STORY_LYRA_SPOT := Vector2(-8.5, -264.0)

func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Học Giả Orin",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p),
        Vector3(STORY_LYRA_SPOT.x, Layout.height(STORY_LYRA_SPOT), STORY_LYRA_SPOT.y))
