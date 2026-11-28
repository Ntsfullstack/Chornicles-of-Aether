extends "res://prototype/world/regions/region_builder.gd"

const DUNGEON_DIR := "res://assets/kaykit/dungeon/models/"
const TILE := 4.0
const DOOR_WIDTH := 3.35
const SIZES := {
    "combat_small": Vector2(12, 12),
    "combat_large": Vector2(16, 16),
    "corridor": Vector2(8, 8),
    "puzzle": Vector2(12, 12),
    "reward": Vector2(12, 8),
    "boss": Vector2(20, 24),
}
const DIRECTIONS := {"N": Vector2(0, -1), "S": Vector2(0, 1), "E": Vector2(1, 0), "W": Vector2(-1, 0)}
const OPPOSITE := {"N": "S", "S": "N", "E": "W", "W": "E"}

var dungeon_map: MapAreaScript
var size: Vector2

func build(template: String, doors: Dictionary, map: MapAreaScript) -> void:
    dungeon_map = map
    size = SIZES[template]
    collision_box(Vector3(0, -0.5, 0), Vector3(size.x, 1, size.y))
    if template == "boss":
        _boss_arena()
    else:
        _floor(template)
        _decorate(template)
    for side: String in DIRECTIONS:
        _wall(template, side, doors.has(side))

func connector(side: String) -> Vector3:
    var axis: Vector2 = DIRECTIONS[side]
    return Vector3(axis.x * size.x / 2.0, 0.0, axis.y * size.y / 2.0)

func _floor(template: String) -> void:
    for x in roundi(size.x / TILE):
        for z in roundi(size.y / TILE):
            var model := "floor_tile_large"
            if template == "corridor" or (x + z * 2) % 6 == 1:
                model = "floor_tile_large_rocks"
            if template == "puzzle" and x == 1 and z == 1:
                model = "floor_tile_big_grate"
            piece(model, Vector3((x + 0.5) * TILE - size.x * 0.5, -0.05, (z + 0.5) * TILE - size.y * 0.5))

func _wall(template: String, side: String, has_door: bool) -> void:
    var is_ns := side in ["N", "S"]
    var length := size.x if is_ns else size.y
    var tangent := Vector3.RIGHT if is_ns else Vector3.FORWARD
    var at := connector(side)
    var yaw := {"N": 0.0, "S": 180.0, "E": -90.0, "W": 90.0}
    if has_door:
        var wing := (length - DOOR_WIDTH) * 0.5
        for sign_value: float in [-1.0, 1.0]:
            collision_box(at + tangent * sign_value * (length + DOOR_WIDTH) * 0.25 + Vector3.UP * 1.7,
                Vector3(wing if is_ns else 0.34, 3.4, 0.34 if is_ns else wing))
    else:
        collision_box(at + Vector3.UP * 1.7, Vector3(length if is_ns else 0.34, 3.4, 0.34 if is_ns else length))
    if template == "boss":
        # The original arena already has its north and side walls. Keep the camera side open.
        return
    if side == "S" and not has_door:
        for offset: float in [-length * 0.33, length * 0.33]:
            piece("column", at + tangent * offset)
        return
    if has_door:
        var half_gap := DOOR_WIDTH * 0.5
        for sign_value: float in [-1.0, 1.0]:
            var end := length * 0.5
            var span := end - half_gap
            var count := ceili(span / TILE)
            for i in count:
                var segment := span / count
                var wall := piece("wall", at + tangent * sign_value * (half_gap + (i + 0.5) * segment), yaw[side])
                wall.scale.x = segment / TILE
                if side == "S":
                    wall.scale.y = 0.45
        if side in ["N", "E"]:
            piece("wall_doorway_sides", at, yaw[side])
    else:
        for i in roundi(length / TILE):
            piece("wall_pillar" if i % 2 == 1 else "wall", at + tangent * ((i + 0.5) * TILE - length * 0.5), yaw[side])

func _decorate(template: String) -> void:
    var x := size.x * 0.5 - 0.9
    var z := size.y * 0.5 - 1.0
    torch(Vector3(-x, 0.0, -z), false)
    torch(Vector3(x, 0.0, z), false)
    match template:
        "combat_small":
            piece("barrel_large", Vector3(-x, 0, 1.3))
            piece("crates_stacked", Vector3(x, 0, -2.1))
            piece("banner_patternA_blue", Vector3(-3.8, 0.4, -z - 0.7))
        "combat_large":
            piece("rubble_half", Vector3(-x, 0, 1.3), 90)
            piece("crates_stacked", Vector3(x, 0, -2.8))
            piece("banner_patternA_red", Vector3(-5.2, 0.4, -z - 0.7))
        "puzzle":
            piece("column", Vector3(x, 0, -z))
            piece("column", Vector3(-x, 0, z))
        "reward":
            piece("banner_patternA_yellow", Vector3(-x, 0.4, -z - 0.7))
            piece("box_small_decorated", Vector3(-x, 0, -z))

