class_name PrototypeWorldMap
extends Control

signal closed

const MapArea := preload("res://prototype/map_area.gd")
const MIN_ZOOM := 0.75
const MAX_ZOOM := 3.0
const LEGEND := [
    [&"player", "Người chơi"], [&"quest", "Nhiệm vụ"], [&"npc", "Nhân vật"],
    [&"shop", "Cửa hàng"], [&"forge", "Lò rèn"], [&"gate", "Cổng hầm"], [&"enemy", "Quái"], [&"treasure", "Kho báu"],
]

var area: MapArea
var player_position: Vector3
var player_yaw: float
var quest_position: Vector3
var enemy_positions: Array[Vector3] = []
## NPC có nhiệm vụ: [{"at": Vector3, "turn_in": bool}] (do prototype_main cập nhật).
var quest_npcs: Array[Dictionary] = []
var close_button: Button
var recenter_button: Button
var zoom := 1.0
var _focus_uv := Vector2(0.5, 0.5)
var _panel := Rect2()
var _surface := TextureRect.new()
var _ink := Control.new()
var _paper: ShaderMaterial
var _italic := FontVariation.new()
var _closing := false
var _mouse_drag := false
var _touches: Dictionary[int, Vector2] = {}
var _pointer := Vector2.INF
var _touch_marker := Vector2.INF
var _title: Label
var _tabs := HBoxContainer.new()
var _tab_scroll := ScrollContainer.new()
var _legend_origin := Vector2.ZERO
var _unexplored := false
var _areas: Array[MapArea] = []
var _tab_buttons := ButtonGroup.new()
var _placed_labels: Array[Rect2] = []

static func open(host: Node, map_area: MapArea, player: Vector3, quest: Vector3,
        enemies: Array[Vector3], yaw: float, areas: Array = []) -> PrototypeWorldMap:
    var map := PrototypeWorldMap.new()
    map.area = map_area
    map._areas.assign(areas)
    map.player_position = player
    map.quest_position = quest
    map.enemy_positions = enemies
    map.player_yaw = yaw
    host.add_child(map)
    return map

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    process_mode = Node.PROCESS_MODE_ALWAYS
    mouse_filter = Control.MOUSE_FILTER_STOP
    theme = CozyTheme.get_theme()
    _italic.base_font = CozyTheme.font(false, 800)
    _italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.22, 1.0), Vector2.ZERO)

    _surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _surface.texture = area.texture()
    _paper = area.parchment_material()
    _surface.material = _paper
    _surface.clip_contents = true
    add_child(_surface)
    _ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _ink.draw.connect(_draw_map_ink)
    _surface.add_child(_ink)

    _title = CozyTheme.label_style(Label.new(), 36, CozyTheme.WOOD_DARK)
    _title.text = "Bản đồ"
    add_child(_title)
    _tabs.add_theme_constant_override("separation", 8)
    for entry in _areas:
        var tab := Button.new()
        tab.name = entry.region_id
        tab.text = entry.region_name if entry.crystal_progress.is_empty() else "%s · %s" % [entry.region_name, entry.crystal_progress]
        tab.custom_minimum_size = Vector2(0, 56)
        tab.add_theme_font_size_override("font_size", 18)
        tab.toggle_mode = true
        tab.button_group = _tab_buttons
        tab.set_pressed_no_signal(entry == area)
        tab.pressed.connect(_select_area.bind(entry))
        _tabs.add_child(tab)
    # Tab nằm trong thanh cuộn ngang giữa tiêu đề và nút Đóng — nhiều vùng không đè lên nút.
    _tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    _tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _tab_scroll.add_child(_tabs)
    add_child(_tab_scroll)
    close_button = Button.new()
    close_button.name = "CloseMap"
    close_button.text = "Đóng"
    close_button.icon = _close_icon()
    close_button.custom_minimum_size = Vector2(148, 88)
    close_button.pressed.connect(_request_close)
    add_child(close_button)
    recenter_button = Button.new()
    recenter_button.text = "Về vị trí của tôi"
    recenter_button.custom_minimum_size = Vector2(200, 88)
    recenter_button.add_theme_font_size_override("font_size", 21)
    recenter_button.pressed.connect(_center_on_player)
    add_child(recenter_button)

    resized.connect(_layout)
    _center_on_player()
    _layout()

