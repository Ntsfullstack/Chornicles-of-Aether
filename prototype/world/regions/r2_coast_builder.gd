class_name R2CoastBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const Chunk: GDScript = preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground: Shader = preload("res://world/shared/ground.gdshader")
const R1Builder: GDScript = preload("res://prototype/world/regions/r1_forest_builder.gd")
const VFX: GDScript = preload("res://prototype/vfx.gd")
const Resident := preload("res://prototype/world/village_resident.gd")
const EXTRA: String = "res://assets/kaykit/hexagon_extra/"
const NATURE: String = "res://assets/quaternius/stylized_nature/glTF/"
const CUSTOM_ENV: String = "res://assets/custom/environment/"
const COAST_ENV: String = CUSTOM_ENV + "coast/"
const VEGETATION: Shader = preload("res://world/shared/vegetation.gdshader")
const SEA_EXTENT: float = 5000.0
const PIRATE: String = "res://assets/quaternius/pirate/"
const RiverGarden := preload("res://prototype/world/regions/r1_river_garden.gd")
## Nhà KayKit R2 đã polish trong Blender (tools/blender/polish_kaykit_building.py) + palette ấm của làng
## (tools/art/recolor_village_palette.gd). Prop KayKit chưa polish cũng dùng palette này cho khớp màu.
const COAST_POLISHED: String = "res://assets/custom/coast_polished/"
const POLISHED_TINT := Color(1.18, 1.16, 1.12)
## Hải đăng + cầu tàu gỗ Bến Hải Phong (tools/blender/make_harbor_assets.py).
const HARBOR: String = CUSTOM_ENV + "harbor/"
const LIGHTHOUSE_LAMP_Y: float = 18.6
## Cầu tàu: gốc = mặt sàn ở đầu bờ, chạy theo +X; thân 14 x 3 m, sàn đầu cầu 6 x 6 m.
const PIER_ORIGIN := Vector3(146.0, 0.9, 0.5)
const PIER_LENGTH: float = 14.0
const PIER_WIDTH: float = 3.0
const PIER_HEAD: float = 6.0

var streamer: WorldStreamer = WorldStreamer.new()
var _world: WorldData
var _bounds: Rect2
var _chunk_size: int
var _ground_material: ShaderMaterial
var _props: Dictionary = {}
var _solid_props: Dictionary = {}
var residents: Array[Resident] = []
var beacon: OmniLight3D
var _beacon_glass: StandardMaterial3D
var _beacon_position: Vector3
var npcs: Array[Dictionary] = []
var _host: Node3D
var _gate: StaticBody3D
var _gate_visual: Node3D
var _gate_hint: Node3D
var _claim_nodes: Dictionary[String, Node3D] = {}
var _chests: Dictionary[String, TreasureChest] = {}
var _land_visible: bool = true
var _culled_children: Array[Node3D] = []
var _sea_material: ShaderMaterial
var _windmill_sails: Array[Node3D] = []

