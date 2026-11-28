extends SceneTree
## Dựng thử nhà Medieval Hexagon cạnh Rogue_Hooded ở góc camera game, in kích thước AABB.
##   godot --path . --resolution 1600x900 --script res://tools/hexagon_fit_test.gd -- <out.png>

const SCALE := 4.5
const B := "res://assets/kaykit/hexagon/buildings/"
const MODELS := [
	["blue/building_home_A_blue.gltf", Vector3(-6, 0, -1)],
	["blue/building_tavern_blue.gltf", Vector3(1, 0, -6)],
	["blue/building_blacksmith_blue.gltf", Vector3(7, 0, -1)],
	["blue/building_well_blue.gltf", Vector3(-2.5, 0, 3.5)],
]


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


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
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#5E8C4A")
	ground.material_override = gm
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(0, 12, 12)
	cam.look_at_from_position(cam.position, Vector3(0, 0, 0))
	root.add_child(cam)
	var hero: Node3D = (load("res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb") as PackedScene).instantiate()
	hero.position = Vector3(0, 0, 1.5)
	root.add_child(hero)
	await process_frame
	print("[size] Rogue_Hooded ", _aabb(hero).size)
	for m in MODELS:
		var inst: Node3D = (load(B + m[0]) as PackedScene).instantiate()
		inst.position = m[1]
		inst.scale = Vector3.ONE * SCALE
		root.add_child(inst)
		await process_frame
		print("[size] ", m[0].get_file(), " ", _aabb(inst).size, " meshes=", inst.find_children("*", "MeshInstance3D", true, false).size())
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
