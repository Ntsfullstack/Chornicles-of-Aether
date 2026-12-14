extends RefCounted

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const CASCADE_SHADER := preload("res://world/shared/r1_cascade.gdshader")

const BUTTRESS_PATH := "res://assets/custom/environment/river/buttress.glb"
const HERO_CLIFF := "res://assets/custom/environment/river/hero_cliff.glb"
const CRAG_TREE_PATH := "res://assets/custom/environment/river/crag_tree.glb"
const DEFAULT_BOUNDS := Rect2(-80.0, -195.0, 160.0, 160.0)
const CASCADE_X := -7.4
const BANK_OFFSET_Z := 4.0
const ROCK_FADE := 68.0
const WATER_FADE := 64.0
const ROCK_TINT := Color("#D3C2A6")
const UPSLOPE_COOL_TINT := Color(0.76, 0.86, 1.0)
const TRUNK_NUDGES := [
	Vector2.ZERO,
	Vector2(0.45, -0.55),
	Vector2(-0.55, -0.60),
	Vector2(0.65, 0.35),
	Vector2(-0.75, 0.25),
]
const UPSLOPE_NUDGES := [
	Vector2.ZERO,
	Vector2(-0.8, -0.6),
	Vector2(0.7, -0.8),
	Vector2(-1.4, -0.9),
	Vector2(0.9, -1.5),
	Vector2(-1.8, 0.3),
	Vector2(-0.6, -2.0),
	Vector2(1.4, -0.4),
	Vector2(-2.2, -1.4),
]


static func build(parent: Node3D) -> void:
	if parent == null:
		return
	var existing := parent.get_node_or_null("R1Cascade")
	if existing != null:
		parent.remove_child(existing)
		existing.queue_free()

	var bounds := _resolve_bounds(parent)
	var hmap := _load_heightmap()
	var trunks := _collect_nearby_trunks(parent, bounds, hmap)
	var avoid := _collect_avoidance(parent)

	var sz := Layout.stream_z(CASCADE_X)
	var shore_z := _find_north_shore_z(hmap, bounds, CASCADE_X)
	var plunge_z := _find_plunge_z(hmap, bounds, CASCADE_X, shore_z, sz)
	# Keep rock crest anchored near z = stream_z(x) - 4.0 while maintaining a graceful arc into open water.
	var ref_crest_z := minf(shore_z - 1.05, sz - BANK_OFFSET_Z)
	var crest_z := clampf(ref_crest_z, plunge_z - 2.35, plunge_z - 1.45)

	var root := Node3D.new()
	root.name = "R1Cascade"

	var crest_top_y := Layout.WATER_Y + 4.35
	var rock_result := _build_buttress_cluster(hmap, bounds, trunks, avoid, CASCADE_X, crest_z, shore_z, crest_top_y)
	var rock_node: MultiMeshInstance3D = rock_result.get("node")
	if rock_node != null:
		root.add_child(rock_node)
		crest_top_y = float(rock_result.get("crest_y", crest_top_y))

	var crown_node := _build_crown_trees(rock_result.get("upslope_peaks", []))
	if crown_node != null:
		root.add_child(crown_node)

	var water_node := _build_cascade_water(hmap, bounds, CASCADE_X, crest_z, plunge_z, crest_top_y)
	if water_node != null:
		root.add_child(water_node)

	if root.get_child_count() > 0:
		parent.add_child(root)
	else:
		root.free()


static func _resolve_bounds(parent: Node3D) -> Rect2:
	var b: Variant = parent.get("_bounds")
	if b is Rect2 and (b as Rect2).has_area():
		return b as Rect2
	return DEFAULT_BOUNDS


static func _load_heightmap() -> Image:
	var hpath := Layout.DIR + "heightmap.png"
	if not ResourceLoader.exists(hpath):
		return null
	var htex := load(hpath) as Texture2D
	return htex.get_image() if htex != null else null


static func _terrain_y(hmap: Image, bounds: Rect2, wx: float, wz: float, fallback: float = 0.85) -> float:
	if hmap == null:
		return fallback
	return Layout.baked_height(hmap, Vector2(wx, wz) - bounds.position)


