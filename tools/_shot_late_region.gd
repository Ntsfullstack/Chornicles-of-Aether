extends SceneTree
## Chụp một vùng thêm sau (R10+) trong game, mỗi điểm mốc một ảnh:
##   godot --path . --resolution 1280x720 --script res://tools/_shot_late_region.gd -- r10_glass <thư_mục> [poi…]

func _initialize() -> void:
	SaveSystem.enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 5:
		await process_frame
	game.char_stats.level = 100
	for id: String in args.slice(2):
		var at: Vector3 = game.world_data.poi_position(id) + Vector3(2.5, 1.0, 3.5)
		game.player.global_position = at
		game._load_forest_floor()
		game.camera_rig.global_position = at + Vector3(0, 13.8, 16.4)
		await create_timer(2.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(id + ".png"))
	print("[shot_late] ok")
	quit()
