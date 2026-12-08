extends SceneTree
## Soát kích thước đạn phép so với vụ nổ (CẦN cửa sổ): chụp 5 thời điểm mỗi chiêu, có Knight làm thước.
##   godot --path . --resolution 960x540 --script res://tools/_review_projectile_fx.gd -- <thư_mục> id1,id2,...
## id dạng "legacy:fire_bolt" chạy SkillVFX.class_skill; id khác chạy biến thể SkillFxKit.

const TIMES := [0.12, 0.3, 0.5, 0.75, 1.1]

func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var ids: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["legacy:fire_bolt"])
	if args.size() > 1 and args[1].begins_with("@"):
		ids = FileAccess.get_file_as_string(args[1].substr(1)).strip_edges().split(",")
	var times: Array = TIMES
	if args.size() > 2:
		times = []
		for t: String in args[2].split(","):
			times.append(float(t))
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#1d2430")
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.glow_enabled = true
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	world.add_child(sun)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 0.2, 40)
	shape.shape = box
	shape.position.y = -0.1
	floor_body.add_child(shape)
	world.add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#3a4a3c")
	floor_mesh.material_override = floor_mat
	world.add_child(floor_mesh)
	# Người chơi giả (thước đo cao ~1.8 m) đứng ở gốc, nhìn về -Z; mục tiêu cách 7 m.
	var player := Node3D.new()
	world.add_child(player)
	var hero := (load("res://assets/kaykit/adventurers/characters/Mage.glb") as PackedScene).instantiate() as Node3D
	player.add_child(hero)
	hero.rotation.y = PI
	var dummy := (load("res://assets/kaykit/adventurers/characters/Knight.glb") as PackedScene).instantiate() as Node3D
	world.add_child(dummy)
	dummy.position = Vector3(0, 0, -7)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(9.0, 5.0, -3.5) if OS.get_environment("REVIEW_CAM") != "behind" else Vector3(1.5, 11.0, 3.0)
	cam.look_at(Vector3(0, 1.0, -3.5))
	var stage := Node3D.new()
	world.add_child(stage)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 20)
	label.position = Vector2(12, 8)
	var layer := CanvasLayer.new()
	layer.add_child(label)
	root.add_child(layer)
	await create_timer(0.5).timeout
	for id: String in ids:
		var started: float = Time.get_ticks_msec() / 1000.0
		if id.begins_with("legacy:"):
			SkillVFX.class_skill(stage, player, id.substr(7), Vector3(0, 0, -7), hero)
		else:
			var info := SkillFxKit.info(id)
			SkillFxKit.play(stage, id, Vector3.ZERO, 0.0, str(info.get("element", "fire")), 1.0, -1.0, Vector3(0, 0, -7))
		for t: float in times:
			var now: float = Time.get_ticks_msec() / 1000.0 - started
			if t > now:
				await create_timer(t - now).timeout
			label.text = "%s  t=%.2fs" % [id, t]
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%.2f.png" % [id.replace(":", "_"), t]))
		await create_timer(1.0).timeout
		for c in stage.get_children():
			c.queue_free()
		await process_frame
	print("[review_projectile_fx] done")
	quit()
