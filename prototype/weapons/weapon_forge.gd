class_name WeaponForge
extends RefCounted

const SHADER: Shader = preload("res://prototype/shaders/weapon_material.gdshader")
const CUSTOM_SHADER: Shader = preload("res://assets/custom/weapons/custom_weapon.gdshader")
const RECIPES_PATH: String = "res://data/weapons/recipes.json"
const MATERIALS: Dictionary = {
	"iron": {"metal": Color("#7D8790"), "grip": Color("#65452E"), "gem": Color("#B8C0C8"), "glow": 0.0},
	"copper": {"metal": Color("#C87545"), "grip": Color("#68402C"), "gem": Color("#FF9A4A"), "glow": 0.15},
	"steel": {"metal": Color("#B8C7D6"), "grip": Color("#493A32"), "gem": Color("#9CD8FF"), "glow": 0.2},
	"silver": {"metal": Color("#E4F0FF"), "grip": Color("#5A4B45"), "gem": Color("#B6E8FF"), "glow": 0.55},
	"gold": {"metal": Color("#F2C14E"), "grip": Color("#5A2E1A"), "gem": Color("#FFF0A8"), "glow": 0.85},
	"obsidian": {"metal": Color("#3A3150"), "grip": Color("#1B1424"), "gem": Color("#B07CFF"), "glow": 1.45},
	"ice": {"metal": Color("#BFEFFF"), "grip": Color("#E8F4FF"), "gem": Color("#4FD8FF"), "glow": 1.3},
	"moss": {"metal": Color("#8FA98A"), "grip": Color("#3E5A2A"), "gem": Color("#7CF2A8"), "glow": 1.0},
	"wood": {"metal": Color("#9A704C"), "grip": Color("#6B4226"), "gem": Color("#7CF2A8"), "glow": 0.1}
}
static var _recipes: Array[Dictionary] = []

static func recipes() -> Array[Dictionary]:
	if _recipes.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECIPES_PATH))
		if parsed is Dictionary:
			for value: Variant in parsed.get("recipes", []):
				if value is Dictionary:
					_recipes.append(value as Dictionary)
	return _recipes

static func recipe(id: String) -> Dictionary:
	for item: Dictionary in recipes():
		if str(item.get("id", "")) == id:
			return item
	return {}

static func tier_rarity(tier: int) -> String:
	if tier >= 7:
		return "UR"
	if tier >= 5:
		return "SSR"
	if tier >= 3:
		return "SR"
	return "R"

static func tier_for_recipe(data: Dictionary) -> int:
	return clampi(int(data.get("tier", 0)), 0, 8)

static func material_style(material: String, element: String = "none", rarity: String = "R") -> Dictionary:
	var style: Dictionary = (MATERIALS.get(material, MATERIALS["iron"]) as Dictionary).duplicate()
	var rune: Color = Elements.color(element) if Elements.valid(element) else Color("#B8C0C8")
	style["gem"] = rune
	var rarity_glow: float = {"R": 0.0, "SR": 0.25, "SSR": 1.15, "UR": 1.6}.get(rarity, 0.0)
	if Elements.valid(element) and element != "none":
		rarity_glow = maxf(rarity_glow, 0.45)
	style["glow"] = maxf(float(style["glow"]), rarity_glow)
	return style

static func _material(style: Dictionary, source: ArrayMesh) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	if bool(source.get_meta("custom_vcol", false)):
		material.shader = CUSTOM_SHADER
		material.set_shader_parameter("rim_color", style["gem"])
		material.set_shader_parameter("glow_energy", maxf(1.25, float(style["glow"])))
		return material
	material.shader = SHADER
	var texture: Texture2D = source.get_meta("texture") as Texture2D
	material.set_shader_parameter("albedo_texture", texture if texture != null else WeaponParts.ATLAS)
	material.set_shader_parameter("kaykit_atlas", source.get_meta("atlas"))
	material.set_shader_parameter("use_part_colors", true)
	material.set_shader_parameter("metal_tint", style["metal"])
	material.set_shader_parameter("metal_strength", 0.92)
	material.set_shader_parameter("grip_tint", style["grip"])
	material.set_shader_parameter("grip_strength", 0.82)
	material.set_shader_parameter("gem_tint", style["gem"])
	material.set_shader_parameter("gem_strength", 0.92)
	material.set_shader_parameter("gem_glow", float(style["glow"]))
	return material

