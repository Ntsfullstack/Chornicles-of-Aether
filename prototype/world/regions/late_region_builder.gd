extends "res://prototype/world/regions/region_builder.gd"
## Phần dựng chung cho mọi vùng thêm sau bản 2.0 (R10+). Lớp con: gọi begin(), dựng cảnh riêng, rồi finish().
## Tương tác đi qua các hàm chung của prototype_main: _use_late_shrine, _claim_late_chest, _talk_late_npc,
## _touch_late_switch, _late_travel.

const NameTag := preload("res://prototype/world/name_tag.gd")
const Resident := preload("res://prototype/world/village_resident.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const StoryCastScript := preload("res://prototype/world/story_cast.gd")
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const CHARS := "res://assets/kaykit/adventurers/characters/"
const DUST := {"low": 60, "medium": 110, "high": 180}

var layout: GDScript
var art_dir: String
var streamer := WorldStreamer.new()
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
## Vật bấm được một lần (lăng kính…): id → nút; đã bật thì có meta "lit".
var switches: Dictionary[String, Node3D] = {}
var _switch_order: Array[String] = []
var _shrines: Dictionary[String, Vector3] = {}
var _world: WorldData
var _host: Node3D
var _capture: bool
var _toon := ShaderMaterial.new()
var _ground := ShaderMaterial.new()
var _solids: StaticBody3D
var _dust: GPUParticles3D


func begin(host: Node3D, capture: bool, region_layout: GDScript, art: String, ground_shader: Shader) -> void:
	layout = region_layout
	art_dir = art
	_host = host
	_capture = capture
	_world = host.world_data
	host.add_child(self)
	_ground.shader = ground_shader
	_toon.shader = preload("res://world/shared/vegetation.gdshader")
	_toon.set_shader_parameter("use_vertex_color", true)
	_toon.set_shader_parameter("sun_wrap", 0.35)
	_toon.set_shader_parameter("occlude", true)
	streamer.name = "Streamer"
	streamer.configure(layout.BOUNDS, layout.CHUNK_SIZE, layout.chunk_path, _make_chunk)
	add_child(streamer)
	_solids = StaticBody3D.new()
	_solids.name = "Solids"
	add_child(_solids)


func finish(lyra_anchor: String) -> void:
	_build_edge_walls()
	if _capture:
		streamer.load_all()
	else:
		StoryCastScript.spawn_lyra(self, _host, layout.ID, lyra_anchor,
			func(p: Vector2) -> float: return layout.height(p),
			func(p: Vector2) -> bool: return layout.walkable(p))


func follow(at: Vector3) -> void:
	if _dust == null:
		return
	_dust.emitting = (layout.BOUNDS as Rect2).has_point(Vector2(at.x, at.z))
	if _dust.emitting:
		_dust.global_position = at + Vector3(0, 2.6, -2.0)


func set_graphics(level: String) -> void:
	if _dust != null:
		_dust.amount = int(DUST.get(level, 180))


func shrine_respawn(id: String) -> Vector3:
	return _shrines.get(id, grounded(layout.LANDING)) + Vector3(1.2, 0.6, 1.2)


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	var origin: Vector2 = layout.BOUNDS.position + Vector2(coord * streamer.chunk_size)
	chunk.position = Vector3(origin.x, 0.0, origin.y)
	var ground := MeshInstance3D.new()
	ground.mesh = (data as Chunk).mesh
	ground.material_override = _ground
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(ground)
	var body := StaticBody3D.new()
	body.collision_layer = 1 | layout.TERRAIN_LAYER
	var shape := CollisionShape3D.new()
	var hm := (data as Chunk).ground as HeightMapShape3D
	shape.shape = hm
	shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
	body.add_child(shape)
	chunk.add_child(body)
	var nav := NavigationRegion3D.new()
	nav.navigation_mesh = (data as Chunk).navigation
	chunk.add_child(nav)
	return chunk


# --- tiện ích ---------------------------------------------------------------------------------
func grounded(at: Vector2) -> Vector3:
	return Vector3(at.x, layout.height(at), at.y)


func poi2(id: String) -> Vector2:
	var p: Vector3 = _world.poi_position(id)
	return Vector2(p.x, p.z)


func flat_material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


## Vật cản hình trụ / hộp, đặt chân ở mặt đất.
func block(at: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_add_solid(shape, at + Vector3.UP * height * 0.5, 0.0)


func block_box(at: Vector3, size: Vector3, yaw: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_solid(shape, at + Vector3.UP * size.y * 0.5, yaw)


func _add_solid(shape: Shape3D, at: Vector3, yaw: float) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = at
	col.rotation.y = yaw
	_solids.add_child(col)


func art(key: String, at: Vector3, yaw: float = 0.0, scale_value: float = 1.0, range_end: float = 150.0) -> Node3D:
	return model(art_dir + key + ".glb", at, yaw, scale_value, range_end)


## Đặt một mô hình màu đỉnh (GLB) với vật liệu toon của vùng.
func model(path: String, at: Vector3, yaw: float = 0.0, scale_value: float = 1.0, range_end: float = 150.0) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.name = path.get_file().get_basename().to_pascal_case()
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale_value
	add_child(node, true)
	var parts: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for part: MeshInstance3D in parts:
		part.material_override = _toon
		part.visibility_range_end = range_end
	return node


func art_mesh(key: String) -> Mesh:
	var scene := (load(art_dir + key + ".glb") as PackedScene).instantiate()
	var part: MeshInstance3D = scene as MeshInstance3D if scene is MeshInstance3D else scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = part.mesh
	scene.free()
	return mesh


## Gộp mọi mesh của một cảnh glTF/tscn thành 1 mesh cao `height` mét, gốc ở đáy.
func scaled_mesh(path: String, height: float) -> Mesh:
	var scene := (load(path) as PackedScene).instantiate()
	var parts := SurfaceTool.new()
	parts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sources: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		sources.push_front(scene)
	for source: MeshInstance3D in sources:
		var xf: Transform3D = source.transform
		var parent: Node = source.get_parent()
		while parent is Node3D and parent != scene:
			xf = (parent as Node3D).transform * xf
			parent = parent.get_parent()
		if source.mesh != null:
			for i: int in source.mesh.get_surface_count():
				parts.append_from(source.mesh, i, xf)
	scene.free()
	var combined: ArrayMesh = parts.commit()
	var box: AABB = combined.get_aabb()
	var k: float = height / maxf(0.001, box.size.y)
	var pivot: Vector3 = box.get_center()
	pivot.y = box.position.y
	var result := SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	result.append_from(combined, 0, Transform3D(Basis.from_scale(Vector3.ONE * k), -pivot * k))
	result.generate_normals()
	return with_lods(result.commit())


func label(parent: Node3D, caption: String, y: float, size_px: int, range_end: float) -> Label3D:
	var text := Label3D.new()
	text.text = caption
	text.position.y = y
	text.font_size = size_px
	text.modulate = CozyTheme.CREAM
	text.outline_size = 8
	text.outline_modulate = CozyTheme.OUTLINE
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.visibility_range_end = range_end
	parent.add_child(text)
	return text


func lamp(at: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	light.position = at
	add_child(light)
	return light


## Chỗ trống để rải: trong vùng, xa đường mòn, xa các điểm mốc, không dưới nước, không vách dốc.
func clear_spot(at: Vector2, path_gap: float, keep_scale: float = 1.0) -> bool:
	if not (layout.BOUNDS as Rect2).grow(-4.0).has_point(at) or layout.path_distance(at) < path_gap or not layout.walkable(at):
		return false
	var h: float = layout.height(at)
	if maxf(absf(layout.height(at + Vector2(1.2, 0)) - h), absf(layout.height(at + Vector2(0, 1.2)) - h)) / 1.2 > 0.6:
		return false
	for poi: Dictionary in _world.region_pois(layout.ID):
		var type: String = str(poi.get("type"))
		if type == "spawn_zone":
			continue
		var p: Array = poi["pos"]
		if at.distance_to(Vector2(float(p[0]), float(p[2]))) < (8.0 if type in ["camp", "shrine", "npc", "dungeon_gate"] else 4.0) * keep_scale:
			return false
	return true


## Rải: [tên, mesh, số lượng, bán kính va chạm (0 = đi xuyên), cách đường, vật liệu, điều kiện(at) -> bool].
func scatter(kinds: Array[Array], seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bounds: Rect2 = layout.BOUNDS
	for kind: Array in kinds:
		var transforms: Array[Transform3D] = []
		var radius: float = float(kind[3])
		var solid: bool = radius > 0.0
		var accept: Callable = kind[6] if kind.size() > 6 else Callable()
		for j: int in int(kind[2]) * 12:
			if transforms.size() >= int(kind[2]):
				break
			var at := bounds.position + Vector2(rng.randf(), rng.randf()) * bounds.size
			var turn: float = rng.randf() * TAU
			var size: float = rng.randf_range(0.75, 1.3)
			if not clear_spot(at, float(kind[4]), 1.0 if solid else 0.55) or (accept.is_valid() and not accept.call(at)):
				continue
			transforms.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), grounded(at) + Vector3.DOWN * 0.1))
			if solid:
				block(grounded(at), radius * size, 2.6)
		chunked_multimesh(self, str(kind[0]), kind[1], transforms, kind[5], 150.0 if solid else 65.0, solid)


## Bụi/tàn bay theo người chơi.
func build_dust(color: Color, wind: Vector3, size: float) -> void:
	_dust = GPUParticles3D.new()
	_dust.name = "Dust"
	_dust.amount = int(DUST.get(GraphicsSettings.current(), 180))
	_dust.lifetime = 5.0
	_dust.emitting = false
	_dust.visibility_aabb = AABB(Vector3(-20, -8, -18), Vector3(40, 16, 36))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(17, 3.4, 14)
	process.direction = wind.normalized()
	process.spread = 16.0
	process.initial_velocity_min = wind.length() * 0.6
	process.initial_velocity_max = wind.length()
	process.gravity = Vector3.ZERO
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.8
	process.scale_min = 0.5
	process.scale_max = 1.4
	_dust.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.albedo_texture = _soft_dot()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	_dust.draw_pass_1 = quad
	add_child(_dust)


func _soft_dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


# --- điểm lưu, rương, NPC, công tắc, chuyến đi -------------------------------------------------
func build_shrines(key: String) -> void:
	for poi: Dictionary in _world.pois_of_type(layout.ID, "shrine"):
		var id: String = str(poi.id)
		var at: Vector3 = grounded(poi2(id))
		_shrines[id] = at
		var node: Node3D = art(key, at, 0.0, 1.05, 120.0)
		node.name = id
		label(node, str(poi.name), 3.25, 26, 26.0)
		block(at, 0.9, 2.4)
		_interact(node, "Lưu và hồi máu", &"_use_late_shrine", id)


func build_chests(prefix: String, tint: Color, prompt: String) -> void:
	for poi: Dictionary in _world.region_pois(layout.ID):
		var id: String = str(poi.id)
		if not id.begins_with(prefix):
			continue
		var chest := TreasureChest.new()
		chest.name = id
		chest.position = grounded(poi2(id))
		add_child(chest)
		chest.build(tint)
		chest.scale = Vector3.ONE * 0.79
		chests[id] = chest
		_interact(chest, prompt, &"_claim_late_chest", id)


## Mỗi NPC: [id điểm đặt, nghề, câu nói, mô hình, động tác].
func build_npcs(specs: Array[Array]) -> void:
	for spec: Array in specs:
		var id: String = spec[0]
		var npc_name: String = str(_world.poi(id).get("name", id))
		var message: String = spec[2]
		var npc: Resident = Resident.new()
		npc.name = id
		npc.position = grounded(poi2(id))
		npc.activity = str(spec[4])
		npc.before_boss = [message]
		npc.after_boss = [message]
		add_child(npc)
		npc.configure(str(spec[3]), "", "")
		npc.setup_speech()
		NameTag.attach(npc, npc_name, str(spec[1]), 2.75)
		if not _capture and _host.has_method("_talk_late_npc"):
			npcs.append({"node": npc, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
				"action": Callable(_host, "_talk_late_npc").bind(id, message)})


func add_switch(id: String, node: Node3D, prompt: String) -> void:
	switches[id] = node
	_switch_order.append(id)
	_interact(node, prompt, &"_touch_late_switch", id)


## Lớp con đổi hình khi công tắc bật.
func set_switch(id: String, _instant: bool) -> void:
	switches[id].set_meta("lit", true)
	switches[id].set_meta("claimed", true)


func lit_count() -> int:
	return switches.values().filter(func(node: Node3D) -> bool: return node.has_meta("lit")).size()


## Ignaros đậu ở `at`; bấm vào để bay tới vùng khác.
func build_dragon(at: Vector3, yaw: float, prompt: String, destination: String) -> Node3D:
	var dragon: Node3D = (load("res://assets/characters/monsters/highland_ancient_dragon.tscn") as PackedScene).instantiate()
	dragon.name = "Ignaros"
	dragon.position = at
	dragon.rotation.y = yaw
	dragon.scale = Vector3.ONE * 1.7
	add_child(dragon)
	block(at, 2.0, 3.0)
	_interact(dragon, prompt, &"_late_travel", destination)
	return dragon


func _interact(node: Node3D, prompt: String, method: StringName, id: String) -> void:
	if not _capture and _host.has_method(method):
		npcs.append({"node": node, "prompt": prompt, "action": Callable(_host, method).bind(id)})


func _build_edge_walls() -> void:
	var b: Rect2 = layout.BOUNDS
	for spec: Array in [[Vector2(b.get_center().x, b.position.y + 0.8), Vector3(b.size.x, 90, 1.5)],
			[Vector2(b.get_center().x, b.end.y - layout.SOUTH_MARGIN), Vector3(b.size.x, 90, 1.5)],
			[Vector2(b.position.x + 0.8, b.get_center().y), Vector3(1.5, 90, b.size.y)],
			[Vector2(b.end.x - 0.8, b.get_center().y), Vector3(1.5, 90, b.size.y)]]:
		block_box(Vector3(spec[0].x, -10.0, spec[0].y), spec[1], 0.0)
