class_name R1ForestBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")
const GROUNDS := preload("res://world/shared/ground.gdshader")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const WATER_TOON := preload("res://world/shared/water_toon.gdshader")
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
var _batched_props: Dictionary = {}
var _vegetation_batches: Dictionary[Vector2i, Node3D] = {}
var _dirty_vegetation: Dictionary[Vector2i, bool] = {}
var density_tier: int = 2
var canopy_range: float = 78.0

func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _chunk_size = _world.chunk_size(Layout.ID)
    _scatter = Scatter.load_points()
    var graphics := GraphicsSettings.profile()
    density_tier = int(graphics["density_tier"])
    canopy_range = float(graphics["canopy_range"])
    _ground_material.shader = GROUNDS
    _ground_material.set_shader_parameter("splat", load(Layout.DIR + "splat.png"))
    NaturePalette.apply(_ground_material)
    _wood = _material(Color("#8D6543"))
    streamer.name = "WorldStreamer"
    streamer.configure(_bounds, _chunk_size, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    streamer.chunk_loaded.connect(_queue_vegetation)
    streamer.chunk_unloaded.connect(_queue_vegetation)
    var water := MeshInstance3D.new()
    water.name = "Suối Lam"
    water.mesh = load(Layout.DIR + "stream.res") as Mesh
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    water.material_override = toon_water_material()
    add_child(water)
    _bridge(capture)
    _meteor(capture)
    _graveyard()
    _camp(capture)
    _viewpoint()
    _gate(capture)
    _flush_props()
    # Mở khe cổng đầm lầy ở tường tây. Hai đoạn tường vẫn chặn mép rừng còn cổng có lối đi.
    _box_collision(Vector3(-78.5, 10, -140), Vector3(1.5, 38, 110))
    _box_collision(Vector3(-78.5, 10, -55), Vector3(1.5, 38, 40))
    _box_collision(Vector3(78.5, 10, -115), Vector3(1.5, 38, 160))
    # Tường biên bắc chừa khe đèo lên Đỉnh Tinh Tú (R4), x 30..54.
    _box_collision(Vector3(-25, 10, -193.5), Vector3(110, 38, 2))
    _box_collision(Vector3(67, 10, -193.5), Vector3(26, 38, 2))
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
    body.collision_layer = 1 | Layout.TERRAIN_LAYER
    var shape := CollisionShape3D.new()
    shape.shape = data.ground
    shape.position = Vector3(_chunk_size * 0.5, 0, _chunk_size * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = data.navigation
    chunk.add_child(nav)
    _add_trunks(chunk, coord)
    return chunk

## Thân cây có va chạm khớp đúng cây đang hiện theo mật độ đồ hoạ.
func _add_trunks(chunk: Node3D, coord: Vector2i) -> void:
    var trunks := StaticBody3D.new()
    trunks.name = "Trunks"
    chunk.add_child(trunks)
    var plants: Dictionary = _scatter.get(Scatter.key(coord), {})
    for species: Dictionary in Scatter.SPECIES:
        var trunk_radius := float(species.get("trunk", 0.0))
        if trunk_radius <= 0.0:
            continue
        for point: Array in plants.get(species.id, []):
            if not _visible_tier(point):
                continue
            var size := float(point[4])
            var cylinder := CylinderShape3D.new()
            cylinder.radius = trunk_radius * size
            cylinder.height = size * 2.2
            var trunk := CollisionShape3D.new()
            trunk.shape = cylinder
            trunk.position = Vector3(point[0], float(point[1]) + cylinder.height * 0.5, point[2])
            trunks.add_child(trunk)

func _visible_tier(point: Array) -> bool:
    return point.size() < 6 or int(point[5]) <= density_tier

## Đổi mức đồ hoạ khi đang chơi: dựng lại cây cỏ + thân cây của các chunk đang nạp.
func set_graphics(level: String) -> void:
    var graphics := GraphicsSettings.profile(level)
    density_tier = int(graphics["density_tier"])
    canopy_range = float(graphics["canopy_range"])
    _scattered_meshes.clear()
    for coord: Vector2i in streamer.active_chunks:
        var chunk: Node3D = streamer.active_chunks[coord]
        var old := chunk.get_node_or_null("Trunks")
        if old != null:
            chunk.remove_child(old)
            old.queue_free()
        _add_trunks(chunk, coord)
        _queue_vegetation(coord)

func _queue_vegetation(coord: Vector2i) -> void:
    if _dirty_vegetation.is_empty():
        _rebuild_vegetation.call_deferred()
    _dirty_vegetation[Vector2i(coord.x >> 1, coord.y >> 1)] = true

# Ground, navigation and collision still stream independently in 32 m chunks.
func _rebuild_vegetation() -> void:
    for tile: Vector2i in _dirty_vegetation:
        if _vegetation_batches.has(tile):
            var previous := _vegetation_batches[tile]
            remove_child(previous)
            previous.queue_free()
            _vegetation_batches.erase(tile)
        var first := tile * 2
        var batch := Node3D.new()
        batch.name = "Vegetation_%d_%d" % [tile.x, tile.y]
        var origin := _bounds.position + Vector2(first * _chunk_size)
        batch.position = Vector3(origin.x, 0.0, origin.y)
        for species: Dictionary in Scatter.SPECIES:
            var points: Array[Transform3D] = []
            for z in 2:
                for x in 2:
                    var chunk := first + Vector2i(x, z)
                    if not streamer.active_chunks.has(chunk):
                        continue
                    var plants: Dictionary = _scatter.get(Scatter.key(chunk), {})
                    for point: Array in plants.get(species.id, []):
                        if not _visible_tier(point):
                            continue
                        var at := Vector3(float(point[0]) + x * _chunk_size, point[1], float(point[2]) + z * _chunk_size)
                        var basis := Basis(Vector3.UP, float(point[3])).scaled(Vector3.ONE * float(point[4]))
                        points.append(Transform3D(basis, at))
            if not points.is_empty():
                _add_vegetation(batch, species, points)
        if batch.get_child_count() > 0:
            add_child(batch)
            _vegetation_batches[tile] = batch
        else:
            batch.free()
    _dirty_vegetation.clear()

func _add_vegetation(batch: Node3D, species: Dictionary, points: Array[Transform3D]) -> void:
    var mesh := _vegetation_mesh(species)
    if mesh == null:
        return
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.mesh = mesh
    instances.instance_count = points.size()
    var aabb := AABB()
    for i in points.size():
        var transform := points[i]
        instances.set_instance_transform(i, transform)
        var footprint := transform * mesh.get_aabb()
        aabb = footprint if i == 0 else aabb.merge(footprint)
    instances.custom_aabb = aabb.grow(0.35)
    var node := MultiMeshInstance3D.new()
    node.name = species.id
    node.multimesh = instances
    # The shader fades individual plants on Mobile. Range culling then omits the whole batch.
    var distance := float(species.get("range", 0.0))
    if str(species.group) == "canopy":
        distance = canopy_range
    if distance > 0.0:
        node.visibility_range_end = distance + aabb.size.length() * 0.5
        node.visibility_range_end_margin = 3.0
        node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    batch.add_child(node)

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
        material.set_shader_parameter("fade_distance", canopy_range if str(species.group) == "canopy" else float(species.get("range", 0.0)))
        material.set_shader_parameter("wind", float(species.wind))
        if species.has("leaf_tint") and original != null and original.resource_name.begins_with("Lea"):
            material.set_shader_parameter("tint", Color(str(species.leaf_tint)))
            material.set_shader_parameter("tint_amount", 0.9)
        if str(species.group) == "ground":
            material.set_shader_parameter("occlude", false)
        if str(species.get("cover", "")) == "grass":
            material.set_shader_parameter("ground_blend", 0.75)
            material.set_shader_parameter("ground_color", NaturePalette.GRASS_A)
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
    var length := Layout.BRIDGE_END * 2.0
    var width := Layout.BRIDGE_HALF_WIDTH * 2.0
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
    # A solid underside closes both approaches. Its top stays below the deck.
    _box_collision(at - Vector3.UP * 1.65, Vector3(width, 3.0, length))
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
    var transforms: Array = _batched_props.get(path, [])
    transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))
    _batched_props[path] = transforms


