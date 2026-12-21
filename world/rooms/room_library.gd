extends "res://prototype/world/regions/region_builder.gd"

const DUNGEON_DIR := "res://assets/kaykit/dungeon/models/"
const CUSTOM_DIR := "res://assets/custom/dungeons/"
const ARCH_SHADER := preload("res://assets/custom/dungeons/dungeon_arch.gdshader")
const TILE := 4.0
const DOOR_WIDTH := 3.35
const SIZES := {
    "combat_small": Vector2(12, 12),
    "combat_mid": Vector2(16, 12),
    "combat_gauntlet": Vector2(12, 16),
    "combat_large": Vector2(16, 16),
    "corridor": Vector2(8, 8),
    "puzzle": Vector2(12, 12),
    "reward": Vector2(12, 8),
    "boss": Vector2(20, 24),
}
const DIRECTIONS := {"N": Vector2(0, -1), "S": Vector2(0, 1), "E": Vector2(1, 0), "W": Vector2(-1, 0)}
const OPPOSITE := {"N": "S", "S": "N", "E": "W", "W": "E"}

## Bảng màu kiến trúc + ánh sáng + đạo cụ đặc trưng riêng cho từng hầm ngục (9/9 hầm khác biệt hoàn toàn).
const THEMES := {
    "lighthouse": {
        "floor": "#9AA2AE", "wall": "#8690A0", "accent": "#6AD8FF",
        "shadow": "#384056", "highlight": "#E2F2FF", "rim": "#7AD0FF",
        "brazier": "#74DCFF", "prop": "dng_prop_ice_crystal", "prop_tint": "#B2EEFF",
        "map_floor": "#8D929A", "map_wall": "#666E7C",
    },
    "coast_grotto": {
        "floor": "#6EA0AC", "wall": "#588896", "accent": "#58F6E8",
        "shadow": "#2C4E5C", "highlight": "#C8F6F2", "rim": "#5CECE0",
        "brazier": "#54F0DC", "prop": "dng_prop_coral_anchor", "prop_tint": "#FFFFFF",
        "map_floor": "#547682", "map_wall": "#38525E",
    },
    "swamp_crypt": {
        "floor": "#7A9472", "wall": "#627C5A", "accent": "#7CF58A",
        "shadow": "#304432", "highlight": "#D6F0CA", "rim": "#76EB84",
        "brazier": "#76F282", "prop": "dng_prop_mushroom_cluster", "prop_tint": "#6EE87E",
        "map_floor": "#5D6D58", "map_wall": "#404E3D",
    },
    "mushroom_cave": {
        "floor": "#8472A8", "wall": "#6E5C94", "accent": "#DC7CFF",
        "shadow": "#3C2D58", "highlight": "#EED6FF", "rim": "#CA86FF",
        "brazier": "#D278FF", "prop": "dng_prop_mushroom_cluster", "prop_tint": "#FFFFFF",
        "map_floor": "#665682", "map_wall": "#45385E",
    },
    "peak_vault": {
        "floor": "#9E9482", "wall": "#887D6A", "accent": "#FFD45C",
        "shadow": "#3E384C", "highlight": "#FFF4D4", "rim": "#FFDA75",
        "brazier": "#FFD264", "prop": "dng_prop_star_obelisk", "prop_tint": "#FFFFFF",
        "map_floor": "#988D79", "map_wall": "#6F6452",
    },
    "snow_cave": {
        "floor": "#96C0D8", "wall": "#7BA8C4", "accent": "#7AEBFF",
        "shadow": "#345270", "highlight": "#ECF9FF", "rim": "#8CEEFF",
        "brazier": "#84EEFF", "prop": "dng_prop_ice_crystal", "prop_tint": "#FFFFFF",
        "map_floor": "#8BB5CC", "map_wall": "#618AA6",
    },
    "isles_fortress": {
        "floor": "#84807C", "wall": "#6C6866", "accent": "#FF984C",
        "shadow": "#36323C", "highlight": "#FAE2C8", "rim": "#FFA864",
        "brazier": "#FF984A", "prop": "dng_prop_coral_anchor", "prop_tint": "#FFE4CC",
        "map_floor": "#6E6660", "map_wall": "#4C4542",
    },
    "temple_catacomb": {
        "floor": "#7C728A", "wall": "#665C76", "accent": "#FFC24A",
        "shadow": "#362C46", "highlight": "#FFEDC2", "rim": "#FFCC64",
        "brazier": "#FFC04A", "prop": "dng_prop_star_obelisk", "prop_tint": "#FFF0D0",
        "map_floor": "#544C5A", "map_wall": "#3A3440",
    },
    "highland_lair": {
        "floor": "#8C665E", "wall": "#74504A", "accent": "#FF682C",
        "shadow": "#40262A", "highlight": "#FFD6B8", "rim": "#FF7C42",
        "brazier": "#FF5C28", "prop": "dng_prop_lava_vent", "prop_tint": "#FFFFFF",
        "map_floor": "#58423E", "map_wall": "#3E2C2A",
    },
}

