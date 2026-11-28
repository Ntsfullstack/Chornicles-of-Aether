extends SceneTree
## Xem thử KenneyFX trên nền cỏ: godot --path . --script res://tools/kenney_preview.gd -- <dir>
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	w.add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#6DB04F")
	g.material_override = gm
	w.add_child(g)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 13, 14)
	w.add_child(cam)
	cam.look_at(Vector3(0, 0, 0.5))
	cam.current = true
	var teal := Color("#6FE3FF")
	KenneyFX.sigil(w, Vector3(-6, 0, -2), teal, 2.2, 3.0, "magic_02")
	KenneyFX.sigil(w, Vector3(0, 0, -2), Color("#B07CFF"), 2.2, 3.0, "symbol_01")
	KenneyFX.sigil(w, Vector3(6, 0, -2), Color("#F3D58A"), 2.2, 3.0, "magic_04")
	KenneyFX.slash_arc(w, Vector3(-6, 0.8, 3), 0.0, teal, 3.2, 1.2, "slash_03")
	KenneyFX.puff(w, Vector3(0, 0, 3), Color(1, 1, 1, 0.9), 8, "white_puff", 1.4, 1.4, 1.2)
	KenneyFX.sparks(w, Vector3(6, 0.5, 3), Color("#FFD24A"), "star_06", 20, 1.4, 4.0, 0.6)
	KenneyFX.flash(w, Vector3(3, 1.0, 6), Color("#FF8A3B"), 3.0, "explosion", 1.4)
	KenneyFX.sprite(w, "twirl_02", Vector3(-3, 0, 6), teal, 3.0, 1.4, true, 1.3, 1.0)
	await create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("kenney_preview.png"))
	quit()
