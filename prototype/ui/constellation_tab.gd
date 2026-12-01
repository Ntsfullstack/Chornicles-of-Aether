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
        card.custom_minimum_size = Vector2(196, 88)
        card.add_theme_font_size_override("font_size", 18)
        card.toggle_mode = true
        card.text = "%s · %d/21\n%s" % [def.name_vi, stats.constellation_count(id), ConstellationDB.STAT_LABELS[def.main]]
        card.pressed.connect(_select.bind(id))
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

    var footer: HBoxContainer = HBoxContainer.new()
    footer.add_theme_constant_override("separation", 12)
    right.add_child(footer)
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
    _title.text = def.name_vi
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
        _next.text = "%s · %s" % [next.name_vi, next.effect]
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
    var _pulse: float
    var _background_stars: PackedVector2Array = []

    func _ready() -> void:
        var rng: RandomNumberGenerator = RandomNumberGenerator.new()
        rng.seed = 1701
        for i: int in 90:
            _background_stars.append(Vector2(rng.randf(), rng.randf()))
        resized.connect(queue_redraw)

    func _process(delta: float) -> void:
        if unlocked < stars.size():
            _pulse = fposmod(_pulse + delta * 3.0, TAU)
            queue_redraw()

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color("#101A31"))
        for i: int in _background_stars.size():
            draw_circle(_background_stars[i] * size, 0.75 + (i % 3) * 0.35, Color("#889CB965"), true, -1.0, true)
        var inset: Vector2 = Vector2(32, 24)
        var positions: PackedVector2Array = []
        for star: Dictionary in stars:
            positions.append(inset + (star.position as Vector2) * (size - 2.0 * inset))
        for i: int in range(1, positions.size()):
            var line_color: Color = Color("#F4CB727F") if i < unlocked else Color("#687DAB6E")
            draw_line(positions[i - 1], positions[i], line_color, 1.5, true)
        for i: int in positions.size():
            var major: bool = stars[i].major
            var radius: float = 9.0 if major else 4.5
            var color: Color = Color("#FFD979") if i < unlocked else Color("#5C6F92")
            if i == unlocked:
                color = Color("#FFF0AD")
                radius += 1.5 + sin(_pulse) * 1.5
            if i <= unlocked or major:
                draw_circle(positions[i], radius * 2.0, Color(color, 0.15), true, -1.0, true)
            if major:
                draw_arc(positions[i], radius * 1.65, 0.0, TAU, 32, Color(color, 0.6), 1.5, true)
            draw_circle(positions[i], radius, color, true, -1.0, true)