static var _theme_mats: Dictionary = {}

var dungeon_map: MapAreaScript
var size: Vector2
var theme_key: String = "lighthouse"
var theme: Dictionary = THEMES["lighthouse"]

static func get_theme(key: String) -> Dictionary:
    return THEMES.get(key, THEMES["lighthouse"])

static func make_arch_material(key: String, role: String) -> ShaderMaterial:
    var cache_key := "%s|%s" % [key, role]
    if _theme_mats.has(cache_key):
        return _theme_mats[cache_key]
    var th := get_theme(key)
    var mat := ShaderMaterial.new()
    mat.shader = ARCH_SHADER
    match role:
        "floor":
            mat.set_shader_parameter("tint_color", Color(str(th["floor"])))
            mat.set_shader_parameter("glow_color", Color(str(th["accent"])))
            mat.set_shader_parameter("surface_detail", 0.56)
            mat.set_shader_parameter("glow_energy", 1.35)
        "wall":
            mat.set_shader_parameter("tint_color", Color(str(th["wall"])))
            mat.set_shader_parameter("glow_color", Color(str(th["accent"])))
            mat.set_shader_parameter("surface_detail", 0.62)
            mat.set_shader_parameter("glow_energy", 1.40)
            mat.set_shader_parameter("occlusion_enabled", true)
        "wall_open":
            mat.set_shader_parameter("tint_color", Color(str(th["wall"])))
            mat.set_shader_parameter("glow_color", Color(str(th["accent"])))
            mat.set_shader_parameter("surface_detail", 0.62)
            mat.set_shader_parameter("glow_energy", 1.40)
            mat.set_shader_parameter("occlusion_enabled", false)
        "prop":
            mat.set_shader_parameter("tint_color", Color(str(th.get("prop_tint", "#FFFFFF"))))
            mat.set_shader_parameter("glow_color", Color.WHITE)
            mat.set_shader_parameter("albedo_boost", 1.05)
            mat.set_shader_parameter("surface_detail", 0.25)
            mat.set_shader_parameter("glow_energy", 1.25)
        _:
            mat.set_shader_parameter("tint_color", Color.WHITE)
            mat.set_shader_parameter("glow_color", Color(str(th["accent"])))
            mat.set_shader_parameter("surface_detail", 0.30)
            mat.set_shader_parameter("glow_energy", 1.55)
    mat.set_shader_parameter("shadow_color", Color(str(th["shadow"])))
    mat.set_shader_parameter("highlight_color", Color(str(th["highlight"])))
    mat.set_shader_parameter("rim_color", Color(str(th["rim"])))
    mat.set_shader_parameter("rim_strength", 0.32)
    _theme_mats[cache_key] = mat
    return mat

func build(template: String, doors: Dictionary, map: MapAreaScript, dungeon_key: String = "lighthouse") -> void:
    dungeon_map = map
    theme_key = dungeon_key if THEMES.has(dungeon_key) else "lighthouse"
    theme = get_theme(theme_key)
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
    var nx := roundi(size.x / TILE)
    var nz := roundi(size.y / TILE)
    for x in nx:
        for z in nz:
            var is_center := (x == nx / 2 or (nx % 2 == 0 and x == nx / 2 - 1)) and (z == nz / 2 or (nz % 2 == 0 and z == nz / 2 - 1))
            var use_focal := false
            if template in ["puzzle", "reward"] and x == nx / 2 and z == nz / 2:
                use_focal = true
            elif template == "combat_large" and x in [1, 2] and z in [1, 2] and (x + z) % 2 == 0:
                use_focal = true
            elif template == "combat_gauntlet" and x == 1 and z in [1, 2]:
                use_focal = true
            elif template == "combat_mid" and is_center and z == 1:
                use_focal = true
            var model := "dng_floor_focal" if use_focal else "dng_floor_stone"
            var yaw := 0.0 if use_focal else float(((x * 3 + z * 5) % 4) * 90)
            custom_piece(model, Vector3((x + 0.5) * TILE - size.x * 0.5, -0.05, (z + 0.5) * TILE - size.y * 0.5), yaw, "floor")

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
        return
    if side == "S" and not has_door:
        for offset: float in [-length * 0.33, length * 0.33]:
            custom_piece("dng_column_grand", at + tangent * offset, 0.0, "wall")
        return
    if has_door:
        var half_gap := DOOR_WIDTH * 0.5
        for sign_value: float in [-1.0, 1.0]:
            var end := length * 0.5
            var span := end - half_gap
            var count := ceili(span / TILE)
            for i in count:
                var segment := span / count
                var wall := custom_piece("dng_wall_segment", at + tangent * sign_value * (half_gap + (i + 0.5) * segment), yaw[side], "wall")
                wall.scale.x = segment / TILE
                if side == "S":
                    wall.scale.y = 0.42
        if side in ["N", "E"]:
            custom_piece("dng_wall_archway", at, yaw[side], "wall")
    else:
        for i in roundi(length / TILE):
            var model := "dng_wall_pillar" if i % 2 == 1 else "dng_wall_segment"
            custom_piece(model, at + tangent * ((i + 0.5) * TILE - length * 0.5), yaw[side], "wall")

