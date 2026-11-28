extends Node3D

var event: StringName
var min_interval: float
var max_interval: float
var _remaining: float

func _ready() -> void:
    _remaining = randf_range(min_interval, max_interval)

func update_sound(delta: float, listener: Vector3) -> void:
    if global_position.distance_squared_to(listener) > 24.0 * 24.0:
        return
    _remaining -= delta
    if _remaining <= 0.0:
        Sfx.at(event, global_position)
        _remaining = randf_range(min_interval, max_interval)
