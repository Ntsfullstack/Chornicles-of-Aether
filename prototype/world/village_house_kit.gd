extends RefCounted
## Lắp nhà stylized từ Quaternius Medieval Village MegaKit (lưới tường 2 m, cao 3,12 m/tầng).
## Quy ước giống model KayKit cũ: gốc ở tâm footprint, cửa chính ở +Z.
##
## spec:
##   width, depth   : số ô 2 m theo X / Z
##   floors         : 1..3
##   materials      : Array vật liệu từng tầng ("plaster" | "brick" | "grid"); mặc định [ground, upper, upper]
##   ground, upper  : (cũ) vật liệu tầng trệt / các tầng trên
##   ridge          : "z" (đầu hồi quay ra trước, mặc định) | "x" (sống mái chạy dọc mặt tiền)
##   roof           : "tiles" (mặc định) | "tower" (mái chóp, nhà 2×2) | "none"
##   door_slot      : ô đặt cửa trên mặt +Z (0..width-1), -1 = không cửa
##   door           : "round" | "flat";  door_model: "Door_1" | "Door_4" | "Door_8"
##   window         : "round" | "flat" | "thin";  shutters: "open" | "closed" | "none"
##   windows        : Array các [side, slot, floor] (side: "front","back","left","right")
##   auto_windows   : 0..1 — tự rải cửa sổ (theo hash) lên các ô còn trống, cộng thêm `windows`
##   chimney        : Vector2 (local x,z) hoặc null;  chimney2: dùng ống khói đá thấp
##   vines          : Array các [side, slot] hoặc [side, slot, "Prop_VineN"]
##   balcony        : { side, from, to, floor } — sàn gỗ + lan can + thanh chống, ô giữa thành cửa ban công
##   porch          : { side, from, to, height } — mái hiên gỗ một mái + cột
##   border         : true — viền đá chân móng quanh nhà
##   open           : true — tầng trệt là vòm (Wall_Arch) thay cho tường; closed: Array side vẫn xây tường
##   tower          : tháp đồng hồ (xem _build_tower)
##   parts          : Array spec con { ...spec, offset: Vector3, yaw: độ } — chái/cánh nhà chữ L
##   palette        : { plaster, roof, wood, stone: Color } — vertex color khi gộp (r0_village_builder)
## Node trả về có meta "boxes": Array [Transform3D tâm hộp (local), Vector3 kích thước] cho va chạm/footprint.

const KIT := "res://assets/quaternius/medieval_village/"
const STOREY := 3.12
const CELL := 2.0
const TOON: Shader = preload("res://prototype/shaders/toon.gdshader")
const SIDES := ["front", "back", "left", "right"]

static func build(spec: Dictionary) -> Node3D:
    var house := Node3D.new()
    house.name = str(spec.get("name", "KitHouse"))
    var boxes: Array = []
    _build_part(house, spec, Transform3D.IDENTITY, boxes, 0)
    var index := 1
    for part: Dictionary in spec.get("parts", []):
        var at := Transform3D(Basis(Vector3.UP, deg_to_rad(float(part.get("yaw", 0.0)))),
            part.get("offset", Vector3.ZERO))
        _build_part(house, part, at, boxes, index)
        index += 1
    house.set_meta("boxes", boxes)
    house.set_meta("palette", spec.get("palette", {}))
    return house


