extends "res://prototype/world/regions/region_builder.gd"
## Đỉnh Tinh Tú (R4): địa hình chunk + cây thông MegaKit + trạm gác, tàn tích thiên văn, đài thiên văn.

const Layout := preload("res://prototype/world/regions/r4_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/mountain_ground.gdshader")
const TEMPLE := "res://assets/quaternius/modular_temple/"
const PROPS := "res://assets/quaternius/fantasy_props/"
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
    _build_snowfall()
    _campfire("RuinsFire", Vector2(-17, -258))
    _campfire("SummitFire", Vector2(15, -283))
    add_child(NatureVegetation.new().setup(Layout.ID))
    _build_chests(host, capture)
    _build_npcs(host, capture)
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


# --- 1. Trạm gác bỏ hoang ở chân núi ---------------------------------------------------------
func _build_guardpost() -> void:
    var center: Vector2 = _poi2("peak_guardpost")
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
    var base: Vector3 = Vector3(center.x, Layout.PLATEAU_HEIGHT + 0.08, center.y)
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
    # Pha Lê Mặt Trời: nguồn sáng, trên bệ đá phía tây tàn tích.
    var emitter_at: Vector3 = _mirror_world(MIRROR_EMITTER)
    emitter_at.y = Layout.height(MIRROR_EMITTER + Layout.PLATEAU)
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
        _pedestal("MirrorPedestal_%d" % i, at, 0.5, 0.55, pedestal_mat)
        var pivot := Node3D.new()
        pivot.name = "Mirror_%d" % i
        pivot.position = at + Vector3.UP * 0.55
        add_child(pivot)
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
