extends RefCounted
## Story B1 — dàn diễn viên cốt truyện (không class_name; dùng qua preload):
## - Lyra: NPC đồng hành đứng ở điểm chốt từng vùng. Builder vùng gọi spawn_lyra() trong hàm riêng
##   _add_story_lyra(); vùng R2–R9 dựng lười nên Lyra của vùng chỉ có khi vùng đã dựng. Main bật/tắt hiện
##   theo chương (group "story_lyra", meta "story_region").
## - Bóng Nyx: cảnh ngắn cuối Ch1/5/8/9 — model KayKit phủ shader fx_ghost (bóng mờ tím), hạt khói, vòng ấn,
##   phụ đề giữa-dưới màn hình; tự huỷ sau `duration` giây. Không cần asset mới.

const LYRA_MODEL := "res://assets/kaykit/adventurers/characters/Mage.glb"
const LYRA_STAFF := "res://assets/kaykit/weapons/models/staff_A.gltf"
const NYX_MODEL := "res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb"
const GHOST_SHADER := preload("res://assets/skill_fx/shaders/fx_ghost.gdshader")
const SkillVFXScript := preload("res://prototype/vfx/skill_vfx.gd")
const LYRA_COLOR := Color("#6FE3FF")
const NYX_COLOR := Color("#B07CFF")
const GROUP := "story_lyra"
## Lyra đứng cách NPC chốt và mọi điểm nhiệm vụ ít nhất chừng này (không giành lời nhắc tương tác 4 m).
const CLEARANCE := 5.0
## Chỗ đứng Lyra: 4 góc chân lệch độ cao dưới mức này (m) mới coi là phẳng; cách mép bãi quái ít nhất (m).
const FLAT_SPREAD := 0.35
const SPAWN_CLEARANCE := 7.0
## Phụ đề Nyx (toạ độ khung 1920×1080): rộng, mép dưới so với đáy màn; khi hộp thoại NPC mở thì cao hơn nó.
const SUBTITLE_WIDTH := 840.0
const SUBTITLE_BOTTOM := -320.0
const SUBTITLE_BOTTOM_OVER_DIALOGUE := -385.0


## Đặt Lyra gần NPC `anchor_name` của vùng. `height_fn(Vector2) -> float`, `walkable_fn(Vector2) -> bool`
## lấy từ Layout của vùng; `fixed_at` (hữu hạn) bỏ qua dò chỗ. Thêm mục vào builder.npcs (cơ chế npcs sẵn có).
static func spawn_lyra(builder: Node3D, host: Node, region_id: String, anchor_name: String,
		height_fn: Callable = Callable(), walkable_fn: Callable = Callable(), fixed_at: Vector3 = Vector3.INF) -> Node3D:
	var list: Array = builder.get("npcs")
	var anchor := Vector3.INF
	for entry: Dictionary in list:
		var node: Node3D = entry.get("node") as Node3D
		if str(entry.get("npc_name", "")) == anchor_name and is_instance_valid(node):
			anchor = node.global_position if node.is_inside_tree() else node.position
			break
	if not anchor.is_finite() and not fixed_at.is_finite():
		push_warning("[story] Không thấy NPC chốt %s ở %s" % [anchor_name, region_id])
		return null
	var at: Vector3 = fixed_at if fixed_at.is_finite() else _pick_spot(builder, host, region_id, anchor, height_fn, walkable_fn)
	var lyra := KayKitCharacter.new()
	lyra.name = "StoryLyra"
	builder.add_child(lyra)
	lyra.position = at - (builder.global_position if builder.is_inside_tree() else builder.position)
	lyra.configure(LYRA_MODEL)
	lyra.play("Idle_B")
	lyra.attach_weapon("r", LYRA_STAFF, 0.8)
	var look: Vector3 = anchor if anchor.is_finite() else at + Vector3.BACK
	lyra.rotation.y = atan2(look.x - at.x, look.z - at.z)
	lyra.add_to_group(GROUP)
	lyra.set_meta("story_region", region_id)
	lyra.set_meta("story_anchor", anchor_name)
	lyra.visible = false
	var label := Label3D.new()
	label.text = "Lyra\nPháp sư Tinh Quang"
	label.position.y = 3.15  # Fix B: cao hơn chóp mũ pháp sư (Mage.glb)
	label.font_size = 26
	label.modulate = CozyTheme.CREAM
	label.outline_size = 8
	label.outline_modulate = CozyTheme.OUTLINE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lyra.add_child(label)
	# Dấu "!" xanh sao (khác dấu vàng của nhiệm vụ): có chuyện mới để nói với Lyra.
	var marker := Label3D.new()
	marker.name = "StoryMarker"
	marker.text = "!"
	marker.font_size = 44
	marker.outline_size = 8
	marker.modulate = LYRA_COLOR
	marker.position.y = 4.28
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.visibility_range_end = 45.0
	marker.hide()
	lyra.add_child(marker)
	var glow := OmniLight3D.new()
	glow.name = "StarGlow"
	glow.light_color = LYRA_COLOR
	glow.light_energy = 0.7
	glow.omni_range = 3.2
	glow.position = Vector3(0.35, 1.5, 0.2)
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 24.0
	glow.distance_fade_length = 6.0
	lyra.add_child(glow)
	list.append({"node": lyra, "home_yaw": lyra.rotation.y, "prompt": "Nói với Lyra",
		"action": Callable(host, "_story_talk_lyra"), "npc_name": "Lyra"})
	return lyra