static var _meshes: Dictionary = {}

static func for_entry(entry: Dictionary) -> Dictionary:
	var item: ItemData = entry.item
	var data: Dictionary = recipe(item.recipe_id).duplicate()
	if data.is_empty():
		data = {"id": item.id, "model": item.model_path, "class": item.weapon_class}
	data["rarity"] = item.rarity
	data["material"] = str(entry.get("material", item.material))
	data["element"] = str(entry.get("weapon_element", item.weapon_element))
	return data


static func handslot(data: Dictionary) -> String:
	return "handslot.l" if data.get("shield", false) or data.get("class") == "bow" else "handslot.r"


static var _head_cache: Dictionary = {}

## Độ lệch của phần đầu (lưỡi rìu, mũi cuốc, lưỡi hái, vuốt) khỏi trục cán +Y, trong hệ toạ độ
## cha của root (handslot), đã tính cả root.transform. Vector3.ZERO nếu vũ khí đối xứng.
static func head_offset(root: Node3D, any_axis: bool = false) -> Vector3:
	var mi: MeshInstance3D = null
	for child: Node in root.get_children():
		if child is MeshInstance3D:
			mi = child as MeshInstance3D
			break
	if mi == null or mi.mesh == null:
		return Vector3.ZERO
	var xf: Transform3D = root.transform * mi.transform
	var key: String = "%d|%s|%s" % [mi.mesh.get_instance_id(), xf, any_axis]
	if _head_cache.has(key):
		return _head_cache[key]
	# Tam giác trong hệ handslot. Đầu vũ khí = đoạn 40 % xa chuôi; độ lệch = trọng tâm theo diện tích
	# của đoạn đầu so với trục cán (trọng tâm đoạn chuôi). Theo diện tích nên lưỡi to thắng gai nhỏ.
	var tris: PackedVector3Array = PackedVector3Array()
	for surface: int in mi.mesh.get_surface_count():
		var arrays: Array = mi.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			for i: int in verts.size():
				tris.append(xf * verts[i])
		else:
			for i: int in indices:
				tris.append(xf * verts[i])
	var off: Vector3 = Vector3.ZERO
	if tris.size() >= 3:
		var box: AABB = AABB(tris[0], Vector3.ZERO)
		for p: Vector3 in tris:
			box = box.expand(p)
		if (any_axis or box.get_longest_axis_index() == Vector3.AXIS_Y) and box.size.y > 0.0:
			var far_sum: Vector3 = Vector3.ZERO
			var near_sum: Vector3 = Vector3.ZERO
			var far_area: float = 0.0
			var near_area: float = 0.0
			for i: int in range(0, tris.size() - 2, 3):
				var center: Vector3 = (tris[i] + tris[i + 1] + tris[i + 2]) / 3.0
				var area: float = (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i]).length() * 0.5
				var t: float = (center.y - box.position.y) / box.size.y
				if t > 0.6:
					far_sum += center * area
					far_area += area
				elif t < 0.4:
					near_sum += center * area
					near_area += area
			if far_area > 0.0 and near_area > 0.0:
				off = far_sum / far_area - near_sum / near_area
				off.y = 0.0
				# Lệch nhỏ hơn 2 % chiều dài coi như đối xứng.
				if off.length() < box.size.y * 0.02:
					off = Vector3.ZERO
	_head_cache[key] = off
	return off