func collision_box(at: Vector3, extent: Vector3) -> CollisionShape3D:
    var body := StaticBody3D.new()
    body.position = at
    var shape := BoxShape3D.new()
    shape.size = extent
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return collision

func piece(model: String, at: Vector3, yaw: float = 0.0, dynamic: bool = false) -> Node3D:
    var packed := load(DUNGEON_DIR + model + ".gltf") as PackedScene
    var node := packed.instantiate() as Node3D
    node.position = at
    node.rotation_degrees.y = yaw
    if not dynamic:
        node.set_meta("dungeon_asset", model)
    add_child(node)
    KayKitCharacter.apply_toon(node)
    var tint := Color("#A29280") if model.begins_with("floor") else Color("#7C6C5D")
    _add_map_footprint(dungeon_map, node, tint)
    return node

func torch(at: Vector3, mounted: bool, yaw: float = 0) -> void:
    piece("torch_mounted" if mounted else "torch_lit", at, yaw, true)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color("#FFB866")
    lamp.light_energy = 1.9
    lamp.omni_range = 8.0
    lamp.position = at + Vector3.UP * (0.7 if mounted else 1.8)
    lamp.shadow_enabled = false
    add_child(lamp)

func _boss_arena() -> void:
    var tiles := ["floor_tile_large", "floor_tile_large", "floor_tile_large", "floor_tile_large_rocks", "floor_tile_large"]
    for x in 5:
        for z in 6:
            var tile: String = tiles[(x * 7 + z * 3) % tiles.size()]
            if z == 1 and x == 2:
                tile = "floor_tile_big_grate"
            piece(tile, Vector3(-8.0 + 4.0 * float(x), -0.05, -10.0 + 4.0 * float(z)), 0.0)
    # Tường bắc (nền phía sau boss) + hai tường bên. Phía nam để trống cho camera.
    var north := ["wall", "wall_pillar", "wall_arched", "wall_pillar", "wall"]
    for x in 5:
        piece(north[x], Vector3(-8.0 + 4.0 * float(x), 0.0, -12.5), 0.0)
    var side := ["wall", "wall_cracked", "wall_pillar", "wall", "wall_window_closed", "wall"]
    for z in 6:
        piece(side[z], Vector3(-10.5, 0.0, -10.0 + 4.0 * float(z)), 90.0)
        piece(side[(z + 3) % 6], Vector3(10.5, 0.0, -10.0 + 4.0 * float(z)), -90.0)
    piece("wall_corner", Vector3(-10.5, 0.0, -12.5), 0.0)
    piece("wall_corner", Vector3(10.5, 0.0, -12.5), -90.0)
    # Cột và đuốc đứng ở mép nam (thấp, không che camera).
    for x in [-9.0, 9.0]:
        piece("column", Vector3(x, 0.0, 12.0), 0.0)
        torch(Vector3(x, 1.95, 12.0), false)
    # Đuốc treo + cờ trên tường bắc.
    for x in [-6.0, 6.0]:
        torch(Vector3(x, 2.4, -11.9), true)
    for x in [-2.0, 2.0]:
        piece("banner_patternA_red", Vector3(x, 0.4, -12.3), 0.0)
    for z in [-6.0, 4.0]:
        torch(Vector3(-9.9, 2.4, z), true, 90.0)
        torch(Vector3(9.9, 2.4, z), true, -90.0)
    # Đồ trang trí ở góc.
    piece("chest_gold", Vector3(0.0, 0.0, -10.6), 0.0, true)
    piece("barrel_large", Vector3(-8.6, 0.0, -10.4), 0.0)
    piece("barrel_small_stack", Vector3(-7.2, 0.0, -10.8), 30.0)
    piece("crates_stacked", Vector3(8.4, 0.0, -10.4), -20.0)
    piece("box_small_decorated", Vector3(8.8, 0.0, -8.4), 15.0)
    piece("rubble_half", Vector3(-8.6, 0.0, 5.0), 90.0)
    for p in [Vector3(-5.0, 0.0, 9.5), Vector3(6.0, 0.0, -1.0), Vector3(-6.5, 0.0, -4.0)]:
        piece("floor_dirt_small_weeds", p + Vector3(0.0, 0.01, 0.0), 0.0)
