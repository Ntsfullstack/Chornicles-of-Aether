class_name R1ForestBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")
const GROUNDS := preload("res://world/shared/ground.gdshader")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const LOG_A := "res://assets/kaykit/resources/models/Wood_Log_A.gltf"
const LOG_B := "res://assets/kaykit/resources/models/Wood_Log_B.gltf"
const DECK_TILE := "res://assets/kaykit/dungeon/models/floor_wood_large.gltf"
const LANTERN := "res://assets/kaykit/halloween/models/post_lantern.gltf"
const H := "res://assets/kaykit/halloween/models/"
const D := "res://assets/kaykit/dungeon/models/"
const P := "res://assets/kaykit/hexagon/decoration/props/"

var streamer := WorldStreamer.new()
var _world: WorldData
var _bounds: Rect2
var _chunk_size: int
var _scatter: Dictionary
var _scattered_meshes: Dictionary[String, Mesh] = {}
var _ground_material := ShaderMaterial.new()
var _wood: Material

func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _chunk_size = _world.chunk_size(Layout.ID)
    _scatter = Scatter.load_points()
    _ground_material.shader = GROUNDS
    _ground_material.set_shader_parameter("splat", load(Layout.DIR + "splat.png"))
    _wood = _material(Color("#8D6543"))
    streamer.name = "WorldStreamer"
    streamer.configure(_bounds, _chunk_size, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    var water := MeshInstance3D.new()
    water.name = "Suối Lam"
    water.mesh = load(Layout.DIR + "stream.res") as Mesh
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)
    _bridge(capture)
    _meteor(capture)
    _graveyard()
    _camp(capture)
    _viewpoint()
    _gate(capture)
    for x in [-78.5, 78.5]:
        _box_collision(Vector3(x, 10, -115), Vector3(1.5, 38, 160))
    _box_collision(Vector3(0, 10, -193.5), Vector3(160, 38, 2))
    for x in [-44.5, 44.5]:
        _box_collision(Vector3(x, 7, -36), Vector3(71, 32, 1.2))
    if capture:
        streamer.load_all()