func _close_icon() -> ImageTexture:
    var image := Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
    for y in range(2, 16):
        for x in range(2, 16):
            if absi(x - y) <= 1 or absi(x + y - 17) <= 1:
                image.set_pixel(x, y, CozyTheme.INK)
    return ImageTexture.create_from_image(image)

func _layout() -> void:
    # Khung cố định theo màn hình (không co theo tỉ lệ vùng): cột trái là bản đồ, cột phải chú giải.
    const LEGEND_W := 250.0
    const HEADER_H := 118.0
    var insets: Vector4 = SafeArea.screen_insets(get_viewport())
    var margin := Vector2(maxf(maxf(16.0, size.x * 0.06), maxf(insets.x, insets.z) + 12.0),
        maxf(maxf(12.0, size.y * 0.05), maxf(insets.y, insets.w) + 8.0))
    _panel = Rect2(margin, (size - margin * 2.0).max(Vector2(640, 420)))
    var map_box := Rect2(_panel.position + Vector2(32, HEADER_H),
        Vector2(_panel.size.x - 64 - LEGEND_W - 24, _panel.size.y - HEADER_H - 30))
    var map_size := area.bounds.size
    var meters_to_pixels := maxf(0.1, minf(map_box.size.x / map_size.x, map_box.size.y / map_size.y))
    _surface.size = (map_size * meters_to_pixels).floor()
    _surface.position = (map_box.position + (map_box.size - _surface.size) * 0.5).floor()
    _ink.size = _surface.size
    _legend_origin = Vector2(map_box.end.x + 28, map_box.position.y)
    close_button.size = close_button.custom_minimum_size
    close_button.position = _panel.position + Vector2(_panel.size.x - close_button.size.x - 22, 14)
    _title.position = _panel.position + Vector2(36, 27)
    var tabs_x := _title.position.x + _title.get_minimum_size().x + 28
    _tab_scroll.position = Vector2(tabs_x, _panel.position.y + 30)
    _tab_scroll.size = Vector2(maxf(120.0, close_button.position.x - 16 - tabs_x), 64)
    recenter_button.size = recenter_button.custom_minimum_size
    recenter_button.position = Vector2(_legend_origin.x, _panel.end.y - recenter_button.size.y - 30)
    _unexplored = _area_unexplored()
    queue_redraw()
    _update_transform()
    # Tab đang chọn nổi rõ (sáng + chữ đậm màu), tab khác mờ đi.
    for child in _tabs.get_children():
        var button := child as Button
        var selected := button.name == area.region_id
        button.set_pressed_no_signal(selected)
        button.modulate = Color.WHITE if selected else Color(0.8, 0.74, 0.66)
        button.add_theme_color_override("font_color", CozyTheme.WOOD_DARK if selected else CozyTheme.INK)
        if selected:
            _tab_scroll.ensure_control_visible.call_deferred(button)

func _area_unexplored() -> bool:
    if area.region_id == "r0_village" or area.mask == null:
        return false
    for y in range(0, area.mask.get_height(), 4):
        for x in range(0, area.mask.get_width(), 4):
            if area.mask.get_pixel(x, y).r > 0.1:
                return false
    return true

func _center_on_player() -> void:
    for entry in _areas:
        if entry != area and entry.bounds.has_point(entry.local(player_position)):
            if not area.bounds.has_point(area.local(player_position)):
                _select_area(entry)
            break
    _focus_uv = area.uv(player_position)
    _update_transform()

func _select_area(entry: MapArea) -> void:
    if entry == area:
        return
    area = entry
    var tab := _tabs.get_node_or_null(entry.region_id) as Button
    if tab != null:
        tab.set_pressed_no_signal(true)
    _surface.texture = area.texture()
    _paper = area.parchment_material()
    _surface.material = _paper
    zoom = 1.0
    _focus_uv = Vector2(0.5, 0.5)
    _layout()

