extends "res://prototype/world/regions/region_builder.gd"

const DUNGEON_DIR := "res://assets/kaykit/dungeon/models/"

var dungeon_map: MapAreaScript

func build(host: Node3D) -> void:
    dungeon_map = host.dungeon_map
    dungeon_map.features.clear()
    name = "HamHaiDang"
    position = host.world_data.region_origin("dungeon_lighthouse")
    host.add_child(self)
    # Nền tối bao quanh phòng để không lộ bầu trời / khoảng trống.
    var void_mesh := MeshInstance3D.new()
    var void_box := BoxMesh.new()
    void_box.size = Vector3(160.0, 0.2, 160.0)
    void_mesh.mesh = void_box
    void_mesh.material_override = _material(Color("#1B1418"))
    void_mesh.position = Vector3(0.0, -0.45, 0.0)
    add_child(void_mesh)
    # Va chạm sàn (5 x 6 ô, mỗi ô 4m).
    var floor_body := StaticBody3D.new()
    floor_body.name = "DungeonFloor"
    add_child(floor_body)
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(20.0, 1.0, 24.0)
    col.shape = shape
    col.position = Vector3(0.0, -0.5, 0.0)
    floor_body.add_child(col)
    var tiles := ["floor_tile_large", "floor_tile_large", "floor_tile_large", "floor_tile_large_rocks", "floor_tile_large"]
    for x in 5:
        for z in 6:
            var tile: String = tiles[(x * 7 + z * 3) % tiles.size()]
            if z == 1 and x == 2:
                tile = "floor_tile_big_grate"
            _dungeon_piece(tile, Vector3(-8.0 + 4.0 * float(x), -0.05, -10.0 + 4.0 * float(z)), 0.0)
    # Tường bắc (nền phía sau boss) + hai tường bên. Phía nam để trống cho camera.
    var north := ["wall", "wall_pillar", "wall_arched", "wall_pillar", "wall"]
    for x in 5:
        _dungeon_piece(north[x], Vector3(-8.0 + 4.0 * float(x), 0.0, -12.5), 0.0)
    var side := ["wall", "wall_cracked", "wall_pillar", "wall", "wall_window_closed", "wall"]
    for z in 6:
        _dungeon_piece(side[z], Vector3(-10.5, 0.0, -10.0 + 4.0 * float(z)), 90.0)
        _dungeon_piece(side[(z + 3) % 6], Vector3(10.5, 0.0, -10.0 + 4.0 * float(z)), -90.0)
    _dungeon_piece("wall_corner", Vector3(-10.5, 0.0, -12.5), 0.0)
    _dungeon_piece("wall_corner", Vector3(10.5, 0.0, -12.5), -90.0)
    # Cột và đuốc đứng ở mép nam (thấp, không che camera).
    for x in [-9.0, 9.0]:
        _dungeon_piece("column", Vector3(x, 0.0, 12.0), 0.0)
        _dungeon_torch(Vector3(x, 1.95, 12.0), false)
    # Đuốc treo + cờ trên tường bắc.
    for x in [-6.0, 6.0]:
        _dungeon_torch(Vector3(x, 2.4, -11.9), true)
    for x in [-2.0, 2.0]:
        _dungeon_piece("banner_patternA_red", Vector3(x, 0.4, -12.3), 0.0)
    for z in [-6.0, 4.0]:
        _dungeon_torch(Vector3(-9.9, 2.4, z), true, 90.0)
        _dungeon_torch(Vector3(9.9, 2.4, z), true, -90.0)
    # Đồ trang trí ở góc.
    _dungeon_piece("chest_gold", Vector3(0.0, 0.0, -10.6), 0.0)
    _dungeon_piece("barrel_large", Vector3(-8.6, 0.0, -10.4), 0.0)
    _dungeon_piece("barrel_small_stack", Vector3(-7.2, 0.0, -10.8), 30.0)
    _dungeon_piece("crates_stacked", Vector3(8.4, 0.0, -10.4), -20.0)
    _dungeon_piece("box_small_decorated", Vector3(8.8, 0.0, -8.4), 15.0)
    _dungeon_piece("rubble_half", Vector3(-8.6, 0.0, 5.0), 90.0)
    for p in [Vector3(-5.0, 0.0, 9.5), Vector3(6.0, 0.0, -1.0), Vector3(-6.5, 0.0, -4.0)]:
        _dungeon_piece("floor_dirt_small_weeds", p + Vector3(0.0, 0.01, 0.0), 0.0)
    var sign := Label3D.new()
    sign.text = "HẦM HẢI ĐĂNG"
    sign.font_size = 72
    sign.outline_size = 18
    sign.modulate = Color("#FFE2A0")
    sign.outline_modulate = Color("#3B2314")
    sign.position = Vector3(0.0, 4.7, -12.2)
    sign.pixel_size = 0.01
    add_child(sign)

func _dungeon_piece(model: String, local_pos: Vector3, yaw: float) -> Node3D:
    var path := DUNGEON_DIR + model + ".gltf"
    if not ResourceLoader.exists(path):
        return null
    var inst := (load(path) as PackedScene).instantiate() as Node3D
    inst.position = local_pos
    inst.rotation_degrees.y = yaw
    add_child(inst)
    KayKitCharacter.apply_toon(inst)
    var tint := Color("#A29280")
    if model.begins_with("wall") or model == "column":
        tint = Color("#7C6C5D")
    elif model.contains("grate"):
        tint = Color("#514846")
    elif not model.begins_with("floor"):
        tint = Color("#AD7854")
    _add_map_footprint(dungeon_map, inst, tint)
    return inst

func _dungeon_torch(local_pos: Vector3, mounted: bool, yaw: float = 0.0) -> void:
    _dungeon_piece("torch_mounted" if mounted else "torch_lit", local_pos, yaw)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color("#FFB866")
    lamp.light_energy = 2.2
    lamp.omni_range = 9.0
    lamp.omni_attenuation = 1.2
    lamp.position = local_pos + Vector3(0.0, 0.7, 0.0) + Vector3(0.0, 0.0, 0.6).rotated(Vector3.UP, deg_to_rad(yaw))
    add_child(lamp)
    var tw := lamp.create_tween().set_loops()
    tw.tween_property(lamp, "light_energy", 1.7, 0.35 + randf() * 0.2)
    tw.tween_property(lamp, "light_energy", 2.3, 0.3 + randf() * 0.2)
