class_name FishingMinigame
extends Control

signal finished(success: bool)

enum Phase { WAIT, BITE, TENSION, RESULT }

var _phase: Phase = Phase.WAIT
var _status: Label
var _button: Button
var _track: Control
var _zone: ColorRect
var _marker: ColorRect
var _catch_meter: ProgressBar
var _wait: float
var _deadline: float
var _position: float = 0.5
var _zone_width: float
var _speed: float
var _zone_center: float = 0.5
var _drift: float
var _time: float = 0.0
var _held: bool = false
var _success: bool = false


func start(difficulty: int) -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var level: int = clampi(difficulty, 1, 3)
    _zone_width = 0.43 - 0.075 * float(level - 1)
    _speed = 0.40 + 0.10 * float(level - 1)
    # Cá giãy: vùng xanh trôi qua lại, cá càng hiếm trôi càng xa và nhanh.
    _drift = 0.10 + 0.07 * float(level - 1)
    _wait = randf_range(1.0, 3.0)
    var dim: ColorRect = ColorRect.new()
    dim.color = Color(0.06, 0.10, 0.09, 0.72)
    add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center: CenterContainer = CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel: PanelContainer = PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(24))
    panel.custom_minimum_size.x = 580
    center.add_child(panel)
    var column: VBoxContainer = VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    panel.add_child(column)
    _status = Label.new()
    _status.theme_type_variation = &"HeaderLabel"
    _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _status.text = "Đợi cá cắn câu…"
    column.add_child(_status)
    _track = _rectangle(Color("#34434a"))
    _track.custom_minimum_size.y = 38
    column.add_child(_track)
    _zone = _rectangle(Color("#72ab74"))
    _track.add_child(_zone)
    _marker = _rectangle(Color("#fff1cb"))
    _track.add_child(_marker)
    _catch_meter = ProgressBar.new()
    _catch_meter.max_value = 1.0
    _catch_meter.step = 0.0
    _catch_meter.show_percentage = false
    _catch_meter.custom_minimum_size.y = 18
    column.add_child(_catch_meter)
    _button = Button.new()
    _button.theme_type_variation = &"PrimaryButton"
    _button.focus_mode = Control.FOCUS_NONE
    _button.custom_minimum_size.y = 96
    _button.text = "Kéo cần"
    _button.button_down.connect(_pull)
    _button.button_up.connect(func() -> void: _held = false)
    column.add_child(_button)


func _process(delta: float) -> void:
    _deadline += delta
    match _phase:
        Phase.WAIT:
            if _deadline >= _wait:
                _phase = Phase.BITE
                _deadline = 0.0
                _status.text = "Cá cắn câu!"
        Phase.BITE:
            if _deadline >= 1.45:
                _end(false)
        Phase.TENSION:
            _time += delta
            _zone_center = 0.5 + _drift * sin(_time * (1.6 + _drift * 4.0)) + _drift * 0.5 * sin(_time * 3.7)
            _zone_center = clampf(_zone_center, _zone_width / 2.0, 1.0 - _zone_width / 2.0)
            _position = clampf(_position + _speed * delta * (1.0 if _held else -1.0), 0.0, 1.0)
            var inside: bool = absf(_position - _zone_center) < _zone_width / 2.0
            _catch_meter.value += delta * (0.5 if inside else -0.20)
            if _catch_meter.value >= 1.0 or _deadline >= 4.5:
                _end(_catch_meter.value >= 1.0)
        Phase.RESULT:
            if _deadline >= 0.65:
                set_process(false)
                finished.emit(_success)
                queue_free()
    var width: float = _track.size.x
    _zone.position.x = width * (_zone_center - _zone_width / 2.0)
    _zone.size = Vector2(width * _zone_width, _track.size.y)
    _marker.position.x = (width - 8.0) * _position
    _marker.size = Vector2(8.0, _track.size.y)


func _pull() -> void:
    match _phase:
        Phase.WAIT:
            _end(false)
        Phase.BITE:
            _phase = Phase.TENSION
            _deadline = 0.0
            _status.text = "Giữ vạch trong vùng xanh"
            _button.text = "Nhấn giữ để kéo · thả để nhả"
            _held = true
        Phase.TENSION:
            _held = true


func _end(success: bool) -> void:
    _success = success
    _phase = Phase.RESULT
    _deadline = 0.0
    _button.disabled = true
    _status.text = "Đã kéo được cá!" if success else "Cá thoát mất"


static func _rectangle(color: Color) -> ColorRect:
    var rectangle: ColorRect = ColorRect.new()
    rectangle.color = color
    rectangle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return rectangle
