class_name TrainingGrounds
extends Node
## Phòng Tập (chỉ bản debug): thử tay mọi kỹ năng của mọi lớp.
## Chạy trên game thật (prototype_main) nhưng tắt lưu, đưa nhân vật sang bãi tập riêng, học hết kỹ năng
## ở cấp tối đa, không hồi chiêu, mana vô hạn, không mất máu. Bảng "PHÒNG TẬP" cho gắn bất kỳ kỹ năng nào
## vào ô 1 / ô 2 / ULTI, đổi lớp (nạp lại game với lớp mới) và gọi thêm quái.

const ORIGIN := Vector3(-350, 10, -165)
const FLOOR_SIZE := 36.0
const TRAINING_LEVEL := 30
const DUMMY_HEALTH := 200000.0
const DUMMY_SPOTS := [Vector3(-3.5, 0.2, -6.0), Vector3(0.0, 0.2, -7.5), Vector3(3.5, 0.2, -6.0)]
const ROAMER_ARCHETYPES := ["bone_grunt", "forest_wolf", "bandit_axe", "slime_fire"]
const SLOT_LABELS := {"skill_one": "Ô 1", "skill_two": "Ô 2", "ultimate": "ULTI"}

var main: Node
var arena: Node3D
var dummies: Array[PrototypeEnemy] = []
var roamers: Array[PrototypeEnemy] = []
var _panel: Control
var _slot_label: Label
var _toggle: Button

func setup(game: Node) -> void:
	main = game
	SaveSystem.enabled = false
	var stats: CharacterStats = main.char_stats
	stats.level = maxi(stats.level, TRAINING_LEVEL)
	for id: String in SkillDB.skill_ids(stats.character_id):
		stats.skill_levels[id] = SkillDB.MAX_LEVEL
	for node_id: String in MartialArtsDB.all_node_ids(stats.character_id):
		if stats.skill_levels.has(node_id):
			continue
		stats.martial_node_levels[node_id] = SkillDB.MAX_LEVEL
	stats.invalidate_derived()
	var player: PrototypePlayer = main.player
	player.training_mode = true
	_build_arena()
	player.open_world = false
	player.move_bounds = Rect2(ORIGIN.x - FLOOR_SIZE * 0.5 + 1.0, ORIGIN.z - FLOOR_SIZE * 0.5 + 1.0, FLOOR_SIZE - 2.0, FLOOR_SIZE - 2.0)
	player.respawn_point = ORIGIN + Vector3(0, 0.2, 5.0)
	player.velocity = Vector3.ZERO
	player.global_position = player.respawn_point
	player.rotation.y = 0.0
	player.refresh_stats(true)
	main._sync_overworld_spawns()
	_spawn_dummies()
	for i: int in 2:
		_spawn_roamer()
	_build_toggle()
	main._show_combat_text("Phòng Tập · %s" % CharacterDB.display_name(stats.character_id))

func _process(_delta: float) -> void:
	# Hình nộm không bao giờ chết (tụt dưới nửa máu thì hồi đầy) và đứng yên tại chỗ: đòn hất văng từng đẩy
	# hình nộm rơi khỏi mép bãi, các chiêu sau đó không còn gì để trúng.
	for index: int in dummies.size():
		var dummy: PrototypeEnemy = dummies[index]
		if not is_instance_valid(dummy) or dummy.dead:
			continue
		if dummy.health < dummy.maximum_health * 0.5:
			dummy.health = dummy.maximum_health
			if dummy.health_bar != null:
				dummy.health_bar.value = dummy.health
		var home: Vector3 = ORIGIN + DUMMY_SPOTS[index]
		if Vector2(dummy.global_position.x - home.x, dummy.global_position.z - home.z).length() > 0.05 or dummy.global_position.y < home.y - 1.0:
			dummy.global_position = home
			dummy.velocity = Vector3.ZERO

# ---------- Bãi tập ----------
func _build_arena() -> void:
	arena = Node3D.new()
	arena.name = "TrainingArena"
	main.add_child(arena)
	arena.position = ORIGIN
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(FLOOR_SIZE, 0.4, FLOOR_SIZE)
	var floor_piece := MeshInstance3D.new()
	floor_piece.mesh = floor_mesh
	floor_piece.position.y = -0.2
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("#6B7A4E")
	floor_piece.material_override = ground
	arena.add_child(floor_piece)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = floor_mesh.size
	shape.shape = box
	body.add_child(shape)
	body.position = floor_piece.position
	arena.add_child(body)
	# Tường vô hình quanh bãi: quái/hình nộm bị hất văng không rơi khỏi mép.
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var wall := StaticBody3D.new()
		var wall_shape := CollisionShape3D.new()
		var wall_box := BoxShape3D.new()
		wall_box.size = Vector3(0.5 if side.x != 0.0 else FLOOR_SIZE, 6.0, 0.5 if side.z != 0.0 else FLOOR_SIZE)
		wall_shape.shape = wall_box
		wall.add_child(wall_shape)
		wall.position = side * (FLOOR_SIZE * 0.5 + 0.25) + Vector3(0, 3.0, 0)
		arena.add_child(wall)
	# Vòng đo tầm: 4 m và 8 m quanh chỗ đứng để ước lượng tầm đánh của kỹ năng.
	var line := StandardMaterial3D.new()
	line.albedo_color = Color("#E9D7AE")
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for radius: float in [4.0, 8.0]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.06
		torus.outer_radius = radius + 0.06
		ring.mesh = torus
		ring.material_override = line
		ring.position = Vector3(0, 0.02, 5.0)
		ring.scale.y = 0.05
		arena.add_child(ring)

