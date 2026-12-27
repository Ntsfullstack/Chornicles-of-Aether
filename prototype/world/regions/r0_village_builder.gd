extends "res://prototype/world/regions/region_builder.gd"

const NameTag := preload("res://prototype/world/name_tag.gd")
const VillageResident := preload("res://prototype/world/village_resident.gd")
const CoastLayout := preload("res://prototype/world/regions/r2_layout.gd")
const VillageAmbientAudio := preload("res://prototype/world/village_ambient_audio.gd")
const VillageHouseKit := preload("res://prototype/world/village_house_kit.gd")

const HEX := "res://assets/kaykit/hexagon/"
const HEX_EXTRA := "res://assets/kaykit/hexagon_extra/"
const K := "res://assets/kaykit/"
const HEX_SCALE := 4.5
## Quảng trường bo tròn (siêu elip) quanh tâm + bán kính; VILLAGE_PLAZA là hình chữ nhật bao ngoài.
const PLAZA_CENTER := Vector2(-3.0, 4.0)
const PLAZA_RADII := Vector2(9.0, 8.0)
const VILLAGE_PLAZA := Rect2(-12.0, -4.0, 18.0, 16.0)
## Nửa bề rộng trục đường Bắc (vệt bánh xe ở cổng Bắc trong ground.gdshader).
const VILLAGE_ROAD_HALF := 2.6
## Mạng đường làng: [các điểm XZ, nửa bề rộng]. Vẽ vào mask mặt đất (kênh B) nên đường uốn được.
const VILLAGE_ROADS := [
    [[Vector2(0.0, -37.0), Vector2(0.0, -24.0), Vector2(-0.5, -15.0), Vector2(-1.5, -6.0)], 2.6],
    [[Vector2(4.5, 2.5), Vector2(14.0, 3.2), Vector2(24.0, 3.0), Vector2(37.0, 3.0)], 2.4],
    [[Vector2(-2.0, 11.0), Vector2(-1.2, 18.0), Vector2(-4.0, 25.0), Vector2(-10.0, 30.5)], 1.7],
    [[Vector2(-1.2, 18.0), Vector2(8.0, 21.0), Vector2(19.0, 21.5)], 1.5],
    [[Vector2(-11.0, 5.5), Vector2(-17.0, 6.2), Vector2(-24.0, 4.2), Vector2(-29.5, 2.8)], 1.7],
    [[Vector2(-0.5, -17.0), Vector2(-6.0, -18.6), Vector2(-10.0, -18.3), Vector2(-14.5, -17.6), Vector2(-19.0, -15.6)], 1.5],
    [[Vector2(15.0, -11.0), Vector2(14.2, -5.0), Vector2(13.2, 1.0)], 1.3],
]
const MEGA_VILLAGE := "res://assets/quaternius/medieval_village/"
const FANTASY_PROPS := "res://assets/quaternius/fantasy_props/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const CUSTOM_ENV := "res://assets/custom/environment/"
const POLISHED := "res://assets/custom/village_polished/"
const GOLD_ROCKS := "res://assets/custom/environment/river/"
const GOLD_ROCK_TINT := Color("#D3C2A6")
## Vertex color của bản polish trung tính ~0.85 (để cạnh lồi sáng lên được): bù lại độ sáng.
const POLISHED_TINT := Color(1.18, 1.16, 1.12)

var village_map: MapAreaScript
var fade_occluders: Array[Node3D] = []
var npcs: Array[Dictionary] = []
var residents: Array[VillageResident] = []
var _horses: Array[Node3D] = []
var _windmill_fan: Node3D
var _ambient: Array[VillageAmbientAudio] = []
var _scenery_time: float
var _world_data: WorldData
var _ground_material: ShaderMaterial
## Footprint công trình (tâm XZ, nửa kích thước, yaw, có lối mòn từ cửa) cho mask mặt đất.
var _footprints: Array[Dictionary] = []
var _kit_toon_cache: Dictionary = {}

func build(host: Node3D) -> void:
    host.add_child(self)
    village_map = host.village_map
    _world_data = host.world_data
    _add_ground()
    # Viền rừng (cây lớn) quanh bản đồ.
    # Cây viền + cỏ hoa MegaKit: world/regions/r0_village/nature.json (tools/world/scatter_nature.gd).
    # Dựng sau khi có footprint nhà để gộp cỏ hoa chân tường vào cùng batch.
    var nature := NatureVegetation.new()
    _add_village_rocks()
    _build_village()
    _build_graveyard()
    _decorate_village_extras()
    _build_village_extra_landmarks()
    _add_food_decor()
    if not host.has_meta("capture_region"):
        _add_village_ambient_audio()
    _build_north_gate()
    _add_village_custom_props()
    _bake_ground_detail()
    _add_wall_base_details(nature)
    add_child(nature.setup("r0_village"))
    _build_boundary()
    _batch_static_scenery()
    _add_npcs(host)
    _add_shrine_interaction(host)
    _add_lighthouse_lantern(host)
    _add_shared_stash_chest(host)  # Slots B2: Rương Chung tài khoản
    _add_endgame_gates(host)  # Endgame B4/B5: cổng Rạn Nứt Aether + Tháp Aether
    if Release.feature("ghost_arena"):
        _lazy_spot(GhostArenaPostScript.build(self, host), Callable(GhostArenaPostScript, "build_visuals"))  # LiveOps C2: cột Đấu Bóng Ma
    _add_village_meta_spots(host)  # Village meta C1: bảng Nâng Cấp Làng + Bến Thuyền
    _add_story_lyra(host)  # Story B1: Lyra đồng hành
    if not host.has_meta("capture_region"):
        VFX.fireflies(self, Vector3(0.0, 1.8, 0.0), Vector3(26.0, 1.4, 26.0))

func _add_ground() -> void:
    var body := StaticBody3D.new()
    body.name = "Mặt đất"
    body.position = Vector3(0.0, -0.2, 0.0)
    add_child(body)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(70.0, 0.4, 70.0)
    mesh.mesh = box
    var material := ShaderMaterial.new()
    material.shader = preload("res://prototype/shaders/ground.gdshader")
    material.set_shader_parameter("path_half_width", VILLAGE_ROAD_HALF)
    var north := _world_data.poi_position("village_north")
    material.set_shader_parameter("north_gate", Vector2(north.x, north.z))
    # Đường + quảng trường vẽ từ mask (kênh B/A của village_detail), không còn dải thẳng theo uniform.
    material.set_shader_parameter("use_road_mask", true)
    NaturePalette.apply(material)  # chỉ đặt các màu shader làng có (grass/dirt); rock/sand bị bỏ qua
    mesh.material_override = material
    _ground_material = material
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    body.add_child(mesh)
    # Bản đồ nhỏ: quảng trường + các đoạn đường (ô vuông nhỏ dọc theo đường).
    village_map.features.append({"area": Rect2(VILLAGE_PLAZA.position + Vector2(1.5, 1.5),
        VILLAGE_PLAZA.size - Vector2(3.0, 3.0)), "color": Color("#BCAD92")})
    for road: Array in VILLAGE_ROADS:
        var points: Array = road[0]
        var hw: float = road[1]
        for i in points.size() - 1:
            var a: Vector2 = points[i]
            var b: Vector2 = points[i + 1]
            var steps := maxi(1, int(a.distance_to(b) / 1.5))
            for s in steps + 1:
                var c := a.lerp(b, float(s) / steps)
                village_map.features.append({"area": Rect2(c - Vector2(hw, hw), Vector2(hw, hw) * 2.0),
                    "color": Color("#A17654")})
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    collision.shape = shape
    body.add_child(collision)

func _add_pack_showcase() -> void:
    for item: Array in [
        [FANTASY_PROPS + "Anvil.gltf", Vector3(-17.0, 0.35, 5.4), 1.4],
        [FANTASY_PROPS + "Candle_1.gltf", Vector3(11.0, 1.1, 0.8), 0.8],
        [FANTASY_PROPS + "BookGroup_Small_3.gltf", Vector3(10.5, 1.0, 1.2), 0.8],
    ]:
        if ResourceLoader.exists(str(item[0])):
            _add_env(str(item[0]), item[1], 0.0, float(item[2]), false)

func update_occluder_fade(delta: float, camera_rig: Camera3D, player: Node3D) -> void:
    if camera_rig == null:
        return
    var cam := camera_rig.global_position
    var target := player.global_position
    for tree in fade_occluders:
        if not is_instance_valid(tree):
            continue
        var p := tree.global_position
        var between := p.z > target.z - 0.6 and p.z < cam.z + 2.0 and absf(p.x - target.x) < 6.0
        var goal := 0.3 if between else 1.0
        var current: float = tree.get_meta("fade", 1.0)
        var next := move_toward(current, goal, delta * 3.0)
        if not is_equal_approx(next, current):
            tree.set_meta("fade", next)
            KayKitCharacter.set_fade(tree, next)

## Bảng màu nhà (vertex color khi gộp): tường thạch cao, ngói (đổi màu theo độ sáng texture), gỗ, đá.
const PAL_CREAM := {"plaster": Color(1.0, 0.97, 0.9), "roof": Color(0.8, 0.41, 0.27), "wood": Color(1, 1, 1), "stone": Color(1, 1, 1)}
const PAL_OCHRE := {"plaster": Color(1.0, 0.86, 0.64), "roof": Color(0.66, 0.4, 0.24), "wood": Color(0.82, 0.72, 0.64), "stone": Color(1.0, 0.95, 0.86)}
const PAL_ROSE := {"plaster": Color(1.0, 0.85, 0.8), "roof": Color(0.44, 0.5, 0.62), "wood": Color(0.9, 0.84, 0.8), "stone": Color(0.95, 0.93, 0.92)}
const PAL_SAGE := {"plaster": Color(0.88, 0.93, 0.82), "roof": Color(0.72, 0.36, 0.24), "wood": Color(0.78, 0.72, 0.66), "stone": Color(1, 1, 1)}
const PAL_SKY := {"plaster": Color(0.86, 0.9, 0.96), "roof": Color(0.82, 0.58, 0.3), "wood": Color(1, 1, 1), "stone": Color(0.92, 0.94, 0.98)}
const PAL_STONE := {"plaster": Color(0.96, 0.92, 0.84), "roof": Color(0.5, 0.56, 0.44), "wood": Color(0.76, 0.68, 0.62), "stone": Color(1.0, 0.96, 0.88)}
const PAL_CIVIC := {"plaster": Color(1.0, 0.98, 0.94), "roof": Color(0.4, 0.47, 0.6), "wood": Color(0.74, 0.64, 0.58), "stone": Color(1.0, 0.97, 0.9)}

func _build_village() -> void:
    # Cửa nhà hướng ra đường/quảng trường (model: cửa ở +Z; yaw 90 = cửa về +X, -90 = về -X, 180 = về -Z).
    # Nhà phía bắc đường quay mặt về nam để camera (đứng sau-đông nam người chơi) thấy mặt tiền.
    # Tây: tiệm bánh 2 tầng, xưởng mộc dài mái dọc, lò rèn có hiên mở.
    _add_kit_house({"name": "Bakery", "width": 2, "depth": 2, "floors": 2, "materials": ["plaster", "grid"],
        "door_slot": 0, "door": "flat", "window": "flat", "auto_windows": 0.55,
        "windows": [["front", 1, 0], ["front", 0, 1], ["front", 1, 1]], "chimney": Vector2(0.8, -1.0), "chimney2": true,
        "vines": [["front", 1, "Prop_Vine2"]], "border": true, "palette": PAL_OCHRE}, Vector3(-18.0, 0.0, -1.5), 0.0)
    _add_kit_house({"name": "Workshop", "width": 4, "depth": 2, "ridge": "x", "ground": "brick", "door_slot": 1,
        "window": "flat", "shutters": "closed", "windows": [["front", 0, 0], ["front", 3, 0], ["left", 0, 0]],
        "porch": {"side": "front", "from": 2, "to": 3, "height": 1.95},
        "chimney": Vector2(-2.6, -0.4), "chimney2": true, "palette": PAL_STONE},
        _world_data.poi_position("workshop"), 0.0)
    _add_kit_house({"name": "Blacksmith", "width": 3, "depth": 3, "ground": "brick", "door_slot": 0,
        "window": "thin", "windows": [["left", 1, 0], ["right", 1, 0], ["back", 1, 0]],
        "porch": {"side": "front", "from": 1, "to": 2, "height": 2.0},
        "chimney": Vector2(1.6, -1.8), "palette": PAL_STONE}, Vector3(-20.0, 0.0, 12.5), 90.0)
    # Tây nam: nhà chữ L của trại, nhà tranh nhỏ cạnh lối mòn nam.
    _add_kit_house({"name": "Farmhouse", "width": 3, "depth": 2, "ridge": "x", "door_slot": 1, "auto_windows": 0.6,
        "windows": [["front", 0, 0], ["front", 2, 0]], "border": true, "chimney": Vector2(-2.0, 0.0),
        "parts": [{"name": "FarmWing", "width": 2, "depth": 2, "floors": 1, "door_slot": -1, "materials": ["grid"],
            "windows": [["front", 0, 0], ["front", 1, 0]], "offset": Vector3(2.0, 0.0, 4.0)}],
        "palette": PAL_CREAM}, Vector3(-25.5, 0.0, 19.5), 90.0)
    _add_kit_house({"name": "Cottage", "width": 2, "depth": 2, "door_slot": 1, "window": "round",
        "windows": [["front", 0, 0], ["left", 0, 0], ["right", 1, 0], ["back", 0, 0]],
        "vines": [["front", 0, "Prop_Vine5"]], "chimney": Vector2(-0.8, -1.0), "chimney2": true,
        "porch": {"side": "front", "from": 1, "to": 1, "height": 1.95}, "palette": PAL_ROSE},
        Vector3(-14.0, 0.0, 25.5), 90.0)
    # Đông: nhà dọc phố Đông (mặt tiền nhìn về nam), nhà cao 3 tầng, nhà phía sau quán.
    _add_kit_house({"name": "StreetHouse", "width": 2, "depth": 2, "door_slot": 0, "window": "round",
        "windows": [["front", 1, 0]], "auto_windows": 0.5, "chimney": Vector2(0.8, -0.9),
        "vines": [["front", 1, "Prop_Vine1"]], "border": true, "palette": PAL_SAGE}, Vector3(20.0, 0.0, -2.8), 0.0)
    _add_kit_house({"name": "TallHouse", "width": 2, "depth": 2, "floors": 3, "materials": ["brick", "plaster", "grid"],
        "door_slot": 1, "window": "thin", "auto_windows": 0.7,
        "balcony": {"side": "front", "from": 0, "to": 1, "floor": 1},
        "chimney": Vector2(-0.8, -0.8), "palette": PAL_SKY}, Vector3(26.5, 0.0, -3.4), 0.0)
    _add_kit_house({"name": "BackCottage", "width": 2, "depth": 2, "door_slot": 0, "window": "flat",
        "auto_windows": 0.6, "porch": {"side": "front", "from": 0, "to": 1, "height": 1.95},
        "chimney": Vector2(0.8, 0.9), "chimney2": true, "palette": PAL_OCHRE}, Vector3(21.5, 0.0, 9.8), 180.0)
    # Nam: nhà dài 2 tầng mái dọc bên lối ra chuồng ngựa.
    _add_kit_house({"name": "LongHouse", "width": 3, "depth": 2, "floors": 2, "ridge": "x",
        "materials": ["plaster", "grid"], "door_slot": 1, "auto_windows": 0.65, "window": "round",
        "chimney": Vector2(2.0, 0.0), "vines": [["front", 0, "Prop_Vine6"]], "palette": PAL_CREAM},
        Vector3(10.5, 0.0, 26.0), 180.0)
    # Đạo cụ quanh nhà (Quaternius Fantasy Props: cùng phong cách vẽ tay với MegaKit).
    _add_village_props()
    # Đồi núi làm nền phía xa (ngoài vùng chơi).
    var N := HEX + "decoration/nature/"
    for item in [["hills_A_trees.gltf", Vector3(-44.0, 0.0, 13.0), 10.0], ["hills_B_trees.gltf", Vector3(47.0, 0.0, 23.0), 10.0]]:
        _add_env(N + item[0], item[1], randf() * 360.0, item[2], false)

