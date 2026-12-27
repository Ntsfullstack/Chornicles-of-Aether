extends Node3D
## Chỉ đường và dạy bấm nút cho người mới (tạo trong ftue_director.start()).
##  • Mũi tên vàng dưới chân + số mét, chỉ tới nhiệm vụ đang theo dõi; cột sáng ở điểm đến.
##    Có lưới đường đi (NavigationRegion3D) thì mũi tên men theo đường, không thì chỉ thẳng.
##  • Gợi ý từng bước: vòng sáng + mũi tên nảy ở đúng nút, một câu ngắn giữa màn hình; làm xong mới sang bước kế.
##    Bước đã xong lưu trong stats.ftue_flags["hint_<id>"]. Bản lưu cũ (tutorial_stage 99) chỉ có mũi tên.
##  • Lang thang quá lâu (STRAY_SECONDS không tiến gần mục tiêu, không đánh nhau) → nhắc đi theo mũi tên.

const NameTagStyle := preload("res://prototype/world/name_tag.gd")
const GOLD := Color("#FFD23F")
const NEAR := 5.0             # đã tới nơi: ẩn mũi tên
const EXIT_NEAR := 9.0
const INSTANCE_REACH := 120.0
const ORBIT := 1.9
const BEACON_RANGE := 70.0
const LOOK_AHEAD := 7.0
const STRAY_SECONDS := 25.0
const STRAY_REPEAT := 45.0
const STRAY_MAX_LEVEL := 12
const TICK := 0.15

## Thứ tự = độ ưu tiên. `button`: khoá trong game.action_buttons hoặc tên nút HUD ("" = không trỏ nút nào).
const HINTS: Array[Dictionary] = [
	{"id": "potion", "button": "potion_health", "text": "Máu thấp! Bấm bình HP để hồi máu", "limit": 12.0},
	{"id": "move", "button": "joystick", "text": "Kéo cần tròn để di chuyển"},
	{"id": "attack", "button": "attack", "text": "Lại gần sói rồi bấm ĐÁNH"},
	{"id": "skill", "button": "skill_one", "text": "Bấm KN1 để tung chiêu mạnh hơn"},
	{"id": "shard", "button": "", "text": "Đi theo mũi tên vàng, nhặt mảnh đang phát sáng"},
	{"id": "eira", "button": "", "text": "Đi theo mũi tên vàng tới gặp Eira"},
	{"id": "talk", "button": "npc_prompt", "text": "Bấm nút này để nói chuyện"},
	{"id": "track", "button": "quest_panel", "text": "Việc cần làm ghi ở đây. Mũi tên vàng luôn chỉ đường tới đó", "limit": 8.0},
	{"id": "dodge", "button": "dodge", "text": "Thấy vòng đỏ dưới chân thì bấm NÉ", "limit": 10.0},
	{"id": "bag", "button": "Bag", "text": "Chấm đỏ là có thứ mới. Mở Túi đồ để xem", "limit": 14.0},
	{"id": "ultimate", "button": "ultimate", "text": "Đã mở Chiêu cuối! Bấm thử khi gặp quái", "limit": 10.0},
]

var game: Node
var ftue: Node
var stats: CharacterStats
var target := Vector3.INF      # điểm đến thật của nhiệm vụ
var aim := Vector3.INF         # điểm mũi tên đang chỉ (chỗ rẽ kế tiếp)
var hint_id := ""
var stray_nudges := 0
var _arrow: MeshInstance3D
var _meters: Label3D
var _beacon: MeshInstance3D
var _bubble: PanelContainer
var _bubble_label: Label
var _ring: Panel
var _finger: Polygon2D
var _clock := 0.0
var _hint_time := 0.0
var _start_at := Vector3.INF
var _best := INF
var _stray := 0.0
var _boost := 0.0
var _actions := {}


func setup(main: Node, director: Node) -> void:
	game = main
	ftue = director
	stats = main.char_stats
	name = "QuestGuide"
	top_level = true
	_build_world()
	_build_hud()
	_start_at = game.player.global_position
	game.player.action_fired.connect(_on_action)


