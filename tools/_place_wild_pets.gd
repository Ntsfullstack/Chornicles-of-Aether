extends SceneTree
## Chọn chỗ đứng cho thú hoang: gần đường đi, đất phẳng, xa quái, NPC và rương. In ra dòng JSON để chép
## vào "pos"/"yaw" của data/progression/pets.json.
##   godot --headless --path . --script res://tools/_place_wild_pets.gd [-- id...]

const MIN_Y: Dictionary = {"r3_swamp": 0.5, "r5_isles": 0.6, "r2_coast": 0.15}  # khỏi đứng dưới nước
const PATH := "res://data/progression/pets.json"


func _initialize() -> void:
	create_timer(100.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	SaveSystem.enabled = false
	var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 4:
		await process_frame
	game.ensure_all_regions_built()
	game.set_process(false)
	var contents: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var far: Array[Vector3] = []
	for zone: Dictionary in game.spawn_zones:
		far.append(game._spawn_at(zone))
	var near: Array[Vector3] = []
	for source: Node in [game.mystic_caches, game.aether_crystals]:
		for node: Node3D in source.nodes.values():
			near.append(node.global_position)
	for npc: Dictionary in game.npcs:
		near.append((npc["node"] as Node3D).global_position)
	var trees: Array[Vector3] = _trees(game)
	print("[pets] %d cây" % trees.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 2323
	for id: String in contents["pets"]:
		if not only.is_empty() and id not in only:
			continue
		var pet: Dictionary = contents["pets"][id]
		var region: String = pet["region"]
		var bases: Array[Vector3] = []
		if region == "r0_village":
			bases.append(game.world_data.poi_position("village_spawn"))
		for route: Array in game.world_data.routes(region):
			for i: int in route.size() - 1:
				var a: Vector3 = game.world_data.poi_position(str(route[i]))
				var b: Vector3 = game.world_data.poi_position(str(route[i + 1]))
				if a.is_finite() and b.is_finite():
					for k: int in range(1, 4):
						bases.append(a.lerp(b, k / 4.0))
		var best := Vector3.INF
		var best_score: float = -INF
		for base: Vector3 in bases:
			game.player.global_position = base + Vector3.UP * 60.0
			game._load_forest_floor()
			for frame: int in 3:
				await physics_frame
			var anchor: Dictionary = _hit(game, base)
			if anchor.is_empty():
				continue
			for attempt: int in 10:
				var angle: float = rng.randf() * TAU
				var at: Vector3 = base + Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(3.5, 7.0)
				var hit: Dictionary = _hit(game, at)
				if hit.is_empty() or hit["normal"].y < 0.93 or hit["position"].y < float(MIN_Y.get(region, -50.0)) or absf(hit["position"].y - anchor["position"].y) > 0.8:
					continue
				var spot: Vector3 = hit["position"]
				if _blocked(game, spot) or _hidden(spot, trees):
					continue
				var enemy_gap: float = _gap(spot, far)
				var clutter_gap: float = _gap(spot, near)
				var score: float = minf(enemy_gap, 24.0) + minf(clutter_gap, 8.0) * 2.0
				if region == "r0_village":
					score = minf(clutter_gap, 5.0) * 2.0 - spot.distance_to(bases[0])
				if score > best_score:
					best_score = score
					best = spot
		if not best.is_finite():
			print("[pets] %s: KHÔNG có chỗ" % id)
			continue
		print("[pets] %s quái %.0f m, vật khác %.0f m" % [id, _gap(best, far), _gap(best, near)])
		print(JSON.stringify({"id": id, "pos": [snappedf(best.x, 0.1), snappedf(best.y, 0.01), snappedf(best.z, 0.1)], "yaw": snappedf(rng.randf_range(-0.6, 0.6), 0.01)}))
	quit()


## Gốc của mọi cây cao trong thế giới (cây trồng bằng MultiMesh).
func _trees(game: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for patch: MultiMeshInstance3D in game.find_children("*", "MultiMeshInstance3D", true, false):
		if patch.multimesh == null or patch.multimesh.mesh == null:
			continue
		var tall: float = patch.multimesh.mesh.get_aabb().size.y
		for i: int in patch.multimesh.instance_count:
			var form: Transform3D = patch.global_transform * patch.multimesh.get_instance_transform(i)
			if tall * form.basis.get_scale().y > 3.0:
				out.append(form.origin)
	for solid: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = solid.global_transform * solid.get_aabb()
		if box.size.y > 3.0 and maxf(box.size.x, box.size.z) < 14.0:
			out.append(Vector3(box.get_center().x, box.position.y, box.get_center().z))
	return out


## Máy quay đứng 16 m phía nam, cao 14 m: cây nằm giữa nó và thú sẽ che mất.
func _hidden(at: Vector3, trees: Array[Vector3]) -> bool:
	return trees.any(func(tree: Vector3) -> bool:
		return absf(tree.x - at.x) < 3.0 and tree.z > at.z - 1.0 and tree.z < at.z + 19.0)


func _gap(at: Vector3, others: Array[Vector3]) -> float:
	var best: float = INF
	for other: Vector3 in others:
		best = minf(best, Vector2(at.x - other.x, at.z - other.z).length())
	return best


func _hit(game: Node3D, at: Vector3) -> Dictionary:
	for mask: int in [8, 1]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 200.0, at.z), Vector3(at.x, -60.0, at.z), mask, [game.player.get_rid()])
		var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			return hit
	return {}


## Có cây, đá, nhà trong vòng 1 m quanh chỗ đứng.
func _blocked(game: Node3D, at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.9
	query.shape = shape
	query.transform.origin = at + Vector3.UP * 1.3
	query.exclude = [game.player.get_rid()]
	return not game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
