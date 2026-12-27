extends "res://prototype/world/regions/region_builder.gd"

const Library := preload("res://world/rooms/room_library.gd")
const DATA_PATH := "res://data/world/dungeons.json"
const OPEN_COLOR := Color("#FCE3A0")
const TORCH_FLAME := preload("res://assets/vfx/kenney_particles/flame_01.png")

enum TorchStrike { MISSED, WRONG_ELEMENT, WRONG_ORDER, LIT, SOLVED }

var dungeon_map: MapAreaScript
var room_specs: Array[Dictionary] = []
var rooms: Dictionary[String, Library] = {}
var gates: Dictionary[String, Dictionary] = {}
var torches: Array[Node3D] = []
var puzzle_labels: Array[Label3D] = []
var puzzle_flames: Array[Sprite3D] = []
var puzzle_order: Array[int] = []
var puzzle_element := ""
var puzzle_progress := 0
var chest: TreasureChest
var _chest_label: Label3D

var title := "Hầm Hải Đăng"
var first_room := ""
var dungeon_key := "lighthouse"

func build(host: Node3D, capture: bool = false) -> void:
    build_dungeon(host, "lighthouse", host.DUNGEON_ORIGIN, host.dungeon_map, "Hầm Hải Đăng", capture)

## Dựng một hầm bất kỳ trong dungeons.json tại `origin` (Hải Đăng hoặc hầm vùng R2–R9).
func build_dungeon(host: Node3D, key: String, origin: Vector3, map: MapAreaScript, dungeon_title: String,
        capture: bool = false) -> void:
    dungeon_map = map
    dungeon_map.features.clear()
    dungeon_key = key
    title = dungeon_title
    name = "HamHaiDang" if key == "lighthouse" else "Ham_" + key
    position = origin
    host.add_child(self)
    room_specs.assign(load_spec(key)["rooms"])
    first_room = str(room_specs[0]["id"])
    for spec: Dictionary in room_specs:
        var room := Library.new()
        var id: String = spec["id"]
        room.name = id
        room.position = as_position(spec["center"])
        add_child(room)
        room.build(str(spec["template"]), spec["doors"], dungeon_map, key)
        rooms[id] = room
        if spec.has("puzzle"):
            _build_puzzle(room, spec["puzzle"])
        if spec.has("reward"):
            chest = TreasureChest.new()
            chest.position = as_position(spec["reward"]["at"])
            room.add_child(chest)
            chest.build(Color("#F7D59F"))
            room.collision_box(chest.position + Vector3.UP * 0.32, Vector3(1.4, 0.64, 1.0))
            _chest_label = _label(room, _chest_title(), chest.position + Vector3.UP * 1.5)
    _batch_static_geometry()
    for spec: Dictionary in room_specs:
        var room: Library = rooms[str(spec["id"])]
        for side: String in spec["doors"]:
            var next: String = spec["doors"][side]
            if room_specs.find(spec) < _room_index(next):
                _build_gate(room, side, str(spec["id"]), capture)
    _label(rooms[first_room], Loc.t(title).to_upper(), Vector3(-3.7, 2.55, 3.3))

static func load_spec(key: String) -> Dictionary:
    var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    return parsed.get(key, {})

func _batch_static_geometry() -> void:
    for id: String in rooms:
        var room: Library = rooms[id]
        var to_room := room.global_transform.affine_inverse()
        var groups: Dictionary = {}
        for child in room.get_children():
            var asset := str(child.get_meta("dungeon_asset", ""))
            if asset.is_empty():
                continue
            var root := child as Node3D
            if root == null:
                continue
            var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
            for mesh_index in meshes.size():
                var mesh_node := meshes[mesh_index] as MeshInstance3D
                if mesh_node == null or mesh_node.mesh == null:
                    continue
                var key := "%s|%d" % [asset, mesh_index]
                if not groups.has(key):
                    groups[key] = {"mesh": mesh_node.mesh, "material": mesh_node.material_override,
                        "asset": asset, "transforms": []}
                var group: Dictionary = groups[key]
                (group["transforms"] as Array).append(to_room * mesh_node.global_transform)
            room.remove_child(root)
            root.free()
        for key: String in groups:
            var group: Dictionary = groups[key]
            var transforms: Array = group["transforms"]
            var multi := MultiMesh.new()
            multi.transform_format = MultiMesh.TRANSFORM_3D
            multi.mesh = group["mesh"]
            multi.instance_count = transforms.size()
            for index in transforms.size():
                multi.set_instance_transform(index, transforms[index])
            var instance := MultiMeshInstance3D.new()
            instance.name = "Static_%s" % key.replace("|", "_")
            instance.multimesh = multi
            instance.material_override = group["material"]
            var asset: String = group["asset"]
            var batched_material := instance.material_override as ShaderMaterial
            if batched_material != null and not asset.contains("|"):
                batched_material.set_shader_parameter("occlusion_enabled", asset.begins_with("wall") or asset == "column")
            room.add_child(instance)

