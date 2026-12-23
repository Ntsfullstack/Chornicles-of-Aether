class_name MartialTab
extends HBoxContainer
## Tab Chiến Kỹ: thẻ trường phái ở trên, cây kỹ năng vẽ tay trên nền mực tối, thẻ chi tiết bên phải.
## Tự giữ trạng thái chọn (static) vì CharacterMenu dựng lại nội dung mỗi khi chỉ số đổi.

const INK_BG := Color("#1E1510")
const INK_BG_2 := Color("#2B1E17")
const LINE_OFF := Color("#74604B")
const LINE_GROOVE := Color("#120B08")
const NODE_FILL := Color("#18110C")
const LOCK_TINT := Color(0.36, 0.35, 0.38)
const TIER_LABELS: Array[String] = ["I", "II", "III", "IV", "V"]
const TIER_SUBTITLES: Array[String] = ["Khởi đầu", "Tinh thông", "Cao cấp", "Tuyệt kỹ", "Chí tôn"]
const NODE_SIZE := 96.0
const KIND_NAME := {"active": "Chủ động", "passive": "Bị động", "ultimate": "Tối thượng", "variant": "Biến thể"}
const STAT_NAME := {"atk": "Tấn công", "hp": "Máu", "skill_power": "Sức mạnh kỹ năng", "crit": "Chí mạng",
    "mana_regen": "Hồi mana", "armor": "Giáp", "damage_reduction": "Giảm sát thương",
    "crit_dmg": "Sát thương chí mạng", "dodge": "Né tránh", "mana": "Mana", "int": "Trí tuệ"}
## Tọa độ chuẩn hóa (x_norm 0..1, tier_row 0..4) theo slot 1..13, thiết kế phẳng (planar)
## để mọi nhánh nối (kể cả biến thể 1->11, 4->12 và đường dài 3->8, 7->13) đi qua hành lang trống,
## không cắt qua bất kỳ ô kỹ năng hay đường nối nào khác.
const SLOT_LAYOUT := {
    1: Vector2(0.26, 0.0),
    2: Vector2(0.64, 0.0),
    3: Vector2(0.94, 0.0),
    11: Vector2(0.05, 1.0),
    4: Vector2(0.31, 1.0),
    6: Vector2(0.55, 1.0),
    5: Vector2(0.76, 1.0),
    12: Vector2(0.05, 2.0),
    7: Vector2(0.38, 2.0),
    8: Vector2(0.83, 2.0),
    9: Vector2(0.17, 3.0),
    10: Vector2(0.66, 3.0),
    13: Vector2(0.50, 4.0),
}

static var school_id: String = ""
static var selected_id: String = ""
static var _saved_scroll_y: int = 0

var stats: CharacterStats
var school: Dictionary = {}
var nodes: Array = []
var points: Dictionary = {}
var node_rows: Dictionary = {}
var buttons: Dictionary = {}
var graph: Control
var _tree_scroll: ScrollContainer
var lock_texture: Texture2D = preload("res://assets/icons/game-icons/ui_lock.svg")
var _time: float = 0.0
var _hovered_id: String = ""
var _node_scale: float = 0.96
var _row_ys: PackedFloat32Array = PackedFloat32Array()
var _rail_width: float = 112.0
var _tree_left: float = 138.0
var _tree_right: float = 960.0
var _edges_cache: Array[Dictionary] = []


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
    right.add_child(_build_hint_header())  # Items B3: nút "Gợi ý Build" (chỉ thêm, không đổi cây)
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
        graph.queue_redraw()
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
        sub.text = "%s · %s" % [Loc.t(weapon.left(1).to_upper() + weapon.substr(1)), Elements.display_name(str(s.get("element", "none")))]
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
    _tree_scroll = ScrollContainer.new()
    _tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(_tree_scroll)
    graph = Control.new()
    graph.name = "MartialSkillTree"
    graph.custom_minimum_size = Vector2(540, 760)
    graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
    graph.clip_contents = true
    _tree_scroll.add_child(graph)
    for value: Variant in nodes:
        var node: Dictionary = value
        var button := _node_button(node)
        graph.add_child(button)
        buttons[str(node.get("id", ""))] = button
    graph.resized.connect(_layout_nodes)
    graph.draw.connect(_draw_graph)
    _layout_nodes.call_deferred()
    if _saved_scroll_y > 0:
        _tree_scroll.set_deferred("scroll_vertical", _saved_scroll_y)
    _build_hint_attach()  # Items B3: lớp vẽ đè tô sáng nhánh gợi ý (không đổi vị trí ô/đường nối)
    return panel