func _spawn_dummies() -> void:
	for spot: Vector3 in DUMMY_SPOTS:
		var dummy: PrototypeEnemy = main._create_enemy("stone_sentinel", ORIGIN + spot, main.char_stats.level, "HinhNom", "training")
		if dummy == null:
			continue
		dummy.enemy_name = "Hình Nộm"
		dummy.move_speed = 0.0
		dummy.attack_damage = 0.0
		dummy.maximum_health = DUMMY_HEALTH
		dummy.health = DUMMY_HEALTH
		if dummy.health_bar != null:
			dummy.health_bar.max_value = DUMMY_HEALTH
			dummy.health_bar.value = DUMMY_HEALTH
		dummy.rotation.y = 0.0
		dummy._build_nameplate()
		dummies.append(dummy)

func _spawn_roamer() -> void:
	roamers.assign(roamers.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as PrototypeEnemy).dead))
	var archetype: String = ROAMER_ARCHETYPES[randi() % ROAMER_ARCHETYPES.size()]
	var at := ORIGIN + Vector3(randf_range(-10.0, 10.0), 0.2, randf_range(-14.0, -9.0))
	var enemy: PrototypeEnemy = main._create_enemy(archetype, at, main.char_stats.level, "QuaiTap", "training")
	if enemy == null:
		main._show_combat_text("Đã đủ số quái tối đa")
		return
	enemy.attack_damage = 0.0
	enemy.defeated.connect(func(_e: PrototypeEnemy) -> void:
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if is_instance_valid(self) and roamers.size() < 6:
				_spawn_roamer()))
	roamers.append(enemy)

# ---------- Bảng điều khiển ----------
func _build_toggle() -> void:
	_toggle = Button.new()
	_toggle.text = "PHÒNG TẬP"
	_toggle.theme_type_variation = &"PrimaryButton"
	_toggle.add_theme_font_size_override("font_size", 24)
	_toggle.custom_minimum_size = Vector2(220, 64)
	_toggle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toggle.offset_left = -110
	_toggle.offset_right = 110
	_toggle.offset_top = 96
	_toggle.offset_bottom = 160
	_toggle.pressed.connect(_toggle_panel)
	main.hud_layer.add_child(_toggle)

func _toggle_panel() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null
		return
	_panel = _build_panel()
	main.popup_layer.add_child(_panel)

func _build_panel() -> Control:
	var stats: CharacterStats = main.char_stats
	var panel := PanelContainer.new()
	panel.theme = CozyTheme.get_theme()
	panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(22))
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -900
	panel.offset_right = -40
	panel.offset_top = 40
	panel.offset_bottom = -40
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var header := HBoxContainer.new()
	var title := CozyTheme.label_style(Label.new(), 34, CozyTheme.CREAM, true, 8)
	title.text = "Phòng Tập · " + CharacterDB.display_name(stats.character_id)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_button("Đóng", _toggle_panel, false, 140))
	column.add_child(header)

	var classes := GridContainer.new()
	classes.columns = 3
	classes.add_theme_constant_override("h_separation", 8)
	classes.add_theme_constant_override("v_separation", 6)
	for id: String in CharacterDB.ORDER:
		if not preload("res://prototype/rpg/release_gate.gd").character(id):
			continue
		var b := _button(CharacterDB.display_name(id), _switch_class.bind(id), id == stats.character_id, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 18)
		b.disabled = id == stats.character_id
		classes.add_child(b)
	column.add_child(classes)

	_slot_label = CozyTheme.label_style(Label.new(), 20, CozyTheme.PARCHMENT, false, 2)
	_slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_slot_label)
	_refresh_slot_label()

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	column.add_child(scroll)
	_fill_skill_list(list)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	var more := _button("Gọi thêm quái", _spawn_roamer, false, 0)
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(more)
	var leave := _button("Thoát Phòng Tập", _leave, false, 0)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(leave)
	column.add_child(footer)
	return panel

