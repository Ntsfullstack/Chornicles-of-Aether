extends SceneTree
## Bảng tra texture Kenney có tên: godot --path . --script res://tools/kenney_catalog.gd -- <file.png>
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var names: Array = []
	for f in DirAccess.get_files_at("res://assets/vfx/kenney_particles"):
		if f.ends_with(".png"):
			names.append(f.get_basename())
	names.sort()
	var bg := ColorRect.new()
	bg.color = Color("#2A2F3A")
	bg.size = Vector2(1920, 1080)
	root.add_child(bg)
	var cols := 12
	var cell := Vector2(160, 135)
	for i in names.size():
		var p := Vector2(float(i % cols) * cell.x, float(i / cols) * cell.y)
		var tr := TextureRect.new()
		tr.texture = load("res://assets/vfx/kenney_particles/%s.png" % names[i])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = p + Vector2(30, 4)
		tr.size = Vector2(100, 100)
		bg.add_child(tr)
		var l := Label.new()
		l.text = names[i]
		l.position = p + Vector2(4, 106)
		l.add_theme_font_size_override("font_size", 18)
		bg.add_child(l)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
