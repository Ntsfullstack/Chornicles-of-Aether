class_name NpcFace
extends RefCounted
## Ảnh mặt NPC cho khung hội thoại: chụp MỘT lần (SubViewport ngoài màn hình, nền trong suốt),
## cắt phần đầu thành ảnh tĩnh và lưu theo khoá (tên NPC). Lần sau dùng lại ảnh, không render 3D liên tục.

const SIZE := 384
static var _cache: Dictionary = {}  # khoá → ImageTexture


## Đặt ảnh mặt vào `target`. `source` là nút 3D có hình nhân vật; nó được chép (không script) sang
## thế giới riêng. `fresh` = true: `source` là nút mới dựng riêng cho ảnh (không chép, dùng thẳng).
static func apply(target: TextureRect, key: String, source: Node3D, fresh := false) -> void:
	if _cache.has(key):
		target.texture = _cache[key]
		if fresh:
			source.queue_free()
		return
	if source == null or not is_instance_valid(target):
		return
	var tree: SceneTree = target.get_tree() if target.is_inside_tree() else Engine.get_main_loop() as SceneTree
	_capture(tree, target, key, source, fresh)


static func _capture(tree: SceneTree, target: TextureRect, key: String, source: Node3D, fresh: bool) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.process_mode = Node.PROCESS_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lit := DirectionalLight3D.new()
	lit.rotation_degrees = Vector3(-30, -20, 0)
	vp.add_child(lit)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.62, 0.66)
	env.environment = e
	vp.add_child(env)
	var body: Node3D = source if fresh else _clone(source)
	if body == null:
		vp.free()
		return
	vp.add_child(body)
	# Gọi từ _ready() của cảnh chính thì root đang bận dựng con -> add_child() trực tiếp bị từ chối.
	# Thêm trễ rồi chờ vp vào cây hẳn mới tua animation / đo khung mặt.
	tree.root.add_child.call_deferred(vp)
	while is_instance_valid(vp) and not vp.is_inside_tree():
		await tree.process_frame
	if not is_instance_valid(vp):
		return
	# Tư thế đứng yên (bản chép không có script nên tự bật animation Idle).
	if not fresh:
		for node: Node in body.find_children("*", "AnimationPlayer", true, false):
			var anim := node as AnimationPlayer
			# Ưu tiên dáng đứng (Idle_A/Idle_B…), tránh "Sit_Floor_Idle" khi NPC đang ngồi.
			var pick: StringName = &""
			for anim_name: StringName in anim.get_animation_list():
				var lower: String = String(anim_name).to_lower()
				if lower.begins_with("idle") or lower.ends_with("/idle") or lower.contains("/idle_"):
					pick = anim_name
					break
				if pick == &"" and lower.contains("idle") and not lower.contains("sit"):
					pick = anim_name
			if pick != &"":
				anim.play(pick)
	# Đóng băng tư thế: tua tới 0.6s rồi dừng, để chỗ đo và lúc chụp cùng một dáng.
	for node: Node in body.find_children("*", "AnimationPlayer", true, false):
		var anim := node as AnimationPlayer
		if anim.is_playing():
			anim.advance(0.6)
			anim.pause()
	await tree.process_frame
	await tree.process_frame
	var frame: Dictionary = _face_frame(body)
	if OS.has_feature("editor") or "--ui-faces" in OS.get_cmdline_args():
		print("[face] %s meshes=%d skel=%d frame=%s" % [key, body.find_children("*", "MeshInstance3D", true, false).size(), body.find_children("*", "Skeleton3D", true, false).size(), frame])
	var head: Vector3 = frame["center"]
	var forward: Vector3 = frame["forward"]
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(frame["size"])
	cam.near = 0.05
	cam.far = 30.0
	var eye: Vector3 = head + forward * 8.0
	cam.transform = Transform3D(Basis.looking_at(head - eye, Vector3.UP), eye)
	vp.add_child(cam)
	cam.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = vp.get_texture().get_image()
	vp.queue_free()
	if image == null or image.is_empty():
		return
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	if is_instance_valid(target):
		target.texture = texture