func _fill_skill_list(list: VBoxContainer) -> void:
	var stats: CharacterStats = main.char_stats
	var cid: String = stats.character_id
	var listed: Dictionary = {}
	for school_value: Variant in MartialArtsDB.schools(cid):
		var school: Dictionary = school_value if school_value is Dictionary else {}
		var school_id: String = str(school.get("id", ""))
		list.add_child(_section(str(school.get("name_vi", school_id))))
		for node_value: Variant in MartialArtsDB.active_nodes(cid, school_id):
			var node: Dictionary = node_value
			var node_id: String = str(node.get("id", ""))
			listed[node_id] = true
			var slots: Array = ["ultimate"] if str(node.get("kind", "")) == "ultimate" else ["skill_one", "skill_two"]
			list.add_child(_skill_row(str(node.get("name_vi", node_id)), str(node.get("kind", "")), slots,
				func(slot: String) -> void: _equip_martial(school_id, node_id, slot)))
	# Kỹ năng lớp không nằm trong trường phái nào (bổ sung theo đợt).
	var extras: Array[String] = []
	for id: String in stats.skill_slot_options() + stats.ultimate_skill_ids():
		if not listed.has(id):
			extras.append(id)
	if extras.is_empty():
		return
	list.add_child(_section("Kỹ năng lớp khác"))
	for id: String in extras:
		var ultimate: bool = id in stats.ultimate_skill_ids()
		var slots: Array = ["ultimate"] if ultimate else ["skill_one", "skill_two"]
		list.add_child(_skill_row(str(stats.skill_definition(id).get("name", id)), "ultimate" if ultimate else "active", slots,
			func(slot: String) -> void: _equip_class_skill(id, slot)))

func _section(text: String) -> Label:
	var l := CozyTheme.label_style(Label.new(), 24, CozyTheme.AMBER, true, 6)
	l.text = text
	return l

func _skill_row(skill_name: String, kind: String, slots: Array, on_equip: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := CozyTheme.label_style(Label.new(), 20, CozyTheme.CREAM, false, 2)
	var tag: String = {"ultimate": "  [Tuyệt kỹ]", "variant": "  [Biến thể]"}.get(kind, "")
	label.text = skill_name + tag
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	for slot: String in slots:
		row.add_child(_button(SLOT_LABELS[slot], func() -> void: on_equip.call(slot), false, 110))
	return row

func _button(caption: String, callback: Callable, primary: bool, width: float) -> Button:
	var b := Button.new()
	b.text = caption
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	b.custom_minimum_size = Vector2(width, 60)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(callback)
	return b

# ---------- Gắn kỹ năng ----------
func _equip_martial(school_id: String, node_id: String, slot: String) -> void:
	var stats: CharacterStats = main.char_stats
	# Tối đa 2 trường phái cùng lúc: bỏ trường phái không còn ô nào dùng, nếu vẫn đầy thì gỡ ô còn lại.
	if school_id not in stats.equipped_martial_arts and stats.equipped_martial_arts.size() >= 2:
		var kept: Array[String] = []
		for other_slot: String in SLOT_LABELS:
			var bound: String = stats.equipped_martial_node(other_slot)
			if other_slot == slot or bound.is_empty():
				continue
			var bound_school: String = stats.martial_node_school(bound)
			if bound_school in kept:
				continue
			if kept.is_empty():
				kept.append(bound_school)
			else:
				stats.martial_bindings[other_slot] = ""
		stats.equipped_martial_arts.assign(kept)
	if not stats.equip_martial_node(school_id, node_id, slot):
		main._show_combat_text("Không gắn được vào " + str(SLOT_LABELS[slot]))
		return
	_after_equip(slot)

func _equip_class_skill(id: String, slot: String) -> void:
	var stats: CharacterStats = main.char_stats
	stats.martial_bindings[slot] = ""
	match slot:
		"skill_one":
			stats.equip_skill_one(id)
		"skill_two":
			stats.equip_skill_two(id)
		"ultimate":
			main.player.ultimate_override = id
	_after_equip(slot)

func _after_equip(slot: String) -> void:
	main.player.refresh_stats(true)
	main.player.cooldowns.clear()
	_refresh_slot_label()
	var stats: CharacterStats = main.char_stats
	main._show_combat_text("%s: %s" % [SLOT_LABELS[slot], _slot_name(stats, main.player.skill_id_for_button(slot), slot)])

func _refresh_slot_label() -> void:
	if not is_instance_valid(_slot_label):
		return
	var stats: CharacterStats = main.char_stats
	var parts: PackedStringArray = []
	for slot: String in SLOT_LABELS:
		parts.append("%s: %s" % [SLOT_LABELS[slot], _slot_name(stats, main.player.skill_id_for_button(slot), slot)])
	_slot_label.text = "Đang gắn  ·  " + "   ·   ".join(parts)

func _slot_name(stats: CharacterStats, id: String, slot: String) -> String:
	var profile: Dictionary = stats.martial_cast_profile(slot)
	if not profile.is_empty():
		return str(profile.get("name_vi", id))
	return str(stats.skill_definition(id).get("name", id))

# ---------- Đổi lớp / thoát ----------
func _switch_class(id: String) -> void:
	var entry: Node = main.get_parent()
	if entry != null and entry.has_method("restart_training"):
		entry.call("restart_training", id)

func _leave() -> void:
	SaveSystem.enabled = true
	get_tree().reload_current_scene()
