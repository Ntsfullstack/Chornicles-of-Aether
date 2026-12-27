extends "res://prototype/world/regions/region_builder.gd"
## R8 Rừng Nấm Phát Quang (cấp 32–42): thung lũng dốc bắc nối Đầm Lầy (cửa nam) và Đỉnh Tinh Tú (đèo đông).
## Nấm khổng lồ phát sáng dựng bằng code, cây cổ thụ tối, rễ, cỏ tím, hồ nước đen, Trại Thợ Hái Nấm,
## Tàn Tích Mũ Đỏ (tinh anh), Hõm Nữ Hoàng Nấm (boss), bào tử trôi.

const NameTag := preload("res://prototype/world/name_tag.gd")
const Layout := preload("res://prototype/world/regions/r8_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/mushroom_ground.gdshader")
const Resident := preload("res://prototype/world/village_resident.gd")
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const ART := "res://assets/custom/environment/mushroom/"
const HEX := "res://assets/kaykit/hexagon_extra/"
const CHARS := "res://assets/kaykit/adventurers/characters/"
## Màu mũ nấm khổng lồ: tím, lam ngọc, hồng, vàng hổ phách.
const CAP_COLORS: Array[Color] = [Color("#8E63E8"), Color("#38C9C0"), Color("#E46FB4"), Color("#F0B54A")]

var streamer := WorldStreamer.new()
var _world: WorldData
var _toon := ShaderMaterial.new()
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
var _shrines: Dictionary[String, Vector3] = {}
var _trunks: StaticBody3D


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    _toon.shader = preload("res://world/shared/vegetation.gdshader")
    _toon.set_shader_parameter("use_vertex_color", true)
    _toon.set_shader_parameter("sun_wrap", 0.35)
    _toon.set_shader_parameter("occlude", true)
    streamer.name = "MushroomStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _trunks = StaticBody3D.new()
    _trunks.name = "MushroomTrunks"
    add_child(_trunks)
    _build_pool()
    _build_giant_mushrooms()
    _build_scatter()
    _build_camp()
    _build_ruins()
    _build_hollow()
    _build_glow()
    _build_signs()
    _build_shrines(host, capture)
    _build_chests(host, capture)
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    _build_edge_walls()
    if capture:
        streamer.load_all()


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "MushroomChunk_%d_%d" % [coord.x, coord.y]
    var origin: Vector2 = _bounds.position + Vector2(coord * streamer.chunk_size)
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


# --- tiện ích ---------------------------------------------------------------------------------
func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, Layout.height(at), at.y)


func _poi2(id: String) -> Vector2:
    var p: Vector3 = _world.poi_position(id)
    return Vector2(p.x, p.z)


func _flat_material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.85
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission
    return material


func _collider(node_name: String, shape: Shape3D, at: Vector3, yaw: float = 0.0) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    var col := CollisionShape3D.new()
    col.shape = shape
    body.position = at
    body.rotation.y = yaw
    body.add_child(col)
    add_child(body)
    return body


func _box(size: Vector3) -> BoxShape3D:
    var b := BoxShape3D.new()
    b.size = size
    return b


func _cylinder(radius: float, height: float) -> CylinderShape3D:
    var c := CylinderShape3D.new()
    c.radius = radius
    c.height = height
    return c


func _label(parent: Node3D, caption: String, y: float, size_px: int) -> Label3D:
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