func _make_chunk(coord: Vector2i, data: Chunk) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
    var origin := _bounds.position + Vector2(coord * _chunk_size)
    chunk.position = Vector3(origin.x, 0, origin.y)
    var ground := MeshInstance3D.new()
    ground.mesh = data.mesh
    ground.material_override = _ground_material
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(ground)
    var body := StaticBody3D.new()
    body.name = "Terrain"
    body.collision_layer = 1 | 8
    var shape := CollisionShape3D.new()
    shape.shape = data.ground
    shape.position = Vector3(_chunk_size * 0.5, 0, _chunk_size * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = data.navigation
    chunk.add_child(nav)
    var plants: Dictionary = _scatter.get(Scatter.key(coord), {})
    for species: Dictionary in Scatter.SPECIES:
        var points: Array = plants.get(species.id, [])
        if not points.is_empty():
            _add_vegetation(chunk, body, species, points)
    return chunk

func _add_vegetation(chunk: Node3D, body: StaticBody3D, species: Dictionary, points: Array) -> void:
    var mesh := _vegetation_mesh(species)
    if mesh == null:
        return
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.mesh = mesh
    instances.instance_count = points.size()
    var aabb := AABB()
    var trunk_radius := float(species.get("trunk", 0.0))
    for i in points.size():
        var point: Array = points[i]
        var at := Vector3(point[0], point[1], point[2])
        var size := float(point[4])
        var transform := Transform3D(Basis(Vector3.UP, float(point[3])).scaled(Vector3.ONE * size), at)
        instances.set_instance_transform(i, transform)
        var footprint := transform * mesh.get_aabb()
        aabb = footprint if i == 0 else aabb.merge(footprint)
        if trunk_radius > 0.0:
            var cylinder := CylinderShape3D.new()
            cylinder.radius = trunk_radius * size
            cylinder.height = size * 2.2
            var shape := CollisionShape3D.new()
            shape.shape = cylinder
            shape.position = at + Vector3.UP * cylinder.height * 0.5
            body.add_child(shape)
    instances.custom_aabb = aabb.grow(0.35)
    var node := MultiMeshInstance3D.new()
    node.name = species.id
    node.multimesh = instances
    # The shader fades individual plants on Mobile. Range culling then omits the whole batch.
    var distance := float(species.get("range", 0.0))
    if distance > 0.0:
        node.visibility_range_end = distance + aabb.size.length() * 0.5
        node.visibility_range_end_margin = 3.0
        node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(node)

func _vegetation_mesh(species: Dictionary) -> Mesh:
    var id: String = species.id
    if _scattered_meshes.has(id):
        return _scattered_meshes[id]
    var scene := load(str(species.path)) as PackedScene
    if scene == null:
        return null
    var model := scene.instantiate()
    var geometry := model.find_children("*", "MeshInstance3D", true, false)
    var source := model as MeshInstance3D
    if source == null and not geometry.is_empty():
        source = geometry.front() as MeshInstance3D
    if source == null or source.mesh == null:
        model.free()
        return null
    var mesh := source.mesh.duplicate() as Mesh
    for surface in mesh.get_surface_count():
        var original := mesh.surface_get_material(surface) as StandardMaterial3D
        var material := ShaderMaterial.new()
        material.shader = VEGETATION
        material.set_shader_parameter("fade_distance", float(species.get("range", 0.0)))
        material.set_shader_parameter("wind", float(species.wind))
        if original != null:
            material.set_shader_parameter("color", original.albedo_color)
            material.set_shader_parameter("textured", original.albedo_texture != null)
            if original.albedo_texture != null:
                material.set_shader_parameter("albedo", original.albedo_texture)
            material.set_shader_parameter("alpha_cutout", original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
        mesh.surface_set_material(surface, material)
    model.free()
    _scattered_meshes[id] = mesh
    return mesh

func _bridge(capture: bool) -> void:
    var at := _world.poi_position("forest_bridge")
    # Cầu gỗ dựng từ mảnh asset KayKit (ván Resources, khúc gỗ, hàng rào Hexagon, cột đèn
    # Halloween). Mỗi loại mảnh vẽ chung một MultiMesh để không tăng draw call.
    var length := Layout.BRIDGE_HALF_LENGTH * 2.0 + 0.6
    var width := 3.6
    var rng := RandomNumberGenerator.new()
    rng.seed = 1105
    # Mặt cầu: 3 tấm sàn gỗ Dungeon 4×4 m (mặt trên ở y = +0.05 trong model).
    var deck_tiles: Array = []
    for n in 3:
        var z := -length * 0.5 + (float(n) + 0.5) * length / 3.0
        var tile_basis := Basis(Vector3.UP, PI * 0.5 * float(n % 2)).scaled(Vector3(width / 4.0, 1.0, length / 3.0 / 4.0))
        if n % 2 == 1:
            tile_basis = Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(width / 4.0, 1.0, length / 3.0 / 4.0))
        deck_tiles.append(Transform3D(tile_basis, at + Vector3(0.0, -0.05 + rng.randf_range(-0.01, 0.01), z)))
    _piece_multimesh(DECK_TILE, deck_tiles, "Mặt cầu")
    # Hai dầm gỗ dọc dưới mặt cầu (khúc gỗ dài 1.35 m theo z, kéo dài theo cầu).
    var beams: Array = []
    for x: float in [-1.25, 1.25]:
        beams.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 0.6, length / 1.35)), at + Vector3(x, -0.36, 0.0)))
    _piece_multimesh(LOG_A, beams, "Dầm cầu")
    # Cọc gỗ cắm xuống lòng suối: hai đầu + giữa nhịp (khúc gỗ dựng đứng).
    var piles: Array = []
    for z: float in [-length * 0.5 + 0.35, -1.9, 1.9, length * 0.5 - 0.35]:
        for x: float in [-1.7, 1.7]:
            var upright := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.55, 0.55, 2.6 / 1.35))
            piles.append(Transform3D(upright, at + Vector3(x, -0.85, z)))
    _piece_multimesh(LOG_B, piles, "Cọc cầu")
    # Lan can kiểu cầu gỗ mộc: cọc khúc gỗ đứng + tay vịn khúc gỗ nằm ngang.
    var posts: Array = []
    var handrails: Array = []
    var post_count := 5
    for side: float in [-1.0, 1.0]:
        var x := side * (width * 0.5 - 0.12)
        for n in post_count:
            var z := -length * 0.5 + 0.3 + float(n) * (length - 0.6) / float(post_count - 1)
            var upright := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.36, 0.36, 1.05 / 1.35))
            posts.append(Transform3D(upright, at + Vector3(x, 0.47, z)))
        handrails.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.3, 0.3, (length - 0.4) / 1.35)), at + Vector3(x, 0.95, 0.0)))
    _piece_multimesh(LOG_B, posts, "Cọc lan can")
    _piece_multimesh(LOG_B, handrails, "Tay vịn")
    # Hai cột đèn lồng ở hai đầu cầu (chéo nhau).
    if not capture:
        _prop(LANTERN, at + Vector3(-width * 0.5 - 0.4, 0.0, length * 0.5 + 0.3), 0.55, 0.0)
        _prop(LANTERN, at + Vector3(width * 0.5 + 0.4, 0.0, -length * 0.5 - 0.3), 0.55, PI)
    # Va chạm: mặt cầu phẳng + tường hai bên (lan can phía trên, kéo xuống tận lòng suối để
    # không chui vào gầm cầu từ dốc bờ).
    _box_collision(at - Vector3.UP * 0.08, Vector3(width, 0.16, length))
    for x: float in [-1.0, 1.0]:
        _box_collision(at + Vector3(x * (width * 0.5 + 0.1), -0.25, 0), Vector3(0.2, 4.5, length))
    _stream_banks(at.x, width * 0.5 + 0.35)
    if not capture:
        var link := NavigationLink3D.new()
        link.start_position = at + Vector3(0, 0.03, -Layout.BRIDGE_HALF_LENGTH)
        link.end_position = at + Vector3(0, 0.03, Layout.BRIDGE_HALF_LENGTH)
        add_child(link)

