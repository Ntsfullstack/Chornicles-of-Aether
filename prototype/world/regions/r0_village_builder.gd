extends "res://prototype/world/regions/region_builder.gd"

const HEX := "res://assets/kaykit/hexagon/"
const K := "res://assets/kaykit/"
const HEX_SCALE := 4.5
const VILLAGE_PLAZA := Rect2(-13.0, -2.5, 18.0, 15.0)
const VILLAGE_ROAD_HALF := 6.0

var village_map: MapAreaScript
var fade_occluders: Array[Node3D] = []
var npcs: Array[Dictionary] = []
var _world_data: WorldData

func build(host: Node3D) -> void:
    host.add_child(self)
    village_map = host.village_map
    _world_data = host.world_data
    _add_ground()
    # Viền rừng (cây lớn) quanh bản đồ.
    for pos in [Vector3(-20.0, 0.0, -16.0), Vector3(24.0, 0.0, -17.0), Vector3(21.0, 0.0, 12.0), Vector3(-20.0, 0.0, 20.0), Vector3(10.0, 0.0, 24.0), Vector3(-25.0, 0.0, 2.0), Vector3(25.0, 0.0, -2.0), Vector3(-26.0, 0.0, -25.0), Vector3(-13.0, 0.0, -27.0), Vector3(26.0, 0.0, -25.0), Vector3(-26.0, 0.0, 25.0), Vector3(-13.0, 0.0, 27.0), Vector3(0.0, 0.0, 28.0), Vector3(13.0, 0.0, 28.0), Vector3(26.0, 0.0, 25.0), Vector3(-27.0, 0.0, -10.0), Vector3(27.0, 0.0, 10.0)]:
        _add_tree(pos)
    for pos in [Vector3(12.0, 0.0, 22.0), Vector3(18.0, 0.0, -7.0), Vector3(-17.0, 0.0, -7.0), Vector3(8.0, 0.0, -9.0), Vector3(-5.0, 0.0, -18.0), Vector3(-22.0, 0.0, 9.0)]:
        _add_rock(pos)
    _build_village()
    _build_graveyard()
    _decorate_village_extras()
    _build_north_gate()
    _build_boundary()
    _add_npcs(host)
    _add_grass_bushes()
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
    material.set_shader_parameter("square_rect", Vector4(
        VILLAGE_PLAZA.position.x, VILLAGE_PLAZA.position.y, VILLAGE_PLAZA.end.x, VILLAGE_PLAZA.end.y))
    mesh.material_override = material
    body.add_child(mesh)
    var road := Rect2(-VILLAGE_ROAD_HALF, village_map.bounds.position.y, VILLAGE_ROAD_HALF * 2, village_map.bounds.size.y)
    village_map.features.append({"area": road, "color": Color("#A17654")})
    village_map.features.append({"area": VILLAGE_PLAZA, "color": Color("#BCAD92")})
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    collision.shape = shape
    body.add_child(collision)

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

