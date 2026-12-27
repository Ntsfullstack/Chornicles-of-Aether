class_name PerfProbe
extends Node
## Chế độ --perf: in FPS/khung hình chậm nhất/draw call/bộ nhớ mỗi 5 giây.
## Cứ STAY giây lại dịch chuyển nhân vật sang vùng kế tiếp (R1→R7), bất tử và tự đánh
## quái gần nhất để có VFX; cuối cùng in bảng tóm tắt FPS theo vùng rồi thoát.

const INTERVAL := 5.0
## false = chỉ ghi số liệu mỗi PASSIVE_INTERVAL giây (bản debug trên điện thoại), không dịch chuyển/tự đánh.
var tour: bool = true
const PASSIVE_INTERVAL := 10.0
const STAY := 20.0
const REGIONS: Array[String] = ["r0_village", "r1_forest", "r2_coast", "r3_swamp", "r8_mushroom", "r4_peak", "r9_snowfield", "r5_isles", "r6_temple", "r7_highland", "r10_glass", "r11_abyss"]

var _elapsed: float = 0.0
var _frames: int = 0
var _worst: float = 0.0
var _total: float = 0.0
var _game: Node
var _region_index: int = -1
var _region_clock: float = 0.0
var _region_frames: int = 0
var _region_time: float = 0.0
var _region_worst: float = 0.0
var _summary: Array[String] = []
var _attack_clock: float = 0.0


func _process(delta: float) -> void:
    _total += delta
    if tour:
        _tour(delta)
    _elapsed += delta
    _frames += 1
    _worst = maxf(_worst, delta)
    if _elapsed < (INTERVAL if tour else PASSIVE_INTERVAL):
        return
    var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    var mem: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
    var vmem: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
    print("[perf] t=%.0fs %s fps=%.1f worst=%.0fms draws=%d prims=%dk mem=%.0fMB vram=%.0fMB nodes=%d proc=%.1fms phys=%.1fms bodies=%d pairs=%d enemies=%d" % [
        _total, _region_name(), _frames / _elapsed, _worst * 1000.0, draws, prims / 1000, mem, vmem,
        int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
        Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
        Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
        int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
        int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
        _enemy_count()])
    _elapsed = 0.0
    _frames = 0
    _worst = 0.0


func _region_name() -> String:
    if not tour:
        var game: Node = get_tree().root.find_child("PrototypeMain", true, false)
        if game != null and game.has_method("_current_map_area"):
            var area: Object = game.call("_current_map_area")
            if area != null:
                return "%s gfx=%s" % [str(area.get("region_id")), GraphicsSettings.current()]
        return "menu"
    return REGIONS[_region_index] if _region_index >= 0 and _region_index < REGIONS.size() else "-"


func _tour(delta: float) -> void:
    if _game == null:
        _game = get_parent().get_node_or_null("PrototypeMain")
        if _game == null:
            for child: Node in get_parent().get_children():
                if child.get("player") != null:
                    _game = child
        if _game == null or _game.get("player") == null:
            _game = null
            return
        _region_clock = STAY  # vào vùng đầu ngay
    var player: PrototypePlayer = _game.get("player")
    if player == null:
        return
    player.invulnerable_time = 1.0
    player.energy = player.max_energy
    _region_clock += delta
    if _region_index >= 0 and _region_clock > 3.0:  # bỏ 3 giây đầu (tải vùng)
        _region_frames += 1
        _region_time += delta
        _region_worst = maxf(_region_worst, delta)
    _attack_clock -= delta
    if _attack_clock <= 0.0:
        _attack_clock = 0.35
        _fight(player)
    if _region_clock < STAY:
        return
    if _region_index >= 0 and _region_frames > 0:
        _summary.append("%s avg=%.1ffps worst=%.0fms" % [_region_name(), _region_frames / _region_time, _region_worst * 1000.0])
    _region_index += 1
    _region_clock = 0.0
    _region_frames = 0
    _region_time = 0.0
    _region_worst = 0.0
    if _region_index >= REGIONS.size():
        print("[perf] ===== tóm tắt =====")
        for line: String in _summary:
            print("[perf] " + line)
        get_tree().quit()
        return
    _warp(player, REGIONS[_region_index])


func _warp(player: PrototypePlayer, region: String) -> void:
    var data: Object = _game.get("world_data")
    if data == null:
        return
    var zones: Array[Dictionary] = data.call("pois_of_type", region, "spawn_zone")
    if zones.is_empty():
        return
    var zone: Dictionary = zones[0]
    var pos: Array = zone.pos
    var site := Vector3(float(pos[0]), 0.0, float(pos[2]))
    var probe: Dictionary = zone.duplicate()
    probe["member"] = 0
    if _game.has_method("_spawn_at"):
        var at: Vector3 = _game.call("_spawn_at", probe)
        site.y = at.y + 1.0
    player.global_position = site + Vector3(0.0, 0.0, 6.0)
    player.velocity = Vector3.ZERO
    if _game.has_method("_load_forest_floor"):
        _game.call("_load_forest_floor")
    print("[perf] -> %s" % region)


func _fight(player: PrototypePlayer) -> void:
    player.attack()
    if randf() < 0.3:
        player.skill(0)
    elif randf() < 0.3:
        player.skill(1)
    if player.energy >= player.max_energy and randf() < 0.1:
        player.ultimate()


func _enemy_count() -> int:
    var game: Node = _game if _game != null else get_tree().root.find_child("PrototypeMain", true, false)
    if game == null:
        return 0
    var list: Variant = game.get("enemies")
    return (list as Array).size() if list is Array else 0