func _meteor(capture: bool) -> void:
    var at := _world.poi_position("meteor_crater")
    var crystal := StandardMaterial3D.new()
    crystal.albedo_color = Color("#56CBEB")
    crystal.emission_enabled = true
    crystal.emission = Color("#35ABE5")
    crystal.emission_energy_multiplier = 1.25
    for i in 7:
        var angle := float(i) * TAU / 7.0 + 0.1
        var offset := Vector3(cos(angle), 0, sin(angle))
        _prop(Scatter.NATURE + "Rock_Medium_2.gltf", at + offset * 7.6, 1.45, angle)
    for i in 5:
        var shard := CylinderMesh.new()
        shard.top_radius = 0.0
        shard.bottom_radius = 0.85 if i == 0 else 0.45
        shard.radial_segments = 5
        shard.rings = 0
        shard.height = 8.8 if i == 0 else 3.3 + i * 0.55
        var node := MeshInstance3D.new()
        node.mesh = shard
        node.material_override = crystal
        node.position = at + Vector3(1.0 + (i % 3) * 0.9, shard.height * 0.42, -5.0 + i * 0.52)
        node.rotation = Vector3(0.23 * sin(i), float(i), 0.13 * cos(i))
        add_child(node)
    if not capture:
        var glow := OmniLight3D.new()
        glow.position = at + Vector3(2.0, 2.5, -4.0)
        glow.light_color = Color("#62CDE9")
        glow.light_energy = 0.65
        glow.omni_range = 12.0
        add_child(glow)
        VFX.fireflies(self, at + Vector3(2.0, 2.1, -4.0), Vector3(5, 3, 5))

func _graveyard() -> void:
    var at := _world.poi_position("forest_graveyard")
    _prop(H + "arch_gate.gltf", at + Vector3(0, 0, 4.6), 1.1, 0.0)
    _prop(H + "crypt.gltf", at + Vector3(5.4, 0, -6.8), 1.05, -0.7)
    for side in [-1, 1]:
        for i in 6:
            var offset := Vector3(side * (3.2 + float(i % 3) * 2.25), 0, 1.8 + float(i / 3) * 3.6)
            _prop(H + ("gravestone.gltf" if i % 2 == 0 else "gravemarker_A.gltf"), at + offset, 1.05, 0.17 * side)
        for i in 3:
            _prop(H + "fence.gltf", at + Vector3(side * 10, 0, 1.7 + i * 3.4), 0.85, PI * 0.5)
        _prop(H + "tree_dead_medium.gltf", at + Vector3(side * 9.4, 0, 8.0), 1.35, float(side))

func _camp(capture: bool) -> void:
    var at := _world.poi_position("forest_bandit_camp")
    for offset in [Vector3(3, 0, -5.6), Vector3(8.5, 0, -3.6), Vector3(8.7, 0, 4.8)]:
        _prop(P + "tent.gltf", at + offset, 2.35, -0.6)
    _prop(P + "flag_red.gltf", at + Vector3(0, 0, -4.5), 5.0, 0.0)
    _prop(P + "crate_A_big.gltf", at + Vector3(2.1, 0, -3.0), 2.05, 0.8)
    _prop(P + "barrel.gltf", at + Vector3(5.3, 0, 4.6), 2.1, 0.0)
    var fire := at + Vector3(3.8, 0, 0)
    for i in 6:
        var dir := Vector3.FORWARD.rotated(Vector3.UP, float(i) * TAU / 6.0)
        _prop(Scatter.NATURE + "Pebble_Round_2.gltf", fire + dir * 0.55, 0.8, float(i))
    if not capture:
        var glow := OmniLight3D.new()
        glow.light_color = Color("#FFBA77")
        glow.light_energy = 0.8
        glow.omni_range = 6.0
        glow.position = fire + Vector3.UP
        add_child(glow)