func set_room_visibility(current: String) -> void:
    var spec := spec_for(current)
    var doors: Dictionary = spec.get("doors", {})
    var neighbors := doors.values()
    for id: String in rooms:
        rooms[id].visible = id == current or id in neighbors

static func as_position(coords: Array) -> Vector3:
    return Vector3(float(coords[0]), 0.0, float(coords[1]))

func spec_for(id: String) -> Dictionary:
    var index := _room_index(id)
    return room_specs[index] if index >= 0 else {}

func _room_index(id: String) -> int:
    for i in room_specs.size():
        if room_specs[i]["id"] == id:
            return i
    return -1

func room_at(at: Vector3, inset: float = 0.0) -> String:
    for id: String in rooms:
        var room := rooms[id]
        var local := room.to_local(at)
        if absf(local.x) < room.size.x * 0.5 - inset and absf(local.z) < room.size.y * 0.5 - inset:
            return id
    return ""

func _build_gate(room: Library, side: String, id: String, capture: bool) -> void:
    var at := room.connector(side)
    var ns := side in ["N", "S"]
    var collision := room.collision_box(at + Vector3.UP * 1.6,
        Vector3(Library.DOOR_WIDTH if ns else 0.28, 3.2, 0.28 if ns else Library.DOOR_WIDTH))
    var bars := Node3D.new()
    bars.position = at
    bars.rotation_degrees.y = 0.0 if ns else 90.0
    room.add_child(bars)
    var gate_packed := load(Library.CUSTOM_DIR + "dng_gate_portcullis.glb") as PackedScene
    if gate_packed != null:
        var gate_inst := gate_packed.instantiate() as Node3D
        var gate_mat := Library.make_arch_material(dungeon_key, "gate")
        for child in gate_inst.find_children("*", "MeshInstance3D", true, false):
            var mi := child as MeshInstance3D
            mi.material_override = gate_mat
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        bars.add_child(gate_inst)
    else:
        var bar_mesh := BoxMesh.new()
        bar_mesh.material = _material(Color("#504752"))
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = bar_mesh
        multi.instance_count = 9
        for i in 7:
            multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.12, 2.7, 0.16)),
                Vector3(-1.5 + 0.5 * i, 1.35, 0)))
        multi.set_instance_transform(7, Transform3D(Basis.from_scale(Vector3(3.25, 0.15, 0.21)), Vector3(0, 0.45, 0)))
        multi.set_instance_transform(8, Transform3D(Basis.from_scale(Vector3(3.25, 0.15, 0.21)), Vector3(0, 2.15, 0)))
        var bar_instances := MultiMeshInstance3D.new()
        bar_instances.multimesh = multi
        bars.add_child(bar_instances)
    gates[id] = {"collision": collision, "bars": bars, "open": false}
    if capture:
        set_gate_open(id, true)

func gate_open(id: String) -> bool:
    return bool(gates.get(id, {}).get("open", false))

func set_gate_open(id: String, open: bool, animate: bool = false) -> void:
    if not gates.has(id) or gate_open(id) == open:
        return
    var gate: Dictionary = gates[id]
    gate["open"] = open
    var collision: CollisionShape3D = gate["collision"]
    collision.set_deferred("disabled", open)
    var bars: Node3D = gate["bars"]
    var previous: Tween = gate.get("tween")
    if previous != null:
        previous.kill()
    if not animate:
        bars.position.y = 2.9 if open else 0.0
        bars.visible = not open
        return
    bars.show()
    Sfx.at(&"door_open" if open else &"door_close", collision.global_position)
    var tween := bars.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    gate["tween"] = tween
    tween.tween_property(bars, "position:y", 2.9 if open else 0.0, 0.48)
    if open:
        tween.tween_callback(bars.hide)
        var at := collision.global_position - Vector3.UP * 1.6
        KenneyFX.sprite(self, "light_01", at, OPEN_COLOR, 2.9, 0.65, true)
        _play_gate_chime(at)

