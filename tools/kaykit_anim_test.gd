extends SceneTree
## Gắn animation KayKit (Rig_Medium) lên Knight + Skeleton_Warrior, chụp ảnh.
##   godot --path . --resolution 1600x900 --script res://tools/kaykit_anim_test.gd -- <out.png>

const ANIM_LIBS := {
	"move": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_MovementBasic.glb",
	"melee": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_CombatMelee.glb",
	"general": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_General.glb",
}


func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r:
			return r
	return null


func _libs() -> Dictionary:
	var out := {}
	for k in ANIM_LIBS:
		var inst: Node = (load(ANIM_LIBS[k]) as PackedScene).instantiate()
		var ap: AnimationPlayer = _find(inst, "AnimationPlayer")
		out[k] = ap.get_animation_library(&"")
		var a: Animation = ap.get_animation(ap.get_animation_list()[1])
		print("[track sample] ", k, ": ", a.track_get_path(0), " | ", a.track_get_path(1))
	return out


func _spawn(path: String, pos: Vector3, anim: String, libs: Dictionary) -> void:
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	root.add_child(inst)
	var sk: Skeleton3D = _find(inst, "Skeleton3D")
	print("[model] ", path.get_file(), " skeleton path=", inst.get_path_to(sk))
	var ap: AnimationPlayer = _find(inst, "AnimationPlayer")
	if ap == null:
		ap = AnimationPlayer.new()
		inst.add_child(ap)
	for k in libs:
		if not ap.has_animation_library(k):
			ap.add_animation_library(k, libs[k])
	ap.play(anim)
	ap.seek(0.35, true)
	ap.pause()


func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#26335C")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8C91B8")
	env.environment = e
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	light.shadow_enabled = true
	root.add_child(light)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.2, 5.5)
	cam.rotation_degrees = Vector3(-14, 0, 0)
	root.add_child(cam)
	var libs := _libs()
	_spawn("res://assets/kaykit/adventurers/characters/Knight.glb", Vector3(-2.4, 0, 0), "melee/Melee_1H_Attack_Slice_Diagonal", libs)
	_spawn("res://assets/kaykit/adventurers/characters/Mage.glb", Vector3(-0.8, 0, 0), "move/Running_A", libs)
	_spawn("res://assets/kaykit/skeletons/characters/Skeleton_Warrior.glb", Vector3(0.8, 0, 0), "general/Hit_A", libs)
	_spawn("res://assets/kaykit/skeletons/characters/Skeleton_Minion.glb", Vector3(2.4, 0, 0), "general/Death_A", libs)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("[saved] ", out)
	quit()
