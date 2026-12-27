extends "res://prototype/world/regions/late_region_builder.gd"
## R10 Sa Mạc Gương Vỡ: Mỏm Đá Rồng Đáp (Ignaros), Trại Ốc Đảo, Đồng Gương, Thành Phố Chìm, Bãi Xương,
## Vương Điện Gương (boss Zahira), Hầm Lăng Kính. Ba lăng kính soi đường mở Vương Điện (nhiệm vụ ch10_lenses).

const L := preload("res://prototype/world/regions/r10_layout.gd")
const ART := "res://assets/custom/environment/glass/"
const HIGHLAND_ART := "res://assets/custom/environment/highland/"
const GLASS := Color("#8FF2EE")
const PRISM_IDS: Array[String] = ["glass_prism_1", "glass_prism_2", "glass_prism_3"]

var _gems: Dictionary[String, MeshInstance3D] = {}
var _mirror_light: OmniLight3D


func build(host: Node3D, capture: bool = false) -> void:
	begin(host, capture, L, ART, preload("res://world/shared/glass_ground.gdshader"))
	_build_landing()
	_build_camp()
	_build_field()
	_build_ruins()
	_build_palace()
	_build_bones()
	_build_prisms()
	_build_rim()
	_build_scatter()
	build_dust(Color(1.0, 0.86, 0.62, 0.55), Vector3(3.4, 0.1, 1.2), 0.09)
	build_shrines("glass_shrine")
	build_chests("glass_chest_", Color("#E8C48A"), "Mở rương sa mạc")
	build_npcs([
		["glass_caravan", "Thủ lĩnh đoàn lữ hành", "Cát ở đây từng mềm như lụa. Giờ mỗi bước chân đều nghe tiếng kính rạn.", CHARS + "Rogue_Hooded.glb", "Idle_B"],
		["glass_smith", "Thợ kính", "Kính tốt phải trong như nước. Thứ kính ngoài kia lại soi ra những điều ta không muốn thấy.", CHARS + "Mage.glb", "Working_A"],
	])
	finish("Thủ Lĩnh Samira")


func _build_landing() -> void:
	build_dragon(grounded(L.LANDING + Vector2(-5.5, -2.5)), PI * 0.4, "Cưỡi Ignaros về Cao Nguyên Rồng Ngủ", "r7_highland")
	var sign_post: Node3D = art("sand_sign", grounded(L.LANDING + Vector2(7.0, -5.5)), 0.3, 1.0, 90.0)
	label(sign_post, "Sa Mạc Gương Vỡ\nVùng cấp 95–100", 3.6, 26, 30.0)


func _build_camp() -> void:
	for spec: Array in [[Vector2(-8.5, -6.5), 0.5, 1.0], [Vector2(-1.5, -10.5), 0.0, 1.15], [Vector2(8.5, 6.8), 2.6, 1.0]]:
		var at: Vector3 = grounded(L.CAMP + spec[0])
		art("caravan_tent", at, float(spec[1]), float(spec[2]))
		block(at, 2.8 * float(spec[2]), 3.2)
	var stall: Vector3 = grounded(L.CAMP + Vector2(-7.5, 5.5))
	art("market_stall", stall, 0.35, 1.1)
	block_box(stall, Vector3(3.6, 2.6, 2.2), 0.35)
	var fire_at: Vector3 = grounded(L.CAMP + Vector2(3.4, -4.2))
	var fire := (load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene).instantiate() as Node3D
	fire.position = fire_at + Vector3.UP * 0.25
	fire.scale = Vector3.ONE * 0.42
	add_child(fire)
	lamp(fire_at + Vector3.UP * 2.0, Color("#FFC27A"), 1.2, 11.0)
	# Hồ ốc đảo.
	var water := MeshInstance3D.new()
	water.name = "OasisWater"
	var disc := CylinderMesh.new()
	disc.top_radius = L.OASIS_RADIUS * 1.15
	disc.bottom_radius = disc.top_radius
	disc.height = 0.04
	disc.radial_segments = 32
	water.mesh = disc
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.16, 0.55, 0.62, 0.82)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.06
	water.material_override = wet
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(L.OASIS.x, L.OASIS_WATER, L.OASIS.y)
	add_child(water)
	# Cọ quanh hồ.
	var palms: Array[Transform3D] = []
	for i: int in 13:
		var angle: float = TAU * float(i) / 13.0 + 0.2
		var spot: Vector2 = L.OASIS + Vector2.from_angle(angle) * (L.OASIS_RADIUS * (1.32 + 0.22 * float(i % 3)))
		if L.path_distance(spot) < 4.5 or spot.distance_to(L.CAMP + Vector2(-1.5, -10.5)) < 5.0:
			continue
		palms.append(Transform3D(Basis(Vector3.UP, angle * 2.3).scaled(Vector3.ONE * (0.85 + 0.12 * float(i % 4))), grounded(spot) + Vector3.DOWN * 0.1))
		block(grounded(spot), 0.4, 2.6)
	var palm_mesh: Mesh = scaled_mesh("res://assets/custom/environment/coast/ENV_Tree_Palm_01.glb", 6.5)
	chunked_multimesh(self, "Palms", palm_mesh, palms, _palm_material(), 150.0)


