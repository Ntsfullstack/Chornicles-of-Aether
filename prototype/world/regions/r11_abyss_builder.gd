extends "res://prototype/world/regions/late_region_builder.gd"
## R11 Vực Thẳm: Bờ Rơi (khe nứt), Đốm Lửa Cuối, Làng Trong Bóng (Làng Lam Vụ soi ngược), Rừng Hoá Đá,
## Nghĩa Địa Sao, Hải Đăng Ngược (boss Nyx), Hầm Ký Ức. Ba ngọn đèn mở lối tới Hải Đăng Ngược (ch11_lanterns).
## Hầu hết mô hình là đồ của thế giới bên trên phủ shader "bóng gương" (abyss_mirror).

const L := preload("res://prototype/world/regions/r11_layout.gd")
const HouseKit := preload("res://prototype/world/village_house_kit.gd")
const RiftGate := preload("res://prototype/world/rift_gate.tscn")
const Release := preload("res://prototype/rpg/release_gate.gd")
const MIRROR := preload("res://world/shared/abyss_mirror.gdshader")
const ENV := "res://assets/custom/environment/"
const GLASS_ART := "res://assets/custom/environment/glass/"
const VIOLET := Color("#B07CFF")
const WARM := Color("#FFC27A")
const LANTERN_IDS: Array[String] = ["abyss_lantern_1", "abyss_lantern_2", "abyss_lantern_3"]

var _mirrors: Dictionary = {}
var _home_gate: Node3D
var _tower_light: OmniLight3D
## Kính cửa sổ: sáng ấm như có người ở trong.
var _window := flat_material(Color("#FFB863"), 1.5)


func build(host: Node3D, capture: bool = false) -> void:
	begin(host, capture, L, GLASS_ART, preload("res://world/shared/abyss_ground.gdshader"))
	_build_sea()
	_build_landing()
	_build_camp()
	_build_village()
	_build_forest()
	_build_stars()
	_build_tower()
	_build_lanterns()
	_build_rim()
	_build_scatter()
	build_dust(Color(0.78, 0.68, 1.0, 0.8), Vector3(0.25, 0.7, 0.0), 0.1)
	build_shrines("glass_shrine")
	for id: String in _shrines:
		for part: MeshInstance3D in get_node(id).find_children("*", "MeshInstance3D", true, false):
			part.material_override = _mirror(null, 1.2)
	build_chests("abyss_chest_", Color("#A98BE0"), "Mở rương Vực Thẳm")
	build_npcs([
		["abyss_keeper", "Người gác đèn đầu tiên", "Ta đã quên mặt trời trông thế nào. Nhưng ta chưa để ngọn lửa này tắt lần nào.", CHARS + "Mage.glb", "Idle_B"],
		["abyss_eira", "Người trong bóng", "Ở trên kia, ta đang làm gì vào giờ này? Chắc là đang nấu trà.", "res://assets/kaykit/adventurers_extra/Druid.glb", "Idle_B"],
	])
	_shadow_person(get_node("abyss_eira"))
	finish("Người Gác Cũ Oren")


# --- vật liệu bóng gương ------------------------------------------------------------------------
func _mirror(source: Material, glow: float = 0.0) -> ShaderMaterial:
	var texture: Texture2D = null
	var tone := Color.WHITE
	var cutout: bool = false
	if source is BaseMaterial3D:
		texture = source.albedo_texture
		tone = source.albedo_color
		cutout = source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var key: String = "%s|%s|%s|%s" % [texture.get_rid() if texture != null else "", tone, cutout, glow]
	if not _mirrors.has(key):
		var material := ShaderMaterial.new()
		material.shader = MIRROR
		material.set_shader_parameter("textured", texture != null)
		if texture != null:
			material.set_shader_parameter("albedo", texture)
		material.set_shader_parameter("color", tone)
		material.set_shader_parameter("cutout", cutout)
		material.set_shader_parameter("glow", glow)
		_mirrors[key] = material
	return _mirrors[key]


