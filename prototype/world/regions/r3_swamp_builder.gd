class_name R3SwampBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/swamp_ground.gdshader")
const R1Builder := preload("res://prototype/world/regions/r1_forest_builder.gd")
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const LOW_DEAD := "res://assets/kaykit/halloween/models/tree_dead_medium.gltf"
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const CEMETERY := "res://assets/lowpoly_packs/CementeryPack/split/"
const TEMPLE := "res://assets/quaternius/modular_temple/"
const Resident := preload("res://prototype/world/village_resident.gd")
const TENT := "res://assets/kaykit/hexagon_extra/building_tent_green.gltf"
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
    add_child(NatureVegetation.new().setup("r3_swamp"))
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
    _build_temple()
    for i in 3:
        var at := Vector2(-155.5 + i * 5.5, -55.5 - (i % 2) * 2.5)
        _add_asset("ElfCampTent_%d" % i, at, TENT, 3.2)
        _add_asset("ElfLantern_%d" % i, at + Vector2(1.1, 3), LANTERN, 1.5)
    var campfire := _grounded(Vector2(-150, -49))
    var ring: Array[Transform3D] = []
    var rock: Mesh = _scaled_mesh(ROCKS + "rock_medium_2.tscn", 0.24)
    if rock != null:
        for i in 8:
            var angle: float = TAU * float(i) / 8.0
            var offset: Vector2 = Vector2.from_angle(angle) * 0.62
            ring.append(Transform3D(Basis(Vector3.UP, angle), _grounded(Vector2(campfire.x, campfire.z) + offset)))
        _add_multimesh(self, "ElfCampfireRocks", rock, ring, _swamp_material(Color("#6A6756")))
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.name = "ElfCampfireFlame"
        fire.position = campfire + Vector3.UP * 0.2
        fire.scale = Vector3.ONE * 0.55
        add_child(fire)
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

# Đền đổ nát ghép từ Modular Temple: gộp mọi mảnh thành 1 mesh, mỗi màu gốc 1 surface (≈6 draw call).
const TEMPLE_SCALE: float = 1.6
const TEMPLE_MOSS: Dictionary = {
    "dec3a5": "#8A8A74", "f1e5d9": "#A3A28C", "cca070": "#7A765E",
    "d5b28b": "#878269", "c28f56": "#635F4A",
}