static func _find_north_shore_z(hmap: Image, bounds: Rect2, wx: float) -> float:
	var sz := Layout.stream_z(wx)
	if hmap == null:
		return sz - 3.45
	var prev_d := 0.5
	var prev_h := _terrain_y(hmap, bounds, wx, sz - prev_d, Layout.WATER_Y - 0.5)
	for step: int in range(3, 33):
		var d := float(step) * 0.25
		var h := _terrain_y(hmap, bounds, wx, sz - d, Layout.WATER_Y + 0.4)
		if h >= Layout.WATER_Y:
			var span := maxf(h - prev_h, 0.001)
			var t := clampf((Layout.WATER_Y - prev_h) / span, 0.0, 1.0)
			return sz - lerpf(prev_d, d, t)
		prev_d = d
		prev_h = h
	return sz - 3.6


static func _find_plunge_z(hmap: Image, bounds: Rect2, wx: float, shore_z: float, sz: float) -> float:
	var z := shore_z + 0.58
	if hmap == null:
		return minf(z, sz + 0.2)
	for _i: int in 12:
		if _terrain_y(hmap, bounds, wx, z, Layout.WATER_Y - 0.3) < Layout.WATER_Y - 0.05:
			return z
		z += 0.24
		if z >= sz + 0.25:
			break
	return minf(z, sz + 0.25)


static func _collect_nearby_trunks(parent: Node3D, bounds: Rect2, hmap: Image) -> Array[Vector2]:
	var trunks: Array[Vector2] = []
	# Known R1RiverGarden north-bank trees along the western ridge.
	for gtree: Vector2 in [Vector2(-11.4, 2.7), Vector2(-15.0, 2.4), Vector2(-18.6, 3.2)]:
		trunks.append(Vector2(gtree.x, _find_north_shore_z(hmap, bounds, gtree.x) - gtree.y))

	var sc_var: Variant = parent.get("_scatter")
	var scatter: Dictionary = sc_var if sc_var is Dictionary else {}
	if scatter.is_empty():
		return trunks
	var cs_var: Variant = parent.get("_chunk_size")
	var chunk_size: int = int(cs_var) if cs_var is int and int(cs_var) > 0 else 32
	var area := Rect2(-24.0, -134.0, 22.0, 28.0)
	var min_c := Vector2i(((area.position - bounds.position) / float(chunk_size)).floor())
	var max_c := Vector2i(((area.end - bounds.position) / float(chunk_size)).floor())
	for cz: int in range(min_c.y, max_c.y + 1):
		for cx: int in range(min_c.x, max_c.x + 1):
			var plants: Dictionary = scatter.get(Scatter.key(Vector2i(cx, cz)), {})
			if plants.is_empty():
				continue
			var org := bounds.position + Vector2(cx * chunk_size, cz * chunk_size)
			for sp: Dictionary in Scatter.SPECIES:
				if float(sp.get("trunk", 0.0)) <= 0.0:
					continue
				for pt: Array in plants.get(str(sp.id), []):
					var pos := Vector2(org.x + float(pt[0]), org.y + float(pt[2]))
					if area.has_point(pos):
						trunks.append(pos)
	return trunks


static func _collect_avoidance(parent: Node3D) -> Dictionary:
	var road: Array = []
	var pois: Array = []
	var w_var: Variant = parent.get("_world")
	var world := w_var as WorldData
	if world == null:
		return {"road": road, "pois": pois}
	var trail := world.trail(Layout.ID)
	for i: int in trail.size() - 1:
		var a := world.poi_position(trail[i])
		var b := world.poi_position(trail[i + 1])
		if a.is_finite() and b.is_finite():
			road.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	for poi: Dictionary in world.region_pois(Layout.ID):
		var id := str(poi.get("id", ""))
		if id in ["forest_bridge", "bridge_south", "bridge_north"]:
			continue
		var p: Array = poi.get("pos", [])
		if p.size() >= 3:
			var r := maxf(float(poi.get("clearing", 0.0)) * 0.85, maxf(float(poi.get("radius", 0.0)) + 2.5, 4.0))
			pois.append(Vector3(float(p[0]), float(p[2]), r))
	return {"road": road, "pois": pois}


static func _clear_of_obstacles(p: Vector2, trunks: Array[Vector2], avoid: Dictionary,
		min_trunk_r: float, check_world: bool) -> bool:
	# Never intrude near bridge/north road corridor (x > -4.6).
	if p.x > -4.6:
		return false
	for t: Vector2 in trunks:
		if p.distance_to(t) < min_trunk_r:
			return false
	if check_world:
		for seg: Array in avoid.get("road", []):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < 4.8:
				return false
		for b: Vector3 in avoid.get("pois", []):
			if p.distance_to(Vector2(b.x, b.y)) < b.z:
				return false
	return true


