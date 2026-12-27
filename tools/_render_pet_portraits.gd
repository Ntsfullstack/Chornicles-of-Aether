extends SceneTree
## Chụp chân dung thú đồng hành → assets/ui/pets/<id>.png (256×256, nền trong). Cần cửa sổ:
##   godot --path . --resolution 1280x720 --script res://tools/_render_pet_portraits.gd [-- id...]

const OUT := "res://assets/ui/pets/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var view := SubViewport.new()
	view.size = Vector2i(256, 256)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#C8C2D6")
	world.environment.ambient_light_energy = 0.55
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 0.9
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30.0
	view.add_child(camera)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var pets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/progression/pets.json"))["pets"]
	for id: String in pets:
		if not only.is_empty() and id not in only:
			continue
		var pet: Node3D = load("res://prototype/vfx/pet_model.gd").new()
		pet.setup(id)
		view.add_child(pet)
		for frame: int in 8:
			await process_frame
		var box := AABB()
		for mesh: MeshInstance3D in pet.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh != null and mesh.is_visible_in_tree():
				var part: AABB = mesh.global_transform * mesh.get_aabb()
				box = part if box.size == Vector3.ZERO else box.merge(part)
		print("[pet] %s size=%s center=%s" % [id, box.size, box.get_center()])
		var radius: float = maxf(box.size.y * 0.62, maxf(box.size.x, box.size.z) * 0.55)
		camera.global_position = box.get_center() + Vector3(0, radius * 0.4, radius / tan(deg_to_rad(15.0)) * 1.1).rotated(Vector3.UP, deg_to_rad(30.0))
		camera.look_at(box.get_center(), Vector3.UP)
		for frame: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		pet.free()
	quit()