func _viewpoint() -> void:
    var at := _world.poi_position("forest_viewpoint")
    _prop(H + "bench.gltf", at + Vector3(-2.5, 0, -2.4), 1.25, PI * 0.75)
    _prop(H + "post_lantern.gltf", at + Vector3(2.8, 0, -1.0), 1.1, 0.0)
    for i in 3:
        _prop(Scatter.NATURE + "Rock_Medium_1.gltf", at + Vector3(-4.8, 0, -2.8 + i * 3.1), 1.25, float(i))

func _gate(capture: bool) -> void:
    var at := _world.poi_position("lighthouse_gate")
    _prop(D + "wall_doorway_sides.gltf", at + Vector3(0, 0, -3.5), 1.55, 0.0)
    for side: float in [-1.0, 1.0]:
        _prop(D + "torch_lit.gltf", at + Vector3(side * 3.1, 1.7, -3.0), 1.0, 0.0)
        _prop(Scatter.NATURE + "Rock_Medium_2.gltf", at + Vector3(side * 5.4, 0, -4.5), 2.7, side)
    if not capture:
        SkillVFX.portal(self, at + Vector3(0, 0, -3.05), [Color("#DDB9FF"), Color("#4C2679")], 1.5)

func _prop(path: String, at: Vector3, size: float, yaw: float) -> void:
    var scene := load(path) as PackedScene
    if scene == null:
        return
    var instance := scene.instantiate() as Node3D
    instance.position = at
    instance.rotation.y = yaw
    instance.scale = Vector3.ONE * size
    add_child(instance)
    KayKitCharacter.apply_toon(instance)

func _box(at: Vector3, size: Vector3, material: Material) -> void:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = at
    node.material_override = material
    add_child(node)

func _box_collision(at: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = at
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)

## Hai bức tường vô hình dọc hai bờ suối, chừa khoảng cầu: không lội xuống lòng suối
## (trước đây đi được vào gầm cầu, chỉ còn mũ ló lên mặt cầu).
func _stream_banks(bridge_x: float, bridge_half: float) -> void:
    var step := 4.0
    var x := -80.0
    while x < 80.0:
        var x0 := x
        var x1 := minf(x + step, 80.0)
        x = x1
        if x1 > bridge_x - bridge_half and x0 < bridge_x + bridge_half:
            # Cắt đoạn trùng cầu thành phần trái/phải.
            if x0 < bridge_x - bridge_half:
                _bank_segment(x0, bridge_x - bridge_half)
            if x1 > bridge_x + bridge_half:
                _bank_segment(bridge_x + bridge_half, x1)
            continue
        _bank_segment(x0, x1)

func _bank_segment(x0: float, x1: float) -> void:
    if x1 - x0 < 0.05:
        return
    var a := Vector3(x0, 0.0, Layout.stream_z(x0))
    var b := Vector3(x1, 0.0, Layout.stream_z(x1))
    var dir := (b - a)
    var seg_len := dir.length()
    dir = dir / seg_len
    var normal := Vector3(-dir.z, 0.0, dir.x)
    var yaw := atan2(dir.x, dir.z)
    for side: float in [-1.0, 1.0]:
        var mid: Vector3 = (a + b) * 0.5 + normal * side * (Layout.STREAM_HALF + 0.35)
        var body := StaticBody3D.new()
        body.name = "BờSuối"
        add_child(body)
        body.position = Vector3(mid.x, 1.0, mid.z)
        body.rotation.y = yaw
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = Vector3(0.3, 4.0, seg_len + 0.1)
        shape.shape = box
        body.add_child(shape)

## Một loại mảnh asset → một MultiMeshInstance3D (vật liệu toon như các prop khác).
func _piece_multimesh(path: String, transforms: Array, label: String) -> void:
    var piece := (load(path) as PackedScene).instantiate() as Node3D
    KayKitCharacter.apply_toon(piece, null, true, 0.012)
    var meshes: Array[Node] = piece.find_children("*", "MeshInstance3D", true, false)
    for node in meshes:
        var mesh_node := node as MeshInstance3D
        var local := _local_to(mesh_node, piece)
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh_node.mesh
        multi.instance_count = transforms.size()
        for n in transforms.size():
            multi.set_instance_transform(n, (transforms[n] as Transform3D) * local)
        var instance := MultiMeshInstance3D.new()
        instance.name = label
        instance.multimesh = multi
        instance.material_override = mesh_node.material_override
        add_child(instance)
    piece.free()

func _local_to(node: Node3D, root_node: Node3D) -> Transform3D:
    var xf := node.transform
    var parent := node.get_parent() as Node3D
    while parent != null and parent != root_node:
        xf = parent.transform * xf
        parent = parent.get_parent() as Node3D
    return xf