func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    _host = host
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _chunk_size = _world.chunk_size(Layout.ID)
    _ground_material = ShaderMaterial.new()
    _ground_material.shader = Ground
    NaturePalette.apply(_ground_material)
    _ground_material.set_shader_parameter("sand", Color("#E2CD96"))
    _ground_material.set_shader_parameter("splat", load(Layout.DIR + "splat.png"))
    streamer.name = "CoastStreamer"
    streamer.configure(_bounds, _chunk_size, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _water()
    _river(capture)
    _build_landmarks(capture)
    _add_pirate_pack(capture)
    _add_food_decor()
    _add_scatter()
    _add_coastal_details()
    add_child(NatureVegetation.new().setup("r2_coast"))
    if not capture:
        _build_npcs()
        _build_interactions()
        _add_story_lyra()  # Story B1: Lyra đồng hành
    _place("Entrance", "building_watchtower_blue", Vector2(36.5, Layout.GATE_Z - 5.7), 3.2)
    _place("Entrance", "building_watchtower_blue", Vector2(36.5, Layout.GATE_Z + 5.7), 3.2)
    _flush_props()
    _boundary()
    if not capture:
        _build_gate()
    if capture:
        streamer.load_all()

func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk: Node3D = Node3D.new()
    chunk.name = "CoastChunk_%d_%d" % [coord.x, coord.y]
    var origin: Vector2 = _bounds.position + Vector2(coord * _chunk_size)
    chunk.position = Vector3(origin.x, 0.0, origin.y)
    var ground: MeshInstance3D = MeshInstance3D.new()
    ground.mesh = (data as Chunk).mesh
    ground.material_override = _ground_material
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(ground)
    var body: StaticBody3D = StaticBody3D.new()
    body.collision_layer = 1 | Layout.TERRAIN_LAYER
    var shape: CollisionShape3D = CollisionShape3D.new()
    shape.shape = (data as Chunk).ground
    var heightmap: HeightMapShape3D = shape.shape as HeightMapShape3D
    shape.position = Vector3((heightmap.map_width - 1) * 0.5, 0.0, (heightmap.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav: NavigationRegion3D = NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk

func _water() -> void:
    var material: ShaderMaterial = R1Builder.toon_water_material(Color("#60CBBB"), Color("#1A647D"))
    material.set_shader_parameter("depth_size", 3.2)
    material.set_shader_parameter("edge_foam_depth_size", 0.55)
    material.set_shader_parameter("wave_foam_amount", 0.24)
    material.set_shader_parameter("foam_start", 0.42)
    material.set_shader_parameter("foam_end", 0.76)
    material.set_shader_parameter("displacement_amount", 0.0)
    material.set_shader_parameter("wave_scale", Vector2(0.05, 0.05))
    material.set_shader_parameter("wave_layer_scale", Vector2(2.3, 2.3))
    material.set_shader_parameter("wave_velocity", Vector2(0.048, 0.021))
    material.set_shader_parameter("bottom_tint_mix", 0.18)
    material.set_shader_parameter("refraction_amount", 0.15)
    _sea_material = material

    # The sea wraps around R0/R1. The inshore start stays at x=145
    # inside R2. Beyond the coast, level quads share edges and world-space waves.
    var village: Rect2 = _world.region_bounds("r0_village")
    var forest: Rect2 = _world.region_bounds("r1_forest")
    var water: Node3D = Node3D.new()
    water.name = "CoastSea"
    water.position.y = Layout.WATER_Y
    add_child(water)
    var shore_start: float = 145.0
    material.set_shader_parameter("north_coast_bank", Vector3(forest.end.x, _bounds.position.y, shore_start))
    material.set_shader_parameter("north_coast_shelf_width", 18.0)
    var north_span: float = _bounds.position.y - forest.position.y
    var strips: Array[Rect2] = [
        Rect2(-SEA_EXTENT, -SEA_EXTENT, SEA_EXTENT * 2.0, forest.position.y + SEA_EXTENT),
        Rect2(-SEA_EXTENT, forest.position.y, forest.position.x + SEA_EXTENT, north_span),
        Rect2(forest.end.x, forest.position.y, SEA_EXTENT - forest.end.x, north_span),
        Rect2(-SEA_EXTENT, village.position.y, village.position.x + SEA_EXTENT, village.size.y),
        # Dải biển bờ đông chừa một ô cho cửa sông: ở đó mặt nước sông (độ sâu màu riêng) nối ra
        # tới chỗ biển đã đủ sâu nên hai material trùng màu, không lộ đường nối.
        Rect2(shore_start, _bounds.position.y, RIVER_MOUTH.position.x - shore_start, _bounds.size.y),
        Rect2(RIVER_MOUTH.position.x, _bounds.position.y, RIVER_MOUTH.size.x, RIVER_MOUTH.position.y - _bounds.position.y),
        Rect2(RIVER_MOUTH.position.x, RIVER_MOUTH.end.y, RIVER_MOUTH.size.x, _bounds.end.y - RIVER_MOUTH.end.y),
        Rect2(RIVER_MOUTH.end.x, _bounds.position.y, SEA_EXTENT - RIVER_MOUTH.end.x, _bounds.size.y),
        Rect2(-SEA_EXTENT, village.end.y, _bounds.position.x + SEA_EXTENT, _bounds.end.y - village.end.y),
        Rect2(-SEA_EXTENT, _bounds.end.y, SEA_EXTENT * 2.0, SEA_EXTENT - _bounds.end.y),
    ]
    for strip: Rect2 in strips:
        var pane: MeshInstance3D = MeshInstance3D.new()
        var plane: PlaneMesh = PlaneMesh.new()
        plane.size = strip.size
        pane.mesh = plane
        pane.position = Vector3(strip.get_center().x, 0.0, strip.get_center().y)
        pane.material_override = material
        pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        water.add_child(pane)

func _add_pirate_pack(capture: bool) -> void:
    # Hai cây dừa cũ ở Bãi Hải Tặc được thay bằng ENV_Tree_Palm_01/02 trong NatureVegetation (0 draw call thừa).
    for item: Array in [
        [PIRATE + "Ship_Small.gltf", Vector3(181.0, -2.2, -7.0), 4.8, -0.4, true],
        [PIRATE + "Prop_Chest_Closed.gltf", Vector3(146.0, 0.0, 44.0), 1.3, 0.0],
    ]:
        if ResourceLoader.exists(str(item[0])):
            _prop("PiratePack", str(item[0]), item[1] if item.size() > 4 else _grounded(item[1]), float(item[2]), float(item[3]), true)
    if not capture and ResourceLoader.exists(PIRATE + "Characters_Anne.gltf"):
        var anne := load(PIRATE + "Characters_Anne.gltf") as PackedScene
        var npc := anne.instantiate() as Node3D
        npc.name = "Anne"
        npc.position = _grounded(Vector3(139.0, 0.0, 2.0))
        npc.scale = Vector3.ONE * 1.1
        add_child(npc)

func _build_landmarks(capture: bool) -> void:
    _district("Harbor", "blue", [
        ["townhall", 111, -8, 4.2], ["market", 121, -10, 3.8],
        ["tavern", 109.5, 1.5, 4.0], ["home_A", 123, 12, 4.2],
        ["home_B", 112, 13, 4.0], ["home_A", 131, 10, 4.2],
        # Nhà nguyện (tháp 13 m) ở hàng Bắc: không chắn camera, cửa nhìn về chợ.
        ["well", 119, 4, 3.3], ["church", 116, -20, 3.5],
        # Xưởng tàu: đầu mở (+Z local) quay ra biển (+X); cối xay nước: bánh xe (+X local) quay ra sông (+Z).
        ["workshop", 130, -10, 4.0], ["shipyard", 146, -8, 4.2, PI * 0.5],
        ["watermill", 140, 10, 4.2, -PI * 0.5], ["windmill", 126, -20, 3.7],
    ])
    _district("Navy", "yellow", [
        ["castle", 82, -25, 3.5], ["barracks", 93.2, -26, 4.5],
        ["archeryrange", 99, -13, 3.5], ["watchtower", 103, -31, 3.8],
        ["tower_cannon", 92, -33, 3.4], ["tower_catapult", 108, -25, 3.4],
    ])
    _district("Pirates", "red", [
        ["tent", 130, 42, 3.6, 0.35], ["tent", 149, 36, 3.3, -0.45],
        # Tháp canh dời lên góc tây bắc trại để không chắn camera (+X+Z) tại Pháo Đài Hải Tặc.
        ["barracks", 138.0, 48.4, 4.3], ["tower_A", 134.5, 39.0, 3.8],
    ])
    _district("Farm", "green", [
        ["home_A", 72, 27, 4.1], ["home_B", 88, 32, 3.9],
        ["lumbermill", 79, 37, 4.6], ["mine", 111, 42, 4.1],
        ["stables", 80, 21, 4.4], ["windmill", 65, 33, 4.0],
        ["blacksmith", 91, 40, 4.0], ["workshop", 82, 46, 4.0],
    ])
    for entry: Array in [
        # Cầu tàu gỗ thay docks_blue (_harbor_pier); tàu thuyền neo phía bắc cầu tàu = phía sau theo
        # góc camera, không che lối đi.
        ["Harbor", "boatrack", 146, 4, 4.2], ["Harbor", "anchor", 144, -2.5, 5.0],
        ["Harbor", "boat", 157, 7, 5.6, 0.04], ["Harbor", "boat", 156.5, -2.7, 5.6, 0.05],
        ["Harbor", "ship_blue_full", 175, -3, 5.5, -0.55], ["Harbor", "cart_merchant", 126, 4, 4.0],
        ["Harbor", "barrel", 140, 4, 4.0], ["Harbor", "sack", 142, 5, 4.6],
        ["Harbor", "crate_long_empty", 143, -5, 4.2], ["Harbor", "pallet", 148, -5, 4.2],
        ["Harbor", "ladder", 150, -7, 4.0], ["Harbor", "bucket_water", 138, 3, 5.0],
        ["Navy", "cannon_yellow_full", 93, -19, 4.6], ["Navy", "catapult_yellow_full", 99, -28, 4.0],
        ["Navy", "target", 101, -19, 4.3], ["Navy", "target", 102, -21, 4.3],
        ["Navy", "weaponrack", 92, -22, 4.3], ["Navy", "bucket_arrows", 103, -18, 5.0],
        ["Navy", "cannonball_pallet", 94, -19, 4.0], ["Navy", "crate_open", 97, -25, 4.0],
        ["Pirates", "cannon_red_full", 145, 42, 4.5], ["Pirates", "catapult", 135, 51, 3.8],
        ["Pirates", "ship_red_full", 151, 46, 6.0, -0.35], ["Pirates", "crate_A_big", 141, 48, 4.0],
        ["Pirates", "crate_B_big", 141, 46, 4.0], ["Pirates", "crate_A_small", 143, 49, 4.0],
        ["Pirates", "crate_B_small", 143, 47, 4.0], ["Pirates", "crate_long_A", 144, 46, 3.6],
        ["Pirates", "crate_long_B", 146, 46, 3.6], ["Pirates", "crate_long_C", 146, 47, 3.6],
        ["Farm", "cart", 86, 37, 4.2], ["Farm", "wheelbarrow", 85, 36, 4.5],
        ["Farm", "trough", 77, 26, 4.5], ["Farm", "trough_long", 79, 26, 4.5],
        ["Farm", "bucket_empty", 75, 26, 4.7], ["Farm", "horse_saddle", 76, 24, 4.5],
    ]:
        var section: String = entry[0]
        var file: String = entry[1]
        var at: Vector2 = Vector2(entry[2], entry[3])
        if entry.size() == 6:
            _prop(section, file, Vector3(at.x, float(entry[5]), at.y), float(entry[4]))
        else:
            _place(section, file, at, float(entry[4]))
    for i: int in 7:
        _place("Farm", "horse_" + "ABCDEFG".substr(i, 1), Vector2(67 + (i % 4) * 2.4, 39 + (i / 4) * 3.3),
            3.9, -1.0 + i * 0.32)
    for at: Vector2 in [Vector2(67, 30), Vector2(69, 29), Vector2(86, 41), Vector2(86, 43)]:
        _place("Farm", "haybale", at, 4.0)
    for entry: Array in [["Harbor", "blue", 134, -3], ["Navy", "yellow", 88, -23],
            ["Pirates", "red", 141, 40], ["Farm", "green", 73, 34]]:
        _place(entry[0], "flag_" + str(entry[1]), Vector2(entry[2], entry[3]), 12.0)
    for id: String in ["coast_shrine_navy", "coast_shrine_harbor", "coast_shrine_farm"]:
        var at: Vector3 = _world.poi_position(id)
        var color: String = {"coast_shrine_navy": "yellow", "coast_shrine_harbor": "blue", "coast_shrine_farm": "green"}[id]
        _place("Shrines", "building_shrine_" + color, Vector2(at.x, at.z - 2.6), 3.4)
    _harbor_pier()
    _lighthouse(capture)

## Nhà Blender riêng của R2 (tools/blender/make_coast_buildings.py) thay building KayKit theo khu.
## Cửa chính quay +Z (về phía camera); đúng tỉ lệ mét nên đặt scale 1.
const COAST_BUILDINGS: String = COAST_ENV + "buildings/"
const CUSTOM_BUILDING := {
    "Harbor": {"townhall": "harbor_townhall", "market": "harbor_market", "tavern": "harbor_tavern",
        "home_A": "fisher_house_a", "home_B": "fisher_house_b", "church": "harbor_chapel",
        "workshop": "harbor_workshop", "shipyard": "shipyard_shed", "watermill": "harbor_watermill",
        "windmill": "coastal_windmill", "well": "res://assets/custom/environment/village/stone_well.glb"},
    "Navy": {"castle": "navy_keep", "barracks": "navy_barracks", "archeryrange": "navy_archery",
        "watchtower": "navy_watchtower", "tower_cannon": "navy_cannon_tower",
        "tower_catapult": "navy_siege_tower"},
    "Pirates": {"tent": "pirate_tent", "barracks": "pirate_shack", "tower_A": "pirate_lookout"},
    "Farm": {"home_A": "farm_cottage_a", "home_B": "farm_cottage_b", "lumbermill": "farm_lumbermill",
        "mine": "farm_mine", "stables": "farm_stables", "windmill": "coastal_windmill",
        "blacksmith": "farm_blacksmith", "workshop": "farm_workshop"},
}

## Cánh cối xay gió là file riêng (gốc = trục quay), quay quanh trục Z local trong update_life.
const WINDMILL_HUB := Vector3(0.0, 6.46, 2.4475)

func _add_windmill_sails(base: Vector3, yaw: float) -> void:
    var path := COAST_BUILDINGS + "coastal_windmill_sails.glb"
    if not ResourceLoader.exists(path):
        return
    var sails := (load(path) as PackedScene).instantiate() as Node3D
    sails.name = "WindmillSails_%d" % _windmill_sails.size()
    _apply_custom_toon(sails)
    var basis := Basis(Vector3.UP, yaw)
    sails.transform = Transform3D(basis, base + basis * WINDMILL_HUB)
    sails.rotate_object_local(Vector3.BACK, _windmill_sails.size() * 0.45)
    add_child(sails)
    _windmill_sails.append(sails)

func _custom_building(section: String, kind: String) -> String:
    var file: String = (CUSTOM_BUILDING.get(section, {}) as Dictionary).get(kind, "")
    if file.is_empty():
        return ""
    var path := file if file.begins_with("res://") else COAST_BUILDINGS + file + ".glb"
    return path if ResourceLoader.exists(path) else ""

func _district(section: String, color: String, buildings: Array) -> void:
    for entry: Array in buildings:
        var at := Vector2(entry[1], entry[2])
        var custom := _custom_building(section, str(entry[0]))
        if not custom.is_empty():
            var yaw: float = float(entry[4]) if entry.size() > 4 else 0.0
            _place(section, custom, at, 1.0, yaw, true)
            if custom.ends_with("coastal_windmill.glb"):
                _add_windmill_sails(_grounded(Vector3(at.x, 0, at.y)), yaw)
            continue
        _place(section, "building_%s_%s" % [entry[0], color], at, float(entry[3]), 0.0, true)

func _lighthouse(capture: bool) -> void:
    var path: Vector3 = _world.poi_position("coast_lighthouse")
    var at: Vector2 = Vector2(path.x + 4.0, path.z - 1.5)
    # Hải đăng dựng trong Blender (tools/blender/make_harbor_assets.py): móng đá sâu 3 m lộ ra phía dốc
    # xuống, cửa + bậc thềm quay về lối lên (tây nam), kính buồng đèn = lamp bên dưới ở LIGHTHOUSE_LAMP_Y.
    var base: Vector3 = Vector3(at.x, Layout.baked_height(at) - 0.45, at.y)
    _prop("Lighthouse", HARBOR + "lighthouse.glb", base, 1.0, -PI * 0.25)
    var tower := StaticBody3D.new()
    tower.name = "LighthouseCollider"
    tower.position = base + Vector3.UP * 3.0
    var tower_shape := CollisionShape3D.new()
    var tower_cylinder := CylinderShape3D.new()
    tower_cylinder.radius = 3.25
    tower_cylinder.height = 10.0
    tower_shape.shape = tower_cylinder
    tower.add_child(tower_shape)
    add_child(tower, true)
    var lamp: MeshInstance3D = MeshInstance3D.new()
    var cage: CylinderMesh = CylinderMesh.new()
    cage.top_radius = 1.13
    cage.bottom_radius = 1.13
    cage.height = 1.4
    cage.radial_segments = 12
    var glass: StandardMaterial3D = StandardMaterial3D.new()
    glass.albedo_color = Color("#E5B66D")
    glass.emission = Color("#F4BA59")
    lamp.mesh = cage
    lamp.material_override = glass
    lamp.position = base + Vector3.UP * LIGHTHOUSE_LAMP_Y
    lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(lamp)
    beacon = OmniLight3D.new()
    beacon.position = lamp.position
    beacon.light_color = glass.emission
    beacon.light_energy = 1.55
    beacon.omni_range = 22.0
    add_child(beacon)
    beacon.visible = capture
    _beacon_glass = glass
    _beacon_glass.emission_enabled = capture
    if not capture:
        _beacon_position = lamp.position

    _build_lighthouse_rock()

func _build_lighthouse_rock() -> void:
    # Leave the ramp from (146, -22) to (165, -28) on the baked terrain.
    # Sun-bleached coastal cliff boulders (ENV_Rock_Coastal_01..03) sit on either flank.
    for spec: Array in [
        [COAST_ENV + "ENV_Rock_Coastal_02.glb", 144.0, -32.0, 3.4, -0.9, 0.4],
        [COAST_ENV + "ENV_Rock_Coastal_03.glb", 153.0, -32.7, 3.6, -1.1, -0.8],
        [COAST_ENV + "ENV_Rock_Coastal_02.glb", 162.0, -34.0, 3.2, -1.2, 0.6],
        [COAST_ENV + "ENV_Rock_Coastal_03.glb", 168.0, -21.5, 1.9, -0.9, 1.8],
        [COAST_ENV + "ENV_Rock_Coastal_02.glb", 174.8, -24.5, 3.8, -0.9, -0.2],
        [COAST_ENV + "ENV_Rock_Coastal_03.glb", 177.5, -31.0, 3.3, -0.9, 1.2],
        [COAST_ENV + "ENV_Rock_Coastal_01.glb", 152.5, -15.7, 2.0, -0.4, 1.35],
        [COAST_ENV + "ENV_Rock_Coastal_02.glb", 161.5, -17.8, 1.8, -0.45, -0.45],
        [COAST_ENV + "ENV_Rock_Coastal_03.glb", 149.7, -27.8, 1.8, -0.2, 1.1],
        [COAST_ENV + "ENV_Rock_Coastal_01.glb", 155.7, -20.6, 1.7, -0.25, -0.8],
        [COAST_ENV + "ENV_Rock_Coastal_02.glb", 166.0, -24.0, 1.6, -0.3, 2.2],
        [COAST_ENV + "ENV_Rock_Coastal_01.glb", 152.2, -29.7, 1.3, -0.5, 0.7],
        [COAST_ENV + "ENV_Rock_Coastal_01.glb", 158.5, -20.0, 1.45, -0.5, 1.6],
        [COAST_ENV + "ENV_Rock_Coastal_01.glb", 172.5, -23.4, 1.5, -0.4, 2.75],
    ]:
        var at: Vector3 = _grounded(Vector3(spec[1], 0.0, spec[2]))
        at.y += float(spec[4])
        var stone: String = spec[0]
        _prop("LighthouseRock", stone, at, float(spec[3]), float(spec[5]), stone.begins_with("mountain"))
        _coastal_rock_collider(stone, at, float(spec[3]), float(spec[5]))
    for at: Vector2 in [Vector2(147, -26), Vector2(151, -26.7), Vector2(154, -28.4),
            Vector2(155, -21), Vector2(158.5, -21.8), Vector2(162, -23.3),
            Vector2(164.5, -31.1), Vector2(166, -24.9), Vector2(168.4, -24.5)]:
        _place("LighthouseRock", CUSTOM_ENV + "foliage/ENV_Grass_Clump_Short_01.glb", at, 0.85, at.x)

## Bounds (scale 1) của đá biển: [tâm x, tâm z, đáy y, cao, bề ngang nhỏ nhất].
const COASTAL_ROCK_BOUNDS := {
    "ENV_Rock_Coastal_01.glb": [-0.115, 0.345, -0.27, 2.26, 2.99],
    "ENV_Rock_Coastal_02.glb": [-0.185, 0.08, -0.05, 1.90, 2.48],
    "ENV_Rock_Coastal_03.glb": [-0.11, 0.85, -0.32, 2.32, 3.42],
}

## Đá mỏm hải đăng không có va chạm nên nhân vật đi lọt vào trong khối đá (scale tới 3,8 = cao >7 m)
## và bị che kín như kẹt dưới mỏm đá. Trụ va chạm ôm phần thân đặc (70% bề ngang nhỏ nhất):
## không chặn lối lên hải đăng, mép đá vẫn cho bước sát.
func _coastal_rock_collider(stone: String, at: Vector3, size: float, yaw: float) -> void:
    var bounds: Array = COASTAL_ROCK_BOUNDS.get(stone.get_file(), [])
    if bounds.is_empty():
        return
    var shape := CylinderShape3D.new()
    shape.radius = float(bounds[4]) * 0.5 * size * 0.7
    shape.height = float(bounds[3]) * size
    var centre := Basis(Vector3.UP, yaw) * Vector3(float(bounds[0]), 0.0, float(bounds[1])) * size
    var body := StaticBody3D.new()
    body.name = "CoastalRockCollider"
    body.position = at + centre + Vector3.UP * (float(bounds[2]) + float(bounds[3]) * 0.5) * size
    var collider := CollisionShape3D.new()
    collider.shape = shape
    body.add_child(collider)
    add_child(body, true)

func light_beacon(show_effect: bool = false) -> void:
    if beacon.visible:
        return
    beacon.show()
    _beacon_glass.emission_enabled = true
    if show_effect:
        VFX.fireflies(self, _beacon_position, Vector3(2.0, 1.0, 2.0))

func _build_npcs() -> void:
    var people: Array[Array] = [
        ["coast_fisher", "Ranger", "A", "Ngư dân", "Holding_A", "tools", "Cá trốn dưới cầu cảng khi thủy triều dâng."],
        ["coast_shipwright", "Engineer", "B", "Thợ đóng tàu", "Pickaxing", "tools", "Ta đang đóng ván mới cho thuyền của Halden."],
        ["coast_trader", "Rogue", "C", "Thương nhân", "Idle_B", "", "Muối Bạch Triều phải phơi đủ ba nắng."],
        ["coast_guard", "Knight", "A", "Lính gác", "Idle_A", "", "Đồn đang để mắt tới vũng nước phía nam."],
        ["coast_scout", "Ranger", "B", "Trinh sát", "Idle_A", "", "Từ đường đèn hiệu có thể nhìn thấy cả bến."],
        ["coast_farmer", "Druid", "A", "Nông dân", "Digging", "tools", "Sau đợt triều này, bờ đê cần thêm đá và gỗ."],
        ["coast_herder", "Barbarian", "B", "Người chăn ngựa", "Holding_A", "tools", "Cứ nghe tiếng xe gỗ là đàn ngựa chạy ra."],
        ["coast_keeper", "Mage", "C", "Người gác Hải Đăng", "Idle_A", "", "Bình dầu còn nguyên, nhưng tim đèn lạnh ngắt."],
        ["coast_innkeeper", "Rogue", "B", "Chủ quán trọ", "Idle_B", "", "Bếp bến cảng có cá nướng và bánh mì."],
        ["coast_ferry", "Barbarian", "A", "Thuyền phu", "Idle_A", "", "Có hải đồ thì ta chở ra Quần Đảo phía đông."],
        ["coast_swamp_boat", "Rogue", "A", "Lái đò Đầm Lầy", "Idle_A", "", "Đò của ta men theo bờ tây, vào tận Đầm Lầy Sương Mực."],
    ]
    for entry: Array in people:
        var id: String = entry[0]
        var npc_name: String = str(_world.poi(id).name)
        var npc: Resident = Resident.new()
        npc.name = id
        npc.position = _world.poi_position(id)
        npc.position.y = Layout.baked_height(Vector2(npc.position.x, npc.position.z))
        npc.activity = entry[4]
        npc.before_boss = [entry[6]]
        npc.after_boss = [entry[6]]
        add_child(npc)
        var model: String = entry[1]
        var folder: String = "adventurers_extra" if model in ["Druid", "Engineer"] else "adventurers/characters"
        var model_path: String = "res://assets/kaykit/%s/%s.glb" % [folder, model]
        var texture_path: String = "res://assets/kaykit/adventurers_extra/%s_texture_alt_%s.png" % [model.to_lower(), entry[2]]
        npc.configure(model_path, texture_path, entry[5])
        npc.setup_speech()
        if id == "coast_fisher":
            ItemModels.hold(npc, "food_salmon")
            npc.waypoints = [npc.position, _grounded(npc.position + Vector3(-4.0, 0.0, 1.4))]
            npc.motion_speed = 1.15
            npc.stop_seconds = 3.5
        elif id == "coast_farmer":
            ItemModels.hold(npc, "rpg_shovel_02")
        elif id == "coast_shipwright":
            var work_tool: Node3D = ItemModels.hold(npc, "rpg_pickaxe_02")
            var lunch: Node3D = ItemModels.hold(npc, "food_bread", "l")
            npc.set_lunch_break(work_tool, lunch)
        residents.append(npc)
        if id == "coast_scout":
            npc.waypoints = [npc.position, _grounded(npc.position + Vector3(4, 0, 2))]
            npc.motion_speed = 1.4
            npc.stop_seconds = 2.5
        var label: Label3D = _label(npc, "%s\n%s" % [npc_name, entry[3]], 2.75, 24)
        label.visibility_range_end = 25.0
        npc.speech_offset = 3.55
        var marker: Label3D = _label(npc, "!", 4.28, 44)
        marker.modulate = CozyTheme.AMBER
        marker.hide()
        var prompt: String = "Nói với " + npc_name
        var fallback: Callable = Callable(_host, "_show_combat_text").bind(entry[6])
        if id == "coast_fisher":
            prompt = "Mua cá tươi"
            fallback = Callable(_host, "_open_shop").bind("fisher")
        elif id == "coast_innkeeper":
            prompt = "Nấu ăn"
            fallback = Callable(_host, "_open_shop").bind("cook")
        elif id == "coast_ferry":
            prompt = "Đi thuyền ra Quần Đảo Hải Tặc"
            fallback = Callable(_host, "_take_ferry").bind("to_isles")
        elif id == "coast_swamp_boat":
            prompt = "Đi đò tới Đầm Lầy Sương Mực"
            fallback = Callable(_host, "_take_ferry").bind("to_swamp")
        npcs.append({"node": npc, "home_yaw": 0.0, "prompt": prompt,
            "action": Callable(_host, "_talk_to_quest_npc").bind(npc_name, fallback),
            "npc_name": npc_name, "quest_marker": marker})

func _add_scatter() -> void:
    var points: Variant = JSON.parse_string(FileAccess.get_file_as_string(Layout.DIR + "scatter.json"))
    if not points is Array:
        push_error("Missing R2 scatter. Run gen_r2_maps.gd.")
        return
    const ROCK_MAP := {
        "rock_single_A": COAST_ENV + "ENV_Rock_Coastal_01.glb",
        "rock_single_B": COAST_ENV + "ENV_Rock_Coastal_02.glb",
        "rock_single_C": COAST_ENV + "ENV_Rock_Coastal_03.glb",
        "rock_single_D": COAST_ENV + "ENV_Rock_Coastal_01.glb",
        "rock_single_E": COAST_ENV + "ENV_Rock_Coastal_02.glb",
    }
    for row: Array in points:
        var section: String = row[0]
        var file_name: String = str(row[1])
        var at: Vector2 = Vector2(row[2], row[3])
        var sz: float = float(row[4])
        if section == "WaterPlants":
            _prop(section, file_name, Vector3(at.x, Layout.WATER_Y + 0.04, at.y), sz, float(row[5]))
        else:
            if section == "Scatter" and file_name.begins_with("tree"):
                continue  # cây lục giác cũ → cây MegaKit/Blender (NatureVegetation)
            if ROCK_MAP.has(file_name):
                file_name = str(ROCK_MAP[file_name])
                sz *= 0.24  # ENV_Rock_Coastal đã rộng ~3.2m ở scale 1.0
            if section == "Scatter":
                section += "_%d_%d" % [floori((at.x - _bounds.position.x) / 96.0), floori((at.y - _bounds.position.y) / 96.0)]
            _place(section, file_name, at, sz, float(row[5]))


## Điểm nhấn bản sắc Bờ Biển: biển chỉ đường Cổng Đông, cọc neo dây thừng Bến Cảng,
## khúc gỗ dạt + sao biển san hô trên bãi cát, bụi hoa ven lối và đèn lồng ấm quanh bến.
func _add_coastal_details() -> void:
    if ResourceLoader.exists(CUSTOM_ENV + "wooden_signpost.glb"):
        _place("CoastalDetails", CUSTOM_ENV + "wooden_signpost.glb", Vector2(43.5, Layout.GATE_Z + 4.8), 1.08, -0.35)
    # Gỗ dạt + sao biển & vỏ sò rải dọc bãi cát vàng (tránh cầu cảng).
    if ResourceLoader.exists(COAST_ENV + "ENV_Prop_Driftwood_01.glb"):
        for entry: Array in [
            [150.5, 25.5, 1.15, 0.35],
            [149.5, 29.0, 1.05, -0.55],
            [144.5, 42.5, 1.10, 0.85],
            [149.0, -14.0, 1.00, -0.25],
            [156.5, -18.5, 0.95, 1.15],
        ]:
            _place("CoastalDetails", COAST_ENV + "ENV_Prop_Driftwood_01.glb",
                Vector2(float(entry[0]), float(entry[1])), float(entry[2]), float(entry[3]))
    # Cọc neo gỗ quấn dây thừng dọc Bến Cảng & Xưởng Đóng Tàu.
    if ResourceLoader.exists(COAST_ENV + "ENV_Prop_HarborBollard_01.glb"):
        for entry: Array in [
            [150.5, -4.5, 1.05, 0.2],
            [151.0, 6.5, 1.05, 0.7],
            [144.5, -7.5, 1.00, 1.1],
            [144.0, 7.8, 1.00, -0.9],
        ]:
            _place("CoastalDetails", COAST_ENV + "ENV_Prop_HarborBollard_01.glb",
                Vector2(float(entry[0]), float(entry[1])), float(entry[2]), float(entry[3]), true)
    # Bụi hoa sắc màu tại Cổng Đông, Quảng trường Bến Cảng, Nông Trại và Pháo Đài Hải Quân.
    if ResourceLoader.exists(NATURE + "Bush_Common_Flowers.gltf"):
        for entry: Array in [
            [41.5, Layout.GATE_Z - 4.2, 0.95, 0.4],
            [41.5, Layout.GATE_Z + 4.4, 0.90, -1.1],
            [115.5, -3.5, 0.92, 0.7],
            [124.5, 6.8, 0.88, 2.2],
            [76.5, 29.5, 0.94, -0.5],
            [90.5, -18.5, 0.88, 1.4],
        ]:
            _place("CoastalDetails", NATURE + "Bush_Common_Flowers.gltf",
                Vector2(float(entry[0]), float(entry[1])), float(entry[2]), float(entry[3]))
    # Sỏi biển ven mép nước & mũi Hải Đăng.
    if ResourceLoader.exists(NATURE + "Pebble_Round_1.gltf"):
        for entry: Array in [
            [149.0, 15.0, 1.1, 0.5],
            [148.0, 23.0, 0.95, -1.0],
            [147.0, 34.0, 1.15, 1.8],
            [151.5, -12.5, 1.0, 0.9],
            [157.0, -24.5, 1.2, -0.4],
        ]:
            _place("CoastalDetails", NATURE + "Pebble_Round_1.gltf",
                Vector2(float(entry[0]), float(entry[1])), float(entry[2]), float(entry[3]))
    # Đèn ấm nhẹ tại Bến Cảng & Bãi Hải Tặc (không bóng đổ để giữ hiệu năng Mobile).
    for lamp_pos: Vector2 in [Vector2(147.0, 0.5), Vector2(124.0, -2.0), Vector2(138.0, 41.5)]:
        var light := OmniLight3D.new()
        light.position = _grounded(Vector3(lamp_pos.x, 0.0, lamp_pos.y)) + Vector3.UP * 2.8
        light.light_color = Color("#FFBE6B")
        light.light_energy = 1.15
        light.omni_range = 12.0
        light.shadow_enabled = false
        add_child(light)

func _add_food_decor() -> void:
    for display: Array in [
        [Vector3(120, 0, -7.6), [
            ["Bread/Loaf/Loaf_01", Vector3(-0.52, 0, 0.02), 0.44],
            ["Fruits/Pear/Pear_01", Vector3(-0.18, 0, -0.18), 0.25],
            ["Cheese/Hole_Cheese/Hole_Cheese_01", Vector3(0.16, 0, 0.22), 0.35],
            ["Vegetables/Cabbage/Cabbage_01", Vector3(0.50, 0, -0.12), 0.33],
            ["Fish/Halibut/Halibut_01", Vector3(0.82, 0, 0.12), 0.51],
        ]],
        [Vector3(108.7, 0, 5.9), [
            ["Dessert/Cake/Cake_02", Vector3(-0.36, 0, 0.02), 0.51],
            ["Cutlery/Fork_01", Vector3(0.25, 0, 0.13), 0.29],
            ["Utensils/Ladle", Vector3(0.61, 0, -0.13), 0.36],
            ["Utensils/Kitchen_Knife_01", Vector3(0.25, 0, -0.16), 0.29],
        ]],
        [Vector3(85.7, 0, 30.8), [
            ["Jars/Honey/Honey_02", Vector3(-0.54, 0, -0.10), 0.36],
            ["Jars/Jam_Round/Jam_Round_01", Vector3(-0.10, 0, 0.05), 0.37],
            ["Vegetables/Pumpkin/Pumpkin", Vector3(0.47, 0, 0.04), 0.63],
        ]],
    ]:
        var at: Vector3 = _grounded(display[0])
        var table: Node3D = ItemModels.model("res://assets/kaykit/furniture/models/table_medium.gltf", 1.9, Color.WHITE, true)
        table.position = at
        add_child(table)
        var props: Array[Array] = []
        props.assign(display[1])
        ItemModels.food_display(self, at + Vector3.UP * 0.86, props)


func _build_interactions() -> void:
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "shrine"):
        var id: String = str(poi.id)
        var node: Node3D = _interaction(id, _grounded(_world.poi_position(id)), "Lưu và hồi máu",
            Callable(_host, "_use_coast_shrine").bind(id))
        _label(node, str(poi.name), 2.4, 26).visibility_range_end = 26.0
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "chest"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_world.poi_position(id))
        var locked: bool = id in FoodTreasure.LOCKED_COAST_CHESTS
        var node: Node3D = _interaction(id, at, "Mở rương khóa" if locked else "Mở rương",
            Callable(_host, "_claim_coast_poi").bind(id))
        var chest: TreasureChest = TreasureChest.new()
        node.add_child(chest)
        chest.scale = Vector3.ONE * 0.8
        chest.build(Color("#D2E3F3") if locked else Color.WHITE)
        _chests[id] = chest
        _claim_nodes[id] = node
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "resource"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_world.poi_position(id))
        var node: Node3D = _interaction(id, at, "Nhặt " + str(poi.name),
            Callable(_host, "_claim_coast_poi").bind(id))
        var path: String = "resource_lumber.gltf" if id == "coast_timber" else "resource_stone.gltf"
        var packed: PackedScene = load(EXTRA + path) as PackedScene
        var prop: Node3D = packed.instantiate() as Node3D
        prop.scale = Vector3.ONE * 4.2
        prop.position.y = 0.08
        node.add_child(prop)
        KayKitCharacter.apply_toon(prop)
        _claim_nodes[id] = node

