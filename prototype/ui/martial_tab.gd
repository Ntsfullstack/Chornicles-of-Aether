class_name MartialTab
extends HBoxContainer
## Tab Chiến Kỹ: thẻ trường phái ở trên, cây kỹ năng vẽ tay trên nền mực tối, thẻ chi tiết bên phải.
## Tự giữ trạng thái chọn (static) vì CharacterMenu dựng lại nội dung mỗi khi chỉ số đổi.

const INK_BG := Color("#241812")
const INK_BG_2 := Color("#33231A")
const LINE_OFF := Color("#6E5A46")
const NODE_FILL := Color("#1A120D")
const LOCK_TINT := Color(0.34, 0.33, 0.36)
const TIER_LABELS: Array[String] = ["I", "II", "III", "IV", "V"]
const ROW_REALM: Array[int] = [0, 0, 30, 40, 70]
const NODE_SIZE := 100.0
const KIND_NAME := {"active": "Chủ động", "passive": "Bị động", "ultimate": "Tối thượng", "variant": "Biến thể"}
const STAT_NAME := {"atk": "Tấn công", "hp": "Máu", "skill_power": "Sức mạnh kỹ năng", "crit": "Chí mạng",
    "mana_regen": "Hồi mana", "armor": "Giáp", "damage_reduction": "Giảm sát thương",
    "crit_dmg": "Sát thương chí mạng", "dodge": "Né tránh", "mana": "Mana", "int": "Trí tuệ"}

static var school_id: String = ""
static var selected_id: String = ""

var stats: CharacterStats
var school: Dictionary = {}
var nodes: Array = []
var points: Dictionary = {}
var buttons: Dictionary = {}
var graph: Control
var lock_texture: Texture2D = preload("res://assets/icons/game-icons/ui_lock.svg")
var _time: float = 0.0
var _flake_center := Vector2.ZERO
var _flake_radius: float = 240.0


static func create(character_stats: CharacterStats) -> MartialTab:
    var tab := MartialTab.new()
    tab.stats = character_stats
    return tab


func _ready() -> void:
    add_theme_constant_override("separation", 16)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    var schools: Array = MartialArtsDB.schools(stats.character_id)
    if schools.is_empty():
        return
    if MartialArtsDB.school(stats.character_id, school_id).is_empty():
        school_id = str((schools[0] as Dictionary).get("id", ""))
        selected_id = ""
    school = MartialArtsDB.school(stats.character_id, school_id)
    nodes = school.get("nodes", [])
    var left := VBoxContainer.new()
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.size_flags_stretch_ratio = 1.45
    left.add_theme_constant_override("separation", 10)
    add_child(left)
    left.add_child(_tree_panel())
    # Cột phải: chọn trường phái + chi tiết ô — cây hoa tuyết bên trái được trọn chiều cao.
    var right := VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 10)
    add_child(right)
    right.add_child(_school_bar(schools))
    var detail_scroll := ScrollContainer.new()
    detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(detail_scroll)
    var card := _detail_card(_node_by_id(selected_id))
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.add_child(card)


func _process(delta: float) -> void:
    _time += delta
    if graph != null:
        for id: String in buttons:
            if _is_learnable(_node_by_id(id)):
                (buttons[id] as Control).queue_redraw()


