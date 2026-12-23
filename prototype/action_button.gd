class_name PrototypeActionButton
extends Button

const VectorIconScript: GDScript = preload("res://ui/components/vector_icon.gd")

@export var large := false
var cooldown := 0.0
var cooldown_max := 0.0
var _caption := ""
var _is_ready := false
var _locked := false
var _icon: TextureRect
var _skill_icon_path: String = ""
var _potion_item: ItemData
var _potion_count: Label

const ICONS := {
    "attack": "res://assets/icons/game-icons/skill_attack.svg",
    "dodge": "res://assets/icons/game-icons/skill_dodge.svg",
    "skill_one": "res://assets/icons/game-icons/skill_jump_slash.svg",
    "skill_two": "res://assets/icons/game-icons/skill_whirlwind.svg",
    "ultimate": "res://assets/icons/game-icons/skill_ultimate.svg",
}
const OUTSIDE_CAPTION: Array[String] = ["skill_one", "skill_two", "ultimate", "fire_seal", "mount"]
const LOCK_ICON: Texture2D = preload("res://assets/icons/game-icons/ui_lock.svg")
const ATTACK_ICON: Texture2D = preload("res://assets/icons/game-icons/skill_attack.svg")
const DODGE_ICON: Texture2D = preload("res://assets/icons/game-icons/skill_dodge.svg")
const SKILL_ONE_ICON: Texture2D = preload("res://assets/icons/game-icons/skill_jump_slash.svg")
const SKILL_TWO_ICON: Texture2D = preload("res://assets/icons/game-icons/skill_whirlwind.svg")
const ULTIMATE_ICON: Texture2D = preload("res://assets/icons/game-icons/skill_ultimate.svg")

const ICON_TEXTURES := {
    "attack": ATTACK_ICON,
    "dodge": DODGE_ICON,
    "skill_one": SKILL_ONE_ICON,
    "skill_two": SKILL_TWO_ICON,
    "ultimate": ULTIMATE_ICON,
    "fire_seal": preload("res://assets/icons/skills_v2/mystic_fire_seal.png"),
    "mount": preload("res://assets/icons/skills_v2/mystic_taming.png"),
}

const BASE_TEX: Texture2D = preload("res://assets/ui/cozy/button_circle.png")
## Màu đế theo loại nút (phong cách gỗ + giấy da, khớp KayKit).
const BASE_COLORS := {
    "attack": Color("#F2B83A"), "dodge": Color("#FFF1D6"),
    "skill_one": Color("#7FD7E8"), "skill_two": Color("#7FD7E8"), "ultimate": Color("#C9A2F2"),
    "potion_health": Color("#EA9B92"), "potion_mana": Color("#8CC7EF"),
}
var _overlay: Control
var _pressed_offset := 0.0

func setup(caption: String, callback: Callable, is_large := false) -> void:
    _caption = caption
    large = is_large
    text = ""
    custom_minimum_size = Vector2(180, 180) if large else Vector2(112, 112)
    size = custom_minimum_size
    for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
        add_theme_stylebox_override(st, StyleBoxEmpty.new())
    var d: float = size.x
    # Icon kỹ năng từ game-icons.net (CC BY 3.0, xem CREDITS.md), màu nâu đậm như nét viền.
    # Nút kỹ năng: icon chiếm trọn lòng nút, tên nút nằm dưới, bên ngoài vòng tròn.
    var outside: bool = name in OUTSIDE_CAPTION
    var icon := TextureRect.new()
    icon.texture = ICON_TEXTURES.get(name, ATTACK_ICON)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = CozyTheme.OUTLINE if icon.texture is not CompressedTexture2D or str(icon.texture.resource_path).ends_with(".svg") else Color.WHITE
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.position = Vector2(d * 0.18, d * 0.18) if outside else Vector2(d * 0.25, d * 0.14)
    icon.size = Vector2(d * 0.64, d * 0.64) if outside else Vector2(d * 0.5, d * 0.5)
    add_child(icon)
    _icon = icon
    var label := Label.new()
    label.text = caption
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var caption_size: int = 30 if large else (17 if outside else 20)
    var caption_font: Font = CozyTheme.font(true, 800)
    # Đo theo chữ đã dịch (tiếng Đức/Pháp dài hơn nhiều); nhãn ngoài nút được rộng hơn một chút.
    var shown_caption: String = Loc.t(caption)
    var max_width: float = d + 2.0 if outside else d - 28.0
    while caption_size > 11 and caption_font.get_string_size(shown_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size).x > max_width:
        caption_size -= 1
    CozyTheme.label_style(label, caption_size, CozyTheme.CREAM, true, 7)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Neo theo bề ngang nút (không đặt size cố định): lúc chưa vào cây/chưa dịch, cỡ tối thiểu của nhãn
    # còn lớn nên size bị kéo rộng rồi kẹt lại → chữ lệch phải, tràn khỏi vòng tròn (EN "Mana Potion").
    label.anchor_left = 0.0
    label.anchor_right = 1.0
    label.offset_left = -20.0 if outside else 0.0
    label.offset_right = 20.0 if outside else 0.0
    label.offset_top = d - 4.0 if outside else d * 0.6
    label.offset_bottom = d + 22.0 if outside else d * 0.92
    label.grow_horizontal = Control.GROW_DIRECTION_BOTH
    add_child(label)
    # Lớp phủ (hồi chiêu / khoá / sẵn sàng) vẽ đè lên icon và chữ.
    _overlay = Control.new()
    _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _overlay.size = size
    _overlay.draw.connect(_draw_overlay)
    add_child(_overlay)
    pressed.connect(callback)
    button_down.connect(_press_feedback)
    button_up.connect(_release_feedback)
    queue_redraw()