## Gộp mọi mesh của một cảnh glTF/tscn thành 1 mesh cao `height` mét, gốc ở đáy.
func _scaled_mesh(path: String, height: float) -> Mesh:
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate()
    var parts := SurfaceTool.new()
    parts.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sources: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        sources.push_front(model)
    for source: MeshInstance3D in sources:
        var xf: Transform3D = source.transform
        var parent: Node = source.get_parent()
        while parent is Node3D and parent != model:
            xf = (parent as Node3D).transform * xf
            parent = parent.get_parent()
        if source.mesh != null:
            for i in source.mesh.get_surface_count():
                parts.append_from(source.mesh, i, xf)
    model.free()
    var combined: ArrayMesh = parts.commit()
    if combined == null or combined.get_surface_count() == 0:
        return null
    var box: AABB = combined.get_aabb()
    if box.size.y <= 0.001:
        return null
    var k: float = height / box.size.y
    var pivot: Vector3 = box.get_center()
    pivot.y = box.position.y
    var result := SurfaceTool.new()
    result.begin(Mesh.PRIMITIVE_TRIANGLES)
    result.append_from(combined, 0, Transform3D(Basis.from_scale(Vector3.ONE * k), -pivot * k))
    result.generate_normals()
    return with_lods(result.commit())


func _art(label: String, key: String, at: Vector3, yaw: float = 0.0) -> Node3D:
    var node := _asset(label, ART + key + ".glb", at, 1.0, yaw)
    if node != null:
        for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
            part.material_override = _toon
            part.visibility_range_end = 120.0
    return node


## Thân cao 6 m, bán kính va chạm 0,99 m. Giữ vị trí, độ nghiêng và seed.
func _clusters(label: String, key: String, transforms: Array[Transform3D], distance: float, energy: float) -> bool:
    var path := ART + key + ".glb"
    if not ResourceLoader.exists(path):
        return false
    var scene := load(path) as PackedScene
    if scene == null:
        return false
    var model := scene.instantiate()
    var part := model.find_child("*", true, false) as MeshInstance3D
    var mesh: Mesh = part.mesh if part else null
    model.free()
    if mesh == null:
        return false
    var glow := ShaderMaterial.new()
    glow.shader = preload("res://assets/custom/environment/mushroom/glowcap.gdshader")
    glow.set_shader_parameter("energy", energy)
    var scaled: Array[Transform3D] = []
    for xf in transforms:
        scaled.append(xf.scaled_local(Vector3(1.0 / 3.3, 1.0 / 6.0, 1.0 / 3.3)))
    chunked_multimesh(self, label, mesh, scaled, glow, distance)
    return true


func _asset(node_name: String, path: String, at: Vector3, scale_value: float, yaw: float = 0.0) -> Node3D:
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
    return node


## Chỗ trống để rải: trong vùng, xa đường mòn, xa các điểm mốc, không dưới nước, không vách dốc.
func _clear_spot(at: Vector2, path_gap: float, keep_scale: float = 1.0) -> bool:
    if not _bounds.grow(-5.0).has_point(at) or Layout.path_distance(at) < path_gap:
        return false
    var h: float = Layout.height(at)
    if h < Layout.WATER_Y + 0.15:
        return false
    var slope: float = maxf(absf(Layout.height(at + Vector2(1.2, 0)) - h), absf(Layout.height(at + Vector2(0, 1.2)) - h)) / 1.2
    if slope > 0.55:
        return false
    for poi: Dictionary in _world.region_pois(Layout.ID):
        if str(poi.get("type")) == "spawn_zone":
            continue
        var p: Array = poi.get("pos", [])
        var radius: float = 9.0 if str(poi.get("type")) in ["camp", "shrine", "npc", "dungeon_gate"] else 5.0
        if at.distance_to(Vector2(float(p[0]), float(p[2]))) < radius * keep_scale:
            return false
    return true


# --- hồ nước đen ------------------------------------------------------------------------------
func _build_pool() -> void:
    var water := MeshInstance3D.new()
    water.name = "BlackPool"
    var plane := PlaneMesh.new()
    plane.size = Vector2(34, 34)
    water.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.05, 0.07, 0.12, 0.9)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.roughness = 0.06
    mat.metallic = 0.3
    mat.emission_enabled = true
    mat.emission = Color("#2A2060")
    mat.emission_energy_multiplier = 0.25
    water.material_override = mat
    water.position = Vector3(Layout.POOL.x, Layout.WATER_Y, Layout.POOL.y)
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)