## Gộp cả cây node thành một mesh, mỗi vật liệu một mặt, đã phủ bóng gương.
func _bake(root: Node3D) -> ArrayMesh:
	var tools: Dictionary = {}
	var sources: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		sources.push_front(root)
	for source: MeshInstance3D in sources:
		if source.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var node: Node = source
		while node != root and node is Node3D:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		for surface: int in source.mesh.get_surface_count():
			var old: Material = source.get_surface_override_material(surface)
			if old == null:
				old = source.mesh.surface_get_material(surface)
			var lit: bool = old != null and "WindowGlass" in old.resource_name
			var arrays: Array = source.mesh.surface_get_arrays(surface)
			var key: Array = [_window if lit else _mirror(old), arrays[Mesh.ARRAY_COLOR] != null]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key].append_from(source.mesh, surface, xf)
	var mesh := ArrayMesh.new()
	for key: Array in tools:
		tools[key].set_material(key[0])
		tools[key].commit(mesh)
	return with_lods(mesh) as ArrayMesh


func _mirror_mesh(path: String) -> ArrayMesh:
	var scene := (load(path) as PackedScene).instantiate() as Node3D
	var mesh: ArrayMesh = _bake(scene)
	scene.free()
	return mesh


func _put(mesh: Mesh, node_name: String, xf: Transform3D, range_end: float = 160.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.transform = xf
	node.visibility_range_end = range_end
	add_child(node, true)
	return node


func _at(at: Vector3, yaw: float = 0.0, size: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)


## Phủ bóng gương lên một nhân vật, giữ nét của trang phục.
func _shadow_person(person: Node) -> void:
	for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			var old: Material = part.get_active_material(surface)
			if old is ShaderMaterial and old.get_shader_parameter("albedo_texture") is Texture2D:
				var look := StandardMaterial3D.new()
				look.albedo_texture = old.get_shader_parameter("albedo_texture")
				old = look
			part.set_surface_override_material(surface, _mirror(old, 0.25))


# --- cảnh ---------------------------------------------------------------------------------------
func _build_sea() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "NightSea"
	var plane := PlaneMesh.new()
	plane.size = L.BOUNDS.size + Vector2(90, 90)
	sea.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/shared/abyss_sea.gdshader")
	sea.material_override = material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c: Vector2 = L.BOUNDS.get_center()
	sea.position = Vector3(c.x, L.WATER_Y, c.y)
	add_child(sea)


func _build_landing() -> void:
	var gate: Node3D = RiftGate.instantiate()
	gate.position = grounded(L.LANDING + Vector2(-4.5, -3.5))
	gate.rotation.y = 0.35
	add_child(gate)
	block(gate.position, 1.0, 4.0)
	_interact(gate, "Trở lên Sa Mạc", &"_late_travel", "r10_glass")
	var stone: MeshInstance3D = _put(_mirror_mesh(ENV + "landmarks/memorial.glb"), "Sign", _at(grounded(L.LANDING + Vector2(5.5, -5.5)), 0.2, 1.6))
	label(stone, "Vực Thẳm\nVùng cấp 100", 2.0, 26, 30.0)


func _build_camp() -> void:
	var tent: Mesh = _mirror_mesh(ENV + "landmarks/tent.glb")
	for spec: Array in [[Vector2(-7.5, -6.5), 0.5], [Vector2(6.5, -8.0), -0.4]]:
		var at: Vector3 = grounded(L.CAMP + spec[0])
		_put(tent, "Tent", _at(at, spec[1], 1.15))
		block(at, 2.0, 2.6)
	# Ngọn lửa ấm duy nhất của Vực Thẳm.
	var hearth_at: Vector3 = grounded(L.CAMP + Vector2(0.5, -5.0))
	model(ENV + "landmarks/hearth.glb", hearth_at, 0.0, 1.1)
	block(hearth_at, 0.9, 1.4)
	var fire := (load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene).instantiate() as Node3D
	fire.position = hearth_at + Vector3.UP * 0.35
	fire.scale = Vector3.ONE * 0.5
	add_child(fire)
	lamp(hearth_at + Vector3.UP * 2.0, WARM, 2.6, 15.0)


func _build_village() -> void:
	# Bản soi của Làng Lam Vụ: nhà thật, cửa sổ sáng, không có ai bên trong.
	var specs: Array = [
		[{"name": "Townhall", "width": 3, "depth": 3, "floors": 2, "ground": "brick", "upper": "grid", "door_slot": 1, "auto_windows": 0.7, "chimney": Vector2(1.6, -1.8)}, Vector2(-9.5, -9.5), 0.0],
		[{"name": "TallHouse", "width": 2, "depth": 2, "floors": 3, "materials": ["brick", "plaster", "grid"], "door_slot": 1, "window": "thin", "auto_windows": 0.8,
			"balcony": {"side": "front", "from": 0, "to": 1, "floor": 1}}, Vector2(10.0, -11.0), 0.0],
		[{"name": "Cottage", "width": 2, "depth": 2, "door_slot": 1, "window": "round", "auto_windows": 0.8, "chimney": Vector2(-0.8, -1.0)}, Vector2(-13.0, 5.0), 90.0],
		[{"name": "Workshop", "width": 3, "depth": 2, "ridge": "x", "ground": "brick", "door_slot": 1, "window": "flat", "auto_windows": 0.7}, Vector2(13.0, 4.5), -90.0],
	]
	for spec: Array in specs:
		var house: Node3D = HouseKit.build(spec[0])
		var yaw: float = deg_to_rad(float(spec[2]))
		var at: Vector3 = grounded(L.VILLAGE + spec[1])
		_put(_bake(house), str(spec[0]["name"]), _at(at, yaw))
		for box: Array in house.get_meta("boxes", []):
			var local: Transform3D = box[0]
			block_box(at + Basis(Vector3.UP, yaw) * Vector3(local.origin.x, 0.0, local.origin.z), box[1], yaw)
		house.free()
	# Một căn nhà lộn ngược trôi trên biển đêm.
	var lost: Node3D = HouseKit.build({"name": "LostHouse", "width": 2, "depth": 2, "floors": 1, "door_slot": 0, "auto_windows": 0.8, "chimney": Vector2(0.8, -0.9)})
	_put(_bake(lost), "LostHouse", Transform3D(Basis.from_euler(Vector3(PI * 0.94, 0.5, 0.16)), Vector3(L.VILLAGE.x + 27.0, L.WATER_Y + 6.2, L.VILLAGE.y - 22.0)))
	lost.free()
	var well: Vector3 = grounded(L.VILLAGE + Vector2(-1.5, -5.5))
	_put(_mirror_mesh(ENV + "village/stone_well.glb"), "Well", _at(well))
	block(well, 1.5, 2.2)
	lamp(grounded(L.VILLAGE) + Vector3.UP * 4.0, Color("#8FA8FF"), 1.3, 18.0)


func _build_forest() -> void:
	var trees: Array[Transform3D] = []
	for i: int in 17:
		var angle: float = TAU * float(i) / 17.0 + 0.1 * float(i % 3)
		var at: Vector2 = L.FOREST + Vector2.from_angle(angle) * (L.FOREST_RADIUS * (1.02 + 0.2 * float(i % 3)))
		if L.path_distance(at) < 4.8 or not L.BOUNDS.grow(-8.0).has_point(at) or (sin(angle) > 0.45):
			continue
		trees.append(_at(grounded(at) + Vector3.DOWN * 0.15, angle * 3.7, 0.85 + 0.14 * float((i * 5) % 4)))
		block(grounded(at), 0.6, 3.0)
	chunked_multimesh(self, "StoneTrees", _mirror_mesh(ENV + "trees/ENV_Tree_Willow_01.glb"), trees, null, 150.0)
	lamp(grounded(L.FOREST) + Vector3.UP * 3.0, VIOLET, 1.5, 16.0)


func _build_stars() -> void:
	var comet: Mesh = _mirror_mesh(ENV + "landmarks/comet.glb")
	for i: int in 6:
		var angle: float = PI + PI * float(i) / 5.0
		var at: Vector3 = grounded(L.STARS + Vector2(cos(angle) * 11.5, sin(angle) * 9.0))
		if L.path_distance(Vector2(at.x, at.z)) < 4.0:
			continue
		var size: float = 0.55 + 0.16 * float((i * 2) % 3)
		_put(comet, "FallenStar", _at(at, angle * 2.0, size))
		block(at, 2.0 * size, 3.0)
	lamp(grounded(L.STARS) + Vector3.UP * 3.0, Color("#9FC0FF"), 1.4, 16.0)


func _build_tower() -> void:
	var base: Vector3 = grounded(L.TOWER + Vector2(2.0, -8.0))
	# Hải Đăng treo ngược: ngọn đèn chúc xuống gần mặt đất, chân tháp mất hút phía trên.
	_put(_mirror_mesh(ENV + "harbor/lighthouse.glb"), "InvertedLighthouse", Transform3D(Basis(Vector3.RIGHT, PI), base + Vector3.UP * 23.2), 220.0)
	block(base, 3.0, 8.0)
	_tower_light = lamp(base + Vector3(0, 3.0, 3.0), VIOLET, 3.0, 20.0)
	var pillars: Array[Transform3D] = []
	for i: int in 12:
		var angle: float = TAU * float(i) / 12.0
		var at: Vector2 = L.TOWER + Vector2.from_angle(angle) * L.TOWER_RADIUS
		if L.path_distance(at) < 5.5 or at.distance_to(Vector2(base.x, base.z)) < 6.5 or not L.BOUNDS.grow(-6.0).has_point(at):
			continue
		pillars.append(_at(grounded(at), angle, 1.2 + 0.25 * float(i % 3)))
		block(grounded(at), 1.1, 3.0)
	chunked_multimesh(self, "Pillars", _mirror_mesh(ENV + "temple/broken_pillar.glb"), pillars, null, 160.0)
	# Cửa về nhà, chỉ mở sau khi Nyx được giải thoát (sync_story).
	_home_gate = RiftGate.instantiate()
	_home_gate.name = "HomeGate"
	_home_gate.position = grounded(L.TOWER + Vector2(-8.0, -7.0))
	_home_gate.rotation.y = 0.5
	_home_gate.visible = false
	add_child(_home_gate)


## late_regions gọi khi trạng thái nhiệm vụ đổi. Sau hồi cuối: Hải Đăng Ngược sáng, Nyx ngồi gác bên đèn, cửa về nhà mở.
func sync_story(quests: QuestManager) -> void:
	if _home_gate.visible or quests.get_status("ch11_boss") != QuestManager.REWARDED:
		return
	_home_gate.visible = true
	_host.npcs.append({"node": _home_gate, "prompt": "Về Làng Lam Vụ", "action": Callable(_host, "_late_travel").bind("r0_village")})
	_tower_light.light_color = WARM
	_tower_light.light_energy = 4.5
	_tower_light.omni_range = 26.0
	var flame := MeshInstance3D.new()
	flame.name = "TowerFlame"
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	flame.mesh = ball
	flame.material_override = flat_material(WARM, 3.0)
	flame.position = _tower_light.position + Vector3(0, 1.4, -3.0)
	add_child(flame)
	var nyx: Node3D = (load("res://assets/characters/monsters/abyss_nyx.tscn") as PackedScene).instantiate()
	nyx.name = "NyxAtPeace"
	nyx.position = grounded(L.TOWER + Vector2(-1.8, -4.2))
	nyx.scale = Vector3.ONE * 1.3
	add_child(nyx)
	nyx.play("Sit_Floor_Idle" if nyx.has_anim("Sit_Floor_Idle") else "Idle_B")
	block(nyx.position, 0.8, 2.0)
	NameTag.attach(nyx, "Nyx", "Người gác phía bên này", 2.9)
	# Từ bản 2.5 Nyx giữ Khế Ước Vực Thẳm (cổng còn lại ở Làng Lam Vụ).
	var talk: Callable = Callable(_host, "_endgame_open_pact") if Release.feature("abyss_pact") \
		else Callable(_host, "_show_combat_text").bind("Đèn vẫn sáng. Ngươi cứ đi đi, vì sao nhỏ.")
	_host.npcs.append({"node": nyx, "prompt": "Nói với Nyx", "action": talk})


func _build_lanterns() -> void:
	var post: Mesh = _mirror_mesh(ENV + "village/waylight.glb")
	for id: String in LANTERN_IDS:
		var at: Vector3 = grounded(poi2(id))
		var node := Node3D.new()
		node.name = id
		node.position = at
		add_child(node)
		var body := MeshInstance3D.new()
		body.mesh = post
		body.scale = Vector3.ONE * 1.25
		node.add_child(body)
		block(at, 0.7, 3.0)
		add_switch(id, node, "Thắp đèn")


func set_switch(id: String, instant: bool) -> void:
	super(id, instant)
	var node: Node3D = switches[id]
	var bulb := MeshInstance3D.new()
	bulb.name = "Flame"
	var ball := SphereMesh.new()
	ball.radius = 0.3
	ball.height = 0.6
	ball.radial_segments = 12
	ball.rings = 6
	bulb.mesh = ball
	bulb.material_override = flat_material(WARM, 3.0)
	bulb.position = Vector3(1.2, 3.75, 0.0)
	node.add_child(bulb)
	var glow := OmniLight3D.new()
	glow.light_color = WARM
	glow.light_energy = 2.4
	glow.omni_range = 12.0
	bulb.add_child(glow)
	# Cột sáng ấm, thấy được từ xa.
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var rod := CylinderMesh.new()
	rod.top_radius = 0.12
	rod.bottom_radius = 0.2
	rod.height = 26.0
	rod.radial_segments = 8
	rod.rings = 1
	beam.mesh = rod
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(WARM, 0.4)
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = 13.0
	bulb.add_child(beam)


## Vách đá tối quanh rìa (trừ phía nam, chỗ camera).
func _build_rim() -> void:
	var cliffs: Array[Transform3D] = []
	var b: Rect2 = L.BOUNDS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1105
	for i: int in 24:
		var t: float = float(i) / 24.0 * (b.size.x + b.size.y * 2.0)
		var at: Vector2
		if t < b.size.y:
			at = Vector2(b.position.x + 4.0, b.end.y - t)
		elif t < b.size.y + b.size.x:
			at = Vector2(b.position.x + t - b.size.y, b.position.y + 4.0)
		else:
			at = Vector2(b.end.x - 4.0, b.position.y + t - b.size.y - b.size.x)
		if at.distance_to(L.LANDING) < 17.0 or at.y > b.end.y - 30.0:
			continue
		cliffs.append(_at(grounded(at) + Vector3.DOWN * 2.0, rng.randf() * TAU, rng.randf_range(0.8, 1.4)))
	chunked_multimesh(self, "Cliffs", _mirror_mesh(GLASS_ART + "mesa.glb"), cliffs, null, 260.0)


func _build_scatter() -> void:
	var ghost := func(at: Vector2) -> bool: return L.ghost_grass(at) > 0.35
	var bare := func(at: Vector2) -> bool: return L.ghost_grass(at) < 0.2 and at.distance_to(L.TOWER) > L.TOWER_RADIUS and at.distance_to(L.FOREST) > L.FOREST_RADIUS
	# Cây không đứng giữa camera (phía nam) và điểm mốc / đường mòn.
	var open_view := func(at: Vector2) -> bool:
		return bare.call(at) and [4.0, 8.0, 12.0, 16.0, 20.0].all(func(d: float) -> bool: return L.path_distance(at - Vector2(0, d)) > 5.0) \
			and _world.region_pois(L.ID).all(func(poi: Dictionary) -> bool: return absf(poi.pos[0] - at.x) > 11.0 or at.y < poi.pos[2] - 2.0 or at.y > poi.pos[2] + 22.0)
	var rock := flat_material(Color("#4A4280"))
	scatter([
		["GhostTrees", _mirror_mesh(ENV + "trees/r1_oak_b.glb"), 12, 0.5, 6.0, null, open_view],
		["Boulders", scaled_mesh(ROCKS + "rock_big_b_gray_2.tscn", 2.2), 32, 1.0, 5.0, rock, bare],
		["Stones", scaled_mesh(ROCKS + "rock_medium_3.tscn", 0.6), 60, 0.0, 2.0, rock, bare],
		["GhostGrass", scaled_mesh(TREES + "grass_green_group.tscn", 0.55), 130, 0.0, 1.6, flat_material(Color("#5FA0A8"), 0.12), ghost],
		["Shards", _mirror_mesh(GLASS_ART + "glass_shard.glb"), 22, 0.9, 5.0, null, bare],
	], 1107)
