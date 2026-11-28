extends SceneTree
## Chụp bảng xem trước toàn bộ hiệu ứng Binbun trên nền cỏ, góc camera như game.
## godot --path . --script res://tools/binbun_preview.gd -- <dir>
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var paths: Array[String] = []
	_collect("res://assets/BinbunVFX_Vol2", paths)
	_collect("res://assets/BinbunVFX", paths)
	paths.sort()
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9BC4E2")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8C91B8")
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#6DB04F")
	ground.material_override = gm
	world.add_child(ground)
	var cols := 9
	var spacing := 4.0
	var labels: Array = []
	for i in paths.size():
		var x := (float(i % cols) - 4.0) * spacing
		var z := (float(i / cols) - 3.0) * spacing
		var fx: Node3D = (load(paths[i]) as PackedScene).instantiate()
		fx.position = Vector3(x, 0.05, z)
		world.add_child(fx)
		if "one_shot" in fx:
			fx.one_shot = false
		if fx.has_method("play"):
			fx.play()
		var l := Label3D.new()
		l.text = "%d %s" % [i, paths[i].get_file().get_basename().replace("vfx_", "")]
		l.font_size = 40
		l.outline_size = 10
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(x, 0.1, z + 2.0)
		world.add_child(l)
		print(i, " ", paths[i])
	var cam := Camera3D.new()
	cam.position = Vector3(0, 30, 30)
	cam.fov = 50
	world.add_child(cam)
	cam.look_at(Vector3(0, 0, 1), Vector3.UP)
	cam.current = true
	for t in [0.25, 0.5, 0.9]:
		await create_timer(t if t == 0.25 else 0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("binbun_%s.png" % str(t)))
	quit()

func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn") and dir.contains("/effects"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)