func _on_action(action: String) -> void:
	_stray = 0.0
	_actions["attack" if action.begins_with("attack") else action] = true


# ---------------------------------------------------------------- dựng hình
func _build_world() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Hai mũi chữ V nối nhau, đầu nhọn về -Z; viền nâu dưới, vàng trên để nổi trên cỏ lẫn cát.
	for layer: Array in [[0.0, 0.07, CozyTheme.OUTLINE], [0.02, 0.0, GOLD]]:
		tool.set_color(layer[2])
		for back: float in [0.0, 0.42]:
			var g: float = layer[1]
			for side: float in [-1.0, 1.0]:
				var tip := Vector3(0.0, layer[0], back - 0.45 - g * 1.4)
				var wing := Vector3(side * (0.5 + g), layer[0], back + 0.12 + g * 0.2)
				var tail := Vector3(side * (0.5 + g), layer[0], back + 0.36 + g)
				var notch := Vector3(0.0, layer[0], back - 0.16 + g)
				for v: Vector3 in [tip, wing, tail, tip, tail, notch]:
					tool.add_vertex(v)
	_arrow = MeshInstance3D.new()
	_arrow.name = "Arrow"
	_arrow.mesh = tool.commit()
	_arrow.material_override = _glow_material(false)
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow)
	_meters = Label3D.new()
	_meters.name = "Meters"
	_meters.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	NameTagStyle.style(_meters, 26, GOLD)
	_meters.no_depth_test = true
	add_child(_meters)
	# Cột sáng: ống mờ dần lên trên.
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 16:
		var a := Vector3(cos(TAU * i / 16.0), 0.0, sin(TAU * i / 16.0)) * 0.55
		var b := Vector3(cos(TAU * (i + 1) / 16.0), 0.0, sin(TAU * (i + 1) / 16.0)) * 0.55
		var up := Vector3.UP * 7.0
		for p: Array in [[a, 0.5], [b, 0.5], [b + up, 0.0], [a, 0.5], [b + up, 0.0], [a + up, 0.0]]:
			tool.set_color(Color(GOLD, p[1]))
			tool.add_vertex(p[0])
	_beacon = MeshInstance3D.new()
	_beacon.name = "Beacon"
	_beacon.mesh = tool.commit()
	_beacon.material_override = _glow_material(true)
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beacon)
	_hide_world()


func _glow_material(additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _build_hud() -> void:
	var hud: Control = game.hud_root
	_bubble = PanelContainer.new()
	_bubble.name = "GuideBubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(16))
	_bubble_label = CozyTheme.label_style(Label.new(), 26, CozyTheme.INK, true)
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.custom_minimum_size.x = 440.0
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(_bubble_label)
	game._set_hud_rect(_bubble, 0.5, 1.0, 0.5, 1.0, -240.0, -250.0, 240.0, -160.0)
	_bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(_bubble)
	_ring = Panel.new()
	_ring.name = "GuideRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_ring)
	_finger = Polygon2D.new()
	_finger.name = "GuideFinger"
	_finger.polygon = PackedVector2Array([Vector2(-22, -30), Vector2(22, -30), Vector2(0, 4)])
	_finger.color = GOLD
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-22, -30), Vector2(22, -30), Vector2(0, 4)])
	edge.closed = true
	edge.width = 5.0
	edge.joint_mode = Line2D.LINE_JOINT_ROUND
	edge.default_color = CozyTheme.OUTLINE
	_finger.add_child(edge)
	hud.add_child(_finger)
	_show_hint({})


# ---------------------------------------------------------------- vòng lặp
func _process(delta: float) -> void:
	if game == null or not bool(game.booted) or not is_instance_valid(game.player):
		return
	var busy: bool = game.dialogue_overlay != null or game.character_menu != null or not game.hud_root.visible
	if busy:
		if game.character_menu != null:
			_actions["bag"] = true
		_hide_world()
		_stray = 0.0
		return
	_clock -= delta
	_hint_time += delta
	_boost = maxf(0.0, _boost - delta)
	if _clock <= 0.0:
		_clock = TICK
		_refresh_target()
		_refresh_stray(TICK)
		_refresh_hint()
	_animate()