## Tâm khuôn mặt, hướng mặt và cỡ khung (đơn vị thế giới) của nhân vật trong `body`:
## ưu tiên xương đầu ("head") của khung xương — đúng chỗ mặt kể cả khi đội mũ cao, cầm vũ khí giơ lên,
## mô hình bị xoay hay thu phóng; không có xương đầu thì ước theo hộp bao (AABB) của mesh.
static func _face_frame(body: Node3D) -> Dictionary:
	var top: float = 0.0
	var bottom: float = INF
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null or not mesh_node.is_visible_in_tree():
			continue
		var box: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		top = maxf(top, box.end.y)
		bottom = minf(bottom, box.position.y)
	var height: float = clampf(top - (bottom if bottom < INF else 0.0), 0.6, 5.0) if top > 0.2 else 1.8
	var forward := Vector3.BACK  # +Z: hướng mặt mặc định của mô hình KayKit
	for node: Node in body.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		var bone: int = -1
		for i: int in skeleton.get_bone_count():
			var bone_name: String = skeleton.get_bone_name(i).to_lower()
			if bone_name == "head" or bone_name.ends_with(":head") or bone_name.ends_with("_head") or bone_name == "head_bone":
				bone = i
				break
		if bone < 0:
			for i: int in skeleton.get_bone_count():
				if skeleton.get_bone_name(i).to_lower().contains("head"):
					bone = i
					break
		if bone < 0:
			continue
		var bone_pose: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone)
		var flat: Vector3 = skeleton.global_transform.basis.z
		flat.y = 0.0
		if flat.length() > 0.01:
			forward = flat.normalized()
		# Xương đầu nằm ở gáy; đầu = từ gáy tới đỉnh mesh (đúng cả dáng chibi lẫn dáng người thật Elf/Orc).
		var head_len: float = clampf(top - bone_pose.origin.y, height * 0.10, height * 0.48)
		var head_dir := Vector3.UP
		# Có xương đỉnh đầu (HeadTop_End…): đo theo tư thế đang diễn (ngồi/cúi vẫn đúng).
		for child_bone: int in skeleton.get_bone_children(bone):
			var tip: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(child_bone)).origin
			var span: Vector3 = tip - bone_pose.origin
			if span.length() > height * 0.04:
				head_len = span.length()
				head_dir = span.normalized()
				break
		var center: Vector3 = bone_pose.origin + head_dir * head_len * 0.45
		return {"center": center, "forward": forward, "size": head_len * 1.45}
	return {"center": Vector3(0.0, (bottom if bottom < INF else 0.0) + height * 0.765, 0.0), "forward": forward, "size": height * 0.5}


## Bản chép chỉ phần hình: không script/tín hiệu, bỏ nhãn, hạt, va chạm, đèn.
static func _clone(source: Node3D) -> Node3D:
	var clone := source.duplicate(0) as Node3D
	if clone == null:
		return null
	for child: Variant in clone.find_children("*", "", true, false):
		if not is_instance_valid(child):  # con của một nút vừa xoá (chức danh nằm dưới bảng tên)
			continue
		if child is Label3D or child is GPUParticles3D or child is CPUParticles3D or child is CollisionShape3D \
				or child is Area3D or child is Light3D or child is Camera3D or child is Decal or child is Sprite3D:
			child.get_parent().remove_child(child)
			child.free()
	# NPC ở xa bị ẩn / giới hạn tầm nhìn để tiết kiệm hiệu năng — bản chép phải luôn hiện đủ.
	clone.visible = true
	for child: Node in clone.find_children("*", "Node3D", true, false):
		(child as Node3D).visible = true
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).visibility_range_begin = 0.0
			(child as GeometryInstance3D).visibility_range_end = 0.0
	var scale_y: float = source.global_transform.basis.get_scale().y if source.is_inside_tree() else 1.0
	clone.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale_y), Vector3.ZERO)
	return clone