func _build_village() -> void:
    var R := HEX + "buildings/red/"
    # Cửa nhà hướng ra đường/quảng trường. Model gốc quay cửa về +Z; xoay 90° là cửa về +X.
    _add_building(R + "building_blacksmith_red.gltf", Vector3(-19.5, 0.0, 4.0), 90.0)
    _add_building(R + "building_home_A_red.gltf", Vector3(-18.5, 0.0, 14.5), 90.0)
    _add_building(R + "building_tavern_red.gltf", Vector3(13.5, 0.0, 6.0), -90.0)
    _add_building(R + "building_home_B_red.gltf", Vector3(12.5, 0.0, 16.5), -90.0)
    _add_building(R + "building_market_red.gltf", Vector3(12.8, 0.0, -1.2), -90.0)
    _add_building(R + "building_well_red.gltf", Vector3(-10.5, 0.0, 10.0), 0.0)
    _add_building(R + "building_windmill_red.gltf", Vector3(-19.0, 0.0, -13.0), 30.0)
    # Đạo cụ quanh nhà.
    var P := HEX + "decoration/props/"
    for item in [
        ["barrel.gltf", Vector3(-16.2, 0.0, 1.2), 0.0], ["barrel.gltf", Vector3(-16.0, 0.0, 2.3), 40.0],
        ["weaponrack.gltf", Vector3(-15.8, 0.0, 6.6), 90.0], ["crate_A_big.gltf", Vector3(16.8, 0.0, 2.0), 15.0],
        ["crate_B_small.gltf", Vector3(17.4, 0.0, 3.0), 0.0], ["sack.gltf", Vector3(9.8, 0.0, 9.6), 30.0],
        ["wheelbarrow.gltf", Vector3(9.4, 0.0, -9.5), -20.0], ["resource_lumber.gltf", Vector3(-15.5, 0.0, 17.5), 90.0],
        ["bucket_water.gltf", Vector3(-8.4, 0.0, 11.4), 0.0], ["tent.gltf", Vector3(-11.0, 0.0, -9.5), 30.0],
        ["crate_long_A.gltf", Vector3(8.4, 0.0, -6.5), 90.0],
    ]:
        _add_env(P + item[0], item[1], item[2], HEX_SCALE, false)
    for pos in [Vector3(-7.4, 0.0, -2.4), Vector3(4.6, 0.0, -2.4), Vector3(-12.6, 0.0, 12.4)]:
        _add_env(P + "flag_red.gltf", pos, 90.0, 8.0, false)
    # Hàng rào gỗ hai bên đường phía nam làng.
    _add_fence_line(Vector3(-7.2, 0.0, 14.0), Vector3(-7.2, 0.0, 25.0))
    _add_fence_line(Vector3(7.2, 0.0, 14.0), Vector3(7.2, 0.0, 25.0))
    # Đồi núi làm nền phía xa (ngoài vùng chơi).
    var N := HEX + "decoration/nature/"
    for item in [["hills_A_trees.gltf", Vector3(-44.0, 0.0, 13.0), 10.0], ["hills_B_trees.gltf", Vector3(44.0, 0.0, 11.0), 10.0]]:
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
        _add_env(H + item[0], item[1], 0.0, 1.0, false)
    _add_env(H + "crypt.gltf", Vector3(15.0, 0.0, -27.5), 0.0, 0.8, true)
    _add_env(H + "tree_dead_large.gltf", Vector3(10.5, 0.0, -13.5), 40.0, 1.2, false)
    _add_env(H + "tree_dead_medium.gltf", Vector3(20.0, 0.0, -22.0), -20.0, 1.2, false)
    for item in [["lantern_standing.gltf", Vector3(13.0, 0, -11.2)], ["lantern_standing.gltf", Vector3(17.0, 0, -11.2)], ["skull_candle.gltf", Vector3(12.6, 0, -18.4)], ["candle_triple.gltf", Vector3(17.4, 0, -18.4)], ["bone_A.gltf", Vector3(14.2, 0, -16.5)], ["bone_B.gltf", Vector3(16.3, 0, -15.6)], ["ribcage.gltf", Vector3(19.8, 0, -14.0)], ["skull.gltf", Vector3(10.2, 0, -18.8)], ["shrine_candles.gltf", Vector3(15.0, 0, -22.3)]]:
        _add_env(H + item[0], item[1], fmod(item[1].x * 41.0, 360.0), 1.0, false)

func _decorate_village_extras() -> void:
    var T := K + "tools/models/"
    var W := K + "weapons/models/"
    var F := K + "furniture/models/"
    var RS := K + "resources/models/"
    # Lò rèn: đe, đá mài, bàn bày vũ khí, đống thỏi sắt.
    _add_env(T + "anvil.gltf", Vector3(-15.6, 0.0, 4.2), 90.0, 1.0, false)
    _add_env(T + "hammer.gltf", Vector3(-15.6, 0.82, 4.0), 20.0, 1.0, false)
    _add_env(T + "grindstone.gltf", Vector3(-16.4, 0.0, 9.0), 0.0, 0.8, false)
    _add_env(RS + "Iron_Bars_Stack_Medium.gltf", Vector3(-17.4, 0.0, 0.0), 15.0, 1.0, false)
    _add_env(F + "table_medium.gltf", Vector3(-14.8, 0.0, 11.6), 0.0, 0.8, false)
    var sword := _add_env(W + "sword_B.gltf", Vector3(-15.1, 0.95, 11.6), 0.0, 0.7, false)
    if sword != null:
        sword.rotation_degrees = Vector3(90.0, 30.0, 0.0)
    var shield := _add_env(W + "shield_A.gltf", Vector3(-14.3, 1.05, 11.4), 0.0, 0.7, false)
    if shield != null:
        shield.rotation_degrees = Vector3(80.0, -20.0, 0.0)
    # Quán rượu: bàn ghế ngoài trời.
    _add_env(F + "table_medium.gltf", Vector3(8.4, 0.0, 7.2), 0.0, 0.8, false)
    for c in [[Vector3(8.4, 0.0, 5.9), 0.0], [Vector3(8.4, 0.0, 8.5), 180.0], [Vector3(7.1, 0.0, 7.2), 90.0]]:
        _add_env(F + "chair_A_wood.gltf", c[0], c[1], 0.9, false)
    _add_env(K + "halloween/models/bench.gltf", Vector3(-1.0, 0.0, -1.0), 0.0, 1.0, false)
    # Nguyên liệu.
    _add_env(RS + "Wood_Log_Stack.gltf", Vector3(-15.2, 0.0, 19.4), 90.0, 1.1, false)
    _add_env(RS + "Stone_Bricks_Stack_Large.gltf", Vector3(20.5, 0.0, -9.0), 0.0, 1.0, false)
    _add_env(RS + "Textiles_Stack_Large_Colored.gltf", Vector3(9.0, 0.0, 2.2), 30.0, 1.0, false)
    # Đèn lồng treo cột dọc đường vào làng.
    for pos in [Vector3(-6.9, 0.0, 13.0), Vector3(6.9, 0.0, 13.0), Vector3(-6.9, 0.0, -3.4), Vector3(6.9, 0.0, -3.4)]:
        _add_env(K + "halloween/models/post_lantern.gltf", pos, 0.0, 1.0, false)