# --- nấm khổng lồ phát sáng --------------------------------------------------------------------
## Một mesh nấm: thân trụ thon + mũ bán cầu dẹt + vành dưới mũ; màu đỉnh để 1 vật liệu tô được cả hai.
func _giant_mushroom_mesh(cap: Color) -> Mesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var stem := CylinderMesh.new()
    stem.top_radius = 0.22
    stem.bottom_radius = 0.34
    stem.height = 1.0
    stem.radial_segments = 8
    stem.rings = 1
    var head := SphereMesh.new()
    head.radius = 0.62
    head.height = 0.62
    head.is_hemisphere = true
    head.radial_segments = 12
    head.rings = 4
    var gills := CylinderMesh.new()
    gills.top_radius = 0.6
    gills.bottom_radius = 0.3
    gills.height = 0.08
    gills.radial_segments = 12
    gills.rings = 1
    var parts: Array = [
        [stem, Transform3D(Basis(), Vector3(0, 0.5, 0)), Color("#B9AC93")],
        [gills, Transform3D(Basis(), Vector3(0, 0.98, 0)), cap.lightened(0.45)],
        [head, Transform3D(Basis.from_scale(Vector3(1.0, 0.75, 1.0)), Vector3(0, 0.99, 0)), cap],
    ]
    for part: Array in parts:
        var arrays: Array = (part[0] as PrimitiveMesh).get_mesh_arrays()
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        var xf: Transform3D = part[1]
        for idx: int in indices:
            st.set_color(part[2])
            st.set_normal((xf.basis * normals[idx]).normalized())
            st.add_vertex(xf * verts[idx])
    return st.commit()


func _build_giant_mushrooms() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 8801
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.7
    material.emission_enabled = true
    material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
    material.emission = Color(1, 1, 1)
    material.emission_energy_multiplier = 0.3
    for c: int in CAP_COLORS.size():
        var transforms: Array[Transform3D] = []
        var tries: int = 0
        while transforms.size() < 18 and tries < 900:
            tries += 1
            var at := Vector2(rng.randf_range(_bounds.position.x + 6, _bounds.end.x - 6), rng.randf_range(_bounds.position.y + 6, _bounds.end.y - 6))
            # Dày ở lòng rừng/hõm (phát quang), thưa ở vùng thấp phía nam.
            # Xa đường mòn (mũ nấm che nhân vật khi camera nhìn chéo từ trên).
            if rng.randf() > 0.25 + Layout.glow(at) * 0.75 or not _clear_spot(at, 10.0, 1.4):
                continue
            var height: float = rng.randf_range(4.0, 7.5)
            var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height * 0.55, height, height * 0.55))
            basis = Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.12)) * basis
            transforms.append(Transform3D(basis, _grounded(at) + Vector3.DOWN * 0.2))
            var col := CollisionShape3D.new()
            col.shape = _cylinder(0.3 * height * 0.55, height)
            col.position = _grounded(at) + Vector3.UP * height * 0.5
            _trunks.add_child(col)
        var key := "moon_cluster" if c % 2 else "orchid_cluster"
        if _clusters("GiantMushrooms_%d" % c, key, transforms, 160.0, 0.72):
            continue
        var mesh: Mesh = _giant_mushroom_mesh(CAP_COLORS[c])
        var mat := material.duplicate() as StandardMaterial3D
        chunked_multimesh(self, "GiantMushrooms_%d" % c, mesh, transforms, mat, 160.0, true)