func _interaction(id: String, at: Vector3, prompt: String, action: Callable) -> Node3D:
    var node: Node3D = Node3D.new()
    node.name = id
    node.position = at
    add_child(node)
    npcs.append({"node": node, "prompt": prompt, "action": action})
    return node

func _build_gate() -> void:
    var at: Vector3 = Vector3(_bounds.position.x, 0.0, Layout.GATE_Z)
    _gate = _box_collision(at + Vector3.UP * 2.0, Vector3(0.9, 5.0, Layout.GATE_HALF * 2.0))
    _gate.name = "CoastGate"
    var packed: PackedScene = preload("res://assets/kaykit/hexagon_extra/fence_wood_straight.gltf")
    _gate_visual = Node3D.new()
    _gate_visual.position = at
    add_child(_gate_visual)
    for z: float in [-2.6, 0.0, 2.6]:
        var piece: Node3D = packed.instantiate() as Node3D
        piece.position.z = z
        piece.rotation.y = PI * 0.5
        piece.scale = Vector3.ONE * 2.8
        _gate_visual.add_child(piece)
        KayKitCharacter.apply_toon(piece)
    _label(_gate_visual, "Cổng Đông", 2.6, 34).visibility_range_end = 28.0
    _gate_hint = _interaction("CoastGateHint", at - Vector3.RIGHT * 2.0, "Kiểm tra Cổng Đông",
        Callable(_host, "_coast_gate_hint"))

