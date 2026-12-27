extends "res://prototype/world/regions/region_builder.gd"
## Quần Đảo Hải Tặc (R5): địa hình chunk (nước sâu = vách vô hình), cảng Gió Muối, Đảo Dừa Gãy,
## Pháo Đài Đầu Lâu, Vịnh Xác Tàu. Mặt biển dùng chung tấm nước của R2.

const NameTag := preload("res://prototype/world/name_tag.gd")
const Layout := preload("res://prototype/world/regions/r5_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/island_ground.gdshader")
const PIRATE := "res://assets/quaternius/pirate/"
const PROPS := "res://assets/quaternius/fantasy_props/"
const ISLES_ENV := "res://assets/custom/environment/isles/"
const VEGETATION: Shader = preload("res://world/shared/vegetation.gdshader")
const VFX := preload("res://prototype/vfx.gd")

var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _custom_mat: ShaderMaterial
var _custom_occlude_mat: ShaderMaterial
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
## Mảnh Hải Đồ (chương 5): id → node nhặt.
var charts: Dictionary[String, Node3D] = {}
var _shrines: Dictionary[String, Vector3] = {}
var _swaying: Array[Node3D] = []
var _time: float = 0.0
## Lướt Thuỷ: vách nước sâu (độ cao DEEP_WALL trong heightmap) hạ xuống ngang mặt nước.
var water_walk: bool = false
var _walk_shapes: Dictionary = {}


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    streamer.name = "IslesStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _build_port(host, capture)
    _build_sandbar_bridges()
    _build_palm_isle()
    _build_skull_fort()
    _build_wreck_lagoon()
    _build_shrines(host, capture)
    _build_chests(host, capture)
    _build_charts(host, capture)
    _build_star_gate(host, capture)
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    _build_edge_walls()
    if capture:
        streamer.load_all()


func _process(delta: float) -> void:
    if not visible:
        return
    _time += delta
    # Tàu neo bập bềnh theo sóng.
    for i in _swaying.size():
        var ship: Node3D = _swaying[i]
        ship.rotation.z = sin(_time * 0.9 + float(i)) * 0.035
        ship.position.y = ship.get_meta("base_y", 0.0) + sin(_time * 1.1 + float(i) * 1.7) * 0.08


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "IslesChunk_%d_%d" % [coord.x, coord.y]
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
    shape.shape = _walk_shape(hm) if water_walk else hm
    shape.set_meta("base_shape", hm)
    shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk


func set_water_walk(enabled: bool) -> void:
    water_walk = enabled
    for shape: Node in streamer.find_children("*", "CollisionShape3D", true, false):
        var base: HeightMapShape3D = shape.get_meta("base_shape", null)
        if base != null:
            (shape as CollisionShape3D).shape = _walk_shape(base) if enabled else base


func _walk_shape(base: HeightMapShape3D) -> HeightMapShape3D:
    if _walk_shapes.has(base):
        return _walk_shapes[base]
    var flat := base.duplicate() as HeightMapShape3D
    var heights: PackedFloat32Array = flat.map_data
    for i: int in heights.size():
        if is_equal_approx(heights[i], Layout.DEEP_WALL):
            heights[i] = Layout.WATER_Y + 0.02
    flat.map_data = heights
    _walk_shapes[base] = flat
    return flat


func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, maxf(Layout.height(at), Layout.WATER_Y - 0.4), at.y)


func _poi2(id: String) -> Vector2:
    var p: Vector3 = _world.poi_position(id)
    return Vector2(p.x, p.z)


func _prop(node_name: String, path: String, at: Vector3, yaw: float, scale_value: float, range_end: float = 70.0) -> Node3D:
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
        g.visibility_range_end = range_end
    return node


func _custom_toon_material(occlude: bool) -> ShaderMaterial:
    if occlude and _custom_occlude_mat != null:
        return _custom_occlude_mat
    if not occlude and _custom_mat != null:
        return _custom_mat
    var mat := ShaderMaterial.new()
    mat.shader = VEGETATION
    mat.set_shader_parameter("wind", 0.0)
    mat.set_shader_parameter("occlude", occlude)
    mat.set_shader_parameter("use_vertex_color", true)
    mat.set_shader_parameter("sun_wrap", 0.35)
    mat.set_shader_parameter("color", Color.WHITE)
    mat.set_shader_parameter("textured", false)
    if occlude:
        _custom_occlude_mat = mat
    else:
        _custom_mat = mat
    return mat