static func _build_buttress_cluster(hmap: Image, bounds: Rect2, trunks: Array[Vector2], avoid: Dictionary,
		cx: float, crest_z: float, shore_z: float, target_crest_y: float) -> Dictionary:
	var cliff_path := HERO_CLIFF if ResourceLoader.exists(HERO_CLIFF) else BUTTRESS_PATH
	if not ResourceLoader.exists(cliff_path):
		return {}
	var scene := load(cliff_path) as PackedScene
	if scene == null:
		return {}
	var inst := scene.instantiate()
	var found := inst.find_children("*", "MeshInstance3D", true, false)
	var src := inst as MeshInstance3D if inst is MeshInstance3D else (found.front() as MeshInstance3D if not found.is_empty() else null)
	if src == null or src.mesh == null:
		inst.free()
		return {}

	var local := Transform3D.IDENTITY
	var cur: Node = src
	while cur != null and cur != inst:
		if cur is Node3D:
			local = (cur as Node3D).transform * local
		cur = cur.get_parent()

	var mesh := src.mesh.duplicate() as Mesh
	for s: int in mesh.get_surface_count():
		var orig := src.get_active_material(s) as StandardMaterial3D
		var mat := ShaderMaterial.new()
		mat.shader = VEGETATION
		mat.set_shader_parameter("use_vertex_color", true)
		mat.set_shader_parameter("sun_wrap", 0.35)
		mat.set_shader_parameter("fade_distance", ROCK_FADE)
		mat.set_shader_parameter("occlude", false)
		mat.set_shader_parameter("wind", 0.0)
		mat.set_shader_parameter("color", (orig.albedo_color if orig != null else Color.WHITE) * ROCK_TINT)
		if orig != null and orig.albedo_texture != null:
			mat.set_shader_parameter("textured", true)
			mat.set_shader_parameter("albedo", orig.albedo_texture)
			mat.set_shader_parameter("alpha_cutout", orig.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
		mesh.surface_set_material(s, mat)
	inst.free()

	var raw_aabb := local * mesh.get_aabb()
	var raw_h := maxf(raw_aabb.size.y, 1.0)
	var raw_min_y := raw_aabb.position.y
	var raw_max_y := raw_aabb.end.y
	var raw_half_z := maxf(raw_aabb.size.z * 0.5, 0.8)
	var peak_local := _compute_buttress_peak_anchor(mesh, local, raw_aabb)

	# Align slightly with north-bank stream slope while keeping waterfall facing +Z.
	var bank_yaw := -atan2(0.26 + 0.186 * cos(cx * 0.093), 1.0) * 0.45
	# Rock cluster specs:
	# [dx, dz, top_above_water, xz_aspect, yaw_off, tilt_x, tilt_z, optional_trunk_check, is_upslope]
	var specs := [
		# 1. Core spillway cliff mass directly behind twin sheets (hugs crest top)
		[0.0,  -raw_half_z * 0.42 - 0.35, 4.35, 1.02,  0.08,  0.03, -0.02, false, false],
		# 2. West heroic peak (~5.1m high) framing the broad left sheet
		[-1.85, -0.70,                     5.12, 0.92,  0.46,  0.02,  0.04, false, false],
		# 3. East framing shoulder framing the slender right sheet (clear of bridge)
		[1.70,  -0.55,                     4.62, 0.86, -0.44,  0.03, -0.03, false, false],
		# 4. Central mossy divider spur splitting the flow into twin sheets of varying width
		[0.26,  -0.32,                     3.62, 0.36,  0.22,  0.04,  0.02, false, false],
		# 5. West upper tie-in stepping smoothly into R1RiverGarden's x=-9.0 terrace
		[-2.45, -2.35,                     4.38, 0.94,  0.28, -0.02,  0.03, true,  false],
		# 6. Far-west ridge tie-in linking toward R1RiverGarden's x=-12.3 buttress
		[-3.95, -3.75,                     4.15, 0.96,  0.18,  0.01, -0.02, true,  false],
		# 7. Low east bank anchor grounding the east shoulder to the shoreline
		[1.82,   0.52,                     2.18, 0.62, -0.78,  0.04, -0.04, true,  false],
		# 8-13. Upslope staggered sandstone wooded ridge behind cascade (varied rear silhouette, tapering west)
		[-1.55, -4.85,                     9.35, 0.74,  0.22, -0.02,  0.03, true,  true],
		[ 1.10, -3.85,                     8.05, 0.72, -0.42,  0.02, -0.04, true,  true],
		[-2.35, -8.30,                    11.10, 0.72, -0.56, -0.03,  0.02, true,  true],
		[-4.80, -7.80,                     9.70, 0.74,  0.52, -0.02,  0.03, true,  true],
		[-7.80, -8.70,                     8.25, 0.76,  0.16,  0.02, -0.03, true,  true],
		[-11.10, -9.50,                    6.45, 0.78,  0.64, -0.02,  0.02, true,  true],
	]

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var upslope_peaks: Array[Dictionary] = []
	var actual_crest_y := target_crest_y
	for idx: int in specs.size():
		var sp: Array = specs[idx]
		var wx := cx + float(sp[0])
		var wz := crest_z + float(sp[1])
		var is_upslope := bool(sp[8])
		if bool(sp[7]):
			var placed_ok := false
			var nudges: Array = UPSLOPE_NUDGES if is_upslope else TRUNK_NUDGES
			var min_r := 2.15 if is_upslope else 1.85
			for n: Vector2 in nudges:
				var cand := Vector2(wx + n.x, wz + n.y)
				if _clear_of_obstacles(cand, trunks, avoid, min_r, is_upslope):
					wx = cand.x
					wz = cand.y
					placed_ok = true
					break
			if not placed_ok:
				continue

		var ground_y := _terrain_y(hmap, bounds, wx, wz, Layout.WATER_Y + 0.7)
		var base_anchor: float
		if is_upslope:
			var min_g := ground_y
			for off: Vector2 in [Vector2(1.9, 0.0), Vector2(-1.9, 0.0), Vector2(0.0, 1.9), Vector2(0.0, -1.9)]:
				min_g = minf(min_g, _terrain_y(hmap, bounds, wx + off.x, wz + off.y, ground_y))
			base_anchor = min_g - 0.75
		else:
			var front_y := _terrain_y(hmap, bounds, wx, minf(wz + 0.9, shore_z + 0.4), ground_y)
			base_anchor = minf(ground_y, front_y) - 0.36
		var target_top := Layout.WATER_Y + float(sp[2])
		var span_h := maxf(target_top - base_anchor, 2.2 if is_upslope else 1.8)
		var sy := clampf(span_h / raw_h, 0.75 if is_upslope else 0.52, 5.6 if is_upslope else 2.65)
		var sxz := clampf(sy * float(sp[3]), 0.65 if is_upslope else 0.36, 3.45 if is_upslope else 1.82)

		var pos_y := target_top - raw_max_y * sy
		# Ensure the bottom of the rock always embeds below terrain so nothing floats.
		var bottom_y := pos_y + raw_min_y * sy
		if bottom_y > base_anchor + 0.08:
			pos_y -= (bottom_y - base_anchor)

		if idx == 0:
			actual_crest_y = pos_y + raw_max_y * sy

		var basis := Basis(Vector3.UP, bank_yaw + float(sp[4]))
		basis = basis.rotated(Vector3.RIGHT, float(sp[5])).rotated(Vector3.FORWARD, float(sp[6]))
		basis = basis.scaled(Vector3(sxz, sy, sxz))
		var rock_xf := Transform3D(basis, Vector3(wx, pos_y, wz))
		transforms.append(rock_xf)

		var inst_tint := Color.WHITE
		if is_upslope:
			var depth_t := clampf((-float(sp[1]) - 3.5) / 6.5, 0.0, 1.0)
			inst_tint = Color.WHITE.lerp(UPSLOPE_COOL_TINT, 0.35 + 0.65 * depth_t)
			upslope_peaks.append({
				"pos": rock_xf * peak_local,
				"tint": inst_tint,
				"height": float(sp[2]),
			})
		colors.append(inst_tint)

	if transforms.is_empty():
		return {}

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	var aabb := AABB()
	for i: int in transforms.size():
		var xf := transforms[i] * local
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, colors[i])
		var box := xf * mesh.get_aabb()
		aabb = box if i == 0 else aabb.merge(box)
	mm.custom_aabb = aabb.grow(0.4)

	var node := MultiMeshInstance3D.new()
	node.name = "CascadeButtress"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = ROCK_FADE + aabb.size.length() * 0.5
	node.visibility_range_end_margin = 4.0
	return {"node": node, "crest_y": actual_crest_y, "upslope_peaks": upslope_peaks}