func update_life(delta: float, viewer: Vector3, show_speech: bool) -> void:
    for sails: Node3D in _windmill_sails:
        if is_instance_valid(sails):
            sails.rotate_object_local(Vector3.BACK, 0.5 * delta)
    var nearest: Resident = null
    var best: float = Resident.SPEECH_RADIUS * Resident.SPEECH_RADIUS
    for resident: Resident in residents:
        resident.update_activity(delta, viewer)
        var distance: float = resident.global_position.distance_squared_to(viewer)
        if show_speech and distance < best:
            nearest = resident
            best = distance
    for resident: Resident in residents:
        resident.update_speech(delta, resident == nearest, false)

func set_land_visible(show_land: bool) -> void:
    if _land_visible == show_land:
        return
    _land_visible = show_land
    if not show_land:
        _culled_children.clear()
        for child: Node in get_children():
            if not (child is Node3D) or child.name == "CoastSea":
                continue
            if child == _gate_visual or child == _gate_hint or child == beacon:
                continue
            var n3 := child as Node3D
            if n3.visible:
                n3.visible = false
                _culled_children.append(n3)
    else:
        for n3: Node3D in _culled_children:
            if is_instance_valid(n3):
                n3.visible = true
        _culled_children.clear()


func set_gate_open(open: bool) -> void:
    _gate.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
    _gate_visual.visible = not open
    _gate_hint.visible = not open

