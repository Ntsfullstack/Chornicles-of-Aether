extends "res://prototype/world/regions/region_builder.gd"
## R9 Đồng Tuyết Gió Bấc (cấp 50–60): cao nguyên tuyết phía đông Đỉnh Tinh Tú. Cửa đèo tây, Hồ Băng Gương,
## Làng Bỏ Hoang Băng Giá (bà lão Sigrid), Pháo Đài Băng (tinh anh), Hang Vua Người Tuyết (boss),
## vịnh băng đông nam với Cảng Gió Bấc (lái tàu Hanne, tàu ra Quần Đảo). Tuyết rơi theo người chơi.

const NameTag := preload("res://prototype/world/name_tag.gd")
const Layout := preload("res://prototype/world/regions/r9_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/snow_ground.gdshader")
const Resident := preload("res://prototype/world/village_resident.gd")
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const ART := "res://assets/custom/environment/snowfield/"
const HEX := "res://assets/kaykit/hexagon_extra/"
const CHARS := "res://assets/kaykit/adventurers/characters/"

var streamer := WorldStreamer.new()
var _world: WorldData
var _toon := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
var _shrines: Dictionary[String, Vector3] = {}
var _trunks: StaticBody3D
var _snow: GPUParticles3D


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    _toon.shader = preload("res://world/shared/vegetation.gdshader")
    _toon.set_shader_parameter("use_vertex_color", true)
    _toon.set_shader_parameter("sun_wrap", 0.35)
    _toon.set_shader_parameter("occlude", true)
    _glow.shader = preload("res://assets/custom/environment/snowfield/frost_glow.gdshader")
    _glow.set_shader_parameter("energy", 0.68)
    streamer.name = "SnowStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _trunks = StaticBody3D.new()
    _trunks.name = "SnowTrunks"
    add_child(_trunks)
    _build_water()
    _build_scatter()
    _build_village()
    _build_fort()
    _build_den()
    _build_harbor(host, capture)
    _build_snowfall()
    _build_signs()
    _build_shrines(host, capture)
    _build_chests(host, capture)
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    _build_edge_walls()
    if capture:
        streamer.load_all()


## Tuyết rơi theo người chơi trong vùng.
func follow(at: Vector3) -> void:
    if _snow == null:
        return
    var inside: bool = _bounds.has_point(Vector2(at.x, at.z)) and at.y > 6.0
    _snow.emitting = inside
    if inside:
        _snow.global_position = at + Vector3(0, 9.0, -2.0)


func set_graphics(level: String) -> void:
    if _snow == null:
        return
    var counts := {"low": 90, "medium": 170, "high": 260}
    _snow.amount = int(counts.get(level, 260))


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "SnowChunk_%d_%d" % [coord.x, coord.y]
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


func _art(label: String, key: String, at: Vector3, yaw: float = 0.0, scale_value: float = 1.0,
        use_glow: bool = false, range_end: float = 140.0) -> Node3D:
    var node := _asset(label, ART + key + ".glb", at, scale_value, yaw)
    if node != null:
        var mat: ShaderMaterial = _glow if use_glow else _toon
        for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
            part.material_override = mat
            part.visibility_range_end = range_end
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return node


func _art_mesh(key: String) -> Mesh:
    var path := ART + key + ".glb"
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate()
    var part := model.find_child("*", true, false) as MeshInstance3D
    var mesh: Mesh = part.mesh if part != null else null
    model.free()
    return mesh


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


# --- hồ băng + biển vịnh ---------------------------------------------------------------------------
func _build_water() -> void:
    var ice := MeshInstance3D.new()
    ice.name = "FrozenLake"
    var disc := CylinderMesh.new()
    disc.top_radius = Layout.LAKE_RADIUS * 1.05
    disc.bottom_radius = Layout.LAKE_RADIUS * 1.05
    disc.height = 0.12
    disc.radial_segments = 32
    ice.mesh = disc
    var ice_mat := StandardMaterial3D.new()
    ice_mat.albedo_color = Color("#BFE6F5")
    ice_mat.roughness = 0.08
    ice_mat.metallic = 0.2
    ice.material_override = ice_mat
    ice.position = Vector3(Layout.LAKE.x, Layout.LAKE_ICE + 0.05, Layout.LAKE.y)
    ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ice)
    var sea := MeshInstance3D.new()
    sea.name = "FjordSea"
    var plane := PlaneMesh.new()
    plane.size = Vector2(90, 90)
    sea.mesh = plane
    var sea_mat := StandardMaterial3D.new()
    sea_mat.albedo_color = Color(0.2, 0.42, 0.55, 0.88)
    sea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sea_mat.roughness = 0.1
    sea.material_override = sea_mat
    sea.position = Vector3(_bounds.end.x - 15.0, Layout.WATER_Y, _bounds.end.y - 15.0)
    sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sea)


