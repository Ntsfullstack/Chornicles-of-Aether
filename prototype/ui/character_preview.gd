class_name CharacterPreview
extends SubViewportContainer
## Xem nhân vật 3D trong menu (thế giới 3D riêng). Kéo ngang để xoay.

var viewport := SubViewport.new()
var pivot := Node3D.new()
var character: KayKitCharacter
var _dragging := false
var camera: Camera3D


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#9AA3C8")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_color = Color("#FFF0D6")
	viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 160, 0)
	rim.light_color = Color("#6FE3FF")
	rim.light_energy = 0.7
	viewport.add_child(rim)
	var cam := Camera3D.new()
	camera = cam
	cam.fov = 30.0
	cam.position = Vector3(0, 1.25, 6.2)
	cam.rotation_degrees.x = -6.0
	viewport.add_child(cam)
	viewport.add_child(pivot)
	# Bệ tròn dưới chân.
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.2
	cyl.height = 0.12
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8B5A2B")  # bệ gỗ
	mat.emission_enabled = true
	mat.emission = Color("#5A3519") * 0.2
	mat.metallic = 0.35
	mat.roughness = 0.42
	disc.material_override = mat
	disc.position.y = -0.06
	pivot.add_child(disc)


func setup(model_path: String, texture_path: String = "") -> void:
	if character != null and is_instance_valid(character):
		character.queue_free()
	character = KayKitCharacter.new()
	pivot.add_child(character)
	character.configure(model_path, texture_path)
	character.play("Idle_A")
	pivot.rotation_degrees.y = -20.0


func set_weapon(item: ItemData, entry: Dictionary = {}) -> void:
	if character == null:
		return
	character.clear_weapons()
	if item != null and item.model_path != "":
		var equipment: Dictionary = entry if not entry.is_empty() else {"item": item}
		character.equip_forged_weapon(WeaponForge.for_entry(equipment), item.hold_scale)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotation.y += event.relative.x * 0.012