func _build_graveyard() -> void:
    var H := K + "halloween/models/"
    var x0 := 9.0
    var x1 := 21.0
    var z0 := -23.0
    var z1 := -12.0
    # Rào 4 phía; phía nam (hướng làng) có cổng ở giữa.
    _add_piece_line(H + "fence.gltf", Vector3(x0, 0, z0), Vector3(x1, 0, z0), 4.0, 0.8)
    _add_piece_line(H + "fence.gltf", Vector3(x0, 0, z0), Vector3(x0, 0, z1), 4.0, 0.8)
    _add_piece_line(H + "fence.gltf", Vector3(x1, 0, z0), Vector3(x1, 0, z1), 4.0, 0.8)
    # Rào + cổng phía nam nằm giữa camera và trận đánh -> cho mờ đi như cây.
    var south_start := get_child_count()
    _add_piece_line(H + "fence.gltf", Vector3(x0, 0, z1), Vector3(13.4, 0, z1), 4.0, 0.8)
    _add_piece_line(H + "fence.gltf", Vector3(16.6, 0, z1), Vector3(x1, 0, z1), 4.0, 0.8)
    _add_env(H + "arch_gate.gltf", Vector3(15.0, 0.0, z1), 0.0, 0.8, false)
    for i in range(south_start, get_child_count()):
        var n := get_child(i)
        if n is Node3D:
            fade_occluders.append(n)
    for corner in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1)]:
        _add_env(H + "fence_pillar.gltf", corner, 0.0, 0.8, false)
    # Mộ: hàng trước là chỗ bộ xương nằm.
    for item in [
        ["grave_A.gltf", Vector3(11.5, 0, -17.2)], ["grave_B.gltf", Vector3(18.5, 0, -17.2)], ["grave_A_destroyed.gltf", Vector3(15.0, 0, -20.7)],
        ["gravestone.gltf", Vector3(13.2, 0, -14.0)], ["gravemarker_A.gltf", Vector3(17.0, 0, -14.2)], ["gravemarker_B.gltf", Vector3(11.0, 0, -20.8)],
        ["gravestone.gltf", Vector3(19.2, 0, -21.0)],
    ]:
        _add_env(H + item[0], item[1], 0.0, 1.0, true)
    _add_env(H + "crypt.gltf", Vector3(15.0, 0.0, -27.5), 0.0, 0.8, true, true)
    _add_env(H + "tree_dead_large.gltf", Vector3(10.5, 0.0, -13.5), 40.0, 1.2, false)
    _add_env(H + "tree_dead_medium.gltf", Vector3(20.0, 0.0, -22.0), -20.0, 1.2, false)
    for item in [["lantern_standing.gltf", Vector3(13.0, 0, -11.2)], ["lantern_standing.gltf", Vector3(17.0, 0, -11.2)], ["skull_candle.gltf", Vector3(12.6, 0, -18.4)], ["candle_triple.gltf", Vector3(17.4, 0, -18.4)], ["bone_A.gltf", Vector3(14.2, 0, -16.5)], ["bone_B.gltf", Vector3(16.3, 0, -15.6)], ["ribcage.gltf", Vector3(19.8, 0, -14.0)], ["skull.gltf", Vector3(10.2, 0, -18.8)], ["shrine_candles.gltf", Vector3(15.0, 0, -22.3)]]:
        _add_env(H + item[0], item[1], fmod(item[1].x * 41.0, 360.0), 1.0, false)

func _decorate_village_extras() -> void:
    var T := K + "tools/models/"
    var W := K + "weapons/models/"
    var F := K + "furniture/models/"
    var RS := K + "resources/models/"
    # Lò rèn: đe dưới hiên, đá mài, bàn bày vũ khí, đống thỏi sắt.
    _add_env(FANTASY_PROPS + "Anvil_Log.gltf", Vector3(-15.9, 0.0, 11.6), 90.0, 1.0, true)
    _add_env(T + "grindstone.gltf", Vector3(-17.6, 0.0, 17.0), 0.0, 0.8, true)
    _add_env(RS + "Iron_Bars_Stack_Medium.gltf", Vector3(-18.6, 0.0, 17.6), 15.0, 1.0, false)
    _add_env(FANTASY_PROPS + "Table_Large.gltf", Vector3(-16.0, 0.0, 19.6), 90.0, 0.9, true)
    var sword := _add_env(W + "sword_B.gltf", Vector3(-16.2, 0.95, 19.6), 0.0, 0.7, false)
    if sword != null:
        sword.rotation_degrees = Vector3(90.0, 30.0, 0.0)
    var shield := _add_env(W + "shield_A.gltf", Vector3(-15.6, 1.05, 19.2), 0.0, 0.7, false)
    if shield != null:
        shield.rotation_degrees = Vector3(80.0, -20.0, 0.0)
    # Quán trọ: bàn ghế ngoài trời trước hiên.
    _add_env(F + "table_medium.gltf", Vector3(8.9, 0.0, 11.2), 0.0, 0.8, true)
    for c in [[Vector3(8.9, 0.0, 9.9), 0.0], [Vector3(8.9, 0.0, 12.5), 180.0], [Vector3(7.6, 0.0, 11.2), 90.0]]:
        _add_env(F + "chair_A_wood.gltf", c[0], c[1], 0.9, true)
    _add_env(FANTASY_PROPS + "Bench.gltf", Vector3(-7.5, 0.0, -2.2), 0.0, 1.0, true)
    _add_env(FANTASY_PROPS + "Bench.gltf", Vector3(3.2, 0.0, 9.6), -90.0, 1.0, true)
    # Nguyên liệu.
    _add_env(RS + "Wood_Log_Stack.gltf", Vector3(-22.0, 0.0, -6.6), 0.0, 1.1, false)
    _add_env(RS + "Stone_Bricks_Stack_Large.gltf", Vector3(29.5, 0.0, -8.5), 0.0, 1.0, false)
    _add_env(RS + "Textiles_Stack_Large_Colored.gltf", Vector3(5.4, 0.0, -11.4), 30.0, 1.0, false)
    # Đèn lồng treo cột quanh quảng trường và đầu các phố.
    for pos in [Vector3(-11.6, 0.0, -1.8), Vector3(5.6, 0.0, -1.8), Vector3(-11.8, 0.0, 10.6),
            Vector3(5.2, 0.0, 10.8), Vector3(2.6, 0.0, -14.0), Vector3(18.2, 0.0, 6.2)]:
        _add_env(K + "halloween/models/post_lantern.gltf", pos, 0.0, 1.0, false)

func _build_village_extra_landmarks() -> void:
    # Imported heights at 4.5×: town hall 8.5 m, tavern 6.3 m, shrine 3.8 m.
    _add_kit_house({"name": "Townhall", "width": 3, "depth": 3, "floors": 2, "ground": "brick", "upper": "grid",
        "door_slot": 1, "door_model": "Door_8", "window": "round",
        "windows": [["front", 0, 0], ["front", 2, 0], ["front", 0, 1], ["front", 1, 1],
        ["front", 2, 1], ["left", 1, 0], ["left", 2, 1], ["right", 1, 0], ["right", 2, 1], ["back", 1, 1]],
        "balcony": {"side": "front", "from": 0, "to": 2, "floor": 1}, "border": true,
        "chimney": Vector2(-1.6, -1.8), "palette": PAL_CIVIC,
        "tower": {"z": 0.6, "lift": 1.56, "storeys": 2, "clocks": ["front", "left", "right"]}},
        _world_data.poi_position("townhall"), 0.0)
    # Miếu: đình vòm đá mái chóp, mở 3 mặt (điểm hồi sinh nằm ngay trong vòm trước).
    _add_kit_house({"name": "Shrine", "width": 2, "depth": 2, "open": true, "closed": ["back"],
        "ground": "brick", "door_slot": -1, "roof": "tower", "border": true, "palette": PAL_STONE},
        _world_data.poi_position("shrine"), 0.0)
    # Chuồng ngựa: nhà dài mái dọc, mặt tây mở vòm nhìn ra bãi quây.
    _add_kit_house({"name": "Stables", "width": 4, "depth": 2, "ridge": "x", "ground": "brick",
        "open": true, "closed": ["back", "left", "right"], "door_slot": -1,
        "chimney": null, "palette": PAL_OCHRE}, _world_data.poi_position("stables"), -90.0)
    # Chợ có mái: 3 gian vòm mở, mái dọc; quầy hàng của Bram ngay trước hiên.
    _add_kit_house({"name": "MarketHall", "width": 3, "depth": 2, "ridge": "x", "open": true, "closed": [],
        "door_slot": -1, "border": true, "palette": PAL_SAGE}, Vector3(9.5, 0.0, -8.2), 0.0)
    _add_kit_house({"name": "Tavern", "width": 3, "depth": 3, "floors": 2, "ground": "plaster", "upper": "grid",
        "door_slot": 1, "door_model": "Door_4", "windows": [["front", 0, 0], ["front", 2, 0], ["left", 1, 0],
        ["left", 1, 1], ["right", 1, 1], ["back", 1, 0]],
        "balcony": {"side": "front", "from": 0, "to": 2, "floor": 1},
        "porch": {"side": "left", "from": 0, "to": 2, "height": 2.0},
        "chimney": Vector2(1.6, -1.6), "vines": [["front", 2, "Prop_Vine4"]], "palette": PAL_CREAM},
        _world_data.poi_position("tavern"), -90.0)
    # Giếng đá dựng trong Blender (tools/blender/make_village_assets.py).
    _add_prop_multimesh(CUSTOM_ENV + "village/stone_well.glb", [_world_data.poi_position("well")], 1.0,
        "VillageWell", true, true, 0.0)
    # Cối xay gió: tháp 3 tầng đá-vữa mái chóp, cánh quạt gỗ căng vải quay về phía nam.
    var windmill := _add_kit_house({"name": "Windmill", "width": 2, "depth": 2, "floors": 3,
        "materials": ["brick", "plaster", "plaster"], "door_slot": 0, "door": "flat", "window": "thin",
        "windows": [["front", 1, 1], ["left", 0, 2], ["right", 1, 1]], "roof": "tower", "palette": PAL_CREAM},
        _world_data.poi_position("windmill"), 0.0)
    _windmill_fan = _windmill_sails()
    _windmill_fan.position = windmill.position + Vector3(0.0, 8.6, 3.05)
    add_child(_windmill_fan)
    # Tháp canh cổng Bắc: tháp đá 2 tầng mái chóp, cửa quay vào đường.
    var north := _world_data.poi_position("village_north")
    for side: float in [-1.0, 1.0]:
        _add_kit_house({"name": "Watchtower%d" % int(side), "width": 2, "depth": 2, "floors": 2,
            "materials": ["brick", "brick"], "door_slot": 0, "door": "flat", "window": "thin",
            "windows": [["front", 1, 1], ["left", 0, 1], ["right", 1, 1], ["back", 0, 1]],
            "roof": "tower", "palette": PAL_STONE}, north + Vector3(side * 9.5, 0.0, 3.2), -90.0 * side)
    # The static horse models get a small idle sway in the paddock.
    for item: Array in [
        ["horse_A.gltf", Vector3(21.7, 0.0, 16.8), 85.0],
        ["horse_C.gltf", Vector3(24.0, 0.0, 15.2), 220.0],
        ["horse_E.gltf", Vector3(22.6, 0.0, 19.3), 320.0],
    ]:
        var horse := _add_env(HEX_EXTRA + str(item[0]), item[1], float(item[2]), 3.5, false)
        if horse != null:
            _horses.append(horse)
    # Bãi quây ngựa: rào gỗ MegaKit, chừa cổng ở phía bắc.
    _add_fence_line(Vector3(19.5, 0.0, 13.5), Vector3(19.5, 0.0, 21.0))
    _add_fence_line(Vector3(19.5, 0.0, 13.5), Vector3(23.0, 0.0, 13.5))
    _add_fence_line(Vector3(25.5, 0.0, 13.5), Vector3(26.5, 0.0, 13.5))
    var soil_box := BoxMesh.new()
    soil_box.size = Vector3(1.1, 0.06, 6.0)
    var soil_mm := MultiMesh.new()
    soil_mm.transform_format = MultiMesh.TRANSFORM_3D
    soil_mm.mesh = soil_box
    soil_mm.instance_count = 3
    var soil_xs: Array[float] = [-29.0, -27.5, -26.0]
    for si in soil_xs.size():
        soil_mm.set_instance_transform(si, Transform3D(Basis.IDENTITY, Vector3(soil_xs[si], 0.025, -11.7)))
    var soil_node := MultiMeshInstance3D.new()
    soil_node.name = "FarmSoilRows"
    soil_node.multimesh = soil_mm
    soil_node.material_override = _material(Color("#856444"))
    soil_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    soil_node.visibility_range_end = 44.0
    add_child(soil_node)
    _add_prop_multimesh(HEX_EXTRA + "haybale.gltf",
        [Vector3(-25, 0, -8.2), Vector3(-26.6, 0, -7.6), Vector3(28.6, 0, 16.0)], 4.1, "VillageHay", true)