func _update_transform() -> void:
    if _paper == null:
        return
    var visible_uv := 1.0 / zoom
    # Giữ khung nhìn trong ảnh bản đồ (không lòi mép trống); zoom < 1 thì căn giữa.
    var half := visible_uv * 0.5
    if half >= 0.5:
        _focus_uv = Vector2(0.5, 0.5)
    else:
        _focus_uv = _focus_uv.clamp(Vector2.ONE * half, Vector2.ONE * (1.0 - half))
    var corner := _focus_uv - Vector2.ONE * half
    _paper.set_shader_parameter("uv_window", Vector4(corner.x, corner.y, visible_uv, visible_uv))
    _ink.queue_redraw()

func _pan_by(delta: Vector2) -> void:
    _focus_uv = (_focus_uv - delta / (_surface.size * zoom)).clamp(Vector2.ZERO, Vector2.ONE)
    _update_transform()

func _zoom_at(point: Vector2, factor: float) -> void:
    var offset := (point - _surface.position) / _surface.size - Vector2(0.5, 0.5)
    var old_zoom := zoom
    zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
    _focus_uv = (_focus_uv + offset * (1.0 / old_zoom - 1.0 / zoom)).clamp(Vector2.ZERO, Vector2.ONE)
    _update_transform()

func _process(_delta: float) -> void:
    if quest_position.is_finite():
        _ink.queue_redraw()

func update_world_state(player: Vector3, yaw: float, quest: Vector3, enemies: Array[Vector3]) -> void:
    player_position = player
    player_yaw = yaw
    quest_position = quest
    enemy_positions = enemies
    _ink.queue_redraw()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed(&"ui_cancel"):
        get_viewport().set_input_as_handled()
        _request_close()
    elif event is InputEventMouseMotion and _mouse_drag and not Rect2(Vector2.ZERO, size).has_point(event.position):
        _mouse_drag = false

func _gui_input(event: InputEvent) -> void:
    var map_rect := _surface.get_rect()
    if event is InputEventMouseButton:
        if event.device == InputEvent.DEVICE_ID_EMULATION:
            return
        if event.button_index == MOUSE_BUTTON_LEFT:
            _mouse_drag = event.pressed and map_rect.has_point(event.position)
            if event.pressed and not _panel.has_point(event.position):
                _request_close()
        elif event.pressed and map_rect.has_point(event.position):
            if event.button_index == MOUSE_BUTTON_WHEEL_UP:
                _zoom_at(event.position, 1.13)
            elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
                _zoom_at(event.position, 1.0 / 1.13)
    elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
        _pointer = event.position - _surface.position
        if _mouse_drag and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
            _pan_by(event.relative)
        _ink.queue_redraw()
    elif event is InputEventScreenTouch:
        if event.device == InputEvent.DEVICE_ID_EMULATION:
            return
        if not event.pressed or event.canceled:
            _touches.erase(event.index)
        elif not _panel.has_point(event.position):
            _request_close()
        elif map_rect.has_point(event.position):
            _touches[event.index] = event.position
            _touch_marker = event.position - _surface.position
            _ink.queue_redraw()
    elif event is InputEventScreenDrag and _touches.has(event.index):
        var old: Vector2 = _touches[event.index]
        _touches[event.index] = event.position
        _touch_marker = Vector2.INF
        if _touches.size() == 1:
            _pan_by(event.position - old)
        else:
            var indices := _touches.keys()
            if event.index != indices[0] and event.index != indices[1]:
                return
            var other: Vector2 = _touches[indices[1] if event.index == indices[0] else indices[0]]
            _pan_by((event.position - old) * 0.5)
            if old.distance_to(other) > 2.0:
                _zoom_at((event.position + other) * 0.5, event.position.distance_to(other) / old.distance_to(other))
    elif event is InputEventMagnifyGesture and map_rect.has_point(event.position):
        _zoom_at(event.position, event.factor)
    accept_event()

func _request_close() -> void:
    if not _closing:
        _closing = true
        closed.emit()