func _refresh_target() -> void:
	target = game._quest_target()
	if game.in_instance() and target.is_finite() and _flat(game.player.global_position, target) > INSTANCE_REACH:
		target = Vector3.INF  # đang ở hầm/đấu trường mà nhiệm vụ ở ngoài kia: chỉ đường lúc này chỉ gây rối
	aim = target
	if not target.is_finite():
		return
	var via: Vector3 = target
	if not game.in_instance():
		via = game._overworld_waypoint(game._current_map_area(), target)
		if _flat(game.player.global_position, via) < EXIT_NEAR:  # đứng ở cửa ra: chỉ tiếp sang vùng kế, đừng tắt
			via = target
	aim = _next_turn(game.player.global_position, via)


## Điểm rẽ kế tiếp theo lưới đường đi; lưới không phủ chỗ đứng hoặc không dẫn tới gần đích → chỉ thẳng.
func _next_turn(from: Vector3, to: Vector3) -> Vector3:
	var map: RID = game.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return to
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
	if path.size() < 2 or _flat(path[0], from) > 2.5 or _flat(path[path.size() - 1], to) > 6.0:
		return to
	var walked := 0.0
	for i: int in range(1, path.size()):
		walked += _flat(path[i - 1], path[i])
		if walked >= LOOK_AHEAD:
			return path[i]
	return to


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _refresh_stray(step: float) -> void:
	if not target.is_finite() or stats.level > STRAY_MAX_LEVEL:
		_stray = 0.0
		return
	var left: float = _flat(game.player.global_position, target)
	if left < _best - 3.0 or left > _best + 60.0 or left < 12.0:  # tiến gần thêm / đổi mục tiêu / đã tới nơi
		_best = left
		_stray = 0.0
		return
	_stray += step
	if _stray >= STRAY_SECONDS:
		_stray = STRAY_SECONDS - STRAY_REPEAT
		_best = left
		_boost = 5.0
		stray_nudges += 1
		ftue._show_toast("Đi theo mũi tên vàng để tới nhiệm vụ", 4.0)


func _animate() -> void:
	var at: Vector3 = game.player.global_position
	var time: float = Time.get_ticks_msec() * 0.001
	var show: bool = target.is_finite() and _flat(at, target) > NEAR
	_arrow.visible = show
	_meters.visible = show
	_beacon.visible = target.is_finite() and _flat(at, target) < BEACON_RANGE and _flat(at, target) > 2.5
	if _beacon.visible:
		_beacon.global_position = target
		_beacon.scale = Vector3(1.0 + 0.1 * sin(time * 3.0), 1.0, 1.0 + 0.1 * sin(time * 3.0))
	if show:
		var way := Vector3(aim.x - at.x, 0.0, aim.z - at.z)
		if way.length() < 0.3:
			way = Vector3(target.x - at.x, 0.0, target.z - at.z)
		way = way.normalized()
		var spot: Vector3 = at + way * (ORBIT + 0.14 * sin(time * 5.0)) + Vector3.UP * 0.3
		_arrow.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP), spot)
		_arrow.scale = Vector3.ONE * (1.0 + (0.45 * absf(sin(time * 6.0)) if _boost > 0.0 else 0.0))
		_meters.global_position = spot + way * 0.75
		_meters.text = "%d m" % roundi(_flat(at, target))
	var control := _hint_control(hint_id)
	if control != null and control.is_visible_in_tree():
		var rect := Rect2(control.get_global_rect())
		var to_hud: Transform2D = (game.hud_root as Control).get_global_transform().affine_inverse()
		rect = to_hud * rect
		var grow: float = 8.0 + 5.0 * sin(time * 5.0)
		_ring.position = rect.position - Vector2.ONE * grow
		_ring.size = rect.size + Vector2.ONE * grow * 2.0
		var above: bool = rect.position.y > 120.0
		_finger.visible = hint_id != "talk"  # nút Nói chuyện nằm sát dưới khung chữ, vòng sáng là đủ
		_finger.rotation = 0.0 if above else PI
		_finger.position = Vector2(rect.get_center().x, rect.position.y - 14.0 if above else rect.end.y + 14.0) \
				+ Vector2(0.0, (-1.0 if above else 1.0) * absf(sin(time * 4.0)) * 14.0)