func _decorate(template: String) -> void:
    var x := size.x * 0.5 - 1.35
    var z := size.y * 0.5 - 1.35
    var hero_prop: String = str(theme["prop"])
    brazier(Vector3(-x, 0.0, -z))
    brazier(Vector3(x, 0.0, z))
    match template:
        "combat_small":
            custom_piece(hero_prop, Vector3(x - 0.15, 0.0, -z + 0.15), -35.0, "prop", Vector3.ONE * 0.85)
            custom_piece(hero_prop, Vector3(-x + 0.15, 0.0, z - 0.15), 145.0, "prop", Vector3.ONE * 0.72)
        "combat_mid":
            custom_piece("dng_column_grand", Vector3(-x + 1.8, 0.0, 0.0), 0.0, "wall")
            custom_piece("dng_column_grand", Vector3(x - 1.8, 0.0, 0.0), 0.0, "wall")
            custom_piece(hero_prop, Vector3(-x, 0.0, z), 40.0, "prop", Vector3.ONE * 0.92)
            custom_piece(hero_prop, Vector3(x, 0.0, -z), -125.0, "prop", Vector3.ONE * 0.95)
        "combat_gauntlet":
            brazier(Vector3(x, 0.0, -z))
            brazier(Vector3(-x, 0.0, z))
            for zz: float in [-3.2, 3.2]:
                custom_piece(hero_prop, Vector3(-x + 0.2, 0.0, zz), 25.0, "prop", Vector3.ONE * 0.84)
                custom_piece(hero_prop, Vector3(x - 0.2, 0.0, zz), -155.0, "prop", Vector3.ONE * 0.84)
        "combat_large":
            brazier(Vector3(x, 0.0, -z))
            custom_piece(hero_prop, Vector3(-x + 0.2, 0.0, z - 0.2), 65.0, "prop", Vector3.ONE * 1.05)
            custom_piece(hero_prop, Vector3(x - 0.2, 0.0, -z + 0.2), -110.0, "prop", Vector3.ONE * 0.95)
            custom_piece("dng_column_grand", Vector3(-x + 2.4, 0.0, -z + 2.2), 0.0, "wall")
            custom_piece("dng_column_grand", Vector3(x - 2.4, 0.0, -z + 2.2), 0.0, "wall")
        "puzzle":
            custom_piece("dng_column_grand", Vector3(x, 0.0, -z), 0.0, "wall")
            custom_piece("dng_column_grand", Vector3(-x, 0.0, z), 0.0, "wall")
            custom_piece(hero_prop, Vector3(-x, 0.0, -z), 20.0, "prop", Vector3.ONE * 0.78)
        "reward":
            brazier(Vector3(x, 0.0, -z))
            custom_piece(hero_prop, Vector3(-x + 0.1, 0.0, -z + 0.1), 35.0, "prop", Vector3.ONE * 0.90)
        "corridor":
            custom_piece(hero_prop, Vector3(x - 0.1, 0.0, -z + 0.1), -45.0, "prop", Vector3.ONE * 0.62)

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

func custom_piece(model: String, at: Vector3, yaw: float = 0.0, role: String = "wall",
        sc: Vector3 = Vector3.ONE, dynamic: bool = false) -> Node3D:
    var packed := load(CUSTOM_DIR + model + ".glb") as PackedScene
    if packed == null:
        return piece("floor_tile_large", at, yaw, dynamic)
    var node := packed.instantiate() as Node3D
    node.position = at
    node.rotation_degrees.y = yaw
    node.scale = sc
    var mat := make_arch_material(theme_key, role)
    for child in node.find_children("*", "MeshInstance3D", true, false):
        var mi := child as MeshInstance3D
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if not dynamic:
        node.set_meta("dungeon_asset", "%s|%s|%s" % [theme_key, role, model])
    add_child(node)
    var map_col := Color(str(theme["map_floor"])) if role == "floor" else Color(str(theme["map_wall"]))
    _add_map_footprint(dungeon_map, node, map_col)
    return node

