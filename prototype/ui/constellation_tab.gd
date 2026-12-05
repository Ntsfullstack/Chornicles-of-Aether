class_name ConstellationTab
extends HBoxContainer

var stats: CharacterStats
var selected_id: String
var _cards: Dictionary[String, Button] = {}
var _canvas: StarCanvas
var _title: Label
var _next: Label
var _summary: Label
var _points: Label
var _unlock: Button
var _bars: Dictionary[String, ProgressBar] = {}

const COLORS: Dictionary = {
    "lion": Color("#F2B544"), "bear": Color("#C8704A"), "turtle": Color("#3FB8A5"), "owl": Color("#9C7BE0"),
    "eagle": Color("#5FA8E8"), "fox": Color("#F08A3C"), "dragon": Color("#E5484D"), "deer": Color("#6CC46A"),
}


static func create(value: CharacterStats, selection: String = "lion") -> ConstellationTab:
    var tab: ConstellationTab = ConstellationTab.new()
    tab.stats = value
    tab.selected_id = selection
    return tab


func _ready() -> void:
    add_theme_constant_override("separation", 16)
    var grid: GridContainer = GridContainer.new()
    grid.columns = 2
    grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    add_child(grid)
    for id: String in ConstellationDB.IDS:
        var def: Dictionary = ConstellationDB.definition(id)
        var card: Button = Button.new()
        card.name = "Constellation_" + id
        card.custom_minimum_size = Vector2(204, 96)
        card.toggle_mode = true
        card.pressed.connect(_select.bind(id))
        var box: VBoxContainer = VBoxContainer.new()
        box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
        box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_theme_constant_override("separation", 2)
        card.add_child(box)
        var count: int = stats.constellation_count(id)
        var name_label: Label = CozyTheme.label_style(Label.new(), 19, CozyTheme.WOOD_DARK, true, 0)
        name_label.text = "✦ %s" % def.name_vi
        name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(name_label)
        var stat_label: Label = CozyTheme.label_style(Label.new(), 15, CozyTheme.INK_SOFT, false, 0)
        stat_label.text = "%s · %d/%d" % [ConstellationDB.STAT_LABELS[def.main], count, ConstellationDB.STAR_COUNT]
        stat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(stat_label)
        var bar: ProgressBar = ProgressBar.new()
        bar.show_percentage = false
        bar.custom_minimum_size = Vector2(0, 10)
        bar.max_value = ConstellationDB.STAR_COUNT
        bar.value = count
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var fill: StyleBoxFlat = StyleBoxFlat.new()
        fill.bg_color = COLORS.get(id, CozyTheme.AMBER)
        fill.set_corner_radius_all(5)
        var back: StyleBoxFlat = StyleBoxFlat.new()
        back.bg_color = Color(0.2, 0.14, 0.08, 0.35)
        back.set_corner_radius_all(5)
        bar.add_theme_stylebox_override("fill", fill)
        bar.add_theme_stylebox_override("background", back)
        box.add_child(bar)
        _bars[id] = bar
        grid.add_child(card)
        _cards[id] = card

    var right: VBoxContainer = VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 8)
    add_child(right)
    _title = CozyTheme.label_style(Label.new(), 28, CozyTheme.WOOD_DARK, true, 0)
    right.add_child(_title)
    _canvas = StarCanvas.new()
    _canvas.name = "ConstellationCanvas"
    _canvas.custom_minimum_size = Vector2(300, 200)
    _canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right.add_child(_canvas)

    var footer_panel: PanelContainer = PanelContainer.new()
    footer_panel.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 12))
    right.add_child(footer_panel)
    var footer: HBoxContainer = HBoxContainer.new()
    footer.add_theme_constant_override("separation", 12)
    footer_panel.add_child(footer)
    var details: VBoxContainer = VBoxContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(details)
    _next = CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD_DARK, true, 0)
    details.add_child(_next)
    _points = CozyTheme.label_style(Label.new(), 19, CozyTheme.WOOD_DARK, true, 0)
    details.add_child(_points)
    _summary = CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
    _summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_child(_summary)

    _unlock = Button.new()
    _unlock.name = "UnlockStar"
    _unlock.theme_type_variation = &"PrimaryButton"
    _unlock.custom_minimum_size = Vector2(172, 88)
    _unlock.add_theme_font_size_override("font_size", 20)
    _unlock.pressed.connect(func() -> void: stats.unlock_star(selected_id, _canvas.unlocked))
    footer.add_child(_unlock)
    _select(selected_id)


func _select(id: String) -> void:
    selected_id = id
    var def: Dictionary = ConstellationDB.definition(id)
    var count: int = stats.constellation_count(id)
    for key: String in _cards:
        var card: Button = _cards[key]
        card.set_pressed_no_signal(key == id)
        card.theme_type_variation = &"PrimaryButton" if key == id else &"GhostButton"
    _title.text = "%s · %d/%d sao" % [def.name_vi, count, ConstellationDB.STAR_COUNT]
    _canvas.title = str(def.name_vi)
    _canvas.tint = COLORS.get(id, Color("#FFD979"))
    _canvas.stars = ConstellationDB.stars(id)
    _canvas.unlocked = count
    _canvas.queue_redraw()
    var complete: bool = count == ConstellationDB.STAR_COUNT
    var can_unlock: bool = stats.can_unlock_star(id)
    _unlock.disabled = not can_unlock
    _unlock.text = "Đã thắp sáng" if complete else ("Thắp sáng" if can_unlock else "Thiếu điểm sao")
    _points.text = "%d điểm sao còn lại" % stats.star_points
    _next.text = "Đã thắp sáng toàn bộ"
    if not complete:
        var next: Dictionary = _canvas.stars[count]
        _next.text = "Sao kế tiếp · %s: %s" % [next.name_vi, next.effect]
        _points.text += " · Cần %d điểm sao" % ConstellationDB.next_cost(count)
    var totals: Dictionary = ConstellationDB.totals(id, count)
    var effects: PackedStringArray = []
    for key: String in [def.main, def.secondary]:
        if totals.has(key):
            effects.append(ConstellationDB.minor_effect(key, totals[key]))
    if complete:
        effects.append(def.major_effect)
    _summary.text = "Tổng cộng · " + (" · ".join(effects) if not effects.is_empty() else "Chưa có")