func restore_claims(claims: Dictionary, animated_id: String = "") -> void:
    for id: String in _claim_nodes:
        var claimed: bool = claims.has(id)
        var node: Node3D = _claim_nodes[id]
        if _chests.has(id):
            _chests[id].set_open(claimed, id == animated_id)
            node.set_meta("claimed", claimed)
        else:
            node.visible = not claimed


func shrine_respawn(id: String) -> Vector3:
    return _grounded(_world.poi_position(id) + Vector3(0.0, 0.0, 1.6)) + Vector3.UP * 1.05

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

func _grounded(at: Vector3) -> Vector3:
    at.y = Layout.baked_height(Vector2(at.x, at.z))
    return at

func _place(section: String, file_name: String, at: Vector2, size: float, yaw: float = 0.0,
        solid: bool = false) -> void:
    _prop(section, file_name, _grounded(Vector3(at.x, 0, at.y)), size, yaw, solid)

func _prop(section: String, file_name: String, at: Vector3, size: float, yaw: float = 0.0,
        solid: bool = false) -> void:
    var key: Array = [section, file_name]
    var transforms: Array = _props.get(key, [])
    transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))
    _props[key] = transforms
    if solid:
        _solid_props[key] = true

func _flush_props() -> void:
    var batches: Dictionary = {}
    var palette: Texture2D = load(COAST_POLISHED + "hexagons_medieval.png") as Texture2D if ResourceLoader.exists(COAST_POLISHED + "hexagons_medieval.png") else null
    for key: Array in _props:
        var file_name: String = str(key[1])
        var path: String = file_name if file_name.begins_with("res://") else EXTRA + file_name + ".gltf"
        var polished := not file_name.begins_with("res://") and ResourceLoader.exists(COAST_POLISHED + file_name + ".gltf")
        if polished:
            path = COAST_POLISHED + file_name + ".gltf"
        var scene: PackedScene = load(path) as PackedScene
        if scene == null:
            push_error("Missing coast prop: " + path)
            continue
        var source: Node3D = scene.instantiate() as Node3D
        var is_custom := path.begins_with(CUSTOM_ENV)
        var keep_native := path.ends_with("wooden_signpost.glb") or path.ends_with("Bush_Common_Flowers.gltf")
        if is_custom and not keep_native:
            _apply_custom_toon(source, path.contains("ENV_Rock_Coastal"))
            if path.begins_with(COAST_BUILDINGS):
                # Nhà che nhân vật (camera +X+Z): đục lỗ dither quanh người chơi như cây.
                for mesh_node: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
                    for s in mesh_node.mesh.get_surface_count() if mesh_node.mesh != null else 0:
                        var bm := mesh_node.mesh.surface_get_material(s) as ShaderMaterial
                        if bm != null:
                            bm.set_shader_parameter("occlude", true)
        elif not keep_native:
            KayKitCharacter.apply_toon(source)
            if path.begins_with(EXTRA) or polished:
                _grade_kaykit(source, polished, palette)
        var transforms: Array = _props[key]
        for mesh_node: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
            if mesh_node.mesh == null:
                continue
            var local: Transform3D = _local_to(mesh_node, source)
            if _solid_props.has(key):
                for transform: Transform3D in transforms:
                    var bounds: AABB = transform * local * mesh_node.get_aabb()
                    var footprint: Vector3 = bounds.size * Vector3(0.73, 0.5, 0.73)
                    _box_collision(bounds.position + Vector3(bounds.size.x, footprint.y, bounds.size.z) * 0.5,
                        footprint.max(Vector3(0.65, 1.5, 0.65)))
            if transforms.size() > 1 or is_custom or keep_native:
                _piece_multimesh(mesh_node, transforms, local, file_name.get_file().get_basename(), str(key[0]))
                continue
            var material: ShaderMaterial = mesh_node.material_override as ShaderMaterial
            var texture: Texture2D = material.get_shader_parameter("albedo_texture") as Texture2D
            var batch_key: Array = [key[0], texture if texture != null else material, polished]
            if not batches.has(batch_key):
                var surface: SurfaceTool = SurfaceTool.new()
                surface.begin(Mesh.PRIMITIVE_TRIANGLES)
                surface.set_material(material)
                batches[batch_key] = surface
            var batch: SurfaceTool = batches[batch_key]
            for i: int in mesh_node.mesh.get_surface_count():
                batch.append_from(mesh_node.mesh, i, (transforms[0] as Transform3D) * local)
        source.free()
    for key: Array in batches:
        var surface: SurfaceTool = batches[key]
        var mesh: MeshInstance3D = MeshInstance3D.new()
        mesh.name = str(key[0])
        mesh.mesh = surface.commit()
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if key[0] == "DistantRim":
            mesh.visibility_range_end = 215.0
        add_child(mesh)
    _props.clear()
    _solid_props.clear()