# --- cây, đá, bụi tuyết ----------------------------------------------------------------------------
func _build_scatter() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 9902
    # [tên, đường dẫn, số lượng, cao m, màu, bán kính va chạm, khoảng cách tới đường]
    var kinds: Array[Array] = [
        ["WinterTrees", TREES + "ancient_tree_winter_1_001.tscn", 34, 8.5, Color("#A8B9CB"), 0.55, 6.0],
        ["WinterTrees2", TREES + "ancient_tree_winter_2_001.tscn", 24, 9.5, Color("#98AABF"), 0.6, 6.0],
        ["Pines", TREES + "pine_3.tscn", 40, 7.0, Color("#35534C"), 0.45, 5.0],
        ["WinterShrubs", TREES + "garden_plant_winter.tscn", 90, 1.0, Color("#AFC0D2"), 0.0, 1.8],
        ["WinterShrubs2", TREES + "garden_plant_winter_2.tscn", 70, 0.9, Color("#9FB3C8"), 0.0, 1.8],
        ["Boulders", ROCKS + "rock_big_b_gray_2.tscn", 30, 2.6, Color("#6E7684"), 1.0, 4.0],
        ["Stones", ROCKS + "rock_medium_3.tscn", 60, 0.9, Color("#7C8492"), 0.0, 1.6],
        ["FrostGrass", TREES + "grass__blue_group.tscn", 90, 0.5, Color("#6FA3BC"), 0.0, 1.4],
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
            if Layout.on_ice(at) or Layout.height(at) < 2.0 or not _clear_spot(at, float(kind[6]), 1.0 if solid else 0.5):
                continue
            var variation: float = rng.randf_range(0.75, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * variation), _grounded(at) + Vector3.DOWN * 0.1))
            if solid:
                var col := CollisionShape3D.new()
                col.shape = _cylinder(float(kind[5]) * variation, 2.4)
                col.position = _grounded(at) + Vector3.UP * 1.2
                _trunks.add_child(col)
        chunked_multimesh(self, str(kind[0]), mesh, transforms, _flat_material(kind[4]), 150.0 if solid else 60.0, solid)


## Nhà KayKit phủ tuyết: tô vật liệu sáng lạnh cho mọi mesh.
func _snowy(node: Node3D, tint: Color) -> void:
    if node == null:
        return
    for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = 0.8
        mesh.material_override = mat


# --- Làng Bỏ Hoang Băng Giá ----------------------------------------------------------------------------
func _build_village() -> void:
    # [blender_key, fallback_hex, offset, yaw, collider_radius]
    var houses: Array[Array] = [
        ["nordic_cottage_a", "building_home_A_blue", Vector2(-10, -6), 0.4, 2.6],
        ["nordic_cottage_b", "building_home_B_blue", Vector2(9, -8), -0.5, 2.6],
        ["ruined_cottage", "building_destroyed", Vector2(-12, 7), 1.2, 2.5],
        ["nordic_cottage_a", "building_home_A_yellow", Vector2(12, 8), 2.6, 2.6],
        ["frost_chapel", "building_church_blue", Vector2(0, -16), 0.0, 3.0],
    ]
    for i: int in houses.size():
        var spec: Array = houses[i]
        var at: Vector2 = Layout.VILLAGE + spec[2]
        var pos := _grounded(at) + Vector3.DOWN * 0.1
        var house := _art("VillageHouse_%d" % i, str(spec[0]), pos, float(spec[3]), 1.08, false, 150.0)
        if house == null:
            house = _asset("VillageHouse_%d" % i, HEX + str(spec[1]) + ".gltf", _grounded(at) + Vector3.DOWN * 0.15, 3.2, float(spec[3]))
            if i == 2:
                _snowy(house, Color("#7E7670"))
        _collider("VillageHouseBody_%d" % i, _cylinder(float(spec[4]), 5.0), _grounded(at) + Vector3.UP * 2.5)
    var light := OmniLight3D.new()
    light.light_color = Color("#FFC27A")
    light.light_energy = 1.35
    light.omni_range = 12.0
    light.shadow_enabled = false
    light.position = _grounded(Layout.VILLAGE + Vector2(6, 6)) + Vector3.UP * 2.0
    add_child(light)
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.position = _grounded(Layout.VILLAGE + Vector2(6, 6)) + Vector3.UP * 0.3
        fire.scale = Vector3.ONE * 0.42
        add_child(fire)


