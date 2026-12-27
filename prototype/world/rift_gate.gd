extends Node3D
## Khe nứt Vực Thẳm: vết rách dọc phát sáng, có mảnh vỡ lơ lửng quanh. Đứng ở cả hai đầu (Sa Mạc và Vực Thẳm).

const VIOLET := Color("#B07CFF")
const HEIGHT := 4.6
const SHARDS := 9

var _bits: Array[MeshInstance3D] = []
var _time: float = 0.0


func _ready() -> void:
	var tear := MeshInstance3D.new()
	tear.name = "Tear"
	var quad := QuadMesh.new()
	quad.size = Vector2(4.8, HEIGHT)
	tear.mesh = quad
	tear.position.y = HEIGHT * 0.5 + 0.1
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/shared/abyss_rift.gdshader")
	tear.material_override = material
	add_child(tear)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#3A2F66")
	stone.emission_enabled = true
	stone.emission = VIOLET
	stone.emission_energy_multiplier = 0.35
	for i: int in SHARDS:
		var bit := MeshInstance3D.new()
		var shape := PrismMesh.new()
		shape.size = Vector3(0.28, 0.5, 0.2) * (0.7 + 0.25 * float(i % 3))
		bit.mesh = shape
		bit.material_override = stone
		add_child(bit)
		_bits.append(bit)
	var light := OmniLight3D.new()
	light.light_color = VIOLET
	light.light_energy = 1.7
	light.omni_range = 8.0
	light.position = Vector3(0, 2.4, 0.8)
	add_child(light)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for i: int in _bits.size():
		var angle: float = TAU * float(i) / float(SHARDS) + _time * 0.22
		_bits[i].position = Vector3(cos(angle) * 2.25, HEIGHT * 0.5 + sin(angle) * 2.35 + sin(_time * 1.3 + i) * 0.12, 0.1)
		_bits[i].rotation = Vector3(_time * 0.4 + i, i * 1.7, angle)