func _flush_props() -> void:
    # The four camp models share the same KayKit atlas and toon material.
    var camp_surface := SurfaceTool.new()
    camp_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var camp_material: Material
    for path: String in _batched_props:
        var scene := load(path) as PackedScene
        if scene == null:
            continue
        var source := scene.instantiate() as Node3D
        KayKitCharacter.apply_toon(source, null, false)
        var meshes: Array[Node] = source.find_children("*", "MeshInstance3D", true, false)
        for node in meshes:
            var mesh_node := node as MeshInstance3D
            if mesh_node.mesh == null:
                continue
            if path.begins_with(P) and mesh_node.mesh.get_surface_count() == 1:
                camp_material = mesh_node.material_override
                for transform: Transform3D in _batched_props[path]:
                    camp_surface.append_from(mesh_node.mesh, 0, transform * _local_to(mesh_node, source))
                continue
            var multi := MultiMesh.new()
            multi.transform_format = MultiMesh.TRANSFORM_3D
            multi.mesh = mesh_node.mesh
            var transforms: Array = _batched_props[path]
            multi.instance_count = transforms.size()
            var bounds := AABB()
            for index in transforms.size():
                var transform := (transforms[index] as Transform3D) * _local_to(mesh_node, source)
                multi.set_instance_transform(index, transform)
                var item_bounds := transform * mesh_node.get_aabb()
                bounds = item_bounds if index == 0 else bounds.merge(item_bounds)
            multi.custom_aabb = bounds.grow(0.35)
            var batch := MultiMeshInstance3D.new()
            batch.name = "R1PropBatch_%s" % path.get_file().get_basename()
            batch.multimesh = multi
            batch.material_override = mesh_node.material_override
            batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(batch)
        source.free()
    if camp_material != null:
        camp_surface.set_material(camp_material)
        var camp := MeshInstance3D.new()
        camp.name = "R1CampProps"
        camp.mesh = camp_surface.commit()
        camp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(camp)
    _batched_props.clear()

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
        # Cọc/tay vịn mảnh: bóng gần như không thấy nhưng tốn 2 pass bóng (2 split) khi nhìn từ làng.
        if label in ["Cọc cầu", "Cọc lan can", "Tay vịn"]:
            instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(instance)
    piece.free()