static func _compute_buttress_peak_anchor(mesh: Mesh, local: Transform3D, fallback_aabb: AABB) -> Vector3:
	var verts_local: Array[Vector3] = []
	var min_y := INF
	var max_y := -INF
	var min_x := INF
	var max_x := -INF
	for s: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		var raw_verts: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (raw_verts is PackedVector3Array):
			continue
		for v: Vector3 in raw_verts as PackedVector3Array:
			var lv := local * v
			verts_local.append(lv)
			min_y = minf(min_y, lv.y)
			max_y = maxf(max_y, lv.y)
			min_x = minf(min_x, lv.x)
			max_x = maxf(max_x, lv.x)
	if verts_local.is_empty():
		return Vector3(fallback_aabb.position.x + fallback_aabb.size.x * 0.35, fallback_aabb.end.y, fallback_aabb.get_center().z)

	var span_y := maxf(max_y - min_y, 0.001)
	var top_cutoff := max_y - span_y * 0.08
	var mid_x := (min_x + max_x) * 0.5
	var top_verts: Array[Vector3] = []
	var left_top: Array[Vector3] = []
	var top_min_x := INF
	var top_max_x := -INF
	for lv: Vector3 in verts_local:
		if lv.y >= top_cutoff:
			top_verts.append(lv)
			top_min_x = minf(top_min_x, lv.x)
			top_max_x = maxf(top_max_x, lv.x)
			if lv.x <= mid_x + 0.001:
				left_top.append(lv)
	if top_verts.is_empty():
		return Vector3(fallback_aabb.position.x + fallback_aabb.size.x * 0.35, max_y, fallback_aabb.get_center().z)
	if left_top.is_empty():
		var top_mid_x := (top_min_x + top_max_x) * 0.5
		for lv: Vector3 in top_verts:
			if lv.x <= top_mid_x + 0.001:
				left_top.append(lv)

	var seed_v := left_top[0]
	for lv: Vector3 in left_top:
		if lv.y > seed_v.y + 0.0005 or (absf(lv.y - seed_v.y) <= 0.0005 and lv.x < seed_v.x):
			seed_v = lv

	var cap_r := maxf(minf(fallback_aabb.size.x, fallback_aabb.size.z) * 0.14, 0.15)
	var cap_r2 := cap_r * cap_r
	var top_span := maxf(max_y - top_cutoff, 0.001)
	var sum := Vector3.ZERO
	var w_sum := 0.0
	for lv: Vector3 in top_verts:
		var dx := lv.x - seed_v.x
		var dz := lv.z - seed_v.z
		if dx * dx + dz * dz <= cap_r2:
			var w := 0.35 + 0.65 * clampf((lv.y - top_cutoff) / top_span, 0.0, 1.0)
			sum += lv * w
			w_sum += w
	return (sum / w_sum) if w_sum > 0.0 else seed_v


