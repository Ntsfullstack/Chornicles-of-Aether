class_name VFX
## Hiệu ứng chiến đấu & môi trường, dựng hoàn toàn bằng code (không cần asset).
## Dùng CPUParticles3D để chạy ổn trên máy mobile yếu.

static var _dot_tex: Texture2D


static func _dot() -> Texture2D:
	if _dot_tex == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
				img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.8)))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


static func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _dot()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	return m


static func _burst(parent: Node, pos: Vector3, color: Color, amount: int, speed: Vector2, size: float, lifetime: float, gravity := -9.0, spread := 180.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = lifetime
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	p.mesh = quad
	p.material_override = _glow_material(color)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)
	return p


## Tia lửa khi trúng đòn. Chí mạng: nhiều tia, màu cam, to hơn.
static func hit_sparks(parent: Node, pos: Vector3, crit: bool) -> void:
	if crit:
		_burst(parent, pos, Color("#FF9A4A"), 26, Vector2(4.0, 9.0), 0.32, 0.45)
		_burst(parent, pos, Color("#FFF2C0"), 1, Vector2(0.0, 0.0), 1.6, 0.18, 0.0)  # loé sáng
	else:
		_burst(parent, pos, Color("#F3D58A"), 12, Vector2(3.0, 6.0), 0.22, 0.35)


static func water_ripple(parent: Node, pos: Vector3) -> void:
	KenneyFX.sprite(parent, "circle_02", pos, Color(0.64, 0.9, 0.98, 0.55),
		0.8, 0.38, true, 1.6, 0.0, false, 0.05)


## Bụi khi lướt né / tiếp đất.
static func dust(parent: Node, pos: Vector3) -> void:
	_burst(parent, pos + Vector3.UP * 0.15, Color(0.75, 0.66, 0.55, 0.7), 14, Vector2(1.0, 2.5), 0.55, 0.6, 1.5, 70.0)


## Vệt chém hình cung trước mặt nhân vật. span_deg = 360 cho đòn xoay.
static func slash_arc(actor: Node3D, color: Color, span_deg := 140.0, radius := 1.7, yaw_offset_deg := 0.0) -> void:
	var mesh := ArrayMesh.new()
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var steps := 24
	var half := deg_to_rad(span_deg) * 0.5
	for i in steps + 1:
		var t := float(i) / steps
		var a := -half + t * half * 2.0 + deg_to_rad(yaw_offset_deg)
		var dir := Vector3(sin(a), 0.0, -cos(a))  # -Z là phía trước nhân vật
		verts.append(dir * (radius - 0.7) + Vector3.UP * 0.85)
		verts.append(dir * radius + Vector3.UP * 1.05)
		# Mờ ở hai đầu cung, sáng ở giữa
		var alpha := sin(t * PI) if span_deg < 359.0 else 0.85
		colors.append(Color(color, alpha * 0.15))
		colors.append(Color(color.lightened(0.15), alpha))
		if i < steps:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX  # cộng sáng bị chìm trên nền cỏ sáng
	m.render_priority = 10
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.get_parent().add_child(mi)
	mi.global_transform = Transform3D(actor.global_transform.basis.orthonormalized(), actor.global_position)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(1.2, 1.0, 1.2), 0.32).from(Vector3(0.85, 1.0, 0.85))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.32).from(1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Vòng sáng + hạt vàng bay lên khi lên cấp.
static func level_up(actor: Node3D) -> void:
	var parent := actor.get_parent()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.05
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color("#F3D58A")
	ring.material_override = m
	parent.add_child(ring)
	ring.global_position = actor.global_position + Vector3.UP * 0.1
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(3.0, 1.0, 3.0), 0.9).from(Vector3(0.3, 1.0, 0.3))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.9)
	tw.chain().tween_callback(ring.queue_free)
	var up := _burst(parent, actor.global_position + Vector3.UP * 0.3, Color("#FFE7A0"), 40, Vector2(1.5, 4.0), 0.25, 1.4, 1.2, 25.0)
	up.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	up.emission_ring_axis = Vector3.UP
	up.emission_ring_radius = 0.9
	up.emission_ring_inner_radius = 0.6
	up.emission_ring_height = 0.1


## Đom đóm lơ lửng khắp vùng (chạy liên tục, ~60 hạt).
static func fireflies(parent: Node, center: Vector3, extents: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, 0.08, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	p.mesh = quad
	p.material_override = _glow_material(Color("#E8FF9C"))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 0.9))
	ramp.add_point(0.7, Color(1, 1, 1, 0.6))
	p.color_ramp = ramp
	parent.add_child(p)
	p.position = center
	return p