static func _pick_spot(builder: Node3D, host: Node, region_id: String, anchor: Vector3,
		height_fn: Callable, walkable_fn: Callable) -> Vector3:
	var avoid: Array[Vector3] = []
	for entry: Dictionary in builder.get("npcs"):
		var node: Node3D = entry.get("node") as Node3D
		if is_instance_valid(node):
			avoid.append(node.global_position if node.is_inside_tree() else node.position)
	var spawns: Array[Vector3] = []  # x, z = tâm bãi quái; y = bán kính
	var world: Variant = host.get("world_data")
	if world != null:
		for poi: Dictionary in world.region_pois(region_id):
			var coords: Array = poi.get("pos", [])
			if coords.size() == 3:
				avoid.append(Vector3(float(coords[0]), float(coords[1]), float(coords[2])))
				if str(poi.get("type", "")) == "spawn_zone":
					spawns.append(Vector3(float(coords[0]), float(poi.get("radius", 4.0)), float(coords[2])))
	avoid.append_array(_region_pickups(region_id))
	# Fix B: ưu tiên chỗ phẳng (4 góc chân lệch < FLAT_SPREAD) và xa bãi quái; không đạt thì lấy chỗ tốt nhất
	# rồi dò lân cận cho phẳng (_settle_flat).
	var best := Vector3.INF
	var best_score := -INF
	for radius: float in [6.5, 8.0, 10.0, 12.0]:
		for i: int in 12:
			var flat: Vector2 = Vector2(anchor.x, anchor.z) + Vector2.from_angle(TAU * float(i) / 12.0 + 0.3) * radius
			if walkable_fn.is_valid() and not bool(walkable_fn.call(flat)):
				continue
			var h: float = float(height_fn.call(flat)) if height_fn.is_valid() else anchor.y
			if absf(h - anchor.y) > 1.2:
				continue
			var clearance: float = INF
			for p: Vector3 in avoid:
				clearance = minf(clearance, Vector2(p.x - flat.x, p.z - flat.y).length())
			var spawn_gap: float = _spawn_gap(spawns, flat)
			var level: bool = _foot_spread(height_fn, flat) < FLAT_SPREAD
			var spot := Vector3(flat.x, h, flat.y)
			if clearance >= CLEARANCE and level and spawn_gap >= SPAWN_CLEARANCE:
				return spot
			var score: float = minf(clearance, CLEARANCE) + minf(spawn_gap, SPAWN_CLEARANCE) * 2.0 + (6.0 if level else 0.0) - radius * 0.05
			if score > best_score:
				best_score = score
				best = spot
	if not best.is_finite():
		best = anchor + Vector3(6.5, 0.0, 0.0)
	return _settle_flat(best, height_fn, walkable_fn)


