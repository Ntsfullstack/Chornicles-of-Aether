class_name R3SwampBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/swamp_ground.gdshader")
const R1Builder := preload("res://prototype/world/regions/r1_forest_builder.gd")
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const CEMETERY := "res://assets/lowpoly_packs/CementeryPack/split/"
const TEMPLE := "res://assets/quaternius/modular_temple/"
const ELF := "res://assets/quaternius/fantasy_races/"
const TENT := "res://assets/kaykit/hexagon/decoration/props/tent.gltf"
const LANTERN := "res://assets/kaykit/halloween/models/post_lantern.gltf"
const VFX := preload("res://prototype/vfx.gd")

var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}

func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    streamer.name = "SwampStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _build_swamp_landmarks()
    _build_fog_water()
    _build_swamp_props()
    _build_boardwalks()
    _build_npcs(host, capture)
    if capture:
        streamer.load_all()

func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "SwampChunk_%d_%d" % [coord.x, coord.y]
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
    # HeightMap căn giữa theo kích thước thật (chunk mép có thể hẹp hơn CHUNK_SIZE).
    shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk

func _build_swamp_landmarks() -> void:
    var cemetery := Vector2(-171, -69)
    _add_asset("CemeteryGate", cemetery + Vector2(0, 6), CEMETERY + "arch_001.tscn", 3.0)
    for i in 7:
        var offset := Vector2(float((i % 4) - 2) * 2.5, -2.5 * floorf(float(i) / 4.0))
        _add_asset("Grave_%d" % i, cemetery + offset, CEMETERY + "prop_tomb_4.tscn", 1.1)
    _add_mesh_asset("RuinedTemple", Vector2(-129, -37), TEMPLE + "Wall_Ruined_Corner_Outer_1.obj", 3.0)
    _add_mesh_asset("TemplePillar", Vector2(-124, -34), TEMPLE + "Pillar_Large_Middle.obj", 2.5)
    for i in 3:
        var at := Vector2(-154 + i * 4, -53 - (i % 2) * 3)
        _add_asset("ElfCampTent_%d" % i, at, TENT, 3.8)
        _add_asset("ElfLantern_%d" % i, at + Vector2(1.1, 3), LANTERN, 1.5)
    var boss := _grounded(Vector2(-190, -120))
    var stones := CylinderMesh.new()
    stones.top_radius = 0.46
    stones.bottom_radius = 0.72
    stones.height = 1.95
    stones.radial_segments = 6
    var pillars: Array[Transform3D] = []
    for i in 16:
        if i in [3, 4]:
            continue
        var offset := Vector2.from_angle(i * TAU / 16.0) * 8.0
        var at := _grounded(Vector2(boss.x, boss.z) + offset)
        pillars.append(Transform3D(Basis(Vector3.UP, i * 0.73), at + Vector3.UP * 0.92))
    _add_multimesh(self, "RootMotherArena", stones, pillars, _swamp_material(Color("#3D4944")))
    for at: Vector2 in [Vector2(-117, -58), Vector2(-156, -50), Vector2(-187, -116)]:
        VFX.fireflies(self, _grounded(at) + Vector3.UP * 1.2, Vector3(5, 1.4, 5)).amount = 20

func _build_fog_water() -> void:
    var water_root := Node3D.new()
    water_root.name = "Murkwater"
    add_child(water_root)
    var material: ShaderMaterial = R1Builder.toon_water_material(Color("#6B8B7B"), Color("#243D3B"))
    material.set_shader_parameter("depth_size", 0.8)
    material.set_shader_parameter("wave_scale", Vector2(0.12, 0.12))
    material.set_shader_parameter("wave_foam_amount", 0.22)
    material.set_shader_parameter("edge_foam_depth_size", 0.18)
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z in range(int(_bounds.position.y), int(_bounds.end.y), 2):
        for x in range(int(_bounds.position.x), int(_bounds.end.x), 2):
            var at := Vector2(x, z)
            var east := at + Vector2(2, 0)
            var south := at + Vector2(0, 2)
            var corner := at + Vector2(2, 2)
            if minf(minf(Layout.height(at), Layout.height(east)), minf(Layout.height(south), Layout.height(corner))) > Layout.WATER_Y + 0.12:
                continue
            for point: Vector2 in [at, east, south, east, corner, south]:
                surface.set_normal(Vector3.UP)
                surface.add_vertex(Vector3(point.x, Layout.WATER_Y, point.y))
    var pane := MeshInstance3D.new()
    pane.mesh = surface.commit()
    pane.material_override = material
    pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    water_root.add_child(pane)

