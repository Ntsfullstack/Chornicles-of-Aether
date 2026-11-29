class_name WeaponPreview
extends SubViewportContainer

var _viewport: SubViewport
var _pivot: Node3D
var _model: Node3D


func _ready() -> void:
	if _viewport != null:
		return
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	add_child(_viewport)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#F1E2DA")
	world.environment.ambient_light_energy = 0.7
	_viewport.add_child(world)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	_viewport.add_child(light)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.45
	camera.position = Vector3(0.0, 0.0, 4.0)
	_viewport.add_child(camera)
	camera.current = true
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	var spin: Tween = _pivot.create_tween().set_loops()
	spin.tween_property(_pivot, "rotation:y", TAU, 6.5).from(0.0)


func show_weapon(data: Dictionary) -> void:
	if _viewport == null:
		_ready()
	if _model != null:
		_model.free()
	_model = WeaponForge.build(data)
	_pivot.add_child(_model)
	var mesh: MeshInstance3D = _model.get_child(0) as MeshInstance3D
	var box: AABB = mesh.transform * mesh.get_aabb()
	var axis: int = box.get_longest_axis_index()
	if axis == Vector3.AXIS_X:
		_model.rotation.z = PI * 0.5
	elif axis == Vector3.AXIS_Z:
		_model.rotation.x = PI * 0.5
	_model.scale = Vector3.ONE * (1.9 / box.size[axis])
	_model.position = -(_model.basis * box.get_center())