func _local_to(node: Node3D, root_node: Node3D) -> Transform3D:
    var xf := node.transform
    var parent := node.get_parent() as Node3D
    while parent != null and parent != root_node:
        xf = parent.transform * xf
        parent = parent.get_parent() as Node3D
    return xf


## Nước toon (GodotWater): bọt mép theo độ sâu, khúc xạ, sóng nhấp nhô, ánh sáng theo dải.
## Texture sóng/bọt là NoiseTexture2D liền mạch sinh tại chỗ (không cần file ảnh).
static func toon_water_material(surface := Color("#4FC3D9"), deep := Color("#1F5E86")) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = WATER_TOON
    material.set_shader_parameter("surface_color", surface)
    material.set_shader_parameter("depth_color", deep)
    material.set_shader_parameter("foam_color", Color("#F4FBFF"))
    material.set_shader_parameter("depth_size", 1.4)
    material.set_shader_parameter("wave_texture", _noise_texture(0.012, false, 7))
    material.set_shader_parameter("wave_normal_texture", _noise_texture(0.012, true, 7))
    material.set_shader_parameter("foam_texture", _noise_texture(0.035, false, 21))
    material.set_shader_parameter("wave_scale", Vector2(0.18, 0.18))
    material.set_shader_parameter("wave_velocity", Vector2(0.035, 0.012))
    # Suối nông (~1–2 m): bọt chỉ một viền mảnh sát bờ, sóng không sủi bọt khắp mặt nước.
    material.set_shader_parameter("edge_foam_depth_size", 0.12)
    material.set_shader_parameter("wave_foam_amount", 0.12)
    material.set_shader_parameter("foam_start", 0.6)
    material.set_shader_parameter("foam_end", 0.8)
    material.set_shader_parameter("displacement_amount", 0.08)
    material.set_shader_parameter("refraction_amount", 0.25)
    return material

static func _noise_texture(frequency: float, normal: bool, seed_value: int) -> NoiseTexture2D:
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = frequency
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    var texture := NoiseTexture2D.new()
    texture.width = 256
    texture.height = 256
    texture.seamless = true
    texture.noise = noise
    texture.as_normal_map = normal
    if normal:
        texture.bump_strength = 6.0
    return texture
