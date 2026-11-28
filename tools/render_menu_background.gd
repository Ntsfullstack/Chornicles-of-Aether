extends SceneTree
## Render ảnh nền menu chính từ chính làng trong game (renderer thật, CẦN cửa sổ):
##   godot --path . --resolution 1920x1080 --script res://tools/render_menu_background.gd -- [thư_mục_thử]
## Không có đối số -> ghi assets/ui/menu/menu_background.png (góc máy số 0).
## Có thư mục -> chụp mọi góc máy trong SHOTS để chọn.

const SHOTS := [
	# [vị trí camera, điểm nhìn, vị trí nhân vật, fov]
	[Vector3(-12.0, 10.0, 19.0), Vector3(2.0, 0.0, -8.0), Vector3(-2.5, 0.0, 6.5), 42.0],
	[Vector3(13.0, 11.0, 20.0), Vector3(-1.0, 0.0, -6.0), Vector3(3.0, 0.0, 6.0), 42.0],
	[Vector3(4.0, 7.5, 18.0), Vector3(0.0, 1.0, -14.0), Vector3(1.0, 0.0, 9.0), 45.0],
	[Vector3(18.0, 14.0, 4.0), Vector3(-4.0, 0.0, -10.0), Vector3(5.0, 0.0, -2.0), 40.0],
]

func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var trial_dir: String = args[0] if args.size() > 0 else ""
	var router := root.get_node_or_null("/root/Router")
	if router != null:
		router._busy = true
		router.params = {"character_id": "rogue"}
	var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.5).timeout
	# Ẩn HUD, quái, người chơi gameplay; chỉ giữ thế giới.
	for child in scene.get_children():
		if child is CanvasLayer:
			child.visible = false
	for e in scene.enemies:
		if is_instance_valid(e):
			e.visible = false
	scene.player.visible = false
	for l in scene.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = false
	scene.set_process(false)
	_sunset(scene)
	var hero: KayKitCharacter = KayKitCharacter.new()
	scene.add_child(hero)
	var d := CharacterDB.get_def("rogue")
	hero.configure(d.model, d.texture)
	hero.attach_weapon("r", ItemDB.get_item("dagger_traveler").model_path, 0.55)
	hero.play("Idle_B")
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.current = true
	var shots: Array = SHOTS if trial_dir != "" else [SHOTS[0]]
	if trial_dir != "":
		DirAccess.make_dir_recursive_absolute(trial_dir)
	for i in shots.size():
		var s: Array = shots[i]
		cam.global_position = s[0]
		cam.fov = s[3]
		cam.look_at(s[1], Vector3.UP)
		hero.global_position = s[2]
		# Nhân vật quay lưng về camera, nhìn về phía điểm nhìn.
		var to_target: Vector3 = (s[1] as Vector3) - (s[2] as Vector3)
		hero.rotation.y = atan2(to_target.x, to_target.z)
		await create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path: String = trial_dir.path_join("menu_bg_%d.png" % i) if trial_dir != "" else "res://assets/ui/menu/menu_background.png"
		img.save_png(path if trial_dir != "" else ProjectSettings.globalize_path(path))
		print("[menu_bg] saved ", path)
	quit()

## Hoàng hôn ấm: mặt trời thấp màu cam, trời tím-hồng, sương ấm, đom đóm có sẵn trong cảnh.
func _sunset(scene: Node) -> void:
	var env: Environment = scene.world_environment
	if env != null:
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
		if sky_mat != null:
			sky_mat.sky_top_color = Color("#3B2A55")
			sky_mat.sky_horizon_color = Color("#F2A774")
			sky_mat.ground_horizon_color = Color("#B9786A")
			sky_mat.ground_bottom_color = Color("#3A2A3E")
			sky_mat.sun_angle_max = 30.0
			sky_mat.sun_curve = 0.15
		env.ambient_light_color = Color("#B08AA0")
		env.ambient_light_energy = 0.5
		env.fog_light_color = Color("#D99A82")
		env.fog_density = 0.0035
		env.glow_enabled = true
		env.glow_intensity = 0.6
		env.glow_bloom = 0.15
	var sun: DirectionalLight3D = scene.sun_light
	if sun != null:
		sun.rotation_degrees = Vector3(-24.0, 140.0, 0.0)
		sun.light_color = Color("#FFB070")
		sun.light_energy = 1.25