# --- cây, rễ, nấm nhỏ, cỏ, đá -------------------------------------------------------------------
func _build_scatter() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 8802
    # [tên, đường dẫn, số lượng, cao m, màu, bán kính va chạm, khoảng cách tới đường]
    var kinds: Array[Array] = [
        ["DarkTrees", TREES + "ancient_tree_1_001.tscn", 26, 9.0, Color("#2F4A44"), 0.55, 6.0],
        ["DarkTrees2", TREES + "ancient_tree_2_001.tscn", 18, 10.0, Color("#3A3E5C"), 0.6, 6.0],
        ["Roots", TREES + "root_1_001.tscn", 26, 1.4, Color("#4A3B33"), 0.0, 2.5],
        ["Mushrooms", NATURE + "Mushroom_Common.gltf", 110, 0.9, Color("#C978C6"), 0.0, 1.6],
        ["Laetiporus", NATURE + "Mushroom_Laetiporus.gltf", 60, 0.8, Color("#E3A24E"), 0.0, 1.6],
        ["Boulders", ROCKS + "rock_big_b_dark_2.tscn", 22, 2.4, Color("#47454F"), 0.9, 4.0],
        ["PurpleGrass", TREES + "grass_purple_group.tscn", 150, 0.6, Color("#7A55A8"), 0.0, 1.4],
        ["BlueGrass", TREES + "grass__blue_group.tscn", 110, 0.6, Color("#3E8C9A"), 0.0, 1.4],
    ]
    for kind: Array in kinds:
        var mesh: Mesh = _scaled_mesh(str(kind[1]), float(kind[3]))
        if mesh == null:
            continue
        var transforms: Array[Transform3D] = []
        var solid: bool = float(kind[5]) > 0.0
        for j in int(kind[2]) * 5:
            if transforms.size() >= int(kind[2]):
                break
            var at := Vector2(rng.randf_range(_bounds.position.x + 5, _bounds.end.x - 5), rng.randf_range(_bounds.position.y + 5, _bounds.end.y - 5))
            if not _clear_spot(at, float(kind[6]), 1.0 if solid else 0.5):
                continue
            var variation: float = rng.randf_range(0.75, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * variation), _grounded(at) + Vector3.DOWN * 0.1))
            if solid:
                var col := CollisionShape3D.new()
                col.shape = _cylinder(float(kind[5]) * variation, 2.4)
                col.position = _grounded(at) + Vector3.UP * 1.2
                _trunks.add_child(col)
        chunked_multimesh(self, str(kind[0]), mesh, transforms, _flat_material(kind[4]), 150.0 if solid else 60.0, solid)


# --- Trại Thợ Hái Nấm ---------------------------------------------------------------------------
func _tent(label: String, key: String, old: String, anchor: Vector2, offset: Vector2, yaw: float, old_yaw: float) -> void:
    var at := _grounded(Layout.CAMP + offset)
    if _art(label, key, at, yaw) == null:
        at = _grounded(Layout.CAMP + anchor)
        _asset(label, HEX + old, at, 2.2, old_yaw)
    _collider(label + "Body", _cylinder(1.6, 3.0), at + Vector3.UP * 1.5)


func _build_camp() -> void:
    var center: Vector3 = _grounded(Layout.CAMP)
    _tent("CampTentA", "saffron_tent", "building_tent_yellow.gltf", Vector2(-5.5, -3), Vector2(-5.8, -1.8), 1.25, 0.6)
    _tent("CampTentB", "indigo_tent", "building_tent_blue.gltf", Vector2(5.5, -4), Vector2(7, -11), -0.1, -0.5)
    var hut := _grounded(Layout.CAMP + Vector2(-12, -4))
    if _art("PickerHut", "picker_hut", hut, 1.25):
        _collider("PickerHutBody", _cylinder(1.88, 3.25), hut + Vector3.UP * 1.45)
    for offset: Vector2 in [Vector2(-9, -7), Vector2(3.5, -10)]:
        var at := _grounded(Layout.CAMP + offset)
        if _art("DryingRack", "drying_rack", at, -0.75):
            _collider("RackBody", _box(Vector3(2.62, 2.2, 0.88)), at + Vector3.UP * 0.94, -0.75)
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.position = center + Vector3(0, 0.3, 1.5)
        fire.scale = Vector3.ONE * 0.45
        add_child(fire)
    var light := OmniLight3D.new()
    light.light_color = Color("#FFB36A")
    light.light_energy = 1.1
    light.omni_range = 9.0
    light.position = center + Vector3(0, 1.8, 1.5)
    add_child(light)