## Bố cục cây 5 tầng phẳng (planar): mỗi tầng nằm trên một hàng rõ ràng với thanh bậc I–V bên trái,
## các hành lang ngang/dọc mở rộng hoàn toàn để đường dẫn năng lượng bo góc không cắt qua ô kỹ năng nào.
func _layout_nodes() -> void:
    var w: float = maxf(graph.size.x, graph.custom_minimum_size.x)
    var h: float = maxf(graph.size.y, graph.custom_minimum_size.y)
    _rail_width = clampf(w * 0.115, 92.0, 122.0)
    _tree_left = _rail_width + 44.0
    _tree_right = w - 58.0
    var usable_w: float = maxf(_tree_right - _tree_left, 340.0)
    var top_pad: float = 52.0
    var bottom_pad: float = 102.0
    var row_step: float = maxf((h - top_pad - bottom_pad) / 4.0, 146.0)
    _row_ys.resize(5)
    for r: int in 5:
        _row_ys[r] = top_pad + row_step * float(r)
    _node_scale = clampf(minf(usable_w / 760.0, row_step / 158.0), 0.78, 0.94)
    points.clear()
    node_rows.clear()
    for value: Variant in nodes:
        var node: Dictionary = value
        var id: String = str(node.get("id", ""))
        var slot: int = clampi(int(node.get("slot", 1)), 1, 13)
        var coord: Vector2 = SLOT_LAYOUT.get(slot, Vector2(0.5, 0.0))
        var row: int = clampi(int(round(coord.y)), 0, 4)
        var p := Vector2(_tree_left + coord.x * usable_w, _row_ys[row])
        points[id] = p
        node_rows[id] = row
        var b: Control = buttons[id]
        b.pivot_offset = b.size * 0.5
        var sc: float = minf(1.06, _node_scale * 1.08) if slot == 13 else _node_scale
        b.scale = Vector2.ONE * sc
        b.position = p - b.size * 0.5
    _build_edge_routes()
    graph.queue_redraw()


## Tính toán trước toàn bộ đường dẫn bo góc (rounded orthogonal conduit) giữa các ô điều kiện.
## Cổng ra/vào được sắp theo thứ tự X trái→phải và phân tầng làn ngang để triệt tiêu chồng chéo.
func _build_edge_routes() -> void:
    _edges_cache.clear()
    var raw_edges: Array[Dictionary] = []
    var out_by_from: Dictionary = {}
    var in_by_to: Dictionary = {}
    for value: Variant in nodes:
        var node: Dictionary = value
        var to_id: String = str(node.get("id", ""))
        if not points.has(to_id):
            continue
        for req_value: Variant in node.get("requires", []):
            var req: Dictionary = req_value
            if not req.has("skill"):
                continue
            var from_id: String = str(req.get("skill", ""))
            if not points.has(from_id):
                continue
            var edge: Dictionary = {
                "from_id": from_id,
                "to_id": to_id,
                "req_level": int(req.get("level", 1)),
                "from_row": int(node_rows.get(from_id, 0)),
                "to_row": int(node_rows.get(to_id, 0)),
                "from_pos": points[from_id] as Vector2,
                "to_pos": points[to_id] as Vector2,
            }
            raw_edges.append(edge)
            if not out_by_from.has(from_id):
                out_by_from[from_id] = []
            (out_by_from[from_id] as Array).append(edge)
            if not in_by_to.has(to_id):
                in_by_to[to_id] = []
            (in_by_to[to_id] as Array).append(edge)

    # Sắp xếp cổng xuất (theo target X) và cổng nhập (theo source X) để nhánh không bao giờ bắt chéo.
    for from_id: String in out_by_from:
        var list: Array = out_by_from[from_id]
        list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
            return (a["to_pos"] as Vector2).x < (b["to_pos"] as Vector2).x)
        var n: int = list.size()
        var spacing: float = 15.0 * _node_scale
        for i: int in n:
            (list[i] as Dictionary)["out_dx"] = (float(i) - float(n - 1) * 0.5) * spacing
            (list[i] as Dictionary)["out_idx"] = i
            (list[i] as Dictionary)["out_count"] = n

    for to_id: String in in_by_to:
        var list: Array = in_by_to[to_id]
        list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
            return (a["from_pos"] as Vector2).x < (b["from_pos"] as Vector2).x)
        var n: int = list.size()
        var spacing: float = 22.0 * _node_scale
        for i: int in n:
            (list[i] as Dictionary)["in_dx"] = (float(i) - float(n - 1) * 0.5) * spacing
            (list[i] as Dictionary)["in_idx"] = i
            (list[i] as Dictionary)["in_count"] = n

    var pill_positions: Array[Vector2] = []
    for edge: Dictionary in raw_edges:
        var from_id: String = edge["from_id"]
        var to_id: String = edge["to_id"]
        var from_pos: Vector2 = edge["from_pos"]
        var to_pos: Vector2 = edge["to_pos"]
        var from_row: int = edge["from_row"]
        var to_row: int = edge["to_row"]
        var from_scale: float = (buttons[from_id] as Control).scale.x
        var to_scale: float = (buttons[to_id] as Control).scale.x
        var from_kind: String = str(_node_by_id(from_id).get("kind", "active"))
        var to_kind: String = str(_node_by_id(to_id).get("kind", "active"))
        var exit_y_off: float = 50.0 * from_scale
        var entry_y_off: float = (46.0 if to_kind == "ultimate" else (39.0 if to_kind == "passive" else 42.0)) * to_scale
        var start := Vector2(from_pos.x + float(edge.get("out_dx", 0.0)), from_pos.y + exit_y_off)
        var end := Vector2(to_pos.x + float(edge.get("in_dx", 0.0)), to_pos.y - entry_y_off)
        var raw_pts := PackedVector2Array()
        var pill_pos := (start + end) * 0.5

        if to_row > from_row + 1:
            # Đường nối vượt tầng (ví dụ 3->8 hoặc 7->13): đi thẳng qua hành lang dọc trống giữa các tầng.
            var lane_x: float = _find_clear_corridor_x(start.x, from_row, to_row)
            var top_gutter_y: float = (_row_ys[from_row] + _row_ys[from_row + 1]) * 0.5
            var bot_gutter_y: float = (_row_ys[to_row - 1] + _row_ys[to_row]) * 0.5 + 4.0
            raw_pts.append(start)
            if absf(lane_x - start.x) > 4.0:
                raw_pts.append(Vector2(start.x, top_gutter_y))
                raw_pts.append(Vector2(lane_x, top_gutter_y))
            raw_pts.append(Vector2(lane_x, bot_gutter_y))
            raw_pts.append(Vector2(end.x, bot_gutter_y))
            raw_pts.append(end)
            # Đặt nhãn điều kiện trên đoạn dọc thoáng ngang hàng trung gian.
            var mid_row: int = floori(float(from_row + to_row) * 0.5)
            pill_pos = Vector2(lane_x, _row_ys[mid_row])
        elif to_row == from_row + 1:
            var gutter_top: float = start.y + 8.0
            var gutter_bot: float = end.y - 12.0
            var gutter_mid: float = (gutter_top + gutter_bot) * 0.5
            var bus_y: float = gutter_mid
            # Nếu cùng một ô cha có nhiều nhánh cùng rẽ sang một phía (vd 1->4 và 1->6), tách độ cao bus.
            var out_count: int = int(edge.get("out_count", 1))
            var dx_span: float = end.x - start.x
            if out_count >= 3 and dx_span > 90.0:
                bus_y = lerpf(gutter_top, gutter_bot, 0.22)
            elif out_count >= 3 and dx_span > 12.0 and dx_span <= 90.0:
                bus_y = lerpf(gutter_top, gutter_bot, 0.56)
            elif int(edge.get("in_count", 1)) >= 2 and dx_span < -20.0:
                bus_y = lerpf(gutter_top, gutter_bot, 0.54)
            raw_pts.append(start)
            if absf(end.x - start.x) <= 6.0:
                raw_pts.append(end)
                pill_pos = Vector2(start.x, gutter_mid)
            else:
                raw_pts.append(Vector2(start.x, bus_y))
                raw_pts.append(Vector2(end.x, bus_y))
                raw_pts.append(end)
                if absf(end.x - start.x) >= 62.0:
                    pill_pos = Vector2(lerpf(start.x, end.x, 0.52), bus_y)
                else:
                    pill_pos = Vector2((start.x + end.x) * 0.5, bus_y)
        else:
            # Trường hợp dự phòng cùng tầng hoặc đi ngược.
            var bus_y: float = maxf(start.y, end.y) + 22.0
            raw_pts.append(start)
            raw_pts.append(Vector2(start.x, bus_y))
            raw_pts.append(Vector2(end.x, bus_y))
            raw_pts.append(end)
            pill_pos = Vector2((start.x + end.x) * 0.5, bus_y)

        # Đẩy nhẹ nhãn nếu vô tình quá sát nhãn khác.
        for prev: Vector2 in pill_positions:
            if pill_pos.distance_to(prev) < 34.0:
                pill_pos.y += 18.0 if pill_pos.y >= prev.y else -18.0
        pill_positions.append(pill_pos)

        var smooth_pts: PackedVector2Array = _round_corners(raw_pts, 16.0 * _node_scale)
        var total_len: float = _polyline_length(smooth_pts)
        edge["points"] = smooth_pts
        edge["length"] = total_len
        edge["start"] = start
        edge["end"] = end
        edge["pill_pos"] = pill_pos
        edge["from_kind"] = from_kind
        _edges_cache.append(edge)