func _add_piece_line(path: String, from: Vector3, to: Vector3, piece_len: float, scale_value: float) -> void:
    var dir := to - from
    var count := maxi(1, int(round(dir.length() / (piece_len * scale_value))))
    var yaw := rad_to_deg(atan2(-dir.z, dir.x))
    for i in count:
        _add_env(path, from + dir * ((float(i) + 0.5) / float(count)), yaw, scale_value, false)

func _add_env(path: String, position: Vector3, rotation_deg: float, scale_value: float, collide: bool) -> Node3D:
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
    var filename := path.get_file().to_lower()
    if filename.begins_with("building_") or filename.begins_with("crypt"):
        _add_map_footprint(village_map, instance,
            Color("#618080") if filename.contains("well") else Color("#9E6449"), filename.contains("well"))
    elif filename.begins_with("tree"):
        _add_map_footprint(village_map, instance, Color("#425942"), true)
    elif filename.begins_with("rock"):
        _add_map_footprint(village_map, instance, Color("#817464"), true)
    elif filename.begins_with("fence") or filename == "arch_gate.gltf":
        _add_map_footprint(village_map, instance, Color("#725740"))
    elif filename.begins_with("grave"):
        _add_map_footprint(village_map, instance, Color("#817464"))
    if collide:
        var box := _local_aabb(instance)
        var body := StaticBody3D.new()
        body.position = position
        body.rotation_degrees.y = rotation_deg
        add_child(body)
        var shape := BoxShape3D.new()
        shape.size = box.size * scale_value * Vector3(0.9, 1.0, 0.9)
        var cs := CollisionShape3D.new()
        cs.shape = shape
        cs.position = (box.position + box.size * 0.5) * scale_value
        body.add_child(cs)
    return instance

func _add_building(path: String, position: Vector3, rotation_deg: float) -> Node3D:
    return _add_env(path, position, rotation_deg, HEX_SCALE, true)

func _add_fence_line(from: Vector3, to: Vector3) -> void:
    const FENCE_SCALE := 3.0
    const PIECE_LEN := 1.15 * FENCE_SCALE
    var dir := (to - from)
    var count := maxi(1, int(round(dir.length() / PIECE_LEN)))
    var yaw := atan2(dir.x, dir.z)  # mảnh rào gốc chạy dọc trục Z
    for i in count:
        var center := from + dir * ((float(i) + 0.5) / float(count))
        var basis := Basis(Vector3.UP, yaw)
        var offset := basis * (Vector3(-1.0, 0.0, 0.0) * FENCE_SCALE)
        _add_env(HEX + "buildings/neutral/fence_wood_straight.gltf", center - offset, rad_to_deg(yaw), FENCE_SCALE, false)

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

func _add_rock(position: Vector3) -> void:
    _add_env("res://assets/kaykit/forest/models/Rock_1_D_Color1.gltf", position, fmod(position.x * 53.0, 360.0), 1.5, false)

func _build_north_gate() -> void:
    var at := _world_data.poi_position("village_north")
    for side in [-1.0, 1.0]:
        _add_env(K + "halloween/models/post_lantern.gltf", at + Vector3(side * 6.8, 0, 1),
            0.0, 1.65, false)
        _add_fence_line(at + Vector3(side * 7.4, 0, 0), at + Vector3(side * 14.4, 0, 0))

