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
    return house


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