func _find_clear_corridor_x(preferred_x: float, from_row: int, to_row: int) -> float:
    var clearance: float = 56.0 * _node_scale
    var blocked: bool = false
    for id: String in points:
        var r: int = int(node_rows.get(id, -1))
        if r > from_row and r < to_row:
            if absf((points[id] as Vector2).x - preferred_x) < clearance:
                blocked = true
                break
    if not blocked:
        return preferred_x
    for offset: float in [64.0, -64.0, 110.0, -110.0]:
        var cand: float = clampf(preferred_x + offset, _tree_left - 24.0, _tree_right + 28.0)
        var ok: bool = true
        for id: String in points:
            var r: int = int(node_rows.get(id, -1))
            if r > from_row and r < to_row and absf((points[id] as Vector2).x - cand) < clearance:
                ok = false
                break
        if ok:
            return cand
    return preferred_x


func _round_corners(raw: PackedVector2Array, radius: float) -> PackedVector2Array:
    # Loại bỏ các điểm trùng nhau liên tiếp.
    var pts := PackedVector2Array()
    for p: Vector2 in raw:
        if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 1.5:
            pts.append(p)
    if pts.size() <= 2:
        return pts
    var out := PackedVector2Array()
    out.append(pts[0])
    for i: int in range(1, pts.size() - 1):
        var p0: Vector2 = pts[i - 1]
        var p1: Vector2 = pts[i]
        var p2: Vector2 = pts[i + 1]
        var v01: Vector2 = p1 - p0
        var v12: Vector2 = p2 - p1
        var d01: float = v01.length()
        var d12: float = v12.length()
        if d01 < 1.0 or d12 < 1.0 or absf(v01.normalized().dot(v12.normalized())) > 0.995:
            out.append(p1)
            continue
        var r: float = minf(radius, minf(d01 * 0.45, d12 * 0.45))
        var a: Vector2 = p1 - v01.normalized() * r
        var b: Vector2 = p1 + v12.normalized() * r
        var steps: int = 6
        for s: int in range(0, steps + 1):
            var t: float = float(s) / float(steps)
            var u: float = 1.0 - t
            out.append(u * u * a + 2.0 * u * t * p1 + t * t * b)
    out.append(pts[pts.size() - 1])
    return out