# --- Pháo Đài Băng (tinh anh) ----------------------------------------------------------------------------
func _build_fort() -> void:
    var left_at := _grounded(Layout.FORT + Vector2(-9, -6))
    var right_at := _grounded(Layout.FORT + Vector2(9, -6))
    if _art("FortTowerA", "ice_tower", left_at, 0.2, 1.0, false, 170.0) == null:
        _snowy(_asset("FortTowerA", HEX + "building_tower_A_blue.gltf", left_at, 3.4, 0.0), Color("#8D9AAA"))
    if _art("FortTowerB", "ice_tower", right_at, -0.2, 1.0, false, 170.0) == null:
        _snowy(_asset("FortTowerB", HEX + "building_tower_A_blue.gltf", right_at, 3.4, 0.0), Color("#8D9AAA"))
    _collider("FortTowerABody", _cylinder(2.2, 8.0), left_at + Vector3.UP * 4.0)
    _collider("FortTowerBBody", _cylinder(2.2, 8.0), right_at + Vector3.UP * 4.0)
    var wall_base := _grounded(Layout.FORT + Vector2(0, -8))
    if _art("FortWall", "ice_wall", wall_base, 0.0, 1.0, false, 170.0) == null:
        var wall := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(16, 3.2, 1.2)
        wall.mesh = box
        wall.material_override = _flat_material(Color("#8794A4"))
        wall.position = wall_base + Vector3.UP * 1.6
        add_child(wall)
    _collider("FortWallBody", _box(Vector3(16, 3.2, 1.2)), wall_base + Vector3.UP * 1.6)


# --- Hang Vua Người Tuyết (boss) + Cụm Tinh Thể Băng ----------------------------------------------------
func _build_den() -> void:
    # Vòm hang băng khổng lồ ngay chân vách tuyết phía bắc lòng chảo boss (hướng nam về phía người chơi).
    var arch_2d := Layout.DEN + Vector2(0, -5.6)
    var arch_at := Vector3(arch_2d.x, Layout.DEN_HEIGHT - 0.15, arch_2d.y)
    if _art("YetiDenArch", "yeti_den_arch", arch_at, 0.0, 1.15, false, 180.0) != null:
        for sx in [-4.2, 4.2]:
            _collider("DenArchPillar", _cylinder(1.6, 5.5), arch_at + Vector3(sx, 2.7, 0))
    var mesh: Mesh = _scaled_mesh(ROCKS + "rock_big_b_gray_2.tscn", 5.5)
    if mesh != null:
        var transforms: Array[Transform3D] = []
        for i in 12:
            var a: float = TAU * float(i) / 12.0
            var at: Vector2 = Layout.DEN + Vector2(cos(a), sin(a)) * (Layout.DEN_RADIUS * 1.35)
            # Chừa đường vào phía nam và khoảng trống cho vòm băng phía bắc.
            if Layout.path_distance(at) < 8.0 or at.distance_to(arch_2d) < 8.5:
                continue
            transforms.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (1.0 + float(i % 3) * 0.2)), _grounded(at) + Vector3.DOWN * 0.4))
            var col := CollisionShape3D.new()
            col.shape = _cylinder(2.0, 5.0)
            col.position = _grounded(at) + Vector3.UP * 2.5
            _trunks.add_child(col)
        chunked_multimesh(self, "DenRing", mesh, transforms, _flat_material(Color("#717C8A")), 170.0, true)
    # 1 batch MultiMesh duy nhất cho cụm tinh thể băng quanh Hồ Băng Gương, Hang Boss và Pháo Đài.
    var spire_mesh := _art_mesh("ice_spire")
    if spire_mesh != null:
        var spires: Array[Transform3D] = []
        for spec: Array in [
            # Quanh Hồ Băng Gương
            [Layout.LAKE + Vector2(-15.5, -6.0), 1.15, 0.4],
            [Layout.LAKE + Vector2(15.2, -9.0), 1.25, 1.7],
            [Layout.LAKE + Vector2(16.0, 6.5), 1.0, -0.8],
            [Layout.LAKE + Vector2(-13.5, 11.0), 1.1, 2.4],
            [Layout.LAKE + Vector2(2.0, -16.8), 1.35, 0.9],
            # Viền Hang Vua Người Tuyết
            [Layout.DEN + Vector2(-13.8, -8.0), 1.2, 0.5],
            [Layout.DEN + Vector2(13.8, -8.0), 1.25, -0.7],
            [Layout.DEN + Vector2(-15.2, 4.5), 1.05, 1.9],
            [Layout.DEN + Vector2(15.2, 4.5), 1.1, -2.1],
            # Hai bên Pháo Đài Băng
            [Layout.FORT + Vector2(-14.5, -3.5), 1.15, 0.8],
            [Layout.FORT + Vector2(14.5, -3.5), 1.15, -1.2],
        ]:
            var pos2: Vector2 = spec[0]
            var sc: float = float(spec[1])
            var yaw: float = float(spec[2])
            spires.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), _grounded(pos2) + Vector3.DOWN * 0.15))
        chunked_multimesh(self, "GlacialSpires", spire_mesh, spires, _glow, 160.0, false)


