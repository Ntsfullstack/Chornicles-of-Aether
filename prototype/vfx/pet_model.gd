extends Node3D
## Hình thú đồng hành dáng chibi, ghép từ khối tròn và tô bằng màu đỉnh (không cần file mô hình).
## Mặt hướng +Z, đứng ở gốc toạ độ, cao khoảng 0,8 m. Cử động tính bằng công thức: đặt `speed`, gọi hop()/eat().
##   var pet := PetModel.new(); pet.setup("fox")

const TOON := preload("res://prototype/shaders/toon.gdshader")
const OUTLINE := preload("res://prototype/shaders/outline.gdshader")
const DARK := Color("#2B2233")
const FLYERS: Array[String] = ["drakeling", "wisp"]

static var _meshes: Dictionary = {}
static var _toon: ShaderMaterial

var id: String = ""
var speed: float = 0.0
var _joints: Dictionary = {}
var _rest: Dictionary = {}
var _time: float = 0.0
var _hop: float = 0.0
var _eat: float = 0.0


static func flies(pet_id: String) -> bool:
	return pet_id in FLYERS


func setup(pet_id: String) -> void:
	id = pet_id
	_time = randf() * 10.0
	if not _meshes.has(id):
		_meshes[id] = _Sculptor.new().sculpt(id)
	for joint: Dictionary in _meshes[id]:
		var part := MeshInstance3D.new()
		part.name = joint["name"]
		part.mesh = joint["mesh"]
		part.material_override = _material()
		var parent: Node3D = _joints.get(joint["parent"], self)
		part.position = joint["at"]
		parent.add_child(part)
		_joints[joint["name"]] = part
		_rest[joint["name"]] = part.position


static func _material() -> ShaderMaterial:
	if _toon == null:
		_toon = ShaderMaterial.new()
		_toon.shader = TOON
		_toon.set_shader_parameter("use_texture", false)
		_toon.set_shader_parameter("base_color", Color.WHITE)
		_toon.set_shader_parameter("character_vertex_color", true)
		_toon.set_shader_parameter("hit_flash", 0.0)
		var line := ShaderMaterial.new()
		line.shader = OUTLINE
		line.set_shader_parameter("outline_width", 0.01)
		_toon.next_pass = line
	return _toon


## Nhảy cẫng lên (vui, được cho ăn, tìm thấy đồ).
func hop() -> void:
	_hop = 1.2


func eat() -> void:
	_eat = 1.6


func _process(delta: float) -> void:
	_time += delta
	_hop = maxf(0.0, _hop - delta)
	_eat = maxf(0.0, _eat - delta)
	var walk: float = clampf(speed / 3.0, 0.0, 1.0)
	var pace: float = _time * lerpf(7.0, 14.0, clampf(speed / 7.0, 0.0, 1.0))
	var lift: float = absf(sin(_hop * 10.5)) * 0.28 * minf(1.0, _hop * 2.0)
	var body: Node3D = _joints["body"]
	if flies(id):
		lift += 0.42 + sin(_time * 2.4) * 0.07
	elif not _joints.has("leg0"):  # không chân: nảy từng nhịp
		var beat: float = absf(sin(pace * 0.5))
		lift += beat * 0.16 * walk
		var squash: float = lerpf(sin(_time * 2.6) * 0.035, (beat - 0.5) * 0.2, walk)
		body.scale = Vector3(1.0 - squash * 0.6, 1.0 + squash, 1.0 - squash * 0.6)
	else:
		lift += absf(sin(pace)) * 0.05 * walk
	body.position.y = float(_rest["body"].y) + lift + sin(_time * 2.2) * 0.008
	body.rotation.x = -0.12 * walk if flies(id) else 0.0
	for i: int in 4:
		if _joints.has("leg%d" % i):
			_joints["leg%d" % i].rotation.x = sin(pace + (PI if i in [1, 2] else 0.0)) * 0.75 * walk
	if _joints.has("head"):
		var head: Node3D = _joints["head"]
		head.rotation.x = 0.55 + sin(_time * 18.0) * 0.16 if _eat > 0.0 else sin(_time * 1.3) * 0.05
		head.rotation.z = sin(_time * 0.7) * 0.09 * (1.0 - walk)
	if _joints.has("tail"):
		_joints["tail"].rotation.y = sin(_time * (15.0 if _hop > 0.0 or _eat > 0.0 else 6.0)) * 0.45
	for side: int in 2:
		if _joints.has("wing%d" % side):
			_joints["wing%d" % side].rotation.z = (sin(_time * 11.0) * 0.55 + 0.15) * (1.0 if side == 0 else -1.0)
	for i: int in 6:
		if _joints.has("arm%d" % i):
			_joints["arm%d" % i].rotation.x = sin(_time * 4.0 + i * 1.1) * 0.22


