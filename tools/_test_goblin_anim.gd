extends SceneTree
## Kiểm thử import & animation thật của ENV_Monster_HoodedGoblin_01.glb bằng KayKitCharacter.
## Chạy: godot --path . --resolution 640x640 --script res://tools/_test_goblin_anim.gd -- C:/tmp/goblin-anim-test

const MODEL_PATH := "res://assets/custom/monsters/ENV_Monster_HoodedGoblin_01.glb"
const DAGGER_PATH := "res://assets/kaykit/adventurers/props/dagger.gltf"

const CLIPS := [
	["01_idle", "Idle_A", 0.35],
	["02_run", "Running_A", 0.25],
	["03_attack_chop", "Melee_1H_Attack_Chop", 0.42],
	["04_attack_slice", "Melee_1H_Attack_Slice_Diagonal", 0.45],
	["05_hit", "Hit_A", 0.30],
	["06_death", "Death_A", 0.85],
]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out_dir := "C:/tmp/goblin-anim-test"
	if not OS.get_cmdline_user_args().is_empty():
		out_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2C3440")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#A8BCE0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_color = Color("#FFF2DC")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	root.add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := CylinderMesh.new()
	plane.top_radius = 2.6
	plane.bottom_radius = 2.8
	plane.height = 0.14
	ground.mesh = plane
	ground.position = Vector3(0.0, -0.07, 0.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("#5E8C3B")
	gmat.roughness = 0.92
	ground.material_override = gmat
	root.add_child(ground)

	var goblin := KayKitCharacter.new()
	root.add_child(goblin)
	var ok := goblin.configure(MODEL_PATH)
	print("[goblin_test] configure_ok=%s rig=%s" % [str(ok), goblin.animation_rig])
	if not ok:
		push_error("Failed to configure Hooded Goblin!")
		quit(1)
		return

	var skel := goblin._find_skeleton(goblin.model)
	print("[goblin_test] skeleton=%s bones=%d" % [skel.name if skel else "NULL", skel.get_bone_count() if skel else 0])
	if ResourceLoader.exists(DAGGER_PATH):
		goblin.attach_weapon("r", DAGGER_PATH, 0.9)

	var cam := Camera3D.new()
	cam.position = Vector3(1.45, 1.55, 2.75)
	cam.fov = 42.0
	root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)
	cam.current = true

	var tile_images: Array[Image] = []
	for item: Array in CLIPS:
		var tag := str(item[0])
		var clip := str(item[1])
		var frac := float(item[2])
		var full := goblin._resolve_animation(clip)
		var anim: Animation = goblin.animation_player.get_animation(full) if not full.is_empty() else null
		if anim == null:
			push_error("[goblin_test] missing clip: %s" % clip)
			continue
		goblin.animation_player.play(full, 0.0)
		goblin.animation_player.seek(anim.length * frac, true)
		goblin.animation_player.pause()
		await process_frame
		await process_frame
		await process_frame
		var img := root.get_texture().get_image()
		var p := out_dir + "/" + tag + ".png"
		img.save_png(p)
		tile_images.append(img)
		print("[goblin_test] %s -> clip=%s (len=%.2fs @ %.2fs) saved=%s" % [tag, full, anim.length, anim.length * frac, p])

	# Stitch 3x2 contact sheet (960x640) for crisp side-by-side inspection
	if tile_images.size() == 6:
		var tw := 320
		var th := 320
		var sheet := Image.create(tw * 3, th * 2, false, Image.FORMAT_RGBA8)
		for idx in 6:
			var im := tile_images[idx].duplicate() as Image
			im.convert(Image.FORMAT_RGBA8)
			im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i((idx % 3) * tw, (idx / 3) * th))
		var grid_path := out_dir + "/goblin_anim_grid.png"
		sheet.save_png(grid_path)
		print("[goblin_test] grid=%s" % grid_path)

	quit(0)
