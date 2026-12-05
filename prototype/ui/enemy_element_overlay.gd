extends Control

var enemy: PrototypeEnemy
var _bar: ProgressBar
var _last: Array = []

func attach(bar: ProgressBar, combatant: PrototypeEnemy) -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    name = "ElementOverlay"
    enemy = combatant
    _bar = bar
    bar.add_child(self)
    bar.resized.connect(queue_redraw)
    bar.visibility_changed.connect(queue_redraw)

func _process(_delta: float) -> void:
    if not is_instance_valid(enemy) or not is_visible_in_tree():
        return
    var marks: Dictionary = enemy.element_state.get("marks", {})
    var shield := enemy.element_shield
    var snapshot := [enemy.combat_element(), marks.keys(), shield.get("element"), shield.get("hp")]
    if snapshot != _last:
        _last = snapshot
        queue_redraw()

func _draw() -> void:
    if not is_instance_valid(enemy):
        return
    var fixed_hud := _bar.has_meta("fixed_hud")
    var extent := _bar.size
    var font := CozyTheme.font(true, 800)
    # Huy hiệu hành: viên thuốc có tên đầy đủ (chữ cái dễ nhầm Thủy/Thổ).
    var el := enemy.combat_element()
    if fixed_hud:
        _pill(Vector2(8.0, extent.y * 0.5), el, 18, font, false)
    else:
        _pill(Vector2(-4.0, extent.y * 0.5), el, 13, font, true)
    var shield := enemy.element_shield
    var top := -10.0
    if not shield.is_empty():
        var shield_el := str(shield["element"])
        var tint := Elements.color(shield_el)
        var thick := 10.0 if fixed_hud else 6.0
        var ratio := clampf(float(shield["hp"]) / maxf(1.0, float(shield["maximum"])), 0.0, 1.0)
        draw_rect(Rect2(Vector2.ZERO, extent).grow(1.5), tint, false, 2.5)
        var bar_rect := Rect2(0, -thick - 3.0, extent.x, thick)
        draw_rect(bar_rect.grow(1.0), CozyTheme.OUTLINE)
        draw_rect(bar_rect, Color("#393324"))
        draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * ratio, thick)), tint)
        if fixed_hud:
            var hint := Loc.t("KHIÊN %s") % Loc.t(Elements.display_name(shield_el)).to_upper()
            var counter := _counter_of(shield_el)
            if counter != "":
                hint += "  ·  " + Loc.t("%s phá nhanh") % Loc.t(Elements.display_name(counter))
            var hint_size := 17
            var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x
            var at := Vector2((extent.x - w) * 0.5, extent.y + 24.0)
            draw_string_outline(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, 5, CozyTheme.OUTLINE)
            draw_string(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, tint)
        top = bar_rect.position.y - 9.0
    var marks: Dictionary = enemy.element_state.get("marks", {})
    var x := extent.x
    for element: String in marks:
        x = _pill(Vector2(x, top), element, 11, font, true) - 4.0

## Viên thuốc tên hành. right_align: neo mép phải tại `anchor.x`. Trả về mép trái.
func _pill(anchor: Vector2, element: String, font_size: int, font: Font, right_align: bool) -> float:
    var text := Loc.t(Elements.display_name(element))
    var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    var size := Vector2(text_w + font_size * 0.9, font_size + 6.0)
    var left := anchor.x - size.x if right_align else anchor.x
    var rect := Rect2(Vector2(left, anchor.y - size.y * 0.5), size)
    var box := StyleBoxFlat.new()
    box.bg_color = Elements.color(element)
    box.border_color = CozyTheme.OUTLINE
    box.set_border_width_all(2)
    box.set_corner_radius_all(int(size.y * 0.5))
    draw_style_box(box, rect)
    var baseline := rect.position.y + (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
    draw_string(font, Vector2(rect.position.x + font_size * 0.45, baseline), text,
        HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CozyTheme.OUTLINE)
    return rect.position.x

func _counter_of(element: String) -> String:
    for candidate: String in ["metal", "wood", "water", "fire", "earth", "light", "dark"]:
        if Elements.relation(candidate, element) == "advantage":
            return candidate
    return ""
