extends SceneTree
## godot --path . --resolution 1280x720 --script res://tools/_review_r2.gd -- C:/tmp/art-audit/r2-before

const MainScene := preload("res://prototype/prototype_main.tscn")
const SHOTS := [
	["01_cong_dong", Vector3(42.0, 0.0, 3.0), Vector3(-12.0, 11.0, 12.0), Vector3(20.0, 1.5, 0.0)],
	["02_ben_cang", Vector3(132.0, 0.0, 2.0), Vector3(-16.0, 14.0, 16.0), Vector3(18.0, 0.5, 0.0)],
	["03_hai_dang", Vector3(156.0, 0.0, -24.0), Vector3(-18.0, 15.0, 18.0), Vector3(8.0, 5.0, -4.0)],
	["04_bai_hai_tac", Vector3(142.0, 0.0, 42.0), Vector3(-14.0, 12.0, 15.0), Vector3(10.0, 1.0, 2.0)],
	["05_nong_trai", Vector3(82.0, 0.0, 32.0), Vector3(-12.0, 12.0, 16.0), Vector3(6.0, 1.5, -2.0)],
	["06_phao_dai_hai_quan", Vector3(95.0, 0.0, -22.0), Vector3(-12.0, 12.0, 16.0), Vector3(4.0, 2.0, -4.0)],
]
const Layout := preload("res://prototype/world/regions/r2_layout.gd")

func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		push_error("Chạy với cửa sổ và truyền thư mục ảnh sau --")
		quit(1)
		return
	var dir := ProjectSettings.globalize_path(OS.get_cmdline_user_args()[0])
	DirAccess.make_dir_recursive_absolute(dir)
	var router := root.get_node_or_null("Router")
	if router != null:
		router._busy = true
	var game: Node = MainScene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game._set_hud_visible(false)
	var actor: PrototypePlayer = game.player
	actor.set_physics_process(false)
	var camera: Camera3D = game.camera_rig
	# Set coastal daylight mood so lighting matches gameplay in R2
	if game.has_method("_update_forest_mood"):
		game._update_forest_mood(2.0, false, true)
	for shot: Array in SHOTS:
		var base: Vector3 = shot[1]
		base.y = Layout.baked_height(Vector2(base.x, base.z))
		actor.global_position = base + Vector3.UP * 0.2
		if game.r2_root != null and game.r2_root.streamer != null:
			game.r2_root.streamer.update_position(base)
		camera.global_position = base + Vector3(shot[2])
		camera.look_at(base + Vector3(shot[3]))
		for _i in 20:
			if game.r2_root != null and game.r2_root.streamer != null:
				game.r2_root.streamer.update_position(base)
			await process_frame
			await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var out_path := dir.path_join(str(shot[0]) + ".png")
		img.save_png(out_path)
		print("[review_r2] %s fps=%d calls=%d primitives=%d objects=%d" % [
			shot[0],
			int(Performance.get_monitor(Performance.TIME_FPS)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		])
	quit(0)