func marker_position(world: Vector3) -> Vector2:
    return ((area.uv(world) - _focus_uv) * zoom + Vector2(0.5, 0.5)) * _surface.size

func _marker_visible(world: Vector3, kind: StringName) -> bool:
    return world.is_finite() and area.bounds.has_point(area.local(world)) \
        and Rect2(Vector2.ZERO, _surface.size).has_point(marker_position(world)) \
        and (kind in [&"quest", &"player", &"treasure"] or area.region_id == "r0_village" or area.explored(world))

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.04, 0.82))
    draw_style_box(CozyTheme.wood_panel(22), _panel)
    draw_style_box(CozyTheme.parchment_panel(18), _panel.grow(-14))
    draw_style_box(CozyTheme.dark_inset(4), _surface.get_rect().grow(6))
    var origin := _legend_origin
    var label_font := CozyTheme.font(false, 750)
    draw_string(CozyTheme.font(true, 800), origin + Vector2(0, 21), Loc.t("CHÚ GIẢI"), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CozyTheme.WOOD_DARK)
    var step := minf(40.0, maxf(24.0, (recenter_button.position.y - origin.y - 70.0) / LEGEND.size()))
    for i in LEGEND.size():
        var p := origin + Vector2(11, 47 + step * i)
        MapArea.draw_icon(self, p, LEGEND[i][0], 11.0, 0.55 if i == 0 else 0.0)
        draw_string(label_font, p + Vector2(24, 6), Loc.t(LEGEND[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CozyTheme.INK)

func _draw_map_ink() -> void:
    _placed_labels.clear()
    var label_font := CozyTheme.font(false, 850)
    # Cổng hầm giữ chỗ trước để tên nằm sát cổng, địa danh khác tự dời.
    var gates: Array = area.landmarks.filter(func(mark: Dictionary) -> bool: return mark.kind == &"gate")
    for landmark: Dictionary in gates + area.landmarks.filter(func(mark: Dictionary) -> bool: return mark.kind != &"gate"):
        var at: Vector3 = landmark.position
        var kind: StringName = landmark.kind
        if not _marker_visible(at, kind):
            continue
        var point := marker_position(at)
        if kind != &"place":
            MapArea.draw_icon(_ink, point, kind, 13.0)
        var nearby := area.local(at).distance_to(area.local(player_position)) < 6.0
        if kind in [&"place", &"gate", &"shrine", &"stables", &"tavern", &"townhall", &"well"] or nearby or point.distance_to(_pointer) < 21.0 or point.distance_to(_touch_marker) < 24.0:
            if kind in [&"place", &"gate", &"shrine", &"stables", &"tavern", &"townhall", &"well"]:
                _draw_place_label(point, landmark.label)
            else:
                var offset: Vector2 = landmark.get("offset", Vector2(14, -9))
                _draw_map_text(label_font, point + offset, landmark.label, 18)
    for enemy in enemy_positions:
        if _marker_visible(enemy, &"enemy"):
            MapArea.draw_icon(_ink, marker_position(enemy), &"enemy", 8.0)
    for mark: Dictionary in quest_npcs:
        if _marker_visible(mark["at"], &"quest"):
            MapArea.draw_quest_npc(_ink, marker_position(mark["at"]) + Vector2(0, -15), 11.0, bool(mark["turn_in"]))
    if _marker_visible(quest_position, &"quest"):
        var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.004)
        MapArea.draw_icon(_ink, marker_position(quest_position) + Vector2(0, -17), &"quest", 13.0, 0, pulse)
    _draw_navigation(label_font)
    if _unexplored:
        var hint := Loc.t("Chưa khám phá — hãy đến %s để vẽ bản đồ") % Loc.t(area.region_name)
        var hint_size := 20
        var width := label_font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x
        if width > _ink.size.x - 24:
            hint = Loc.t("Chưa khám phá")
            hint_size = 22
            width = label_font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x
        var box := Rect2((_ink.size - Vector2(width + 32, 46)) * 0.5, Vector2(width + 32, 46))
        _ink.draw_style_box(CozyTheme.parchment_panel(10), box)
        _ink.draw_string(label_font, box.position + Vector2(16, 31), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, CozyTheme.WOOD_DARK)
    if _marker_visible(player_position, &"player"):
        MapArea.draw_icon(_ink, marker_position(player_position), &"player", 17.0, -player_yaw)

func _draw_map_text(font: Font, point: Vector2, label: String, font_size: int) -> void:
    label = Loc.t(label)
    var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    point.x = clampf(point.x, 6, maxf(6, _ink.size.x - label_width - 6))
    point.y = clampf(point.y, font_size + 4, _ink.size.y - 8)
    _ink.draw_string_outline(font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(CozyTheme.CREAM, 0.85))
    _ink.draw_string(font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CozyTheme.INK)

## Địa danh: chữ đậm trên dải giấy nhỏ, đặt dưới điểm để không đè icon nhiệm vụ.
func _draw_place_label(point: Vector2, label: String) -> void:
    label = Loc.t(label)
    var font := CozyTheme.font(true, 800)
    var font_size := 20
    var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
    var box := Rect2(point + Vector2(-text_size.x * 0.5 - 10, 16), text_size + Vector2(20, 8))
    box.position.x = clampf(box.position.x, 4, maxf(4, _ink.size.x - box.size.x - 4))
    box.position.y = clampf(box.position.y, 4, maxf(4, _ink.size.y - box.size.y - 4))
    # Tránh đè nhãn khác: dời xuống từng nấc cho tới khi trống.
    for _attempt in 6:
        var hit := false
        for other in _placed_labels:
            if other.grow(2).intersects(box):
                box.position.y = other.end.y + 4
                hit = true
        if not hit:
            break
    _placed_labels.append(box)
    var ribbon := StyleBoxFlat.new()
    ribbon.bg_color = Color(CozyTheme.CREAM, 0.82)
    ribbon.border_color = Color(CozyTheme.WOOD, 0.7)
    ribbon.set_border_width_all(1)
    ribbon.set_corner_radius_all(6)
    _ink.draw_style_box(ribbon, box)
    _ink.draw_string(font, box.position + Vector2(10, 4 + text_size.y * 0.78), label,
        HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CozyTheme.WOOD_DARK)

func _draw_navigation(font: Font) -> void:
    var point := _ink.size - Vector2(52, 52)
    _ink.draw_circle(point, 28, Color(CozyTheme.PARCHMENT, 0.84), true, -1, true)
    _ink.draw_arc(point, 27, 0, TAU, 40, CozyTheme.WOOD, 1.6, true)
    for arm in 8:
        var angle := TAU * arm / 8.0
        var tip := Vector2.UP.rotated(angle) * (25 if arm % 2 == 0 else 15)
        var side := Vector2.RIGHT.rotated(angle) * 4.0
        _ink.draw_colored_polygon(PackedVector2Array([point, point + side, point + tip]),
            CozyTheme.BAD if arm == 0 else CozyTheme.WOOD)
        _ink.draw_colored_polygon(PackedVector2Array([point, point - side, point + tip]), CozyTheme.OUTLINE)
    _draw_map_text(font, point + Vector2(-5, -32), "B", 14)
    var pixels_per_meter := zoom * _surface.size.x / area.bounds.size.x
    var meters := 10
    for candidate in [10, 5, 2, 1]:
        meters = candidate
        if pixels_per_meter * meters <= minf(135, _ink.size.x * 0.4):
            break
    var length := pixels_per_meter * meters
    var start := Vector2(19, _ink.size.y - 22)
    var end := start + Vector2(length, 0)
    _ink.draw_line(start, end, CozyTheme.INK, 3, true)
    _ink.draw_line(start - Vector2(0, 5), start + Vector2(0, 3), CozyTheme.INK, 2, true)
    _ink.draw_line(end - Vector2(0, 5), end + Vector2(0, 3), CozyTheme.INK, 2, true)
    _draw_map_text(font, start + Vector2(0, -9), "%d m" % meters, 15)