func _build_temple() -> void:
    var poi: Vector3 = _world.poi_position("swamp_temple")
    var center := Vector2(poi.x, poi.z) + Vector2(0, -4)
    var base: Vector3 = _grounded(center) + Vector3.UP * 0.12
    # [file, x, y, z (đơn vị module), yaw độ, nghiêng độ]
    var parts: Array[Array] = []
    var missing: Array[Vector2i] = [Vector2i(-2, 2), Vector2i(1, 2), Vector2i(1, -2)]
    for gx in range(-2, 2):
        for gz in range(-2, 3):
            if Vector2i(gx, gz) in missing:
                continue
            var file: String = "Floor_Normal_Square" if (gx + gz) % 3 != 0 else "Floor_Ruined_Straight_1"
            parts.append([file, gx + 0.5, 0.0, gz, 90.0 * float((gx * 7 + gz * 3) % 4), 0.0])
    var columns: Array[Array] = [[-2.0, -2.0, 4], [2.0, -2.0, 3], [-2.0, 0.0, 2], [2.0, 0.0, 4], [-2.0, 2.0, 1], [2.0, 2.0, 2]]
    for c: Array in columns:
        var h: int = int(c[2])
        parts.append(["Pillar_Large_Base", c[0], 0.0, c[1], 0.0, 0.0])
        for k in range(1, h):
            var tilt: float = 7.0 if k == h - 1 and h < 4 else 0.0
            parts.append(["Pillar_Large_Middle", c[0], float(k), c[1], 18.0 * k, tilt])
        if h >= 4:
            parts.append(["Pillar_Large_Top", c[0], float(h), c[1], 0.0, 0.0])
    for x in [-1.5, -0.5, 0.5, 1.5]:
        if x == 0.5:
            parts.append(["Prop_Rubble_1", x, 0.0, -3.3, 30.0, 0.0])
            continue
        parts.append(["Wall_Arch_Straight", x, 0.0, -3.0, 0.0, 0.0])
    parts.append(["Pillar_Large_Middle", 3.0, 0.15, 1.0, 70.0, 88.0])
    parts.append(["Prop_Rubble_2", 2.2, 0.0, -1.0, 0.0, 0.0])
    parts.append(["Prop_Rubble_1", -3.0, 0.0, 1.2, 110.0, 0.0])
    parts.append(["Prop_Rubble_2", -0.4, 0.0, 3.4, 40.0, 0.0])
    parts.append(["Prop_Vase_1", -1.4, 0.0, -2.3, 0.0, 0.0])
    parts.append(["Prop_Vase", 0.7, 0.0, -2.4, 0.0, 0.0])
    parts.append(["Prop_Flag_Moon", -1.0, 0.0, -2.55, 0.0, 9.0])
    var tools: Dictionary = {}
    var materials: Dictionary = {}
    for part: Array in parts:
        var mesh := load(TEMPLE + str(part[0]) + ".obj") as Mesh
        if mesh == null:
            continue
        var aabb: AABB = mesh.get_aabb()
        var pivot := Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z)
        var basis := Basis(Vector3.UP, deg_to_rad(float(part[4]))) * Basis(Vector3.RIGHT, deg_to_rad(float(part[5])))
        basis = basis.scaled(Vector3.ONE * TEMPLE_SCALE)
        var origin := Vector3(float(part[1]), float(part[2]), float(part[3])) * TEMPLE_SCALE
        var xf := Transform3D(basis, origin) * Transform3D(Basis.IDENTITY, -pivot)
        for i in mesh.get_surface_count():
            var src := mesh.surface_get_material(i) as StandardMaterial3D
            var key: String = src.albedo_color.to_html(false) if src != null else "808070"
            if not tools.has(key):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                tools[key] = st
                var tint: Color = Color(str(TEMPLE_MOSS.get(key, "#" + key)))
                materials[key] = _swamp_material(tint)
            (tools[key] as SurfaceTool).append_from(mesh, i, xf)
    var merged := ArrayMesh.new()
    for key: String in tools:
        var st: SurfaceTool = tools[key]
        st.generate_normals()
        st.commit(merged)
        merged.surface_set_material(merged.get_surface_count() - 1, materials[key])
    var node := MeshInstance3D.new()
    node.name = "SwampTemple"
    node.mesh = merged
    node.position = base
    node.visibility_range_end = 80.0
    add_child(node)
    var body := StaticBody3D.new()
    body.name = "SwampTempleCollision"
    add_child(body)
    for c: Array in columns:
        var shape := CylinderShape3D.new()
        shape.radius = 0.5 * TEMPLE_SCALE
        shape.height = (float(c[2]) + 0.3) * TEMPLE_SCALE
        var col := CollisionShape3D.new()
        col.shape = shape
        col.position = base + Vector3(float(c[0]), shape.height * 0.5 / TEMPLE_SCALE, float(c[1])) * TEMPLE_SCALE
        body.add_child(col)
    var wall := BoxShape3D.new()
    wall.size = Vector3(2.0, 2.0, 1.0) * TEMPLE_SCALE
    var wall_col := CollisionShape3D.new()
    wall_col.shape = wall
    wall_col.position = base + Vector3(-1.0, 1.0, -3.0) * TEMPLE_SCALE
    body.add_child(wall_col)
    var wall_r := BoxShape3D.new()
    wall_r.size = Vector3(1.0, 2.0, 1.0) * TEMPLE_SCALE
    var wall_r_col := CollisionShape3D.new()
    wall_r_col.shape = wall_r
    wall_r_col.position = base + Vector3(1.5, 1.0, -3.0) * TEMPLE_SCALE
    body.add_child(wall_r_col)