## Đạo cụ quanh nhà theo cụm có lý do (chợ, quán, tiệm bánh, xưởng, trại, chuồng ngựa).
func _add_village_props() -> void:
    for item: Array in [
        # Chợ: 2 quầy hai bên Bram, sọt rau quả, thùng táo trong gian chợ.
        ["Stall_Empty.gltf", Vector3(7.0, 0.0, -4.4), 0.0, true],
        ["Stall_Empty.gltf", Vector3(12.8, 0.0, -4.4), 0.0, true],
        ["FarmCrate_Apple.gltf", Vector3(5.6, 0.0, -6.4), 20.0, false],
        ["FarmCrate_Carrot.gltf", Vector3(14.2, 0.0, -5.6), -15.0, false],
        ["Barrel_Apples.gltf", Vector3(8.0, 0.0, -9.3), 0.0, true],
        ["Stall_Cart_Empty.gltf", Vector3(15.4, 0.0, -1.2), -10.0, true],
        # Quán trọ: thùng rượu cạnh hiên.
        ["Barrel.gltf", Vector3(17.9, 0.0, 7.9), 0.0, true],
        ["Barrel.gltf", Vector3(18.5, 0.0, 8.8), 40.0, true],
        ["Barrel_Holder.gltf", Vector3(17.7, 0.0, 12.4), 90.0, true],
        # Tiệm bánh: bao bột, thùng gỗ.
        ["Crate_Wooden.gltf", Vector3(-15.3, 0.0, -0.8), 10.0, true],
        ["Bag.gltf", Vector3(-15.0, 0.0, 0.3), 0.0, false],
        # Xưởng: bàn thợ dưới hiên.
        ["Workbench.gltf", Vector3(-24.4, 0.0, 0.3), 0.0, true],
        ["Crate_Wooden.gltf", Vector3(-22.0, 0.0, 0.0), 30.0, true],
        # Lò rèn: giá vũ khí; bãi tập bắn: hình nộm.
        ["WeaponStand.gltf", Vector3(-15.9, 0.0, 16.2), 90.0, false],
        ["Dummy.gltf", Vector3(-17.5, 0.0, -12.5), 20.0, true],
        # Trại: sọt cà rốt, xô gỗ cạnh luống đất.
        ["FarmCrate_Carrot.gltf", Vector3(-24.6, 0.0, -10.4), 0.0, false],
        ["Bucket_Wooden_1.gltf", Vector3(-25.8, 0.0, -10.8), 0.0, false],
        # Chuồng ngựa: xô, thùng, xe gỗ cuối lối.
        ["Bucket_Wooden_1.gltf", Vector3(24.0, 0.0, 17.6), 0.0, false],
        ["Barrel.gltf", Vector3(22.2, 0.0, 25.6), 0.0, true],
        # Giếng: xô nước; nhà tranh: sọt trống.
        ["Bucket_Wooden_1.gltf", Vector3(-9.0, 0.0, 10.2), 0.0, false],
        ["FarmCrate_Empty.gltf", Vector3(-11.2, 0.0, 28.0), 15.0, false],
    ]:
        _add_env(FANTASY_PROPS + str(item[0]), item[1], float(item[2]), 1.0, bool(item[3]))
    var wagon := _add_env(MEGA_VILLAGE + "Prop_Wagon.gltf", Vector3(17.6, 0.0, 24.9), 90.0, 1.0, true)
    if wagon != null:
        wagon.set_meta("kit_prop", true)

## Cánh quạt cối xay: 4 cánh gỗ khung mắt cáo căng vải, trục quay theo local Z (update_life xoay).
func _windmill_sails() -> Node3D:
    var fan := Node3D.new()
    fan.name = "WindmillFan"
    var wood := _material(Color("#7A5534"))
    var cloth := _material(Color("#EDE2C8"))
    var hub := MeshInstance3D.new()
    var hub_mesh := CylinderMesh.new()
    hub_mesh.top_radius = 0.42
    hub_mesh.bottom_radius = 0.5
    hub_mesh.height = 0.7
    hub.mesh = hub_mesh
    hub.rotation.x = PI * 0.5
    hub.material_override = wood
    fan.add_child(hub)
    for arm in 4:
        var blade := Node3D.new()
        blade.rotation.z = arm * PI * 0.5 + 0.3
        fan.add_child(blade)
        var parts: Array = [[Vector3(0.2, 5.4, 0.16), Vector3(0.0, 2.9, 0.0), wood]]
        for k in 6:
            parts.append([Vector3(1.5, 0.08, 0.08), Vector3(0.75, 1.4 + k * 0.78, 0.06), wood])
        parts.append([Vector3(0.08, 4.0, 0.08), Vector3(1.45, 3.35, 0.06), wood])
        parts.append([Vector3(1.32, 3.85, 0.03), Vector3(0.78, 3.35, -0.04), cloth])
        for part: Array in parts:
            var box := BoxMesh.new()
            box.size = part[0]
            var node := MeshInstance3D.new()
            node.mesh = box
            node.position = part[1]
            node.material_override = part[2]
            blade.add_child(node)
    return fan

func _add_village_ambient_audio() -> void:
    for spec: Array in [
        [&"forge_hammer", Vector3(-17.2, 1.0, 12.2), 2.0, 5.0],
        [&"well_water", _world_data.poi_position("well") + Vector3.UP, 7.0, 13.0],
        [&"well_water", Vector3(25.1, 0.5, 18.0), 9.0, 15.0],
    ]:
        var emitter := VillageAmbientAudio.new()
        emitter.event = spec[0]
        emitter.position = spec[1]
        emitter.min_interval = spec[2]
        emitter.max_interval = spec[3]
        add_child(emitter)
        _ambient.append(emitter)

func _add_food_decor() -> void:
    var counter: Vector3 = Vector3(11.7, 0, -7.3)
    _add_env(K + "furniture/models/table_medium.gltf", counter, 0.0, 0.8, true)
    ItemModels.food_display_batch(self, [[counter + Vector3.UP * 0.91, [
        ["Bread/Loaf/Loaf_01", Vector3(-0.50, 0, 0), 0.48],
        ["Cheese/Hole_Cheese/Hole_Cheese_01", Vector3(-0.02, 0, 0.12), 0.31],
        ["Fruits/Apple/Apple_01", Vector3(0.35, 0, -0.19), 0.24],
        ["Vegetables/Carrot/Carrot_01", Vector3(0.30, 0, 0.17), 0.32],
        ["Fish/Salmon/Salmon_01", Vector3(0.78, 0, -0.12), 0.45],
    ]], [Vector3(8.9, 0.91, 11.2), [
        ["Dessert/Cake/Cake_01", Vector3(-0.30, 0, 0), 0.61],
        ["Cutlery/Knife_01", Vector3(0.30, 0, -0.22), 0.32],
        ["Cutlery/Fork_01", Vector3(0.30, 0, 0.05), 0.32],
        ["Utensils/Ladle", Vector3(0.65, 0, -0.18), 0.38],
        ["Utensils/Kitchen_Knife_01", Vector3(0.61, 0, 0.23), 0.32],
    ]]])


func update_life(delta: float, viewer: Vector3, boss_defeated: bool, show_speech: bool) -> void:
    _update_lazy_spots(viewer)  # Đợt D (ram): dựng lười cổng/cột/bảng/bến/rương khi tới gần
    var speaker: VillageResident
    var nearest: float = VillageResident.SPEECH_RADIUS * VillageResident.SPEECH_RADIUS
    for resident: VillageResident in residents:
        resident.update_activity(delta, viewer)
        var distance := resident.global_position.distance_squared_to(viewer)
        if show_speech and distance <= nearest:
            speaker = resident
            nearest = distance
    for resident: VillageResident in residents:
        resident.update_speech(delta, resident == speaker, boss_defeated)
    for emitter: VillageAmbientAudio in _ambient:
        emitter.update_sound(delta, viewer)
    _scenery_time += delta
    if is_instance_valid(_windmill_fan):
        _windmill_fan.rotate_object_local(Vector3.BACK, 0.48 * delta)
    for i in _horses.size():
        _horses[i].rotation.x = sin(_scenery_time * 1.3 + i * 2.1) * 0.018

func _add_prop_multimesh(path: String, positions: Array[Vector3], scale_value: float, label: String,
        collide: bool = false, keep_materials: bool = false, yaw_step: float = 0.83, jitter: float = 0.0,
        yaws: Array[float] = []) -> void:
    var packed := load(path) as PackedScene
    if packed == null:
        return
    var source := packed.instantiate() as Node3D
    var mesh_node := _first_of(source, "*", "MeshInstance3D") as MeshInstance3D
    if mesh_node == null or mesh_node.mesh == null:
        source.free()
        return
    var mesh := mesh_node.mesh.duplicate() as Mesh
    if keep_materials and path.begins_with(CUSTOM_ENV):
        var is_moss_rock := path.contains("ENV_Rock_Moss")
        # Đá sa thạch vàng mặt cỏ của rừng R1 (buttress/terrace): cùng shader + tint như r1_cascade.
        var is_gold_rock := path.contains("/environment/river/")
        # Vách/tảng đá rêu Blender của làng: màu + AO nằm trong vertex color, đục lỗ khi che nhân vật.
        var is_village_rock := path.contains("/village/cliff_") or path.contains("/village/boulder_")
        var rock_shader := preload("res://world/shared/vegetation.gdshader") \
            if is_moss_rock or is_gold_rock or is_village_rock else null
        for s in mesh.get_surface_count():
            var sm := mesh.surface_get_material(s)
            if sm is StandardMaterial3D:
                if is_village_rock:
                    var vmat := ShaderMaterial.new()
                    vmat.shader = rock_shader
                    vmat.set_shader_parameter("wind", 0.0)
                    vmat.set_shader_parameter("use_vertex_color", true)
                    vmat.set_shader_parameter("sun_wrap", 0.35)
                    vmat.set_shader_parameter("color", sm.albedo_color * Color(0.9, 0.9, 0.9))
                    mesh.surface_set_material(s, vmat)
                elif is_gold_rock:
                    var gmat := ShaderMaterial.new()
                    gmat.shader = rock_shader
                    gmat.set_shader_parameter("wind", 0.0)
                    gmat.set_shader_parameter("occlude", false)
                    gmat.set_shader_parameter("use_vertex_color", true)
                    gmat.set_shader_parameter("sun_wrap", 0.35)
                    gmat.set_shader_parameter("color", sm.albedo_color * GOLD_ROCK_TINT)
                    gmat.set_shader_parameter("textured", sm.albedo_texture != null)
                    if sm.albedo_texture != null:
                        gmat.set_shader_parameter("albedo", sm.albedo_texture)
                    mesh.surface_set_material(s, gmat)
                elif is_moss_rock:
                    var rmat := ShaderMaterial.new()
                    rmat.shader = rock_shader
                    rmat.set_shader_parameter("wind", 0.0)
                    rmat.set_shader_parameter("occlude", false)
                    rmat.set_shader_parameter("use_vertex_color", true)
                    rmat.set_shader_parameter("sun_wrap", 0.35)
                    rmat.set_shader_parameter("stone_lift", 0.5)
                    rmat.set_shader_parameter("stone_lift_color", Color(0.74, 0.68, 0.58))
                    rmat.set_shader_parameter("color", sm.albedo_color)
                    rmat.set_shader_parameter("textured", sm.albedo_texture != null)
                    if sm.albedo_texture != null:
                        rmat.set_shader_parameter("albedo", sm.albedo_texture)
                    mesh.surface_set_material(s, rmat)
                else:
                    var dup := sm.duplicate() as StandardMaterial3D
                    dup.vertex_color_use_as_albedo = true
                    mesh.surface_set_material(s, dup)
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = positions.size()
    for index in positions.size():
        var yaw := index * yaw_step
        var size := scale_value
        if jitter > 0.0:
            # Ngẫu nhiên ổn định theo vị trí: góc xoay tự do, cỡ ±jitter, để không lặp mẫu.
            var h := absi(hash(Vector2i(roundi(positions[index].x * 10.0), roundi(positions[index].z * 10.0))))
            yaw = float(h % 6283) * 0.001
            size *= 1.0 + jitter * (float((h / 6283) % 1000) * 0.002 - 1.0)
        if index < yaws.size():
            yaw = yaws[index]
        var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
        var placement := Transform3D(basis, positions[index])
        multi.set_instance_transform(index, placement * mesh_node.transform)
        if collide:
            var box := mesh_node.transform * mesh_node.get_aabb()
            _box_collision(placement * box.get_center(), box.size * size, yaw)
    var batch := MultiMeshInstance3D.new()
    batch.name = label
    batch.multimesh = multi
    if not keep_materials:
        KayKitCharacter.apply_toon(source)
        batch.material_override = mesh_node.material_override
    batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    batch.visibility_range_end = 78.0 if (label.begins_with("Boundary") or label == "NorthWaylights") else 46.0
    batch.visibility_range_end_margin = 5.0
    add_child(batch)
    source.free()