## Asset Blender riêng cho R5 (tools/blender/make_isles_assets.py); trả null nếu thiếu file để tự lùi về asset cũ.
func _custom_prop(node_name: String, file: String, at: Vector3, yaw: float, scale_value: float = 1.0,
        range_end: float = 150.0, occlude: bool = false) -> Node3D:
    var node := _prop(node_name, ISLES_ENV + file, at, yaw, scale_value, range_end)
    if node == null:
        return null
    var mat := _custom_toon_material(occlude)
    for mesh_node: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
        mesh_node.material_override = mat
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


func _campfire(node_name: String, at2: Vector2) -> void:
    var at: Vector3 = _grounded(at2)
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
    light.light_energy = 1.3
    light.omni_range = 7.0
    light.position = at + Vector3.UP * 1.0
    add_child(light)
    for i in 6:
        var a: float = TAU * float(i) / 6.0
        _prop(node_name + "Stone%d" % i, PIRATE + "Environment_Rock_%d.gltf" % (1 + i % 5), at + Vector3(cos(a), 0, sin(a)) * 0.75, a, 0.5, 40.0)


func _ship(node_name: String, path: String, at: Vector3, yaw: float, scale_value: float, sway: bool, tilt: Vector3 = Vector3.ZERO) -> Node3D:
    var ship := _prop(node_name, path, at, yaw, scale_value, 180.0)
    if ship == null:
        return null
    ship.rotation += tilt
    if sway:
        ship.set_meta("base_y", at.y)
        _swaying.append(ship)
    return ship