## Thân nâu, tán xanh theo độ cao (mesh gộp mất vật liệu gốc).
func _palm_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled, specular_disabled; varying float y; void vertex(){ y = VERTEX.y; } " \
		+ "void fragment(){ float leaf = smoothstep(4.0, 4.5, y); ALBEDO = mix(vec3(0.42,0.28,0.18), mix(vec3(0.16,0.34,0.14), vec3(0.42,0.58,0.22), smoothstep(4.4, 6.4, y)), leaf); ROUGHNESS = 0.9; }"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _build_field() -> void:
	var shards: Array[Transform3D] = []
	for i: int in 16:
		var angle: float = TAU * float(i) / 16.0 + 0.13 * float(i % 3)
		var at: Vector2 = L.FIELD + Vector2.from_angle(angle) * (L.FIELD_RADIUS * (0.92 + 0.13 * float(i % 4)))
		if L.path_distance(at) < 4.6:
			continue
		var size: float = 0.8 + 0.28 * float((i * 7) % 4)
		shards.append(Transform3D(Basis(Vector3.UP, angle * 3.1).scaled(Vector3.ONE * size), grounded(at) + Vector3.DOWN * 0.1))
		block(grounded(at), 1.1 * size, 2.4)
	chunked_multimesh(self, "FieldShards", art_mesh("glass_shard"), shards, _toon, 150.0)
	lamp(grounded(L.FIELD) + Vector3.UP * 3.0, GLASS, 0.9, 16.0)


func _build_ruins() -> void:
	# [mô hình, lệch tâm, hướng, cỡ, bán kính chặn]
	for spec: Array in [["sunken_dome", Vector2(-10.5, -6.0), 0.5, 1.15, 3.4], ["sunken_dome", Vector2(11.0, -4.5), -0.6, 1.0, 3.0],
			["sunken_tower", Vector2(1.0, -14.0), 0.2, 1.25, 2.6], ["sunken_block", Vector2(-9.5, 7.0), 1.5, 1.1, 3.0],
			["sunken_block", Vector2(10.5, 8.0), -1.4, 1.05, 2.9], ["sunken_tower", Vector2(-17.5, 1.5), 2.4, 0.95, 2.2]]:
		var at: Vector3 = grounded(L.RUINS + spec[1])
		art(str(spec[0]), at + Vector3.DOWN * 0.15, float(spec[2]), float(spec[3]), 170.0)
		block(at, float(spec[4]) * float(spec[3]), 6.0)
	_arch(L.RUINS + Vector2(-0.4, 17.5), 0.0, 1.0)


## Cổng đá: hai trụ chặn, giữa đi qua được.
func _arch(at2: Vector2, yaw: float, size: float) -> void:
	var at: Vector3 = grounded(at2)
	art("sand_arch", at, yaw, size, 170.0)
	for side: float in [-1.0, 1.0]:
		block(at + Vector3(cos(yaw), 0.0, -sin(yaw)) * 3.95 * side * size, 1.1 * size, 6.0)


func _build_palace() -> void:
	# Người chơi vào từ tây (đường mòn (628, −38) → (646, −44)); gương khổng lồ ở phía đông bắc, quay về lối vào.
	_arch(Vector2(628.0, -38.0), PI * 0.5 - 0.32, 1.12)
	var throne: Vector3 = grounded(L.PALACE + Vector2(4.5, -10.5))
	art("mirror_throne", throne, -0.35, 1.15, 200.0)
	block_box(throne, Vector3(11.0, 7.0, 4.4), -0.35)
	_mirror_light = lamp(throne + Vector3(-1.0, 5.0, 3.0), Color("#C9A8FF"), 2.0, 17.0)
	var spires: Array[Transform3D] = []
	for i: int in 15:
		var angle: float = TAU * float(i) / 15.0
		var at: Vector2 = L.PALACE + Vector2.from_angle(angle) * (L.PALACE_RADIUS * (1.16 + 0.1 * float(i % 3)))
		if L.path_distance(at) < 6.5 or at.distance_to(Vector2(throne.x, throne.z)) < 8.0:
			continue
		var size: float = 0.9 + 0.3 * float((i * 5) % 3)
		spires.append(Transform3D(Basis(Vector3.UP, angle * 2.0).scaled(Vector3.ONE * size), grounded(at) + Vector3.DOWN * 0.2))
		block(grounded(at), 1.5 * size, 4.0)
	chunked_multimesh(self, "PalaceSpires", art_mesh("glass_spire"), spires, _toon, 170.0)


func _build_bones() -> void:
	var ribs: Vector3 = grounded(L.BONES + Vector2(4.0, 5.5))
	model(HIGHLAND_ART + "dragon_ribs.glb", ribs, 0.7, 1.1)
	block(ribs, 1.8, 3.0)
	var skull: Vector3 = grounded(L.BONES + Vector2(-8.0, 4.5))
	model(HIGHLAND_ART + "dragon_skull.glb", skull, 2.2, 1.05)
	block(skull, 2.0, 2.4)