func _batch_static_scenery() -> void:
    # Gộp mọi cảnh tĩnh theo chữ ký vật liệu (toàn bộ tham số shader) + lượt bóng đổ.
    # Cả làng chỉ ~66 m nên không tách ô: quảng trường nhìn gần hết làng, tách ô chỉ nhân draw call.
    var groups: Dictionary = {}
    var materials: Dictionary = {}
    var signatures: Dictionary = {}  # material instance id -> chữ ký (nhiều mảnh dùng chung một vật liệu)
    var merged: Array[MeshInstance3D] = []
    var local_from_world := global_transform.affine_inverse()
    for node: Node in get_children():
        var scenery := node as Node3D
        if scenery == null or (scenery.scene_file_path.is_empty() and not scenery.has_meta("kit_house")) \
                or scenery in fade_occluders \
                or scenery in _horses or (is_instance_valid(_windmill_fan) and scenery.is_ancestor_of(_windmill_fan)):
            continue
        var shadows: bool = scenery.has_meta("kit_house") or (scenery.scene_file_path.get_file().begins_with("building_") \
            and _local_aabb(scenery).size.y * scenery.scale.y > 4.0)
        for mesh_node: MeshInstance3D in scenery.find_children("*", "MeshInstance3D", true, false):
            if mesh_node.mesh == null or not mesh_node.is_visible_in_tree() or mesh_node.skin != null:
                continue
            var surfaces: Array = []
            for i in mesh_node.mesh.get_surface_count():
                var material := mesh_node.get_active_material(i)
                if material == null:
                    surfaces.clear()
                    break
                surfaces.append([i, material])
            if surfaces.is_empty():
                continue
            var xf := local_from_world * mesh_node.global_transform
            var cast := shadows
            if scenery.has_meta("kit_house"):
                # Nhà MegaKit: chỉ tường, mái, ống khói đổ bóng; cửa sổ/cửa chớp/góc/dây leo thì không
                # (bóng của chúng nằm gọn trong bóng tường mà vẫn tốn nguyên lượt vẽ shadow).
                var piece: Node = mesh_node
                while piece.get_parent() != scenery:
                    piece = piece.get_parent()
                var piece_name := String(piece.name)
                cast = (piece_name.begins_with("Wall_") and piece_name != "Wall_BottomCover") \
                    or piece_name.begins_with("Roof_") or piece_name.begins_with("Prop_Chimney")
            for entry: Array in surfaces:
                var material: Material = entry[1]
                var material_id: int = material.get_instance_id()
                if not signatures.has(material_id):
                    signatures[material_id] = _material_signature(material)
                var key: String = str(signatures[material_id]) + ("|shadow" if cast else "")
                if not groups.has(key):
                    var tool := SurfaceTool.new()
                    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
                    tool.set_material(material)
                    groups[key] = tool
                    materials[key] = cast
                if scenery.has_meta("kit_house"):
                    var tinted := _kit_tinted_mesh(mesh_node.mesh, int(entry[0]), xf, scenery)
                    (groups[key] as SurfaceTool).append_from(tinted, 0, xf)
                else:
                    (groups[key] as SurfaceTool).append_from(mesh_node.mesh, int(entry[0]), xf)
            merged.append(mesh_node)
    for key: String in groups:
        var batch := MeshInstance3D.new()
        batch.name = "VillageScenery"
        # LOD cho mesh gộp (SurfaceTool không tự sinh): nhà ở xa quảng trường vẽ bản ít tam giác hơn.
        batch.mesh = with_lods((groups[key] as SurfaceTool).commit())
        if not materials[key]:
            batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(batch)
    for mesh_node: MeshInstance3D in merged:
        mesh_node.mesh = null

## Mảnh nhà MegaKit kèm vertex color: màu bảng màu của nhà theo loại vật liệu (thạch cao / ngói / gỗ / đá)
## × vệt ẩm tối dần xuống chân tường. Một lần vẽ cho mọi nhà cùng vật liệu, mỗi nhà vẫn một màu.
const KIT_CATEGORY := {"MI_Plaster": "plaster", "MI_RoundTiles": "roof", "MI_WoodTrim": "wood",
    "MI_WoodTrim_Wear": "wood", "MI_Brick": "stone", "MI_UnevenBrick": "stone", "MI_RockTrim": "stone",
    "MI_RedBrick": "stone"}

func _kit_tinted_mesh(mesh: Mesh, surface: int, xf: Transform3D, house: Node3D) -> ArrayMesh:
    var arrays := mesh.surface_get_arrays(surface)
    var source := mesh.surface_get_material(surface)
    var category: String = KIT_CATEGORY.get(source.resource_name if source != null else "", "")
    var palette: Dictionary = house.get_meta("palette", {})
    var tint: Color = palette.get(category, Color.WHITE)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var colors := PackedColorArray()
    colors.resize(vertices.size())
    var base_y := house.position.y
    var grime := category != "roof"
    for i in vertices.size():
        var c := tint
        if grime:
            var height := (xf * vertices[i]).y - base_y
            c = tint * lerpf(0.72, 1.0, clampf(height / 1.3, 0.0, 1.0))
        c.a = 1.0
        colors[i] = c
    arrays[Mesh.ARRAY_COLOR] = colors
    # Giữ đúng định dạng mảng (bỏ LOD/blend shape của mảnh gốc).
    var out := ArrayMesh.new()
    out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    out.surface_set_material(0, source)
    return out

## Hai vật liệu cùng chữ ký thì gộp chung một lần vẽ được.
func _material_signature(material: Material) -> String:
    var base := material as BaseMaterial3D
    if base != null and not base.resource_name.is_empty():
        # Mảnh MegaKit: mỗi file .gltf mang bản vật liệu riêng nhưng cùng tên + cùng texture -> gộp chung.
        return "std:%s|%d" % [base.resource_name,
            base.albedo_texture.get_instance_id() if base.albedo_texture != null else 0]
    var shader_material := material as ShaderMaterial
    if shader_material == null or shader_material.shader == null:
        return "res:%d" % material.get_instance_id()
    var parts := PackedStringArray([str(shader_material.shader.get_instance_id())])
    for uniform: Dictionary in shader_material.shader.get_shader_uniform_list():
        var value: Variant = shader_material.get_shader_parameter(str(uniform.name))
        parts.append(str(value.get_instance_id()) if value is Object else str(value))
    return "|".join(parts)

func _add_piece_line(path: String, from: Vector3, to: Vector3, piece_len: float, scale_value: float) -> void:
    var dir := to - from
    var count := maxi(1, int(round(dir.length() / (piece_len * scale_value))))
    var yaw := rad_to_deg(atan2(-dir.z, dir.x))
    for i in count:
        _add_env(path, from + dir * ((float(i) + 0.5) / float(count)), yaw, scale_value, false)
    _add_fence_collision(from, to)

func _add_env(path: String, position: Vector3, rotation_deg: float, scale_value: float,
        collide: bool, cast_shadow: bool = false) -> Node3D:
    var packed := load(path) as PackedScene
    if packed == null:
        push_warning("Thiếu model: %s" % path)
        return null
    var instance := packed.instantiate() as Node3D
    instance.position = position
    instance.rotation_degrees.y = rotation_deg
    instance.scale = Vector3.ONE * scale_value
    add_child(instance)
    KayKitCharacter.apply_toon(instance)
    if not cast_shadow:
        for mesh_node: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
            mesh_node.visibility_range_end = 42.0
            mesh_node.visibility_range_end_margin = 5.0
            mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var filename := path.get_file().to_lower()
    if filename.begins_with("building_") or filename.begins_with("crypt"):
        _add_map_footprint(village_map, instance,
            Color("#618080") if filename.contains("well") else Color("#9E6449"), filename.contains("well"))
        if filename.begins_with("building_"):
            var box := _local_aabb(instance)
            var centre := instance.transform * box.get_center()
            _footprints.append({
                "centre": Vector2(centre.x, centre.z),
                "half": Vector2(box.size.x, box.size.z) * scale_value * 0.5 * 0.86,
                "yaw": instance.rotation.y,
                "door": not (filename.contains("well") or filename.contains("watchtower")),
                "decor": not filename.contains("well"),
            })
    elif filename.begins_with("tree"):
        _add_map_footprint(village_map, instance, Color("#425942"), true)
    elif filename.begins_with("rock"):
        _add_map_footprint(village_map, instance, Color("#817464"), true)
    elif filename.begins_with("fence") or filename == "arch_gate.gltf":
        _add_map_footprint(village_map, instance, Color("#725740"))
    elif filename.begins_with("grave"):
        _add_map_footprint(village_map, instance, Color("#817464"))
    if collide:
        _add_env_collision(instance)
    return instance

func _add_env_collision(instance: Node3D, moving: bool = false) -> void:
    var box := _local_aabb(instance)
    var body: StaticBody3D
    if moving:
        var animated := AnimatableBody3D.new()
        animated.sync_to_physics = false
        body = animated
    else:
        body = StaticBody3D.new()
    body.name = "Collision"
    instance.add_child(body)
    var shape := BoxShape3D.new()
    shape.size = box.size * Vector3(0.9, 1.0, 0.9)
    var cs := CollisionShape3D.new()
    cs.shape = shape
    cs.position = box.get_center()
    body.add_child(cs)

func _add_building(path: String, position: Vector3, rotation_deg: float) -> Node3D:
    # Bản đã polish trong Blender (tools/blender/polish_kaykit_building.py) nếu có; giữ nguyên tên file
    # nên mọi kiểm tra theo tên (building_*, well, watchtower, *fan*) vẫn đúng.
    var polished := POLISHED + path.get_file()
    var use_polished := ResourceLoader.exists(polished)
    var building := _add_env(polished if use_polished else path, position, rotation_deg, HEX_SCALE, true, true)
    if use_polished and building != null:
        for mesh_node: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
            var material := mesh_node.material_override as ShaderMaterial
            if material != null:
                material.set_shader_parameter("character_vertex_color", true)
                material.set_shader_parameter("character_tint", POLISHED_TINT)
                material.set_shader_parameter("surface_detail", 1.0)
    return building

## Vật liệu PBR của MegaKit (albedo+normal+roughness+metallic, hai mặt) đắt trên iGPU và lệch ánh sáng
## toon của làng: đổi sang toon shader chỉ dùng albedo (texture vẽ tay đã có sẵn chi tiết), cull mặt sau.
## Kính/dây leo (trong suốt) giữ nguyên. Dùng chung một ShaderMaterial cho mỗi vật liệu để gộp draw call.
func _toon_kit_materials(house: Node3D) -> void:
    for mesh_node: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
        if mesh_node.mesh == null:
            continue
        for surface in mesh_node.mesh.get_surface_count():
            var source := mesh_node.get_active_material(surface) as StandardMaterial3D
            if source == null or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
                    or source.albedo_texture == null:
                continue
            var toon: ShaderMaterial = _kit_toon_cache.get(source.resource_name)
            if toon == null:
                toon = ShaderMaterial.new()
                toon.shader = KayKitCharacter.TOON_SHADER
                toon.set_shader_parameter("use_texture", true)
                toon.set_shader_parameter("albedo_texture", source.albedo_texture)
                toon.set_shader_parameter("hit_flash", 0.0)
                # Bảng màu từng nhà đi qua vertex color lúc gộp (_kit_tinted_mesh); ngói đổi hẳn màu.
                toon.set_shader_parameter("character_vertex_color", true)
                # Mái/tường chắn giữa camera và người chơi: khoét lỗ dither rộng để luôn thấy nhân vật.
                toon.set_shader_parameter("occlusion_enabled", true)
                toon.set_shader_parameter("occlusion_shape", Vector3(1.6, 3.0, 1.0))
                if source.resource_name == "MI_RoundTiles":
                    toon.set_shader_parameter("kit_recolor", 1.0)
                _kit_toon_cache[source.resource_name] = toon
            mesh_node.set_surface_override_material(surface, toon)

## Nhà lắp từ MegaKit: va chạm + footprint (mask mặt đất, cỏ chân tường) theo từng khối của nhà
## (nhà chính + chái). Nhà/khối "open" (vòm) chỉ chặn ở 4 cột góc.
func _add_kit_house(spec: Dictionary, position: Vector3, rotation_deg: float) -> Node3D:
    var house: Node3D = VillageHouseKit.build(spec)
    house.set_meta("kit_house", true)
    _toon_kit_materials(house)
    house.position = position
    house.rotation_degrees.y = rotation_deg
    add_child(house)
    _add_map_footprint(village_map, house, Color("#9E6449"))
    var boxes: Array = house.get_meta("boxes", [])
    for i in boxes.size():
        var local: Transform3D = boxes[i][0]
        var size: Vector3 = boxes[i][1]
        var xf: Transform3D = house.transform * local
        var yaw := xf.basis.get_euler().y
        var part: Dictionary = spec if i == 0 else spec.get("parts", [])[i - 1]
        _footprints.append({
            "centre": Vector2(xf.origin.x, xf.origin.z),
            "half": Vector2(size.x, size.z) * 0.5,
            "yaw": yaw,
            "door": int(part.get("door_slot", 0)) >= 0,
            "decor": not part.get("open", false),
        })
        if part.get("open", false):
            var ground_xf: Transform3D = house.transform * Transform3D(local.basis,
                Vector3(local.origin.x, 0.0, local.origin.z))
            for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
                var at := ground_xf * Vector3(corner.x * (size.x * 0.5 - 0.1), 0.0, corner.y * (size.z * 0.5 - 0.1))
                _box_collision(at + Vector3.UP * 1.5, Vector3(0.45, 3.0, 0.45), yaw)
            var closed: Array = part.get("closed", [])
            for side: String in closed:
                var normal := {"back": Vector3(0, 0, -1), "left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0),
                    "front": Vector3(0, 0, 1)}[side] as Vector3
                var along := absf(normal.x) < 0.5
                var wall_size := Vector3(size.x if along else 0.3, 3.0, 0.3 if along else size.z)
                _box_collision(ground_xf * (normal * Vector3(size.x, 0, size.z) * 0.5) + Vector3.UP * 1.5, wall_size, yaw)
        else:
            _box_collision(xf.origin, size, yaw)
    return house

## Hàng rào gỗ MegaKit (mảnh 2 m), gộp như nhà kit (bảng màu gỗ mặc định).
func _add_fence_line(from: Vector3, to: Vector3) -> void:
    var dir := to - from
    var count := maxi(1, int(round(dir.length() / 2.0)))
    var fence := Node3D.new()
    fence.name = "KitFence"
    fence.set_meta("kit_house", true)
    fence.set_meta("palette", {"wood": Color(0.86, 0.8, 0.74)})
    var yaw := atan2(-dir.z, dir.x)  # mảnh rào gốc chạy dọc trục X
    var stretch := dir.length() / (count * 2.06)
    for i in count:
        var center := from + dir * ((float(i) + 0.5) / float(count))
        VillageHouseKit._place(fence, "Prop_WoodenFence_Single" if i % 2 == 0 else "Prop_WoodenFence_Extension1",
            Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(stretch, 1.0, 1.0)), center))
    _toon_kit_materials(fence)
    add_child(fence)
    _add_fence_collision(from, to)

func _add_fence_collision(from: Vector3, to: Vector3) -> void:
    var direction := to - from
    _box_collision(from.lerp(to, 0.5) + Vector3.UP * 0.7,
        Vector3(0.32, 1.4, direction.length()), atan2(direction.x, direction.z))

func _add_tree(position: Vector3) -> void:
    var variants := ["Tree_1_A_Color1", "Tree_2_A_Color1", "Tree_3_A_Color1", "Tree_1_B_Color1", "Tree_2_B_Color1"]
    var name_index := int(absf(position.x * 7.0 + position.z * 13.0)) % variants.size()
    var path := "res://assets/kaykit/forest/models/%s.gltf" % variants[name_index]
    if not ResourceLoader.exists(path):
        path = "res://assets/kaykit/forest/models/Tree_1_A_Color1.gltf"
    var tree := _add_env(path, position, fmod(position.x * 37.0, 360.0), 1.8 + fmod(absf(position.z), 3.0) * 0.15, false)
    if tree != null:
        fade_occluders.append(tree)
        KayKitCharacter.set_wind(tree, 0.012)
        var trunk := CylinderShape3D.new()
        trunk.radius = tree.scale.x * 0.33
        trunk.height = 2.2
        var body := StaticBody3D.new()
        body.position = position + Vector3.UP * trunk.height * 0.5
        var collider := CollisionShape3D.new()
        collider.shape = trunk
        body.add_child(collider)
        add_child(body)