# ---------------------------------------------------------------- trường phái
func _school_bar(schools: Array) -> Control:
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 10)
    for value: Variant in schools:
        var s: Dictionary = value
        var id: String = str(s.get("id", ""))
        var color := _school_color(s)
        var active: bool = id == school_id
        var equipped: bool = id in stats.equipped_martial_arts
        var card := Button.new()
        card.name = "School_" + id
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.custom_minimum_size = Vector2(0, 92)
        card.focus_mode = Control.FOCUS_NONE
        var style := StyleBoxFlat.new()
        style.bg_color = INK_BG if active else Color("#F3E4C2")
        style.border_color = color if active else Color("#C9AE80")
        style.set_border_width_all(3 if active else 2)
        style.border_width_bottom = 6 if active else 2
        style.set_corner_radius_all(14)
        for state in ["normal", "hover", "pressed", "focus"]:
            card.add_theme_stylebox_override(state, style)
        var box := VBoxContainer.new()
        box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        box.offset_left = 14
        box.offset_right = -10
        box.offset_top = 8
        box.add_theme_constant_override("separation", 2)
        box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.add_child(box)
        var title := CozyTheme.label_style(Label.new(), 22, color.lightened(0.25) if active else color.darkened(0.45), true, 0)
        title.text = ("★ " if equipped else "") + str(s.get("name_vi", id))
        title.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(title)
        var weapon: String = str(s.get("weapon", ""))
        var sub := CozyTheme.label_style(Label.new(), 15, Color("#D8C6A6") if active else CozyTheme.INK_SOFT, false, 0)
        sub.text = "%s · %s" % [weapon.left(1).to_upper() + weapon.substr(1), Elements.display_name(str(s.get("element", "none")))]
        sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(sub)
        var mastery := ProgressBar.new()
        mastery.max_value = float(s.get("mastery_max", 30))
        mastery.value = stats.martial_mastery_level(id)
        mastery.show_percentage = false
        mastery.custom_minimum_size = Vector2(0, 8)
        mastery.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var fill := StyleBoxFlat.new()
        fill.bg_color = color
        fill.set_corner_radius_all(4)
        var track := StyleBoxFlat.new()
        track.bg_color = Color(0, 0, 0, 0.25)
        track.set_corner_radius_all(4)
        mastery.add_theme_stylebox_override("fill", fill)
        mastery.add_theme_stylebox_override("background", track)
        box.add_child(mastery)
        card.pressed.connect(func():
            school_id = id
            selected_id = ""
            _rebuild())
        bar.add_child(card)
    return bar


# ---------------------------------------------------------------- cây
func _tree_panel() -> Control:
    var panel := PanelContainer.new()
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var style := StyleBoxFlat.new()
    style.bg_color = INK_BG
    style.border_color = Color("#5A3E28")
    style.set_border_width_all(3)
    style.set_corner_radius_all(18)
    panel.add_theme_stylebox_override("panel", style)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    graph = Control.new()
    graph.name = "MartialSkillTree"
    graph.custom_minimum_size = Vector2(430, 610)
    graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
    graph.clip_contents = true
    scroll.add_child(graph)
    for value: Variant in nodes:
        var node: Dictionary = value
        var button := _node_button(node)
        graph.add_child(button)
        buttons[str(node.get("id", ""))] = button
    graph.resized.connect(_layout_nodes)
    graph.draw.connect(_draw_graph)
    _layout_nodes.call_deferred()
    return panel


## Bố cục hoa tuyết: ô Huyền thoại ở tâm, 3 cánh chính (mỗi cột một cánh, cách nhau 120°), bậc I ở đầu
## cánh và bậc càng cao càng gần tâm. Kích thước theo khung (thu nhỏ ô khi khung hẹp).
func _layout_nodes() -> void:
    var w: float = graph.size.x
    var h: float = maxf(graph.size.y, graph.custom_minimum_size.y)
    # Cánh trên dài r, hai cánh dưới chỉ xuống 0.5r → chiều cao cần 1.5r; chiều rộng cần √3·r.
    var reach: float = minf((h - 120.0) / 1.5, (w - 150.0) / 1.732)
    _flake_radius = maxf(reach, 160.0)
    _flake_center = Vector2(w * 0.5, 60.0 + _flake_radius)
    var step: float = _flake_radius / 4.0
    var node_scale: float = clampf(step / 128.0, 0.6, 0.95)
    for value: Variant in nodes:
        var node: Dictionary = value
        var slot: int = clampi(int(node.get("slot", 1)), 1, 13) - 1
        var p: Vector2 = _flake_center
        if slot < 12:
            var col: int = slot % 3
            var row: int = floori(float(slot) / 3.0)
            p = _flake_center + Vector2.from_angle(_arm_angle(col)) * step * float(4 - row)
        var id: String = str(node.get("id", ""))
        points[id] = p
        var b: Control = buttons[id]
        b.pivot_offset = b.size * 0.5
        b.scale = Vector2.ONE * (minf(1.0, node_scale * 1.15) if slot == 12 else node_scale)
        b.position = p - b.size * 0.5
    graph.queue_redraw()


