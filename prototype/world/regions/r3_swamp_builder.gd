class_name R3SwampBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/ground.gdshader")
const VILLAGE_PROP := "res://assets/lowpoly_packs/CementeryPack/CementeryPack.glb"
const DEAD_TREE := "res://assets/quaternius/stylized_nature/glTF/DeadTree_1.gltf"
const BAT := "res://assets/quaternius/monsters_animated/Bat.fbx"
const SLIME := "res://assets/quaternius/monsters_animated/Slime.fbx"
const ELF_MALE := "res://assets/quaternius/fantasy_races/Elf_Male.glb"
const ELF_FEMALE := "res://assets/quaternius/fantasy_races/Elf_Female.glb"
const ORC_FEMALE := "res://assets/quaternius/fantasy_races/Orc_Female.glb"
const OUTFIT_MALE := "res://assets/quaternius/outfits_fantasy/Modular Parts/Male_Ranger_Body.gltf"

var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []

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
    if not capture:
        _build_npcs()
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
    for spec: Array in [
        ["SwampCemetery", Vector2(-171, -69), VILLAGE_PROP, 0.8],
        ["SwampCemeterySouth", Vector2(-120, -112), VILLAGE_PROP, 0.7],
        ["DeadTreeNorth", Vector2(-174, -30), DEAD_TREE, 4.0],
        ["DeadTreeWest", Vector2(-199, -84), DEAD_TREE, 3.2],
        ["DeadTreeEast", Vector2(-105, -52), DEAD_TREE, 3.6],
    ]:
        _add_asset(str(spec[0]), Vector2(spec[1]), str(spec[2]), float(spec[3]))
    _add_asset("AnimatedBatPack", Vector2(-204, -57), BAT, 0.9)
    _add_asset("AnimatedSlimePack", Vector2(-143, -119), SLIME, 0.85)
    _add_asset("ElfGuidePack", Vector2(-154, -48), ELF_MALE, 1.0)
    _add_asset("ElfTraderPack", Vector2(-117, -67), ELF_FEMALE, 1.0)
    _add_asset("OrcFemalePack", Vector2(-178, -116), ORC_FEMALE, 1.0)
    if ResourceLoader.exists(OUTFIT_MALE):
        _add_asset("RangerOutfitPack", Vector2(-111, -61), OUTFIT_MALE, 1.0)
    for i: int in 8:
        var at := _world.poi_position("swamp_chest_%02d" % (i + 1))
        _add_marker("Chest_%02d" % (i + 1), at, Color("#D19B45"))
    for id: String in ["swamp_camp_1", "swamp_camp_2", "swamp_camp_3", "swamp_boss"]:
        _add_marker(id, _world.poi_position(id), Color("#70466D"))

func _build_fog_water() -> void:
    var water := MeshInstance3D.new()
    water.name = "Murkwater"
    var plane := PlaneMesh.new()
    plane.size = _bounds.size
    water.mesh = plane
    water.position = Vector3(_bounds.get_center().x, Layout.WATER_Y, _bounds.get_center().y)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#405B59")
    material.roughness = 0.92
    water.material_override = material
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)

func _add_asset(node_name: String, at: Vector2, path: String, scale_value: float) -> void:
    if not ResourceLoader.exists(path):
        _add_marker(node_name, Vector3(at.x, Layout.height(at), at.y), Color("#5B466B"))
        return
    var packed := load(path) as PackedScene
    if packed == null:
        _add_marker(node_name, Vector3(at.x, Layout.height(at), at.y), Color("#5B466B"))
        return
    var node := packed.instantiate() as Node3D
    node.name = node_name
    node.position = Vector3(at.x, Layout.height(at), at.y)
    node.scale = Vector3.ONE * scale_value
    add_child(node)

func _add_marker(node_name: String, at: Vector3, color: Color) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = node_name
    var shape := CylinderMesh.new()
    shape.top_radius = 0.65
    shape.bottom_radius = 0.85
    shape.height = 0.9
    mesh.mesh = shape
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    mesh.material_override = material
    mesh.position = at + Vector3.UP * 0.45
    add_child(mesh)

func _build_npcs() -> void:
    for id: String in ["swamp_elf_guide", "swamp_elf_trader"]:
        var at := _world.poi_position(id)
        var marker := Node3D.new()
        marker.name = id
        marker.position = at
        add_child(marker)
        npcs.append({"node": marker, "home_yaw": 0.0, "prompt": "Nói chuyện", "action": Callable()})