func _add_village_rocks() -> void:
    # Đá nội khu: tảng đá rêu cùng bộ với vách viền (đá xám ấm + mũ rêu), thay khối sa thạch
    # vàng R1 vốn lệch tông với làng. Tảng lớn ở sân trống, tảng nhỏ sát đường.
    _add_prop_multimesh(VILLAGE_ROCKS + "boulder_moss_b.glb", [
        Vector3(4.5, 0.0, 29.0),
        Vector3(-19.0, 0.0, -7.5),
        Vector3(-27.5, 0.0, 9.5),
    ], 1.0, "VillageRocks_Cluster", true, true, 0.83, 0.15)
    _add_prop_multimesh(VILLAGE_ROCKS + "boulder_moss_a.glb", [
        Vector3(23.0, 0.0, -9.0),
        Vector3(-25.0, 0.0, 30.0),
        Vector3(28.0, 0.0, 11.5),
    ], 1.05, "VillageRocks_Boulder", true, true, 0.83, 0.18)
    _add_prop_multimesh(VILLAGE_ROCKS + "boulder_moss_c.glb", [
        Vector3(-4.2, 0.0, -21.5),
        Vector3(5.6, 0.0, -14.0),
    ], 1.0, "VillageRocks_Small", true, true, 0.83, 0.2)


func _add_village_custom_props() -> void:
    var gate := _world_data.poi_position("village_north")
    _add_prop_multimesh(CUSTOM_ENV + "wooden_signpost.glb", [
        gate + Vector3(6.4, -0.02, -4.8),
    ], 0.95, "VillageSignposts", false, true)
    _add_prop_multimesh(CUSTOM_ENV + "fallen_log_moss.glb", [
        Vector3(-27.0, -0.03, -17.5),
        Vector3(23.0, -0.03, -18.5),
    ], 1.0, "VillageFallenLogs", false, true)
    _add_prop_multimesh(CUSTOM_ENV + "mossy_stump.glb", [
        Vector3(-29.5, -0.03, 27.0),
        Vector3(16.5, -0.03, -24.0),
    ], 1.0, "VillageStumps", false, true)
    _add_prop_multimesh(NATURE + "Bush_Common_Flowers.gltf", [
        gate + Vector3(-8.5, 0.0, 2.5),
        gate + Vector3(8.5, 0.0, 2.8),
        Vector3(-14.8, 0.0, -2.8),
        Vector3(-12.8, 0.0, 14.5),
        Vector3(18.6, 0.0, 8.5),
        Vector3(9.5, 0.0, -14.0),
    ], 0.95, "VillageFlowerBushes", false, true)

func _build_north_gate() -> void:
    var at := _world_data.poi_position("village_north")
    var waylight := CUSTOM_ENV + "village/waylight.glb"
    var posts: Array[Vector3] = [at + Vector3(-6.8, 0, 1), at + Vector3(6.8, 0, 1)]
    if ResourceLoader.exists(waylight):
        _add_prop_multimesh(waylight, posts, 1.0, "NorthWaylights", false, true, PI)
    else:
        for pos in posts:
            _add_env(K + "halloween/models/post_lantern.gltf", pos, 0.0, 1.65, false)
    for side in [-1.0, 1.0]:
        _add_fence_line(at + Vector3(side * 7.4, 0, 0), at + Vector3(side * 14.4, 0, 0))

func _build_boundary() -> void:
    # Viền làng = vách đá rêu nhiều tầng (Blender, tools/blender/make_village_assets.py):
    #   Bắc + Tây (phía camera nhìn tới): vách cao ~5 m làm phông nền;
    #   Nam + Đông (phía sau camera): gờ đá thấp ~2 m để không che nhân vật khi đi sát mép.
    # Mỗi cạnh 1 MultiMesh riêng cho frustum culling; mặt trước module (+Z local) quay vào làng.
    for side: float in [-1.0, 1.0]:
        if side < 0.0:
            _box_collision(Vector3(-35, 1.7, 0), Vector3(2, 6, 70))
        # The R2 builder closes the east seam except for the gate.
        _box_collision(Vector3(side * 22.0, 1.7, -35), Vector3(26, 6, 2))
    _box_collision(Vector3(0, 1.7, 35), Vector3(70, 6, 2))
    var north: Array[Vector3] = []
    var west: Array[Vector3] = []
    var south: Array[Vector3] = []
    var east: Array[Vector3] = []
    for side: float in [-1.0, 1.0]:
        for i in 3:
            north.append(Vector3(side * (14.0 + i * 7.6), 0.0, -36.4))
    for i in 9:
        var z: float = (i - 4) * 7.7
        west.append(Vector3(-36.4, 0.0, z))
        if absf(z - CoastLayout.GATE_Z) >= CoastLayout.GATE_HALF + 2.0:
            east.append(Vector3(36.0, 0.0, z))
    for i in 9:
        south.append(Vector3((i - 4.0) * 7.6, 0.0, 36.0))
    _add_cliff_edge("N", north, 0.0, true)
    _add_cliff_edge("W", west, PI * 0.5, true)
    _add_cliff_edge("S", south, PI, false)
    _add_cliff_edge("E", east, -PI * 0.5, false)
    # Góc làng: cụm tảng đá rêu che khe giữa 2 cạnh vách.
    _add_prop_multimesh(VILLAGE_ROCKS + "boulder_moss_b.glb", [
        Vector3(-33.0, 0.0, -33.0), Vector3(33.0, 0.0, -33.0),
        Vector3(-33.0, 0.0, 33.0), Vector3(33.0, 0.0, 33.0),
    ], 1.25, "BoundaryCornerBoulders", false, true, 0.83, 0.15)

const VILLAGE_ROCKS := "res://assets/custom/environment/village/"

## Một cạnh vách: xen kẽ 2 mẫu (cao: tall_a/tall_b, thấp: low), lệch dọc ±0.9 m, xoay ±0.1 rad.
func _add_cliff_edge(tag: String, anchors: Array[Vector3], facing: float, tall: bool) -> void:
    var models := ["cliff_moss_tall_a", "cliff_moss_tall_b"] if tall else ["cliff_moss_low"]
    var picks: Array = []
    for model in models:
        picks.append({"positions": [] as Array[Vector3], "yaws": [] as Array[float]})
    var along := Basis(Vector3.UP, facing) * Vector3.RIGHT
    for i in anchors.size():
        var at := anchors[i]
        var h := absi(hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0))))
        var shift := (float(h % 1000) * 0.002 - 1.0) * 0.9
        var yaw := facing + (float((h / 1000) % 1000) * 0.002 - 1.0) * 0.1
        var pick: Dictionary = picks[i % models.size()]
        (pick.positions as Array[Vector3]).append(at + along * shift)
        (pick.yaws as Array[float]).append(yaw)
        # Va chạm phần thân vách (mặt trước cách gốc ~1.6 m về +Z local).
        var front := Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, 0.3)
        _box_collision(at + along * shift + front + Vector3.UP * 1.5,
            Vector3(8.0, 3.0, 2.6 if tall else 2.0), yaw)
    for m in models.size():
        var pick: Dictionary = picks[m]
        if not (pick.positions as Array).is_empty():
            _add_prop_multimesh(VILLAGE_ROCKS + models[m] + ".glb", pick.positions, 1.0,
                "BoundaryCliffs_%s_%d" % [tag, m], false, true, 0.83, 0.0, pick.yaws)

func _box_collision(at: Vector3, size: Vector3, yaw: float = 0.0) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.rotation.y = yaw
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)

## [model, texture thay thế] giữ nguyên ngoại hình của ba NPC nhiệm vụ.
const NPC_EIRA := [K + "adventurers_extra/Druid.glb", ""]
const NPC_BRAM := [K + "adventurers_extra/Engineer.glb", K + "adventurers_extra/engineer_texture_alt_A.png"]
const NPC_HAGAN := [K + "adventurers_extra/Barbarian_Large.glb", ""]

func _add_npcs(host: Node3D) -> void:
    var eira := _spawn_npc("Eira", NPC_EIRA, _world_data.poi_position("npc_eira") + Vector3.LEFT * 0.85,
        45.0, ["Sương rừng hôm nay dày quá.", "Nhớ mang đèn khi vào rừng."],
        ["Đèn hải đăng sáng rồi.", "Đêm nay ta có thể ngủ yên."])
    _register_resident(eira, "Người giữ cổng", "Nói chuyện", Callable(host, "_open_dialogue"))
    var bram := _spawn_npc("Bram", NPC_BRAM, _world_data.poi_position("npc_bram"), -90.0,
        ["Thuốc mới đây, ghé xem nào!", "Ta về trước khi sương xuống."],
        ["Đường thông rồi, hàng sắp về.", "Ta sẽ mở thêm một chuyến xe."])
    _register_resident(bram, "Thương nhân", "Mua bán",
        func(): host._talk_to_quest_npc("Bram", func(): host._open_shop("shop")))
    var hagan := _spawn_npc("Hagan", NPC_HAGAN, _world_data.poi_position("npc_hagan"), 213.0,
        ["Sắt nguội thì phải nung lại.", "Cần sửa đồ thì ghé ta."],
        ["Kiếm giữ được làng một phen.", "Mai ta rèn thêm móng ngựa."], "Melee_2H_Slam")
    hagan.attach_weapon("r", K + "tools/models/hammer.gltf", 0.8)
    _register_resident(hagan, "Thợ rèn", "Rèn đồ",
        func(): host._talk_to_quest_npc("Hagan", func(): host._open_shop("forge")))

    var aldric := _spawn_npc("Aldric", _variant("Knight", "A"), Vector3(-5.2, 0, -25.6), 180.0,
        ["Đêm qua rừng động lạ.", "Bám đường mòn nhé."],
        ["Cổng Bắc đã mở cả đêm.", "Tối nay đổi gác sớm thôi."])
    aldric.attach_weapon("l", K + "weapons/models/shield_A.gltf", 0.65)
    _set_route(aldric, [aldric.position, Vector3(-5.2, 0, -27.6), Vector3(-6.4, 0, -26.4)], 1.3, 1.6)

    var ruun := _spawn_npc("Ruun", _variant("Ranger", "B"), Vector3(-15.5, 0, -7.5), -158.0,
        ["Bia gỗ lại sắp thủng rồi.", "Đứng phía sau ta nhé."],
        ["Hôm nay chỉ bắn bia thôi.", "Mai ta sẽ dạy lũ trẻ."], "Ranged_Bow_Release", "ranged")
    ruun.attach_weapon("l", K + "weapons/models/bow_A_withString.gltf", 0.75)

    _spawn_npc("Linh", _variant("Mage", "A"), Vector3(8.9, 0, 9.9), 0.0,
        ["Ngồi đây nghe chuyện xưa nhé.", "Có người từng nhặt được sao."],
        ["Ta có chuyện mới để kể.", "Chuyện bắt đầu ở ngọn hải đăng."], "Sit_Chair_Idle", "simulation")
    var nevan: VillageResident = _spawn_npc("Nevan", _variant("Rogue", "B"), Vector3(8.9, 0, 12.5), 180.0,
        ["Bếp còn nồi súp nóng.", "Mưa thì vào hiên mà ngồi."],
        ["Tối nay quán mời một chén.", "Từ rừng về thì ghé ăn nhé."], "Sit_Chair_Idle", "simulation")
    _register_resident(nevan, "Chủ quán trọ", "Nấu ăn", Callable(host, "_open_shop").bind("cook"))

    var maren: VillageResident = _spawn_npc("Bà Maren", _variant("Mage", "C"), Vector3(9.8, 0, 7.4), 180.0,
        ["Thảo dược đúng lúc sẽ cứu cả đoàn.", "Vạc của ta luôn cần nguyên liệu mới."],
        ["Hãy thử công thức nâng cao.", "Bình thuốc đã sẵn sàng."], "Working_A", "tools")
    var cauldron: Node3D = ItemModels.model("res://assets/quaternius/fantasy_props/Cauldron.gltf", 0.9)
    maren.add_child(cauldron)
    cauldron.position = Vector3(0.7, 0.0, 0.5)
    var shelf: Node3D = ItemModels.model("res://assets/quaternius/fantasy_props/Shelf_Small_Bottles.gltf", 0.8)
    maren.add_child(shelf)
    shelf.position = Vector3(-0.8, 0.0, 0.6)
    _register_resident(maren, "Thảo dược và giả kim", "Giả Kim", Callable(host, "_open_shop").bind("alchemy"))

    var mila := _spawn_npc("Mila", _variant("Ranger", "C"), Vector3(-25, 0, -7.0), 140.0,
        ["Rơm vụn bám hết vào sân.", "Quét xong mới xay lúa được."],
        ["Mai ta mở cối xay sớm.", "Có gió bắc là xay được rồi."], "Working_A", "tools")
    var broom: Node3D = ItemModels.hold(mila, "rpg_shovel_03")
    if broom != null:
        broom.rotation_degrees.z = 180.0

    var odo := _spawn_npc("Odo", _variant("Engineer", "B"), Vector3(25.0, 0, 16.7), 5.0,
        ["Phải đổ đầy máng trước tối.", "Con nâu mới quen chuồng."],
        ["Mai dắt ngựa ra bìa rừng.", "Đàn ngựa bớt giật mình rồi."], "Working_B", "tools")
    odo.attach_weapon("r", K + "tools/models/bucket_metal.gltf", 0.7)

    var kien := _spawn_npc("Kiên", _variant("Barbarian", "A"), Vector3(17.4, 0, -7.3), 90.0,
        ["Để ta kéo nốt xe này.", "Lối chợ đủ cho một xe thôi."],
        ["Mai ta chở hàng lên cổng Bắc.", "Có khách đặt ba bao bột."], "Idle_A")
    _set_route(kien, [kien.position, Vector3(22.8, 0, -7.3)], 1.35, 2.2)
    ItemModels.hold(kien, "food_bread", "l")
    var cart := _add_env(FANTASY_PROPS + "Stall_Cart_Empty.gltf", kien.position, 0.0, 1.0, false)
    if cart != null:
        _add_env_collision(cart, true)
        kien.tow_cart(cart, Vector3(0, 0, -2.35), PI)

    var loop: Array[Vector3] = [Vector3(-8.0, 0, 6.5), Vector3(-8.0, 0, 11.4),
        Vector3(-12.7, 0, 11.4), Vector3(-12.7, 0, 6.5)]
    var toma := _spawn_npc("Toma", _variant("Mage", "B"), loop.front(), 0.0,
        ["Đuổi kịp tớ đi!", "Tớ chạy thêm một vòng nữa!"],
        ["Tối nay đèn sáng tới giếng!", "Mai ta thi chạy tiếp nhé."], "Idle_A", "", 0.75)
    _set_route(toma, loop, 2.65, 0.0, "Running_A")
    var second_loop: Array[Vector3] = [loop[2], loop[3], loop[0], loop[1]]
    var suri := _spawn_npc("Suri", _variant("Rogue", "C"), second_loop.front(), 180.0,
        ["Qua giếng thì rẽ trái!", "Đừng giẫm vào xô nhé."],
        ["Thấy ánh đèn ngoài đồi chưa?", "Lần này tớ dẫn đầu nhé."], "Idle_A", "", 0.75)
    _set_route(suri, second_loop, 2.65, 0.0, "Running_B")

    var pia := _spawn_npc("Pia", _variant("Druid", "A"), Vector3(26.4, 0, 16.0), 185.0,
        ["Ngựa xám chỉ ăn cỏ non.", "Ta đem thêm một bó rơm."],
        ["Giờ có thể mở cửa chuồng.", "Sáng mai ta sẽ chải bờm."], "Holding_A", "tools")
    pia.attach_weapon("r", HEX_EXTRA + "sack.gltf", 3.5)
    var ves := _spawn_npc("Ves", _variant("Barbarian", "B"), Vector3(-27.4, 0, -13.5), 90.0,
        ["Đất này còn nhiều sỏi lắm.", "Phải xới đất trước khi gieo."],
        ["Vụ tới ta trồng thêm lúa.", "Đêm nay ruộng không cần canh."], "Digging", "tools")
    ItemModels.hold(ves, "rpg_shovel_01")