static func build(data: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "ForgedWeapon"
	var model: String = str(data.get("model", ""))
	var source: ArrayMesh = WeaponParts.get_parts(model)
	root.set_meta("handslot", handslot(data))
	if source == null:
		return root
	var scale_value: float = float(data.get("scale", 1.0))
	var rarity: String = str(data.get("rarity", "R"))
	var is_custom: bool = bool(source.get_meta("custom_vcol", false))
	var imported: bool = model.begins_with("res://assets/rpg_weapons/")
	var source_box: AABB = source.get_aabb()
	if imported:
		var held_length: float = {"dagger": 0.53, "dual": 0.62, "polearm": 1.70, "two_hand": 1.42}.get(data.get("class"), 0.94)
		scale_value = held_length / (source_box.size.y * float(data.get("hold_scale", 0.55)))
	var element: String = str(data.get("element", "none"))
	var rune: bool = rarity != "R" or (not element.is_empty() and element != "none")
	var key: String = JSON.stringify([data.get("id", model), model, rune])
	if not _meshes.has(key):
		_meshes[key] = source if is_custom else _assemble(data, source, rune)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _meshes[key]
	instance.material_override = _material(material_style(str(data.get("material", "iron")), element, rarity), source)
	instance.scale = Vector3.ONE * scale_value
	var box: AABB = instance.mesh.get_aabb()
	var grip: Vector3 = Vector3.ZERO
	var weapon_class: String = str(data.get("class", ""))
	if is_custom:
		grip = Vector3.ZERO
	elif imported:
		var grip_ratio: float = {"polearm": 0.39, "two_hand": 0.20, "dagger": 0.16, "dual": 0.17}.get(weapon_class, 0.15)
		grip.y = source_box.position.y + source_box.size.y * grip_ratio
	elif data.get("shield", false):
		# The rear loop is centered on XY. Its grasp is behind the plate, on -Z.
		grip.z = source.get_aabb().position.z + 0.025
	elif weapon_class == "polearm":
		# Grip farther up the continuous shaft, keeping its +Y axis aligned to the slot.
		grip.y = 0.30
	instance.position = -grip * scale_value
	root.add_child(instance)
	root.set_meta("grip_point", Vector3.ZERO)
	root.set_meta("blade_length", maxf(0.25, box.size.y * scale_value))
	if weapon_class == "crossbow":
		root.set_meta("blade_tip", instance.transform * Vector3(0.0, box.get_center().y, box.end.z))
	elif not data.get("shield", false) and weapon_class != "bow" and box.size.y >= box.get_longest_axis_size() * 0.7:
		var join: Vector3 = instance.mesh.get_meta("head_join", Vector3.ZERO)
		if imported:
			join.y = lerpf(source_box.position.y, source_box.end.y, 0.78 if weapon_class == "polearm" else 0.40)
		root.set_meta("blade_base", instance.transform * (Vector3.UP * maxf(grip.y, join.y)))
		root.set_meta("blade_tip", instance.transform * Vector3(box.get_center().x, box.end.y, box.get_center().z))
	if rarity == "UR" or data.get("orb", false) or data.get("orb_only", false):
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Elements.color(element)
		light.light_energy = 0.3
		light.omni_range = 0.85
		light.position = instance.transform * box.get_center()
		root.add_child(light)
	return root


static func _assemble(data: Dictionary, source: ArrayMesh, rune: bool) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grip_scale: float = float(data.get("grip_scale", 1.0))
	var join: Vector3 = source.get_meta("head_join")
	var shaft: String = str(data.get("shaft", ""))
	var shaft_mesh: ArrayMesh = WeaponParts.get_parts(shaft) if not shaft.is_empty() else null
	if shaft_mesh != null:
		var shaft_join: Vector3 = shaft_mesh.get_meta("grip_join")
		for i in shaft_mesh.get_surface_count():
			if shaft_mesh.surface_get_name(i) == "grip":
				_append(surface, shaft_mesh.surface_get_arrays(i), Vector3(1.0, grip_scale, 1.0), Vector3.ZERO)
		join = shaft_join * grip_scale
	if data.get("orb_only", false):
		_gem(surface, Vector3(0.0, 0.47, 0.04), 0.23)
		return surface.commit()
	for i in source.get_surface_count():
		var part: String = source.surface_get_name(i)
		var arrays: Array = source.surface_get_arrays(i)
		if part == "grip":
			if shaft_mesh == null:
				_append(surface, arrays, Vector3(1.0, grip_scale, 1.0), Vector3.ZERO)
			continue
		var original_join: Vector3 = source.get_meta("head_join")
		var head_scale: float = float(data.get("head_scale", 1.0))
		var shift: Vector3 = (join if shaft_mesh != null else join * grip_scale) - original_join * head_scale
		_append(surface, arrays, Vector3.ONE * head_scale, shift)
		if data.get("mirror", false) and part in ["head", "gem"]:
			_append(surface, arrays, Vector3(-head_scale, head_scale, head_scale), shift)
		if int(data.get("repeat", 1)) == 3 and part in ["head", "gem"]:
			for side: float in [-1.0, 1.0]:
				var prong_shift: Vector3 = shift + Vector3(side * 0.19, original_join.y * 0.22 - 0.11, 0.0)
				_append(surface, arrays, Vector3(0.75, 0.78, 0.84), prong_shift)
	if data.get("twin_bow", false):
		for i in source.get_surface_count():
			_append(surface, source.surface_get_arrays(i), Vector3(0.8, 1.0, 1.0), Vector3(0, 0.14, -0.11))
	if int(data.get("spikes", 0)) > 0:
		var spike: CylinderMesh = CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.09
		spike.height = 0.28
		spike.radial_segments = 5
		spike.rings = 0
		var spike_count: int = int(data["spikes"])
		var center: Vector3 = source.get_aabb().get_center()
		center.y = 0.0 if data.get("shield", false) else source.get_aabb().end.y - 0.12
		for i in spike_count:
			var angle: float = TAU * i / spike_count
			var direction: Vector3 = Vector3(cos(angle), sin(angle), 0.0) if data.get("shield", false) else Vector3(cos(angle), 0.0, sin(angle))
			var basis: Basis = Basis(Quaternion(Vector3.UP, direction))
			_append(surface, spike.get_mesh_arrays(), Vector3.ONE, center + direction * 0.29, basis, Vector2(0.31, 0.12))
	if data.get("blade", false):
		var blade: ArrayMesh = WeaponParts.get_parts("dagger_B.gltf")
		for i in blade.get_surface_count():
			if blade.surface_get_name(i) == "head":
				_append(surface, blade.surface_get_arrays(i), Vector3.ONE * 0.65, Vector3.UP * (source.get_aabb().end.y - 0.13))
	if data.get("orb", false):
		_gem(surface, Vector3.UP * (source.get_aabb().end.y + 0.22), 0.16)
	elif rune:
		var box: AABB = source.get_aabb()
		var anchor: Vector3 = Vector3(box.get_center().x, clampf(join.y + 0.09, box.position.y + 0.03, box.end.y - 0.03), box.end.z)
		if str(data.get("source", "")) == "rpg":
			anchor.y = lerpf(box.position.y, box.end.y, 0.70 if data.get("class") == "polearm" else 0.42)
			anchor.z = clampf(box.size.z * 0.24, 0.02, 0.09)
		_gem(surface, anchor, 0.047)
	surface.index()
	var assembled: ArrayMesh = surface.commit()
	assembled.set_meta("head_join", join if shaft_mesh != null else join * grip_scale)
	return assembled


static func _gem(surface: SurfaceTool, pos: Vector3, radius: float) -> void:
	var crystal: SphereMesh = SphereMesh.new()
	crystal.radius = radius
	crystal.height = radius * 2.6
	crystal.radial_segments = 5
	crystal.rings = 2
	_append(surface, crystal.get_mesh_arrays(), Vector3.ONE, pos, Basis.IDENTITY, Vector2(0.81, 0.88), true)


static func _append(surface: SurfaceTool, arrays: Array, scale_value: Vector3, offset: Vector3,
		basis: Basis = Basis.IDENTITY, fixed_uv: Vector2 = Vector2.INF, rune: bool = false) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count: int = indices.size() if not indices.is_empty() else points.size()
	var mirrored: bool = scale_value.x * scale_value.y * scale_value.z < 0.0
	surface.set_color(Color.RED if rune else Color.BLACK)
	for start in range(0, count, 3):
		for corner: int in ([0, 2, 1] if mirrored else [0, 1, 2]):
			var i: int = indices[start + corner] if not indices.is_empty() else start + corner
			surface.set_uv(uvs[i] if not fixed_uv.is_finite() else fixed_uv)
			surface.set_normal((basis * (normals[i] / scale_value)).normalized())
			surface.add_vertex(basis * (points[i] * scale_value) + offset)
