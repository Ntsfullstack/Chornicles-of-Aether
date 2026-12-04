class_name PrototypeMinimap
extends Control

const MapArea := preload("res://prototype/map_area.gd")
const PIXELS_PER_METER := 4.0

var _area: MapArea
var _player := Vector3.ZERO
var _yaw := 0.0
var _quest := Vector3.INF
var _enemies: Array[Vector3] = []
## NPC có nhiệm vụ: [{"at": Vector3, "turn_in": bool}] (do prototype_main cập nhật).
var quest_npcs: Array[Dictionary] = []
var _surface := TextureRect.new()
var _markers := Control.new()
var _paper: ShaderMaterial

func _ready() -> void:
    custom_minimum_size = Vector2(220, 220)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    add_child(_surface)
    _markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _markers.draw.connect(_draw_markers)
    add_child(_markers)
    resized.connect(_layout)
    _layout()

func set_world_state(map_area: MapArea, player: Vector3, yaw: float, quest: Vector3,
        enemies: Array[Vector3]) -> void:
    if _area != map_area:
        _area = map_area
        _surface.texture = _area.texture()
        _paper = _area.parchment_material(true)
        _surface.material = _paper
    _player = player
    _yaw = yaw
    _quest = quest
    _enemies = enemies
    _update_paper()

func _layout() -> void:
    _surface.size = Vector2.ONE * _radius() * 2.0
    _surface.position = (size - _surface.size) * 0.5
    queue_redraw()
    _update_paper()

func _update_paper() -> void:
    if _paper == null:
        return
    var extent := _surface.size / (PIXELS_PER_METER * _area.bounds.size)
    var corner := _area.uv(_player) - extent * 0.5
    _paper.set_shader_parameter("uv_window", Vector4(corner.x, corner.y, extent.x, extent.y))
    _markers.queue_redraw()

func _radius() -> float:
    return minf(size.x, size.y) * 0.42

func _draw() -> void:
    var center := size * 0.5
    var radius := _radius()
    draw_circle(center + Vector2(0, 7), radius + 16.0, Color(0.23, 0.14, 0.08, 0.4))
    draw_circle(center, radius + 16.0, CozyTheme.WOOD)
    draw_circle(center, radius + 8.0, CozyTheme.WOOD_DARK)
    draw_circle(center, radius, CozyTheme.PARCHMENT)
    draw_arc(center, radius + 15.0, 0, TAU, 64, CozyTheme.OUTLINE, 3.0, true)

func _draw_markers() -> void:
    if _area == null:
        return
    var center := size * 0.5
    var radius := _radius()
    for i in 12:
        var angle := TAU * i / 12.0
        var inner := radius - (10.0 if i % 3 == 0 else 5.0)
        var direction := Vector2.from_angle(angle)
        _markers.draw_line(center + direction * radius, center + direction * inner,
            Color(CozyTheme.WOOD, 0.8), 2.0, true)
    for landmark: Dictionary in _area.landmarks:
        var kind: StringName = landmark.kind
        var delta := _offset(landmark.position)
        if delta.length() < radius - 10.0 and (kind == &"treasure" or _area.region_id == "r0_village" or _area.explored(landmark.position)):
            MapArea.draw_icon(_markers, center + delta, kind, 8)
    for enemy in _enemies:
        var delta := _offset(enemy)
        if delta.length() < radius - 8.0 and _area.explored(enemy):
            MapArea.draw_icon(_markers, center + delta, &"enemy", 7)
    for mark: Dictionary in quest_npcs:
        var at: Vector3 = mark["at"]
        var delta := _offset(at)
        if delta.length() < radius - 8.0 and _area.bounds.has_point(_area.local(at)):
            MapArea.draw_quest_npc(_markers, center + delta, 7.0, bool(mark["turn_in"]))
    if _quest.is_finite() and _area.bounds.has_point(_area.local(_quest)):
        var pulse := 0.5 + sin(float(Time.get_ticks_msec()) * 0.004) * 0.5
        MapArea.draw_icon(_markers, center + _offset(_quest).limit_length(radius - 15), &"quest", 9, 0.0, pulse)
    MapArea.draw_icon(_markers, center, &"player", 13, -_yaw)

func _offset(world: Vector3) -> Vector2:
    return Vector2(world.x - _player.x, world.z - _player.z) * PIXELS_PER_METER