func _variant(model: String, letter: String) -> Array[String]:
    var folder := "adventurers_extra/" if model in ["Druid", "Engineer"] else "adventurers/characters/"
    return [K + folder + model + ".glb", K + "adventurers_extra/%s_texture_alt_%s.png" % [model.to_lower(), letter]]

func _spawn_npc(npc_name: String, appearance: Array, at: Vector3, yaw: float,
        before_boss: Array[String], after_boss: Array[String], activity: String = "Idle_B",
        library: String = "", size: float = 1.0) -> VillageResident:
    var npc := VillageResident.new()
    npc.name = npc_name
    npc.position = at
    npc.rotation_degrees.y = yaw
    npc.home_yaw = npc.rotation.y
    npc.scale = Vector3.ONE * size
    npc.before_boss = before_boss
    npc.after_boss = after_boss
    npc.activity = activity
    add_child(npc)
    npc.configure(appearance[0], appearance[1], library)
    npc.setup_speech()
    residents.append(npc)
    return npc

func _set_route(npc: VillageResident, points: Array[Vector3], speed: float,
        wait: float, clip: String = "Walking_A") -> void:
    npc.waypoints = points
    npc.motion_speed = speed
    npc.stop_seconds = wait
    npc.motion_clip = clip

func _register_resident(npc: VillageResident, title: String, prompt: String, action: Callable) -> void:
    NameTag.attach(npc, npc.name, title, 2.75)
    var marker := Label3D.new()
    marker.name = "QuestMarker"
    marker.text = "!"
    marker.modulate = CozyTheme.AMBER
    marker.font_size = 44
    marker.outline_size = 8
    marker.position.y = 4.28
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    npc.add_child(marker)
    npcs.append({"node": npc, "home_yaw": npc.home_yaw, "prompt": prompt,
        "action": action, "quest_marker": marker, "npc_name": String(npc.name)})

func shrine_respawn_point() -> Vector3:
    return _world_data.poi_position("shrine") + Vector3(0.45, 0.4, 2.1)

func _add_shrine_interaction(host: Node3D) -> void:
    var shrine := Node3D.new()
    shrine.name = "ShrineInteraction"
    shrine.position = shrine_respawn_point() - Vector3.UP * 0.4
    add_child(shrine)
    npcs.append({"node": shrine, "prompt": "Lưu và hồi máu",
        "action": Callable(host, "_use_village_shrine").bind(shrine_respawn_point())})

# ---------- Đèn Hải Đăng tích lũy offline (Đợt A5) ----------
## Cột đèn ở góc tây bắc quảng trường. Hào quang vàng bật khi Đèn tích đủ ≥1 giờ (set_lantern_glow);
## tương tác mở popup nhận thưởng (_daily_open_lantern ở prototype_main).
const LIGHTHOUSE_LANTERN_AT := Vector3(-9.0, 0.0, 1.2)
var lantern_beacon: Node3D
var _lantern_aura: Node3D
var _lantern_glow_tween: Tween

func _add_lighthouse_lantern(host: Node3D) -> void:
    var beacon := Node3D.new()
    beacon.name = "LighthouseLantern"
    beacon.position = LIGHTHOUSE_LANTERN_AT
    add_child(beacon)
    lantern_beacon = beacon
    var stone := MeshInstance3D.new()
    var base := CylinderMesh.new()
    base.top_radius = 0.62
    base.bottom_radius = 0.72
    base.height = 0.42
    stone.mesh = base
    stone.position.y = 0.21
    stone.material_override = _material(Color("#9C9488"))
    beacon.add_child(stone)
    var packed := load(K + "halloween/models/post_lantern.gltf") as PackedScene
    if packed != null:
        var post: Node3D = packed.instantiate()
        post.position.y = 0.4
        post.scale = Vector3.ONE * 1.45
        beacon.add_child(post)
    var aura := Node3D.new()
    aura.name = "GoldenAura"
    aura.visible = false
    beacon.add_child(aura)
    _lantern_aura = aura
    var glow := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.9
    sphere.height = 1.8
    sphere.radial_segments = 16
    sphere.rings = 8
    glow.mesh = sphere
    glow.position.y = 2.6
    glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var gold := StandardMaterial3D.new()
    gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    gold.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    gold.albedo_color = Color(1.0, 0.78, 0.32, 0.34)
    gold.cull_mode = BaseMaterial3D.CULL_DISABLED
    glow.material_override = gold
    aura.add_child(glow)
    var ring := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 1.5
    disc.bottom_radius = 1.5
    disc.height = 0.02
    ring.mesh = disc
    ring.position.y = 0.45
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var ring_mat := gold.duplicate() as StandardMaterial3D
    ring_mat.albedo_color = Color(1.0, 0.72, 0.25, 0.22)
    ring.material_override = ring_mat
    aura.add_child(ring)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color("#FFC861")
    lamp.light_energy = 1.6
    lamp.omni_range = 6.5
    lamp.shadow_enabled = false
    lamp.position.y = 2.6
    aura.add_child(lamp)
    var label := Label3D.new()
    label.text = "Đèn Hải Đăng"
    NameTag.style(label, 25, CozyTheme.CREAM)
    # Trên đỉnh cột (cột post_lantern ×1,45 cao ~4,6 m) + không bị cột/thanh gỗ che (như dấu nhiệm vụ NPC).
    label.position = Vector3(0.0, 5.3, 0.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.render_priority = 10
    label.outline_render_priority = 9
    label.visibility_range_end = 30.0
    beacon.add_child(label)
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var cylinder := CylinderShape3D.new()
    cylinder.radius = 0.55
    cylinder.height = 2.6
    shape.shape = cylinder
    shape.position.y = 1.3
    body.add_child(shape)
    beacon.add_child(body)
    npcs.append({"node": beacon, "prompt": "Đèn Hải Đăng", "action": Callable(host, "_daily_open_lantern")})

func set_lantern_glow(on: bool) -> void:
    if not is_instance_valid(_lantern_aura) or _lantern_aura.visible == on:
        return
    _lantern_aura.visible = on
    if _lantern_glow_tween != null and _lantern_glow_tween.is_valid():
        _lantern_glow_tween.kill()
    _lantern_glow_tween = null
    _lantern_aura.scale = Vector3.ONE
    if on and is_inside_tree():
        _lantern_glow_tween = create_tween().set_loops()
        _lantern_glow_tween.tween_property(_lantern_aura, "scale", Vector3.ONE * 1.12, 1.1).set_trans(Tween.TRANS_SINE)
        _lantern_glow_tween.tween_property(_lantern_aura, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_SINE)

func lantern_glowing() -> bool:
    return is_instance_valid(_lantern_aura) and _lantern_aura.visible

func _add_grass_bushes() -> void:
    var multimesh_instance := MultiMeshInstance3D.new()
    multimesh_instance.name = "Bụi cỏ"
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.instance_count = 64  # giảm 1/3 (điện thoại)
    multimesh.mesh = _mesh_from_scene("res://assets/kaykit/forest/models/Grass_1_B_Color1.gltf")
    if multimesh.mesh == null:
        multimesh_instance.queue_free()
        return
    # Chọn vị trí ngẫu nhiên (seed cố định), loại vị trí trên đường/quảng trường.
    # Chỉ scale Basis; Transform3D.scaled() sẽ nhân cả origin và đẩy cỏ lên đường.
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261127
    var placed := 0
    var attempts := 0
    while placed < multimesh.instance_count and attempts < 5000:
        attempts += 1
        var position := Vector3(rng.randf_range(-27.0, 27.0), 0.05, rng.randf_range(-27.0, 27.0))
        if _is_path_or_square(position, 0.8):
            continue
        var basis := Basis().rotated(Vector3.UP, rng.randf() * TAU)
        basis = basis.scaled(Vector3(rng.randf_range(0.9, 1.5), rng.randf_range(0.7, 1.2), rng.randf_range(0.9, 1.5)))
        multimesh.set_instance_transform(placed, Transform3D(basis, position))
        placed += 1
    multimesh.visible_instance_count = placed
    multimesh_instance.multimesh = multimesh
    var grass_mat := _material(Color("#6F9F4F"))
    grass_mat.set_shader_parameter("wind", 0.6)
    multimesh_instance.material_override = grass_mat
    multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(multimesh_instance)

    for data in [["res://assets/kaykit/forest/models/Bush_1_A_Color1.gltf", Vector3(-11.0, 0.0, 16.0)], ["res://assets/kaykit/forest/models/Bush_3_C_Color1.gltf", Vector3(11.0, 0.0, 18.0)], ["res://assets/kaykit/forest/models/Bush_4_F_Color1.gltf", Vector3(-17.0, 0.0, 12.0)]]:
        _add_model(data[0], data[1], Vector3.ONE * 1.2)

## Cỏ cao, cỏ, hoa, dương xỉ, bụi nhỏ và đá kê dọc chân tường mỗi nhà (không chắn cửa, lối mòn,
## đường hay quảng trường). Cây cỏ gộp vào batch NatureVegetation R0; đá kê thêm 1 MultiMesh.
func _add_wall_base_details(nature: NatureVegetation) -> void:
    var plants := {}
    for id: String in ["grass_tall", "grass", "flowers_a", "flowers_b", "fern", "bush"]:
        plants[id] = [] as Array[Transform3D]
    var stones: Array[Vector3] = []
    for fp: Dictionary in _footprints:
        if not fp["decor"]:
            continue
        var centre: Vector2 = fp["centre"]
        var yaw: float = fp["yaw"]
        var half: Vector2 = fp["half"] + Vector2(0.45, 0.45)
        var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
            Vector2(half.x, half.y), Vector2(-half.x, half.y)]
        for edge in 4:
            var a: Vector2 = corners[edge]
            var b: Vector2 = corners[(edge + 1) % 4]
            var outward := (a + b).normalized()
            var count := maxi(1, int(a.distance_to(b) / 1.15))
            for k in count:
                var local := a.lerp(b, (k + 0.5) / count)
                var h := absi(hash(Vector3i(roundi(centre.x * 10.0), roundi(centre.y * 10.0), edge * 100 + k)))
                if h % 100 < 38:
                    continue
                # Cạnh có cửa (+Z của model): chừa khoảng trống trước cửa.
                if fp["door"] and edge == 2 and absf(local.x) < 1.7:
                    continue
                local += outward * (float((h / 100) % 100) * 0.005) \
                    + (b - a).normalized() * (float((h / 10000) % 100) * 0.006 - 0.3)
                var world := centre + local.rotated(-yaw)
                var at := Vector3(world.x, 0.0, world.y)
                if _is_path_or_square(at, 0.4) or absf(world.x) > 33.0 or absf(world.y) > 33.0:
                    continue
                var pick := (h / 1000000) % 100
                var turn := float(h % 628) * 0.01
                var size := 0.85 + float((h / 7) % 100) * 0.004
                if pick >= 86:
                    stones.append(at)
                    continue
                var id := "grass_tall" if pick < 30 else ("grass" if pick < 44 else \
                    ("flowers_a" if pick < 52 else ("flowers_b" if pick < 60 else ("fern" if pick < 73 else "bush"))))
                var scale_by := {"grass_tall": 1.05, "grass": 1.25, "flowers_a": 1.4, "flowers_b": 1.4,
                    "fern": 0.7, "bush": 0.6}
                (plants[id] as Array[Transform3D]).append(
                    Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size * float(scale_by[id])), at))
    nature.extra = plants
    if not stones.is_empty():
        _add_prop_multimesh(VILLAGE_ROCKS + "boulder_moss_c.glb", stones, 0.42,
            "VillageWallStones", false, true, 0.83, 0.35)

## Mask chi tiết mặt đất R0 (4 px/m, 70×70 m) dựng từ footprint công trình:
##   R = đất nện quanh móng nhà + lối mòn từ cửa ra đường/quảng trường gần nhất,
##   G = bóng tiếp xúc chân tường. Shader ground.gdshader đọc 1 lần/pixel.
const GROUND_DETAIL_PPM := 4
const GROUND_DETAIL_HALF := 35.0

