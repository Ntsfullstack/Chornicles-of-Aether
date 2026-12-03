class_name IntroCinematic
extends Control
## Phim mở đầu cốt truyện dựng từ ảnh tĩnh: mỗi cảnh máy quay lướt/phóng chậm, chuyển cảnh mờ chéo,
## chữ dẫn truyện, đom đóm. Chạm màn hình = sang cảnh sau, nút "Bỏ qua" = kết thúc ngay.

signal finished

const DIR := "res://assets/ui/intro/"
const CROSSFADE: float = 1.2
## [ảnh, giây, tiêu điểm (0..1), phóng đầu, phóng cuối, lệch đầu (px tỉ lệ), lệch cuối, dòng chữ]
const SHOTS: Array[Array] = [
    ["intro_01.png", 8.0, Vector2(0.5, 0.3), 1.0, 1.14, Vector2.ZERO, Vector2(0.0, 0.02),
        "Thuở xưa, Aether chảy như những dòng sông giữa bầu trời.\nNgọn Hải Đăng Thiên Không giữ cho muôn đảo bay không rơi."],
    ["intro_02.png", 8.0, Vector2(0.5, 0.35), 1.06, 1.16, Vector2.ZERO, Vector2.ZERO,
        "Rồi một ngày, ánh sáng của Hải Đăng bắt đầu lụi tàn.\nSương Mực trườn lên, và những hòn đảo đầu tiên vỡ vụn."],
    ["intro_03.png", 7.0, Vector2(0.62, 0.35), 1.18, 1.08, Vector2(-0.05, 0.04), Vector2(0.03, -0.02),
        "Đêm ấy, một vì sao rơi khỏi bầu trời…"],
    ["intro_04.png", 7.0, Vector2(0.5, 0.62), 1.0, 1.15, Vector2.ZERO, Vector2(0.0, -0.02),
        "…và lao xuống Rừng Lam Vụ."],
    ["intro_05.png", 7.0, Vector2(0.55, 0.5), 1.04, 1.12, Vector2(0.03, 0.0), Vector2(-0.02, 0.0),
        "Có người đã nhìn thấy nó."],
    ["intro_06.png", 7.0, Vector2(0.5, 0.55), 1.12, 1.0, Vector2.ZERO, Vector2.ZERO,
        "Bạn mở mắt.\nBạn không nhớ mình là ai — chỉ nhớ rằng mình đã rơi."],
]

var _shots: Array[Array] = []
var _index: int = -1
var _layers: Array[TextureRect] = []
var _caption: Label
var _done: bool = false
var _shot_tween: Tween
var _timer: SceneTreeTimer


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    for shot: Array in SHOTS:
        if ResourceLoader.exists(DIR + str(shot[0])):
            _shots.append(shot)
    var black := ColorRect.new()
    black.color = Color.BLACK
    black.mouse_filter = Control.MOUSE_FILTER_IGNORE
    black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(black)
    for i in 2:
        var art := TextureRect.new()
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        art.modulate.a = 0.0
        add_child(art)
        _layers.append(art)
    var vignette := ColorRect.new()
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shader := Shader.new()
    shader.code = """
shader_type canvas_item;
void fragment() {
    float d = distance(UV, vec2(0.5));
    float bottom = smoothstep(0.55, 1.0, UV.y);
    COLOR = vec4(0.0, 0.0, 0.0, clamp(smoothstep(0.45, 0.85, d) * 0.55 + bottom * 0.55, 0.0, 0.85));
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    vignette.material = mat
    add_child(vignette)
    var motes := MainMenu.Fireflies.new()
    motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
    motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(motes)
    _caption = CozyTheme.label_style(Label.new(), 38, CozyTheme.CREAM, true, 8)
    _caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    _caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    _caption.offset_left = 160
    _caption.offset_right = -160
    _caption.offset_top = -230
    _caption.offset_bottom = -70
    _caption.modulate.a = 0.0
    add_child(_caption)
    var skip := Button.new()
    skip.name = "IntroSkip"
    skip.text = "Bỏ qua  ›"
    skip.theme_type_variation = &"GhostButton"
    skip.custom_minimum_size = Vector2(200, 64)
    skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    skip.offset_left = -248
    skip.offset_top = 32
    skip.offset_right = -48
    skip.offset_bottom = 96
    skip.pressed.connect(finish)
    add_child(skip)
    _next.call_deferred()


func _gui_input(event: InputEvent) -> void:
    var tapped: bool = (event is InputEventScreenTouch and event.pressed) \
        or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
    if tapped:
        accept_event()
        _next()


func _next() -> void:
    if _done or not is_inside_tree():
        return
    _index += 1
    if _index >= _shots.size():
        finish()
        return
    var shot: Array = _shots[_index]
    var art: TextureRect = _layers[_index % 2]
    var previous: TextureRect = _layers[(_index + 1) % 2]
    art.texture = load(DIR + str(shot[0]))
    art.pivot_offset = size * (shot[2] as Vector2)
    art.scale = Vector2.ONE * float(shot[3])
    art.position = size * (shot[5] as Vector2)
    move_child(art, previous.get_index() + 1 if art.get_index() < previous.get_index() else art.get_index())
    if _shot_tween != null:
        _shot_tween.kill()
    _shot_tween = create_tween().set_parallel(true)
    var duration: float = float(shot[1])
    _shot_tween.tween_property(art, "modulate:a", 1.0, CROSSFADE)
    _shot_tween.tween_property(previous, "modulate:a", 0.0, CROSSFADE)
    _shot_tween.tween_property(art, "scale", Vector2.ONE * float(shot[4]), duration + CROSSFADE).set_trans(Tween.TRANS_SINE)
    _shot_tween.tween_property(art, "position", size * (shot[6] as Vector2), duration + CROSSFADE).set_trans(Tween.TRANS_SINE)
    _caption.text = str(shot[7])
    var text := create_tween()
    text.tween_property(_caption, "modulate:a", 0.0, 0.25)
    text.tween_interval(0.5)
    text.tween_property(_caption, "modulate:a", 1.0, 0.8)
    var my_index: int = _index
    _timer = get_tree().create_timer(duration)
    _timer.timeout.connect(func() -> void:
        if my_index == _index:
            _next())


func finish() -> void:
    if _done:
        return
    _done = true
    var fade := ColorRect.new()
    fade.color = Color(0, 0, 0, 0)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(fade)
    var tween := create_tween()
    tween.tween_property(fade, "color:a", 1.0, 0.6)
    tween.tween_callback(finished.emit)