# --- Cảng Gió Bấc ---------------------------------------------------------------------------------------
func _build_harbor(host: Node3D, capture: bool) -> void:
    var pier_pos := Vector3(Layout.HARBOR.x + 2.0, Layout.WATER_Y - 0.15, Layout.HARBOR.y + 3.0)
    if _art("HarborDocks", "frost_pier", pier_pos, 0.8, 1.05, false, 160.0) == null:
        _snowy(_asset("HarborDocks", HEX + "building_docks_blue.gltf", Vector3(Layout.HARBOR.x + 2.0, Layout.WATER_Y + 0.1, Layout.HARBOR.y + 3.0), 3.2, 0.8), Color("#9C8466"))
    var ship_pos := Vector3(Layout.HARBOR.x + 8.6, Layout.WATER_Y + 0.05, Layout.HARBOR.y + 8.6)
    var boat := _art("FerryShip", "icebreaker_ship", ship_pos, 0.75, 1.05, false, 170.0)
    if boat == null:
        boat = _asset("FerryShip", HEX + "boat.gltf", Vector3(Layout.HARBOR.x + 8.0, Layout.WATER_Y + 0.05, Layout.HARBOR.y + 9.0), 4.0, 0.8)
    if boat != null:
        boat.set_meta("ferry", true)
    var beacon := OmniLight3D.new()
    beacon.light_color = Color("#FFCA74")
    beacon.light_energy = 1.15
    beacon.omni_range = 12.0
    beacon.shadow_enabled = false
    beacon.position = pier_pos + Vector3(0.0, 4.2, 0.0)
    add_child(beacon)


# --- tuyết rơi --------------------------------------------------------------------------------------------
func _build_snowfall() -> void:
    _snow = GPUParticles3D.new()
    _snow.name = "Snowfall"
    var counts := {"low": 90, "medium": 170, "high": 260}
    _snow.amount = int(counts.get(GraphicsSettings.current(), 260))
    _snow.lifetime = 5.0
    _snow.emitting = false
    _snow.visibility_aabb = AABB(Vector3(-16, -14, -16), Vector3(32, 18, 32))
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(15, 0.5, 13)
    process.direction = Vector3(0.45, -1, 0)
    process.spread = 14.0
    process.initial_velocity_min = 1.6
    process.initial_velocity_max = 2.6
    process.gravity = Vector3(0.6, -0.4, 0)
    process.turbulence_enabled = true
    process.turbulence_noise_strength = 0.7
    process.scale_min = 0.6
    process.scale_max = 1.3
    _snow.process_material = process
    var quad := QuadMesh.new()
    quad.size = Vector2(0.1, 0.1)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1, 1, 1, 0.9)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    quad.material = mat
    _snow.draw_pass_1 = quad
    add_child(_snow)


# --- biển báo vùng ---------------------------------------------------------------------------------------
func _build_signs() -> void:
    for spec: Array in [["snow_gate", Vector2(0, 5.0), 0.0], ["snow_harbor", Vector2(-6.5, -5.5), -0.6]]:
        var at: Vector2 = _poi2(str(spec[0])) + spec[1]
        var post := _art("Sign_" + str(spec[0]), "frost_signpost", _grounded(at), float(spec[2]), 1.0, false, 90.0)
        if post == null:
            post = Node3D.new()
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
        _label(post, "Đồng Tuyết Gió Bấc\nVùng cấp 50–60", 3.0, 26).visibility_range_end = 30.0