## Góc cánh theo cột: giữa hướng lên, trái chéo xuống trái, phải chéo xuống phải.
static func _arm_angle(col: int) -> float:
    return [deg_to_rad(150.0), deg_to_rad(-90.0), deg_to_rad(30.0)][clampi(col, 0, 2)]


func _draw_graph() -> void:
    var color := _school_color(school)
    var c: Vector2 = _flake_center
    var r: float = _flake_radius
    var step: float = r / 4.0
    # Quầng màu trường phái quanh tâm.
    for i in 6:
        graph.draw_circle(c, r * 0.55 - i * r * 0.08, Color(color, 0.025 + i * 0.008))
    # Vòng bậc: lục giác mờ (đỉnh nằm trên các cánh) + số La Mã + yêu cầu hạng.
    var font: Font = CozyTheme.font(true, 800)
    for row in 4:
        var ring_r: float = step * float(4 - row)
        var hexagon := PackedVector2Array()
        for k in 7:
            hexagon.append(c + Vector2.from_angle(deg_to_rad(-90.0 + 60.0 * k)) * ring_r)
        graph.draw_polyline(hexagon, Color(color, 0.10 if row % 2 == 0 else 0.06), 2.0, true)
        var label_at: Vector2 = c + Vector2(step * 0.62, -ring_r + 8.0)
        graph.draw_string(font, label_at, Loc.t(TIER_LABELS[row]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#B89A72", 0.85))
        if ROW_REALM[row] > 0:
            var ok: bool = stats.realm_cap() >= ROW_REALM[row]
            graph.draw_string(CozyTheme.font(false, 700), label_at + Vector2(0, 18), Loc.t("Bậc %d") % ROW_REALM[row], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#8FD18B") if ok else Color("#C9806E"))
    if ROW_REALM[4] > 0:
        var ok_crown: bool = stats.realm_cap() >= ROW_REALM[4]
        graph.draw_string(CozyTheme.font(false, 700), c + Vector2(-26, step * 0.5 + 26), Loc.t("Bậc %d") % ROW_REALM[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#8FD18B") if ok_crown else Color("#C9806E"))
    # Xương hoa tuyết: 3 cánh chính (sau các ô) + 3 cánh phụ xen giữa, mỗi cánh có nhánh chữ V.
    for k in 6:
        var angle: float = deg_to_rad(-90.0 + 60.0 * k)
        var main_arm: bool = k % 2 == 0
        var length: float = r * (1.0 if main_arm else 0.62)
        var dir := Vector2.from_angle(angle)
        var spine := Color(color, 0.30) if main_arm else Color(color, 0.16)
        graph.draw_line(c, c + dir * length, spine, 3.0 if main_arm else 2.0, true)
        var twigs: Array = [0.5, 0.82] if not main_arm else [0.35, 0.62, 0.88]
        for t: float in twigs:
            var base: Vector2 = c + dir * length * t
            var twig: float = (r * 0.13) if main_arm else (r * 0.10)
            for side: float in [-1.0, 1.0]:
                var twig_dir := Vector2.from_angle(angle + side * deg_to_rad(42.0))
                graph.draw_line(base, base + twig_dir * twig, Color(spine, spine.a * 0.8), 2.0, true)
        graph.draw_circle(c + dir * length, 4.0 if main_arm else 3.0, Color(color, 0.35))
    # Đường nối điều kiện: đoạn thẳng như mạng tinh thể, sáng theo màu trường phái khi đủ điều kiện.
    for value: Variant in nodes:
        var node: Dictionary = value
        var to: Vector2 = points.get(str(node.get("id", "")), Vector2.ZERO)
        for req_value: Variant in node.get("requires", []):
            var req: Dictionary = req_value
            var from_id: String = str(req.get("skill", ""))
            if not points.has(from_id):
                continue
            var from: Vector2 = points[from_id]
            var lit: bool = stats.skill_level(from_id) >= int(req.get("level", 1))
            var gap: float = 44.0 * (buttons[from_id] as Control).scale.x
            var dir: Vector2 = (to - from).normalized()
            var a: Vector2 = from + dir * gap
            var b: Vector2 = to - dir * gap
            if lit:
                graph.draw_line(a, b, Color(color, 0.28), 12.0, true)
                graph.draw_line(a, b, color.lightened(0.35), 4.0, true)
            else:
                graph.draw_line(a, b, Color(LINE_OFF, 0.7), 4.0, true)
            var mid: Vector2 = (a + b) * 0.5
            var tag := "%d" % int(req.get("level", 1))
            graph.draw_circle(mid, 12.0, Color("#1A120D"))
            graph.draw_arc(mid, 12.0, 0.0, TAU, 24, color if lit else LINE_OFF, 2.0, true)
            graph.draw_string(font, mid + Vector2(-5 if tag.length() == 1 else -9, 6), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE if lit else Color("#B9A58C"))


func _node_button(node: Dictionary) -> Button:
    var id: String = str(node.get("id", ""))
    var b := Button.new()
    b.name = "MartialNode_" + id
    b.custom_minimum_size = Vector2(NODE_SIZE, NODE_SIZE)
    b.size = Vector2(NODE_SIZE, NODE_SIZE)
    b.focus_mode = Control.FOCUS_NONE
    b.tooltip_text = str(node.get("name_vi", ""))
    var empty := StyleBoxEmpty.new()
    for state in ["normal", "hover", "pressed", "focus", "disabled"]:
        b.add_theme_stylebox_override(state, empty)
    var path: String = str(node.get("icon", ""))
    var icon: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
    b.draw.connect(func(): _draw_node(b, node, icon))
    var level: int = stats.martial_node_level(id)
    var badge := Label.new()
    badge.name = "LevelBadge"
    badge.text = "%d/10" % level
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.add_theme_font_override("font", CozyTheme.font(true, 800))
    badge.add_theme_font_size_override("font_size", 14)
    badge.add_theme_color_override("font_color", Color("#FFE7B0") if level > 0 else Color("#B8A68E"))
    var pill := StyleBoxFlat.new()
    pill.bg_color = Color("#120C08", 0.92)
    pill.border_color = _school_color(school) if level > 0 else LINE_OFF
    pill.set_border_width_all(2)
    pill.set_corner_radius_all(9)
    pill.content_margin_left = 6
    pill.content_margin_right = 6
    badge.add_theme_stylebox_override("normal", pill)
    badge.position = Vector2(NODE_SIZE * 0.5 - 24, NODE_SIZE - 22)
    badge.size = Vector2(48, 20)
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(badge)
    b.pressed.connect(func():
        selected_id = id
        _rebuild())
    return b


func _draw_node(b: Button, node: Dictionary, icon: Texture2D) -> void:
    var id: String = str(node.get("id", ""))
    var kind: String = str(node.get("kind", "active"))
    var level: int = stats.martial_node_level(id)
    var open: bool = level > 0 or _requirements_met(node)
    var color := _school_color(school)
    var frame: Color = Color("#E9B949") if kind == "ultimate" else (Color("#B98BE8") if kind == "variant" else (Color("#C9D2DA") if kind == "passive" else color))
    var c := Vector2(NODE_SIZE * 0.5, NODE_SIZE * 0.5 - 6)
    var r: float = 44.0 if kind == "ultimate" else (36.0 if kind == "passive" else 40.0)
    if id == selected_id:
        b.draw_circle(c, r + 14.0, Color(1, 0.95, 0.75, 0.16))
        b.draw_arc(c, r + 10.0, 0.0, TAU, 48, Color("#FFF2C8"), 3.0, true)
    if _is_learnable(node):
        var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
        b.draw_arc(c, r + 8.0 + pulse * 3.0, 0.0, TAU, 48, Color(color, 0.35 + 0.4 * pulse), 3.0, true)
    var shape := _shape(kind, c, r)
    b.draw_colored_polygon(shape, NODE_FILL)
    var outline := shape.duplicate()
    outline.append(shape[0])
    b.draw_polyline(outline, frame if open else LINE_OFF, 4.0 if kind == "ultimate" else 3.0, true)
    if kind == "variant":
        b.draw_arc(c, r - 6.0, 0.0, TAU, 40, Color(frame, 0.55), 2.0, true)
    if kind == "ultimate":
        var inner := _shape(kind, c, r - 7.0)
        inner.append(inner[0])
        b.draw_polyline(inner, Color(frame, 0.5), 2.0, true)
    if icon != null:
        var s: float = r * (1.25 if kind == "passive" else 1.45)
        b.draw_texture_rect(icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false,
            Color.WHITE if level > 0 else (Color(0.72, 0.72, 0.72) if open else LOCK_TINT))
    # Vòng tiến độ cấp (0..10) bao ngoài.
    if level > 0:
        b.draw_arc(c, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * level / 10.0, 40, color.lightened(0.2), 4.0, true)
    if not open:
        b.draw_circle(c + Vector2(r * 0.62, -r * 0.62), 13.0, Color("#120C08"))
        b.draw_texture_rect(lock_texture, Rect2(c + Vector2(r * 0.62 - 9, -r * 0.62 - 9), Vector2(18, 18)), false, Color("#D8C6A6"))
    if level >= 10:
        b.draw_string(CozyTheme.font(true, 800), c + Vector2(r * 0.45, -r * 0.5), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#FFD866"))


func _shape(kind: String, c: Vector2, r: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    var sides: int = 4 if kind == "passive" else (8 if kind == "ultimate" else 32)
    var offset: float = 0.0 if kind == "passive" else (PI / 8.0 if kind == "ultimate" else 0.0)
    var rr: float = r * (1.18 if kind == "passive" else 1.0)
    for i in sides:
        var a: float = offset + TAU * i / sides - PI * 0.5
        pts.append(c + Vector2.from_angle(a) * rr)
    return pts


# ---------------------------------------------------------------- chi tiết
func _detail_card(node: Dictionary) -> Control:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(18))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var color := _school_color(school)
    if node.is_empty():
        var title := CozyTheme.label_style(Label.new(), 26, color.darkened(0.45), true, 0)
        title.text = str(school.get("name_vi", ""))
        box.add_child(title)
        var desc := _body(str(school.get("description", "")), 18)
        box.add_child(desc)
        box.add_child(_school_equip_row())
        var hint := _body("Chạm một ô Chiến Kỹ để xem chi tiết. Ô sáng nhấp nháy là ô đã đủ điều kiện học.", 16)
        hint.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
        box.add_child(hint)
        return panel
    var id: String = str(node.get("id", ""))
    var kind: String = str(node.get("kind", "active"))
    var level: int = stats.martial_node_level(id)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 14)
    box.add_child(head)
    var icon := TextureRect.new()
    var path: String = str(node.get("icon", ""))
    icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
    icon.custom_minimum_size = Vector2(88, 88)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    head.add_child(icon)
    var titles := VBoxContainer.new()
    titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    titles.alignment = BoxContainer.ALIGNMENT_CENTER
    head.add_child(titles)
    var name_label := CozyTheme.label_style(Label.new(), 30, CozyTheme.INK, true, 0)
    name_label.text = str(node.get("name_vi", id))
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    titles.add_child(name_label)
    var chips := HBoxContainer.new()
    chips.add_theme_constant_override("separation", 6)
    titles.add_child(chips)
    var kind_color: Color = Color("#C8901E") if kind == "ultimate" else (Color("#8A5BC4") if kind == "variant" else (Color("#6F7C88") if kind == "passive" else color.darkened(0.25)))
    chips.add_child(_chip(str(KIND_NAME.get(kind, "Kỹ năng")), kind_color))
    chips.add_child(_chip("Cấp %d/10" % level, CozyTheme.WOOD))
    if node.has("mechanic") and kind != "passive":
        chips.add_child(_chip(_mechanic_name(str(node.get("mechanic", ""))), Color("#4F7A8C")))
    box.add_child(_body(str(node.get("description", "")), 21))
    var reqs: Array = node.get("requires", [])
    if not reqs.is_empty():
        box.add_child(_section("Điều kiện"))
        for req_value: Variant in reqs:
            var req: Dictionary = req_value
            var ok := true
            var text := ""
            if req.has("skill"):
                var rid := str(req.get("skill", ""))
                ok = stats.skill_level(rid) >= int(req.get("level", 1))
                text = "%s đạt cấp %d" % [str(_node_by_id(rid).get("name_vi", rid)), int(req.get("level", 1))]
            elif req.has("realm"):
                ok = stats.realm_cap() >= int(req.get("realm", 1))
                text = "Hạng %d trở lên" % int(req.get("realm", 1))
            var line := _body(("✓  " if ok else "✗  ") + text, 19)
            line.add_theme_color_override("font_color", CozyTheme.GOOD if ok else CozyTheme.BAD)
            box.add_child(line)
    box.add_child(_section("Chỉ số"))
    box.add_child(_stats_grid(node, level))
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 10)
    box.add_child(actions)
    var learn := Button.new()
    learn.name = "LearnMartialNode"
    learn.text = "Tối đa" if level >= 10 else ("Học" if level == 0 else "Nâng cấp")
    if level >= 5 and level < 10:
        learn.text += " · 1 trang sách cổ"
    learn.custom_minimum_size = Vector2(170, 56)
    learn.theme_type_variation = &"PrimaryButton"
    learn.disabled = not stats.can_learn_martial_node(school_id, id)
    learn.pressed.connect(func(): stats.learn_martial_node(school_id, id))
    actions.add_child(learn)
    if kind in ["active", "ultimate", "variant"] and level > 0:
        var assign := Button.new()
        assign.text = "Gắn vào ô"
        assign.custom_minimum_size = Vector2(150, 56)
        assign.disabled = not (school_id in stats.equipped_martial_arts or stats.equipped_martial_arts.size() < 2)
        assign.pressed.connect(func(): _assign_popup(id, kind))
        actions.add_child(assign)
    var foot := _body("Điểm kỹ năng: %d · Trang sách cổ: %d%s" % [stats.skill_points, stats.count_of("martial_tome_fragment"), _learn_reason(node, level, learn.disabled)], 15)
    foot.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
    box.add_child(foot)
    box.add_child(_school_equip_row())
    return panel


func _stats_grid(node: Dictionary, level: int) -> Control:
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 18)
    grid.add_theme_constant_override("v_separation", 2)
    var next: int = mini(level + 1, 10)
    var rows: Array[Array] = []
    if str(node.get("kind", "")) == "passive":
        var bonus: Dictionary = node.get("bonus_per_level", {})
        for key: String in bonus:
            var current := float(bonus[key]) * level
            var upcoming := float(bonus[key]) * next
            if key in ["skill_power", "crit_dmg", "lifesteal", "healing_power"]:
                rows.append([str(STAT_NAME.get(key, key)), "%+.2f%%" % (current * 100.0), "%+.2f%%" % (upcoming * 100.0)])
            elif key == "damage_reduction":
                rows.append([str(STAT_NAME.get(key, key)), "%+.2f%%" % current, "%+.2f%%" % upcoming])
            else:
                rows.append([str(STAT_NAME.get(key, key)), "%+.2f" % current, "%+.2f" % upcoming])
    else:
        var table: Dictionary = node.get("stats_by_level", {})
        var cur: Dictionary = table.get(str(maxi(level, 1)), {})
        var nxt: Dictionary = table.get(str(next), cur)
        rows.append(["Sát thương", "×%.2f" % float(cur.get("power", 0)) if level > 0 else "—", "×%.2f" % float(nxt.get("power", 0))])
        rows.append(["Hồi chiêu", "%.1f giây" % float(cur.get("cooldown", 0)) if level > 0 else "—", "%.1f giây" % float(nxt.get("cooldown", 0))])
        rows.append(["Mana", "%d" % int(cur.get("mana", 0)) if level > 0 else "—", "%d" % int(nxt.get("mana", 0))])
    for cell: String in ["", "Hiện tại", "Cấp %d" % next if level < 10 else "Tối đa"]:
        var h := _cell(cell, 15)
        h.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
        grid.add_child(h)
    for row: Array in rows:
        grid.add_child(_cell(str(row[0]), 19))
        grid.add_child(_cell(str(row[1]), 19))
        var up := _cell(("→ " + str(row[2])) if level < 10 else "", 19)
        up.add_theme_color_override("font_color", CozyTheme.GOOD)
        grid.add_child(up)
    return grid


func _school_equip_row() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var equipped: bool = school_id in stats.equipped_martial_arts
    var equip := Button.new()
    equip.name = "Equip_" + school_id
    equip.text = "Tháo trường phái" if equipped else "Trang bị trường phái"
    equip.custom_minimum_size = Vector2(220, 50)
    equip.disabled = not equipped and stats.equipped_martial_arts.size() >= 2
    equip.pressed.connect(func():
        if equipped:
            stats.unequip_martial_art(school_id)
        else:
            stats.equip_martial_art(school_id))
    row.add_child(equip)
    var count := _body("Đang dùng %d/2 trường phái" % stats.equipped_martial_arts.size(), 15)
    count.add_theme_color_override("font_color", CozyTheme.INK_SOFT)
    count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    count.autowrap_mode = TextServer.AUTOWRAP_OFF
    row.add_child(count)
    return row


func _assign_popup(id: String, kind: String) -> void:
    var popup := PopupMenu.new()
    popup.name = "MartialAssignPopup"
    if kind == "ultimate":
        popup.add_item("Ô Tối thượng", 2)
    else:
        popup.add_item("Ô Kỹ năng 1", 0)
        popup.add_item("Ô Kỹ năng 2", 1)
    popup.popup_hide.connect(popup.queue_free)
    popup.id_pressed.connect(func(slot: int):
        stats.equip_martial_node(school_id, id, ["skill_one", "skill_two", "ultimate"][slot])
        popup.queue_free())
    add_child(popup)
    popup.popup_centered(Vector2(260, 160))


# ---------------------------------------------------------------- tiện ích
func _rebuild() -> void:
    var parent := get_parent()
    if parent == null:
        return
    var fresh := MartialTab.create(stats)
    var index: int = get_index()
    parent.remove_child(self)
    parent.add_child(fresh)
    parent.move_child(fresh, index)
    queue_free()


func _node_by_id(id: String) -> Dictionary:
    for value: Variant in nodes:
        if str((value as Dictionary).get("id", "")) == id:
            return value
    return {}


func _slot_node(slot: int) -> Dictionary:
    for value: Variant in nodes:
        if int((value as Dictionary).get("slot", 0)) == slot:
            return value
    return {}


func _requirements_met(node: Dictionary) -> bool:
    for req_value: Variant in node.get("requires", []):
        var req: Dictionary = req_value
        if req.has("skill") and stats.skill_level(str(req.get("skill", ""))) < int(req.get("level", 1)):
            return false
        if req.has("realm") and stats.realm_cap() < int(req.get("realm", 1)):
            return false
    return true


func _is_learnable(node: Dictionary) -> bool:
    return not node.is_empty() and stats.martial_node_level(str(node.get("id", ""))) == 0 and _requirements_met(node)


func _learn_reason(node: Dictionary, level: int, disabled: bool) -> String:
    if not disabled or level >= 10:
        return ""
    if not _requirements_met(node):
        return " · Chưa đủ điều kiện"
    if stats.skill_points <= 0:
        return " · Cần thêm điểm kỹ năng (lên cấp)"
    if level >= 5:
        return " · Cần trang sách cổ"
    return ""


func _mechanic_name(mechanic: String) -> String:
    return {"dash": "Lướt", "projectile": "Phóng", "field": "Vùng", "trap": "Bẫy", "control": "Khống chế",
        "summon": "Triệu hồi", "buff": "Cường hoá", "counter": "Phản đòn", "combo": "Liên hoàn",
        "reaction": "Kích nổ", "variant": "Biến thể", "ultimate": "Tối thượng"}.get(mechanic, "Kỹ năng")


func _school_color(s: Dictionary) -> Color:
    var colors: Variant = s.get("colors", [])
    if colors is Array and not (colors as Array).is_empty():
        return Color(str((colors as Array)[0]))
    return CozyTheme.AMBER


func _chip(text: String, color: Color) -> Control:
    var label := Label.new()
    label.text = text
    label.add_theme_font_override("font", CozyTheme.font(true, 800))
    label.add_theme_font_size_override("font_size", 17)
    label.add_theme_color_override("font_color", Color.WHITE)
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(10)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 2
    style.content_margin_bottom = 2
    label.add_theme_stylebox_override("normal", style)
    return label


func _section(text: String) -> Control:
    var label := CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD, true, 0)
    label.text = text.to_upper()
    return label


func _body(text: String, font_size: int) -> Label:
    var label := CozyTheme.label_style(Label.new(), font_size, CozyTheme.INK, false, 0)
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label


func _cell(text: String, font_size: int) -> Label:
    var label := _body(text, font_size)
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    return label
