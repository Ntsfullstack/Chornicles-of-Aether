class_name WeaponTrail
extends Node3D
## Vệt chém bám đúng lưỡi vũ khí: mỗi khung ghi lại (gốc lưỡi, mũi) rồi nối thành dải quét.
## Chém hướng nào thì vệt đi hướng đó (chéo, ngang, đâm…), không phải hoạt ảnh dựng sẵn.

const SEGMENT_LIFE := 0.26   # mỗi lát vệt sống bao lâu (giây) — đủ để thấy trọn cung chém
const REACH := 2.0           # kéo dài lưỡi cho vệt (dao găm rất ngắn)
const MAX_SAMPLES := 48

var actor: Node3D
var visual: Node
var trail_color := Color("#F3D58A")
var lifetime := 0.34
var reach := REACH
var segment_life := SEGMENT_LIFE
var age := 0.0
var bases: Array[Vector3] = []
var tips: Array[Vector3] = []
var ages: Array[float] = []
var mesh_instance: MeshInstance3D
var material: StandardMaterial3D

func setup(owner: Node3D, character_visual: Node, color: Color, duration: float,
		trail_reach: float = REACH, life: float = SEGMENT_LIFE) -> void:
	reach = trail_reach
	segment_life = life
	actor = owner
	visual = character_visual
	trail_color = color
	lifetime = duration
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_instance = MeshInstance3D.new()
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.top_level = true
	add_child(mesh_instance)

func _blade() -> Array[Vector3]:
	if visual != null and is_instance_valid(visual) and visual.has_method("get_weapon_blade"):
		return visual.get_weapon_blade()
	var forward := -actor.global_transform.basis.z
	var base := actor.global_position + Vector3.UP * 1.0 + forward * 0.4
	return [base, base + forward * 0.6]

func _process(delta: float) -> void:
	if actor == null or not is_instance_valid(actor):
		queue_free()
		return
	age += delta
	for i in ages.size():
		ages[i] += delta
	if age <= lifetime:
		var blade := _blade()
		var base: Vector3 = blade[0]
		var tip: Vector3 = base + (blade[1] - base) * reach
		# Chèn điểm trung gian khi lưỡi vung nhanh để vệt cong mượt, không gãy khúc.
		if not tips.is_empty():
			var gap := tips[0].distance_to(tip)
			var steps := clampi(int(gap / 0.12), 0, 4)
			for s in steps:
				var t := float(s + 1) / float(steps + 1)
				_push(bases[0].lerp(base, t), tips[0].lerp(tip, t), delta * (1.0 - t))
		_push(base, tip, 0.0)
	while not ages.is_empty() and (ages.size() > MAX_SAMPLES or ages.back() > segment_life):
		ages.pop_back()
		bases.pop_back()
		tips.pop_back()
	_rebuild()
	if age > lifetime and ages.is_empty():
		queue_free()

func _push(base: Vector3, tip: Vector3, sample_age: float) -> void:
	bases.push_front(base)
	tips.push_front(tip)
	ages.push_front(sample_age)

func _rebuild() -> void:
	if ages.size() < 2:
		mesh_instance.mesh = null
		return
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var core := trail_color.lightened(0.3)
	for i in ages.size():
		var fade := 1.0 - clampf(ages[i] / segment_life, 0.0, 1.0)
		fade = fade * fade
		# Gốc lưỡi gần trong suốt, mũi sáng nhất: nhìn như lưỡi kiếm quét qua không khí.
		vertices.append(bases[i])
		vertices.append(tips[i])
		colors.append(Color(trail_color, 0.18 * fade))
		colors.append(Color(core, 0.95 * fade))
		if i < ages.size() - 1:
			var b := i * 2
			indices.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var array := []
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX] = vertices
	array[Mesh.ARRAY_COLOR] = colors
	array[Mesh.ARRAY_INDEX] = indices
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, array)
	mesh_instance.mesh = ribbon