func piece(model: String, at: Vector3, yaw: float = 0.0, dynamic: bool = false) -> Node3D:
    var packed := load(DUNGEON_DIR + model + ".gltf") as PackedScene
    var node := packed.instantiate() as Node3D
    node.position = at
    node.rotation_degrees.y = yaw
    if not dynamic:
        node.set_meta("dungeon_asset", model)
    add_child(node)
    KayKitCharacter.apply_toon(node)
    var tint := Color(str(theme["map_floor"])) if model.begins_with("floor") else Color(str(theme["map_wall"]))
    _add_map_footprint(dungeon_map, node, tint)
    return node

func brazier(at: Vector3, energy: float = 2.0, omni_r: float = 9.5) -> void:
    custom_piece("dng_brazier", at, 0.0, "brazier", Vector3.ONE, true)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color(str(theme["brazier"]))
    lamp.light_energy = energy
    lamp.omni_range = omni_r
    lamp.position = at + Vector3.UP * 2.1
    lamp.shadow_enabled = false
    add_child(lamp)

func torch(at: Vector3, mounted: bool, yaw: float = 0) -> void:
    piece("torch_mounted" if mounted else "torch_lit", at, yaw, true)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color(str(theme["brazier"]))
    lamp.light_energy = 1.9
    lamp.omni_range = 8.5
    lamp.position = at + Vector3.UP * (0.7 if mounted else 1.8)
    lamp.shadow_enabled = false
    add_child(lamp)

func _boss_arena() -> void:
    var hero_prop: String = str(theme["prop"])
    for x in 5:
        for z in 6:
            var is_focal := (x == 2 and z in [1, 3])
            var model := "dng_floor_focal" if is_focal else "dng_floor_stone"
            var yaw := 0.0 if is_focal else float(((x * 7 + z * 3) % 4) * 90)
            custom_piece(model, Vector3(-8.0 + 4.0 * float(x), -0.05, -10.0 + 4.0 * float(z)), yaw, "floor")
    # Tường bắc khép kín hoàn toàn với đại vòm Boss Throne ở giữa (xoay 180° để mặt bậc thang + rune hướng ra nam).
    for x_pos: float in [-8.0, 8.0]:
        custom_piece("dng_wall_pillar", Vector3(x_pos, 0.0, -12.2), 0.0, "wall_open")
    for x_pos: float in [-6.0, 6.0]:
        custom_piece("dng_wall_segment", Vector3(x_pos, 0.0, -12.2), 0.0, "wall_open")
    custom_piece("dng_boss_throne_arch", Vector3(0.0, 0.0, -11.6), 180.0, "wall_open")
    for z in 6:
        var model := "dng_wall_pillar" if z % 2 == 1 else "dng_wall_segment"
        custom_piece(model, Vector3(-10.2, 0.0, -10.0 + 4.0 * float(z)), 90.0, "wall")
        custom_piece(model, Vector3(10.2, 0.0, -10.0 + 4.0 * float(z)), -90.0, "wall")
    # Cột lớn ở mép nam + hỏa lò kẹp hai bên ngai boss và lối vào
    for sx: float in [-8.6, 8.6]:
        custom_piece("dng_column_grand", Vector3(sx, 0.0, 11.4), 0.0, "wall")
        brazier(Vector3(sx * 0.62, 0.0, -9.2), 2.4, 12.5)
        brazier(Vector3(sx * 0.88, 0.0, 7.6), 1.9, 10.5)
    # Cụm đạo cụ đặc trưng của từng vùng ở 4 góc đấu trường (tách biệt hẳn khỏi hỏa lò)
    custom_piece(hero_prop, Vector3(-8.2, 0.0, -9.8), 25.0, "prop", Vector3.ONE * 1.22)
    custom_piece(hero_prop, Vector3( 8.2, 0.0, -9.8), -25.0, "prop", Vector3.ONE * 1.22)
    custom_piece(hero_prop, Vector3(-8.2, 0.0,  2.4), 75.0, "prop", Vector3.ONE * 1.05)
    custom_piece(hero_prop, Vector3( 8.2, 0.0,  2.4), -75.0, "prop", Vector3.ONE * 1.05)