func _hide_world() -> void:
	for node: Node3D in [_arrow, _meters, _beacon]:
		node.visible = false


# ---------------------------------------------------------------- gợi ý từng bước
func _hint_control(id: String) -> Control:
	for hint: Dictionary in HINTS:
		if hint["id"] == id:
			match str(hint["button"]):
				"": return null
				"joystick": return game.joystick
				"npc_prompt": return game.npc_prompt
				"quest_panel": return game.quest_panel
				"Bag": return game.hud_root.get_node_or_null("Bag")
				var key: return game.action_buttons.get(key)
	return null


func _refresh_hint() -> void:
	var pick := {}
	if stats.tutorial_stage < 99:
		for hint: Dictionary in HINTS:
			var id: String = hint["id"]
			if stats.ftue_flag("hint_" + id):
				continue
			if _done(id) or (id == hint_id and _hint_time > float(hint.get("limit", INF))):
				stats.ftue_flags["hint_" + id] = true
				continue
			if pick.is_empty() and _wanted(id):
				pick = hint
	if str(pick.get("id", "")) != hint_id:
		_show_hint(pick)


func _status(id: String) -> String:
	return game.quest_manager.get_status(id)


func _opening_kills() -> int:
	return game.quest_manager.objective_progress("ch0_awakening", 0)


func _wanted(id: String) -> bool:
	var opening: bool = _status("ch0_awakening") == QuestManager.ACTIVE
	var met: bool = _status("ch1_intro") == QuestManager.REWARDED
	match id:
		"potion": return game.player.health > 0.0 and game.player.health < game.player.max_health * 0.45 \
				and stats.quick_item("health") != null
		"move", "attack": return opening and _opening_kills() < 2
		"skill": return opening and _opening_kills() < 2 and stats.skill_level(game.player.skill_id_for_button("skill_one")) > 0
		"shard": return opening and _opening_kills() >= 2
		"eira": return not opening and not met and not _at_npc()
		"talk": return not opening and not met and _at_npc()
		"track": return met
		"dodge": return met and _enemy_near(6.0)
		"bag": return met and ftue.badge_total > 0 and not _enemy_near(12.0)
		"ultimate": return met and stats.skill_level(game.player.skill_id_for_button("ultimate")) > 0
	return false


func _done(id: String) -> bool:
	match id:
		"move": return _flat(game.player.global_position, _start_at) > 2.5
		"attack", "dodge", "bag", "ultimate": return _actions.has(id)
		"skill": return _actions.has("skill_1")
		"shard": return _status("ch0_awakening") in [QuestManager.COMPLETED, QuestManager.REWARDED]
		"eira", "talk": return _status("ch1_intro") == QuestManager.REWARDED
	return false


## Đứng cạnh đúng người cần gặp (nút "Nói chuyện" cũng hiện với NPC khác trên đường).
func _at_npc() -> bool:
	return game.npc_prompt.visible and target.is_finite() and _flat(game.player.global_position, target) < NEAR


func _enemy_near(radius: float) -> bool:
	for enemy: PrototypeEnemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and _flat(enemy.global_position, game.player.global_position) < radius:
			return true
	return false


func _show_hint(hint: Dictionary) -> void:
	hint_id = str(hint.get("id", ""))
	_hint_time = 0.0
	_bubble.visible = not hint.is_empty()
	var control := _hint_control(hint_id)
	_ring.visible = control != null
	_finger.visible = control != null
	if hint.is_empty():
		return
	_bubble_label.text = str(hint["text"])
	_bubble.modulate.a = 0.0
	_bubble.create_tween().tween_property(_bubble, "modulate:a", 1.0, 0.25)
	if control != null:
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = GOLD
		style.set_border_width_all(6)
		style.set_corner_radius_all(int(control.size.x) if control is PrototypeActionButton or control == game.joystick else 20)
		_ring.add_theme_stylebox_override("panel", style)