static func _build_part(house: Node3D, spec: Dictionary, base: Transform3D, boxes: Array, seed_index: int) -> void:
    var w: int = spec.get("width", 2)
    var d: int = spec.get("depth", 3)
    var floors: int = spec.get("floors", 1)
    var windows: Array = spec.get("windows", [])
    var door_slot: int = spec.get("door_slot", 0)
    var half := Vector2(w * CELL * 0.5, d * CELL * 0.5)
    var materials: Array = spec.get("materials", [])
    var auto: float = spec.get("auto_windows", 0.0)
    var balcony: Dictionary = spec.get("balcony", {})
    var open: bool = spec.get("open", false)
    var closed: Array = spec.get("closed", [])
    var seed := hash(str(spec.get("name", "")) + str(seed_index))
    for level in floors:
        var y := level * STOREY
        var material: String = materials[level] if level < materials.size() else \
            (str(spec.get("ground", "plaster")) if level == 0 else str(spec.get("upper", "plaster")))
        for side: String in SIDES:
            var count := w if side in ["front", "back"] else d
            for slot in count:
                var at := base * _wall_transform(side, slot, count, half, y)
                if level > 0:
                    _place(house, "Wall_BottomCover", at)
                if level == 0 and open and not side in closed:
                    _place(house, "Wall_Arch", at)
                    continue
                var is_door := level == 0 and side == "front" and slot == door_slot
                var on_balcony := not balcony.is_empty() and level == int(balcony.get("floor", 1)) \
                    and side == str(balcony.get("side", "front")) \
                    and slot == (int(balcony.get("from", 0)) + int(balcony.get("to", 0))) / 2
                if is_door or on_balcony:
                    var flat := on_balcony or str(spec.get("door", "round")) == "flat"
                    _place(house, _door_wall(material, flat), at)
                    var model := ("Door_4" if on_balcony else str(spec.get("door_model", "Door_1"))) \
                        + ("_Flat" if flat else "_Round")
                    _place(house, model, at * Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.0, 0.0)))
                    continue
                var window := _has_window(windows, side, slot, level)
                if not window and auto > 0.0:
                    var h := absi(hash(Vector3i(seed, SIDES.find(side) * 16 + slot, level)))
                    window = float(h % 1000) * 0.001 < auto
                if window:
                    var style: String = spec.get("window", "round")
                    _place(house, _window_wall(material, style), at)
                    _place(house, _window_frame(style), at)
                    var shutters: String = spec.get("shutters", "open")
                    if shutters != "none":
                        _place(house, _shutters(style, shutters == "open"), at)
                else:
                    _place(house, _wall_name(material), at)
        var corner_piece := "Corner_Exterior_Wood"
        if open and level == 0:
            corner_piece = "Corner_ExteriorWide_Wood"
        for corner in 4:
            var sx := 1.0 if corner in [0, 3] else -1.0
            var sz := 1.0 if corner < 2 else -1.0
            var yaw := [0.0, -PI * 0.5, PI, PI * 0.5][corner] as float
            _place(house, corner_piece,
                base * Transform3D(Basis(Vector3.UP, yaw), Vector3(sx * half.x, y, sz * half.y)))
    var top := floors * STOREY
    var roof: String = spec.get("roof", "tiles")
    var ridge_x: bool = str(spec.get("ridge", "z")) == "x"
    if roof == "tiles":
        if ridge_x:
            _place(house, "Roof_RoundTiles_%dx%d" % [d * 2, w * 2],
                base * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, top, 0.0)))
            var gable_x := "Roof_Front_Brick%d" % (d * 2)
            _place(house, gable_x, base * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(half.x, top, 0.0)))
            _place(house, gable_x, base * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-half.x, top, 0.0)))
        else:
            _place(house, "Roof_RoundTiles_%dx%d" % [w * 2, d * 2], base * Transform3D(Basis.IDENTITY, Vector3(0.0, top, 0.0)))
            var gable := "Roof_Front_Brick%d" % (w * 2)
            _place(house, gable, base * Transform3D(Basis.IDENTITY, Vector3(0.0, top, half.y)))
            _place(house, gable, base * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, top, -half.y)))
    elif roof == "tower":
        _place(house, "Roof_Tower_RoundTiles", base * Transform3D(Basis.IDENTITY, Vector3(0.0, top, 0.0)))
    var chimney: Variant = spec.get("chimney", null)
    if chimney is Vector2:
        var tall: bool = not spec.get("chimney2", false)
        _place(house, "Prop_Chimney" if tall else "Prop_Chimney2",
            base * Transform3D(Basis.IDENTITY, Vector3(chimney.x, top - 0.6, chimney.y)))
    for vine: Array in spec.get("vines", []):
        var count := w if vine[0] in ["front", "back"] else d
        var piece: String = vine[2] if vine.size() > 2 else "Prop_Vine1"
        _place(house, piece, base * _wall_transform(vine[0], vine[1], count, half, STOREY)
            * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.16)))
    if not balcony.is_empty():
        _build_balcony(house, balcony, w, d, half, base)
    var porch: Dictionary = spec.get("porch", {})
    if not porch.is_empty():
        _build_porch(house, porch, w, d, half, base)
    if spec.get("border", false):
        _build_border(house, w, d, half, base)
    var tower: Variant = spec.get("tower", null)
    if tower is Dictionary:
        _build_tower(house, tower, top, base)
    var size := Vector3(half.x * 2.0, top, half.y * 2.0)
    boxes.append([base * Transform3D(Basis.IDENTITY, Vector3(0.0, top * 0.5, 0.0)), size])