# --- Tàn Tích Mũ Đỏ (tinh anh) --------------------------------------------------------------------
func _build_ruins() -> void:
    var stone := _flat_material(Color("#6C6A73"))
    var moss := _flat_material(Color("#4D6A4A"))
    for i in 7:
        var a: float = TAU * float(i) / 7.0
        var at: Vector2 = Layout.RUINS + Vector2(cos(a), sin(a)) * 8.5
        var height: float = 2.2 + float(i % 3) * 0.9
        var base := _grounded(at)
        # Hai mảng tường phía bắc, giữ các trụ hẹp ở lối vào và phía máy quay.
        if i in [4, 5]:
            var yaw := 1.08 if i == 4 else 0.05
            if _art("RedcapWall%d" % i, "redcap_wall", base, yaw):
                _collider("WallBody%d" % i, _box(Vector3(4.92, 3.6, 1.02)), base + Vector3.UP * 1.4, yaw)
                _collider("RuinPillar_%d" % i, _cylinder(0.6, height), base + Vector3.UP * height * 0.5)
                continue
        var pier := _art("RedcapPier%d" % i, "redcap_pier", base, 0.22 + 0.39 * (i % 3))
        if pier:
            pier.scale.y = height / 3.36
            _collider("RuinPillar_%d" % i, _cylinder(0.6, height), base + Vector3.UP * height * 0.5)
            continue
        var pillar := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.45
        cyl.bottom_radius = 0.6
        cyl.height = height
        cyl.radial_segments = 6
        pillar.mesh = cyl
        pillar.material_override = stone if i % 2 == 0 else moss
        pillar.position = _grounded(at) + Vector3.UP * height * 0.5
        pillar.rotation.z = (0.08 if i % 2 == 0 else -0.05)
        add_child(pillar)
        _collider("RuinPillar_%d" % i, _cylinder(0.6, height), pillar.position)


# --- Hõm Nữ Hoàng Nấm (boss) ------------------------------------------------------------------------
func _build_hollow() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 8803
    var arch := _grounded(Layout.HOLLOW + Vector2(0, -10.5))
    if _art("QueenArch", "queen_arch", arch):
        for x in [-3.58, 3.58]:
            _collider("ArchFoot", _cylinder(0.95, 3.5), arch + Vector3(x, 1.6, 0))
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.emission_enabled = true
    material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
    material.emission = Color(1, 1, 1)
    material.emission_energy_multiplier = 0.9
    var transforms: Array[Transform3D] = []
    for i in 14:
        var a: float = TAU * float(i) / 14.0 + rng.randf_range(-0.1, 0.1)
        var at: Vector2 = Layout.HOLLOW + Vector2(cos(a), sin(a)) * (Layout.HOLLOW_RADIUS * 1.35)
        if Layout.path_distance(at) < 9.0:
            continue  # chừa lối vào hõm theo đường mòn
        var height: float = rng.randf_range(7.0, 11.0)
        transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height * 0.55, height, height * 0.55)), _grounded(at) + Vector3.DOWN * 0.3))
        var col := CollisionShape3D.new()
        col.shape = _cylinder(0.3 * height * 0.55, height)
        col.position = _grounded(at) + Vector3.UP * height * 0.5
        _trunks.add_child(col)
    if not _clusters("HollowRing", "orchid_cluster", transforms, 170.0, 1.15):
        chunked_multimesh(self, "HollowRing", _giant_mushroom_mesh(Color("#B05CF0")), transforms, material, 170.0, true)