# --- 1. Cảng Gió Muối: cầu tàu, nhà gỗ trên sàn cọc, xưởng đóng tàu, tàu đò --------------------
func _build_port(host: Node3D, capture: bool) -> void:
    var dock_y: float = 0.55
    # Cầu tàu chạy từ bờ ra biển phía tây (trên doi cát nông).
    if _custom_prop("PortPier", "isles_port_pier.glb", Vector3(227.5, dock_y, 40.0), 0.0, 1.0, 165.0) == null:
        for i in 6:
            var x: float = 233.0 - float(i) * 2.2
            _prop("PortDock_%d" % i, PIRATE + "Environment_Dock.gltf", Vector3(x, dock_y, 40.0), PI * 0.5, 1.0, 90.0)
        for z in [37.6, 42.4]:
            for i in 3:
                _prop("PortDockPole_%d_%d" % [i, int(z)], PIRATE + "Environment_Dock_Pole.gltf", Vector3(232.0 - float(i) * 4.4, -0.6, z), 0.0, 1.0)
    _collider("PortDeck", _box(Vector3(14.0, 0.4, 4.2)), Vector3(227.5, dock_y - 0.05, 40.0))
    _ship("FerryShip", PIRATE + "Ship_Small.gltf", Vector3(222.0, -0.3, 45.5), PI * 0.5, 1.7, true)
    _collider("FerryHull", _box(Vector3(6.2, 3.0, 8.8)), Vector3(222.0, 1.0, 45.5))
    var ferry_marker := Node3D.new()
    ferry_marker.name = "FerryBoard"
    ferry_marker.position = Vector3(_poi2("isles_ferry").x, dock_y + 0.2, _poi2("isles_ferry").y)
    add_child(ferry_marker)
    _label(ferry_marker, "Thuyền về Bến Hải Phong", 2.2, 26).visibility_range_end = 26.0
    if not capture:
        npcs.append({"node": ferry_marker, "prompt": "Lên thuyền về Bến Hải Phong", "action": Callable(host, "_take_ferry").bind("to_coast")})
    # Làng cảng: nhà quản cảng, nhà sàn gỗ hắc ín, nhà đóng tàu thấp (tránh che camera +X+Z, né NPC/rương/pha lê).
    # [tên, custom_glb, vị trí mới, hướng mới, va chạm mới, fallback_gltf, vị trí cũ, hướng cũ, tỉ lệ cũ, va chạm cũ]
    var houses: Array[Array] = [
        ["PortHouse1", "isles_harbour_office.glb", Vector2(244.5, 28.0), 0.22, Vector3(5.6, 5.2, 5.4),
            "Environment_House1.gltf", Vector2(245, 28), 0.3, 0.7, Vector3(9.0, 4.8, 3.0)],
        ["PortHouse2", "isles_stilt_house_a.glb", Vector2(255.5, 26.8), -0.35, Vector3(5.2, 4.8, 5.2),
            "Environment_House2.gltf", Vector2(259, 31), -0.5, 0.7, Vector3(2.6, 6.6, 2.5)],
        ["PortHouse3", "isles_stilt_house_b.glb", Vector2(248.3, 54.0), PI + 0.15, Vector3(5.8, 4.2, 4.2),
            "Environment_House3.gltf", Vector2(251, 53), PI + 0.2, 0.7, Vector3(5.8, 7.4, 2.6)],
        ["PortSawmill", "isles_stilt_house_b.glb", Vector2(265.5, 42.5), -1.35, Vector3(5.8, 4.2, 4.2),
            "Environment_Sawmill.gltf", Vector2(263, 46), -1.3, 2.0, Vector3(3.8, 1.2, 3.8)],
    ]
    for h: Array in houses:
        var custom_at: Vector3 = _grounded(h[2])
        if _custom_prop(str(h[0]), str(h[1]), custom_at, float(h[3]), 1.0, 165.0, true) != null:
            var csize: Vector3 = h[4]
            _collider(str(h[0]) + "Body", _box(csize), custom_at + Vector3.UP * csize.y * 0.5, float(h[3]))
        else:
            var old_at: Vector3 = _grounded(h[6])
            var osize: Vector3 = h[9]
            _prop(str(h[0]), PIRATE + str(h[5]), old_at, float(h[7]), float(h[8]), 120.0)
            _collider(str(h[0]) + "Body", _box(osize), old_at + Vector3.UP * osize.y * 0.5, float(h[7]))
    var crates: Array[Array] = [
        ["Prop_Barrel.gltf", Vector2(236, 37)], ["Prop_Barrel.gltf", Vector2(236.8, 38.2)], ["Prop_Bucket_Fishes.gltf", Vector2(237, 43)],
        ["Prop_Anchor.gltf", Vector2(240, 44.5)], ["Prop_Cannon.gltf", Vector2(239, 31)], ["Prop_Barrel.gltf", Vector2(255, 36)],
        ["Prop_Chest_Gold.gltf", Vector2(253, 34)], ["Prop_Bottle_1.gltf", Vector2(247, 41)],
    ]
    for i in crates.size():
        var c: Array = crates[i]
        _prop("PortProp_%d" % i, PIRATE + str(c[0]), _grounded(c[1]), float(i) * 0.9, 1.0, 50.0)
    _campfire("PortFire", Vector2(250, 44))
    for p: Vector2 in [Vector2(238, 50), Vector2(262, 24), Vector2(266, 38), Vector2(244, 58), Vector2(236, 30)]:
        _prop("PortPalm_%d" % int(p.x + p.y), PIRATE + "Environment_PalmTree_%d.gltf" % (1 + int(p.x) % 3), _grounded(p), p.y, 2.2, 120.0)


## Cầu treo dây thừng bắc qua phần ngập nước giữa 4 doi cát nối đảo.
func _build_sandbar_bridges() -> void:
    if not ResourceLoader.exists(ISLES_ENV + "isles_rope_bridge.glb"):
        return
    for i in range(1, Layout.BARS.size()):
        var a: Vector2 = Layout.BARS[i][0]
        var b: Vector2 = Layout.BARS[i][1]
        var mid: Vector2 = (a + b) * 0.5
        var dir: Vector2 = b - a
        var yaw: float = atan2(-dir.y, dir.x)
        var at := Vector3(mid.x, -0.02, mid.y)
        _custom_prop("RopeBridge_%d" % i, "isles_rope_bridge.glb", at, yaw, 1.0, 165.0, false)
        _bridge_deck_collider("RopeBridgeDeck_%d" % i, at, yaw)


