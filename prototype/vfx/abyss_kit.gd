class_name AbyssKit
extends MonsterKit
## Quái Vực Thẳm: thân và vũ khí nhuộm một màu bóng đêm (giữ sáng tối của màu gốc).
## `eclipse` = vẻ của Nyx: khuôn mặt tối có hai mắt sáng, vầng nhật thực gai sau đầu.

@export var shade := Color(0.55, 0.42, 1.0)
@export var eclipse := false


func _ready() -> void:
	super()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		for surface: int in part.mesh.get_surface_count():
			var material := part.get_active_material(surface) as ShaderMaterial
			if material != null and material.shader == CharacterMesh.TOON:
				material.set_shader_parameter("character_vertex_color", true)
				material.set_shader_parameter("kit_recolor", 1.0)
				material.set_shader_parameter("character_tint", shade)
	if eclipse:
		_add_eclipse()


func _add_eclipse() -> void:
	var skeleton := _find_skeleton(model)
	var socket := BoneAttachment3D.new()
	socket.bone_name = "head"
	skeleton.add_child(socket)
	var dark := _flat(Color("#0B0718"))
	var bright := _flat(glow)
	var face := SphereMesh.new()
	face.radius = 0.36
	face.height = 0.68
	_part(socket, face, dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0.04)))
	var eye := SphereMesh.new()
	eye.radius = 0.055
	eye.height = 0.15
	eye.radial_segments = 8
	eye.rings = 4
	for side: float in [-1.0, 1.0]:
		_part(socket, eye, bright, Transform3D(Basis(Vector3.BACK, side * 0.45), Vector3(side * 0.13, 0.43, 0.385)))
	# Nhật thực: đĩa đen, vành sáng, gai toả đều.
	var center := Vector3(0, 0.62, -0.62)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.72
	disc.bottom_radius = 0.72
	disc.height = 0.03
	_part(socket, disc, dark, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), center))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.80
	ring.rings = 32
	ring.ring_segments = 6
	_part(socket, ring, bright, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), center))
	for i: int in 12:
		var angle: float = TAU * float(i) / 12.0
		var spike := PrismMesh.new()
		spike.size = Vector3(0.13, 0.5 if i % 3 == 0 else 0.26, 0.05)
		var away := Vector3(sin(angle), cos(angle), 0.0)
		_part(socket, spike, bright, Transform3D(Basis(Vector3.BACK, -angle), center + away * (0.84 + spike.size.y * 0.5)))


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _part(socket: Node3D, mesh: Mesh, material: Material, at: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	socket.add_child(node)