## Rương Bí Thuật + Tinh Thể Aether của vùng (cũng có lời nhắc tương tác/nhặt: Lyra không đứng chồng lên).
static func _region_pickups(region_id: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var caches: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/mystic_caches.json"))
	if caches is Dictionary:
		for cache: Variant in (caches as Dictionary).get("caches", []):
			if cache is Dictionary and str(cache.get("region", "")) == region_id and (cache.get("pos", []) as Array).size() == 3:
				var c: Array = cache["pos"]
				out.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
	var crystals: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/aether_crystals.json"))
	if crystals is Dictionary:
		for c: Variant in (crystals as Dictionary).get(region_id, []):
			if c is Array and (c as Array).size() == 3:
				out.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
	return out


## Độ lệch độ cao lớn nhất giữa 4 góc chân (±0.45 m); không có height_fn coi như phẳng.
static func _foot_spread(height_fn: Callable, flat: Vector2) -> float:
	if not height_fn.is_valid():
		return 0.0
	var lo := INF
	var hi := -INF
	for corner: Vector2 in [Vector2(0.45, 0.45), Vector2(-0.45, 0.45), Vector2(0.45, -0.45), Vector2(-0.45, -0.45)]:
		var h: float = float(height_fn.call(flat + corner))
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo


## Khoảng cách tới mép bãi quái gần nhất (âm = đứng trong bãi).
static func _spawn_gap(spawns: Array[Vector3], flat: Vector2) -> float:
	var gap := INF
	for zone: Vector3 in spawns:
		gap = minf(gap, Vector2(zone.x - flat.x, zone.z - flat.y).length() - zone.y)
	return gap


## An toàn chung: chỗ đã chọn dốc (chân lún vào sườn) thì dò vòng lân cận 0.6–3 m tìm chỗ phẳng đi được.
static func _settle_flat(at: Vector3, height_fn: Callable, walkable_fn: Callable) -> Vector3:
	if not height_fn.is_valid() or _foot_spread(height_fn, Vector2(at.x, at.z)) < FLAT_SPREAD:
		return at
	var best: Vector3 = at
	var best_spread: float = _foot_spread(height_fn, Vector2(at.x, at.z))
	for step: float in [0.6, 1.2, 1.8, 2.4, 3.0]:
		for i: int in 12:
			var flat: Vector2 = Vector2(at.x, at.z) + Vector2.from_angle(TAU * float(i) / 12.0) * step
			if walkable_fn.is_valid() and not bool(walkable_fn.call(flat)):
				continue
			var spread: float = _foot_spread(height_fn, flat)
			if spread < FLAT_SPREAD:
				return Vector3(flat.x, float(height_fn.call(flat)), flat.y)
			if spread < best_spread:
				best_spread = spread
				best = Vector3(flat.x, float(height_fn.call(flat)), flat.y)
	return best


## Cảnh bóng Nyx. `cue` = {"duration", "lines": [{speaker, text}], "take_core"}; `face_toward` là chỗ người
## chơi; `core_from` hữu hạn thì một lõi mảnh sao bay từ đó vào tay Nyx (Ch1). `time_scale` < 1 cho test.
static func nyx_cue(host: Node3D, at: Vector3, face_toward: Vector3, cue: Dictionary, time_scale: float = 1.0,
		core_from: Vector3 = Vector3.INF) -> Node3D:
	var ts: float = maxf(0.01, time_scale)
	var duration: float = float(cue.get("duration", 9.0)) * ts
	var root := Node3D.new()
	root.name = "StoryNyxCue"
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(root)
	root.global_position = at
	root.set_meta("duration", duration)
	# Bóng mờ: model KayKit trùm áo, phủ shader linh thể tím, lơ lửng.
	var shadow := KayKitCharacter.new()
	shadow.name = "NyxShadow"
	root.add_child(shadow)
	shadow.configure(NYX_MODEL)
	shadow.play("Idle_B")
	shadow.scale = Vector3.ONE * 1.3
	shadow.position.y = 0.35
	shadow.rotation.y = atan2(face_toward.x - at.x, face_toward.z - at.z)
	var ghost := ShaderMaterial.new()
	ghost.shader = GHOST_SHADER
	ghost.set_shader_parameter("intensity", 1.9)
	ghost.set_shader_parameter("body_alpha", 0.34)
	ghost.set_shader_parameter("core_color", Color("#F1E4FF"))
	var noise := NoiseTexture2D.new()
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	noise.width = 128
	noise.height = 128
	ghost.set_shader_parameter("noise_tex", noise)
	# Máy chủ dựng hình giả (headless/test) không hỗ trợ tham số instance của shader: bỏ phủ bóng mờ để khỏi báo lỗi.
	var gpu: bool = DisplayServer.get_name() != "headless"
	var meshes: Array[MeshInstance3D] = []
	for node: Node in shadow.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gpu:
			mesh.material_override = ghost
			mesh.set_instance_shader_parameter("tint", NYX_COLOR)
			mesh.set_instance_shader_parameter("progress", 1.0)
		meshes.append(mesh)
	var set_progress := func(v: float) -> void:
		if not gpu:
			return
		for mesh: MeshInstance3D in meshes:
			if is_instance_valid(mesh):
				mesh.set_instance_shader_parameter("progress", v)
	var light := OmniLight3D.new()
	light.light_color = NYX_COLOR
	light.light_energy = 0.0
	light.omni_range = 7.0
	light.position.y = 1.6
	root.add_child(light)
	var smoke := CPUParticles3D.new()
	smoke.name = "NyxSmoke"
	smoke.amount = 22
	smoke.lifetime = 1.8
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.75
	smoke.direction = Vector3.UP
	smoke.spread = 25.0
	smoke.gravity = Vector3(0.0, 0.7, 0.0)
	smoke.initial_velocity_min = 0.2
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.45)
	smoke.mesh = quad
	smoke.material_override = SkillVFXScript._particle_material(Color(NYX_COLOR, 0.55))
	smoke.position.y = 0.9
	root.add_child(smoke)
	SkillVFXScript.magic_circle(root, at + Vector3.UP * 0.05, NYX_COLOR, 2.6, duration)
	SkillVFXScript.burst(root, at + Vector3.UP * 0.6, NYX_COLOR, 26, 0.9)
	var appear := root.create_tween().set_parallel()
	appear.tween_method(set_progress, 1.0, 0.0, 0.9 * ts)
	appear.tween_property(light, "light_energy", 2.2, 0.9 * ts)
	appear.tween_property(shadow, "position:y", 0.55, 2.4 * ts).set_trans(Tween.TRANS_SINE)
	# Lõi mảnh sao (Ch1): bay lên từ chỗ Vệ Binh ngã, vào tay Nyx rồi tắt theo bóng.
	if core_from.is_finite():
		var orb := MeshInstance3D.new()
		orb.name = "StarCore"
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		orb.mesh = sphere
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = LYRA_COLOR
		glow.emission_enabled = true
		glow.emission = LYRA_COLOR
		glow.emission_energy_multiplier = 3.0
		orb.material_override = glow
		root.add_child(orb)
		orb.global_position = core_from + Vector3.UP * 0.8
		var fly := orb.create_tween()
		fly.tween_interval(2.0 * ts)
		fly.tween_property(orb, "global_position", at + Vector3(0.0, 1.9, 0.0), 2.6 * ts).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fly.tween_property(orb, "scale", Vector3.ONE * 0.55, 0.6 * ts)
	_subtitles(root, cue.get("lines", []), duration, ts)
	var vanish := root.create_tween()
	vanish.tween_interval(maxf(0.0, duration - 1.3 * ts))
	vanish.tween_callback(func() -> void:
		SkillVFXScript.burst(root, root.global_position + Vector3.UP * 1.2, NYX_COLOR, 30, 1.0)
		smoke.emitting = false)
	vanish.tween_method(set_progress, 0.0, 1.0, 1.1 * ts)
	vanish.parallel().tween_property(light, "light_energy", 0.0, 1.1 * ts)
	vanish.tween_interval(0.2 * ts)
	vanish.tween_callback(root.queue_free)
	return root


