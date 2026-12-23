class_name IntroCinematic
extends Control
## Phim mở đầu cốt truyện dựng từ ảnh tĩnh: 3 shot cao trào (~16.5 giây), mỗi shot có thể gồm 1–2 khung hình
## (máy quay lướt/phóng chậm, chuyển cảnh mờ chéo), chữ dẫn truyện, đom đóm.
## Chạm màn hình = sang shot sau, nút "Bỏ qua" = kết thúc ngay.

signal finished

const DIR := "res://assets/ui/intro/"
## Mờ chéo giữa hai shot, và giữa hai khung hình trong cùng một shot.
const CROSSFADE: float = 1.0
const FRAME_CROSSFADE: float = 0.8
## Mờ đen khi kết thúc phim.
const FINISH_FADE: float = 0.6
## Mỗi shot: thời lượng (giây), dòng chữ, các khung hình.
## Khung hình: [ảnh, phần thời lượng (0..1), tiêu điểm (0..1), phóng đầu, phóng cuối, lệch đầu (tỉ lệ), lệch cuối].
const SHOTS: Array[Dictionary] = [
    {
        "seconds": 5.5,
        "caption": "Ngọn Hải Đăng Thiên Không đang lụi tàn…\nSương Mực trườn lên, nuốt dần muôn đảo bay.",
        "frames": [
            ["intro_01.png", 0.5, Vector2(0.5, 0.3), 1.0, 1.08, Vector2.ZERO, Vector2(0.0, 0.015)],
            ["intro_02.png", 0.5, Vector2(0.5, 0.35), 1.06, 1.14, Vector2.ZERO, Vector2.ZERO],
        ],
    },
    {
        "seconds": 5.5,
        "caption": "Đêm ấy, một vì sao rơi khỏi bầu trời —\nlao thẳng xuống Rừng Lam Vụ.",
        "frames": [
            ["intro_03.png", 0.45, Vector2(0.62, 0.35), 1.18, 1.1, Vector2(-0.05, 0.04), Vector2(0.02, -0.01)],
            ["intro_04.png", 0.55, Vector2(0.5, 0.62), 1.0, 1.12, Vector2.ZERO, Vector2(0.0, -0.02)],
        ],
    },
    {
        "seconds": 5.5,
        "caption": "Bạn mở mắt giữa cỏ cháy.\nKhông nhớ mình là ai — chỉ nhớ rằng mình đã rơi.",
        "frames": [
            ["intro_06.png", 1.0, Vector2(0.5, 0.55), 1.12, 1.0, Vector2.ZERO, Vector2.ZERO],
        ],
    },
]

var _shots: Array[Dictionary] = []
var _index: int = -1
var _layers: Array[TextureRect] = []
var _front: int = 1  # lớp ảnh đang nằm trên (khung đầu tiên sẽ hiện ở lớp 0)
var _caption: Label
var _done: bool = false
var _shot_tween: Tween
## Tăng mỗi khi sang shot mới: hẹn giờ của shot cũ (khung thứ hai, hết shot) tự bỏ qua.
var _serial: int = 0


## Tổng thời lượng phim nếu xem hết (giây), kể cả mờ đen cuối.
static func total_duration() -> float:
    var total: float = FINISH_FADE
    for shot: Dictionary in SHOTS:
        total += float(shot["seconds"])
    return total


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    for shot: Dictionary in SHOTS:
        var frames: Array = []
        for frame: Array in shot["frames"]:
            if ResourceLoader.exists(DIR + str(frame[0])):
                frames.append(frame)
        if not frames.is_empty():
            var kept: Dictionary = shot.duplicate()
            kept["frames"] = frames
            _shots.append(kept)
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
    _serial += 1
    if _index >= _shots.size():
        finish()
        return
    var shot: Dictionary = _shots[_index]
    var seconds: float = float(shot["seconds"])
    var frames: Array = shot["frames"]
    var my_serial: int = _serial
    # Khung đầu hiện ngay; các khung sau hẹn giờ theo phần thời lượng của từng khung.
    var at: float = 0.0
    for i: int in frames.size():
        var frame: Array = frames[i]
        var share: float = float(frame[1]) if frames.size() > 1 else 1.0
        var length: float = seconds * share
        if i == 0:
            _show_frame(frame, length, CROSSFADE)
        else:
            get_tree().create_timer(at).timeout.connect(func() -> void:
                if my_serial == _serial and not _done and is_inside_tree():
                    _show_frame(frame, length, FRAME_CROSSFADE))
        at += length
    _caption.text = str(shot["caption"])
    var text := create_tween()
    text.tween_property(_caption, "modulate:a", 0.0, 0.25)
    text.tween_interval(0.4)
    text.tween_property(_caption, "modulate:a", 1.0, 0.7)
    get_tree().create_timer(seconds).timeout.connect(func() -> void:
        if my_serial == _serial:
            _next())


## Hiện một khung hình ở lớp ảnh phía dưới rồi mờ chéo nó lên trên lớp đang hiện.
func _show_frame(frame: Array, length: float, fade: float) -> void:
    var art: TextureRect = _layers[1 - _front]
    var previous: TextureRect = _layers[_front]
    _front = 1 - _front
    art.texture = load(DIR + str(frame[0]))
    art.pivot_offset = size * (frame[2] as Vector2)
    art.scale = Vector2.ONE * float(frame[3])
    art.position = size * (frame[5] as Vector2)
    art.modulate.a = 0.0
    if art.get_index() < previous.get_index():
        # Đặt lớp mới ngay trên lớp cũ (vẫn nằm dưới vignette/chữ).
        move_child(art, previous.get_index())
    if _shot_tween != null:
        _shot_tween.kill()
    _shot_tween = create_tween().set_parallel(true)
    _shot_tween.tween_property(art, "modulate:a", 1.0, fade)
    _shot_tween.tween_property(previous, "modulate:a", 0.0, fade)
    _shot_tween.tween_property(art, "scale", Vector2.ONE * float(frame[4]), length + fade).set_trans(Tween.TRANS_SINE)
    _shot_tween.tween_property(art, "position", size * (frame[6] as Vector2), length + fade).set_trans(Tween.TRANS_SINE)


func finish() -> void:
    if _done:
        return
    _done = true
    _serial += 1
    var fade := ColorRect.new()
    fade.color = Color(0, 0, 0, 0)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(fade)
    var tween := create_tween()
    tween.tween_property(fade, "color:a", 1.0, FINISH_FADE)
    tween.tween_callback(finished.emit)
