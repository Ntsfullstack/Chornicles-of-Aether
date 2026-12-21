extends SceneTree
## Chụp icon 256×256 nền trong suốt cho mọi vật phẩm trong ItemDB từ model 3D KayKit.
## Chạy CÓ cửa sổ (cần GPU):
##   godot --path . --script res://tools/bake_item_icons.gd
## Kết quả: res://prototype/icons/items/<id>.png (sau đó chạy --import).

const OUT := "res://prototype/icons/items/"
const SIZE := 256


func _initialize() -> void:
	_run.call_deferred()


func _aabb(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#B8BCD8")
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -35, 0)
	key.light_energy = 1.1
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.5
	rim.light_color = Color("#9FE3FF")
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)

	# Tham số tuỳ chọn sau `--`: chỉ chụp các id này.
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for item in ItemDB.all():
		if not only.is_empty() and not only.has(item.id):
			continue
		var packed := load(item.model_path) as PackedScene
		if packed == null:
			print("[icon] thiếu model ", item.model_path)
			continue
		var holder := Node3D.new()
		vp.add_child(holder)
		var model: Node3D = WeaponForge.build(WeaponForge.for_entry({"item": item})) if item.model_path.begins_with("res://assets/custom/weapons/") else packed.instantiate() as Node3D
		holder.add_child(model)
		# Vũ khí: nghiêng chéo như icon RPG; vật khác: xoay 3/4.
		if item.slot == "weapon":
			model.rotation_degrees = Vector3(0, 0, -45)  # mặt phẳng lưỡi hướng về camera (+Z)
		else:
			model.rotation_degrees = Vector3(0, 35, 0)
		await process_frame
		var box := _aabb(holder)
		var center := box.get_center()
		var extent := maxf(box.size.x, maxf(box.size.y, box.size.z))
		cam.size = extent * 1.25
		cam.look_at_from_position(center + Vector3(0, extent * 0.35, extent * 2.0), center)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(OUT + item.id + ".png"))
		print("[icon] ", item.id)
		holder.queue_free()
		await process_frame
	quit()