# --- ánh sáng phát quang + bào tử trôi ----------------------------------------------------------------
func _build_glow() -> void:
    for spot: Vector2 in [Layout.GROVE, Layout.GROVE + Vector2(-14, -10), Layout.GROVE + Vector2(12, 8), Layout.HOLLOW]:
        var light := OmniLight3D.new()
        light.light_color = Color("#9C7CFF") if spot != Layout.HOLLOW else Color("#C77DFF")
        light.light_energy = 1.4
        light.omni_range = 16.0
        light.position = _grounded(spot) + Vector3.UP * 4.0
        light.shadow_enabled = false
        add_child(light)
    for spot: Vector2 in [Layout.GROVE, Layout.HOLLOW, Layout.CAMP + Vector2(0, -22)]:
        var spores := GPUParticles3D.new()
        spores.name = "Spores"
        spores.amount = 70
        spores.lifetime = 7.0
        spores.preprocess = 7.0
        spores.visibility_aabb = AABB(Vector3(-22, -2, -22), Vector3(44, 14, 44))
        var process := ParticleProcessMaterial.new()
        process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
        process.emission_box_extents = Vector3(20, 3, 20)
        process.direction = Vector3(0, 1, 0)
        process.spread = 40.0
        process.initial_velocity_min = 0.1
        process.initial_velocity_max = 0.35
        process.gravity = Vector3(0, 0.02, 0)
        process.turbulence_enabled = true
        process.turbulence_noise_strength = 0.6
        process.scale_min = 0.6
        process.scale_max = 1.2
        spores.process_material = process
        var quad := QuadMesh.new()
        quad.size = Vector2(0.12, 0.12)
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.75, 0.6, 1.0, 0.85)
        quad.material = mat
        spores.draw_pass_1 = quad
        spores.position = _grounded(spot) + Vector3.UP * 2.0
        add_child(spores)


# --- biển báo vùng ở cửa nam và đèo đông -----------------------------------------------------------
func _build_signs() -> void:
    for spec: Array in [["mushroom_gate", Vector2(4.5, 0)], ["mushroom_pass", Vector2(0, 4.5)]]:
        var at: Vector2 = _poi2(str(spec[0])) + spec[1]
        var post := Node3D.new()
        post.name = "Sign_" + str(spec[0])
        post.position = _grounded(at)
        add_child(post)
        var pole := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(0.18, 2.2, 0.18)
        pole.mesh = box
        pole.material_override = _flat_material(Color("#6B4A2E"))
        pole.position.y = 1.1
        post.add_child(pole)
        var plank := MeshInstance3D.new()
        var board := BoxMesh.new()
        board.size = Vector3(1.6, 0.6, 0.08)
        plank.mesh = board
        plank.material_override = _flat_material(Color("#8C6A44"))
        plank.position.y = 1.9
        post.add_child(plank)
        _label(post, "Rừng Nấm Phát Quang\nVùng cấp 32–42", 2.75, 26).visibility_range_end = 30.0


# --- điểm lưu, rương, NPC, tường biên ---------------------------------------------------------------
func _build_shrines(host: Node3D, capture: bool) -> void:
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "shrine"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_poi2(id))
        _shrines[id] = at
        var node := Node3D.new()
        node.name = id
        node.position = at
        add_child(node)
        var stone := MeshInstance3D.new()
        var pillar := CylinderMesh.new()
        pillar.top_radius = 0.3
        pillar.bottom_radius = 0.55
        pillar.height = 1.6
        pillar.radial_segments = 6
        stone.mesh = pillar
        stone.material_override = _flat_material(Color("#4F4A5C"))
        stone.position.y = 0.8
        node.add_child(stone)
        var gem := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.26
        sphere.height = 0.65
        sphere.radial_segments = 6
        sphere.rings = 2
        gem.mesh = sphere
        gem.position.y = 1.9
        gem.material_override = _flat_material(Color("#B48CFF"), 2.4)
        node.add_child(gem)
        _label(node, str(poi.name), 2.7, 26).visibility_range_end = 26.0
        _collider(id + "Body", _cylinder(0.6, 1.6), at + Vector3.UP * 0.8)
        if not capture and host.has_method("_use_mushroom_shrine"):
            npcs.append({"node": node, "prompt": "Lưu và hồi máu", "action": Callable(host, "_use_mushroom_shrine").bind(id)})