func _apply_custom_toon(root: Node3D, warm_stone: bool = false) -> void:
    for mesh_node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
        if mesh_node.mesh == null:
            continue
        var mesh := mesh_node.mesh.duplicate() as Mesh
        for surface in mesh.get_surface_count():
            var original := mesh.surface_get_material(surface) as StandardMaterial3D
            var material := ShaderMaterial.new()
            material.shader = VEGETATION
            material.set_shader_parameter("wind", 0.0)
            material.set_shader_parameter("occlude", false)
            material.set_shader_parameter("use_vertex_color", true)
            material.set_shader_parameter("sun_wrap", 0.35)
            if warm_stone:
                # Cùng độ sáng ấm với đá rêu R0/R1 (đồng bộ tông đá giữa các vùng).
                material.set_shader_parameter("stone_lift", 0.8)
                material.set_shader_parameter("stone_lift_color", Color(0.82, 0.69, 0.50))
            if original != null:
                material.set_shader_parameter("color", original.albedo_color)
                material.set_shader_parameter("textured", original.albedo_texture != null)
                if original.albedo_texture != null:
                    material.set_shader_parameter("albedo", original.albedo_texture)
            mesh.surface_set_material(surface, material)
        mesh_node.mesh = mesh


func _piece_multimesh(source: MeshInstance3D, transforms: Array, local: Transform3D,
        label: String, section: String) -> void:
    var multi: MultiMesh = MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = source.mesh
    multi.instance_count = transforms.size()
    var bounds: AABB = AABB()
    for i: int in transforms.size():
        var transform: Transform3D = (transforms[i] as Transform3D) * local
        multi.set_instance_transform(i, transform)
        var item: AABB = transform * source.get_aabb()
        bounds = item if i == 0 else bounds.merge(item)
    multi.custom_aabb = bounds.grow(0.35)
    var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
    instance.name = section + "_" + label
    instance.multimesh = multi
    instance.material_override = source.material_override
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if section.begins_with("Scatter"):
        instance.visibility_range_end = 54.0 + bounds.size.length() * 0.5
    add_child(instance)

func _local_to(node: Node3D, root: Node3D) -> Transform3D:
    var xf: Transform3D = node.transform
    var parent: Node3D = node.get_parent() as Node3D
    while parent != null and parent != root:
        xf = parent.transform * xf
        parent = parent.get_parent() as Node3D
    return xf

func _box_collision(at: Vector3, size: Vector3, yaw: float = 0.0) -> StaticBody3D:
    var body: StaticBody3D = StaticBody3D.new()
    body.position = at
    body.rotation.y = yaw
    var shape: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)
    return body

func _boundary() -> void:
    var midpoint: Vector2 = _bounds.get_center()
    for z: float in [_bounds.position.y - 0.35, _bounds.end.y + 0.35]:
        _box_collision(Vector3(midpoint.x, 4, z), Vector3(_bounds.size.x, 14, 0.8))
    var opening: Vector2 = Vector2(Layout.GATE_Z - Layout.GATE_HALF, Layout.GATE_Z + Layout.GATE_HALF)
    for span: Vector2 in [Vector2(_bounds.position.y, opening.x), Vector2(opening.y, _bounds.end.y)]:
        _box_collision(Vector3(_bounds.position.x, 4, (span.x + span.y) * 0.5), Vector3(0.65, 14, span.y - span.x))
    # Shallow surf remains walkable. A continuous reef limits the depth beyond it.
    # Chừa khe đúng dải cầu tàu (lan can va chạm hai bên cầu tàu nối kín khe).
    var cut := Vector2(PIER_ORIGIN.z - PIER_WIDTH * 0.5 - 0.1, PIER_ORIGIN.z + PIER_WIDTH * 0.5 + 0.1)
    for z: int in range(roundi(_bounds.position.y), roundi(_bounds.end.y), 3):
        var a: Vector2 = Vector2(Layout.safe_edge(z), z)
        var b: Vector2 = Vector2(Layout.safe_edge(z + 3), z + 3)
        if b.y <= cut.x or a.y >= cut.y:
            _reef_wall(a, b)
            continue
        if a.y < cut.x:
            _reef_wall(a, a.lerp(b, inverse_lerp(a.y, b.y, cut.x)))
        if b.y > cut.y:
            _reef_wall(a.lerp(b, inverse_lerp(a.y, b.y, cut.y)), b)

