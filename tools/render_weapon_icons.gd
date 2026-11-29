extends SceneTree
## Godot window tool. Pass a separate output directory after --.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Usage: render_weapon_icons.gd -- <output_dir>")
		quit(2)
		return
	var out_dir: String = args[0]
	if DirAccess.make_dir_recursive_absolute(out_dir) != OK:
		quit(2)
		return
	var container: Control = Control.new()
	container.size = Vector2(256.0, 256.0)
	root.add_child(container)
	var preview: WeaponPreview = WeaponPreview.new()
	preview.size = container.size
	container.add_child(preview)
	for recipe: Dictionary in WeaponForge.recipes():
		preview.show_weapon(recipe)
		await RenderingServer.frame_post_draw
		var image: Image = preview.get_child(0).get_texture().get_image()
		if image.save_png(out_dir.path_join(str(recipe["id"]) + ".png")) != OK:
			quit(1)
			return
	quit()