func _bridge_deck_collider(node_name: String, at: Vector3, yaw: float) -> void:
    var faces := PackedVector3Array()
    var half_w: float = 1.18
    var xs: Array[float] = [-5.8, -4.8, -3.2, -1.6, 0.0, 1.6, 3.2, 4.8, 5.8]
    for k in xs.size() - 1:
        var x0: float = xs[k]
        var x1: float = xs[k + 1]
        var y0: float = -0.35 if absf(x0) > 4.9 else (0.14 + 0.32 * (1.0 - minf(1.0, pow(x0 / 4.8, 2.0))))
        var y1: float = -0.35 if absf(x1) > 4.9 else (0.14 + 0.32 * (1.0 - minf(1.0, pow(x1 / 4.8, 2.0))))
        var p0 := Vector3(x0, y0, -half_w)
        var p1 := Vector3(x1, y1, -half_w)
        var p2 := Vector3(x1, y1, half_w)
        var p3 := Vector3(x0, y0, half_w)
        faces.append_array([p0, p1, p2, p0, p2, p3])
    var shape := ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    _collider(node_name, shape, at, yaw)


# --- 2. Đảo Dừa Gãy: rừng dừa, lều lá dừa, trại hải tặc ----------------------------------------
func _build_palm_isle() -> void:
    var center: Vector2 = Layout.PALM
    var hut_pos := Vector2(302.5, 64.5)
    var rng := RandomNumberGenerator.new()
    rng.seed = 5051
    var placed: int = 0
    for _i in 70:
        var p: Vector2 = center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 19.0)
        if Layout.height(p) < 0.6 or Layout.path_distance(p) < 4.5 or p.distance_to(Vector2(308, 70)) < 7.0 or p.distance_to(Vector2(300, 82)) < 10.0 or p.distance_to(Vector2(314, 68)) < 10.0 or p.distance_to(hut_pos) < 6.0:
            continue
        _prop("Palm_%d" % placed, PIRATE + "Environment_PalmTree_%d.gltf" % rng.randi_range(1, 3), _grounded(p), rng.randf() * TAU, rng.randf_range(1.8, 2.4), 110.0)
        _collider("PalmTrunk_%d" % placed, _cylinder(0.35, 4.0), _grounded(p) + Vector3.UP * 2.0)
        placed += 1
        if placed >= 11:
            break
    # Lều lá dừa trại hải tặc phía bắc đống lửa (không chắn camera +X+Z, né rương & lối đi).
    var hut_at: Vector3 = _grounded(hut_pos)
    if _custom_prop("PalmBeachHut", "isles_beach_hut.glb", hut_at, 0.55, 1.0, 165.0, true) != null:
        _collider("PalmBeachHutBody", _box(Vector3(4.8, 4.2, 4.2)), hut_at + Vector3.UP * 2.1, 0.55)
    # Trại hải tặc: lửa, thùng, đại bác hướng biển, xương cá voi.
    _campfire("PalmCampFire", Vector2(308, 70))
    _prop("PalmBones", PIRATE + "Environment_LargeBones.gltf", _grounded(Vector2(294, 88)), 0.6, 1.4, 90.0)
    _prop("PalmCannon", PIRATE + "Prop_Cannon.gltf", _grounded(Vector2(320, 84)), -0.9, 1.0)
    _prop("PalmBarrels", PIRATE + "Prop_Barrel.gltf", _grounded(Vector2(311, 72)), 0.3, 1.0)
    _prop("PalmBomb", PIRATE + "Prop_Bomb.gltf", _grounded(Vector2(312, 73)), 0.0, 1.0)


