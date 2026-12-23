class_name Fishing
extends Node3D

const R1: GDScript = preload("res://prototype/world/regions/r1_layout.gd")
const R2: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const R3: GDScript = preload("res://prototype/world/regions/r3_layout.gd")
const ROD: String = "tool_fishing_rod"
const SPOTS: Array[Array] = [
    ["fish_r1_west", "r1_forest", Vector2(-38.0, 1.0)],
    ["fish_r1_east", "r1_forest", Vector2(16.0, -1.0)],
    ["fish_r2_pier", "r2_coast", Vector2(0.0, 1.0)],
    ["fish_r2_north", "r2_coast", Vector2(0.0, -13.0)],
    ["fish_r2_south", "r2_coast", Vector2(0.0, 30.0)],  # bờ nam, cách cửa Sông Cửa Biển ~7.5 m (z=23 nằm trong cửa sông)
    ["fish_r3_east", "r3_swamp", R3.POOL_A],
    ["fish_r3_west", "r3_swamp", R3.POOL_B],
]

var interactions: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build(host: Node3D, forest_origin: Vector2) -> void:
    name = "Fishing"
    host.add_child(self)
    var heights: Image = (load(R1.DIR + "heightmap.png") as Texture2D).get_image()
    for row: Array in SPOTS:
        var region: String = row[1]
        var points: Array[Vector3] = _spot_positions(region, row[2], heights, forest_origin)
        var node: Node3D = Node3D.new()
        node.name = row[0]
        node.position = points[0]
        add_child(node)
        _add_marker(node, points[1] - points[0])
        interactions.append({"node": node, "prompt": "Câu cá",
            "action": Callable(host, "_start_fishing").bind(region)})


static func _spot_positions(region: String, at: Vector2, heights: Image, origin: Vector2) -> Array[Vector3]:
    if region == R2.ID:
        var edge: float = R2.shore(at.y)
        var bank: Vector2 = Vector2(edge - 1.2, at.y)
        return [Vector3(bank.x, R2.baked_height(bank), bank.y), Vector3(edge + 1.15, R2.WATER_Y, at.y)]
    var is_forest: bool = region == R1.ID
    var water_y: float = R1.WATER_Y if is_forest else R3.WATER_Y
    var direction: Vector2 = Vector2(0, at.y) if is_forest else Vector2.DOWN
    if is_forest:
        at.y = R1.stream_z(at.x)
    var depth: float = 0.0
    var bank_height: float = water_y
    for step: int in range(1, 33):
        depth = step * 0.5
        var sample: Vector2 = at + direction * depth
        bank_height = R1.baked_height(heights, sample - origin) if is_forest else R3.height(sample)
        if bank_height > water_y + 0.20:
            break
    var bank: Vector2 = at + direction * depth
    var water: Vector2 = at + direction * maxf(0.0, depth - 2.3)
    return [Vector3(bank.x, bank_height, bank.y), Vector3(water.x, water_y, water.y)]


static func _add_marker(anchor: Node3D, at: Vector3) -> void:
    var marker: Node3D = Node3D.new()
    marker.position = at
    anchor.add_child(marker)
    var ripple: MeshInstance3D = MeshInstance3D.new()
    var ring: TorusMesh = TorusMesh.new()
    ring.inner_radius = 0.43
    ring.outer_radius = 0.49
    ring.rings = 24
    ring.ring_segments = 8
    ripple.mesh = ring
    ripple.position.y = 0.055
    var foam: StandardMaterial3D = StandardMaterial3D.new()
    foam.albedo_color = Color("#b7f1df")
    foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ripple.material_override = foam
    marker.add_child(ripple)
    var bobber: MeshInstance3D = MeshInstance3D.new()
    var ball: SphereMesh = SphereMesh.new()
    ball.radius = 0.13
    ball.height = 0.26
    bobber.mesh = ball
    bobber.position.y = 0.13
    var paint: StandardMaterial3D = StandardMaterial3D.new()
    paint.albedo_color = Color("#ff7d59")
    bobber.material_override = paint
    marker.add_child(bobber)
    for mesh: MeshInstance3D in [ripple, bobber]:
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mesh.visibility_range_end = 28.0
    var bob: Tween = bobber.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
    bob.tween_property(bobber, "position:y", 0.21, 0.65)
    bob.tween_property(bobber, "position:y", 0.13, 0.65)


static func has_rod(stats: CharacterStats) -> bool:
    return stats.count_of(ROD) > 0


static func is_catch(item_id: String) -> bool:
    var tables: Dictionary = FoodTreasure.data().get("fishing", {})
    for rows: Array in tables.values():
        for row: Array in rows:
            if row[0] == item_id:
                return true
    return false


func roll_fish(region: String, rng: RandomNumberGenerator = null) -> Array:
    var tables: Dictionary = FoodTreasure.data().get("fishing", {})
    var rows: Array = tables.get(region, [])
    if rows.is_empty():
        return []
    var total: int = 0
    for row: Array in rows:
        total += int(row[1])
    var random: RandomNumberGenerator = _rng if rng == null else rng
    var ticket: int = random.randi_range(1, total)
    for row: Array in rows:
        ticket -= int(row[1])
        if ticket <= 0:
            return row
    return []