func _polyline_length(pts: PackedVector2Array) -> float:
    var total: float = 0.0
    for i: int in range(1, pts.size()):
        total += pts[i - 1].distance_to(pts[i])
    return total


func _sample_polyline(pts: PackedVector2Array, total_len: float, t_norm: float) -> Vector2:
    if pts.is_empty():
        return Vector2.ZERO
    var target: float = clampf(t_norm, 0.0, 1.0) * total_len
    var acc: float = 0.0
    for i: int in range(1, pts.size()):
        var seg: float = pts[i - 1].distance_to(pts[i])
        if acc + seg >= target and seg > 0.001:
            return pts[i - 1].lerp(pts[i], (target - acc) / seg)
        acc += seg
    return pts[pts.size() - 1]


func _draw_dashed_polyline(pts: PackedVector2Array, color: Color, width: float, dash_len: float, gap_len: float) -> void:
    if pts.size() < 2:
        return
    var cycle: float = dash_len + gap_len
    var dist: float = 0.0
    for i: int in range(1, pts.size()):
        var a: Vector2 = pts[i - 1]
        var b: Vector2 = pts[i]
        var seg_len: float = a.distance_to(b)
        if seg_len < 0.5:
            continue
        var dir: Vector2 = (b - a) / seg_len
        var local: float = 0.0
        while local < seg_len:
            var phase: float = fposmod(dist + local, cycle)
            if phase < dash_len:
                var step_len: float = minf(dash_len - phase, seg_len - local)
                graph.draw_line(a + dir * local, a + dir * (local + step_len), color, width, true)
                local += step_len
            else:
                local += minf(cycle - phase, seg_len - local)
        dist += seg_len


