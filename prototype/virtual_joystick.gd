class_name PrototypeVirtualJoystick
extends Control

signal vector_changed(value: Vector2)
var value: Vector2 = Vector2.ZERO
var _finger: int = -1
var _center: Vector2 = Vector2.ZERO
var _radius: float = 82.0
var _touch_strength: float = 0.0

func _ready() -> void:
    custom_minimum_size = Vector2(220, 220)
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and _finger == -1:
            _finger = event.index
            _center = event.position
            _update_value(event.position)
        elif not event.pressed and event.index == _finger:
            _finger = -1
            value = Vector2.ZERO
            _touch_strength = 0.0
            vector_changed.emit(value)
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == _finger:
        _update_value(event.position)

func _update_value(point: Vector2) -> void:
    var delta: Vector2 = point - _center
    value = delta.limit_length(_radius) / _radius
    _touch_strength = clampf(delta.length() / _radius, 0.0, 1.0)
    vector_changed.emit(value)
    queue_redraw()

## Đế + núm từ Kenney Mobile Controls (CC0), tô màu theo phong cách gỗ + giấy da.
const PAD_TEX: Texture2D = preload("res://assets/ui/cozy/joystick_circle_pad_a.png")
const NUB_TEX: Texture2D = preload("res://assets/ui/cozy/joystick_circle_nub_a.png")

func _draw() -> void:
    var center: Vector2 = size * 0.5
    var r := 108.0
    var active := _finger >= 0
    # Bóng đổ + đế kem + viền nâu (cùng nét viền với nút kỹ năng)
    draw_circle(center + Vector2(0, 6), r, Color(0.23, 0.14, 0.08, 0.35))
    draw_texture_rect(PAD_TEX, Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.84, 0.92 if active else 0.8))
    draw_arc(center, r - 2.0, 0.0, TAU, 64, CozyTheme.OUTLINE, 5.0, true)
    # Cung sáng chỉ hướng đang kéo
    if active and value.length() > 0.15:
        var ang := value.angle()
        draw_arc(center, r - 12.0, ang - 0.5, ang + 0.5, 24, Color("#F2B83A"), 8.0, true)
    var knob: Vector2 = center + value * _radius
    var kr := 46.0
    draw_circle(knob + Vector2(0, 5), kr, Color(0.23, 0.14, 0.08, 0.45))
    draw_texture_rect(NUB_TEX, Rect2(knob - Vector2(kr, kr), Vector2(kr, kr) * 2.0), false, Color("#F2B83A") if not active else Color("#FFCF5A"))
    draw_arc(knob, kr - 2.0, 0.0, TAU, 48, CozyTheme.OUTLINE, 5.0, true)