func _build_boundary() -> void:
    var rock := K + "forest/models/Rock_1_D_Color1.gltf"
    for side in [-1.0, 1.0]:
        _boundary_collision(Vector3(side * 35, 1.7, 0), Vector3(2, 6, 70))
        _boundary_collision(Vector3(side * 22.0, 1.7, -35), Vector3(26, 6, 2))
        for i in 9:
            var along := (i - 4) * 7.7
            _add_env(rock, Vector3(side * 34, -0.36, along), i * 32.0, 3.5, false)
        for i in 4:
            _add_env(rock, Vector3(side * (11 + i * 7.0), -0.36, -35), i * 38.0, 3.8, false)
    _boundary_collision(Vector3(0, 1.7, 35), Vector3(70, 6, 2))
    for i in 10:
        _add_env(rock, Vector3((i - 4.5) * 7, -0.36, 34), i * 37.0, 3.5, false)

func _boundary_collision(at: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = at
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)

func _add_npcs(host: Node3D) -> void:
    _spawn_npc(NPC_EIRA, "npc_eira", 0.0, "Người giữ cổng", "Nói chuyện", Callable(host, "_open_dialogue"))
    _spawn_npc(NPC_BRAM, "npc_bram", -90.0, "Thương nhân", "Mua bán",
        func(): host._talk_to_quest_npc("Bram", func(): host._open_shop("shop")))
    _spawn_npc(NPC_HAGAN, "npc_hagan", 90.0, "Thợ rèn", "Rèn đồ",
        func(): host._talk_to_quest_npc("Hagan", func(): host._open_shop("forge")))

## NPC dùng model riêng (gói KayKit EXTRA), không trùng 5 class người chơi:
## [model, texture thay thế]. Eira = Druid (người giữ cổng rừng), Bram = Engineer (thương nhân lưu động),
## Hagan = Barbarian_Large (thợ rèn to xác, rig Large).
const NPC_EIRA := ["res://assets/kaykit/adventurers_extra/Druid.glb", ""]
const NPC_BRAM := ["res://assets/kaykit/adventurers_extra/Engineer.glb", "res://assets/kaykit/adventurers_extra/engineer_texture_alt_A.png"]
const NPC_HAGAN := ["res://assets/kaykit/adventurers_extra/Barbarian_Large.glb", ""]

func _spawn_npc(model: Array, poi_id: String, yaw_deg: float, title: String, prompt: String, action: Callable) -> void:
    var position := _world_data.poi_position(poi_id)
    var npc_name := str(_world_data.poi(poi_id)["name"])
    var npc: KayKitCharacter = KayKitCharacter.new()
    npc.name = "NPC_" + npc_name
    npc.position = position
    npc.rotation_degrees.y = yaw_deg
    add_child(npc)
    npc.configure(str(model[0]), str(model[1]))
    npc.play("Idle_B")
    var label := Label3D.new()
    label.text = "%s\n%s" % [npc_name, title]
    label.position = position + Vector3.UP * 2.8
    label.modulate = Color("#F2E6C9")
    label.outline_modulate = Color(0.05, 0.05, 0.1)
    label.outline_size = 8
    label.font_size = 26
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)
    var marker := Label3D.new()
    marker.name = "QuestMarker"
    marker.text = "!"
    marker.modulate = CozyTheme.AMBER
    marker.font_size = 44
    marker.outline_size = 8
    marker.position = position + Vector3.UP * 3.9
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(marker)
    npcs.append({"node": npc, "home_yaw": npc.rotation.y, "prompt": prompt, "action": action, "quest_marker": marker, "npc_name": npc_name})

func _add_grass_bushes() -> void:
    var multimesh_instance := MultiMeshInstance3D.new()
    multimesh_instance.name = "Bụi cỏ"
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.instance_count = 140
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
    add_child(multimesh_instance)

    for data in [["res://assets/kaykit/forest/models/Bush_1_A_Color1.gltf", Vector3(-11.0, 0.0, 16.0)], ["res://assets/kaykit/forest/models/Bush_3_C_Color1.gltf", Vector3(11.0, 0.0, 18.0)], ["res://assets/kaykit/forest/models/Bush_4_F_Color1.gltf", Vector3(-17.0, 0.0, 12.0)]]:
        _add_model(data[0], data[1], Vector3.ONE * 1.2)

func _is_path_or_square(position: Vector3, margin: float = 0.0) -> bool:
    return absf(position.x) <= VILLAGE_ROAD_HALF + 0.5 + margin or VILLAGE_PLAZA.grow(margin).has_point(Vector2(position.x, position.z))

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