static func _build_crown_trees(upslope_peaks: Array) -> MultiMeshInstance3D:
	if upslope_peaks.is_empty() or not ResourceLoader.exists(CRAG_TREE_PATH):
		return null
	var scene := load(CRAG_TREE_PATH) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate()
	var found := inst.find_children("*", "MeshInstance3D", true, false)
	var src := inst as MeshInstance3D if inst is MeshInstance3D else (found.front() as MeshInstance3D if not found.is_empty() else null)
	if src == null or src.mesh == null:
		inst.free()
		return null

	var local := Transform3D.IDENTITY
	var cur: Node = src
	while cur != null and cur != inst:
		if cur is Node3D:
			local = (cur as Node3D).transform * local
		cur = cur.get_parent()

	var mesh := src.mesh.duplicate() as Mesh
	for s: int in mesh.get_surface_count():
		var orig := src.get_active_material(s) as StandardMaterial3D
		var mat := ShaderMaterial.new()
		mat.shader = VEGETATION
		mat.set_shader_parameter("use_vertex_color", true)
		mat.set_shader_parameter("sun_wrap", 0.52)
		mat.set_shader_parameter("fade_distance", ROCK_FADE)
		mat.set_shader_parameter("occlude", false)
		mat.set_shader_parameter("wind", 0.012)
		mat.set_shader_parameter("color", orig.albedo_color if orig != null else Color.WHITE)
		if orig != null and orig.albedo_texture != null:
			mat.set_shader_parameter("textured", true)
			mat.set_shader_parameter("albedo", orig.albedo_texture)
			mat.set_shader_parameter("alpha_cutout", orig.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
		mesh.surface_set_material(s, mat)
	inst.free()

	var tree_aabb := local * mesh.get_aabb()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = upslope_peaks.size()

	var aabb := AABB()
	for i: int in upslope_peaks.size():
		var peak: Dictionary = upslope_peaks[i]
		var pos: Vector3 = peak.get("pos", Vector3.ZERO)
		var height := float(peak.get("height", 8.0))
		var rock_tint: Color = peak.get("tint", Color.WHITE)

		var rng := RandomNumberGenerator.new()
		rng.seed = absi((int(round(pos.x * 19.3)) * 73856093) ^ (int(round(pos.z * 23.7)) * 19349663) ^ 4219)
		var prominence := clampf((height - 6.0) / 5.5, 0.0, 1.0)
		var sc := lerpf(0.84, 1.04, prominence) * rng.randf_range(0.90, 1.12)
		var yaw := rng.randf() * TAU
		var lean_x := rng.randf_range(-0.06, 0.06)
		var lean_z := rng.randf_range(-0.07, 0.07)

		# Embed ground-pivoted trunk cleanly into the peak's stone/moss cap.
		var embed_y := tree_aabb.position.y * sc + 0.22 * sc
		var basis := Basis(Vector3.UP, yaw).rotated(Vector3.RIGHT, lean_x).rotated(Vector3.FORWARD, lean_z).scaled(Vector3.ONE * sc)
		var xf := Transform3D(basis, Vector3(pos.x, pos.y - embed_y, pos.z)) * local
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, Color.WHITE.lerp(rock_tint, 0.75))
		var box := xf * mesh.get_aabb()
		aabb = box if i == 0 else aabb.merge(box)
	mm.custom_aabb = aabb.grow(0.4)

	var node := MultiMeshInstance3D.new()
	node.name = "CascadeCrownTrees"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = ROCK_FADE + aabb.size.length() * 0.5
	node.visibility_range_end_margin = 4.0
	return node


