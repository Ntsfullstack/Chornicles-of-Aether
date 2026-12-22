class_name RaceFolk
extends Node3D
## Dân Elf/Orc rải khắp các vùng (data/world/race_folk.json): đứng làm việc hoặc đi tuần,
## nói chuyện khi người chơi lại gần. Mặt đất được dò khi người chơi tới gần (địa hình tải theo ô).

const Resident := preload("res://prototype/world/village_resident.gd")
const DATA := "res://data/world/race_folk.json"
const BODY_SCALE := 1.3
const SNAP_RADIUS := 60.0
const SPEECH_RADIUS := 4.5

var interactions: Array[Dictionary] = []
var folk: Array[Dictionary] = []
var _host: Node


## Dân chưa sinh theo vùng (vùng R2–R9 dựng lười): region_id -> [entry]. Sinh khi vùng dựng (spawn_region).
var _pending: Dictionary = {}


## regions: các vùng sinh dân ngay. Rỗng = sinh toàn bộ (tool/chụp ảnh cũ).
func build(host: Node, regions: Array = []) -> void:
    _host = host
    name = "RaceFolk"
    host.add_child(self)
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
    for entry: Dictionary in data.get("folk", []):
        var region: String = str(entry.get("region", ""))
        if regions.is_empty() or regions.has(region):
            _spawn(entry)
        else:
            if not _pending.has(region):
                _pending[region] = []
            (_pending[region] as Array).append(entry)


## Sinh dân của một vùng vừa dựng; trả về các tương tác mới để host nối vào danh sách NPC.
func spawn_region(region_id: String) -> Array[Dictionary]:
    var added: Array[Dictionary] = []
    if not _pending.has(region_id):
        return added
    var before: int = interactions.size()
    for entry: Dictionary in _pending[region_id]:
        _spawn(entry)
    _pending.erase(region_id)
    for i: int in range(before, interactions.size()):
        added.append(interactions[i])
    return added


## Vị trí dự kiến của dân chưa sinh (mũi tên nhiệm vụ trỏ tới khi vùng chưa dựng).
func pending_position(npc_name: String) -> Vector3:
    for region: String in _pending:
        for entry: Dictionary in _pending[region]:
            if str(entry.get("name", "")) == npc_name:
                var at: Array = entry["pos"]
                return Vector3(float(at[0]), 0.0, float(at[1]))
    return Vector3.INF


func _spawn(entry: Dictionary) -> void:
    var npc: Resident = Resident.new()
    npc.name = str(entry["id"])
    var at: Array = entry["pos"]
    npc.position = Vector3(float(at[0]), 0.0, float(at[1]))
    npc.rotation_degrees.y = float(entry.get("yaw", 0.0))
    npc.scale = Vector3.ONE * BODY_SCALE
    npc.activity = str(entry.get("activity", "Idle_A"))
    var lines: Array[String] = []
    for line: Variant in entry.get("lines", ["..."]):
        lines.append(str(line))
    npc.before_boss = lines
    npc.after_boss = lines
    npc.visible = false
    add_child(npc)
    if not npc.configure_race(str(entry["race"]), str(entry.get("outfit", ""))):
        npc.queue_free()
        return
    npc.setup_speech()
    npc.speech_offset = 2.55
    var label := Label3D.new()
    label.name = "NameTag"
    label.text = "%s\n%s" % [str(entry["name"]), str(entry.get("title", ""))]
    label.position.y = 2.15
    label.modulate = CozyTheme.CREAM
    label.outline_modulate = CozyTheme.OUTLINE
    label.outline_size = 8
    label.font_size = 26
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    npc.add_child(label)
    var route: Array = entry.get("route", [])
    var patrol: bool = route.size() > 1
    if patrol:
        for point: Array in route:
            npc.waypoints.append(Vector3(float(point[0]), 0.0, float(point[1])))
        npc.motion_clip = "Walking_A"
        npc.motion_speed = 1.2
        npc.stop_seconds = 3.0
    var record: Dictionary = {"node": npc, "entry": entry, "snapped": false, "patrol": patrol, "spoken": 0, "ground_clock": 0.0}
    folk.append(record)
    var interaction: Dictionary = {"node": npc, "npc_name": str(entry["name"]), "prompt": "Nói chuyện",
        "action": _talk.bind(record)}
    if not patrol:
        interaction["home_yaw"] = npc.rotation.y
    interactions.append(interaction)


func _talk(record: Dictionary) -> void:
    var entry: Dictionary = record["entry"]
    var lines: Array = entry.get("lines", ["..."])
    var line: String = "%s: %s" % [str(entry["name"]), str(lines[int(record["spoken"]) % lines.size()])]
    record["spoken"] = int(record["spoken"]) + 1
    if _host.has_method("_talk_to_quest_npc"):
        _host._talk_to_quest_npc(str(entry["name"]), _host._show_combat_text.bind(line))


func update(delta: float, viewer: Vector3) -> void:
    var nearest: Resident = null
    var nearest_d: float = SPEECH_RADIUS * SPEECH_RADIUS
    for record: Dictionary in folk:
        var npc: Resident = record["node"]
        if not is_instance_valid(npc):
            continue
        var flat := Vector2(npc.position.x - viewer.x, npc.position.z - viewer.z)
        var far: bool = flat.length_squared() > SNAP_RADIUS * SNAP_RADIUS
        if not record["snapped"]:
            if far:
                continue
            var ground: Vector3 = _ground_at(npc.position)
            if not ground.is_finite():
                continue
            npc.position.y = ground.y
            for i: int in npc.waypoints.size():
                npc.waypoints[i].y = ground.y
            npc.visible = true
            record["snapped"] = true
        if far:
            if npc.animation_player.is_playing():
                npc.animation_player.pause()
            continue
        npc.update_activity(delta, viewer)
        if record["patrol"]:
            # Đi tuần trên địa hình dốc: dò lại mặt đất 4 lần/giây.
            record["ground_clock"] = float(record["ground_clock"]) - delta
            if float(record["ground_clock"]) <= 0.0:
                record["ground_clock"] = 0.25
                var under: Vector3 = _ground_at(npc.position, false)
                if under.is_finite():
                    npc.position.y = under.y
                    for i: int in npc.waypoints.size():
                        npc.waypoints[i].y = under.y
        if flat.length_squared() < nearest_d:
            nearest_d = flat.length_squared()
            nearest = npc
    for record: Dictionary in folk:
        var npc: Resident = record["node"]
        if is_instance_valid(npc) and npc.speech != null and (npc.speech.visible or npc == nearest):
            npc.update_speech(delta, npc == nearest, false)


func _ground_at(at: Vector3, from_top: bool = true) -> Vector3:
    var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
    var exclude: Array[RID] = []
    var player: Variant = _host.get("player")
    if player is CollisionObject3D:
        exclude.append((player as CollisionObject3D).get_rid())
    for mask: int in [8, 1]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 400.0 if from_top else at.y + 2.5, at.z), Vector3(at.x, -200.0, at.z), mask)
        ray.exclude = exclude
        var hit: Dictionary = space.intersect_ray(ray)
        if not hit.is_empty():
            return hit["position"]
    return Vector3.INF