func _bake_ground_detail() -> void:
    if _ground_material == null:
        return
    var size := int(GROUND_DETAIL_HALF * 2.0) * GROUND_DETAIL_PPM
    var data := PackedByteArray()
    data.resize(size * size * 4)
    # B = đường (0,5 ở mép, 1 khi vào trong ≥1 m), A = quảng trường (0,5 ở mép, 1 khi vào trong ≥2 m).
    # Chỉ quét pixel trong hộp bao từng đoạn đường / quảng trường (nhanh hơn quét cả 280×280).
    for road: Array in VILLAGE_ROADS:
        var points: Array = road[0]
        var hw: float = road[1]
        for k in points.size() - 1:
            var a: Vector2 = points[k]
            var seg: Vector2 = points[k + 1] - a
            _stamp_detail(data, size, a + seg * 0.5, seg.length() * 0.5 + hw + 1.5,
                func(w: Vector2) -> Vector2:
                    var t := clampf((w - a).dot(seg) / seg.length_squared(), 0.0, 1.0)
                    return Vector2(clampf(0.5 - (w.distance_to(a + seg * t) - hw) * 0.5, 0.0, 1.0), 0.0), 2)
    _stamp_detail(data, size, PLAZA_CENTER, PLAZA_RADII.x + 2.5,
        func(w: Vector2) -> Vector2:
            return Vector2(0.0, clampf(0.5 - _plaza_sdf(w) * 0.25, 0.0, 1.0)), 2)
    for fp: Dictionary in _footprints:
        var centre: Vector2 = fp["centre"]
        var half: Vector2 = fp["half"]
        var yaw: float = fp["yaw"]
        _stamp_detail(data, size, centre, half.length() + 2.0,
            func(w: Vector2) -> Vector2:
                var q := (w - centre).rotated(yaw)
                var d := (q.abs() - half)
                var sdf := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)
                return Vector2(1.0 - smoothstep(-0.2, 2.2, sdf), 1.0 - smoothstep(-0.3, 1.5, sdf)))
        if not fp["door"]:
            continue
        # Model gốc quay cửa về +Z: hướng cửa trong thế giới.
        var forward := Vector2(sin(yaw), cos(yaw))
        var start := centre + forward * (half.y + 0.2)
        var length := 3.0
        var reached := false
        for step in range(2, 21):
            var probe := start + forward * (step * 0.5)
            if _is_path_or_square(Vector3(probe.x, 0.0, probe.y)):
                length = step * 0.5 + 0.6
                reached = true
                break
        var finish := start + forward * length
        var fade_out := not reached
        _stamp_detail(data, size, (start + finish) * 0.5, length * 0.5 + 1.5,
            func(w: Vector2) -> Vector2:
                var seg := finish - start
                var t := clampf((w - start).dot(seg) / seg.length_squared(), 0.0, 1.0)
                var dist := w.distance_to(start + seg * t)
                var amount := 1.0 - smoothstep(0.55, 1.25, dist)
                if fade_out:
                    amount *= 1.0 - smoothstep(0.55, 1.0, t)
                return Vector2(amount, 0.0))
    var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
    _ground_material.set_shader_parameter("village_detail", ImageTexture.create_from_image(image))
    _ground_material.set_shader_parameter("village_detail_rect",
        Vector4(-GROUND_DETAIL_HALF, -GROUND_DETAIL_HALF, GROUND_DETAIL_HALF * 2.0, GROUND_DETAIL_HALF * 2.0))

## Ghi max(giá trị) của shape (trả về Vector2 R,G trong 0..1) vào các pixel quanh centre.
func _stamp_detail(data: PackedByteArray, size: int, centre: Vector2, radius: float, shape: Callable,
        channel: int = 0) -> void:
    var ppm := float(GROUND_DETAIL_PPM)
    var x0 := clampi(int((centre.x - radius + GROUND_DETAIL_HALF) * ppm), 0, size - 1)
    var x1 := clampi(int((centre.x + radius + GROUND_DETAIL_HALF) * ppm), 0, size - 1)
    var y0 := clampi(int((centre.y - radius + GROUND_DETAIL_HALF) * ppm), 0, size - 1)
    var y1 := clampi(int((centre.y + radius + GROUND_DETAIL_HALF) * ppm), 0, size - 1)
    for py in range(y0, y1 + 1):
        var wz := (py + 0.5) / ppm - GROUND_DETAIL_HALF
        for px in range(x0, x1 + 1):
            var value: Vector2 = shape.call(Vector2((px + 0.5) / ppm - GROUND_DETAIL_HALF, wz))
            var i := (py * size + px) * 4 + channel
            data[i] = maxi(data[i], int(value.x * 255.0))
            data[i + 1] = maxi(data[i + 1], int(value.y * 255.0))

func _is_path_or_square(position: Vector3, margin: float = 0.0) -> bool:
    var p := Vector2(position.x, position.z)
    return _road_sdf(p) <= 0.5 + margin or _plaza_sdf(p) <= margin

## Chỉ đường (không tính quảng trường): NPC đứng/đi không được chắn đường.
## min_half: chỉ xét các đường rộng hơn (vd 2.0 = trục Bắc + phố Đông, bỏ qua lối mòn nhỏ).
func is_on_road(position: Vector3, margin: float = 0.0, min_half: float = 0.0) -> bool:
    return _road_sdf(Vector2(position.x, position.z), min_half) <= margin

## Khoảng cách có dấu tới mép đường gần nhất (âm = trên đường).
func _road_sdf(p: Vector2, min_half: float = 0.0) -> float:
    var best := INF
    for road: Array in VILLAGE_ROADS:
        var points: Array = road[0]
        var hw: float = road[1]
        if hw < min_half:
            continue
        for i in points.size() - 1:
            var a: Vector2 = points[i]
            var seg: Vector2 = points[i + 1] - a
            var t := clampf((p - a).dot(seg) / seg.length_squared(), 0.0, 1.0)
            best = minf(best, p.distance_to(a + seg * t) - hw)
    return best

## Khoảng cách xấp xỉ (m) tới mép quảng trường siêu elip (âm = bên trong).
func _plaza_sdf(p: Vector2) -> float:
    var q := ((p - PLAZA_CENTER) / PLAZA_RADII).abs()
    var r := pow(pow(q.x, 4.0) + pow(q.y, 4.0), 0.25)
    return (r - 1.0) * minf(PLAZA_RADII.x, PLAZA_RADII.y)

func _add_model(path: String, position: Vector3, scale_value: Vector3) -> Node3D:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        return null
    instance.position = position
    instance.scale = scale_value
    add_child(instance)
    KayKitCharacter.apply_toon(instance)
    return instance

func _mesh_from_scene(path: String) -> Mesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var root := packed.instantiate()
    var found: Mesh
    for node in root.find_children("*", "MeshInstance3D", true, false):
        found = (node as MeshInstance3D).mesh
        if found != null:
            break
    root.free()
    return found


## find_child() không lọc theo kiểu — lấy node đầu tiên đúng kiểu (thay lời gọi find_child 4 tham số sai).
func _first_of(root_node: Node, pattern: String, type_name: String) -> Node:
    var found: Array[Node] = root_node.find_children(pattern, type_name, true, false)
    return found[0] if not found.is_empty() else null


# ---------- Slots (Đợt B2): Rương Chung ----------
## Rương gỗ cạnh cột Đèn Hải Đăng: mở popup Rương Chung 40 ô dùng chung mọi nhân vật trong tài khoản
## (prototype/ui/shared_stash_popup.gd, dữ liệu ở account_save.json).
const SHARED_STASH_AT := Vector3(-11.2, 0.0, 2.6)
const SharedStashPopup := "res://prototype/ui/shared_stash_popup.gd"  # Đợt D (ram): nạp khi mở rương
var shared_stash_chest: Node3D

func _add_shared_stash_chest(host: Node3D) -> void:
    var chest := TreasureChest.new()
    chest.name = "SharedStashChest"
    chest.position = SHARED_STASH_AT
    chest.rotation_degrees.y = 90.0
    add_child(chest)
    shared_stash_chest = chest
    _lazy_spot(chest, _build_shared_stash_visuals)
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(1.4, 0.7, 1.0)
    shape.shape = box
    shape.position.y = 0.35
    body.add_child(shape)
    chest.add_child(body)
    npcs.append({"node": chest, "prompt": "Mở Rương Chung", "action": func() -> void:
        if is_instance_valid(host) and host.get("popup_layer") != null and host.get("char_stats") != null:
            ensure_lazy_spot_built(chest)
            chest.set_open(true, true)
            var popup: ModalPopup = load(SharedStashPopup).open(host)
            popup.closed.connect(func() -> void:
                if is_instance_valid(chest):
                    chest.set_open(false))})

