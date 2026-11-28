extends "res://prototype/world/regions/region_builder.gd"

const Library := preload("res://world/rooms/room_library.gd")
const DATA_PATH := "res://data/world/dungeons.json"
const OPEN_COLOR := Color("#FCE3A0")

var dungeon_map: MapAreaScript
var room_specs: Array[Dictionary] = []
var rooms: Dictionary[String, Library] = {}
var gates: Dictionary[String, Dictionary] = {}
var torches: Array[Node3D] = []
var puzzle_labels: Array[Label3D] = []
var puzzle_order: Array[int] = []
var puzzle_element := ""
var puzzle_progress := 0
var puzzle_hint: Label3D
var chest: Node3D
var _chest_label: Label3D

func build(host: Node3D, capture: bool = false) -> void:
    dungeon_map = host.dungeon_map
    dungeon_map.features.clear()
    name = "HamHaiDang"
    position = host.DUNGEON_ORIGIN
    host.add_child(self)
    var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    room_specs.assign(parsed["lighthouse"]["rooms"])
    for spec: Dictionary in room_specs:
        var room := Library.new()
        var id: String = spec["id"]
        room.name = id
        room.position = as_position(spec["center"])
        add_child(room)
        room.build(str(spec["template"]), spec["doors"], dungeon_map)
        rooms[id] = room
        if spec.has("puzzle"):
            _build_puzzle(room, spec["puzzle"])
        if spec.has("reward"):
            chest = room.piece("chest_gold", as_position(spec["reward"]["at"]))
            _chest_label = _label(room, "Rương Hải Đăng", chest.position + Vector3.UP * 1.5)
    for spec: Dictionary in room_specs:
        var room: Library = rooms[str(spec["id"])]
        for side: String in spec["doors"]:
            var next: String = spec["doors"][side]
            if room_specs.find(spec) < _room_index(next):
                _build_gate(room, side, str(spec["id"]), capture)
    _label(rooms["combat_small"], "HẦM HẢI ĐĂNG", Vector3(-3.7, 2.55, 3.3))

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
    var bar_material := _material(Color("#504752"))
    for i in 7:
        _gate_bar(bars, bar_material, Vector3(-1.5 + 0.5 * i, 1.35, 0), Vector3(0.12, 2.7, 0.16))
    for height: float in [0.45, 2.15]:
        _gate_bar(bars, bar_material, Vector3(0, height, 0), Vector3(3.25, 0.15, 0.21))
    gates[id] = {"collision": collision, "bars": bars, "open": false}
    if capture:
        set_gate_open(id, true)

func _gate_bar(parent: Node3D, material: Material, at: Vector3, extent: Vector3) -> void:
    var mesh := BoxMesh.new()
    mesh.size = extent
    mesh.material = material
    var bar := MeshInstance3D.new()
    bar.position = at
    bar.mesh = mesh
    parent.add_child(bar)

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
    puzzle_hint = _label(room, "", Vector3(0, 2.95, -4.4))
    for coords: Array in spec["torches"]:
        var at := as_position(coords)
        torches.append(room.piece("torch", at))
        puzzle_labels.append(_label(room, str(torches.size()), at + Vector3.UP * 1.95))

func show_puzzle_hint(native: String) -> void:
    var required := native if puzzle_element == "native" else puzzle_element
    var numbers := PackedStringArray()
    for index: int in puzzle_order:
        numbers.append(str(index + 1))
    puzzle_hint.text = "Dùng đòn %s vào đuốc %s" % [Elements.display_name(required), " → ".join(numbers)]
    puzzle_hint.modulate = Elements.color(required)

func strike_torch(origin: Vector3, direction: Vector3, reach: float, area: bool,
        element: String, native: String) -> bool:
    if puzzle_progress >= puzzle_order.size() or room_at(origin) != "puzzle":
        return false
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
        return false
    var at := torches[nearest].global_position + Vector3.UP * 1.42
    var required := native if puzzle_element == "native" else puzzle_element
    if element != required or nearest != puzzle_order[puzzle_progress]:
        restore_puzzle(false)
        KenneyFX.sprite(self, "spark_04", at, Color("#FF7666"), 1.2, 0.38)
        return false
    puzzle_progress += 1
    _set_torch(nearest, true)
    KenneyFX.sprite(self, "flare_01", at, Elements.color(element), 1.5, 0.5)
    return puzzle_progress == puzzle_order.size()

func restore_puzzle(solved: bool) -> void:
    puzzle_progress = puzzle_order.size() if solved else 0
    for i in torches.size():
        _set_torch(i, solved)

func _set_torch(index: int, lit: bool) -> void:
    var torch := torches[index]
    var flame := torch.get_node_or_null("PuzzleFlame") as Node3D
    if lit and flame == null:
        var room: Library = rooms["puzzle"]
        flame = room.piece("torch_lit", torch.position)
        flame.name = "PuzzleFlame"
        flame.reparent(torch)
    if flame != null:
        flame.visible = lit
    puzzle_labels[index].modulate = OPEN_COLOR if lit else Color.WHITE

func mark_chest(claimed: bool) -> void:
    _chest_label.text = "Rương đã mở" if claimed else "Rương Hải Đăng"
    _chest_label.modulate = Color("#B5ABA6") if claimed else OPEN_COLOR
    var lid := chest.find_child("chest_gold_lid", true, false) as Node3D
    if lid != null:
        lid.rotation_degrees.x = -65.0 if claimed else 0.0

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
