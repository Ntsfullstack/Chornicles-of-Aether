extends RefCounted
## Cột "Đấu Bóng Ma" ở Làng (Đợt C2), bãi cỏ trống phía tây cổng Rạn Nứt Aether (-17.5, -19.5).
## fixC: dời khỏi (-23.5, -19.5) vì nằm ngay sau cối xay gió (-22,-13) nhìn từ camera mặc định (nam → bắc),
## cánh quạt che mất. Chỗ mới (-29, -22.5): phía nam không có gì cao (cối xay cách ~7 m về phía đông theo trục x),
## cách cổng ~12 m, khúc gỗ đổ (-27,-17.5) ~5,4 m, sồi (-23,-29) ~8,8 m, vách đá tây (x≈-34) ~5 m.
## Gọi từ r0_village_builder.build: preload(...).build(self, host) → nút gốc + va chạm + tương tác (gọi
## host._liveops_open_ghost_arena); phần nhìn build_visuals(post) do làng dựng lười khi người chơi tới gần.

const AT := Vector3(-29.0, 0.0, -22.5)
const OBELISK := "res://assets/custom/dungeons/dng_prop_star_obelisk.glb"
const ACCENT := Color("#9C7CFF")


static func build(builder: Node3D, host: Node3D) -> Node3D:
	var post := Node3D.new()
	post.name = "GhostArenaPost"
	post.position = AT
	post.rotation_degrees.y = 70.0
	builder.add_child(post)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 2.6
	shape.shape = cyl
	shape.position.y = 1.3
	body.add_child(shape)
	post.add_child(body)
	var npcs: Variant = builder.get("npcs")
	if npcs is Array:
		(npcs as Array).append({"node": post, "prompt": "Đấu Bóng Ma", "action": func() -> void:
			if is_instance_valid(host) and host.has_method("_liveops_open_ghost_arena"):
				host.call("_liveops_open_ghost_arena")})
	if not builder.has_method("ensure_lazy_spots_built"):
		build_visuals(post)  # builder cũ không dựng lười: dựng phần nhìn ngay
	return post


## Đợt D (ram): phần nhìn (cột đá, bóng ma, đèn, nhãn) — làng gọi khi người chơi tới gần (dựng lười).
static func build_visuals(post: Node3D) -> void:
	var packed: PackedScene = null
	if ResourceLoader.exists(OBELISK):
		packed = load(OBELISK) as PackedScene
	if packed != null:
		var model: Node3D = packed.instantiate()
		model.scale = Vector3.ONE * 0.9
		post.add_child(model)
		for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#4B3F6B")
			mat.emission_enabled = true
			mat.emission = ACCENT.darkened(0.45)
			mat.emission_energy_multiplier = 0.6
			mat.roughness = 0.6
			(mesh as MeshInstance3D).material_override = mat
	else:
		var pillar := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.9, 2.6, 0.9)
		pillar.mesh = prism
		pillar.position.y = 1.3
		post.add_child(pillar)
	# Bóng ma lơ lửng: quả cầu mờ phát sáng, nhấp nhô nhẹ.
	var wisp := MeshInstance3D.new()
	wisp.name = "GhostWisp"
	var sphere := SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64
	wisp.mesh = sphere
	wisp.position = Vector3(0, 3.0, 0)
	wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wisp_mat := StandardMaterial3D.new()
	wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wisp_mat.albedo_color = Color(ACCENT.lightened(0.5), 0.75)
	wisp.material_override = wisp_mat
	post.add_child(wisp)
	var bob := func() -> void:
		var tw := wisp.create_tween().set_loops()
		tw.tween_property(wisp, "position:y", 3.25, 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(wisp, "position:y", 3.0, 1.6).set_trans(Tween.TRANS_SINE)
	if wisp.is_inside_tree():
		bob.call()
	else:
		wisp.ready.connect(bob, CONNECT_ONE_SHOT)
	var lamp := OmniLight3D.new()
	lamp.light_color = ACCENT
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, 2.6, 0)
	post.add_child(lamp)
	var label := Label3D.new()
	label.text = "Đấu Bóng Ma"
	label.font_size = 46
	label.outline_size = 11
	label.pixel_size = 0.008
	label.modulate = ACCENT.lightened(0.6)
	label.outline_modulate = ACCENT.darkened(0.8)
	label.position = Vector3(0.0, 4.0, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.visibility_range_end = 34.0
	post.add_child(label)