func _build_swamp_props() -> void:
    var root := Node3D.new()
    root.name = "SwampVegetation"
    add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = 15015
    var trunk_body := StaticBody3D.new()
    trunk_body.name = "SwampTrunks"
    root.add_child(trunk_body)
    var types: Array[Array] = [
        [NATURE + "DeadTree_1.gltf", 60, 5.6, Color("#42493F"), 0.46],
        [TREES + "creepy_tree_1.tscn", 55, 4.7, Color("#515345"), 0.43],
        [TREES + "root_2_001.tscn", 55, 0.8, Color("#555444"), 0.0],
        [NATURE + "Grass_Wispy_Tall.gltf", 140, 1.1, Color("#69714E"), 0.0],
        [NATURE + "Mushroom_Common.gltf", 85, 0.65, Color("#AB9063"), 0.0],
        [ROCKS + "rock_medium_2.tscn", 55, 1.1, Color("#565C50"), 0.0],
    ]
    for i in types.size():
        var spec: Array = types[i]
        var mesh: Mesh = _scaled_mesh(str(spec[0]), float(spec[2]))
        if mesh == null:
            continue
        var transforms: Array[Transform3D] = []
        for j in int(spec[1]) * 3:
            if transforms.size() >= int(spec[1]):
                break
            var at := Vector2(rng.randf_range(_bounds.position.x + 3, _bounds.end.x - 3),
                rng.randf_range(_bounds.position.y + 3, _bounds.end.y - 3))
            var height: float = Layout.height(at)
            if at.distance_to(Vector2(-190, -120)) < 9.0 or Layout.path_distance(at) < (3.3 if i < 2 else 1.8):
                continue
            if (i == 3 and absf(height - Layout.WATER_Y) > 0.5) or (i != 3 and height < Layout.WATER_Y):
                continue
            var variation: float = rng.randf_range(0.7, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * variation),
                Vector3(at.x, height, at.y)))
            if float(spec[4]) > 0.0:
                var collision := CollisionShape3D.new()
                var shape := CylinderShape3D.new()
                shape.radius = float(spec[4]) * variation
                shape.height = 2.2
                collision.shape = shape
                collision.position = Vector3(at.x, height + 1.1, at.y)
                trunk_body.add_child(collision)
        _add_multimesh(root, "SwampPlant_%d" % i, mesh, transforms, _swamp_material(spec[3]))

# Merge imported mesh surfaces and reset the pivot to the foot of the model.
func _scaled_mesh(path: String, height: float) -> Mesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate()
    var source_nodes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        source_nodes.push_front(model)
    var parts := SurfaceTool.new()
    parts.begin(Mesh.PRIMITIVE_TRIANGLES)
    for source: MeshInstance3D in source_nodes:
        var transform := _model_transform(source, model)
        if source.mesh != null:
            for surface in source.mesh.get_surface_count():
                parts.append_from(source.mesh, surface, transform)
    model.free()
    var combined: ArrayMesh = parts.commit()
    if combined == null or combined.get_surface_count() == 0:
        return null
    var bounds: AABB = combined.get_aabb()
    if bounds.size.y <= 0.001:
        return null
    var scale_value: float = height / bounds.size.y
    var pivot: Vector3 = bounds.get_center()
    pivot.y = bounds.position.y
    var result := SurfaceTool.new()
    result.begin(Mesh.PRIMITIVE_TRIANGLES)
    result.append_from(combined, 0, Transform3D(Basis.from_scale(Vector3.ONE * scale_value), -pivot * scale_value))
    return result.commit()

func _model_transform(source: Node3D, root: Node) -> Transform3D:
    var result: Transform3D = source.transform
    var parent: Node = source.get_parent()
    while parent is Node3D and parent != root:
        result = parent.transform * result
        parent = parent.get_parent()
    return result

func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, Layout.height(at), at.y)

func _swamp_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    return material

func _add_multimesh(parent: Node3D, node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material) -> void:
    if transforms.is_empty():
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    for i in transforms.size():
        multi.set_instance_transform(i, transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = multi
    instance.material_override = material
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)

