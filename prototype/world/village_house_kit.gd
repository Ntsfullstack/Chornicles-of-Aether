extends RefCounted
## Lắp nhà stylized từ Quaternius Medieval Village MegaKit (lưới tường 2 m, cao 3,12 m/tầng).
## Quy ước giống model KayKit cũ: gốc ở tâm footprint, cửa chính ở +Z.
##
## spec:
##   width, depth   : số ô 2 m theo X / Z (mái cần có Roof_RoundTiles_{2w}x{2d})
##   floors         : 1 hoặc 2
##   ground         : "plaster" | "brick"   (vật liệu tầng trệt)
##   upper          : "plaster" | "grid"    (tầng trên)
##   door_slot      : ô đặt cửa trên mặt +Z (0..width-1)
##   windows        : Array các [side, slot, floor] (side: "front","back","left","right")
##   chimney        : Vector2 (vị trí local x,z) hoặc null
##   vines          : Array các [side, slot]

const KIT := "res://assets/quaternius/medieval_village/"
const STOREY := 3.12
const CELL := 2.0
const TOON: Shader = preload("res://prototype/shaders/toon.gdshader")

static func build(spec: Dictionary) -> Node3D:
    var house := Node3D.new()
    house.name = str(spec.get("name", "KitHouse"))
    var w: int = spec.get("width", 2)
    var d: int = spec.get("depth", 3)
    var floors: int = spec.get("floors", 1)
    var windows: Array = spec.get("windows", [])
    var door_slot: int = spec.get("door_slot", 0)
    var half := Vector2(w * CELL * 0.5, d * CELL * 0.5)
    for level in floors:
        var y := level * STOREY
        var material: String = spec.get("ground", "plaster") if level == 0 else spec.get("upper", "plaster")
        for side: String in ["front", "back", "left", "right"]:
            var count := w if side in ["front", "back"] else d
            for slot in count:
                var piece := _wall_name(material, level == 0 and side == "front" and slot == door_slot,
                    _has_window(windows, side, slot, level))
                _place(house, piece, _wall_transform(side, slot, count, half, y))
                if level == 0 and side == "front" and slot == door_slot:
                    _place(house, "Door_1_Round", _wall_transform(side, slot, count, half, y)
                        * Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.0, 0.0)))
                elif _has_window(windows, side, slot, level):
                    var at := _wall_transform(side, slot, count, half, y)
                    _place(house, "Window_Wide_Round1", at)
                    _place(house, "WindowShutters_Wide_Round_Open", at)
        if level > 0:
            for side: String in ["front", "back", "left", "right"]:
                var count := w if side in ["front", "back"] else d
                for slot in count:
                    _place(house, "Wall_BottomCover", _wall_transform(side, slot, count, half, y))
        for corner in 4:
            var sx := 1.0 if corner in [0, 3] else -1.0
            var sz := 1.0 if corner < 2 else -1.0
            var yaw := [0.0, -PI * 0.5, PI, PI * 0.5][corner] as float
            _place(house, "Corner_Exterior_Brick" if material == "brick" else "Corner_Exterior_Wood",
                Transform3D(Basis(Vector3.UP, yaw), Vector3(sx * half.x, y, sz * half.y)))
    var top := floors * STOREY
    var roof := "Roof_RoundTiles_%dx%d" % [w * 2, d * 2]
    _place(house, roof, Transform3D(Basis.IDENTITY, Vector3(0.0, top, 0.0)))
    var gable := "Roof_Front_Brick%d" % (w * 2)
    _place(house, gable, Transform3D(Basis.IDENTITY, Vector3(0.0, top, half.y)))
    _place(house, gable, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, top, -half.y)))
    var chimney: Variant = spec.get("chimney", null)
    if chimney is Vector2:
        _place(house, "Prop_Chimney", Transform3D(Basis.IDENTITY, Vector3(chimney.x, top - 0.6, chimney.y)))
    for vine: Array in spec.get("vines", []):
        var count := w if vine[0] in ["front", "back"] else d
        _place(house, "Prop_Vine1", _wall_transform(vine[0], vine[1], count, half, STOREY)
            * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.16)))
    var tower: Variant = spec.get("tower", null)
    if tower is Dictionary:
        _build_tower(house, tower, top)
    return house