# --- 3. Pháo Đài Đầu Lâu: thành đá mặt đầu lâu, tường pháo đài, đá biển, đại bác ---------------
func _build_skull_fort() -> void:
    var center: Vector2 = Layout.SKULL
    var fort_pos: Vector2 = Vector2(307.5, -14.0)
    var fort_at: Vector3 = _grounded(fort_pos)
    var has_custom_fort: bool = _custom_prop("SkullFortress", "isles_skull_fortress.glb", fort_at, -0.35, 1.0, 180.0, true) != null
    if has_custom_fort:
        _collider("SkullFortressBody", _box(Vector3(11.0, 8.0, 6.2)), fort_at + Vector3.UP * 4.0, -0.35)
        # Vòng tường pháo đài + đá biển xếp quanh mép vách bắc/tây/đông (chừa lối, rương và mảnh hải đồ).
        var rim_specs: Array[Array] = [
            ["isles_sea_stack.glb", -165.0, 16.5, 1.25, 0.4],
            ["isles_fort_bastion.glb", -140.0, 16.5, 1.0, 0.87],
            ["isles_fort_bastion.glb", -114.0, 16.5, 1.0, 0.42],
            ["isles_fort_bastion.glb", -12.0, 16.8, 1.0, -1.36],
            ["isles_sea_stack.glb", 14.0, 16.8, 1.2, 1.2],
        ]
        for i in rim_specs.size():
            var spec: Array = rim_specs[i]
            var a: float = deg_to_rad(float(spec[1]))
            var p: Vector2 = center + Vector2(cos(a), sin(a)) * float(spec[2])
            var at: Vector3 = _grounded(p) + Vector3.DOWN * 0.35
            var file: String = str(spec[0])
            _custom_prop("FortRim_%d" % i, file, at, float(spec[4]), float(spec[3]), 160.0, false)
            if file == "isles_fort_bastion.glb":
                _collider("FortRimBody_%d" % i, _box(Vector3(5.6, 4.5, 2.8)), at + Vector3.UP * 2.2, float(spec[4]))
            else:
                _collider("FortRimBody_%d" % i, _cylinder(2.0 * float(spec[3]), 4.0), at + Vector3.UP * 2.0)
    else:
        # Fallback về asset cũ nếu thiếu GLB mới.
        for i in 9:
            var a: float = deg_to_rad(-170.0 + 22.0 * float(i))
            var p: Vector2 = center + Vector2(cos(a), sin(a)) * 15.5
            _prop("FortCliff_%d" % i, PIRATE + "Environment_Cliff%d.gltf" % (1 + i % 4), _grounded(p) + Vector3.DOWN * 0.6, -a + PI * 0.5, 1.0, 140.0)
        _prop("FortHouse", PIRATE + "Environment_House3.gltf", _grounded(center + Vector2(4, -6)), PI, 0.85, 140.0)
        _collider("FortHouseBody", _box(Vector3(7.2, 9.0, 3.2)), _grounded(center + Vector2(4, -6)) + Vector3.UP * 4.5, PI)
        _prop("FortSkulls", PIRATE + "Environment_Skulls.gltf", _grounded(center + Vector2(-5, 3)), 0.4, 1.0)
    for i in 4:
        var a: float = deg_to_rad(20.0 + 40.0 * float(i))
        var p: Vector2 = center + Vector2(cos(a), sin(a)) * 11.0
        _prop("FortCannon_%d" % i, PIRATE + "Prop_Cannon.gltf", _grounded(p), -a + PI * 0.5, 1.2)
    _prop("FortSkull", PIRATE + "Prop_Skull.gltf", _grounded(center + Vector2(-2, 6)), 0.0, 1.4)
    _prop("FortBalls", PIRATE + "Prop_CannonBall.gltf", _grounded(center + Vector2(7, 2)), 0.0, 1.0)
    _campfire("FortFire", center + Vector2(-3, -1))
    # Tàu hải tặc neo ngoài pháo đài.
    _ship("FortShip", PIRATE + "Ship_Large.gltf", Vector3(center.x + 4.0, -0.3, center.y - 32.0), 0.2, 1.0, true)


