extends SceneTree
## Sinh thư viện asset hiệu ứng kỹ năng -> assets/skill_fx/scenes/<id>.tscn + assets/skill_fx/catalog.json
##   godot --headless --path . --script res://tools/gen_skill_fx.gd
## Mọi hiệu ứng dùng shader có texture cuộn + dissolve + mềm mép + hạt CPUParticles3D (<= 32 hạt/asset).
## Màu theo hành gán lúc chạy qua SkillFxKit (instance uniform "tint"), KHÔNG nhân bản material.

const OUT := "res://assets/skill_fx/scenes/"
const CATALOG := "res://assets/skill_fx/catalog.json"
const NODE_SCRIPT := preload("res://assets/skill_fx/skill_fx_node.gd")

const SH_ENERGY := preload("res://assets/skill_fx/shaders/fx_energy.gdshader")
const SH_SLASH := preload("res://assets/skill_fx/shaders/fx_slash.gdshader")
const SH_RUNE := preload("res://assets/skill_fx/shaders/fx_rune.gdshader")
const SH_GHOST := preload("res://assets/skill_fx/shaders/fx_ghost.gdshader")
const SH_CRYSTAL := preload("res://assets/skill_fx/shaders/fx_crystal.gdshader")
const SH_PARTICLE := preload("res://assets/skill_fx/shaders/fx_particle.gdshader")
const SH_PARTICLE_ALPHA := preload("res://assets/skill_fx/shaders/fx_particle_alpha.gdshader")

# Texture tự sinh (256x256 liền mạch)
const TEX_FBM := preload("res://assets/skill_fx/textures/noise_fbm.png")
const TEX_STREAKS := preload("res://assets/skill_fx/textures/noise_streaks.png")
const TEX_VORONOI := preload("res://assets/skill_fx/textures/noise_voronoi.png")
const TEX_SLASH_ARC := preload("res://assets/skill_fx/textures/slash_arc_mask.png")
const TEX_SHOCKWAVE := preload("res://assets/skill_fx/textures/shockwave_ring.png")
const TEX_RUNE_ARCANE := preload("res://assets/skill_fx/textures/rune_arcane.png")
const TEX_SOFT_GLOW := preload("res://assets/skill_fx/textures/soft_glow.png")
const TEX_FLAME_WISP := preload("res://assets/skill_fx/textures/flame_wisp.png")

# Texture Kenney 256x256 (chỉ đọc, không sửa)
const K_SLASH_01 := preload("res://assets/vfx/kenney_particles/slash_01.png")
const K_SLASH_03 := preload("res://assets/vfx/kenney_particles/slash_03.png")
const K_TRACE_01 := preload("res://assets/vfx/kenney_particles/trace_01.png")
const K_TRACE_06 := preload("res://assets/vfx/kenney_particles/trace_06.png")
const K_SPARK_01 := preload("res://assets/vfx/kenney_particles/spark_01.png")
const K_SPARK_05 := preload("res://assets/vfx/kenney_particles/spark_05.png")
const K_SPARK_06 := preload("res://assets/vfx/kenney_particles/spark_06.png")
const K_SMOKE_04 := preload("res://assets/vfx/kenney_particles/smoke_04.png")
const K_SMOKE_07 := preload("res://assets/vfx/kenney_particles/smoke_07.png")
const K_FLAME_01 := preload("res://assets/vfx/kenney_particles/flame_01.png")
const K_FIRE_01 := preload("res://assets/vfx/kenney_particles/fire_01.png")
const K_FLARE_01 := preload("res://assets/vfx/kenney_particles/flare_01.png")
const K_STAR_07 := preload("res://assets/vfx/kenney_particles/star_07.png")
const K_STAR_08 := preload("res://assets/vfx/kenney_particles/star_08.png")
const K_MAGIC_03 := preload("res://assets/vfx/kenney_particles/magic_03.png")
const K_MAGIC_05 := preload("res://assets/vfx/kenney_particles/magic_05.png")
const K_CIRCLE_05 := preload("res://assets/vfx/kenney_particles/circle_05.png")
const K_SCORCH_01 := preload("res://assets/vfx/kenney_particles/scorch_01.png")
const K_SCORCH_02 := preload("res://assets/vfx/kenney_particles/scorch_02.png")
const K_TWIRL_01 := preload("res://assets/vfx/kenney_particles/twirl_01.png")
const K_TWIRL_02 := preload("res://assets/vfx/kenney_particles/twirl_02.png")
const K_DIRT_01 := preload("res://assets/vfx/kenney_particles/dirt_01.png")

var _catalog: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _initialize() -> void:
	_rng.seed = 7421
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_build_all()
	var f := FileAccess.open(CATALOG, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "assets": _catalog}, "  ", true))
	f.close()
	print("[gen_skill_fx] assets=", _catalog.size())
	quit()

# ---------------------------------------------------------------- vật liệu

func _energy(params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_ENERGY
	m.set_shader_parameter("main_tex", TEX_STREAKS)
	m.set_shader_parameter("noise_tex", TEX_FBM)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _slash_mat(params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_SLASH
	m.set_shader_parameter("slash_tex", TEX_SLASH_ARC)
	m.set_shader_parameter("noise_tex", TEX_STREAKS)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _rune(params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_RUNE
	m.set_shader_parameter("pattern_tex", TEX_RUNE_ARCANE)
	m.set_shader_parameter("noise_tex", TEX_FBM)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _ghost(params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_GHOST
	m.set_shader_parameter("noise_tex", TEX_STREAKS)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _crystal(base: Color, height: float, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_CRYSTAL
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("detail_tex", TEX_VORONOI)
	m.set_shader_parameter("noise_tex", TEX_FBM)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _halo_mat(tex: Texture2D = TEX_SOFT_GLOW, intensity: float = 1.5) -> ShaderMaterial:
	return _energy({
		"main_tex": tex,
		"noise_tex": TEX_FBM,
		"billboard_quad": true,
		"intensity": intensity,
		"edge_soft": 0.05,
		"head_fade": 0.05,
		"distort_strength": 0.02,
		"scroll_speed": 0.6,
		"core_boost": 0.9,
	})

# ---------------------------------------------------------------- hệ hạt nhẹ (CPUParticles3D <= 32 hạt)

func _particles(cfg: Dictionary) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.name = str(cfg.get("name", "Particles"))
	cp.amount = mini(int(cfg.get("amount", 18)), 36)
	cp.lifetime = float(cfg.get("lifetime", 0.55))
	cp.one_shot = bool(cfg.get("one_shot", true))
	cp.explosiveness = float(cfg.get("explosiveness", 0.85 if cp.one_shot else 0.08))
	cp.randomness = float(cfg.get("randomness", 0.35))
	cp.local_coords = bool(cfg.get("local_coords", true))
	cp.emitting = true
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Mesh quad nhỏ dùng shader particle billboard (hỗ trợ instance uniform tint & progress)
	var qm := QuadMesh.new()
	var psize := float(cfg.get("size", 0.28))
	qm.size = Vector2(psize, psize)
	var is_alpha := bool(cfg.get("alpha_blend", false))
	var mat := ShaderMaterial.new()
	if is_alpha:
		mat.shader = SH_PARTICLE_ALPHA
		mat.set_shader_parameter("particle_tex", cfg.get("tex", K_SMOKE_04))
		mat.set_shader_parameter("noise_tex", TEX_FBM)
		mat.set_shader_parameter("opacity", float(cfg.get("opacity", 0.55)))
		mat.set_shader_parameter("tint_mix", float(cfg.get("tint_mix", 0.5)))
	else:
		mat.shader = SH_PARTICLE
		mat.set_shader_parameter("particle_tex", cfg.get("tex", K_SPARK_01))
		mat.set_shader_parameter("intensity", float(cfg.get("intensity", 1.7)))
		mat.set_shader_parameter("core_boost", float(cfg.get("core_boost", 0.8)))
	qm.material = mat
	cp.mesh = qm

	# Hình dạng phát
	var shape_type := str(cfg.get("shape", "sphere"))
	if shape_type == "sphere":
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		cp.emission_sphere_radius = float(cfg.get("radius", 0.5))
	elif shape_type == "ring":
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		cp.emission_ring_radius = float(cfg.get("radius", 1.5))
		cp.emission_ring_inner_radius = float(cfg.get("inner_radius", 0.6))
		cp.emission_ring_height = float(cfg.get("ring_height", 0.25))
		cp.emission_ring_axis = Vector3.UP
	elif shape_type == "box":
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cp.emission_box_extents = cfg.get("extents", Vector3(0.5, 0.5, 0.5))
	else:
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT

	cp.direction = cfg.get("direction", Vector3.UP)
	cp.spread = float(cfg.get("spread", 45.0))
	cp.initial_velocity_min = float(cfg.get("vel_min", 1.2))
	cp.initial_velocity_max = float(cfg.get("vel_max", 3.5))
	cp.gravity = cfg.get("gravity", Vector3(0.0, -3.5, 0.0))
	cp.damping_min = float(cfg.get("damping", 1.2))
	cp.damping_max = float(cfg.get("damping", 2.2))
	cp.radial_accel_min = float(cfg.get("radial_min", 0.0))
	cp.radial_accel_max = float(cfg.get("radial_max", 0.0))
	cp.tangential_accel_min = float(cfg.get("tangential", 0.0))
	cp.tangential_accel_max = float(cfg.get("tangential", 0.0))
	cp.scale_amount_min = float(cfg.get("scale_min", 0.6))
	cp.scale_amount_max = float(cfg.get("scale_max", 1.35))

	# Curve phồng nhanh rồi thu nhỏ mềm
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, float(cfg.get("curve_start", 0.35))))
	sc.add_point(Vector2(0.22, 1.0))
	sc.add_point(Vector2(1.0, float(cfg.get("curve_end", 0.05))))
	cp.scale_amount_curve = sc

	# Color ramp: sáng nhanh -> mờ dần mượt
	var grad := Gradient.new()
	var base_c: Color = cfg.get("base_color", Color.WHITE)
	grad.set_color(0, Color(base_c.r, base_c.g, base_c.b, 0.0))
	grad.add_point(0.15, Color(base_c.r, base_c.g, base_c.b, 1.0))
	grad.add_point(0.65, Color(base_c.r, base_c.g, base_c.b, 0.72))
	grad.set_color(grad.get_point_count() - 1, Color(base_c.r, base_c.g, base_c.b, 0.0))
	cp.color_ramp = grad

	if cfg.has("pos"):
		cp.position = cfg["pos"]
	return cp

# ---------------------------------------------------------------- mesh thủ tục

## Dải cung cong trên mặt XZ, đối xứng quanh -Z. UV.x dọc cung, UV.y từ mép trong (0) ra mép ngoài (1).
func _crescent(arc_deg: float, r_in: float, r_out: float, seg: int = 36, taper: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_deg) * 0.5
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for i in seg + 1:
		var u := float(i) / float(seg)
		var a := -half + u * half * 2.0
		var w := sin(u * PI) if taper else 1.0
		var ri := lerpf(r_out, r_in, maxf(w, 0.06))
		var dir := Vector3(sin(a), 0.0, -cos(a))
		verts.append(dir * ri)
		uvs.append(Vector2(u, 0.0))
		verts.append(dir * r_out)
		uvs.append(Vector2(u, 1.0))
	for i in seg:
		var a0 := i * 2
		for tri in [[a0, a0 + 1, a0 + 2], [a0 + 1, a0 + 3, a0 + 2]]:
			for idx: int in tri:
				st.set_normal(Vector3.UP)
				st.set_uv(uvs[idx])
				st.add_vertex(verts[idx])
	return st.commit()

## Ống hở (không nắp). UV.x quanh chu vi, UV.y theo chiều cao.
func _band(r_bottom: float, r_top: float, height: float, seg: int = 28, twist: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 6
	var grid: Array = []
	for j in rows + 1:
		var v := float(j) / float(rows)
		var row: Array = []
		for i in seg + 1:
			var u := float(i) / float(seg)
			var a := u * TAU + twist * v
			var r := lerpf(r_bottom, r_top, v)
			row.append([Vector3(cos(a) * r, v * height, sin(a) * r), Vector2(u, v), Vector3(cos(a), 0.0, sin(a))])
		grid.append(row)
	for j in rows:
		for i in seg:
			var quad := [grid[j][i], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
			for idx: int in [0, 1, 2, 1, 3, 2]:
				st.set_normal(quad[idx][2])
				st.set_uv(quad[idx][1])
				st.add_vertex(quad[idx][0])
	return st.commit()

## Ống xoắn ốc mở rộng dần (vòng xoáy, lốc).
func _spiral(turns: float, r0: float, r1: float, height: float, width: float, seg: int = 84) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in seg + 1:
		var u := float(i) / float(seg)
		var a := u * turns * TAU
		var r := lerpf(r0, r1, u)
		var c := Vector3(cos(a) * r, u * height, sin(a) * r)
		var outward := Vector3(cos(a), 0.0, sin(a))
		pts.append([c - Vector3.UP * width * 0.5, c + Vector3.UP * width * 0.5 + outward * width * 0.35, u, outward])
	for i in seg:
		var p0: Array = pts[i]
		var p1: Array = pts[i + 1]
		var quad := [[p0[0], Vector2(p0[2], 0.0)], [p1[0], Vector2(p1[2], 0.0)], [p0[1], Vector2(p0[2], 1.0)], [p1[1], Vector2(p1[2], 1.0)]]
		for idx: int in [0, 1, 2, 1, 3, 2]:
			st.set_normal(p0[3])
			st.set_uv(quad[idx][1])
			st.add_vertex(quad[idx][0])
	return st.commit()

func _quad(size: float, vertical: bool = false) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	if vertical:
		plane.orientation = PlaneMesh.FACE_Z
	var st := SurfaceTool.new()
	st.create_from(plane, 0)
	return st.commit()

func _rect_quad(w: float, h: float, vertical: bool = true) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(w, h)
	if vertical:
		plane.orientation = PlaneMesh.FACE_Z
	var st := SurfaceTool.new()
	st.create_from(plane, 0)
	return st.commit()

## Gộp nhiều mesh con (mesh, transform, color) thành một ArrayMesh có vertex color, đổ bóng phẳng/mượt.
func _merge(parts: Array, flat: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		var mesh: Mesh = part[0]
		var xf: Transform3D = part[1]
		var color: Color = part[2] if part.size() > 2 else Color.WHITE
		var arrays := mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var order: Array[int] = []
		if indices.is_empty():
			for i in verts.size():
				order.append(i)
		else:
			for i in indices:
				order.append(i)
		for i in order:
			st.set_color(color)
			if not uvs.is_empty():
				st.set_uv(uvs[i])
			if not flat and not normals.is_empty():
				st.set_normal((xf.basis * normals[i]).normalized())
			st.add_vertex(xf * verts[i])
	if flat:
		st.generate_normals()
	return st.commit()

func _cone(r: float, h: float, sides: int = 6) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

func _cyl(r: float, h: float, sides: int = 8, r_top: float = -1.0) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r_top < 0.0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

func _box(size: Vector3) -> Mesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _sphere(r: float, radial: int = 12, rings: int = 8, hemi: bool = false) -> Mesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * (1.0 if hemi else 2.0)
	s.radial_segments = radial
	s.rings = rings
	s.is_hemisphere = hemi
	return s

func _torus(r_in: float, r_out: float, rings: int = 24, ring_seg: int = 8) -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = rings
	t.ring_segments = ring_seg
	return t

## Đá gồ ghề low-poly (thiên thạch, tảng đá, mảnh vỡ).
func _rock(r: float, jitter: float) -> ArrayMesh:
	var base := _sphere(r, 9, 6)
	var arrays := base.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cache: Dictionary = {}
	for i in verts.size():
		var key := Vector3i(roundi(verts[i].x * 1000), roundi(verts[i].y * 1000), roundi(verts[i].z * 1000))
		if not cache.has(key):
			cache[key] = 1.0 + _rng.randf_range(-jitter, jitter)
		verts[i] *= float(cache[key])
	arrays[Mesh.ARRAY_VERTEX] = verts
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _merge([[tmp, Transform3D.IDENTITY]])

func _sword_mesh(length: float) -> ArrayMesh:
	var blade := _cone(0.095, length * 0.72, 4)
	var parts := [
		[_cyl(0.095, length * 0.08, 4, 0.095), Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.32)), Vector3(0, length * 0.3, 0))],
		[blade, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.32)), Vector3(0, length * 0.3 + length * 0.4, 0))],
		[_box(Vector3(0.44, 0.055, 0.09)), Transform3D(Basis(), Vector3(0, length * 0.25, 0))],
		[_cyl(0.032, length * 0.2, 6), Transform3D(Basis(), Vector3(0, length * 0.13, 0))],
		[_sphere(0.058, 6, 4), Transform3D(Basis(), Vector3(0, length * 0.02, 0))],
	]
	return _merge(parts)