# --- điểm lưu, rương, NPC, tường biên ---------------------------------------------------------------
func _build_shrines(host: Node3D, capture: bool) -> void:
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "shrine"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_poi2(id))
        _shrines[id] = at
        var node := _art(id, "frost_shrine", at, 0.0, 1.05, true, 120.0)
        if node == null:
            node = Node3D.new()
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
            stone.material_override = _flat_material(Color("#5F6672"))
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
            gem.material_override = _flat_material(Color("#8FD8FF"), 2.4)
            node.add_child(gem)
        _label(node, str(poi.name), 3.25, 26).visibility_range_end = 26.0
        _collider(id + "Body", _cylinder(0.85, 2.4), at + Vector3.UP * 1.2)
        if not capture and host.has_method("_use_snow_shrine"):
            npcs.append({"node": node, "prompt": "Lưu và hồi máu", "action": Callable(host, "_use_snow_shrine").bind(id)})


func shrine_respawn(id: String) -> Vector3:
    var at: Vector3 = _shrines.get(id, _grounded(_poi2("snow_gate")))
    return at + Vector3(1.2, 0.6, 1.2)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "snow_chest_%02d" % i
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(_poi2(id))
        add_child(chest)
        chest.build(Color("#B9C9D8"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_snow_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương đồng tuyết", "action": Callable(host, "_claim_snow_chest").bind(id)})


func _build_npcs(host: Node3D, capture: bool) -> void:
    var specs: Array[Array] = [
        ["snow_survivor", "Người sống sót của làng", "Mùa đông năm ấy không bao giờ tan. Người Tuyết xuống núi và làng ta thành băng.", CHARS + "Knight.glb", 1.0],
        ["snow_ferryman", "Lái tàu phá băng", "Tàu của ta phá được băng mỏng. Đưa ta giấy thông hành, ta chở ngươi ra Quần Đảo.", CHARS + "Barbarian.glb", 1.0],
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
        if not capture and host.has_method("_talk_snow_npc"):
            var action: Callable = Callable(host, "_talk_snow_npc").bind(id, message)
            var prompt: String = "Nói với " + npc_name
            if id == "snow_ferryman":
                prompt = "Đi tàu phá băng ra Quần Đảo"
            npcs.append({"node": npc, "home_yaw": 0.0, "prompt": prompt, "npc_name": npc_name, "action": action})


## Tường vô hình ở rìa bắc/nam và đông (trừ vịnh); rìa tây chừa cửa đèo từ Đỉnh Tinh Tú.
func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    _collider("SnowEdgeNorth", _box(Vector3(b.size.x, 90, 1.5)), Vector3(b.get_center().x, 30, b.position.y + 0.8))
    var south_len: float = (Layout.SEA_X - 40.0) - b.position.x
    _collider("SnowEdgeSouth", _box(Vector3(south_len, 90, 1.5)), Vector3(b.position.x + south_len * 0.5, 30, b.end.y - 0.8))
    var east_len: float = (Layout.SEA_Z - 40.0) - b.position.y
    _collider("SnowEdgeEast", _box(Vector3(1.5, 90, east_len)), Vector3(b.end.x - 0.8, 30, b.position.y + east_len * 0.5))
    var gate_z: float = Layout.WEST_GATE.y
    var north_len: float = (gate_z - 8.0) - b.position.y
    var south_part: float = b.end.y - (gate_z + 8.0)
    _collider("SnowEdgeWestA", _box(Vector3(1.5, 90, north_len)), Vector3(b.position.x + 0.8, 30, b.position.y + north_len * 0.5))
    _collider("SnowEdgeWestB", _box(Vector3(1.5, 90, south_part)), Vector3(b.position.x + 0.8, 30, b.end.y - south_part * 0.5))
    # Biển ở vịnh: tường nước nông ngoài mép (tàu đưa đi, không bơi ra khơi).
    _collider("SnowSeaEast", _box(Vector3(1.5, 30, 40.0)), Vector3(b.end.x - 0.8, 10, b.end.y - 20.0))
    _collider("SnowSeaSouth", _box(Vector3(40.0, 30, 1.5)), Vector3(b.end.x - 20.0, 10, b.end.y - 0.8))


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Bà Lão Sigrid (Chương 6 · làng Đồng Tuyết).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Bà Lão Sigrid",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