## Tháp đồng hồ 2×2 ô nhô lên từ nóc mái (sống mái chạy theo Z).
## tower: { z: tâm tháp theo Z (lùi sau đầu hồi), lift: chân tháp cao hơn đỉnh tường (chìm trong mái),
##          storeys: số tầng tháp, clocks: Array mặt có đồng hồ ("front","back","left","right") }
static func _build_tower(house: Node3D, tower: Dictionary, top: float) -> void:
    var half := Vector2(CELL, CELL)
    var base: float = top + float(tower.get("lift", 1.56))
    var storeys: int = tower.get("storeys", 2)
    var shift := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, float(tower.get("z", 0.0))))
    var clocks: Array = tower.get("clocks", ["front"])
    for level in storeys:
        var y := base + level * STOREY
        var clock_level := level == storeys - 1
        for side: String in ["front", "back", "left", "right"]:
            for slot in 2:
                var at := shift * _wall_transform(side, slot, 2, half, y)
                var piece := "Wall_Plaster_Straight"
                if clock_level and not side in clocks:
                    piece = "Wall_Plaster_Window_Thin_Round"
                _place(house, piece, at)
                if level > 0:
                    _place(house, "Wall_BottomCover", at)
        for corner in 4:
            var sx := 1.0 if corner in [0, 3] else -1.0
            var sz := 1.0 if corner < 2 else -1.0
            var yaw := [0.0, -PI * 0.5, PI, PI * 0.5][corner] as float
            _place(house, "Corner_Exterior_Wood",
                shift * Transform3D(Basis(Vector3.UP, yaw), Vector3(sx * half.x, y, sz * half.y)))
    var clock_y := base + (storeys - 1) * STOREY + STOREY * 0.52
    for side: String in clocks:
        # tâm mặt tường 4 m = mép chung của 2 mảnh tường; mặt ngoài tường ở +0,10
        var face := shift * _wall_transform(side, 0, 2, half, clock_y) \
            * Transform3D(Basis.IDENTITY, Vector3(CELL * 0.5, 0.0, 0.12))
        house.add_child(_clock(face))
    _place(house, "Roof_Tower_RoundTiles",
        shift * Transform3D(Basis.IDENTITY, Vector3(0.0, base + storeys * STOREY, 0.0)))


## Mặt đồng hồ dựng bằng code (kit không có): mặt kem, viền vàng đồng, 12 vạch, kim 10:10.
static func _clock(at: Transform3D) -> Node3D:
    var clock := Node3D.new()
    clock.name = "Clock"
    clock.transform = at
    var face_mesh := CylinderMesh.new()
    face_mesh.top_radius = 0.82
    face_mesh.bottom_radius = 0.82
    face_mesh.height = 0.06
    face_mesh.radial_segments = 32
    _clock_part(clock, face_mesh, Color(0.95, 0.9, 0.76), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
    var rim := TorusMesh.new()
    rim.inner_radius = 0.8
    rim.outer_radius = 0.96
    rim.rings = 32
    rim.ring_segments = 8
    _clock_part(clock, rim, Color(0.78, 0.58, 0.24), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.03)))
    var tick := BoxMesh.new()
    tick.size = Vector3(0.06, 0.16, 0.03)
    for hour in 12:
        var angle := TAU * hour / 12.0
        var basis := Basis(Vector3.BACK, -angle)
        _clock_part(clock, tick, Color(0.2, 0.14, 0.1), Transform3D(basis, basis * Vector3(0, 0.66, 0.05)))
    for hand: Array in [[0.4, 0.09, 10.0 / 12.0 + 10.0 / 720.0], [0.62, 0.06, 10.0 / 60.0]]:
        var mesh := BoxMesh.new()
        mesh.size = Vector3(hand[1], hand[0], 0.03)
        var basis := Basis(Vector3.BACK, -TAU * float(hand[2]))
        _clock_part(clock, mesh, Color(0.12, 0.1, 0.1), Transform3D(basis, basis * Vector3(0, hand[0] * 0.42, 0.08)))
    return clock


static func _clock_part(parent: Node3D, mesh: Mesh, color: Color, at: Transform3D) -> void:
    var material := ShaderMaterial.new()
    material.shader = TOON
    material.set_shader_parameter("base_color", color)
    material.set_shader_parameter("hit_flash", 0.0)
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material
    node.transform = at
    parent.add_child(node)


static func _has_window(windows: Array, side: String, slot: int, level: int) -> bool:
    for item: Array in windows:
        if item[0] == side and int(item[1]) == slot and int(item[2]) == level:
            return true
    return false


static func _wall_name(material: String, door: bool, window: bool) -> String:
    match material:
        "brick":
            return "Wall_UnevenBrick_Door_Round" if door else \
                ("Wall_UnevenBrick_Window_Wide_Round" if window else "Wall_UnevenBrick_Straight")
        "grid":
            return "Wall_Plaster_Door_Round" if door else \
                ("Wall_Plaster_Window_Wide_Round" if window else "Wall_Plaster_WoodGrid")
        _:
            return "Wall_Plaster_Door_Round" if door else \
                ("Wall_Plaster_Window_Wide_Round" if window else "Wall_Plaster_Straight")


## Mặt ngoài tường của kit quay về +Z: xoay để quay ra ngoài footprint.
static func _wall_transform(side: String, slot: int, count: int, half: Vector2, y: float) -> Transform3D:
    var along := (slot + 0.5) * CELL - count * CELL * 0.5
    match side:
        "front":
            return Transform3D(Basis.IDENTITY, Vector3(along, y, half.y))
        "back":
            return Transform3D(Basis(Vector3.UP, PI), Vector3(-along, y, -half.y))
        "right":
            return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(half.x, y, -along))
        _:
            return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-half.x, y, along))


static func _place(parent: Node3D, piece: String, at: Transform3D) -> void:
    var packed := load(KIT + piece + ".gltf") as PackedScene
    if packed == null:
        push_warning("MegaKit thiếu mảnh: " + piece)
        return
    var node := packed.instantiate() as Node3D
    node.name = piece
    node.transform = at
    parent.add_child(node)