func shrine_respawn(id: String) -> Vector3:
    var at: Vector3 = _shrines.get(id, _grounded(_poi2("mushroom_gate")))
    return at + Vector3(1.2, 0.6, 1.2)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "mushroom_chest_%02d" % i
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(_poi2(id))
        add_child(chest)
        chest.build(Color("#9C7CD8"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_mushroom_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương rừng nấm", "action": Callable(host, "_claim_mushroom_chest").bind(id)})


func _build_npcs(host: Node3D, capture: bool) -> void:
    var specs: Array[Array] = [
        ["mushroom_herbalist", "Thợ hái nấm", "Nấm phát sáng ăn được — trừ loại màu tím. Loại tím ăn ngươi trước.", CHARS + "Rogue_Hooded.glb", 1.0],
        ["mushroom_scholar", "Học giả bào tử", "Bào tử ở đây mang theo ký ức của Aether. Ta đang ghi chép lại từng làn sương sáng.", CHARS + "Mage.glb", 1.0],
    ]
    for spec: Array in specs:
        var id: String = spec[0]
        var npc_name: String = str(_world.poi(id).get("name", id))
        var message: String = spec[2]
        var npc: Resident = Resident.new()
        npc.name = id
        npc.position = _grounded(_poi2(id))
        npc.activity = "Idle_B"
        npc.before_boss = [message]
        npc.after_boss = [message]
        add_child(npc)
        npc.configure(str(spec[3]), "", "")
        npc.scale = Vector3.ONE * float(spec[4])
        npc.setup_speech()
        NameTag.attach(npc, npc_name, str(spec[1]), 2.75 * maxf(1.0, float(spec[4])))
        if not capture and host.has_method("_talk_mushroom_npc"):
            npcs.append({"node": npc, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
                "action": Callable(host, "_talk_mushroom_npc").bind(id, message)})


## Tường vô hình ở rìa tây/bắc; rìa nam chừa cửa từ Đầm Lầy, rìa đông chừa đèo sang Đỉnh Tinh Tú.
func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    _collider("MushroomEdgeWest", _box(Vector3(1.5, 80, b.size.y)), Vector3(b.position.x + 0.8, 20, b.get_center().y))
    _collider("MushroomEdgeNorth", _box(Vector3(b.size.x, 80, 1.5)), Vector3(b.get_center().x, 20, b.position.y + 0.8))
    var gate_x: float = Layout.SOUTH_GATE.x
    var west_len: float = (gate_x - 9.0) - b.position.x
    var east_len: float = b.end.x - (gate_x + 9.0)
    _collider("MushroomEdgeSouthA", _box(Vector3(west_len, 80, 1.5)), Vector3(b.position.x + west_len * 0.5, 20, b.end.y - 0.8))
    _collider("MushroomEdgeSouthB", _box(Vector3(east_len, 80, 1.5)), Vector3(b.end.x - east_len * 0.5, 20, b.end.y - 0.8))
    var pass_z: float = Layout.EAST_PASS.y
    var north_len: float = (pass_z - 7.0) - b.position.y
    var south_len: float = b.end.y - (pass_z + 7.0)
    _collider("MushroomEdgeEastA", _box(Vector3(1.5, 80, north_len)), Vector3(b.end.x - 0.8, 20, b.position.y + north_len * 0.5))
    _collider("MushroomEdgeEastB", _box(Vector3(1.5, 80, south_len)), Vector3(b.end.x - 0.8, 20, b.end.y - south_len * 0.5))


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Học Giả Bào Tử Ilsa (Chương 4 · Rừng Nấm Phát Quang).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Học Giả Bào Tử Ilsa",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