class StarCanvas:
    extends Control

    var stars: Array[Dictionary] = []
    var unlocked: int
    var title: String = ""
    var tint: Color = Color("#FFD979")
    var _pulse: float
    var _time: float
    var _background_stars: PackedVector2Array = []
    var _nebula: PackedVector3Array = []

    func _ready() -> void:
        var rng: RandomNumberGenerator = RandomNumberGenerator.new()
        rng.seed = 1701
        for i: int in 140:
            _background_stars.append(Vector2(rng.randf(), rng.randf()))
        for i: int in 7:
            _nebula.append(Vector3(rng.randf_range(0.1, 0.9), rng.randf_range(0.15, 0.85), rng.randf_range(0.12, 0.28)))
        resized.connect(queue_redraw)

    func _process(delta: float) -> void:
        _time += delta
        _pulse = fposmod(_pulse + delta * 3.0, TAU)
        queue_redraw()

    func _draw() -> void:
        var rect: Rect2 = Rect2(Vector2.ZERO, size)
        # Bầu trời: dải màu dọc từ xanh đêm tới tím, tinh vân mang màu chòm sao.
        var bands: int = 24
        for b: int in bands:
            var t: float = float(b) / float(bands - 1)
            var band_color: Color = Color("#0B1328").lerp(Color("#241A45"), t)
            draw_rect(Rect2(0.0, size.y * float(b) / bands, size.x, size.y / bands + 1.0), band_color)
        for blob: Vector3 in _nebula:
            var center: Vector2 = Vector2(blob.x, blob.y) * size
            var radius: float = blob.z * minf(size.x, size.y) * 1.6
            for ring: int in 16:
                var k: float = 1.0 - float(ring) / 16.0
                draw_circle(center, radius * k, Color(tint, 0.008 + 0.0025 * float(ring)), true, -1.0, true)
        for i: int in _background_stars.size():
            var twinkle: float = 0.45 + 0.55 * absf(sin(_time * (0.6 + float(i % 7) * 0.17) + float(i)))
            draw_circle(_background_stars[i] * size, 0.7 + float(i % 3) * 0.4, Color(0.75, 0.82, 1.0, 0.5 * twinkle), true, -1.0, true)
        var font: Font = get_theme_default_font()
        if font != null and not title.is_empty():
            draw_string(font, Vector2(24, size.y - 26), Loc.t(title).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(tint, 0.16))
        var inset: Vector2 = Vector2(40, 30)
        var positions: PackedVector2Array = []
        for star: Dictionary in stars:
            positions.append(inset + (star.position as Vector2) * (size - 2.0 * inset))
        for i: int in range(1, positions.size()):
            if i < unlocked:
                draw_line(positions[i - 1], positions[i], Color(tint, 0.25), 7.0, true)
                draw_line(positions[i - 1], positions[i], Color(tint.lightened(0.4), 0.95), 2.2, true)
            else:
                draw_dashed_line(positions[i - 1], positions[i], Color("#7F92C0"), 1.4, 6.0, true, true)
        for i: int in positions.size():
            var major: bool = stars[i].major
            var radius: float = 9.0 if major else 4.8
            var lit: bool = i < unlocked
            var color: Color = tint.lightened(0.35) if lit else Color("#5C6F92")
            if i == unlocked:
                color = Color("#FFF0AD")
                radius += 1.5 + sin(_pulse) * 1.5
                draw_arc(positions[i], radius * 2.6, 0.0, TAU, 40, Color(color, 0.55 + 0.3 * sin(_pulse)), 2.0, true)
            if lit or i == unlocked:
                for glow: int in 3:
                    draw_circle(positions[i], radius * (3.4 - float(glow)), Color(color, 0.07 + 0.05 * float(glow)), true, -1.0, true)
                var spark: float = radius * 2.3
                draw_line(positions[i] - Vector2(spark, 0), positions[i] + Vector2(spark, 0), Color(color, 0.55), 1.2, true)
                draw_line(positions[i] - Vector2(0, spark), positions[i] + Vector2(0, spark), Color(color, 0.55), 1.2, true)
            if major:
                draw_arc(positions[i], radius * 1.7, 0.0, TAU, 32, Color(color, 0.75), 1.8, true)
            draw_circle(positions[i], radius, color, true, -1.0, true)
            draw_circle(positions[i], radius * 0.45, Color(1, 1, 1, 0.9 if lit else 0.25), true, -1.0, true)
        # Khung viền gỗ mảnh để bầu trời không bị "dán" lên giấy da.
        draw_rect(rect, Color("#5A3519"), false, 4.0)
        draw_rect(rect.grow(-4.0), Color(tint, 0.35), false, 1.5)