func set_potion(item: ItemData, count: int) -> void:
    if _potion_count == null:
        _potion_count = CozyTheme.label_style(Label.new(), 22, CozyTheme.CREAM, true, 6)
        _potion_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        _potion_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _potion_count.position = Vector2(44.0, 8.0)
        _potion_count.size = Vector2(size.x - 58.0, 30.0)
        add_child(_potion_count)
        move_child(_potion_count, _overlay.get_index())
    if _potion_item != item:
        _potion_item = item
        var position_before: Vector2 = _icon.position
        var size_before: Vector2 = _icon.size
        var press_y: float = float(_icon.get_meta("press_y", 0.0))
        _icon.hide()
        _icon.queue_free()
        _icon = ItemPortrait.make(item, 0) if item != null else TextureRect.new()
        _icon.position = position_before
        _icon.size = size_before
        _icon.set_meta("press_y", press_y)
        add_child(_icon)
        move_child(_icon, 0)
    _icon.visible = count > 0
    var count_text: String = str(count)
    if _potion_count.text != count_text:
        _potion_count.text = count_text

func set_skill_icon(path: String) -> void:
    if _icon == null or _skill_icon_path == path:
        return
    _skill_icon_path = path
    var texture: Texture2D = load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
    _icon.texture = texture if texture != null else ICON_TEXTURES.get(name, ATTACK_ICON)
    _icon.modulate = Color.WHITE if texture != null else CozyTheme.OUTLINE

func _press_feedback() -> void:
    _set_pressed_offset(5.0)

func _release_feedback() -> void:
    _set_pressed_offset(0.0)

## Nhấn: đế lún xuống (bóng ngắn lại), icon/chữ đi theo.
func _set_pressed_offset(v: float) -> void:
    _pressed_offset = v
    for c in get_children():
        if c is Control and c != _overlay:  # lớp phủ tự cộng offset khi vẽ
            (c as Control).position.y += v - float(c.get_meta("press_y", 0.0))
            c.set_meta("press_y", v)
    queue_redraw()
    _overlay.queue_redraw()

func set_ready(value: bool) -> void:
    if _is_ready == value:
        return
    _is_ready = value
    _overlay.queue_redraw()
    if value and not _locked:
        var pulse := create_tween()
        pulse.tween_property(self, "modulate", Color(1.18, 1.12, 0.82, 1.0), 0.1)
        pulse.tween_property(self, "modulate", Color.WHITE, 0.2)

## Kỹ năng chưa học: đế xám + ổ khoá.
func set_locked(value: bool) -> void:
    if _locked == value:
        return
    _locked = value
    queue_redraw()
    _overlay.queue_redraw()

func set_cooldown(seconds: float, maximum: float) -> void:
    var remaining := maxf(0.0, seconds)
    if cooldown == remaining and cooldown_max == maximum:
        return
    cooldown = remaining
    cooldown_max = maximum
    _overlay.queue_redraw()

func _process(_delta: float) -> void:
    if _is_ready and not _locked and cooldown <= 0.0:
        _overlay.queue_redraw()  # nhịp sáng của nút sẵn sàng

func _draw() -> void:
    var d := size.x
    var c := size * 0.5
    var base_col: Color = BASE_COLORS.get(name, Color("#FFF1D6"))
    if _locked:
        base_col = Color("#B9AE9C")
    draw_circle(c + Vector2(0, 7), d * 0.5 - 1.0, Color(0.23, 0.14, 0.08, 0.45))  # bóng đổ
    var top := Vector2(0, _pressed_offset)
    draw_texture_rect(BASE_TEX, Rect2(top, size), false, base_col)
    draw_arc(c + top, d * 0.5 - 3.0, 0.0, TAU, 64, CozyTheme.OUTLINE, 5.0 if large else 4.0, true)

func _draw_overlay() -> void:
    var c := size * 0.5 + Vector2(0, _pressed_offset)
    var r := size.x * 0.5 - 6.0
    if _locked:
        _overlay.draw_circle(c, r, Color(0.23, 0.17, 0.12, 0.55))
        var lr := size.x * 0.2
        _overlay.draw_texture_rect(LOCK_ICON, Rect2(c - Vector2(lr, lr * 1.2), Vector2(lr, lr) * 2.0), false, CozyTheme.CREAM)
        return
    if cooldown > 0.0 and cooldown_max > 0.0:
        var progress := clampf(cooldown / cooldown_max, 0.0, 1.0)
        var shade := Color(0.16, 0.1, 0.06, 0.72)
        var start := -PI * 0.5
        var sweep := TAU * progress
        if progress >= 1.0:
            _overlay.draw_circle(c, r, shade)
        elif progress > 0.01:
            var points := PackedVector2Array([c])
            for i in range(33):
                points.append(c + Vector2.from_angle(start + sweep * float(i) / 32.0) * r)
            _overlay.draw_colored_polygon(points, shade)
        _overlay.draw_arc(c, r, start, start + sweep, 40, Color(0.95, 0.84, 0.46, 0.9), 5.0, true)
        var f := CozyTheme.font(true, 800)
        var txt := "%d" % ceili(cooldown)
        var fs := 40 if large else 30
        var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        _overlay.draw_string_outline(f, c + Vector2(-tw * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, CozyTheme.OUTLINE)
        _overlay.draw_string(f, c + Vector2(-tw * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CozyTheme.CREAM)
        return
    if _is_ready:
        var pulse := 0.5 + sin(Time.get_ticks_msec() * 0.006) * 0.4
        _overlay.draw_arc(c, r + 4.0, 0.0, TAU, 64, Color(1.0, 0.92, 0.45, pulse), 7.0, true)