func _draw_graph() -> void:
    if _row_ys.size() < 5:
        return
    var w: float = graph.size.x
    var h: float = maxf(graph.size.y, graph.custom_minimum_size.y)
    var color := _school_color(school)
    var title_font: Font = CozyTheme.font(true, 800)
    var body_font: Font = CozyTheme.font(false, 700)

    # 1. Nền giấy mực tối theo từng tầng + hào quang nhẹ quanh ô Tối thượng tầng V.
    for r: int in 5:
        var band_top: float = 0.0 if r == 0 else (_row_ys[r - 1] + _row_ys[r]) * 0.5
        var band_bot: float = h if r == 4 else (_row_ys[r] + _row_ys[r + 1]) * 0.5
        if r % 2 == 1:
            graph.draw_rect(Rect2(0.0, band_top, w, band_bot - band_top), Color(1.0, 0.92, 0.80, 0.025))
        if r > 0:
            graph.draw_line(Vector2(_rail_width + 12.0, band_top), Vector2(w - 22.0, band_top), Color(color, 0.09), 1.0, true)

    # Quầng sáng trường phái nhẹ quanh tầng Chí tôn (slot 13).
    var crown_node: Dictionary = _slot_node(13)
    var crown_pos: Vector2 = points.get(str(crown_node.get("id", "")), Vector2(w * 0.5, _row_ys[4]))
    for i: int in 5:
        graph.draw_circle(crown_pos, (145.0 - float(i) * 24.0) * _node_scale, Color(color, 0.022 + float(i) * 0.008))

    # 2. Thanh trục bậc I–V bên trái (tách biệt hẳn khỏi khu vực đường nối).
    var rail_x: float = _rail_width * 0.5
    graph.draw_rect(Rect2(0.0, 0.0, _rail_width, h), Color(0.06, 0.04, 0.03, 0.42))
    graph.draw_line(Vector2(_rail_width, 16.0), Vector2(_rail_width, h - 16.0), Color("#5A3E28", 0.55), 1.5, true)
    graph.draw_line(Vector2(rail_x, _row_ys[0]), Vector2(rail_x, _row_ys[4]), Color(color, 0.22), 2.0, true)
    for r: int in 5:
        var cy: float = _row_ys[r]
        var med := Vector2(rail_x, cy - 6.0)
        graph.draw_circle(med, 19.0, Color("#17100B"))
        graph.draw_arc(med, 19.0, 0.0, TAU, 32, Color(color, 0.48 if r == 4 else 0.30), 2.0, true)
        var roman: String = Loc.t(TIER_LABELS[r])
        var r_size: Vector2 = title_font.get_string_size(roman, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
        graph.draw_string(title_font, med + Vector2(-r_size.x * 0.5, 6.0), roman, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#E8CFA3") if r < 4 else Color("#FFD978"))
        var sub: String = Loc.t(TIER_SUBTITLES[r])
        var s_size: Vector2 = body_font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
        graph.draw_string(body_font, Vector2(rail_x - s_size.x * 0.5, cy + 28.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#A99276", 0.85))

    # 3. Đường dẫn năng lượng bo góc (3 lớp: chưa mở → đã mở → đang chọn/di chuột).
    var focus_id: String = _hovered_id if not _hovered_id.is_empty() else selected_id
    var has_focus: bool = not focus_id.is_empty()
    var sorted_edges: Array[Dictionary] = _edges_cache.duplicate()
    sorted_edges.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var a_lit: int = 1 if stats.skill_level(str(a["from_id"])) >= int(a["req_level"]) else 0
        var b_lit: int = 1 if stats.skill_level(str(b["from_id"])) >= int(b["req_level"]) else 0
        var a_foc: int = 2 if (has_focus and (str(a["from_id"]) == focus_id or str(a["to_id"]) == focus_id)) else 0
        var b_foc: int = 2 if (has_focus and (str(b["from_id"]) == focus_id or str(b["to_id"]) == focus_id)) else 0
        return (a_lit + a_foc) < (b_lit + b_foc))

    for edge: Dictionary in sorted_edges:
        var from_id: String = edge["from_id"]
        var to_id: String = edge["to_id"]
        var pts: PackedVector2Array = edge["points"]
        if pts.size() < 2:
            continue
        var lit: bool = stats.skill_level(from_id) >= int(edge["req_level"])
        var focused: bool = has_focus and (from_id == focus_id or to_id == focus_id)
        var dim_factor: float = 1.0 if (not has_focus or focused) else 0.45
        var start: Vector2 = edge["start"]
        var end: Vector2 = edge["end"]

        # Rãnh chìm nền tạo chiều sâu bản khắc cổ.
        graph.draw_polyline(pts, Color(LINE_GROOVE, 0.85 * dim_factor), 7.5, true)

        if lit:
            var glow_w: float = 13.0 if focused else 10.0
            graph.draw_polyline(pts, Color(color, (0.30 if focused else 0.19) * dim_factor), glow_w, true)
            graph.draw_polyline(pts, Color(color, 0.78 * dim_factor), 4.6 if focused else 3.8, true)
            graph.draw_polyline(pts, Color(color.lightened(0.55), 0.95 * dim_factor), 2.0, true)
            # Hạt năng lượng trôi dọc đường dẫn từ cha → con.
            var total_len: float = float(edge["length"])
            if total_len > 24.0:
                var bead_count: int = 2 if total_len > 220.0 else 1
                var speed: float = 0.28 if focused else 0.20
                for bi: int in bead_count:
                    var t_pos: float = fposmod(_time * speed + float(bi) / float(bead_count) + float(from_id.hash() % 100) * 0.01, 1.0)
                    var bp: Vector2 = _sample_polyline(pts, total_len, t_pos)
                    graph.draw_circle(bp, 5.5 if focused else 4.2, Color(color, 0.35 * dim_factor))
                    graph.draw_circle(bp, 2.8 if focused else 2.2, Color(1.0, 0.97, 0.86, 0.92 * dim_factor))
        else:
            var dash_col: Color = Color("#F5DFB0", 0.90) if focused else Color(LINE_OFF, 0.80 * dim_factor)
            if focused:
                graph.draw_polyline(pts, Color("#FFF0C2", 0.16), 8.0, true)
            _draw_dashed_polyline(pts, dash_col, 2.8 if focused else 2.2, 8.0, 6.0)

        if focused:
            graph.draw_polyline(pts, Color("#FFF3CC", 0.55 if lit else 0.35), 1.6, true)

        # Chốt nguồn (socket dot) dưới ô cha & mũi tên hướng vào đỉnh ô con.
        var port_col: Color = color.lightened(0.35) if lit else (Color("#EED49B") if focused else Color(LINE_OFF, 0.85))
        port_col.a *= dim_factor
        graph.draw_circle(start, 3.6, Color("#120B08"))
        graph.draw_circle(start, 2.6, port_col)
        var tip := end + Vector2(0.0, 2.0)
        var arrow := PackedVector2Array([
            tip,
            tip + Vector2(-5.5, -8.0),
            tip + Vector2(0.0, -5.8),
            tip + Vector2(5.5, -8.0),
        ])
        graph.draw_colored_polygon(arrow, port_col)

    # 4. Vẽ nhãn cấp điều kiện ("Cấp 3", "Cấp 5"...) ở lớp trên cùng của đường dẫn để luôn sắc nét.
    for edge: Dictionary in sorted_edges:
        var from_id: String = edge["from_id"]
        var to_id: String = edge["to_id"]
        var lit: bool = stats.skill_level(from_id) >= int(edge["req_level"])
        var focused: bool = has_focus and (from_id == focus_id or to_id == focus_id)
        var dim_factor: float = 1.0 if (not has_focus or focused) else 0.50
        var pill_pos: Vector2 = edge["pill_pos"]
        var tag: String = "C%d" % int(edge["req_level"])
        var ts: Vector2 = body_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
        var pw: float = maxf(ts.x + 12.0, 28.0)
        var ph: float = 19.0
        var rect := Rect2(pill_pos - Vector2(pw, ph) * 0.5, Vector2(pw, ph))
        var bg := Color("#160F0A", 0.96 * dim_factor)
        var border := (color.lightened(0.2) if lit else (Color("#F3D79B") if focused else LINE_OFF))
        border.a *= dim_factor
        _draw_rounded_pill(rect, bg, border, 6.0, 1.8 if focused else 1.4)
        var txt_col := Color("#FFF6DC", dim_factor) if (lit or focused) else Color("#C8B49B", dim_factor)
        graph.draw_string(body_font, Vector2(pill_pos.x - ts.x * 0.5, pill_pos.y + 4.5), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, txt_col)

    # 5. Nhãn Hạng (Bậc 30/40/50/70) đặt gọn sang khoảng trống ngang cạnh đúng những ô có yêu cầu hạng.
    for value: Variant in nodes:
        var node: Dictionary = value
        var req_realm: int = _node_realm_req(node)
        if req_realm <= 0:
            continue
        var id: String = str(node.get("id", ""))
        if not points.has(id):
            continue
        var slot: int = int(node.get("slot", 0))
        var p: Vector2 = points[id]
        var ok: bool = stats.realm_cap() >= req_realm
        var r_tag: String = Loc.t("Bậc %d") % req_realm
        var rs: Vector2 = body_font.get_string_size(r_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
        var rw: float = rs.x + 14.0
        var rh: float = 20.0
        var offset := Vector2(54.0 * _node_scale + rw * 0.5, -4.0)
        if slot == 9:
            offset = Vector2(-(52.0 * _node_scale + rw * 0.5), -4.0)
        elif slot == 10:
            offset = Vector2(56.0 * _node_scale + rw * 0.5, -4.0)
        elif slot == 12:
            offset = Vector2(52.0 * _node_scale + rw * 0.5, -4.0)
        elif slot == 13:
            offset = Vector2(60.0 * _node_scale + rw * 0.5, -4.0)
        var r_center: Vector2 = p + offset
        var r_rect := Rect2(r_center - Vector2(rw, rh) * 0.5, Vector2(rw, rh))
        var r_col: Color = Color("#7ED97A") if ok else Color("#E0836E")
        _draw_rounded_pill(r_rect, Color("#150E0A", 0.94), Color(r_col, 0.78), 7.0, 1.5)
        graph.draw_string(body_font, Vector2(r_center.x - rs.x * 0.5, r_center.y + 4.5), r_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, r_col)

    # 6. Chú thích bằng hình vẽ vector sắc nét ở đáy khung cây (không phụ thuộc glyph font).
    var legend_y: float = maxf(h - 16.0, _row_ys[4] + 74.0)
    var lx: float = _rail_width + 20.0
    var items: Array = [
        ["active", "Chủ động", color.lightened(0.25)],
        ["passive", "Bị động", Color("#C9D2DA")],
        ["variant", "Biến thể", Color("#C29AF0")],
        ["ultimate", "Tối thượng", Color("#F0C559")],
        ["locked", "Chưa đủ ĐK", Color("#A7927A")],
        ["lit", "Đã mở nhánh", color.lightened(0.35)],
    ]
    for item: Variant in items:
        var entry: Array = item
        var sym: String = str(entry[0])
        var txt: String = Loc.t(str(entry[1]))
        var col: Color = entry[2]
        var sz: Vector2 = body_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
        var icon_w: float = 20.0 if sym in ["locked", "lit"] else 14.0
        if lx + icon_w + 6.0 + sz.x > w - 16.0:
            break
        var ic := Vector2(lx + icon_w * 0.5, legend_y - 4.0)
        if sym == "active":
            graph.draw_arc(ic, 5.5, 0.0, TAU, 20, col, 1.8, true)
        elif sym == "passive":
            var dm := _shape("passive", ic, 5.2)
            dm.append(dm[0])
            graph.draw_polyline(dm, col, 1.8, true)
        elif sym == "variant":
            graph.draw_arc(ic, 5.8, 0.0, TAU, 20, col, 1.6, true)
            graph.draw_arc(ic, 3.0, 0.0, TAU, 16, col, 1.4, true)
        elif sym == "ultimate":
            var oc := _shape("ultimate", ic, 6.0)
            oc.append(oc[0])
            graph.draw_polyline(oc, col, 1.8, true)
        elif sym == "locked":
            _draw_dashed_polyline(PackedVector2Array([ic + Vector2(-9.0, 0.0), ic + Vector2(9.0, 0.0)]), col, 2.0, 5.0, 4.0)
        elif sym == "lit":
            graph.draw_line(ic + Vector2(-9.0, 0.0), ic + Vector2(9.0, 0.0), Color(color, 0.35), 6.0, true)
            graph.draw_line(ic + Vector2(-9.0, 0.0), ic + Vector2(9.0, 0.0), col, 2.2, true)
        graph.draw_string(body_font, Vector2(lx + icon_w + 6.0, legend_y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#D8C6AE", 0.88))
        lx += icon_w + 6.0 + sz.x + 18.0


func _draw_rounded_pill(rect: Rect2, fill: Color, border: Color, radius: float, border_w: float) -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = fill
    sb.border_color = border
    sb.set_border_width_all(int(round(border_w)))
    sb.set_corner_radius_all(int(round(radius)))
    graph.draw_style_box(sb, rect)


func _node_realm_req(node: Dictionary) -> int:
    for req_value: Variant in node.get("requires", []):
        var req: Dictionary = req_value
        if req.has("realm"):
            return int(req.get("realm", 0))
    return 0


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
    b.mouse_entered.connect(func():
        _hovered_id = id
        if graph != null:
            graph.queue_redraw())
    b.mouse_exited.connect(func():
        if _hovered_id == id:
            _hovered_id = ""
            if graph != null:
                graph.queue_redraw())
    var level: int = stats.martial_node_level(id)
    var badge := Label.new()
    badge.name = "LevelBadge"
    badge.text = "%d/10" % level
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.add_theme_font_override("font", CozyTheme.font(true, 800))
    badge.add_theme_font_size_override("font_size", 13)
    badge.add_theme_color_override("font_color", Color("#FFE7B0") if level > 0 else Color("#B8A68E"))
    var pill := StyleBoxFlat.new()
    pill.bg_color = Color("#120C08", 0.94)
    pill.border_color = _school_color(school) if level > 0 else LINE_OFF
    pill.set_border_width_all(2)
    pill.set_corner_radius_all(9)
    pill.content_margin_left = 5
    pill.content_margin_right = 5
    badge.add_theme_stylebox_override("normal", pill)
    badge.position = Vector2(NODE_SIZE * 0.5 - 24, NODE_SIZE - 21)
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
    var c := Vector2(NODE_SIZE * 0.5, NODE_SIZE * 0.5 - 5.0)
    var r: float = 40.0 if kind == "ultimate" else (32.0 if kind == "passive" else 36.0)
    if id == selected_id:
        b.draw_circle(c, r + 13.0, Color(1.0, 0.95, 0.75, 0.16))
        b.draw_arc(c, r + 9.0, 0.0, TAU, 48, Color("#FFF2C8"), 3.0, true)
    elif id == _hovered_id:
        b.draw_arc(c, r + 8.0, 0.0, TAU, 48, Color(frame, 0.55), 2.2, true)
    if _is_learnable(node):
        var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
        b.draw_arc(c, r + 7.0 + pulse * 3.0, 0.0, TAU, 48, Color(color, 0.35 + 0.4 * pulse), 2.8, true)
    var shape := _shape(kind, c, r)
    b.draw_colored_polygon(shape, NODE_FILL)
    var outline := shape.duplicate()
    outline.append(shape[0])
    b.draw_polyline(outline, frame if open else LINE_OFF, 3.8 if kind == "ultimate" else 2.8, true)
    if kind == "variant":
        b.draw_arc(c, r - 5.5, 0.0, TAU, 40, Color(frame, 0.55), 1.8, true)
    if kind == "ultimate":
        var inner := _shape(kind, c, r - 6.5)
        inner.append(inner[0])
        b.draw_polyline(inner, Color(frame, 0.55), 1.8, true)
    if icon != null:
        var s: float = r * (1.22 if kind == "passive" else 1.44)
        b.draw_texture_rect(icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false,
            Color.WHITE if level > 0 else (Color(0.75, 0.75, 0.75) if open else LOCK_TINT))
    # Vòng tiến độ cấp (0..10) bao ngoài.
    if level > 0:
        b.draw_arc(c, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * level / 10.0, 40, color.lightened(0.2), 3.6, true)
    if not open:
        b.draw_circle(c + Vector2(r * 0.62, -r * 0.62), 12.0, Color("#120C08"))
        b.draw_texture_rect(lock_texture, Rect2(c + Vector2(r * 0.62 - 8, -r * 0.62 - 8), Vector2(16, 16)), false, Color("#D8C6A6"))
    if level >= 10:
        b.draw_string(CozyTheme.font(true, 800), c + Vector2(r * 0.45, -r * 0.48), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#FFD866"))


func _shape(kind: String, c: Vector2, r: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    var sides: int = 4 if kind == "passive" else (8 if kind == "ultimate" else 32)
    var offset: float = 0.0 if kind == "passive" else (PI / 8.0 if kind == "ultimate" else 0.0)
    var rr: float = r * (1.16 if kind == "passive" else 1.0)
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
    if _tree_scroll != null:
        _saved_scroll_y = _tree_scroll.scroll_vertical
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


# ---------------------------------------------------------------- Items (Đợt B3): Gợi ý Build
## Chỉ thêm nút + popup + lớp vẽ đè (viền vàng quanh ô và dải sáng trên đường nối có sẵn) cho nhánh
## gợi ý. Không đụng SLOT_LAYOUT, _layout_nodes, _build_edge_routes hay số ô của cây.
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")
const BUILD_MARK := Color("#FFD45C")
## Build đang được đánh dấu (giữ qua các lần dựng lại tab); rỗng = không đánh dấu.
static var hint_build_id: String = ""
static var hint_class_id: String = ""


func _build_hint_header() -> Control:
    var row := HBoxContainer.new()
    row.name = "BuildHintRow"
    row.add_theme_constant_override("separation", 10)
    var note := CozyTheme.label_style(Label.new(), 15, CozyTheme.INK_SOFT, false, 0)
    note.name = "BuildHintActive"
    note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    note.clip_text = true
    var active: Dictionary = _active_build()
    note.text = (Loc.t("✦ Đang đánh dấu: %s") % Loc.t(str(active.get("name", "")))) if not active.is_empty() else ""
    row.add_child(note)
    var button := Button.new()
    button.name = "BuildHintButton"
    button.text = "Gợi ý Build"
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size = Vector2(170, 48)
    button.add_theme_font_size_override("font_size", 18)
    button.pressed.connect(_open_build_hint_popup)
    row.add_child(button)
    return row


func _active_build() -> Dictionary:
    if hint_build_id.is_empty() or hint_class_id != stats.character_id:
        return {}
    return ItemsItemization.preset(stats.character_id, hint_build_id)


func _build_focus() -> Array[String]:
    return ItemsItemization.focus_nodes(_active_build(), school_id)


func _build_hint_attach() -> void:
    for id: String in buttons:
        var b: Control = buttons[id]
        b.draw.connect(_draw_build_mark.bind(b, id))
    graph.draw.connect(_draw_build_branch)


## Viền vàng quanh ô thuộc nhánh gợi ý (vẽ sau _draw_node nên nằm đè lên trên).
func _draw_build_mark(b: Control, id: String) -> void:
    if not id in _build_focus():
        return
    var c := Vector2(NODE_SIZE * 0.5, NODE_SIZE * 0.5 - 5.0)
    var kind: String = str(_node_by_id(id).get("kind", "active"))
    var r: float = (40.0 if kind == "ultimate" else (32.0 if kind == "passive" else 36.0)) + 15.0
    b.draw_arc(c, r, 0.0, TAU, 48, Color(BUILD_MARK, 0.85), 3.0, true)
    b.draw_arc(c, r + 4.0, 0.0, TAU, 48, Color(BUILD_MARK, 0.25), 5.0, true)
    b.draw_string(CozyTheme.font(true, 800), c + Vector2(-r * 0.78 - 6.0, -r * 0.62), "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BUILD_MARK)


## Dải sáng chạy dọc các đường nối có sẵn giữa hai ô cùng thuộc nhánh gợi ý.
func _draw_build_branch() -> void:
    var focus: Array[String] = _build_focus()
    if focus.is_empty():
        return
    var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
    for edge: Dictionary in _edges_cache:
        if str(edge["from_id"]) in focus and str(edge["to_id"]) in focus:
            var pts: PackedVector2Array = edge["points"]
            if pts.size() >= 2:
                graph.draw_polyline(pts, Color(BUILD_MARK, 0.18 + 0.14 * pulse), 12.0, true)
                graph.draw_polyline(pts, Color(BUILD_MARK, 0.75), 2.4, true)


func _popup_host() -> Node:
    var node: Node = get_parent()
    while node != null:
        if node is CharacterMenu:
            return node
        node = node.get_parent()
    return self


func _open_build_hint_popup() -> void:
    var class_id: String = stats.character_id
    var popup: ModalPopup = ModalPopup.open(_popup_host(), Loc.t("Gợi ý Build · %s") % Loc.t(CharacterDB.display_name(class_id)), 1000)
    popup.name = "BuildHintPopup"
    popup.theme = CozyTheme.get_theme()
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.custom_minimum_size = Vector2(0, 560)
    popup.body.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 14)
    scroll.add_child(list)
    for value: Variant in ItemsItemization.presets(class_id):
        list.add_child(_build_card(value as Dictionary, popup))
    if not _active_build().is_empty():
        popup.add_action("Bỏ đánh dấu", func():
            hint_build_id = ""
            _rebuild())
    popup.add_action("Đóng", Callable(), true)


func _build_card(build: Dictionary, popup: ModalPopup) -> Control:
    var class_id: String = stats.character_id
    var build_id: String = str(build.get("id", ""))
    var card := PanelContainer.new()
    card.name = "BuildCard_" + build_id
    card.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(16))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)
    card.add_child(box)
    var title := CozyTheme.label_style(Label.new(), 26, CozyTheme.WOOD_DARK, true, 0)
    title.text = str(build.get("name", build_id))
    box.add_child(title)
    box.add_child(_body(str(build.get("description", "")), 17))
    var parts: Array[String] = []
    for entry_value: Variant in build.get("schools", []):
        var entry: Dictionary = entry_value
        var sid: String = str(entry.get("school", ""))
        var names: Array[String] = []
        for focus: Variant in entry.get("focus", []):
            names.append(Loc.t(str(MartialArtsDB.node(class_id, sid, str(focus)).get("name_vi", focus))))
        parts.append("%s (%s)" % [Loc.t(str(MartialArtsDB.school(class_id, sid).get("name_vi", sid))), " → ".join(names)])
    var schools_label := _body(Loc.t("Trường phái: %s") % " + ".join(parts), 16)
    schools_label.name = "BuildSchools"
    box.add_child(schools_label)
    var arts: Array[String] = []
    for art: Variant in build.get("inner_arts", []):
        var book: Dictionary = InnerArtsDB.get_book(str(art))
        arts.append(("✓ " if stats.owns_inner_art(str(art)) else "") + Loc.t(str(book.get("name_vi", art))))
    var arts_label := _body(Loc.t("Ấn Ký nên đi kèm: %s") % ", ".join(arts), 16)
    arts_label.name = "BuildInnerArts"
    box.add_child(arts_label)
    var mark := Button.new()
    mark.name = "MarkBuild_" + build_id
    mark.text = "Đang đánh dấu" if build_id == hint_build_id and hint_class_id == class_id else "Đánh dấu nhánh"
    mark.custom_minimum_size = Vector2(220, 50)
    mark.size_flags_horizontal = Control.SIZE_SHRINK_END
    mark.theme_type_variation = &"PrimaryButton"
    mark.pressed.connect(func():
        popup.close()
        _mark_build(build))
    box.add_child(mark)
    return card


## Đánh dấu nhánh gợi ý; nếu trường phái đang xem không thuộc build thì chuyển sang trường phái đầu của build.
func _mark_build(build: Dictionary) -> void:
    hint_build_id = str(build.get("id", ""))
    hint_class_id = stats.character_id
    var ids: Array[String] = ItemsItemization.preset_school_ids(build)
    if not ids.is_empty() and not school_id in ids:
        school_id = ids[0]
        selected_id = ""
    _rebuild()
