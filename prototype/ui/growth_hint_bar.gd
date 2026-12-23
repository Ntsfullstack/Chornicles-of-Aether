extends Button
## Đợt A7 — Thanh "Hành Trình Trưởng Thành": một dòng gợi ý ngắn ngay dưới Quest Tracker khi người chơi
## đạt ≥ 70% tới một mốc (vd "Còn 1 điểm nữa mở Biến thể · Quả Cầu Lửa") hoặc có việc làm được ngay.
## Chạm vào mở thẳng đúng tab của menu nhân vật. Nội dung do SmartBadges.growth_hint() tính (main gọi
## refresh() định kỳ, không tính mỗi khung hình).

signal open_tab(tab: int)

const SmartBadges := preload("res://prototype/ui/smart_badges.gd")

const ONE_LINE_HEIGHT: float = 52.0
## Gợi ý dài (tên Biến thể, tiếng Đức/Pháp…) xuống 2 dòng thay vì cắt giữa từ.
const TWO_LINE_HEIGHT: float = 80.0
const TEXT_PADDING: float = 24.0

var hint: Dictionary = {}
var _label: Label


func _ready() -> void:
    name = "GrowthHintBar"
    flat = false
    focus_mode = Control.FOCUS_NONE
    theme_type_variation = &"GhostButton"
    custom_minimum_size = Vector2(390, 52)
    clip_contents = true
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.16, 0.11, 0.07, 0.78)
    style.border_color = Color("#FFD23F")
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.content_margin_left = 14.0
    style.content_margin_right = 12.0
    for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
        add_theme_stylebox_override(state, style)
    _label = CozyTheme.label_style(Label.new(), 20, Color("#FFE9A8"), true, 4)
    _label.name = "HintText"
    _label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # chuỗi đã dịch khi ghép (Loc.t)
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _label.clip_text = true
    _label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _label.max_lines_visible = 2
    _label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
    add_child(_label)
    _label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _label.offset_left = 14.0
    _label.offset_right = -10.0
    pressed.connect(func() -> void:
        if not hint.is_empty():
            open_tab.emit(int(hint.get("tab", 0))))
    visible = false


## Tính lại gợi ý; trả về true nếu đang có gợi ý để hiện.
func refresh(stats: CharacterStats) -> bool:
    hint = SmartBadges.growth_hint(stats)
    if hint.is_empty():
        return false
    _label.text = "✦ " + str(hint.get("text", ""))
    var font: Font = _label.get_theme_font("font")
    var font_size: int = _label.get_theme_font_size("font_size")
    var room: float = maxf(size.x, custom_minimum_size.x) - TEXT_PADDING
    var two_lines: bool = font != null and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room
    var height: float = TWO_LINE_HEIGHT if two_lines else ONE_LINE_HEIGHT
    if not is_equal_approx(custom_minimum_size.y, height):
        custom_minimum_size.y = height
        size.y = height
    return true