## Nếu hộp thoại NPC (đáy màn, cao 360) đang mở thì đẩy phụ đề lên trên nó; không thì về chỗ thường.
static func _subtitle_dodge_dialogue(root: Node3D, panel: Control) -> void:
	var host: Node = root.get_parent()
	var overlay: Variant = host.get("dialogue_overlay") if host != null else null
	var open: bool = overlay is Control and is_instance_valid(overlay) and (overlay as Control).is_visible_in_tree()
	var bottom: float = SUBTITLE_BOTTOM_OVER_DIALOGUE if open else SUBTITLE_BOTTOM
	panel.offset_bottom = bottom
	panel.offset_top = bottom  # grow_vertical BEGIN: khung tự mọc lên theo chiều cao chữ


## Phụ đề giữa-dưới màn hình (không chặn chạm), lần lượt từng câu trong thời lượng cảnh.
static func _subtitles(root: Node3D, lines: Array, duration: float, ts: float) -> void:
	if lines.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.name = "NyxSubtitles"
	layer.layer = 15  # trên HUD (10), dưới popup (20)
	root.add_child(layer)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.03, 0.13, 0.84)
	box.border_color = NYX_COLOR
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.content_margin_left = 34
	box.content_margin_right = 34
	box.content_margin_top = 18
	box.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", box)
	# Fix B: phụ đề kiểu điện ảnh ở giữa-dưới màn (không đè khung HP/nhiệm vụ trên-trái), hẹp ~44% màn,
	# đáy cao hơn hàng bình/kỹ năng và nút tương tác giữa đáy; mọc lên trên theo số dòng.
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -SUBTITLE_WIDTH * 0.5
	panel.offset_right = SUBTITLE_WIDTH * 0.5
	panel.offset_bottom = SUBTITLE_BOTTOM
	panel.offset_top = SUBTITLE_BOTTOM
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.modulate.a = 0.0
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var who: Label = CozyTheme.label_style(Label.new(), 28, NYX_COLOR, true, 8)
	who.name = "Speaker"
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(who)
	var said: Label = CozyTheme.label_style(Label.new(), 32, CozyTheme.CREAM, false, 6)
	said.name = "Line"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.custom_minimum_size.x = SUBTITLE_WIDTH - 68.0
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(said)
	var lead: float = 0.8 * ts
	var slot: float = maxf(0.4 * ts, (duration - lead - 1.4 * ts) / float(lines.size()))
	var fade: float = minf(0.3 * ts, slot * 0.2)
	var run := panel.create_tween()
	run.tween_interval(lead)
	for value: Variant in lines:
		var line: Dictionary = value if value is Dictionary else {"speaker": "", "text": str(value)}
		run.tween_callback(func() -> void:
			_subtitle_dodge_dialogue(root, panel)
			who.text = str(line.get("speaker", ""))
			who.visible = not who.text.is_empty()
			said.text = str(line.get("text", "")))
		run.tween_property(panel, "modulate:a", 1.0, fade)
		run.tween_interval(maxf(0.0, slot - fade * 2.0))
		run.tween_property(panel, "modulate:a", 0.0, fade)