## Nặn hình từng con. Mỗi khớp là một mesh; toạ độ khối tính theo gốc của khớp.
class _Sculptor extends RefCounted:
	var out: Array[Dictionary] = []
	var _points: PackedVector3Array
	var _normals: PackedVector3Array
	var _colors: PackedColorArray
	var _indices: PackedInt32Array

	func sculpt(id: String) -> Array[Dictionary]:
		match id:
			"shiba": _dog(Color("#E9A24B"), Color("#FFF3DF"), Color("#D8483E"), true)
			"husky": _dog(Color("#7E8DA6"), Color("#F7FAFF"), Color("#3E7BD8"), false)
			"fox": _fox(Color("#EE7B35"), Color("#FFF1E0"), Color("#4A2C2A"), 1.0)
			"sand_fox": _fox(Color("#F1CF8C"), Color("#FFF8E6"), Color("#B98A52"), 1.75)
			"alpaca": _alpaca()
			"fawn": _fawn()
			"drakeling": _drakeling()
			"octopus": _octopus()
			"wisp": _wisp()
			"sea_slime": _slime(Color("#4FB4E8"), false)
			"spore_slime": _slime(Color("#B08AE8"), true)
		return out

	# --- khối cơ bản ---
	func _add(mesh: PrimitiveMesh, form: Transform3D, color: Color) -> void:
		var data: Array = mesh.get_mesh_arrays()
		var base: int = _points.size()
		var normal_form: Basis = form.basis.inverse().transposed()
		for i: int in (data[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			_points.append(form * data[Mesh.ARRAY_VERTEX][i])
			_normals.append((normal_form * data[Mesh.ARRAY_NORMAL][i]).normalized())
			_colors.append(color.srgb_to_linear())  # toon.gdshader đọc màu đỉnh dạng tuyến tính
		for index: int in data[Mesh.ARRAY_INDEX]:
			_indices.append(base + index)

	func ball(at: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, fine: bool = true) -> void:
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 20 if fine else 10
		mesh.rings = 10 if fine else 5
		_add(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0) * Basis.from_scale(size), at), color)

	func cone(at: Vector3, bottom: float, top: float, height: float, color: Color, turn: Vector3 = Vector3.ZERO, flat: float = 1.0) -> void:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = bottom
		mesh.top_radius = top
		mesh.height = height
		mesh.radial_segments = 12
		mesh.rings = 1
		_add(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0) * Basis.from_scale(Vector3(1, 1, flat)), at), color)

	func joint(name: String, at: Vector3, parent: String = "") -> void:
		var data: Array = []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = _points
		data[Mesh.ARRAY_NORMAL] = _normals
		data[Mesh.ARRAY_COLOR] = _colors
		data[Mesh.ARRAY_INDEX] = _indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		out.append({"name": name, "parent": parent, "at": at, "mesh": mesh})
		_points = PackedVector3Array()
		_normals = PackedVector3Array()
		_colors = PackedColorArray()
		_indices = PackedInt32Array()

	# --- bộ phận dùng chung ---
	func face(y: float, z: float, gap: float, eye: float = 0.045, blush: Color = Color("#FF9C9C")) -> void:
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * gap, y, z), Vector3(eye, eye * 1.3, eye * 0.6), DARK, Vector3(0, side * 18, 0), false)
			ball(Vector3(side * gap + eye * 0.3, y + eye * 0.5, z + eye * 0.5), Vector3.ONE * eye * 0.36, Color.WHITE, Vector3.ZERO, false)
			ball(Vector3(side * gap * 1.55, y - eye * 1.7, z - eye * 0.75), Vector3(eye * 0.95, eye * 0.55, eye * 0.4), blush, Vector3(0, side * 38, 0), false)

	func legs(color: Color, sock: Color, wide: float = 0.1, front: float = 0.12, back: float = -0.13, tall: float = 0.2, thick: float = 0.055) -> void:
		for i: int in 4:
			ball(Vector3(0, -tall * 0.4, 0), Vector3(thick, tall * 0.55, thick), color, Vector3.ZERO, false)
			ball(Vector3(0, -tall * 0.86, 0.012), Vector3(thick * 1.12, tall * 0.2, thick * 1.3), sock, Vector3.ZERO, false)
			joint("leg%d" % i, Vector3(wide if i % 2 == 0 else -wide, tall, front if i < 2 else back))

	func snout(color: Color, y: float, z: float, size: float = 1.0) -> void:
		ball(Vector3(0, y, z), Vector3(0.085, 0.062, 0.085) * size, color)
		ball(Vector3(0, y + 0.032 * size, z + 0.078 * size), Vector3(0.03, 0.022, 0.02) * size, DARK, Vector3.ZERO, false)

	# --- từng loài ---
	func _dog(fur: Color, pale: Color, scarf: Color, curl: bool) -> void:
		ball(Vector3.ZERO, Vector3(0.17, 0.16, 0.24), fur)
		ball(Vector3(0, -0.035, 0.06), Vector3(0.145, 0.135, 0.2), pale)
		ball(Vector3(0, 0.1, 0.15), Vector3(0.15, 0.055, 0.13), scarf, Vector3(18, 0, 0))
		ball(Vector3(0.05, 0.02, 0.255), Vector3(0.05, 0.075, 0.025), scarf, Vector3(-10, 0, 14), false)
		joint("body", Vector3(0, 0.28, 0))
		ball(Vector3(0, 0.1, 0), Vector3(0.25, 0.225, 0.22), fur)
		ball(Vector3(0, 0.035, 0.06), Vector3(0.215, 0.15, 0.185), pale)
		for side: float in [-1.0, 1.0]:
			cone(Vector3(side * 0.15, 0.33, -0.01), 0.085, 0.012, 0.17, fur, Vector3(0, 0, -side * 16), 0.6)
			cone(Vector3(side * 0.147, 0.322, 0.026), 0.05, 0.008, 0.11, Color("#F7B8A8"), Vector3(0, 0, -side * 16), 0.5)
			ball(Vector3(side * 0.095, 0.21, 0.175), Vector3(0.032, 0.02, 0.015), pale, Vector3(-20, side * 25, 0), false)
		if not curl:  # mặt nạ trắng của husky
			ball(Vector3(0, 0.15, 0.1), Vector3(0.16, 0.12, 0.13), pale)
			cone(Vector3(0, 0.255, 0.155), 0.03, 0.05, 0.12, fur, Vector3(-38, 0, 0), 0.5)
		face(0.115, 0.205, 0.105, 0.043)
		snout(pale, 0.03, 0.225)
		joint("head", Vector3(0, 0.17, 0.16), "body")
		if curl:
			ball(Vector3(0, 0.08, -0.03), Vector3(0.07, 0.11, 0.07), fur, Vector3(-25, 0, 0))
			ball(Vector3(0, 0.17, 0.02), Vector3(0.062, 0.065, 0.085), pale)
		else:
			ball(Vector3(0, 0.1, -0.07), Vector3(0.075, 0.16, 0.08), fur, Vector3(-30, 0, 0))
			ball(Vector3(0, 0.22, -0.13), Vector3(0.055, 0.08, 0.06), pale, Vector3(-30, 0, 0))
		joint("tail", Vector3(0, 0.07, -0.2), "body")
		legs(fur, pale)

	func _fox(fur: Color, pale: Color, sock: Color, ears: float) -> void:
		ball(Vector3.ZERO, Vector3(0.15, 0.14, 0.22), fur)
		ball(Vector3(0, -0.02, 0.09), Vector3(0.125, 0.125, 0.15), pale)
		joint("body", Vector3(0, 0.27, 0))
		ball(Vector3(0, 0.09, 0), Vector3(0.245, 0.2, 0.205), fur)
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * 0.12, 0.03, 0.085), Vector3(0.115, 0.095, 0.115), pale)
			cone(Vector3(side * 0.145, 0.24 + 0.09 * ears, -0.01), 0.085, 0.01, 0.2 * ears, fur, Vector3(0, 0, -side * 15), 0.55)
			cone(Vector3(side * 0.143, 0.225 + 0.085 * ears, 0.03), 0.055, 0.008, 0.14 * ears, pale if ears > 1.2 else sock, Vector3(0, 0, -side * 15), 0.4)
		face(0.1, 0.19, 0.105, 0.042)
		cone(Vector3(0, 0.025, 0.235), 0.075, 0.022, 0.13, pale, Vector3(90, 0, 0))
		ball(Vector3(0, 0.03, 0.305), Vector3(0.027, 0.022, 0.02), DARK, Vector3.ZERO, false)
		joint("head", Vector3(0, 0.16, 0.15), "body")
		ball(Vector3(0, 0.05, -0.15), Vector3(0.1, 0.1, 0.2), fur, Vector3(22, 0, 0))
		ball(Vector3(0, 0.125, -0.32), Vector3(0.075, 0.075, 0.1), pale, Vector3(22, 0, 0))
		joint("tail", Vector3(0, 0.02, -0.17), "body")
		legs(sock, sock, 0.085)

	func _alpaca() -> void:
		var wool := Color("#FBF1E4")
		var skin := Color("#E3C3A0")
		for puff: Array in [[Vector3.ZERO, 0.22], [Vector3(0.09, 0.07, 0.1), 0.14], [Vector3(-0.09, 0.07, 0.1), 0.14],
				[Vector3(0.09, 0.07, -0.11), 0.14], [Vector3(-0.09, 0.07, -0.11), 0.14], [Vector3(0, 0.12, 0), 0.15]]:
			ball(puff[0], Vector3.ONE * float(puff[1]), wool)
		ball(Vector3(0, 0.16, 0.0), Vector3(0.17, 0.09, 0.16), Color("#D8574E"), Vector3.ZERO)
		ball(Vector3(0, 0.18, 0.0), Vector3(0.175, 0.045, 0.165), Color("#F2C14E"), Vector3.ZERO)
		joint("body", Vector3(0, 0.36, 0))
		ball(Vector3(0, 0.05, 0), Vector3(0.115, 0.2, 0.115), wool)
		ball(Vector3(0, 0.28, 0.03), Vector3(0.175, 0.165, 0.165), wool)
		ball(Vector3(0, 0.255, 0.1), Vector3(0.14, 0.125, 0.115), skin)
		for puff: Vector3 in [Vector3(0, 0.44, 0.06), Vector3(0.08, 0.41, 0.03), Vector3(-0.08, 0.41, 0.03)]:
			ball(puff, Vector3.ONE * 0.085, wool)
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * 0.19, 0.38, 0.0), Vector3(0.04, 0.1, 0.03), wool, Vector3(0, 0, -side * 32), false)
		face(0.29, 0.195, 0.082, 0.034)
		snout(Color("#F6E0C6"), 0.215, 0.2, 0.8)
		joint("head", Vector3(0, 0.12, 0.17), "body")
		ball(Vector3.ZERO, Vector3.ONE * 0.075, wool)
		joint("tail", Vector3(0, 0.08, -0.22), "body")
		legs(wool, skin, 0.105, 0.11, -0.12, 0.24, 0.06)

	func _fawn() -> void:
		var fur := Color("#C98F5E")
		var pale := Color("#FFF0DC")
		var star := Color("#FFE37A")
		ball(Vector3.ZERO, Vector3(0.15, 0.145, 0.22), fur)
		ball(Vector3(0, -0.045, 0.04), Vector3(0.12, 0.11, 0.18), pale)
		for spot: Vector3 in [Vector3(0.09, 0.105, 0.03), Vector3(-0.09, 0.105, 0.05), Vector3(0.075, 0.115, -0.08), Vector3(-0.08, 0.11, -0.06), Vector3(0, 0.14, -0.02), Vector3(0.12, 0.05, -0.05), Vector3(-0.12, 0.05, -0.02)]:
			ball(spot, Vector3.ONE * 0.025, star, Vector3.ZERO, false)
		joint("body", Vector3(0, 0.36, 0))
		ball(Vector3(0, 0.0, -0.02), Vector3(0.075, 0.13, 0.08), fur, Vector3(20, 0, 0))
		ball(Vector3(0, 0.17, 0.02), Vector3(0.21, 0.185, 0.19), fur)
		ball(Vector3(0, 0.1, 0.09), Vector3(0.14, 0.09, 0.13), pale)
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * 0.235, 0.235, -0.02), Vector3(0.105, 0.05, 0.03), fur, Vector3(0, side * 15, side * 18))
			ball(Vector3(side * 0.24, 0.235, 0.002), Vector3(0.07, 0.03, 0.02), Color("#F7B8A8"), Vector3(0, side * 15, side * 18), false)
			cone(Vector3(side * 0.075, 0.38, 0.0), 0.02, 0.012, 0.13, star, Vector3(0, 0, -side * 14))
			ball(Vector3(side * 0.092, 0.455, 0.0), Vector3.ONE * 0.03, star, Vector3.ZERO, false)
			cone(Vector3(side * 0.115, 0.4, 0.0), 0.014, 0.01, 0.07, star, Vector3(0, 0, -side * 60))
		face(0.17, 0.19, 0.1, 0.044)
		snout(pale, 0.09, 0.2, 0.85)
		joint("head", Vector3(0, 0.15, 0.17), "body")
		ball(Vector3(0, 0.03, -0.02), Vector3(0.05, 0.07, 0.045), pale, Vector3(-30, 0, 0))
		joint("tail", Vector3(0, 0.07, -0.2), "body")
		legs(fur, Color("#6B4632"), 0.08, 0.11, -0.12, 0.27, 0.042)

	func _drakeling() -> void:
		var skin := Color("#E2553D")
		var belly := Color("#FFD78A")
		var horn := Color("#FFF0CF")
		ball(Vector3.ZERO, Vector3(0.165, 0.19, 0.16), skin)
		ball(Vector3(0, -0.015, 0.055), Vector3(0.12, 0.155, 0.12), belly)
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * 0.095, -0.17, 0.06), Vector3(0.06, 0.055, 0.085), skin, Vector3(15, 0, 0), false)
			ball(Vector3(side * 0.15, 0.02, 0.1), Vector3(0.035, 0.035, 0.07), skin, Vector3(25, side * -20, 0), false)
		joint("body", Vector3(0, 0.26, 0))
		ball(Vector3(0, 0.14, 0), Vector3(0.23, 0.205, 0.205), skin)
		ball(Vector3(0, 0.07, 0.13), Vector3(0.135, 0.085, 0.13), skin)
		ball(Vector3(0, 0.045, 0.14), Vector3(0.115, 0.06, 0.115), belly)
		for side: float in [-1.0, 1.0]:
			cone(Vector3(side * 0.115, 0.36, -0.05), 0.04, 0.008, 0.17, horn, Vector3(-28, 0, -side * 20))
			ball(Vector3(side * 0.225, 0.17, -0.05), Vector3(0.075, 0.04, 0.02), Color("#B53A2C"), Vector3(0, side * 25, side * 28), false)
			ball(Vector3(side * 0.045, 0.115, 0.248), Vector3(0.014, 0.011, 0.008), DARK, Vector3.ZERO, false)
		for i: int in 3:
			cone(Vector3(0, 0.335 - i * 0.075, -0.06 - i * 0.065), 0.035, 0.004, 0.09, belly, Vector3(-30 - i * 28, 0, 0), 0.6)
		face(0.17, 0.18, 0.12, 0.046)
		joint("head", Vector3(0, 0.15, 0.04), "body")
		for i: int in 4:
			ball(Vector3(0, -0.02 + i * i * 0.012, -0.05 - i * 0.075), Vector3.ONE * (0.085 - i * 0.015), skin, Vector3.ZERO, false)
		cone(Vector3(0, 0.12, -0.36), 0.065, 0.004, 0.13, belly, Vector3(-60, 0, 0), 0.4)
		joint("tail", Vector3(0, -0.09, -0.12), "body")
		for side: int in 2:
			var s: float = 1.0 if side == 0 else -1.0
			ball(Vector3(s * 0.16, 0.05, 0), Vector3(0.18, 0.1, 0.012), Color("#FFA64D"), Vector3(0, 0, s * 18))
			ball(Vector3(s * 0.13, 0.115, 0), Vector3(0.17, 0.022, 0.022), Color("#B53A2C"), Vector3(0, 0, s * 26), false)
			for k: int in 3:
				cone(Vector3(s * (0.1 + k * 0.085), -0.035 + k * 0.035, 0), 0.035, 0.002, 0.075, Color("#FFA64D"), Vector3(180, 0, s * -12), 0.3)
			joint("wing%d" % side, Vector3(s * 0.1, 0.08, -0.11), "body")

	func _octopus() -> void:
		var skin := Color("#FF8FA8")
		var pale := Color("#FFD3DC")
		ball(Vector3(0, 0.12, -0.01), Vector3(0.25, 0.25, 0.235), skin)
		ball(Vector3(0, -0.02, 0), Vector3(0.19, 0.11, 0.18), skin)
		for spot: Vector3 in [Vector3(0.12, 0.31, 0.05), Vector3(-0.07, 0.345, 0.03), Vector3(-0.16, 0.27, 0.03)]:
			ball(spot, Vector3(0.036, 0.028, 0.036), pale, Vector3.ZERO, false)
		# mũ hải tặc tí hon
		ball(Vector3(0.05, 0.37, -0.01), Vector3(0.14, 0.03, 0.12), Color("#33304A"), Vector3(0, 0, -12))
		ball(Vector3(0.055, 0.4, -0.01), Vector3(0.085, 0.07, 0.08), Color("#33304A"), Vector3(0, 0, -12))
		ball(Vector3(0.06, 0.41, 0.066), Vector3(0.026, 0.026, 0.012), Color("#FFE37A"), Vector3.ZERO, false)
		face(0.09, 0.215, 0.105, 0.05)
		ball(Vector3(0, 0.035, 0.225), Vector3(0.03, 0.025, 0.02), Color("#D9607C"), Vector3.ZERO, false)
		joint("body", Vector3(0, 0.2, 0))
		for i: int in 6:
			var angle: float = TAU * i / 6.0 + PI / 6.0
			var way := Vector3(sin(angle), 0, cos(angle))
			ball(way * 0.045 + Vector3(0, -0.04, 0), Vector3.ONE * 0.068, skin, Vector3.ZERO, false)
			ball(way * 0.1 + Vector3(0, -0.085, 0), Vector3.ONE * 0.056, skin, Vector3.ZERO, false)
			ball(way * 0.165 + Vector3(0, -0.095, 0), Vector3.ONE * 0.045, pale, Vector3.ZERO, false)
			joint("arm%d" % i, way * 0.11 + Vector3(0, -0.05, 0), "body")

	func _wisp() -> void:
		var core := Color("#D9FFE9")
		var glow := Color("#7FF0BE")
		ball(Vector3(0, 0.05, 0), Vector3(0.19, 0.185, 0.18), glow)
		cone(Vector3(0.0, 0.27, -0.02), 0.13, 0.015, 0.26, glow, Vector3(-10, 0, -8))
		ball(Vector3(0.035, 0.42, -0.055), Vector3.ONE * 0.03, glow, Vector3.ZERO, false)
		ball(Vector3(0, 0.035, 0.05), Vector3(0.15, 0.135, 0.15), core)
		for side: float in [-1.0, 1.0]:
			ball(Vector3(side * 0.2, 0.0, 0.03), Vector3(0.05, 0.035, 0.035), glow, Vector3(0, 0, side * 25), false)
			ball(Vector3(side * 0.09, 0.25, 0.06), Vector3(0.085, 0.022, 0.045), Color("#58B368"), Vector3(0, side * -25, side * 25), false)
		face(0.055, 0.19, 0.075, 0.038, Color("#FFB7A8"))
		joint("body", Vector3(0, 0.2, 0))
		ball(Vector3(0, -0.02, 0), Vector3(0.09, 0.075, 0.09), glow, Vector3.ZERO, false)
		ball(Vector3(0, -0.12, -0.03), Vector3(0.055, 0.05, 0.055), glow, Vector3.ZERO, false)
		ball(Vector3(0, -0.2, -0.015), Vector3(0.03, 0.03, 0.03), glow, Vector3.ZERO, false)
		joint("tail", Vector3(0, -0.13, -0.02), "body")

	func _slime(skin: Color, spores: bool) -> void:
		ball(Vector3(0, -0.02, 0), Vector3(0.27, 0.21, 0.255), skin)
		ball(Vector3(0, -0.13, 0), Vector3(0.285, 0.08, 0.27), skin.darkened(0.12))
		ball(Vector3(-0.11, 0.1, 0.12), Vector3(0.05, 0.03, 0.025), skin.lightened(0.65), Vector3(-35, -30, 20), false)
		if spores:
			ball(Vector3(0, 0.19, -0.01), Vector3(0.07, 0.09, 0.07), Color("#FFF1DA"))
			ball(Vector3(0, 0.27, -0.01), Vector3(0.19, 0.1, 0.18), Color("#E0566A"))
			for spot: Vector3 in [Vector3(0.09, 0.335, 0.05), Vector3(-0.08, 0.34, 0.04), Vector3(0.0, 0.365, -0.05), Vector3(-0.145, 0.295, 0.08), Vector3(0.02, 0.315, 0.13)]:
				ball(spot, Vector3(0.033, 0.024, 0.033), Color("#FFF1DA"), Vector3.ZERO, false)
			cone(Vector3(0.2, 0.13, -0.06), 0.02, 0.025, 0.09, Color("#FFF1DA"), Vector3(0, 0, -28))
			ball(Vector3(0.225, 0.175, -0.06), Vector3(0.055, 0.035, 0.055), Color("#F2A74B"), Vector3(0, 0, -28), false)
		else:
			cone(Vector3(0, 0.215, -0.01), 0.075, 0.01, 0.14, skin, Vector3(-8, 0, 0))
			# vỏ sò cài đầu
			for i: int in 5:
				ball(Vector3(0.135 + (i - 2) * 0.026, 0.185 - absf(i - 2) * 0.012, 0.075), Vector3(0.017, 0.05, 0.016), Color("#FFC9A8"), Vector3(0, 0, -(i - 2) * 17 - 25), false)
		face(0.01, 0.235, 0.1, 0.045)
		ball(Vector3(0, -0.045, 0.248), Vector3(0.028, 0.018, 0.014), DARK, Vector3.ZERO, false)
		joint("body", Vector3(0, 0.21, 0))