func _build_boardwalks() -> void:
    var root := Node3D.new()
    root.name = "RaisedBoardwalks"
    add_child(root)
    var deck := BoxMesh.new()
    deck.size = Vector3.ONE
    var wood: StandardMaterial3D = _swamp_material(Color("#604731"))
    var pieces: Array[Transform3D] = []
    var posts: Array[Transform3D] = []
    var deck_body := StaticBody3D.new()
    root.add_child(deck_body)
    for edge in range(1, Layout.PATHS.size()):
        var start: Vector2 = Layout.PATHS[edge - 1]
        var end: Vector2 = Layout.PATHS[edge]
        var count: int = ceili(start.distance_to(end) / 2.8)
        for i in count:
            var from := _deck_point(start.lerp(end, float(i) / count))
            var to := _deck_point(start.lerp(end, float(i + 1) / count))
            var middle: Vector3 = (from + to) * 0.5
            var length: float = from.distance_to(to)
            var direction: Vector3 = (to - from).normalized()
            var basis := Basis.looking_at(direction)
            var dimensions := Vector3(2.45, 0.16, length + 0.09)
            middle -= basis.y * 0.08
            var support := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = dimensions
            support.shape = shape
            support.transform = Transform3D(basis, middle)
            deck_body.add_child(support)
            for strip in 7:
                var local := (float(strip) - 3.0) * length / 7.0
                var at: Vector3 = middle + direction * local
                pieces.append(Transform3D(basis * Basis.from_scale(Vector3(2.45, 0.16, length / 7.0 - 0.019)), at))
            if i % 2 == 0:
                for side: float in [-1.0, 1.0]:
                    var at: Vector3 = middle + basis.x * side * 1.04
                    var ground: float = Layout.height(Vector2(at.x, at.z))
                    var height: float = maxf(0.3, at.y - ground + 0.18)
                    at.y = ground + height * 0.5
                    posts.append(Transform3D(Basis.from_scale(Vector3(0.26, height, 0.26)), at))
    _add_multimesh(root, "WoodDeck", deck, pieces, wood)
    _add_multimesh(root, "WoodPiles", deck, posts, _swamp_material(Color("#433329")))

func _deck_point(at: Vector2) -> Vector3:
    var lift: float = 0.24 * smoothstep(0.0, 5.0, -80.0 - at.x)
    return Vector3(at.x, maxf(Layout.WATER_Y + 0.32, Layout.height(at) + lift), at.y)

func _add_asset(node_name: String, at: Vector2, path: String, scale_value: float) -> void:
    if not ResourceLoader.exists(path):
        return
    var packed := load(path) as PackedScene
    if packed == null:
        return
    var node := packed.instantiate() as Node3D
    node.name = node_name
    node.position = Vector3(at.x, Layout.height(at), at.y)
    node.scale = Vector3.ONE * scale_value
    add_child(node)
    _limit_geometry(node)

func _add_mesh_asset(node_name: String, at: Vector2, path: String, scale_value: float) -> void:
    if not ResourceLoader.exists(path):
        return
    var mesh := load(path) as Mesh
    if mesh == null:
        return
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.scale = Vector3.ONE * scale_value
    node.position = Vector3(at.x, Layout.height(at), at.y)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#465046")
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = 63.0
    add_child(node)

func _limit_geometry(node: Node3D) -> void:
    for geometry: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        geometry.visibility_range_end = 54.0

func _build_npcs(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "swamp_chest_%02d" % i
        var at: Vector3 = _world.poi_position(id)
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(Vector2(at.x, at.z))
        add_child(chest)
        chest.build(Color("#C4B493"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture:
            npcs.append({"node": chest, "prompt": "Mở rương đầm lầy", "action": Callable(host, "_claim_swamp_chest").bind(id)})
    for id: String in ["swamp_elf_guide", "swamp_elf_trader"]:
        var at: Vector3 = _world.poi_position(id)
        var path: String = ELF + ("Elf_Male.glb" if id.ends_with("guide") else "Elf_Female.glb")
        _add_asset(id, Vector2(at.x, at.z), path, 1.0)
        var elf: Node3D = get_node_or_null(id)
        if not capture and is_instance_valid(elf):
            var message: String = "Theo lối ván gỗ để tránh nước sâu." if id.ends_with("guide") else "Dây leo niêm phong rương sẽ cháy bằng Hỏa Ấn."
            npcs.append({"node": elf, "home_yaw": 0.0, "npc_name": _world.poi(id).get("name", ""), "prompt": "Nói chuyện", "action": Callable(host, "_talk_swamp_elf").bind(id, message)})