func _reef_wall(a: Vector2, b: Vector2) -> void:
    var at: Vector2 = (a + b) * 0.5
    _box_collision(Vector3(at.x, 1.0, at.y), Vector3(a.distance_to(b) + 0.45, 9, 0.65), -(b - a).angle())

## Cầu tàu gỗ Bến Hải Phong: sàn đi được (hộp va chạm), lan can va chạm quanh mép (từ đáy biển lên
## cao hơn sàn: không lọt xuống nước sâu, không chui gầm), chừa đầu bờ để bước lên.
func _harbor_pier() -> void:
    var o := PIER_ORIGIN
    _prop("Harbor", HARBOR + "wooden_pier.glb", o, 1.0)
    var head_x: float = o.x + PIER_LENGTH + PIER_HEAD * 0.5
    _box_collision(Vector3(o.x + PIER_LENGTH * 0.5, o.y - 0.15, o.z), Vector3(PIER_LENGTH, 0.3, PIER_WIDTH))
    _box_collision(Vector3(head_x, o.y - 0.15, o.z), Vector3(PIER_HEAD, 0.3, PIER_HEAD))
    var wall_y: float = (o.y + 1.3 - 3.0) * 0.5
    var wall_h: float = o.y + 1.3 + 3.0
    var run: float = PIER_LENGTH - 0.6
    for side: float in [-1.0, 1.0]:
        _box_collision(Vector3(o.x + 0.6 + run * 0.5, wall_y, o.z + side * (PIER_WIDTH * 0.5 + 0.12)),
            Vector3(run, wall_h, 0.3))
        _box_collision(Vector3(head_x, wall_y, o.z + side * (PIER_HEAD * 0.5 + 0.12)), Vector3(PIER_HEAD, wall_h, 0.3))
        var stub: float = (PIER_HEAD - PIER_WIDTH) * 0.5
        _box_collision(Vector3(o.x + PIER_LENGTH - 0.12, wall_y, o.z + side * (PIER_WIDTH * 0.5 + stub * 0.5)),
            Vector3(0.3, wall_h, stub))
    _box_collision(Vector3(o.x + PIER_LENGTH + PIER_HEAD + 0.12, wall_y, o.z), Vector3(0.3, wall_h, PIER_HEAD))

## Sông Cửa Biển (Layout.RIVER_*): mặt nước dùng material biển nhưng độ sâu màu ngắn hơn (lòng sông
## cạn vẫn ra sắc xanh sâu dần vào giữa dòng); nối ra biển ở ô RIVER_MOUTH, hồ nguồn, cầu vòm đá,
## lau sậy / đá vàng / gỗ dạt / lá súng (RiverGarden._make_multimesh, cùng ngôn ngữ suối R1),
## thuyền con neo bờ (shader nổi của R1) và sự sống trên sông (r2_river_life.gd).
const RIVER_SEA_X: float = 145.0
const RIVER_MOUTH: Rect2 = Rect2(145.0, 9.0, 23.0, 20.0)
const RIVER_POND_RECT: Rect2 = Rect2(87.0, 7.0, 17.0, 20.0)
const RIVER_KEEP_CLEAR: Array = [Vector2(140, 10), Vector2(131, 10), Vector2(123, 12), Vector2(112, 13)]
const RiverLife := preload("res://prototype/world/regions/r2_river_life.gd")
const RIVER_FLOAT := preload("res://world/shared/r1_float.gdshader")

static func river_center_z(x: float) -> float:
    var line: PackedVector2Array = Layout.river_line()
    for i: int in line.size() - 1:
        var a: Vector2 = line[i]
        var b: Vector2 = line[i + 1]
        if (x <= a.x and x >= b.x) or (x >= a.x and x <= b.x):
            return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x)) if not is_equal_approx(a.x, b.x) else a.y
    return line[line.size() - 1].y

func _river(capture: bool) -> void:
    var root := Node3D.new()
    root.name = "CoastRiver"
    add_child(root)
    var water := _sea_material.duplicate() as ShaderMaterial
    water.set_shader_parameter("depth_size", 1.15)
    water.set_shader_parameter("bottom_tint_mix", 0.3)
    # Mặt nước: dải cắt dọc theo trục x; từ RIVER_SEA_X trở ra là đúng ô RIVER_MOUTH đã chừa ở dải biển.
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_normal(Vector3.UP)
    var x0: float = RIVER_POND_RECT.end.x
    var x1: float = RIVER_MOUTH.end.x
    var steps: int = ceili((x1 - x0) / 1.5)
    var prev: Array = []
    for i: int in steps + 1:
        var x: float = lerpf(x0, x1, float(i) / float(steps))
        var row: Array
        if x >= RIVER_SEA_X - 0.01:
            row = [Vector3(x, Layout.WATER_Y, RIVER_MOUTH.position.y), Vector3(x, Layout.WATER_Y, RIVER_MOUTH.end.y)]
        else:
            var z: float = river_center_z(x)
            var w: float = Layout.river_half_width(x) + 2.2
            row = [Vector3(x, Layout.WATER_Y, z - w), Vector3(x, Layout.WATER_Y, z + w)]
        if not prev.is_empty():
            for v: Vector3 in [prev[0], row[0], prev[1], prev[1], row[0], row[1]]:
                surface.set_uv(Vector2(v.x, v.z))
                surface.add_vertex(v)
        prev = row
    var ribbon := MeshInstance3D.new()
    ribbon.name = "RiverWater"
    ribbon.mesh = surface.commit()
    ribbon.material_override = water
    ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(ribbon)
    var pond := MeshInstance3D.new()
    pond.name = "RiverSpringPond"
    var plane := PlaneMesh.new()
    plane.size = RIVER_POND_RECT.size
    pond.mesh = plane
    pond.position = Vector3(RIVER_POND_RECT.get_center().x, Layout.WATER_Y, RIVER_POND_RECT.get_center().y)
    pond.material_override = water
    pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(pond)
    _river_bridge(capture)
    _river_banks(root)
    _river_boats(root)
    root.add_child(RiverLife.new().setup(river_center_z))

## Cầu vòm đá (tools/blender/make_river_assets.py): mặt cầu vồng HUMP ở giữa nhịp.
const BRIDGE_HUMP: float = 0.5

func _river_bridge(capture: bool) -> void:
    var c: Vector2 = Layout.BRIDGE_CENTER
    var dir: Vector2 = Layout.BRIDGE_DIR
    var yaw: float = atan2(dir.x, dir.y)
    var at := Vector3(c.x, Layout.BRIDGE_DECK_Y, c.y)
    var basis := Basis(Vector3.UP, yaw)
    var length: float = Layout.BRIDGE_HALF_LENGTH * 2.0
    var width: float = Layout.BRIDGE_HALF_WIDTH * 2.0
    _prop("River", RiverGarden.DIR + "stone_bridge.glb", at, 1.0, yaw)
    # Mặt cầu cong: lưới tam giác theo đường vồng (trừ phần lát đá dày ~1 cm).
    var faces := PackedVector3Array()
    var walk: float = width * 0.5 - 0.36
    var n: int = 16
    for i: int in n:
        var z0: float = -length * 0.5 + length * float(i) / float(n)
        var z1: float = -length * 0.5 + length * float(i + 1) / float(n)
        var y0: float = BRIDGE_HUMP * (1.0 - pow(2.0 * z0 / length, 2.0)) + 0.01
        var y1: float = BRIDGE_HUMP * (1.0 - pow(2.0 * z1 / length, 2.0)) + 0.01
        var a := Vector3(-walk - 0.2, y0, z0)
        var b := Vector3(walk + 0.2, y0, z0)
        var cc := Vector3(walk + 0.2, y1, z1)
        var d := Vector3(-walk - 0.2, y1, z1)
        faces.append_array([a, b, cc, a, cc, d])
    var deck := ConcavePolygonShape3D.new()
    deck.set_faces(faces)
    var body := StaticBody3D.new()
    body.name = "StoneBridgeDeck"
    body.position = at
    body.rotation.y = yaw
    var shape := CollisionShape3D.new()
    shape.shape = deck
    body.add_child(shape)
    add_child(body, true)
    # Lan can (mặt trong ở ±walk), khối kín dưới nhịp (không chui gầm cầu).
    for side: float in [-1.0, 1.0]:
        _box_collision(at + basis * Vector3(side * (walk + 0.2), 0.0, 0.0), Vector3(0.4, 4.5, length), yaw)
    _box_collision(at - Vector3.UP * 1.65, Vector3(width, 3.0, length - 0.6), yaw)
    if not capture:
        var link := NavigationLink3D.new()
        var a: Vector2 = c - dir * (Layout.BRIDGE_HALF_LENGTH + 0.8)
        var b: Vector2 = c + dir * (Layout.BRIDGE_HALF_LENGTH + 0.8)
        link.start_position = _grounded(Vector3(a.x, 0, a.y)) + Vector3.UP * 0.05
        link.end_position = _grounded(Vector3(b.x, 0, b.y)) + Vector3.UP * 0.05
        add_child(link)