static func _build_cascade_water(hmap: Image, bounds: Rect2, cx: float,
		crest_z: float, plunge_z: float, crest_top_y: float) -> MeshInstance3D:
	var origin := Vector3(cx, Layout.WATER_Y, plunge_z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var v_cursor := 0

	# Twin sheets of varying width:
	# 1. Broad primary left-center sheet flowing over the main spillway notch toward +Z.
	var main_sheet := {
		"cx": cx - 0.62,
		"crest_z": crest_z,
		"plunge_z": plunge_z,
		"crest_y": crest_top_y + 0.08,
		"top_half_w": 0.86,
		"mid_half_w": 0.76,
		"bot_half_w": 0.96,
		"bulge": 0.16,
		"phase": 0.0,
		"width_scale": 1.0,
		"crest_skew": -0.14,
	}
	v_cursor = _emit_ribbon_sheet(st, origin, v_cursor, main_sheet)

	# 2. Narrower companion right sheet separated by the central mossy spur, stepping slightly lower.
	var side_sheet := {
		"cx": cx + 0.90,
		"crest_z": crest_z + 0.08,
		"plunge_z": plunge_z - 0.10,
		"crest_y": crest_top_y - 0.36,
		"top_half_w": 0.44,
		"mid_half_w": 0.36,
		"bot_half_w": 0.50,
		"bulge": 0.11,
		"phase": 0.47,
		"width_scale": 0.52,
		"crest_skew": 0.12,
	}
	v_cursor = _emit_ribbon_sheet(st, origin, v_cursor, side_sheet)

	# 3. Scalloped white foam splash pillows welding both sheets visibly into the river at y = 0.24.
	v_cursor = _emit_splash_pillow(st, origin, v_cursor,
		Vector2(cx - 0.62, plunge_z + 0.06), 1.32, 0.94, 0.34, 0.0, 26, 6)
	v_cursor = _emit_splash_pillow(st, origin, v_cursor,
		Vector2(cx + 0.88, plunge_z - 0.04), 0.86, 0.68, 0.26, 0.53, 22, 5)

	# 4. Expanding ripple accents at stream water height (0.24 + 0.065 clearance over stream wave displacement).
	v_cursor = _emit_ripple_fan(st, origin, v_cursor, hmap, bounds,
		Vector2(cx - 0.12, plunge_z + 0.22), 2.75, 2.55, 0.0, 32, 7)

	var mesh := st.commit()
	if mesh == null:
		return null

	var mat := ShaderMaterial.new()
	mat.shader = CASCADE_SHADER
	mat.set_shader_parameter("fade_distance", WATER_FADE)

	var node := MeshInstance3D.new()
	node.name = "CascadeWater"
	node.position = origin
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := mesh.get_aabb()
	node.visibility_range_end = WATER_FADE + box.size.length() * 0.5
	node.visibility_range_end_margin = 4.0
	return node


static func _ribbon_point(cfg: Dictionary, u: float, v: float) -> Vector3:
	var s := u * 2.0 - 1.0 # -1..1 across sheet width
	var top_w := float(cfg.top_half_w)
	var mid_w := float(cfg.mid_half_w)
	var bot_w := float(cfg.bot_half_w)

	# Smooth pinch mid-air then gentle fan near the plunge pool.
	var half_w := lerpf(top_w, mid_w, smoothstep(0.0, 0.52, v))
	half_w = lerpf(half_w, bot_w, smoothstep(0.56, 1.0, v))
	# Organic width undulation along the fall so sheets never look like stiff rectangles.
	half_w *= 1.0 + 0.065 * sin(v * PI * 2.6 + float(cfg.phase) * TAU)

	# Uneven crest hugging the mossy rock top contour.
	var crest_env := 1.0 - smoothstep(0.0, 0.42, v)
	var uneven_y := (0.14 * cos(s * PI * 0.9) + 0.075 * sin(s * PI * 2.2 + float(cfg.phase) * 5.0)
		+ float(cfg.crest_skew) * s) * crest_env
	var crest_tuck_z := -0.14 * (1.0 - s * s) * (1.0 - smoothstep(0.0, 0.26, v))

	var crest_y := float(cfg.crest_y) + uneven_y
	var foot_y := Layout.WATER_Y - 0.14
	var drop := maxf(crest_y - foot_y, 1.2)

	var crest_z := float(cfg.crest_z)
	var plunge_z := float(cfg.plunge_z)
	var throw_z := maxf(plunge_z - crest_z, 1.1)

	# Curved rollover over rock top (v in 0..0.18) transitioning smoothly into parabolic fall (+Z, -Y).
	var y: float
	var z: float
	if v < 0.18:
		var t := v / 0.18
		var back_z := crest_z - 0.52
		var lip_z := crest_z + throw_z * 0.22
		z = lerpf(back_z, lip_z, t)
		y = crest_y - drop * (0.045 * t * t)
	else:
		var t := (v - 0.18) / 0.82
		var lip_z := crest_z + throw_z * 0.22
		var lip_y := crest_y - drop * 0.045
		# Smooth horizontal deceleration & gravity-like vertical curve toward +Z.
		var hz := 1.0 - pow(1.0 - t, 1.55)
		var vy := pow(t, 1.48)
		z = lerpf(lip_z, plunge_z, hz)
		y = lerpf(lip_y, foot_y, vy)

	# Cylindrical fullness + subtle vertical flute ripples across the curtain.
	var bulge := float(cfg.bulge) * sin(u * PI) * (0.45 + 0.55 * sin(v * PI))
	var flute := 0.036 * sin(u * PI * 3.0 + float(cfg.phase) * 4.0) * sin(v * PI)
	z += bulge + flute + crest_tuck_z

	# Slight outward drift in X on the bottom flare.
	var x := float(cfg.cx) + s * half_w + 0.05 * sin(v * PI) * float(cfg.crest_skew)
	return Vector3(x, y, z)


static func _emit_ribbon_sheet(st: SurfaceTool, origin: Vector3, base_v: int, cfg: Dictionary) -> int:
	const U_STEPS := 16
	const V_STEPS := 22
	var cols := U_STEPS + 1
	var phase := float(cfg.phase)
	var w_scale := float(cfg.width_scale)

	for iv: int in V_STEPS + 1:
		var v := float(iv) / float(V_STEPS)
		for iu: int in U_STEPS + 1:
			var u := float(iu) / float(U_STEPS)
			var p := _ribbon_point(cfg, u, v)
			var du := 0.02
			var dv := 0.02
			var pu0 := _ribbon_point(cfg, maxf(u - du, 0.0), v)
			var pu1 := _ribbon_point(cfg, minf(u + du, 1.0), v)
			var pv0 := _ribbon_point(cfg, u, maxf(v - dv, 0.0))
			var pv1 := _ribbon_point(cfg, u, minf(v + dv, 1.0))
			var n := (pv1 - pv0).cross(pu1 - pu0)
			n = n.normalized() if n.length_squared() > 1e-6 else Vector3(0.0, 0.25, 0.97)
			if n.z < 0.0 and v > 0.22:
				n = -n

			st.set_normal(n)
			st.set_color(Color(0.0, phase, sin(u * PI), w_scale))
			st.set_uv(Vector2(u, v))
			st.add_vertex(p - origin)

	for iv: int in V_STEPS:
		for iu: int in U_STEPS:
			var v00 := base_v + iv * cols + iu
			var v10 := v00 + 1
			var v01 := v00 + cols
			var v11 := v01 + 1
			st.add_index(v00)
			st.add_index(v10)
			st.add_index(v11)
			st.add_index(v00)
			st.add_index(v11)
			st.add_index(v01)

	return base_v + (V_STEPS + 1) * cols


static func _emit_splash_pillow(st: SurfaceTool, origin: Vector3, base_v: int,
		center: Vector2, rx: float, rz: float, peak_h: float, phase: float,
		ang_steps: int, rad_steps: int) -> int:
	var cols := ang_steps + 1
	var water_clear := Layout.WATER_Y + 0.055

	for ir: int in rad_steps + 1:
		var r_norm := float(ir) / float(rad_steps)
		for ia: int in ang_steps + 1:
			var u_ang := float(ia) / float(ang_steps)
			var ang := u_ang * TAU
			var ca := cos(ang)
			var sa := sin(ang)
			# Elongate slightly forward (+Z) into the river flow and add organic scalloped lobes.
			var fwd_stretch := 1.18 if sa > 0.0 else 0.78
			var lobe := 1.0 + 0.16 * sin(ang * 5.0 + phase * TAU) + 0.09 * cos(ang * 9.0 - phase * 4.0)
			var r_mod := r_norm * lobe
			var wx := center.x + ca * rx * r_mod
			var wz := center.y + sa * rz * fwd_stretch * r_mod

			# Soft billowing foam dome profile highest right around impact ring, tapering cleanly to waterline.
			var dome := pow(maxf(1.0 - r_norm * r_norm, 0.0), 0.78)
			var crest_puff := sin(r_norm * PI) * (0.065 + 0.045 * sin(ang * 6.0 + phase * 5.0))
			var wy := water_clear + peak_h * dome + crest_puff

			var n := Vector3(ca * r_norm * 0.55, 1.0, sa * r_norm * 0.55).normalized()
			st.set_normal(n)
			st.set_color(Color(0.5, phase, r_norm, 1.0))
			st.set_uv(Vector2(u_ang, r_norm))
			st.add_vertex(Vector3(wx, wy, wz) - origin)

	for ir: int in rad_steps:
		for ia: int in ang_steps:
			var v00 := base_v + ir * cols + ia
			var v01 := v00 + 1
			var v10 := v00 + cols
			var v11 := v10 + 1
			st.add_index(v00)
			st.add_index(v10)
			st.add_index(v11)
			st.add_index(v00)
			st.add_index(v11)
			st.add_index(v01)

	return base_v + (rad_steps + 1) * cols


static func _emit_ripple_fan(st: SurfaceTool, origin: Vector3, base_v: int,
		hmap: Image, bounds: Rect2, center: Vector2, rx: float, rz: float,
		phase: float, ang_steps: int, rad_steps: int) -> int:
	var cols := ang_steps + 1
	var ripple_y := Layout.WATER_Y + 0.068

	for ir: int in rad_steps + 1:
		var r_norm := lerpf(0.14, 1.0, float(ir) / float(rad_steps))
		for ia: int in ang_steps + 1:
			var u_ang := float(ia) / float(ang_steps)
			var ang := u_ang * TAU
			var ca := cos(ang)
			var sa := sin(ang)
			# Favor spreading forward (+Z) into the open river channel, compressed on north bank (-Z).
			var z_scale := 1.15 if sa >= 0.0 else 0.42
			var wx := center.x + ca * rx * r_norm
			var wz := center.y + sa * rz * z_scale * r_norm

			# Mask out vertices that overlap dry bank terrain so ripples only appear on open stream water.
			var bed_y := _terrain_y(hmap, bounds, wx, wz, Layout.WATER_Y - 0.35)
			var water_mask := 1.0 - smoothstep(Layout.WATER_Y - 0.08, Layout.WATER_Y + 0.04, bed_y)
			# Also smoothly attenuate behind the plunge foot so ripples radiate cleanly toward +Z.
			water_mask *= smoothstep(-0.65, 0.15, sa)

			var wy := ripple_y + (1.0 - r_norm) * 0.014
			st.set_normal(Vector3.UP)
			st.set_color(Color(1.0, phase, water_mask, 1.0))
			st.set_uv(Vector2(u_ang, r_norm))
			st.add_vertex(Vector3(wx, wy, wz) - origin)

	for ir: int in rad_steps:
		for ia: int in ang_steps:
			var v00 := base_v + ir * cols + ia
			var v01 := v00 + 1
			var v10 := v00 + cols
			var v11 := v10 + 1
			st.add_index(v00)
			st.add_index(v10)
			st.add_index(v11)
			st.add_index(v00)
			st.add_index(v11)
			st.add_index(v01)

	return base_v + (rad_steps + 1) * cols