func _arrow_mesh(length: float) -> ArrayMesh:
	var parts := [
		[_cyl(0.024, length * 0.8, 5), Transform3D(Basis(), Vector3(0, length * 0.4, 0))],
		[_cone(0.072, length * 0.22, 4), Transform3D(Basis(), Vector3(0, length * 0.9, 0))],
		[_box(Vector3(0.16, length * 0.18, 0.012)), Transform3D(Basis(), Vector3(0, length * 0.1, 0))],
		[_box(Vector3(0.012, length * 0.18, 0.16)), Transform3D(Basis(), Vector3(0, length * 0.1, 0))],
	]
	return _merge(parts)

# ---------------------------------------------------------------- dựng & lưu

func _mi(mesh: Mesh, mat: Material, xf: Transform3D = Transform3D.IDENTITY, name_hint: String = "Mesh") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_hint
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _root(id: String, cfg: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	root.set_script(NODE_SCRIPT)
	for k in cfg:
		root.set(k, cfg[k])
	return root

func _save(id: String, root: Node3D, category: String, tags: Array, desc: String) -> void:
	root.set("category", category)
	_own(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT + id + ".tscn")
	if err != OK:
		push_error("save %s: %s" % [id, error_string(err)])
	_catalog[id] = {"scene": OUT + id + ".tscn", "category": category, "tags": tags, "desc": desc,
		"lifetime": root.get("lifetime"), "persistent": float(root.get("lifetime")) <= 0.0}
	root.free()

func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)

func _build_all() -> void:
	_melee()
	_projectiles()
	_ground()
	_defense()
	_summons()
	_zones_auras()

# ---------------------------------------------------------------- 1. cận chiến (vệt chém painterly + tia lửa)