## Thuyền con (skiff R1) neo sát bờ, dập dềnh bằng shader nổi; cọc neo trên bờ.
func _river_boats(root: Node3D) -> void:
    var skiffs: Array = []
    var bollards: Array = []
    for spec: Array in [[137.0, -1.0, 0.2], [113.5, 1.0, -0.15], [99.5, -1.0, 0.5], [149.5, 1.0, -0.25]]:
        var x: float = float(spec[0])
        var side: float = float(spec[1])
        var z: float = river_center_z(x) + side * (Layout.river_half_width(x) - 1.0)
        var tangent := Vector2(1.0, river_center_z(x + 0.5) - river_center_z(x - 0.5)).normalized()
        # Mô hình skiff nằm dọc trục X.
        var yaw: float = atan2(-tangent.y, tangent.x) + float(spec[2])
        skiffs.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, Layout.WATER_Y + 0.04 - 0.22, z)))
        var post := Vector2(x + 1.2, z + side * 1.9)
        bollards.append(post)
    var scene := load(RiverGarden.DIR + "skiff.glb") as PackedScene
    if scene != null:
        var source := scene.instantiate()
        var found := source.find_children("*", "MeshInstance3D", true, false)
        if not found.is_empty():
            var src := found.front() as MeshInstance3D
            var local := _local_to(src, source as Node3D)
            var floating := ShaderMaterial.new()
            floating.shader = RIVER_FLOAT
            floating.set_shader_parameter("boat", true)
            var multi := MultiMesh.new()
            multi.transform_format = MultiMesh.TRANSFORM_3D
            multi.mesh = src.mesh
            multi.instance_count = skiffs.size()
            for i: int in skiffs.size():
                multi.set_instance_transform(i, (skiffs[i] as Transform3D) * local)
            multi.custom_aabb = AABB(Vector3(90, -2, 6), Vector3(70, 5, 26))
            var node := MultiMeshInstance3D.new()
            node.name = "River_skiff"
            node.multimesh = multi
            node.material_override = floating
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            node.visibility_range_end = 90.0
            root.add_child(node)
        source.free()
    for post: Vector2 in bollards:
        if Layout.river_edge(post) > 0.4:
            _place("River", COAST_ENV + "ENV_Prop_HarborBollard_01.glb", post, 0.9, post.x)
func _river_clear(p: Vector2, radius: float) -> bool:
    if p.distance_to(Layout.BRIDGE_CENTER) < Layout.BRIDGE_HALF_LENGTH + 2.0:
        return false
    for spot: Vector2 in RIVER_KEEP_CLEAR:
        if p.distance_to(spot) < 3.6 + radius:
            return false
    return Layout.BOUNDS.has_point(p)

func _river_banks(root: Node3D) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20817
    var groups: Dictionary = {}
    var add := func(kind: String, p: Vector2, y: float, size: float, yaw: float) -> void:
        var list: Array = groups.get(kind, [])
        list.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(p.x, y, p.y)))
        groups[kind] = list
    var specs: Dictionary = RiverGarden.SPECS
    # Lau sậy ven mép nước, hai bờ, so le.
    var x: float = 101.0
    while x < 152.0:
        for side: float in [-1.0, 1.0]:
            var jitter: float = rng.randf_range(-0.9, 0.9)
            var px: float = x + jitter + (1.4 if side > 0.0 else 0.0)
            var p := Vector2(px, river_center_z(px) + side * (Layout.river_half_width(px) + rng.randf_range(-0.4, 0.5)))
            if _river_clear(p, 0.6) and rng.randf() < 0.8:
                add.call("sedge", p, Layout.baked_height(p) + float(specs.sedge.sink), rng.randf_range(0.8, 1.25), rng.randf_range(-PI, PI))
        x += rng.randf_range(2.6, 3.8)
    # Đá vàng thấp nhô ra mép nước, thưa hơn.
    x = 104.0
    var flip: float = 1.0
    while x < 150.0:
        var kind: String = "shelf" if rng.randf() < 0.6 else "outcrop"
        var p := Vector2(x, river_center_z(x) + flip * (Layout.river_half_width(x) + rng.randf_range(0.4, 1.3)))
        if _river_clear(p, 1.2):
            add.call(kind, p, Layout.baked_height(p) + float(specs[kind].sink), rng.randf_range(0.45, 0.7), rng.randf_range(-PI, PI))
        flip = -flip
        x += rng.randf_range(7.0, 11.0)
    # Hồ nguồn: vách đá vàng phía đồi, sen trong hồ.
    var spring: Vector2 = Layout.RIVER_SPRING
    for spec: Array in [["buttress", 205.0, 0.7, 0.6], ["terrace", 250.0, 0.62, 2.1], ["outcrop", 160.0, 0.55, 4.0], ["shelf", 300.0, 0.6, 1.0]]:
        var dir := Vector2.from_angle(deg_to_rad(float(spec[1])))
        var p: Vector2 = spring + dir * (Layout.RIVER_SPRING_RADIUS + Layout.river_half_width(spring.x) + 0.9)
        add.call(str(spec[0]), p, Layout.baked_height(p) + float(specs[spec[0]].sink), float(spec[2]), float(spec[3]))
    for p: Vector2 in [Vector2(151.0, 21.5), Vector2(108.0, 22.0)]:
        add.call("drift", p, Layout.baked_height(p) + float(specs.drift.sink), 0.9, rng.randf_range(-PI, PI))
    for kind: String in groups:
        var node: MultiMeshInstance3D = RiverGarden._make_multimesh(kind, RiverGarden.DIR + str(specs[kind].file),
            specs[kind], groups[kind], "River_" + kind)
        if node != null:
            root.add_child(node)
    # Lá súng trên mặt hồ nguồn và các khúc sông lặng.
    var lilies: Array = []
    for i: int in 7:
        var p: Vector2 = spring + Vector2.from_angle(float(i) * 2.1) * rng.randf_range(1.0, 3.6)
        lilies.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.0)), Vector3(p.x, Layout.WATER_Y + 0.02, p.y)))
    for lx: float in [108.0, 117.5, 136.5, 143.0]:
        var p := Vector2(lx, river_center_z(lx) + (Layout.river_half_width(lx) - 1.0) * (1.0 if int(lx) % 2 == 0 else -1.0))
        lilies.append(Transform3D(Basis(Vector3.UP, lx).scaled(Vector3.ONE * 0.8), Vector3(p.x, Layout.WATER_Y + 0.02, p.y)))
    var lily_spec := {"wrap": 0.45, "fade": 46.0, "occ": false, "wind": 0.0}
    var lily: MultiMeshInstance3D = RiverGarden._make_multimesh("lily", CUSTOM_ENV + "lily_pad_cluster.glb", lily_spec, lilies, "River_lily")
    if lily != null:
        root.add_child(lily)

## Nhà đã polish: AO/độ cong trong vertex color + vân bề mặt (như _add_building ở R0).
## Prop KayKit thường: chỉ đổi sang palette đã chỉnh màu.
func _grade_kaykit(source: Node3D, polished: bool, palette: Texture2D) -> void:
    for mesh_node: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
        var materials: Array = [mesh_node.material_override]
        if mesh_node.mesh != null:
            for s: int in mesh_node.mesh.get_surface_count():
                materials.append(mesh_node.get_surface_override_material(s))
        for material: Variant in materials:
            var shader_material := material as ShaderMaterial
            if shader_material == null:
                continue
            if polished:
                shader_material.set_shader_parameter("character_vertex_color", true)
                shader_material.set_shader_parameter("character_tint", POLISHED_TINT)
                shader_material.set_shader_parameter("surface_detail", 1.0)
            elif palette != null and shader_material.get_shader_parameter("albedo_texture") != null:
                shader_material.set_shader_parameter("albedo_texture", palette)


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh người gác Hải Đăng Bạch Triều (Chương 2).
func _add_story_lyra() -> void:
    StoryCastScript.spawn_lyra(self, _host, Layout.ID, "Alden",
        func(p: Vector2) -> float: return Layout.baked_height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