# --- 4. Vịnh Xác Tàu: vòng san hô, mảnh xác tàu đắm, lều bãi cát, bãi đấu boss -----------------
func _build_wreck_lagoon() -> void:
    if _custom_prop("WreckBow", "isles_wreck_bow.glb", Vector3(387.5, 0.0, 14.5), -0.85, 1.25, 180.0, false) == null:
        _ship("WreckLarge", PIRATE + "Ship_Large.gltf", Vector3(388.0, -1.6, 14.0), -0.9, 1.0, false, Vector3(0.18, 0.0, 0.32))
    if _custom_prop("WreckStern", "isles_wreck_stern.glb", Vector3(356.5, -0.1, 13.0), 1.05, 1.25, 180.0, false) == null:
        _ship("WreckSmall", PIRATE + "Ship_Small.gltf", Vector3(356.0, -0.9, 12.0), 1.2, 1.0, false, Vector3(-0.25, 0.0, -0.4))
    _prop("LagoonBones", PIRATE + "Environment_LargeBones.gltf", _grounded(Vector2(364, 50)), 2.4, 1.6, 120.0)
    if _custom_prop("LagoonRibsEast", "isles_wreck_ribs.glb", _grounded(Vector2(382.0, 47.0)), 0.55, 1.1, 165.0, false) != null:
        _custom_prop("LagoonRibsShore", "isles_wreck_ribs.glb", _grounded(Vector2(391.5, 28.0)), 2.2, 1.05, 165.0, false)
    else:
        _prop("LagoonDock", PIRATE + "Environment_Dock_Broken.gltf", Vector3(380.0, 0.35, 47.0), 0.4, 1.0)
    var cove_hut_at: Vector3 = _grounded(Vector2(386.5, 50.5))
    if _custom_prop("LagoonBeachHut", "isles_beach_hut.glb", cove_hut_at, -1.99, 1.0, 165.0, true) != null:
        _collider("LagoonBeachHutBody", _box(Vector3(4.8, 4.2, 4.2)), cove_hut_at + Vector3.UP * 2.1, -1.99)
    _prop("LagoonAnchor", PIRATE + "Prop_Anchor.gltf", _grounded(Vector2(366, 41)), 1.0, 1.4)
    for i in 7:
        var a: float = deg_to_rad(15.0 + 22.0 * float(i))
        var p: Vector2 = Layout.ATOLL + Vector2(cos(a), sin(a)) * (Layout.ATOLL_RADIUS + 1.5)
        if Layout.height(p) > 0.5 and p.distance_to(Layout.BOSS_BEACH) > 17.0 and p.distance_to(Vector2(386.5, 50.5)) > 6.5:
            _prop("AtollPalm_%d" % i, PIRATE + "Environment_PalmTree_%d.gltf" % (1 + i % 3), _grounded(p), a, 3.0, 120.0)
    # Đá biển rải ngoài rìa san hô cửa vịnh (tránh chồng lên WreckBow/WreckStern, rương nước và lối đi).
    var atoll_stacks: Array[Array] = [
        [Vector2(341.0, 20.0), 0.3, 1.05],
        [Vector2(345.0, 11.5), 1.4, 0.95],
        [Vector2(364.5, 6.0), 2.3, 1.15],
        [Vector2(378.5, 5.5), 3.1, 1.10],
        [Vector2(398.5, 13.5), 4.2, 1.20],
    ]
    var has_stack := ResourceLoader.exists(ISLES_ENV + "isles_sea_stack.glb")
    if has_stack:
        for i in atoll_stacks.size():
            var s: Array = atoll_stacks[i]
            var p: Vector2 = s[0]
            _custom_prop("AtollStack_%d" % i, "isles_sea_stack.glb", _grounded(p) + Vector3.DOWN * 0.25, float(s[1]), float(s[2]), 165.0, false)
    else:
        for i in 5:
            var a: float = deg_to_rad(200.0 + 30.0 * float(i))
            var p: Vector2 = Layout.ATOLL + Vector2(cos(a), sin(a)) * Layout.ATOLL_RADIUS
            _prop("AtollRock_%d" % i, PIRATE + "Environment_Rock_%d.gltf" % (1 + i), _grounded(p), a, 1.3, 120.0)
    # Xoáy nước sáng mờ giữa vịnh: nơi Bạch Tuộc Vực Sâu trồi lên.
    var swirl := MeshInstance3D.new()
    swirl.name = "LagoonSwirl"
    var disc := CylinderMesh.new()
    disc.top_radius = 6.0
    disc.bottom_radius = 6.0
    disc.height = 0.02
    disc.radial_segments = 32
    swirl.mesh = disc
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color(0.1, 0.25, 0.35, 0.45)
    swirl.material_override = mat
    swirl.position = Vector3(Layout.LAGOON.x, Layout.WATER_Y + 0.03, Layout.LAGOON.y)
    swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(swirl)