## Ban công tầng trên: sàn gỗ sâu 1 m, lan can, thanh chống chéo dưới mỗi mép ô.
static func _build_balcony(house: Node3D, balcony: Dictionary, w: int, d: int, half: Vector2, base: Transform3D) -> void:
    var side: String = balcony.get("side", "front")
    var count := w if side in ["front", "back"] else d
    var y := int(balcony.get("floor", 1)) * STOREY
    var first: int = balcony.get("from", 0)
    var last: int = balcony.get("to", count - 1)
    for slot in range(first, last + 1):
        var at := base * _wall_transform(side, slot, count, half, y)
        _place(house, "Floor_WoodDark_Half3", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.0)))
        _place(house, "Balcony_Cross_Straight", at)
        for edge: float in ([-0.9, 0.9] if slot == first and slot == last else ([-0.9] if slot == first else ([0.9] if slot == last else []))):
            _place(house, "Prop_Support", base * _wall_transform(side, slot, count, half, y - STOREY)
                * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.52)), Vector3(edge, 0.0, 0.0)))
    # Thành bên hai đầu ban công.
    for end: int in [first, last]:
        var sign := -1.0 if end == first else 1.0
        var at := base * _wall_transform(side, end, count, half, y)
        # Lan can gốc chạy theo X ở z≈1: thu nửa chiều dài, xoay 90° về mép ô, đẩy ra giữa sàn.
        _place(house, "Balcony_Cross_Straight", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.5))
            * Transform3D(Basis(Vector3.UP, sign * PI * 0.5).scaled_local(Vector3(0.5, 1.0, 1.0)), Vector3.ZERO))


## Mái hiên một mái bằng gỗ (Roof_Wooden_2x1) dọc một mặt tường, cột gỗ ở mép ngoài.
static func _build_porch(house: Node3D, porch: Dictionary, w: int, d: int, half: Vector2, base: Transform3D) -> void:
    var side: String = porch.get("side", "front")
    var count := w if side in ["front", "back"] else d
    var first: int = porch.get("from", 0)
    var last: int = porch.get("to", count - 1)
    var height: float = porch.get("height", 2.2)
    for slot in range(first, last + 1):
        var at := base * _wall_transform(side, slot, count, half, height)
        var piece := "Roof_Wooden_2x1"
        if first != last:
            piece = "Roof_Wooden_2x1_L" if slot == first else ("Roof_Wooden_2x1_R" if slot == last else "Roof_Wooden_2x1_Middle")
            if piece == "Roof_Wooden_2x1_Middle":
                piece = "Roof_Wooden_2x1_Center"
        _place(house, piece, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.1)))
    var post_scale := (height - 0.1) / 3.0
    for k in range(first, last + 2):
        var slot := mini(k, last)
        var edge := -1.0 if k <= last else 1.0
        _place(house, "Corner_ExteriorWide_Wood", base * _wall_transform(side, slot, count, half, 0.0)
            * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, post_scale, 1.0)), Vector3(edge * 0.92, 0.0, 1.42)))