func _play_gate_chime(at: Vector3) -> void:
    var audio := AudioStreamPlayer3D.new()
    audio.stream = preload("res://world/rooms/gate_chime.wav")
    audio.bus = &"SFX"
    audio.volume_db = -10.0
    audio.max_distance = 22.0
    add_child(audio)
    audio.global_position = at + Vector3.UP
    audio.finished.connect(audio.queue_free)
    audio.play()

func _build_puzzle(room: Library, spec: Dictionary) -> void:
    puzzle_element = str(spec["element"])
    for index: Variant in spec["order"]:
        puzzle_order.append(int(index))
    for coords: Array in spec["torches"]:
        var at := as_position(coords)
        var torch_node := room.piece("torch", at, 0.0, true)
        torches.append(torch_node)
        var label := _label(room, str(torches.size()), at + Vector3.UP * 1.65)
        label.font = CozyTheme.font(true, 800)
        puzzle_labels.append(label)
        var flame := Sprite3D.new()
        flame.name = "PuzzleFlame"
        flame.texture = TORCH_FLAME
        flame.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        flame.pixel_size = 0.72 / float(TORCH_FLAME.get_height())
        flame.position = Vector3.UP * 0.97
        flame.visible = false
        torch_node.add_child(flame)
        puzzle_flames.append(flame)

func puzzle_required_element(native: String) -> String:
    return native if puzzle_element == "native" else puzzle_element

func puzzle_order_text() -> String:
    var numbers := PackedStringArray()
    for index: int in puzzle_order:
        numbers.append(str(index + 1))
    return " → ".join(numbers)

func strike_torch(origin: Vector3, direction: Vector3, reach: float, area: bool,
        element: String, required: String) -> TorchStrike:
    if torches.is_empty() or puzzle_progress >= puzzle_order.size() or room_at(origin) != "puzzle":
        return TorchStrike.MISSED
    var nearest := -1
    var best_distance := reach
    var forward := Vector2(direction.x, direction.z).normalized()
    for i in torches.size():
        var offset := torches[i].global_position - origin
        var flat := Vector2(offset.x, offset.z)
        if flat.length() < best_distance and (area or flat.length() < 0.9 or flat.normalized().dot(forward) > 0.72):
            nearest = i
            best_distance = flat.length()
    if nearest < 0:
        return TorchStrike.MISSED
    var at := torches[nearest].global_position + Vector3.UP * 1.42
    if element != required or nearest != puzzle_order[puzzle_progress]:
        restore_puzzle(false, required)
        KenneyFX.sprite(self, "spark_04", at, Color("#FF7666"), 1.2, 0.38)
        Sfx.at(&"puzzle_fail", at)
        return TorchStrike.WRONG_ELEMENT if element != required else TorchStrike.WRONG_ORDER
    puzzle_progress += 1
    _set_torch(nearest, true, Elements.color(required))
    Sfx.at(&"torch_light", at)
    KenneyFX.sprite(self, "flare_01", at, Elements.color(element), 1.5, 0.5)
    return TorchStrike.SOLVED if puzzle_progress == puzzle_order.size() else TorchStrike.LIT

func restore_puzzle(solved: bool, required: String) -> void:
    if torches.is_empty():
        return
    puzzle_progress = puzzle_order.size() if solved else 0
    var color := Elements.color(required)
    for i in torches.size():
        _set_torch(i, solved, color)

func _set_torch(index: int, lit: bool, color: Color) -> void:
    puzzle_flames[index].modulate = color
    puzzle_flames[index].visible = lit
    puzzle_labels[index].modulate = color.lightened(0.24) if lit else Color.WHITE

## Dịch từng phần rồi mới ghép: chuỗi ghép sẵn không có trong bảng dịch.
func _chest_title() -> String:
    return Loc.t("Rương thưởng · ") + Loc.t(title)

func mark_chest(claimed: bool, animate: bool = false) -> void:
    _chest_label.text = "Rương đã mở" if claimed else _chest_title()
    _chest_label.modulate = Color("#B5ABA6") if claimed else OPEN_COLOR
    chest.set_open(claimed, animate)

func boss_gate_position() -> Vector3:
    var bars: Node3D = gates["reward"]["bars"]
    return bars.global_position


func _label(room: Node3D, title: String, at: Vector3) -> Label3D:
    var label := Label3D.new()
    label.text = title
    label.font_size = 45
    label.outline_size = 11
    label.pixel_size = 0.0075
    label.position = at
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    room.add_child(label)
    return label