# --- Điểm lưu, rương, NPC ----------------------------------------------------------------------
func _build_shrines(host: Node3D, capture: bool) -> void:
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "shrine"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_poi2(id))
        _shrines[id] = at
        var node := Node3D.new()
        node.name = id
        node.position = at
        add_child(node)
        var beacon := _custom_prop(id + "Beacon", "isles_shrine_beacon.glb", Vector3.ZERO, 0.0, 1.0, 100.0, false)
        if beacon != null:
            remove_child(beacon)
            node.add_child(beacon)
            beacon.position = Vector3.ZERO
            var light := OmniLight3D.new()
            light.light_color = Color("#6FD6E8")
            light.light_energy = 1.1
            light.omni_range = 5.5
            light.position = Vector3.UP * 2.15
            node.add_child(light)
            _label(node, str(poi.name), 3.35, 26).visibility_range_end = 26.0
            _collider(id + "Body", _cylinder(0.85, 2.2), at + Vector3.UP * 1.1)
        else:
            var stone := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.35
            mesh.bottom_radius = 0.55
            mesh.height = 1.2
            mesh.radial_segments = 8
            stone.mesh = mesh
            stone.position.y = 0.6
            var m := StandardMaterial3D.new()
            m.albedo_color = Color("#8C8778")
            stone.material_override = m
            node.add_child(stone)
            var gem := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radius = 0.24
            sphere.height = 0.6
            sphere.radial_segments = 6
            sphere.rings = 2
            gem.mesh = sphere
            gem.position.y = 1.55
            var g := StandardMaterial3D.new()
            g.albedo_color = Color("#6FD6E8")
            g.emission_enabled = true
            g.emission = Color("#6FD6E8")
            g.emission_energy_multiplier = 2.2
            gem.material_override = g
            node.add_child(gem)
            _label(node, str(poi.name), 2.4, 26).visibility_range_end = 26.0
            _collider(id + "Body", _cylinder(0.5, 1.4), at + Vector3.UP * 0.7)
        if not capture:
            npcs.append({"node": node, "prompt": "Lưu và hồi máu", "action": Callable(host, "_use_isles_shrine").bind(id)})