func _melee() -> void:
	var r: Node3D
	# Vệt chém ngang hình trăng khuyết
	r = _root("slash_crescent", {"lifetime": 0.34, "grow_time": 0.07, "start_scale": 0.72, "overshoot": 0.12, "fade_start": 0.32})
	r.add_child(_mi(_crescent(155.0, 0.55, 1.85, 36), _slash_mat({"sweep": 0.65, "intensity": 2.0, "distort_strength": 0.09}), Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-20.0)), Vector3(0, 1.0, 0)), "ArcMain"))
	r.add_child(_mi(_crescent(145.0, 1.32, 1.92, 32), _slash_mat({"slash_tex": K_SLASH_03, "sweep": 0.7, "intensity": 1.35, "distort_strength": 0.05}), Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-20.0)), Vector3(0, 1.03, 0)), "ArcEdge"))
	r.add_child(_particles({"name": "Sparks", "amount": 18, "lifetime": 0.32, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": 1.5, "inner_radius": 1.1, "direction": Vector3(0, 0.25, -1), "spread": 70.0, "vel_min": 2.5, "vel_max": 5.5, "gravity": Vector3(0, -4.0, 0), "pos": Vector3(0, 1.0, -0.4)}))
	_save("slash_crescent", r, "melee", ["slash", "arc", "sword", "axe"], "Vệt chém ngang 150° trước mặt")

	# Chém chữ thập (2 vệt đứng chéo + loé tâm + tia lửa)
	r = _root("slash_cross", {"lifetime": 0.42, "grow_time": 0.08, "start_scale": 0.65, "overshoot": 0.12, "fade_start": 0.36})
	for i in 2:
		var ang := 45.0 if i == 0 else -45.0
		var b := Basis(Vector3.FORWARD, deg_to_rad(ang)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		r.add_child(_mi(_crescent(125.0, 0.58, 1.4, 32), _slash_mat({"sweep": 0.55, "intensity": 1.95}), Transform3D(b, Vector3(0, 1.1, -0.9)), "Arc%d" % i))
	r.add_child(_mi(_quad(1.1, true), _halo_mat(K_FLARE_01, 1.6), Transform3D(Basis(), Vector3(0, 1.1, -0.9)), "CrossFlare"))
	r.add_child(_particles({"name": "Sparks", "amount": 16, "lifetime": 0.38, "tex": K_STAR_07, "size": 0.22, "radius": 0.35, "direction": Vector3(0, 0.3, -0.4), "spread": 180.0, "vel_min": 2.0, "vel_max": 5.0, "pos": Vector3(0, 1.1, -0.9)}))
	_save("slash_cross", r, "melee", ["slash", "cross", "combo_finisher"], "Hai vệt chém chéo hình chữ X")

	# Vệt chém bay (kiếm khí)
	r = _root("slash_wave", {"lifetime": 0.72, "grow_time": 0.09, "start_scale": 0.58, "overshoot": 0.1, "travel_speed": 14.0, "fade_start": 0.58})
	r.add_child(_mi(_crescent(115.0, 0.72, 1.55, 32), _slash_mat({"intensity": 2.1, "scroll_speed": 3.5, "sweep": 0.25}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 1.0, 0)), "Wave"))
	r.add_child(_mi(_crescent(105.0, 0.95, 1.48, 28), _energy({"main_tex": TEX_STREAKS, "intensity": 1.15, "scroll_speed": 4.2, "edge_soft": 0.4}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 1.0, 0.15)), "Wake"))
	r.add_child(_particles({"name": "Trail", "amount": 20, "lifetime": 0.35, "one_shot": false, "local_coords": false, "tex": K_SPARK_01, "size": 0.22, "shape": "box", "extents": Vector3(0.15, 0.75, 0.2), "direction": Vector3(0, 0, 1), "spread": 35.0, "vel_min": 1.0, "vel_max": 2.8, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.0, 0)}))
	_save("slash_wave", r, "melee", ["slash", "projectile", "wave", "sword"], "Kiếm khí hình cung bay thẳng")

	# Xoáy chém 360° (cân bằng cường độ để xếp nhiều lớp không bị cháy trắng)
	r = _root("slash_whirl", {"lifetime": 0.52, "grow_time": 0.09, "start_scale": 0.65, "overshoot": 0.1, "spin_speed": 18.0, "fade_start": 0.48})
	r.add_child(_mi(_crescent(285.0, 1.05, 2.25, 44), _slash_mat({"intensity": 1.45, "core_boost": 0.65, "sweep": 0.35, "distort_strength": 0.11, "tip_sharp": 0.18}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), Vector3(0, 0.9, 0)), "WhirlMain"))
	r.add_child(_mi(_crescent(250.0, 1.35, 2.15, 36), _energy({"main_tex": TEX_STREAKS, "intensity": 0.85, "core_boost": 0.5, "scroll_speed": 4.0, "edge_soft": 0.45, "head_fade": 0.28}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3(0, 1.05, 0)), "WhirlWisp"))
	r.add_child(_particles({"name": "Sparks", "amount": 20, "lifetime": 0.42, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": 1.9, "inner_radius": 1.3, "direction": Vector3(0, 0.35, 0), "spread": 90.0, "vel_min": 1.5, "vel_max": 4.2, "tangential": 4.5, "gravity": Vector3(0, -1.5, 0), "pos": Vector3(0, 0.95, 0)}))
	_save("slash_whirl", r, "melee", ["spin", "aoe", "whirlwind", "axe", "greatsword"], "Vòng chém xoáy quanh người")

	# Ba vết vuốt sắc
	r = _root("claw_triple", {"lifetime": 0.32, "grow_time": 0.06, "start_scale": 0.7, "overshoot": 0.12, "fade_start": 0.3})
	for i in 3:
		var b := Basis(Vector3.FORWARD, deg_to_rad(-58.0 + (i - 1) * 5.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		r.add_child(_mi(_crescent(85.0, 0.72, 1.18, 24), _slash_mat({"sweep": 0.5, "intensity": 2.0, "tip_sharp": 0.2}), Transform3D(b, Vector3((i - 1) * 0.34, 1.0 + (i - 1) * 0.08, -1.0)), "Claw%d" % i))
	r.add_child(_particles({"name": "Sparks", "amount": 16, "lifetime": 0.3, "tex": K_SPARK_01, "size": 0.2, "radius": 0.45, "direction": Vector3(0.6, -0.5, -0.5), "spread": 55.0, "vel_min": 2.5, "vel_max": 5.5, "pos": Vector3(0, 1.0, -1.0)}))
	_save("claw_triple", r, "melee", ["claw", "beast", "dagger", "rend"], "Ba vết cào song song")

	# Đâm thương: dải chớp nhọn + lõi khí xoáy + tia lửa phóng thẳng
	r = _root("thrust_streak", {"lifetime": 0.3, "grow_time": 0.05, "start_scale": 0.45, "overshoot": 0.12, "fade_start": 0.32})
	r.add_child(_mi(_band(0.24, 0.02, 3.3, 14, 1.8), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.6, "intensity": 1.85, "scroll_dir": Vector2(0, 1), "scroll_speed": 6.0, "edge_soft": 0.22, "head_fade": 0.08}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 1.1, -0.25)), "CoreCone"))
	for k in 2:
		var rot := Basis(Vector3.FORWARD, deg_to_rad(90.0 * k)) * Basis(Vector3.RIGHT, deg_to_rad(-90.0))
		r.add_child(_mi(_rect_quad(0.65, 3.2, false), _energy({"main_tex": K_TRACE_01, "intensity": 1.7, "scroll_dir": Vector2(0, 1), "scroll_speed": 5.0, "edge_soft": 0.28, "head_fade": 0.12}), Transform3D(rot, Vector3(0, 1.1, -1.8)), "Ribbon%d" % k))
	r.add_child(_mi(_quad(0.95, true), _halo_mat(K_FLARE_01, 1.65), Transform3D(Basis(), Vector3(0, 1.1, -0.4)), "Muzzle"))
	r.add_child(_particles({"name": "Sparks", "amount": 16, "lifetime": 0.28, "tex": K_SPARK_01, "size": 0.2, "radius": 0.2, "direction": Vector3(0, 0, -1), "spread": 25.0, "vel_min": 5.0, "vel_max": 9.5, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.1, -0.5)}))
	_save("thrust_streak", r, "melee", ["thrust", "pierce", "spear", "rapier"], "Mũi đâm xuyên thẳng 3 m")

	# Vệt lướt dưới đất: vệt khí kéo dài + bụi/tia lướt
	r = _root("dash_streak", {"lifetime": 0.45, "grow_time": 0.05, "start_scale": 0.9, "overshoot": 0.08, "fade_start": 0.22})
	r.add_child(_mi(_rect_quad(1.15, 5.2, false), _energy({"main_tex": K_TRACE_01, "noise_tex": TEX_STREAKS, "intensity": 1.5, "scroll_dir": Vector2(0, -1), "scroll_speed": 5.5, "edge_soft": 0.35, "head_fade": 0.25, "distort_strength": 0.1}), Transform3D(Basis(), Vector3(0, 0.08, 2.5)), "Streak"))
	r.add_child(_mi(_rect_quad(0.6, 4.4, false), _energy({"main_tex": TEX_STREAKS, "intensity": 1.2, "scroll_dir": Vector2(0, -1), "scroll_speed": 7.0, "edge_soft": 0.4, "head_fade": 0.25}), Transform3D(Basis(), Vector3(0, 0.12, 2.3)), "Core"))
	r.add_child(_particles({"name": "Dust", "amount": 14, "lifetime": 0.4, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.42, "size": 0.42, "shape": "box", "extents": Vector3(0.35, 0.15, 2.0), "direction": Vector3(0, 0.4, 1), "spread": 40.0, "vel_min": 0.6, "vel_max": 2.0, "gravity": Vector3(0, 0.3, 0), "pos": Vector3(0, 0.2, 2.2)}))
	_save("dash_streak", r, "melee", ["dash", "movement", "blink"], "Vệt sáng kéo dài sau cú lướt (đặt tại điểm đến, quay về hướng lướt)")

	# Đòn đánh xuống: cột xung kích mềm + sóng chấn texture + vết nứt đất + mảnh vỡ
	r = _root("downward_smash", {"lifetime": 0.48, "grow_time": 0.07, "start_scale": 0.5, "overshoot": 0.12, "fade_start": 0.35})
	r.add_child(_mi(_band(0.48, 0.12, 2.6, 18, 1.2), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.7, "intensity": 1.85, "scroll_dir": Vector2(0, 1), "scroll_speed": 5.0, "edge_soft": 0.24, "head_fade": 0.02}), Transform3D.IDENTITY, "Column"))
	r.add_child(_mi(_quad(3.2), _rune({"pattern_tex": TEX_SHOCKWAVE, "procedural_mix": 0.0, "intensity": 1.75, "distort_strength": 0.06, "noise_scroll": 0.9}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Ring"))
	r.add_child(_mi(_quad(2.4), _rune({"pattern_tex": K_SCORCH_01, "procedural_mix": 0.0, "intensity": 1.1, "spin": 0.0, "distort_strength": 0.02}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Scorch"))
	r.add_child(_particles({"name": "Debris", "amount": 22, "lifetime": 0.45, "tex": K_SPARK_01, "size": 0.26, "shape": "ring", "radius": 1.0, "inner_radius": 0.2, "direction": Vector3(0, 1, 0), "spread": 75.0, "vel_min": 2.8, "vel_max": 6.2, "gravity": Vector3(0, -8.5, 0), "pos": Vector3(0, 0.15, 0)}))
	_save("downward_smash", r, "melee", ["smash", "hammer", "mace", "slam"], "Đập xuống: cột sáng + vòng chấn")

# ---------------------------------------------------------------- 2. đạn & phóng (lõi sáng + quầng billboard + đuôi hạt)

func _projectiles() -> void:
	var r: Node3D
	# Cầu năng lượng: lõi nóng + vỏ fresnel vân caustic + quầng billboard + đuôi hạt bay theo
	r = _root("orb_energy", {"lifetime": 0.0, "grow_time": 0.1, "start_scale": 0.5, "overshoot": 0.12, "spin_speed": 3.5, "fade_time": 0.22})
	r.add_child(_mi(_sphere(0.32, 16, 10), _energy({"main_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "use_fresnel": true, "rim_power": 2.0, "intensity": 1.65, "scroll_speed": 2.4, "edge_soft": 0.01, "head_fade": 0.01}), Transform3D.IDENTITY, "Shell"))
	r.add_child(_mi(_sphere(0.16, 10, 6), _energy({"main_tex": TEX_FBM, "intensity": 2.6, "core_boost": 1.0, "edge_soft": 0.01, "head_fade": 0.01}), Transform3D.IDENTITY, "Core"))
	r.add_child(_mi(_quad(1.15, true), _halo_mat(TEX_SOFT_GLOW, 1.45), Transform3D.IDENTITY, "Halo"))
	r.add_child(_particles({"name": "Trail", "amount": 24, "lifetime": 0.36, "one_shot": false, "local_coords": false, "tex": TEX_SOFT_GLOW, "size": 0.26, "radius": 0.16, "direction": Vector3(0, 0, 1), "spread": 35.0, "vel_min": 0.4, "vel_max": 1.5, "gravity": Vector3(0, 0.4, 0)}))
	_save("orb_energy", r, "projectile", ["orb", "bolt", "magic", "persistent"], "Cầu năng lượng bay (đạn phép); dismiss() khi trúng")

	# Mảnh pha lê / băng nhọn bay: vân voronoi + quầng sao + đuôi tinh thể
	r = _root("crystal_shard", {"lifetime": 0.0, "grow_time": 0.08, "start_scale": 0.5, "overshoot": 0.1, "fade_time": 0.16, "spin_speed": 0.0})
	var shard := _merge([
		[_cone(0.17, 0.78, 5), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 0, -0.38))],
		[_cone(0.17, 0.30, 5), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 0, 0.15))],
		[_cone(0.08, 0.32, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-72.0)).rotated(Vector3.FORWARD, 0.7), Vector3(0.09, 0.06, -0.1))],
		[_cone(0.08, 0.30, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-105.0)).rotated(Vector3.FORWARD, -0.8), Vector3(-0.08, -0.05, -0.05))],
	])
	r.add_child(_mi(shard, _crystal(Color(0.75, 0.92, 1.0), 9.0, {"glow": 2.0, "vein_glow": 1.3}), Transform3D.IDENTITY, "Shard"))
	r.add_child(_mi(_quad(0.75, true), _halo_mat(K_STAR_07, 1.35), Transform3D(Basis(), Vector3(0, 0, -0.18)), "Halo"))
	r.add_child(_particles({"name": "Trail", "amount": 20, "lifetime": 0.34, "one_shot": false, "local_coords": false, "tex": K_STAR_07, "size": 0.22, "radius": 0.12, "direction": Vector3(0, 0, 1), "spread": 30.0, "vel_min": 0.3, "vel_max": 1.2, "gravity": Vector3(0, -0.5, 0)}))
	_save("crystal_shard", r, "projectile", ["shard", "ice", "crystal", "pierce", "persistent"], "Mảnh pha lê nhọn bay theo -Z")

	# Thiên thạch: đá nứt dung nham + đuôi lửa volumetric mềm + quầng nóng + hạt lửa khói
	r = _root("meteor_rock", {"lifetime": 0.0, "grow_time": 0.14, "start_scale": 0.5, "overshoot": 0.1, "spin_speed": 2.8, "fade_time": 0.22})
	r.add_child(_mi(_rock(0.56, 0.24), _crystal(Color(0.32, 0.22, 0.20), 9.0, {"glow": 2.4, "vein_glow": 2.2, "rim_power": 1.4}), Transform3D.IDENTITY, "Rock"))
	r.add_child(_mi(_band(0.62, 0.04, 3.0, 18, 2.0), _energy({"main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 1.5, "intensity": 1.9, "scroll_dir": Vector2(0, 1), "scroll_speed": 4.8, "edge_soft": 0.2, "head_fade": 0.05, "distort_strength": 0.12}), Transform3D(Basis(), Vector3(0, 0.1, 0)), "Trail"))
	r.add_child(_mi(_quad(1.9, true), _halo_mat(TEX_SOFT_GLOW, 1.5), Transform3D.IDENTITY, "Glow"))
	r.add_child(_particles({"name": "Embers", "amount": 26, "lifetime": 0.45, "one_shot": false, "local_coords": false, "tex": K_FLAME_01, "size": 0.55, "radius": 0.45, "direction": Vector3(0, 1, 0), "spread": 35.0, "vel_min": 1.2, "vel_max": 3.0, "gravity": Vector3(0, 1.2, 0)}))
	_save("meteor_rock", r, "projectile", ["meteor", "fall", "fire", "earth", "persistent"], "Đá thiên thạch có vệt đuôi (cho rơi từ trên xuống)")

	# Mũi tên linh quang: thân ghost có dòng khí + đuôi mềm + tia sáng mũi + hạt đuôi
	r = _root("arrow_spectral", {"lifetime": 0.0, "grow_time": 0.05, "start_scale": 0.6, "overshoot": 0.08, "fade_time": 0.14})
	r.add_child(_mi(_arrow_mesh(1.15), _ghost({"intensity": 2.0, "body_alpha": 0.42}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3.ZERO), "Arrow"))
	r.add_child(_mi(_band(0.11, 0.0, 1.9, 10), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.4, "intensity": 1.55, "scroll_dir": Vector2(0, 1), "scroll_speed": 5.5, "edge_soft": 0.2, "head_fade": 0.04}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 0, 0.08)), "Trail"))
	r.add_child(_mi(_quad(0.55, true), _halo_mat(K_FLARE_01, 1.45), Transform3D(Basis(), Vector3(0, 0, -0.55)), "TipGlow"))
	r.add_child(_particles({"name": "TrailSparks", "amount": 16, "lifetime": 0.28, "one_shot": false, "local_coords": false, "tex": K_SPARK_01, "size": 0.18, "radius": 0.08, "direction": Vector3(0, 0, 1), "spread": 25.0, "vel_min": 0.3, "vel_max": 1.2, "gravity": Vector3.ZERO}))
	_save("arrow_spectral", r, "projectile", ["arrow", "bow", "pierce", "persistent"], "Mũi tên ánh sáng có vệt đuôi")

	# Mưa tên: 16 mũi đa góc + vòng phù văn đất + mưa tia sáng cắm xuống
	r = _root("arrow_rain", {"lifetime": 1.1, "grow_time": 0.06, "start_scale": 0.85, "overshoot": 0.06, "fade_start": 0.72})
	var arrows := MultiMesh.new()
	arrows.transform_format = MultiMesh.TRANSFORM_3D
	arrows.mesh = _arrow_mesh(1.05)
	arrows.instance_count = 16
	for i in 16:
		var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.5
		var tilt := Basis(Vector3.RIGHT, PI + _rng.randf_range(-0.18, 0.18)).rotated(Vector3.UP, _rng.randf() * TAU)
		arrows.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * _rng.randf_range(0.85, 1.2)), Vector3(p.x, 0.45 + _rng.randf() * 0.45, p.y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Arrows"
	mmi.multimesh = arrows
	mmi.material_override = _ghost({"intensity": 1.85, "body_alpha": 0.45})
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mmi)
	r.add_child(_mi(_quad(5.6), _rune({"pattern_tex": TEX_RUNE_ARCANE, "procedural_mix": 0.25, "sides": 3, "glyphs": 12.0, "intensity": 1.25}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Mark"))
	r.add_child(_particles({"name": "Impacts", "amount": 24, "lifetime": 0.55, "one_shot": false, "tex": K_SPARK_01, "size": 0.26, "shape": "ring", "radius": 2.4, "inner_radius": 0.2, "direction": Vector3(0, 1, 0), "spread": 50.0, "vel_min": 1.5, "vel_max": 3.8, "gravity": Vector3(0, -6.0, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("arrow_rain", r, "projectile", ["arrow", "rain", "aoe", "bow"], "Mưa tên cắm xuống vùng tròn 2.5 m")

	# Kiếm ảo bay (1 thanh): lưỡi ghost + vệt khí + hạt sao đuôi
	r = _root("spirit_sword", {"lifetime": 0.0, "grow_time": 0.12, "start_scale": 0.5, "overshoot": 0.1, "fade_time": 0.2, "bob_amplitude": 0.0})
	r.add_child(_mi(_sword_mesh(1.65), _ghost({"intensity": 2.1, "body_alpha": 0.5}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 0, 0.6)), "Blade"))
	r.add_child(_mi(_rect_quad(0.45, 1.8, false), _energy({"main_tex": K_TRACE_01, "intensity": 1.15, "scroll_dir": Vector2(0, 1), "scroll_speed": 4.5, "edge_soft": 0.3, "head_fade": 0.15}), Transform3D(Basis(), Vector3(0, 0, 0.2)), "Aura"))
	r.add_child(_particles({"name": "Motes", "amount": 14, "lifetime": 0.35, "one_shot": false, "local_coords": false, "tex": K_STAR_07, "size": 0.18, "radius": 0.15, "direction": Vector3(0, 0, 1), "spread": 30.0, "vel_min": 0.3, "vel_max": 1.0, "gravity": Vector3.ZERO}))
	_save("spirit_sword", r, "projectile", ["sword", "phantom", "summon", "persistent"], "Kiếm linh quang (bay theo -Z hoặc lơ lửng)")

	# Vòng kiếm ảo quay quanh người (6 thanh) + vòng khí mờ + hạt sao
	r = _root("sword_ring", {"lifetime": 0.0, "grow_time": 0.25, "start_scale": 0.35, "overshoot": 0.1, "spin_speed": 3.2, "fade_time": 0.3})
	for i in 6:
		var a := TAU * i / 6.0
		var b := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, deg_to_rad(180.0))
		r.add_child(_mi(_sword_mesh(1.6), _ghost({"intensity": 2.0, "body_alpha": 0.48}), Transform3D(b, Vector3(cos(a) * 1.5, 2.4, sin(a) * 1.5)), "Blade%d" % i))
	r.add_child(_mi(_quad(3.6), _rune({"pattern_tex": TEX_SHOCKWAVE, "procedural_mix": 0.0, "intensity": 0.85, "spin": -0.8}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Ring"))
	r.add_child(_particles({"name": "Motes", "amount": 20, "lifetime": 0.65, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "ring", "radius": 1.6, "inner_radius": 1.2, "direction": Vector3(0, 1, 0), "spread": 35.0, "vel_min": 0.4, "vel_max": 1.2, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.3, 0)}))
	_save("sword_ring", r, "buff", ["sword", "phantom", "orbit", "stance", "persistent"], "6 kiếm ảo xoay quanh người (aura / phóng lần lượt)")

	# Xích móc kéo: mắt xích + lõi năng lượng mềm + tia lửa
	r = _root("chain_hook", {"lifetime": 0.6, "grow_time": 0.14, "start_scale": 0.25, "overshoot": 0.1, "fade_start": 0.6})
	var links: Array = []
	for i in 10:
		var b := Basis(Vector3.FORWARD, PI * 0.5 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
		links.append([_torus(0.06, 0.11, 10, 4), Transform3D(b.scaled(Vector3(1.0, 1.0, 1.6)), Vector3(0, 1.1, -0.28 * i))])
	links.append([_cone(0.15, 0.44, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 1.1, -2.98))])
	r.add_child(_mi(_merge(links), _crystal(Color(0.55, 0.55, 0.62), 9.0, {"glow": 1.6, "vein_glow": 1.1}), Transform3D.IDENTITY, "Chain"))
	r.add_child(_mi(_band(0.10, 0.04, 3.0, 10), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.5, "intensity": 1.35, "scroll_dir": Vector2(0, 1), "scroll_speed": 6.0, "edge_soft": 0.25, "head_fade": 0.1}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 1.1, 0.0)), "GlowLine"))
	r.add_child(_particles({"name": "Sparks", "amount": 16, "lifetime": 0.35, "tex": K_SPARK_01, "size": 0.2, "radius": 0.25, "direction": Vector3(0, 0.2, -1), "spread": 50.0, "vel_min": 2.0, "vel_max": 5.0, "pos": Vector3(0, 1.1, -2.8)}))
	_save("chain_hook", r, "control", ["chain", "pull", "hook", "grapple"], "Xích phóng 3 m về trước (kéo mục tiêu)")

	# Tia sáng bùng nổ (chí mạng / phản đòn): loé billboard + vòng xung kích + tia toả + hạt
	r = _root("burst_rays", {"lifetime": 0.36, "grow_time": 0.06, "start_scale": 0.35, "overshoot": 0.15, "fade_start": 0.32})
	r.add_child(_mi(_quad(2.2, true), _halo_mat(K_STAR_08, 2.0), Transform3D(Basis(), Vector3(0, 1.0, 0)), "StarFlash"))
	r.add_child(_mi(_quad(2.8, true), _halo_mat(TEX_SHOCKWAVE, 1.35), Transform3D(Basis(), Vector3(0, 1.0, 0)), "BurstRing"))
	for i in 8:
		var a := TAU * i / 8.0 + _rng.randf() * 0.2
		var b := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		r.add_child(_mi(_rect_quad(0.28, 1.7 + _rng.randf() * 0.7, false), _energy({"main_tex": K_TRACE_01, "intensity": 1.8, "head_fade": 0.3, "edge_soft": 0.45}), Transform3D(b, Vector3(0, 1.0, 0) + Vector3(cos(a), 0, sin(a)) * 0.9), "Ray%d" % i))
	r.add_child(_particles({"name": "Sparks", "amount": 22, "lifetime": 0.34, "tex": K_SPARK_01, "size": 0.24, "radius": 0.2, "direction": Vector3.UP, "spread": 180.0, "vel_min": 3.0, "vel_max": 7.0, "gravity": Vector3(0, -3.0, 0), "pos": Vector3(0, 1.0, 0)}))
	_save("burst_rays", r, "impact", ["crit", "parry", "burst", "impact"], "Tia sáng toả tròn (chí mạng/phản đòn)")

# ---------------------------------------------------------------- 3. mặt đất (quad texture + méo UV, cột nhiều lớp mềm, gai đá/băng có vân & bụi)

func _ground() -> void:
	var r: Node3D
	# Sóng chấn: quad nằm đất dùng shockwave_ring.png + distortion shader + hạt bụi tia (KHÔNG dùng hình xuyến/vách trụ)
	r = _root("shockwave_ring", {"lifetime": 0.52, "grow_time": 0.38, "start_scale": 0.24, "end_scale": 1.0, "overshoot": 0.06, "fade_start": 0.3})
	r.add_child(_mi(_quad(6.6), _rune({"pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0, "intensity": 1.75, "spin": 0.35, "distort_strength": 0.065, "noise_scroll": 0.95, "fill": 0.04}), Transform3D(Basis(), Vector3(0, 0.07, 0)), "WaveMain"))
	r.add_child(_mi(_quad(5.4), _rune({"pattern_tex": K_CIRCLE_05, "noise_tex": TEX_STREAKS, "procedural_mix": 0.0, "intensity": 1.05, "spin": -0.5, "distort_strength": 0.05, "noise_scroll": 0.7}), Transform3D(Basis(), Vector3(0, 0.09, 0)), "WaveInner"))
	r.add_child(_particles({"name": "Sparks", "amount": 20, "lifetime": 0.45, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": 1.8, "inner_radius": 0.8, "direction": Vector3(0, 0.55, 0), "spread": 80.0, "vel_min": 2.0, "vel_max": 4.8, "radial_min": 3.0, "radial_max": 5.5, "gravity": Vector3(0, -4.5, 0), "pos": Vector3(0, 0.14, 0)}))
	_save("shockwave_ring", r, "ground", ["shockwave", "aoe", "slam", "stomp"], "Sóng chấn lan ra bán kính 3 m")

	# Trận pháp lục giác: quad texture rune_arcane + noise méo nhẹ + hạt ma pháp bay lên
	r = _root("rune_circle", {"lifetime": 0.0, "grow_time": 0.24, "start_scale": 0.42, "overshoot": 0.08, "fade_time": 0.32})
	r.add_child(_mi(_quad(3.4), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 6, "procedural_mix": 0.38, "intensity": 1.55, "distort_strength": 0.025, "fill": 0.12}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Rune"))
	r.add_child(_particles({"name": "Motes", "amount": 14, "lifetime": 0.95, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "ring", "radius": 1.4, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 20.0, "vel_min": 0.4, "vel_max": 1.2, "gravity": Vector3(0, 0.25, 0), "pos": Vector3(0, 0.1, 0)}))
	_save("rune_circle", r, "ground", ["rune", "cast", "telegraph", "zone", "persistent"], "Trận pháp lục giác đường kính 3 m")

	# Trận triệu hồi 2 tầng + màn sáng volumetric mềm + hạt bay lên
	r = _root("rune_circle_summon", {"lifetime": 0.0, "grow_time": 0.36, "start_scale": 0.25, "overshoot": 0.08, "fade_time": 0.4})
	r.add_child(_mi(_quad(4.5), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 5, "glyphs": 10.0, "spin": -0.55, "procedural_mix": 0.35, "intensity": 1.65, "distort_strength": 0.03}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Outer"))
	r.add_child(_mi(_quad(2.7), _rune({"pattern_tex": K_MAGIC_05, "sides": 3, "glyphs": 6.0, "spin": 1.0, "procedural_mix": 0.2, "intensity": 1.55, "distort_strength": 0.025}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Inner"))
	r.add_child(_mi(_band(1.25, 1.05, 3.8, 24, 1.5), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 2.0, "intensity": 0.95, "scroll_dir": Vector2(0.15, -1.0), "scroll_speed": 2.6, "edge_soft": 0.32, "head_fade": 0.01}), Transform3D.IDENTITY, "Column"))
	r.add_child(_particles({"name": "Sparks", "amount": 22, "lifetime": 1.1, "one_shot": false, "tex": K_STAR_07, "size": 0.22, "shape": "ring", "radius": 1.6, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 18.0, "vel_min": 0.9, "vel_max": 2.4, "gravity": Vector3(0, 0.4, 0), "pos": Vector3(0, 0.15, 0)}))
	_save("rune_circle_summon", r, "ground", ["summon", "rune", "ritual", "persistent"], "Trận triệu hồi 2 tầng + cột sáng")

	# Cột sáng giáng từ trời: nhiều lớp trụ trong suốt mềm mép (cyl_soft) + noise cuộn xoắn + sóng chân + hạt
	r = _root("sky_pillar", {"lifetime": 0.92, "grow_time": 0.12, "start_scale": 0.38, "overshoot": 0.1, "fade_start": 0.45})
	r.add_child(_mi(_band(0.45, 0.32, 12.0, 22, 1.2), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.85, "intensity": 2.1, "core_boost": 0.95, "scroll_dir": Vector2(0.0, -1.0), "scroll_speed": 6.5, "edge_soft": 0.22, "head_fade": 0.01}), Transform3D.IDENTITY, "PillarCore"))
	r.add_child(_mi(_band(1.05, 0.78, 12.0, 26, 3.4), _energy({"main_tex": TEX_FBM, "noise_tex": TEX_STREAKS, "cyl_soft": 2.1, "intensity": 1.2, "core_boost": 0.6, "scroll_dir": Vector2(0.35, -1.0), "scroll_speed": 4.2, "edge_soft": 0.26, "head_fade": 0.01, "distort_strength": 0.1}), Transform3D.IDENTITY, "PillarSheath"))
	r.add_child(_mi(_quad(3.6), _rune({"pattern_tex": TEX_SHOCKWAVE, "procedural_mix": 0.2, "sides": 8, "intensity": 1.65, "distort_strength": 0.05}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Base"))
	r.add_child(_particles({"name": "Sparks", "amount": 26, "lifetime": 0.75, "one_shot": false, "tex": K_STAR_07, "size": 0.26, "shape": "ring", "radius": 1.25, "inner_radius": 0.25, "direction": Vector3.UP, "spread": 25.0, "vel_min": 2.5, "vel_max": 6.5, "gravity": Vector3(0, 1.0, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("sky_pillar", r, "ground", ["pillar", "holy", "lightning", "smite", "sky"], "Cột sáng giáng từ trời xuống")

	# Gai đá trồi lên: biến thể xoay/cỡ + vụn đá quanh gốc + vân nứt phát sáng + bụi đất nổ lên
	r = _root("earth_spikes", {"lifetime": 1.25, "grow_time": 0.14, "start_scale": 1.0, "overshoot": 0.0, "appear_from_progress": true, "fade_start": 0.68})
	var spikes: Array = []
	for i in 11:
		var a := TAU * i / 11.0 + _rng.randf_range(-0.28, 0.28)
		var d := 0.25 + _rng.randf() * 1.45
		var h := 0.85 + _rng.randf() * 1.25
		var rad := 0.22 + _rng.randf() * 0.14
		var b := Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 0.22 * d + _rng.randf_range(-0.1, 0.15)).rotated(Vector3.UP, _rng.randf() * TAU)
		spikes.append([_cone(rad, h, 5), Transform3D(b, Vector3(cos(a) * d, h * 0.44, sin(a) * d)), Color(0.72 + _rng.randf() * 0.22, 0.56 + _rng.randf() * 0.12, 0.42 + _rng.randf() * 0.1)])
	for j in 7:
		var ra := _rng.randf() * TAU
		var rd := 0.5 + _rng.randf() * 1.4
		spikes.append([_rock(0.16 + _rng.randf() * 0.14, 0.25), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(cos(ra) * rd, 0.1, sin(ra) * rd)), Color(0.58, 0.46, 0.36)])
	r.add_child(_mi(_merge(spikes), _crystal(Color(0.62, 0.48, 0.36), 2.3, {"use_vertex_color": true, "glow": 1.0, "vein_glow": 1.1}), Transform3D.IDENTITY, "Spikes"))
	r.add_child(_mi(_quad(3.6), _rune({"pattern_tex": K_SCORCH_01, "procedural_mix": 0.0, "intensity": 0.95, "spin": 0.0, "distort_strength": 0.02}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Cracks"))
	r.add_child(_particles({"name": "Dust", "amount": 24, "lifetime": 0.75, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.58, "tint_mix": 0.35, "base_color": Color(0.76, 0.66, 0.54), "size": 0.58, "shape": "ring", "radius": 1.4, "inner_radius": 0.2, "direction": Vector3.UP, "spread": 60.0, "vel_min": 1.4, "vel_max": 3.8, "gravity": Vector3(0, -3.5, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("earth_spikes", r, "ground", ["earth", "spike", "knockup", "eruption"], "Gai đá trồi lên quanh tâm (hất tung)")

	# Cụm gai băng: biến thể đa góc + mảnh tinh thể nhỏ + vòng sương lạnh + hạt tuyết lấp lánh
	r = _root("ice_spikes", {"lifetime": 1.4, "grow_time": 0.12, "start_scale": 1.0, "overshoot": 0.0, "appear_from_progress": true, "fade_start": 0.68})
	var ice: Array = []
	for i in 9:
		var a := TAU * i / 9.0 + _rng.randf_range(-0.22, 0.22)
		var d := 0.18 + _rng.randf() * 1.25
		var h := 1.0 + _rng.randf() * 1.4
		var rad := 0.18 + _rng.randf() * 0.11
		var b := Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 0.28 * d).rotated(Vector3.UP, _rng.randf() * TAU)
		ice.append([_cone(rad, h, 4), Transform3D(b, Vector3(cos(a) * d, h * 0.45, sin(a) * d))])
	for j in 6:
		var ia := _rng.randf() * TAU
		var id := 0.6 + _rng.randf() * 1.15
		ice.append([_cone(0.11, 0.45 + _rng.randf() * 0.3, 4), Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(-0.4, 0.4)).rotated(Vector3.UP, ia), Vector3(cos(ia) * id, 0.2, sin(ia) * id))])
	r.add_child(_mi(_merge(ice), _crystal(Color(0.68, 0.9, 1.0), 2.6, {"glow": 2.0, "vein_glow": 1.45}), Transform3D.IDENTITY, "Ice"))
	r.add_child(_mi(_quad(3.4), _rune({"pattern_tex": TEX_SHOCKWAVE, "procedural_mix": 0.0, "intensity": 1.15, "spin": 0.2, "distort_strength": 0.04}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "FrostRing"))
	r.add_child(_particles({"name": "Frost", "amount": 22, "lifetime": 0.85, "tex": K_STAR_07, "size": 0.24, "shape": "ring", "radius": 1.4, "inner_radius": 0.2, "direction": Vector3.UP, "spread": 55.0, "vel_min": 1.2, "vel_max": 3.4, "gravity": Vector3(0, -1.6, 0), "pos": Vector3(0, 0.3, 0)}))
	_save("ice_spikes", r, "ground", ["ice", "frost", "freeze", "spike"], "Cụm gai băng (đóng băng/làm chậm)")

	# Dãy phiến đá trồi thẳng + mảnh vụn + vệt nứt + bụi đất
	r = _root("earth_plates", {"lifetime": 1.05, "grow_time": 0.12, "start_scale": 1.0, "overshoot": 0.0, "appear_from_progress": true, "fade_start": 0.65})
	var plates: Array = []
	for i in 7:
		var z := -0.75 - i * 0.72
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(-22.0 - _rng.randf() * 24.0)).rotated(Vector3.UP, _rng.randf_range(-0.45, 0.45)).rotated(Vector3.FORWARD, _rng.randf_range(-0.18, 0.18))
		plates.append([_box(Vector3(0.75 + _rng.randf() * 0.42, 0.8 + i * 0.13, 0.22 + _rng.randf() * 0.1)), Transform3D(tilt, Vector3(_rng.randf_range(-0.26, 0.26), 0.34, z)), Color(0.74 + _rng.randf() * 0.18, 0.6, 0.46)])
		plates.append([_rock(0.18 + _rng.randf() * 0.1, 0.28), Transform3D(Basis(), Vector3(_rng.randf_range(-0.65, 0.65), 0.1, z)), Color(0.62, 0.5, 0.38)])
	r.add_child(_mi(_merge(plates), _crystal(Color(0.6, 0.47, 0.35), 2.0, {"use_vertex_color": true, "glow": 0.95, "vein_glow": 1.2}), Transform3D.IDENTITY, "Plates"))
	r.add_child(_mi(_rect_quad(1.6, 5.6, false), _energy({"main_tex": K_SCORCH_02, "intensity": 1.05, "edge_soft": 0.3, "head_fade": 0.18, "scroll_speed": 0.2}), Transform3D(Basis(), Vector3(0, 0.05, -3.0)), "Fissure"))
	r.add_child(_particles({"name": "Dust", "amount": 22, "lifetime": 0.68, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.55, "tint_mix": 0.35, "base_color": Color(0.76, 0.66, 0.54), "size": 0.55, "shape": "box", "extents": Vector3(0.5, 0.15, 2.3), "direction": Vector3.UP, "spread": 50.0, "vel_min": 1.4, "vel_max": 3.4, "gravity": Vector3(0, -3.5, 0), "pos": Vector3(0, 0.2, -2.8)}))
	_save("earth_plates", r, "ground", ["earth", "fissure", "line", "wave"], "Dãy phiến đá trồi theo đường thẳng 5 m")

	# Xoáy hút: quad twirl xoay méo UV + dải khí xoắn mềm + hạt hút vào tâm
	r = _root("vortex", {"lifetime": 0.0, "grow_time": 0.3, "start_scale": 0.32, "overshoot": 0.08, "spin_speed": 4.2, "fade_time": 0.35})
	r.add_child(_mi(_spiral(3.0, 2.5, 0.25, 1.35, 0.36), _energy({"main_tex": TEX_STREAKS, "intensity": 1.2, "core_boost": 0.65, "scroll_speed": 3.8, "edge_soft": 0.45, "head_fade": 0.2, "distort_strength": 0.1}), Transform3D.IDENTITY, "Swirl"))
	r.add_child(_mi(_quad(5.6), _rune({"pattern_tex": K_TWIRL_01, "noise_tex": TEX_FBM, "procedural_mix": 0.0, "spin": 2.4, "intensity": 1.35, "fill": 0.14, "distort_strength": 0.075, "noise_scroll": 0.9}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Floor"))
	r.add_child(_particles({"name": "PullSparks", "amount": 22, "lifetime": 0.7, "one_shot": false, "tex": K_SPARK_01, "size": 0.22, "shape": "ring", "radius": 2.3, "inner_radius": 0.9, "direction": Vector3.UP, "spread": 40.0, "vel_min": 0.3, "vel_max": 1.1, "radial_min": -3.5, "radial_max": -1.8, "tangential": 3.5, "gravity": Vector3(0, 0.6, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("vortex", r, "control", ["vortex", "pull", "gather", "water", "dark", "persistent"], "Xoáy hút quái về tâm")

	# Lốc xoáy: 2 lớp phễu mềm mép (cyl_soft) cuộn ngược chiều + dải gió + xoáy mặt đất + hạt cuộn
	r = _root("tornado", {"lifetime": 0.0, "grow_time": 0.28, "start_scale": 0.35, "overshoot": 0.08, "spin_speed": 8.0, "fade_time": 0.4})
	r.add_child(_mi(_band(0.42, 1.55, 4.1, 28, 4.5), _energy({"main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 2.1, "intensity": 1.1, "core_boost": 0.6, "scroll_dir": Vector2(0.55, -1.0), "scroll_speed": 4.2, "edge_soft": 0.28, "head_fade": 0.01, "distort_strength": 0.12}), Transform3D.IDENTITY, "FunnelInner"))
	r.add_child(_mi(_band(0.68, 2.05, 4.3, 28, -3.2), _energy({"main_tex": TEX_FBM, "noise_tex": TEX_STREAKS, "cyl_soft": 2.4, "intensity": 0.8, "core_boost": 0.45, "scroll_dir": Vector2(-0.45, -1.0), "scroll_speed": 3.2, "edge_soft": 0.34, "head_fade": 0.01, "distort_strength": 0.14}), Transform3D.IDENTITY, "FunnelOuter"))
	r.add_child(_mi(_spiral(3.8, 0.55, 1.85, 4.0, 0.26), _slash_mat({"intensity": 1.15, "core_boost": 0.6, "sweep": 0.0, "distort_strength": 0.1}), Transform3D.IDENTITY, "Streaks"))
	r.add_child(_mi(_quad(4.2), _rune({"pattern_tex": K_TWIRL_02, "procedural_mix": 0.0, "spin": 3.0, "intensity": 1.0, "distort_strength": 0.07}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "BaseSwirl"))
	r.add_child(_particles({"name": "WindSparks", "amount": 26, "lifetime": 0.8, "one_shot": false, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": 1.3, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 25.0, "vel_min": 2.8, "vel_max": 5.5, "tangential": 5.5, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.2, 0)}))
	_save("tornado", r, "control", ["tornado", "wind", "lift", "persistent"], "Lốc xoáy di chuyển được (hất tung liên tục)")

	# Sét đánh thẳng xuống: 2 mặt chéo dùng texture tia sét Kenney + lõi mềm + vết cháy + tia lửa điện
	r = _root("lightning_strike_ground", {"lifetime": 0.5, "grow_time": 0.04, "start_scale": 0.9, "overshoot": 0.1, "fade_start": 0.22})
	for k in 2:
		var rot := Basis(Vector3.UP, deg_to_rad(90.0 * k))
		r.add_child(_mi(_rect_quad(1.6, 9.2, true), _energy({"main_tex": K_SPARK_05 if k == 0 else K_SPARK_06, "noise_tex": TEX_STREAKS, "intensity": 2.6, "core_boost": 1.0, "scroll_dir": Vector2(0, 1), "scroll_speed": 10.0, "edge_soft": 0.12, "head_fade": 0.06, "distort_strength": 0.08}), Transform3D(rot, Vector3(0, 4.6, 0)), "Bolt%d" % k))
	r.add_child(_mi(_band(0.22, 0.14, 9.0, 12), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.8, "intensity": 1.8, "scroll_dir": Vector2(0, 1), "scroll_speed": 12.0, "edge_soft": 0.18, "head_fade": 0.02}), Transform3D.IDENTITY, "PlasmaCore"))
	r.add_child(_mi(_quad(3.0), _rune({"pattern_tex": K_SCORCH_01, "procedural_mix": 0.0, "intensity": 1.75, "distort_strength": 0.05}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Scorch"))
	r.add_child(_particles({"name": "Sparks", "amount": 24, "lifetime": 0.42, "tex": K_SPARK_01, "size": 0.24, "radius": 0.35, "direction": Vector3.UP, "spread": 110.0, "vel_min": 3.5, "vel_max": 8.0, "gravity": Vector3(0, -6.0, 0), "pos": Vector3(0, 0.25, 0)}))
	_save("lightning_strike_ground", r, "ground", ["lightning", "electric", "strike"], "Sét đánh thẳng xuống một điểm (dùng SkillFxKit.lightning để có tia gấp khúc)")

# ---------------------------------------------------------------- 4. phòng thủ

func _defense() -> void:
	var r: Node3D
	# Vòm khiên: fresnel + vân caustic lục giác + trận pháp nền + hạt bảo hộ
	r = _root("shield_dome", {"lifetime": 0.0, "grow_time": 0.22, "start_scale": 0.42, "overshoot": 0.08, "fade_time": 0.32})
	r.add_child(_mi(_sphere(2.0, 24, 12, true), _energy({"main_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "use_fresnel": true, "rim_power": 2.4, "intensity": 1.4, "scroll_dir": Vector2(0.2, 0.5), "scroll_speed": 1.2, "uv_scale": Vector2(3.0, 2.0), "edge_soft": 0.04, "head_fade": 0.01}), Transform3D.IDENTITY, "Dome"))
	r.add_child(_mi(_quad(4.5), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 6, "procedural_mix": 0.35, "intensity": 1.3}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
	r.add_child(_particles({"name": "Motes", "amount": 16, "lifetime": 1.1, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "ring", "radius": 1.9, "inner_radius": 1.5, "direction": Vector3.UP, "spread": 20.0, "vel_min": 0.5, "vel_max": 1.4, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.2, 0)}))
	_save("shield_dome", r, "defense", ["shield", "dome", "barrier", "party", "persistent"], "Vòm khiên bán kính 2 m bảo vệ đồng đội")

	# Tường chắn cong: vân năng lượng voronoi cuộn + mép mềm + hạt tia
	r = _root("barrier_wall", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.5, "overshoot": 0.08, "fade_time": 0.3})
	r.add_child(_mi(_crescent_wall(100.0, 3.0, 2.6), _energy({"main_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "intensity": 1.5, "uv_scale": Vector2(3.0, 1.8), "scroll_dir": Vector2(0.0, -1.0), "scroll_speed": 1.6, "edge_soft": 0.28, "head_fade": 0.18, "distort_strength": 0.05}), Transform3D(Basis(), Vector3(0, 0, 2.2)), "Wall"))
	r.add_child(_particles({"name": "Motes", "amount": 16, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "box", "extents": Vector3(2.0, 1.0, 0.3), "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.5, "vel_max": 1.5, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.2, -0.7)}))
	_save("barrier_wall", r, "defense", ["wall", "block", "barrier", "persistent"], "Tường chắn cong phía trước 100°")

	# Ấn đỡ đòn lục giác + loé tâm + tia lửa phản đòn
	r = _root("parry_glyph", {"lifetime": 0.36, "grow_time": 0.06, "start_scale": 0.48, "end_scale": 1.15, "overshoot": 0.15, "fade_start": 0.4})
	r.add_child(_mi(_quad(2.0, true), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 6, "procedural_mix": 0.4, "intensity": 2.1, "spin": 2.6}), Transform3D(Basis(), Vector3(0, 1.1, -0.7)), "Glyph"))
	r.add_child(_mi(_quad(1.6, true), _halo_mat(K_STAR_08, 1.7), Transform3D(Basis(), Vector3(0, 1.1, -0.72)), "Flash"))
	r.add_child(_particles({"name": "Sparks", "amount": 18, "lifetime": 0.32, "tex": K_SPARK_01, "size": 0.22, "radius": 0.3, "direction": Vector3(0, 0.2, -1), "spread": 120.0, "vel_min": 2.5, "vel_max": 6.0, "pos": Vector3(0, 1.1, -0.7)}))
	_save("parry_glyph", r, "defense", ["parry", "counter", "block", "guard"], "Ấn đỡ đòn lục giác dựng trước mặt")

	# Tư thế thủ: màn năng lượng mềm + trận pháp đất + hạt bảo hộ
	r = _root("guard_stance_aura", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.6, "overshoot": 0.08, "fade_time": 0.28})
	r.add_child(_mi(_band(1.0, 0.92, 2.2, 12), _energy({"main_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "cyl_soft": 1.8, "intensity": 1.1, "uv_scale": Vector2(2.5, 1.5), "scroll_dir": Vector2(0.0, -1.0), "scroll_speed": 1.0, "edge_soft": 0.32, "head_fade": 0.01}), Transform3D.IDENTITY, "Hex"))
	r.add_child(_mi(_quad(2.7), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 6, "procedural_mix": 0.35, "intensity": 1.4, "spin": 0.2}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
	r.add_child(_particles({"name": "Motes", "amount": 14, "lifetime": 1.0, "one_shot": false, "tex": K_STAR_07, "size": 0.18, "shape": "ring", "radius": 1.0, "inner_radius": 0.7, "direction": Vector3.UP, "spread": 18.0, "vel_min": 0.6, "vel_max": 1.4, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.2, 0)}))
	_save("guard_stance_aura", r, "stance", ["stance", "guard", "tank", "persistent"], "Tư thế thủ: lăng trụ lục giác quanh người")

	# Cột totem gỗ có vân + ngọc phát sáng billboard + vùng tác dụng + hạt linh hồn
	r = _root("totem_ward", {"lifetime": 0.0, "grow_time": 0.25, "start_scale": 1.0, "overshoot": 0.0, "appear_from_progress": true, "fade_time": 0.4})
	var totem := _merge([
		[_cyl(0.34, 0.5, 8, 0.29), Transform3D(Basis(), Vector3(0, 0.25, 0)), Color(0.55, 0.38, 0.24)],
		[_cyl(0.28, 0.55, 8, 0.30), Transform3D(Basis(), Vector3(0, 0.78, 0)), Color(0.7, 0.5, 0.3)],
		[_cyl(0.31, 0.5, 8, 0.26), Transform3D(Basis(), Vector3(0, 1.3, 0)), Color(0.62, 0.42, 0.26)],
		[_box(Vector3(1.18, 0.13, 0.2)), Transform3D(Basis(Vector3.FORWARD, 0.05), Vector3(0, 1.25, 0)), Color(0.5, 0.33, 0.2)],
		[_box(Vector3(0.12, 0.12, 0.06)), Transform3D(Basis(), Vector3(-0.11, 0.85, -0.28)), Color(0.15, 0.1, 0.08)],
		[_box(Vector3(0.12, 0.12, 0.06)), Transform3D(Basis(), Vector3(0.11, 0.85, -0.28)), Color(0.15, 0.1, 0.08)],
		[_cone(0.38, 0.48, 8), Transform3D(Basis(), Vector3(0, 1.78, 0)), Color(0.45, 0.3, 0.18)],
	])
	r.add_child(_mi(totem, _crystal(Color(1, 1, 1), 2.1, {"detail_tex": TEX_FBM, "use_vertex_color": true, "glow": 1.1, "vein_glow": 1.0}), Transform3D.IDENTITY, "Totem"))
	r.add_child(_mi(_sphere(0.15, 10, 6), _energy({"main_tex": TEX_FBM, "intensity": 2.4, "edge_soft": 0.01, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 2.15, 0)), "Gem"))
	r.add_child(_mi(_quad(0.85, true), _halo_mat(TEX_SOFT_GLOW, 1.5), Transform3D(Basis(), Vector3(0, 2.15, 0)), "GemHalo"))
	r.add_child(_mi(_quad(4.0), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 4, "procedural_mix": 0.25, "intensity": 1.1, "fill": 0.16}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Area"))
	r.add_child(_particles({"name": "Motes", "amount": 16, "lifetime": 1.1, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "ring", "radius": 1.5, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 20.0, "vel_min": 0.5, "vel_max": 1.4, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.3, 0)}))
	_save("totem_ward", r, "summon", ["totem", "ward", "heal", "buff", "taunt", "persistent"], "Cột totem gỗ có ngọc + vùng tác dụng")

	# Bẫy hàm sắt
	r = _root("trap_jaws", {"lifetime": 0.0, "grow_time": 0.15, "start_scale": 0.55, "overshoot": 0.1, "fade_time": 0.25})
	var jaws: Array = [[_torus(0.4, 0.5, 20, 5), Transform3D(Basis(), Vector3(0, 0.05, 0)), Color(0.45, 0.45, 0.52)]]
	for i in 12:
		var a := TAU * i / 12.0
		jaws.append([_cone(0.06, 0.26, 4), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), deg_to_rad(-35.0)), Vector3(cos(a) * 0.45, 0.14, sin(a) * 0.45)), Color(0.82, 0.82, 0.88)])
	r.add_child(_mi(_merge(jaws), _crystal(Color(1, 1, 1), 1.0, {"use_vertex_color": true, "glow": 1.2, "vein_glow": 0.7}), Transform3D.IDENTITY, "Jaws"))
	r.add_child(_mi(_quad(1.8), _rune({"pattern_tex": TEX_RUNE_ARCANE, "sides": 3, "procedural_mix": 0.25, "intensity": 0.95}), Transform3D(Basis(), Vector3(0, 0.03, 0)), "Hint"))
	r.add_child(_particles({"name": "Glint", "amount": 10, "lifetime": 0.75, "one_shot": false, "tex": K_SPARK_01, "size": 0.16, "shape": "ring", "radius": 0.5, "inner_radius": 0.2, "direction": Vector3.UP, "spread": 35.0, "vel_min": 0.3, "vel_max": 0.9, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.15, 0)}))
	_save("trap_jaws", r, "trap", ["trap", "root", "snare", "persistent"], "Bẫy hàm sắt (giữ chân)")

	# Bẫy phù văn tam giác
	r = _root("trap_rune", {"lifetime": 0.0, "grow_time": 0.18, "start_scale": 0.5, "overshoot": 0.1, "fade_time": 0.25, "spin_speed": 0.5})
	r.add_child(_mi(_quad(2.0), _rune({"pattern_tex": K_MAGIC_03, "sides": 3, "glyphs": 9.0, "procedural_mix": 0.35, "intensity": 1.55}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Rune"))
	r.add_child(_mi(_cone(0.18, 0.38, 4), _crystal(Color(0.9, 0.92, 1.0), 1.0, {"glow": 2.2, "vein_glow": 1.4}), Transform3D(Basis(), Vector3(0, 0.24, 0)), "Core"))
	r.add_child(_particles({"name": "Sparks", "amount": 12, "lifetime": 0.85, "one_shot": false, "tex": K_STAR_07, "size": 0.18, "radius": 0.55, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.4, "vel_max": 1.1, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.15, 0)}))
	_save("trap_rune", r, "trap", ["trap", "mine", "explode", "persistent"], "Bẫy phù văn tam giác (nổ khi giẫm)")

func _crescent_wall(arc_deg: float, radius: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	var half := deg_to_rad(arc_deg) * 0.5
	for i in seg:
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var a0 := -half + u0 * half * 2.0
		var a1 := -half + u1 * half * 2.0
		var p0 := Vector3(sin(a0), 0, -cos(a0)) * radius
		var p1 := Vector3(sin(a1), 0, -cos(a1)) * radius
		var verts := [[p0, Vector2(u0, 0)], [p1, Vector2(u1, 0)], [p0 + Vector3.UP * height, Vector2(u0, 1)], [p1 + Vector3.UP * height, Vector2(u1, 1)]]
		for idx: int in [0, 1, 2, 1, 3, 2]:
			st.set_normal(-p0.normalized())
			st.set_uv(verts[idx][1])
			st.add_vertex(verts[idx][0])
	return st.commit()

# ---------------------------------------------------------------- 5. triệu hồi linh thể

func _summons() -> void:
	var r: Node3D
	# Tinh linh nhỏ lơ lửng: lõi + quầng sáng billboard + đuôi lửa mềm + hạt sao
	r = _root("summon_wisp", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.25, "overshoot": 0.12, "bob_amplitude": 0.15, "fade_time": 0.3})
	r.add_child(_mi(_sphere(0.20, 12, 8), _energy({"main_tex": TEX_FBM, "use_fresnel": true, "intensity": 2.2, "edge_soft": 0.01, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 1.6, 0)), "Body"))
	r.add_child(_mi(_quad(0.9, true), _halo_mat(TEX_SOFT_GLOW, 1.6), Transform3D(Basis(), Vector3(0, 1.6, 0)), "Halo"))
	r.add_child(_mi(_band(0.22, 0.0, 0.78, 12), _energy({"main_tex": TEX_FLAME_WISP, "cyl_soft": 1.6, "intensity": 1.45, "scroll_dir": Vector2(0, 1), "scroll_speed": 3.0, "edge_soft": 0.25, "head_fade": 0.04}), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.55, 0)), "Tail"))
	r.add_child(_particles({"name": "Motes", "amount": 16, "lifetime": 0.65, "one_shot": false, "local_coords": false, "tex": K_STAR_07, "size": 0.18, "radius": 0.22, "direction": Vector3.UP, "spread": 90.0, "vel_min": 0.3, "vel_max": 0.9, "gravity": Vector3(0, 0.25, 0), "pos": Vector3(0, 1.55, 0)}))
	_save("summon_wisp", r, "summon", ["wisp", "spirit", "familiar", "heal", "persistent"], "Tinh linh nhỏ lơ lửng (đồng hành bắn phép/hồi máu)")

	# Người đá triệu hồi: đá nứt mạch phát sáng + lõi ngực billboard + bụi/tàn lửa
	r = _root("summon_golem_core", {"lifetime": 0.0, "grow_time": 0.35, "start_scale": 1.0, "overshoot": 0.0, "appear_from_progress": true, "fade_time": 0.4})
	var golem := _merge([
		[_rock(0.56, 0.18), Transform3D(Basis(), Vector3(0, 1.1, 0)), Color(0.7, 0.62, 0.55)],
		[_rock(0.31, 0.22), Transform3D(Basis(), Vector3(0, 1.85, 0)), Color(0.65, 0.58, 0.5)],
		[_rock(0.27, 0.22), Transform3D(Basis(), Vector3(-0.76, 1.2, 0)), Color(0.6, 0.55, 0.5)],
		[_rock(0.27, 0.22), Transform3D(Basis(), Vector3(0.76, 1.2, 0)), Color(0.6, 0.55, 0.5)],
		[_rock(0.25, 0.22), Transform3D(Basis(), Vector3(-0.3, 0.35, 0)), Color(0.55, 0.5, 0.45)],
		[_rock(0.25, 0.22), Transform3D(Basis(), Vector3(0.3, 0.35, 0)), Color(0.55, 0.5, 0.45)],
	])
	r.add_child(_mi(golem, _crystal(Color(1, 1, 1), 2.3, {"use_vertex_color": true, "glow": 1.5, "vein_glow": 1.6}), Transform3D.IDENTITY, "Body"))
	r.add_child(_mi(_quad(0.75, true), _halo_mat(TEX_SOFT_GLOW, 1.8), Transform3D(Basis(), Vector3(0, 1.15, -0.5)), "Core"))
	r.add_child(_particles({"name": "Dust", "amount": 18, "lifetime": 0.9, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.45, "size": 0.45, "shape": "ring", "radius": 0.85, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 30.0, "vel_min": 0.4, "vel_max": 1.2, "gravity": Vector3(0, 0.2, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("summon_golem_core", r, "summon", ["golem", "earth", "summon", "taunt", "persistent"], "Người đá triệu hồi (khiêu khích/chịu đòn)")

# ---------------------------------------------------------------- 6. vùng duy trì & aura (nền méo UV + viền khói mềm + hạt bay lên)

func _zones_auras() -> void:
	var r: Node3D
	# [sides, tags, desc, scroll, floor_tex, p_tex, p_alpha, p_size]
	var zones := {
		"zone_poison": [5, ["poison", "dot", "wood", "dark"], "Vùng độc sủi bọt", 0.7, K_TWIRL_01, K_SMOKE_04, true, 0.55],
		"zone_fire": [6, ["fire", "burn", "dot"], "Vùng lửa cháy", 1.8, K_SCORCH_01, K_FLAME_01, false, 0.52],
		"zone_frost": [6, ["frost", "slow", "water"], "Vùng băng giá làm chậm", 0.5, TEX_RUNE_ARCANE, K_STAR_07, false, 0.24],
		"zone_holy": [8, ["holy", "heal", "light", "regen"], "Vùng thánh quang hồi máu", 0.8, TEX_RUNE_ARCANE, TEX_SOFT_GLOW, false, 0.28],
		"zone_shadow": [3, ["dark", "curse", "weaken"], "Vùng bóng tối suy yếu", 1.1, K_TWIRL_02, K_SMOKE_07, true, 0.62],
		"zone_storm": [4, ["electric", "lightning", "stun"], "Vùng tĩnh điện chập chờn", 2.8, TEX_SHOCKWAVE, K_SPARK_01, false, 0.28],
	}
	for id: String in zones:
		var z: Array = zones[id]
		r = _root(id, {"lifetime": 0.0, "grow_time": 0.28, "start_scale": 0.35, "overshoot": 0.06, "fade_time": 0.4})
		r.add_child(_mi(_quad(5.4), _rune({"pattern_tex": z[4], "noise_tex": TEX_FBM, "sides": z[0], "procedural_mix": 0.22, "intensity": 1.25, "fill": 0.20, "spin": 0.22, "distort_strength": 0.055, "noise_scroll": 0.45}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
		# Màn khí rìa mềm hoàn toàn (cyl_soft cao -> không lộ vành trụ cứng)
		r.add_child(_mi(_band(2.35, 2.55, 0.82, 32), _energy({"main_tex": TEX_FLAME_WISP if id == "zone_fire" else TEX_FBM, "noise_tex": TEX_STREAKS, "cyl_soft": 2.1, "intensity": 0.85, "scroll_dir": Vector2(0.25, -1.0), "scroll_speed": float(z[3]), "edge_soft": 0.44, "head_fade": 0.01, "distort_strength": 0.1}), Transform3D.IDENTITY, "EdgeMist"))
		if id == "zone_frost":
			var ice: Array = []
			for i in 10:
				var a := TAU * i / 10.0 + _rng.randf_range(-0.15, 0.15)
				var h := 0.38 + _rng.randf() * 0.32
				ice.append([_cone(0.11 + _rng.randf() * 0.05, h, 4), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).rotated(Vector3.RIGHT, _rng.randf_range(-0.22, 0.22)), Vector3(cos(a) * 2.15, h * 0.44, sin(a) * 2.15))])
			r.add_child(_mi(_merge(ice), _crystal(Color(0.75, 0.92, 1.0), 0.8, {"glow": 2.0, "vein_glow": 1.3}), Transform3D.IDENTITY, "Ice"))
		r.add_child(_particles({
			"name": "ZoneParticles", "amount": 24, "lifetime": 1.15, "one_shot": false,
			"tex": z[5], "alpha_blend": bool(z[6]), "opacity": 0.52, "tint_mix": 0.65,
			"size": float(z[7]), "shape": "ring", "radius": 2.25, "inner_radius": 0.25,
			"direction": Vector3.UP, "spread": 28.0, "vel_min": 0.55, "vel_max": 1.65,
			"gravity": Vector3(0, 0.25, 0), "pos": Vector3(0, 0.15, 0),
		}))
		_save(id, r, "zone", z[1] + ["zone", "persistent"], z[2] + " bán kính 2.4 m")

	# [tags, desc, radius, height, spin, main_tex, p_tex, p_alpha]
	var auras := {
		"aura_flame": [["stance", "rage", "fire", "berserk"], "Hào quang lửa (cuồng nộ)", 0.95, 2.5, 0.0, TEX_FLAME_WISP, K_FLAME_01, false],
		"aura_wind": [["stance", "speed", "wind", "evasion"], "Hào quang gió xoáy (tốc độ)", 0.88, 2.1, 3.0, TEX_STREAKS, K_SPARK_01, false],
		"aura_holy": [["buff", "holy", "light", "ascend"], "Hào quang thánh (thăng cấp/chuyển chức)", 1.05, 3.0, 0.0, TEX_STREAKS, K_STAR_07, false],
		"aura_shadow": [["stance", "stealth", "dark", "assassin"], "Hào quang bóng tối (ẩn thân)", 0.82, 2.2, -1.5, TEX_FBM, K_SMOKE_07, true],
	}
	for id: String in auras:
		var a: Array = auras[id]
		r = _root(id, {"lifetime": 0.0, "grow_time": 0.28, "start_scale": 0.58, "overshoot": 0.08, "fade_time": 0.35, "spin_speed": float(a[4])})
		r.add_child(_mi(_band(float(a[2]), float(a[2]) * 0.65, float(a[3]), 24, 1.8 if id == "aura_wind" else 0.6), _energy({"main_tex": a[5], "noise_tex": TEX_FBM, "cyl_soft": 2.0, "intensity": 1.05, "scroll_dir": Vector2(0.2, -1.0), "scroll_speed": 2.4, "edge_soft": 0.38, "head_fade": 0.01, "distort_strength": 0.1}), Transform3D.IDENTITY, "Body"))
		r.add_child(_mi(_quad(float(a[2]) * 2.9), _rune({"pattern_tex": TEX_SHOCKWAVE if id != "aura_wind" else K_TWIRL_01, "procedural_mix": 0.0, "intensity": 1.0, "spin": 0.6, "distort_strength": 0.05}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Floor"))
		if id == "aura_wind":
			r.add_child(_mi(_spiral(2.5, 0.95, 0.65, 2.2, 0.16), _slash_mat({"intensity": 1.35, "sweep": 0.0}), Transform3D.IDENTITY, "Streak"))
		r.add_child(_particles({
			"name": "AuraParticles", "amount": 20, "lifetime": 0.9, "one_shot": false,
			"tex": a[6], "alpha_blend": bool(a[7]), "opacity": 0.5, "tint_mix": 0.7,
			"size": 0.34 if id != "aura_holy" else 0.24, "shape": "ring", "radius": float(a[2]), "inner_radius": float(a[2]) * 0.45,
			"direction": Vector3.UP, "spread": 22.0, "vel_min": 1.0, "vel_max": 2.4,
			"tangential": 2.5 if id == "aura_wind" else 0.0, "gravity": Vector3(0, 0.3, 0), "pos": Vector3(0, 0.18, 0),
		}))
		_save(id, r, "stance", a[0] + ["aura", "persistent"], a[1])

	# Đoá hoa ánh sáng hồi máu
	r = _root("heal_bloom", {"lifetime": 1.15, "grow_time": 0.28, "start_scale": 0.22, "overshoot": 0.1, "fade_start": 0.55, "rise_speed": 0.45, "spin_speed": 1.1})
	var petals: Array = []
	for i in 8:
		var ang := TAU * i / 8.0
		var b := Basis(Vector3.UP, -ang) * Basis(Vector3.RIGHT, deg_to_rad(-55.0))
		petals.append([_sphere(0.35, 8, 5), Transform3D(b.scaled(Vector3(0.45, 0.08, 1.0)), Vector3(cos(ang) * 0.42, 0.2, sin(ang) * 0.42))])
	r.add_child(_mi(_merge(petals, false), _energy({"main_tex": TEX_FBM, "use_fresnel": true, "rim_power": 1.8, "intensity": 1.55, "edge_soft": 0.04, "head_fade": 0.01}), Transform3D.IDENTITY, "Petals"))
	r.add_child(_mi(_quad(2.4), _rune({"pattern_tex": K_MAGIC_05, "procedural_mix": 0.15, "intensity": 1.45, "spin": 0.6}), Transform3D(Basis(), Vector3(0, 0.08, 0)), "Ring"))
	r.add_child(_particles({"name": "HealMotes", "amount": 22, "lifetime": 0.9, "tex": K_STAR_07, "size": 0.24, "shape": "ring", "radius": 0.95, "inner_radius": 0.2, "direction": Vector3.UP, "spread": 30.0, "vel_min": 0.9, "vel_max": 2.2, "gravity": Vector3(0, 0.4, 0), "pos": Vector3(0, 0.2, 0)}))
	_save("heal_bloom", r, "buff", ["heal", "bloom", "wood", "regen"], "Đoá hoa ánh sáng nở dưới chân (hồi máu)")

	# 3 vòng sáng bay lên (dùng quad texture shockwave_ring thay cho dải phẳng) + hạt sao bay lên
	r = _root("buff_rise", {"lifetime": 0.92, "grow_time": 0.1, "start_scale": 0.72, "overshoot": 0.08, "fade_start": 0.5, "rise_speed": 1.55})
	for i in 3:
		r.add_child(_mi(_quad(2.0 - i * 0.26), _rune({"pattern_tex": TEX_SHOCKWAVE, "procedural_mix": 0.0, "intensity": 1.4, "spin": 1.2 if i % 2 == 0 else -1.2, "distort_strength": 0.04}), Transform3D(Basis(), Vector3(0, i * 0.42, 0)), "Ring%d" % i))
	r.add_child(_particles({"name": "BuffMotes", "amount": 20, "lifetime": 0.85, "tex": K_STAR_07, "size": 0.22, "shape": "ring", "radius": 0.9, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 20.0, "vel_min": 1.5, "vel_max": 3.0, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.2, 0)}))
	_save("buff_rise", r, "buff", ["buff", "empower", "level_up"], "3 vòng sáng bay lên (cường hoá)")

	# Ấn đánh dấu trên đầu mục tiêu
	r = _root("mark_glyph", {"lifetime": 0.0, "grow_time": 0.15, "start_scale": 0.35, "overshoot": 0.12, "billboard": true, "bob_amplitude": 0.05, "fade_time": 0.2})
	r.add_child(_mi(_quad(0.82, true), _rune({"pattern_tex": K_MAGIC_05, "sides": 3, "glyphs": 3.0, "procedural_mix": 0.3, "intensity": 1.9, "spin": 1.5, "fill": 0.2}), Transform3D.IDENTITY, "Glyph"))
	r.add_child(_mi(_quad(0.95, true), _halo_mat(TEX_SOFT_GLOW, 0.95), Transform3D(Basis(), Vector3(0, 0, 0.02)), "Glow"))
	_save("mark_glyph", r, "status", ["mark", "brand", "debuff", "element_mark", "persistent"], "Ấn đánh dấu lơ lửng trên đầu mục tiêu (luôn quay về camera)")

	# Dây năng lượng liên kết: lõi sáng mềm + vỏ plasma cuộn + hạt chạy dọc dây
	r = _root("chain_beam_link", {"lifetime": 0.0, "grow_time": 0.05, "start_scale": 0.8, "overshoot": 0.05, "fade_time": 0.16})
	r.add_child(_mi(_band(0.10, 0.10, 1.0, 10), _energy({"main_tex": TEX_STREAKS, "cyl_soft": 1.6, "intensity": 1.9, "scroll_dir": Vector2(0, 1), "scroll_speed": 6.5, "edge_soft": 0.12, "head_fade": 0.02, "distort_strength": 0.08}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3.ZERO), "OuterBeam"))
	r.add_child(_mi(_band(0.04, 0.04, 1.0, 8), _energy({"main_tex": TEX_FBM, "cyl_soft": 1.2, "intensity": 2.4, "core_boost": 1.0, "scroll_dir": Vector2(0, 1), "scroll_speed": 9.0, "edge_soft": 0.08, "head_fade": 0.02}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3.ZERO), "CoreBeam"))
	r.add_child(_particles({"name": "LinkSparks", "amount": 14, "lifetime": 0.4, "one_shot": false, "tex": K_SPARK_01, "size": 0.16, "shape": "box", "extents": Vector3(0.06, 0.06, 0.45), "direction": Vector3(0, 0, -1), "spread": 20.0, "vel_min": 1.2, "vel_max": 2.4, "gravity": Vector3.ZERO, "pos": Vector3(0, 0, -0.5)}))
	_save("chain_beam_link", r, "link", ["link", "tether", "drain", "chain", "persistent"], "Dây năng lượng dài 1 m theo -Z (scale.z = khoảng cách) — hút máu, liên kết")