## Phần nhìn của Rương Chung (mô hình rương + nhãn) — dựng lười khi người chơi tới gần (_update_lazy_spots).
func _build_shared_stash_visuals(chest: Node3D) -> void:
    (chest as TreasureChest).build(Color("#C9E4FF"))
    var label := Label3D.new()
    label.text = "Rương Chung"
    NameTag.style(label, 25, CozyTheme.CREAM)
    label.position = Vector3(0.0, 1.6, 0.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.render_priority = 10
    label.outline_render_priority = 9
    label.visibility_range_end = 30.0
    chest.add_child(label)


# ---------- Endgame (Đợt B4/B5): cổng Rạn Nứt Aether + Tháp Aether ----------
## Rạn Nứt: cổng tím cuối lối nhỏ phía tây Đền Lam Vụ (mở Cấp 15 / cờ Chương 9), quay về ngã rẽ đường.
## Tháp: cổng vàng phía đông đường Bắc, trước tháp canh (mở Cấp 20). Tương tác gọi _endgame_open_rift/_spire ở main.
## Vị trí đã dò trống: không chạm nhà/tháp canh/đền, tán sồi (-15,-26) & (-23,-29), tuyến đi của Aldric và Elf gác cổng.
const Release := preload("res://prototype/rpg/release_gate.gd")
const RIFT_GATE_AT := Vector3(-17.5, 0.0, -19.5)
const SPIRE_GATE_AT := Vector3(5.0, 0.0, -23.5)
const RUSH_GATE_AT := Vector3(28.5, 0.0, -21.5)
const RUSH_GATE_YAW: float = -20.0
const PACT_GATE_AT := Vector3(31.5, 0.0, -11.0)
const PACT_GATE_YAW: float = -20.0
const ENDGAME_PORTAL := "res://assets/custom/dungeons/dng_world_portal.glb"
## Cỡ khung cổng (mô hình gốc rộng 5,2 m, cao 4,6 m).
const ENDGAME_GATE_SCALE := 1.1
var rift_gate: Node3D
var spire_gate: Node3D
var rush_gate: Node3D
var pact_gate: Node3D

func _add_endgame_gates(host: Node3D) -> void:
    rift_gate = _endgame_gate(host, "AetherRiftGate", RIFT_GATE_AT, 20.0, "temple_catacomb", Color("#B07CFF"),
        "Rạn Nứt Aether", "Vào Rạn Nứt Aether", "_endgame_open_rift")
    if Release.feature("boss_rush"):
        rush_gate = _endgame_gate(host, "BossRushGate", RUSH_GATE_AT, RUSH_GATE_YAW, "highland_lair", Color("#FF7A59"),
            "Liên Trảm Thủ Lĩnh", "Đấu Liên Trảm Thủ Lĩnh", "_endgame_open_boss_rush")
    if Release.feature("abyss_pact"):
        pact_gate = _endgame_gate(host, "AbyssPactGate", PACT_GATE_AT, PACT_GATE_YAW, "memory_vault", Color("#8C7BFF"),
            "Khế Ước Vực Thẳm", "Ký Khế Ước Vực Thẳm", "_endgame_open_pact")
    if not Release.feature("spire"):
        return
    spire_gate = _endgame_gate(host, "AetherSpireGate", SPIRE_GATE_AT, -20.0, "peak_vault", Color("#FFD45C"),
        "Tháp Aether", "Leo Tháp Aether", "_endgame_open_spire")

func _endgame_gate(host: Node3D, gate_name: String, at: Vector3, yaw: float, theme: String, accent: Color,
        title: String, prompt: String, method: String) -> Node3D:
    var gate := Node3D.new()
    gate.name = gate_name
    gate.position = at
    gate.rotation_degrees.y = yaw
    add_child(gate)
    for side: float in [-1.0, 1.0]:
        _box_collision(at + Vector3(side * 2.1, 1.6, 0.0).rotated(Vector3.UP, deg_to_rad(yaw)), Vector3(0.7, 3.2, 0.8), deg_to_rad(yaw))
    npcs.append({"node": gate, "prompt": prompt, "action": Callable(host, method)})
    _lazy_spot(gate, _build_endgame_gate_visuals.bind(theme, accent, title))
    return gate

## Phần nhìn của cổng (khung, mặt cổng, quầng, đèn, nhãn) — dựng lười khi người chơi tới gần.
func _build_endgame_gate_visuals(gate: Node3D, theme: String, accent: Color, title: String) -> void:
    var k: float = ENDGAME_GATE_SCALE
    var packed := load(ENDGAME_PORTAL) as PackedScene
    if packed != null:
        var doorway: Node3D = packed.instantiate()
        doorway.rotation_degrees.y = 180.0
        doorway.scale = Vector3.ONE * k
        gate.add_child(doorway)
        var material := preload("res://world/rooms/room_library.gd").make_arch_material(theme, "wall_open")
        for child in doorway.find_children("*", "MeshInstance3D", true, false):
            (child as MeshInstance3D).material_override = material
    # Mặt cổng phát sáng: gradient tròn (tâm sáng, viền đậm màu cổng) + quầng cộng sáng phía trước, thở nhẹ.
    var veil := MeshInstance3D.new()
    veil.name = "PortalVeil"
    var quad := QuadMesh.new()
    quad.size = Vector2(2.7, 3.3) * k
    veil.mesh = quad
    veil.position = Vector3(0, 1.75 * k, 0.15)
    veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var veil_mat := StandardMaterial3D.new()
    veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    veil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    veil_mat.albedo_texture = _portal_gradient([Color(accent.lightened(0.75), 0.98), Color(accent.lightened(0.25), 0.92),
        Color(accent, 0.85), Color(accent.darkened(0.35), 0.7)], [0.0, 0.3, 0.68, 1.0])
    veil.material_override = veil_mat
    gate.add_child(veil)
    var halo := MeshInstance3D.new()
    halo.name = "PortalHalo"
    var halo_quad := QuadMesh.new()
    halo_quad.size = Vector2(5.2, 5.4) * k
    halo.mesh = halo_quad
    halo.position = Vector3(0, 2.0 * k, 1.25 * k)
    halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var halo_mat := StandardMaterial3D.new()
    halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    halo_mat.albedo_texture = _portal_gradient([Color(accent, 0.55), Color(accent, 0.22), Color(accent, 0.0)], [0.0, 0.45, 1.0])
    halo.material_override = halo_mat
    gate.add_child(halo)
    var start_pulse := func() -> void:
        var pulse := veil.create_tween().set_loops()
        pulse.tween_property(veil, "scale", Vector3(1.04, 1.03, 1.0), 1.4).set_trans(Tween.TRANS_SINE)
        pulse.tween_property(veil, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_SINE)
    if veil.is_inside_tree():
        start_pulse.call()
    else:
        veil.ready.connect(start_pulse, CONNECT_ONE_SHOT)
    var lamp := OmniLight3D.new()
    lamp.light_color = accent
    lamp.light_energy = 2.4
    lamp.omni_range = 8.0
    lamp.shadow_enabled = false
    lamp.position = Vector3(0, 2.0 * k, 1.6 * k)
    gate.add_child(lamp)
    # Nhãn cỡ như các mốc làng (Đèn Hải Đăng, Rương Chung) nhưng to hơn chút, tô màu cổng, không bị che.
    var label := Label3D.new()
    label.text = title
    label.font_size = 52
    label.outline_size = 12
    label.pixel_size = 0.0085
    label.modulate = accent.lightened(0.55)
    label.outline_modulate = accent.darkened(0.78)
    label.position = Vector3(0.0, 4.6 * k + 0.7, 0.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.render_priority = 10
    label.outline_render_priority = 9
    label.visibility_range_end = 40.0
    gate.add_child(label)

static func _portal_gradient(colors: Array, offsets: Array) -> GradientTexture2D:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray(colors)
    gradient.offsets = PackedFloat32Array(offsets)
    var texture := GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.width = 128
    texture.height = 128
    return texture


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra ở quảng trường gần Eira: hiện ở Chương 1 (trước Hầm Hải Đăng) và sau hồi kết.
func _add_story_lyra(host: Node3D) -> void:
    if host.has_meta("capture_region"):
        return
    StoryCastScript.spawn_lyra(self, host, "r0_village", "Eira", Callable(),
        func(p: Vector2) -> bool: return _plaza_sdf(p) < -1.0)


# ---------- Village meta (Đợt C1): bảng Nâng Cấp Làng + Bến Thuyền Thám Hiểm ----------
## Bảng gỗ "Nâng Cấp Làng" ở bãi cỏ phía bắc quảng trường, giữa đường Bắc và chợ Bram (mở popup Nâng Cấp Làng).
## Bến Thuyền ở cổng Đông, phía nam đường ra Bờ Biển (mở popup Thám Hiểm). Hai chỗ đã dò trống: không chạm nhà,
## cây/bụi (nature.json), cột đèn, Rương Chung, cổng Rạn Nứt/Tháp, NPC.
## set_village_levels(levels): dải ruy-băng dưới bảng dài theo cấp từng công trình; Bến cấp ≥3 thêm thuyền thứ hai.
const VILLAGE_BOARD_AT := Vector3(3.3, 0.0, -6.6)
const VILLAGE_DOCK_AT := Vector3(28.5, 0.0, 6.5)
const VILLAGE_RIBBON_COLORS := {"forge": Color("#C8553D"), "garden": Color("#6E9E4B"), "lighthouse": Color("#E8B64C"), "dock": Color("#4F8FBF")}
var village_board: Node3D
var village_dock: Node3D
var _village_ribbons: Dictionary = {}
var _village_second_boat: Node3D
## Cấp làng gần nhất (set_village_levels) — áp vào bảng/bến khi chúng được dựng lười.
var _village_levels: Dictionary = {}

func _add_village_meta_spots(host: Node3D) -> void:
    village_board = _village_board(host)
    if Release.feature("expedition"):
        village_dock = _village_dock(host)

func _village_label(parent: Node3D, text: String, height: float) -> void:
    var label := Label3D.new()
    label.text = text
    NameTag.style(label, 25, CozyTheme.CREAM)
    label.position = Vector3(0.0, height, 0.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.render_priority = 10
    label.outline_render_priority = 9
    label.visibility_range_end = 30.0
    parent.add_child(label)

func _village_box(parent: Node3D, size: Vector3, at: Vector3, color: Color, yaw_deg: float = 0.0) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = at
    mesh.rotation_degrees.y = yaw_deg
    mesh.material_override = _material(color)
    parent.add_child(mesh)
    return mesh

func _village_board(host: Node3D) -> Node3D:
    var board := Node3D.new()
    board.name = "VillageUpgradeBoard"
    board.position = VILLAGE_BOARD_AT
    add_child(board)
    _box_collision(VILLAGE_BOARD_AT + Vector3(0.0, 1.2, 0.0), Vector3(2.4, 2.4, 0.4))
    npcs.append({"node": board, "prompt": "Nâng Cấp Làng", "action": Callable(host, "_village_open_upgrades")})
    _lazy_spot(board, _build_village_board_visuals)
    return board

## Phần nhìn của bảng Nâng Cấp Làng (cột, bảng, giấy, ruy-băng cấp, nhãn) — dựng lười khi tới gần.
func _build_village_board_visuals(board: Node3D) -> void:
    var wood := Color("#8A5A3B")
    for side: float in [-1.05, 1.05]:
        _village_box(board, Vector3(0.18, 2.5, 0.18), Vector3(side, 1.25, 0.0), wood.darkened(0.15))
    _village_box(board, Vector3(2.5, 1.3, 0.12), Vector3(0.0, 1.85, 0.0), wood)
    _village_box(board, Vector3(2.75, 0.14, 0.34), Vector3(0.0, 2.6, 0.0), wood.darkened(0.25))
    # Giấy dán trên bảng.
    var papers := [[Vector3(-0.68, 2.0, 0.07), Color("#F2E6C9")], [Vector3(-0.05, 1.82, 0.07), Color("#E9DDBF")],
        [Vector3(0.62, 2.02, 0.07), Color("#F5EBD3")]]
    for p: Array in papers:
        _village_box(board, Vector3(0.5, 0.62, 0.02), p[0], p[1])
    # Ruy-băng cấp công trình: 4 dải, mỗi cấp một đoạn.
    var i: int = 0
    for id: String in ["forge", "garden", "lighthouse", "dock"]:
        if id == "dock" and not Release.feature("expedition"):
            continue
        var ribbon := Node3D.new()
        ribbon.name = "Ribbon_" + id
        ribbon.position = Vector3(-0.78 + float(i) * 0.52, 1.16, 0.08)
        board.add_child(ribbon)
        _village_ribbons[id] = ribbon
        i += 1
    _village_label(board, "Nâng Cấp Làng", 3.75)
    set_village_levels(_village_levels)

func _village_dock(host: Node3D) -> Node3D:
    var dock := Node3D.new()
    dock.name = "ExpeditionDock"
    dock.position = VILLAGE_DOCK_AT
    dock.rotation_degrees.y = 90.0
    add_child(dock)
    # Phủ cả mặt ao (thuyền xoay 90°: trục z cục bộ = +x thế giới); mép tây/bắc/nam vẫn trong bán kính tương tác 4 m.
    _box_collision(VILLAGE_DOCK_AT + Vector3(0.75, 0.45, 0.0), Vector3(4.7, 0.9, 5.5))
    npcs.append({"node": dock, "prompt": "Bến Thuyền Thám Hiểm", "action": Callable(host, "_village_open_expedition")})
    _lazy_spot(dock, _build_village_dock_visuals)
    return dock

## Phần nhìn của Bến Thuyền (ao, cầu tàu, thuyền, biển gỗ, thùng, nhãn) — dựng lười khi tới gần.
func _build_village_dock_visuals(dock: Node3D) -> void:
    var plank := Color("#9C6B45")
    # fixC: ao nước nông nhỏ dưới thuyền để đọc ra là "bến" (không còn thuyền nằm trên cỏ khô).
    # Hai đĩa elip mỏng nâng nhẹ khỏi mặt đất (bờ cát y 0.025, nước y 0.05) → không z-fight với nền.
    _village_pond(dock, Vector3(0.0, 0.0, 0.75), Vector2(2.75, 2.35))
    # Cầu tàu gỗ hẹp ở mép ao + cọc ở bốn góc.
    _village_box(dock, Vector3(3.4, 0.16, 0.9), Vector3(0.0, 0.12, -1.45), plank)
    for x: float in [-1.6, 1.6]:
        for z: float in [-1.0, -1.9]:
            _village_box(dock, Vector3(0.18, 0.9, 0.18), Vector3(x, 0.45, z), plank.darkened(0.3))
    var boat_scene := load(HEX_EXTRA + "boat.gltf") as PackedScene
    if boat_scene != null:
        var boat: Node3D = boat_scene.instantiate()
        boat.name = "Boat"
        boat.scale = Vector3.ONE * 5.2
        boat.position = Vector3(0.0, 0.04, 0.2)
        boat.rotation_degrees.y = 90.0
        dock.add_child(boat)
        _village_second_boat = boat_scene.instantiate()
        _village_second_boat.name = "Boat2"
        _village_second_boat.scale = Vector3.ONE * 4.2
        _village_second_boat.position = Vector3(0.3, 0.03, 1.95)
        _village_second_boat.rotation_degrees.y = 80.0
        _village_second_boat.visible = int(_village_levels.get("dock", 1)) >= 3
        dock.add_child(_village_second_boat)
    var sign_scene := load(CUSTOM_ENV + "wooden_signpost.glb") as PackedScene
    if sign_scene != null:
        var sign_post: Node3D = sign_scene.instantiate()
        # fixC: đứng trên bờ, cạnh đầu cầu tàu (trước ở (-2.1, -1.0) đâm xuyên mạn thuyền lớn).
        sign_post.position = Vector3(-2.35, 0.0, -2.05)
        dock.add_child(sign_post)
    var crate_scene := load(FANTASY_PROPS + "Crate_Wooden.gltf") as PackedScene
    if crate_scene != null:
        var crate: Node3D = crate_scene.instantiate()
        crate.position = Vector3(1.25, 0.2, -1.5)
        crate.scale = Vector3.ONE * 0.7
        dock.add_child(crate)
    _village_label(dock, "Bến Thuyền Thám Hiểm", 2.6)

## Ao nông elip (bờ cát + mặt nước) cho Bến Thuyền; chỉ là hình trang trí, va chạm do _box_collision của bến lo.
func _village_pond(parent: Node3D, at: Vector3, radii: Vector2) -> void:
    for layer: Array in [[1.0 + 0.45 / radii.x, 0.025, Color("#C9B27A")], [1.0, 0.05, Color("#4E9FC4")]]:
        var disc := MeshInstance3D.new()
        disc.name = "DockPondBank" if float(layer[0]) > 1.0 else "DockPondWater"
        var cyl := CylinderMesh.new()
        cyl.top_radius = 1.0
        cyl.bottom_radius = 1.0
        cyl.height = 0.02
        cyl.radial_segments = 40
        cyl.rings = 1
        disc.mesh = cyl
        var k: float = float(layer[0])
        disc.scale = Vector3(radii.x * k, 1.0, radii.y * k)
        disc.position = at + Vector3(0.0, float(layer[1]), 0.0)
        disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var mat := StandardMaterial3D.new()
        mat.albedo_color = layer[2]
        mat.roughness = 0.9 if k > 1.0 else 0.12
        mat.metallic_specular = 0.2 if k > 1.0 else 0.7
        disc.material_override = mat
        parent.add_child(disc)

## Cập nhật trang trí theo cấp: {"forge": 1..5, ...}. Thiếu khóa → cấp 1.
func set_village_levels(levels: Dictionary) -> void:
    _village_levels = levels.duplicate()  # nhớ cấp cho bảng/bến chưa dựng (dựng lười)
    for id: String in _village_ribbons:
        var ribbon: Node3D = _village_ribbons[id]
        if not is_instance_valid(ribbon):
            continue
        for child: Node in ribbon.get_children():
            child.queue_free()
        var lv: int = clampi(int(levels.get(id, 1)), 1, 5)
        var color: Color = VILLAGE_RIBBON_COLORS.get(id, Color.WHITE)
        for k: int in lv:
            _village_box(ribbon, Vector3(0.34, 0.15, 0.03), Vector3(0.0, -0.18 * float(k), 0.0), color.lightened(0.06 * float(k)))
    if is_instance_valid(_village_second_boat):
        _village_second_boat.visible = int(levels.get("dock", 1)) >= 3


# ---------- Đợt D (ram): dựng lười các điểm Đợt B/C ở Làng ----------
## Cổng Rạn Nứt/Tháp, cột Đấu Bóng Ma, bảng Nâng Cấp Làng, Bến Thuyền, Rương Chung: lúc boot chỉ tạo nút gốc
## (tên + vị trí), va chạm và mục tương tác trong npcs; mô hình/vật liệu/nhãn/đèn dựng khi người chơi tới trong
## LAZY_SPOT_RADIUS (update_life, mỗi khung tối đa một điểm). Dựng xong trông y như trước.
## Tool/test cần phần nhìn ngay: ensure_lazy_spots_built().
const GhostArenaPostScript := preload("res://prototype/net/ghost_arena_post.gd")
const LAZY_SPOT_RADIUS := 45.0
## [{node, build: Callable(node)}] chưa dựng.
var _lazy_spots: Array[Dictionary] = []

func _lazy_spot(node: Node3D, build_visuals: Callable) -> void:
    if node != null:
        _lazy_spots.append({"node": node, "build": build_visuals})

func _update_lazy_spots(viewer: Vector3) -> void:
    if _lazy_spots.is_empty():
        return
    var r2: float = LAZY_SPOT_RADIUS * LAZY_SPOT_RADIUS
    for i: int in _lazy_spots.size():
        var node: Variant = _lazy_spots[i]["node"]
        if not is_instance_valid(node):
            _lazy_spots.remove_at(i)
            return
        var d: Vector3 = (node as Node3D).global_position - viewer
        if d.x * d.x + d.z * d.z <= r2:
            _build_lazy_spot(i)
            return  # mỗi khung một điểm, không giật dồn

func _build_lazy_spot(index: int) -> void:
    var entry: Dictionary = _lazy_spots[index]
    _lazy_spots.remove_at(index)
    var node: Variant = entry["node"]
    if is_instance_valid(node):
        (entry["build"] as Callable).call(node)

## Dựng ngay phần nhìn của một điểm (vd. Rương Chung trước khi mở nắp). Idempotent.
func ensure_lazy_spot_built(node: Node3D) -> void:
    for i: int in _lazy_spots.size():
        if _lazy_spots[i]["node"] == node:
            _build_lazy_spot(i)
            return

## Cho tool/test/ảnh chụp: dựng hết các điểm còn chờ.
func ensure_lazy_spots_built() -> void:
    while not _lazy_spots.is_empty():
        _build_lazy_spot(0)

func lazy_spots_pending() -> int:
    return _lazy_spots.size()