func shrine_respawn(id: String) -> Vector3:
    var at: Vector3 = _shrines.get(id, _world.poi_position("isles_port"))
    return at + Vector3(1.2, 0.6, 1.2)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "isles_chest_%02d" % i
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(_poi2(id))
        add_child(chest)
        chest.build(Color("#E3C98F"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_isles_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương hải tặc", "action": Callable(host, "_claim_isles_chest").bind(id)})


func _build_npcs(host: Node3D, capture: bool) -> void:
    var people: Array[Array] = [
        # id, model, nghề, câu nói vu vơ
        ["isles_captain", "Characters_Anne.gltf", "Thuyền trưởng tàu đò", "Gió muối hôm nay thuận. Cẩn thận lũ hải tặc ở pháo đài phía bắc."],
        ["isles_cartographer", "Characters_Henry.gltf", "Nhà vẽ bản đồ", "Mỗi hòn đảo ở đây đều có trên bản đồ sao của Orin."],
    ]
    for entry: Array in people:
        var id: String = entry[0]
        var npc_name: String = str(_world.poi(id).get("name", id))
        var holder := Node3D.new()
        holder.name = id
        holder.position = _grounded(_poi2(id))
        add_child(holder)
        var model := _prop(id + "Model", PIRATE + str(entry[1]), Vector3.ZERO, 0.0, 1.0, 60.0)
        if model != null:
            remove_child(model)
            holder.add_child(model)
            model.position = Vector3.ZERO
            _play_idle(model)
        NameTag.attach(holder, npc_name, str(entry[2]), 2.75)
        var marker: Label3D = _label(holder, "!", 4.0, 44)
        marker.modulate = CozyTheme.AMBER
        marker.hide()
        _collider(id + "Body", _cylinder(0.45, 1.8), holder.position + Vector3.UP * 0.9)
        if not capture:
            npcs.append({"node": holder, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
                "quest_marker": marker, "action": Callable(host, "_talk_isles_npc").bind(id, str(entry[3]))})


func _play_idle(model: Node) -> void:
    for player: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
        for anim: StringName in player.get_animation_list():
            if String(anim).to_lower().contains("idle"):
                var a: Animation = player.get_animation(anim)
                a.loop_mode = Animation.LOOP_LINEAR
                player.play(anim)
                return


## Tường vô hình ở mép vùng (biển ngoài vùng vẫn có nước sâu chặn, đây chỉ là chốt an toàn).
func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    _collider("IslesEdgeWest", _box(Vector3(1.5, 40, b.size.y)), Vector3(b.position.x + 0.8, 10, b.get_center().y))
    _collider("IslesEdgeEast", _box(Vector3(1.5, 40, b.size.y)), Vector3(b.end.x - 0.8, 10, b.get_center().y))
    _collider("IslesEdgeNorth", _box(Vector3(b.size.x, 40, 1.5)), Vector3(b.get_center().x, 10, b.position.y + 0.8))
    _collider("IslesEdgeSouth", _box(Vector3(b.size.x, 40, 1.5)), Vector3(b.get_center().x, 10, b.end.y - 0.8))


## 3 Mảnh Hải Đồ giấu trên các đảo: cuộn giấy phát sáng, nhặt một lần.
func _build_charts(host: Node3D, capture: bool) -> void:
    for i in range(1, 4):
        var id: String = "isles_chart_%d" % i
        var node := Node3D.new()
        node.name = id
        node.position = _grounded(_poi2(id))
        add_child(node)
        var paper := _prop(id + "Paper", PIRATE + "UI_Paper.gltf", Vector3.ZERO, 0.0, 1.6, 60.0)
        if paper != null:
            remove_child(paper)
            node.add_child(paper)
            paper.position = Vector3.UP * 0.9
            var spin := paper.create_tween().set_loops()
            spin.tween_property(paper, "rotation:y", TAU, 4.0).from(0.0)
        var glow := OmniLight3D.new()
        glow.light_color = Color("#FFE3A0")
        glow.light_energy = 1.2
        glow.omni_range = 4.0
        glow.position = Vector3.UP * 1.0
        node.add_child(glow)
        VFX.fireflies(node, Vector3.UP * 0.9, Vector3(0.8, 0.6, 0.8)).amount = 8
        charts[id] = node
        if not capture:
            npcs.append({"node": node, "prompt": "Nhặt Mảnh Hải Đồ", "action": Callable(host, "_pick_sea_chart").bind(id)})


func set_chart_taken(id: String) -> void:
    if charts.has(id):
        charts[id].set_meta("claimed", true)
        charts[id].hide()


# --- Cổng Sao (mở sau chương 5, dẫn tới Thánh Điện Nhật Nguyệt) ---------------------------------
var _star_gate: Node3D

func _build_star_gate(host: Node3D, capture: bool) -> void:
    var at2: Vector2 = _poi2("isles_star_gate")
    _star_gate = Node3D.new()
    _star_gate.name = "StarGate"
    _star_gate.position = _grounded(at2)
    add_child(_star_gate)
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 1.45
    torus.outer_radius = 1.65
    torus.rings = 32
    torus.ring_segments = 6
    ring.mesh = torus
    ring.rotation.x = PI * 0.5
    ring.position = Vector3.UP * 2.0
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#7FE3FF")
    mat.emission_enabled = true
    mat.emission = Color("#7FE3FF")
    mat.emission_energy_multiplier = 2.6
    ring.material_override = mat
    _star_gate.add_child(ring)
    var spin := ring.create_tween().set_loops()
    spin.tween_property(ring, "rotation:z", TAU, 6.0).from(0.0)
    var light := OmniLight3D.new()
    light.light_color = Color("#7FE3FF")
    light.light_energy = 1.6
    light.omni_range = 8.0
    light.position = Vector3.UP * 2.0
    _star_gate.add_child(light)
    VFX.fireflies(_star_gate, Vector3.UP * 2.0, Vector3(1.4, 1.4, 0.5)).amount = 16
    _label(_star_gate, "Cổng Sao · Thánh Điện Nhật Nguyệt", 3.9, 26).visibility_range_end = 28.0
    _star_gate.hide()
    if not capture:
        npcs.append({"node": _star_gate, "prompt": "Bước qua Cổng Sao", "action": Callable(host, "_take_star_gate").bind("to_temple")})


func set_star_gate_open(open: bool) -> void:
    if _star_gate != null:
        _star_gate.visible = open


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Thuyền Trưởng Mira (Chương 7 · Bến Gió Muối).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Thuyền Trưởng Mira",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