## Viền đá thấp quanh chân móng.
static func _build_border(house: Node3D, w: int, d: int, half: Vector2, base: Transform3D) -> void:
    for side: String in SIDES:
        var count := w if side in ["front", "back"] else d
        for slot in count:
            _place(house, "Prop_ExteriorBorder_Straight1" if slot % 2 == 0 else "Prop_ExteriorBorder_Straight2",
                base * _wall_transform(side, slot, count, half, 0.0) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.09)))
    for corner in 4:
        var sx := 1.0 if corner in [0, 3] else -1.0
        var sz := 1.0 if corner < 2 else -1.0
        var yaw := [PI * 0.5, 0.0, -PI * 0.5, PI][corner] as float
        _place(house, "Prop_ExteriorBorder_Corner",
            base * Transform3D(Basis(Vector3.UP, yaw), Vector3(sx * (half.x + 0.09), 0.0, sz * (half.y + 0.09))))


## Tháp đồng hồ 2×2 ô nhô lên từ nóc mái (sống mái chạy theo Z).
## tower: { z: tâm tháp theo Z (lùi sau đầu hồi), lift: chân tháp cao hơn đỉnh tường (chìm trong mái),
##          storeys: số tầng tháp, clocks: Array mặt có đồng hồ ("front","back","left","right") }
static func _build_tower(house: Node3D, tower: Dictionary, top: float, base: Transform3D = Transform3D.IDENTITY) -> void:
    var half := Vector2(CELL, CELL)
    var bottom: float = top + float(tower.get("lift", 1.56))
    var storeys: int = tower.get("storeys", 2)
    var shift := base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, float(tower.get("z", 0.0))))
    var clocks: Array = tower.get("clocks", ["front"])
    for level in storeys:
        var y := bottom + level * STOREY
        var clock_level := level == storeys - 1
        for side: String in SIDES:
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
    var clock_y := bottom + (storeys - 1) * STOREY + STOREY * 0.52
    for side: String in clocks:
        # tâm mặt tường 4 m = mép chung của 2 mảnh tường; mặt ngoài tường ở +0,10
        var face := shift * _wall_transform(side, 0, 2, half, clock_y) \
            * Transform3D(Basis.IDENTITY, Vector3(CELL * 0.5, 0.0, 0.12))
        house.add_child(_clock(face))
    _place(house, "Roof_Tower_RoundTiles",
        shift * Transform3D(Basis.IDENTITY, Vector3(0.0, bottom + storeys * STOREY, 0.0)))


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


static func _wall_name(material: String) -> String:
    match material:
        "brick":
            return "Wall_UnevenBrick_Straight"
        "grid":
            return "Wall_Plaster_WoodGrid"
        _:
            return "Wall_Plaster_Straight"


static func _door_wall(material: String, flat: bool) -> String:
    var prefix := "Wall_UnevenBrick" if material == "brick" else "Wall_Plaster"
    return prefix + ("_Door_Flat" if flat else "_Door_Round")


static func _window_wall(material: String, style: String) -> String:
    var prefix := "Wall_UnevenBrick" if material == "brick" else "Wall_Plaster"
    match style:
        "flat":
            return prefix + "_Window_Wide_Flat"
        "thin":
            return prefix + "_Window_Thin_Round"
        _:
            return prefix + "_Window_Wide_Round"


static func _window_frame(style: String) -> String:
    match style:
        "flat":
            return "Window_Wide_Flat1"
        "thin":
            return "Window_Thin_Round1"
        _:
            return "Window_Wide_Round1"


static func _shutters(style: String, open: bool) -> String:
    var state := "_Open" if open else "_Closed"
    match style:
        "flat":
            return "WindowShutters_Wide_Flat" + state
        "thin":
            return "WindowShutters_Thin_Round" + state
        _:
            return "WindowShutters_Wide_Round" + state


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


static var _cache: Dictionary = {}

static func _place(parent: Node3D, piece: String, at: Transform3D) -> void:
    var packed: PackedScene = _cache.get(piece)
    if packed == null:
        packed = load(KIT + piece + ".gltf") as PackedScene
        if packed == null:
            push_warning("MegaKit thiếu mảnh: " + piece)
            return
        _cache[piece] = packed
    var node := packed.instantiate() as Node3D
    node.name = piece
    node.transform = at
    parent.add_child(node, true)