func _build_fog_water() -> void:
    var water_root := Node3D.new()
    water_root.name = "Murkwater"
    add_child(water_root)
    var material: ShaderMaterial = R1Builder.toon_water_material(Color("#6B8B7B"), Color("#243D3B"))
    material.set_shader_parameter("depth_size", 0.8)
    material.set_shader_parameter("wave_scale", Vector2(0.12, 0.12))
    material.set_shader_parameter("wave_foam_amount", 0.10)
    material.set_shader_parameter("edge_foam_depth_size", 0.09)
    material.set_shader_parameter("foam_color", Color("#A9B8A5"))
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
    var temple: Vector3 = _world.poi_position("swamp_temple")
    var camp: Vector3 = _world.poi_position("swamp_camp_1")
    var types: Array[Array] = [
        # Cây chết, cỏ, nấm → MegaKit (NatureVegetation). Giữ rễ + đá; i < 2 không còn loài nào.
        ["Unused0", "", 0, 1.0, Color.WHITE, 0.0],
        ["Unused1", "", 0, 1.0, Color.WHITE, 0.0],
        ["Roots", TREES + "root_2_001.tscn", 40, 0.8, Color("#555444"), 0.0],
        ["Unused3", "", 0, 1.0, Color.WHITE, 0.0],
        ["Unused4", "", 0, 1.0, Color.WHITE, 0.0],
        ["Rocks", ROCKS + "rock_medium_2.tscn", 30, 1.1, Color("#565C50"), 0.0],
    ]
    for i in types.size():
        var spec: Array = types[i]
        if int(spec[2]) <= 0:
            continue
        var mesh: Mesh = _scaled_mesh(str(spec[1]), float(spec[3]))
        if mesh == null:
            continue
        var transforms: Array[Transform3D] = []
        for j in int(spec[2]) * 3:
            if transforms.size() >= int(spec[2]):
                break
            var at := Vector2(rng.randf_range(_bounds.position.x + 3, _bounds.end.x - 3),
                rng.randf_range(_bounds.position.y + 3, _bounds.end.y - 3))
            var height: float = Layout.height(at)
            if at.distance_to(Vector2(-190, -120)) < 9.0 or Layout.path_distance(at) < (3.3 if i < 2 else 1.8):
                continue
            if i < 2 and (at.distance_to(Vector2(temple.x, temple.z - 4.0)) < 6.5
                or at.distance_to(Vector2(camp.x + 5.0, camp.z)) < 9.0):
                continue
            if (i == 3 and absf(height - Layout.WATER_Y) > 0.5) or (i != 3 and height < Layout.WATER_Y):
                continue
            var variation: float = rng.randf_range(0.7, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * variation),
                Vector3(at.x, height, at.y)))
            if float(spec[5]) > 0.0:
                var collision := CollisionShape3D.new()
                var shape := CylinderShape3D.new()
                shape.radius = float(spec[5]) * variation
                shape.height = 2.2
                collision.shape = shape
                collision.position = Vector3(at.x, height + 1.1, at.y)
                trunk_body.add_child(collision)
        _add_multimesh(root, str(spec[0]), mesh, transforms, _swamp_material(spec[4]))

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
    var bounds: AABB = transforms[0] * mesh.get_aabb()
    for i in transforms.size():
        var transform: Transform3D = transforms[i]
        multi.set_instance_transform(i, transform)
        bounds = bounds.merge(transform * mesh.get_aabb())
    multi.custom_aabb = bounds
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

func _add_temple_piece(node_name: String, at: Vector2, file: String, dimensions: Vector3, sink: float, solid: bool = false) -> void:
    var mesh := load(TEMPLE + file) as Mesh
    if mesh == null:
        return
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.scale = dimensions
    var bounds: AABB = mesh.get_aabb()
    var foot: Vector3 = bounds.get_center()
    foot.y = bounds.position.y
    node.position = _grounded(at) - foot * dimensions - Vector3.UP * sink
    node.material_override = _swamp_material(Color("#606A4D"))
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = 63.0
    add_child(node)
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name + "Collision"
        var collision := CollisionShape3D.new()
        var shape := CylinderShape3D.new()
        shape.radius = minf(bounds.size.x * dimensions.x, bounds.size.z * dimensions.z) * 0.48
        shape.height = bounds.size.y * dimensions.y
        collision.shape = shape
        collision.position = node.position + bounds.get_center() * dimensions
        body.add_child(collision)
        add_child(body)

func _limit_geometry(node: Node3D) -> void:
    for geometry: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        geometry.visibility_range_end = 46.0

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
    # Người Elf đầm lầy: nhân vật KayKit Druid có trang phục (bản Fantasy Races là mẫu trần, không anim).
    for id: String in ["swamp_elf_guide", "swamp_elf_trader"]:
        var at: Vector3 = _world.poi_position(id)
        var message: String = "Theo lối ván gỗ để tránh nước sâu." if id.ends_with("guide") else "Dây leo niêm phong rương sẽ cháy bằng Ấn Lửa."
        var elf: Resident = Resident.new()
        elf.name = id
        elf.position = _grounded(Vector2(at.x, at.z))
        elf.activity = "Idle_A" if id.ends_with("guide") else "Idle_B"
        elf.before_boss = [message]
        elf.after_boss = [message]
        add_child(elf)
        elf.configure("res://assets/kaykit/adventurers_extra/Druid.glb",
            "res://assets/kaykit/adventurers_extra/druid_texture_alt_%s.png" % ("A" if id.ends_with("guide") else "C"), "")
        elf.setup_speech()
        if not capture and is_instance_valid(elf):
            npcs.append({"node": elf, "home_yaw": 0.0, "npc_name": _world.poi(id).get("name", ""), "prompt": "Nói chuyện", "action": Callable(host, "_talk_swamp_elf").bind(id, message)})