func _build_prisms() -> void:
	for id: String in PRISM_IDS:
		var at: Vector3 = grounded(poi2(id))
		var node: Node3D = art("obelisk", at, 0.4, 1.0, 150.0)
		node.name = id
		block(at, 1.15, 3.6)
		var gem := MeshInstance3D.new()
		gem.name = "Gem"
		var shape := PrismMesh.new()
		shape.size = Vector3(0.75, 0.95, 0.75)
		gem.mesh = shape
		gem.position.y = 4.15
		gem.material_override = flat_material(Color("#5B7A88"))
		node.add_child(gem)
		_gems[id] = gem
		add_switch(id, node, "Xoay lăng kính")


func set_switch(id: String, instant: bool) -> void:
	super(id, instant)
	var gem: MeshInstance3D = _gems[id]
	gem.material_override = flat_material(GLASS, 2.6)
	var glow := OmniLight3D.new()
	glow.light_color = GLASS
	glow.light_energy = 1.4
	glow.omni_range = 9.0
	gem.add_child(glow)
	# Tia sáng chỉ về Vương Điện.
	var from: Vector3 = gem.global_position if gem.is_inside_tree() else switches[id].position + Vector3.UP * 4.15
	var to: Vector3 = grounded(L.PALACE + Vector2(4.5, -10.5)) + Vector3.UP * 6.2
	var beam := MeshInstance3D.new()
	beam.name = "PrismBeam_" + id
	var rod := CylinderMesh.new()
	rod.top_radius = 0.07
	rod.bottom_radius = 0.07
	rod.height = from.distance_to(to)
	rod.radial_segments = 6
	rod.rings = 1
	beam.mesh = rod
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(GLASS, 0.5)
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up: Vector3 = (to - from).normalized()
	var side: Vector3 = up.cross(Vector3.UP).normalized()
	beam.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	add_child(beam)


## Núi mặt bàn quanh rìa (trừ phía nam, chỗ camera): chân trời của sa mạc.
func _build_rim() -> void:
	var mesas: Array[Transform3D] = []
	var b: Rect2 = L.BOUNDS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1005
	for i: int in 22:
		var t: float = float(i) / 22.0 * (b.size.x + b.size.y) * 2.0
		var at: Vector2
		if t < b.size.x:
			at = Vector2(b.position.x + t, b.position.y + 5.0)
		elif t < b.size.x + b.size.y:
			at = Vector2(b.end.x - 5.0, b.position.y + t - b.size.x)
		elif t < b.size.x * 2.0 + b.size.y:
			at = Vector2(b.end.x - (t - b.size.x - b.size.y), b.end.y - 5.0)
		else:
			at = Vector2(b.position.x + 5.0, b.end.y - (t - b.size.x * 2.0 - b.size.y))
		if at.distance_to(L.LANDING) < 16.0 or at.y > b.end.y - 30.0:
			continue
		mesas.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.6)), grounded(at) + Vector3.DOWN * 2.0))
	for spot: Vector2 in [Vector2(566, -72), Vector2(556, 8), Vector2(628, 8)]:
		mesas.append(Transform3D(Basis(Vector3.UP, spot.x).scaled(Vector3.ONE * 0.85), grounded(spot) + Vector3.DOWN * 0.6))
		block(grounded(spot), 5.4, 8.0)
	chunked_multimesh(self, "Mesas", art_mesh("mesa"), mesas, _toon, 260.0)


func _build_scatter() -> void:
	var dry := func(at: Vector2) -> bool: return L.green(at) < 0.1 and L.glass(at) < 0.4
	var glassy := func(at: Vector2) -> bool: return L.glass(at) > 0.3 and at.distance_to(L.PALACE) > L.PALACE_RADIUS and at.distance_to(L.FIELD) > L.FIELD_RADIUS
	var grassy := func(at: Vector2) -> bool: return L.green(at) > 0.35
	scatter([
		["CactusA", scaled_mesh(TREES + "cactus_1.tscn", 2.6), 26, 0.45, 5.0, flat_material(Color("#5E8A4A")), dry],
		["CactusB", scaled_mesh(TREES + "cactus_3.tscn", 1.7), 30, 0.4, 4.5, flat_material(Color("#7A9A4E")), dry],
		["Boulders", scaled_mesh(ROCKS + "rock_big_b_gray_2.tscn", 2.4), 30, 1.1, 5.0, flat_material(Color("#B07A50")), dry],
		["Stones", scaled_mesh(ROCKS + "rock_medium_3.tscn", 0.7), 60, 0.0, 2.0, flat_material(Color("#C08D60")), dry],
		["DryGrass", scaled_mesh(TREES + "grass_yellow_group_2.tscn", 0.55), 110, 0.0, 1.6, flat_material(Color("#C9A24E")), dry],
		["Reeds", scaled_mesh(TREES + "grass_green_group.tscn", 0.6), 70, 0.0, 1.6, flat_material(Color("#7FA64A")), grassy],
		["Spires", art_mesh("glass_spire"), 16, 1.4, 6.0, _toon, glassy],
		["Shards", art_mesh("glass_shard"), 26, 0.9, 5.0, _toon, glassy],
	], 1007)
