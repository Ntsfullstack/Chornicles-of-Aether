class_name WeaponParts
extends RefCounted

const MODEL_ROOT: String = "res://assets/kaykit/weapons/models/"
const PROPS_ROOT: String = "res://assets/kaykit/adventurers/props/"
const ATLAS: Texture2D = preload("res://assets/kaykit/weapons/models/weapons_bits_texture.png")
const GRIP_CELLS: Array[int] = [5, 6, 7, 12, 15, 16, 17, 20, 21, 22, 23, 29]
const GEM_CELLS: Array[int] = [8, 9, 10, 11, 18, 19, 24, 25, 26, 27, 28, 30, 31]
const PARTS: Array[String] = ["grip", "guard", "head", "gem"]
static var _cache: Dictionary = {}


static func model_path(model_name: String) -> String:
	if model_name.begins_with("res://"):
		return model_name
	if model_name in ["crossbow_2handed.gltf", "spellbook_closed.gltf"]:
		return PROPS_ROOT + model_name
	return MODEL_ROOT + model_name


static func cache_path(path: String) -> String:
	return "res://assets/weapons/parts/%s.res" % path.get_file().get_basename()


static func get_parts(model_name: String) -> ArrayMesh:
	var path: String = model_path(model_name)
	if not _cache.has(path):
		var cached_path: String = cache_path(path)
		_cache[path] = load(cached_path) if path.begins_with(MODEL_ROOT) and ResourceLoader.exists(cached_path) else extract(path)
	return _cache[path] as ArrayMesh


static func extract(path: String) -> ArrayMesh:
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	var root: Node3D = packed.instantiate() as Node3D
	var mesh: ArrayMesh = ArrayMesh.new()
	var sources: Array[Dictionary] = []
	_collect(root, Transform3D.IDENTITY, sources)
	root.free()
	if sources.is_empty():
		return null
	var bounds: AABB = sources[0].transform * (sources[0].mesh as Mesh).get_aabb()
	for source: Dictionary in sources:
		bounds = bounds.merge(source.transform * (source.mesh as Mesh).get_aabb())
	var is_atlas: bool = path.begins_with(MODEL_ROOT)
	var is_custom: bool = path.begins_with("res://assets/custom/weapons/")
	var stem: String = path.get_file().get_basename()
	var axial: bool = is_atlas and not (stem.begins_with("bow") or stem.begins_with("shield") or stem.begins_with("fist") or stem.begins_with("arrow"))
	var join_y: float = _join_y(stem, bounds)
	var buckets: Dictionary = {}
	for part: String in PARTS:
		var surface: SurfaceTool = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		buckets[part] = surface
	var texture: Texture2D = ATLAS if is_atlas else null
	for source: Dictionary in sources:
		var model: Mesh = source.mesh
		var transform: Transform3D = source.transform
		var normal_transform: Basis = transform.basis.inverse().transposed()
		for index in model.get_surface_count():
			var material: StandardMaterial3D = model.surface_get_material(index) as StandardMaterial3D
			if texture == null and material != null:
				texture = material.albedo_texture
			var arrays: Array = model.surface_get_arrays(index)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count: int = indices.size() if not indices.is_empty() else points.size()
			for start in range(0, count, 3):
				var a: int = indices[start] if not indices.is_empty() else start
				var b: int = indices[start + 1] if not indices.is_empty() else start + 1
				var c: int = indices[start + 2] if not indices.is_empty() else start + 2
				var uv: Vector2 = (uvs[a] + uvs[b] + uvs[c]) / 3.0 if not uvs.is_empty() else Vector2(0.5, 0.5)
				var mid: Vector3 = transform * ((points[a] + points[b] + points[c]) / 3.0)
				var part: String = "head" if is_custom else _part(uv, mid.y, join_y, axial, is_atlas)
				var surface: SurfaceTool = buckets[part]
				for vertex: int in [a, b, c]:
					surface.set_normal((normal_transform * normals[vertex]).normalized())
					surface.set_uv(uvs[vertex] if not uvs.is_empty() else Vector2(0.5, 0.5))
					if not colors.is_empty():
						surface.set_color(colors[vertex])
					surface.add_vertex(transform * points[vertex])
	for part: String in PARTS:
		var surface: SurfaceTool = buckets[part]
		var arrays: Array = surface.commit_to_arrays()
		if arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		surface.index()
		surface.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, part)
	mesh.set_meta("head_join", Vector3.UP * join_y)
	mesh.set_meta("grip_join", Vector3.UP * join_y)
	mesh.set_meta("grip_point", Vector3.ZERO)
	mesh.set_meta("texture", texture)
	mesh.set_meta("atlas", is_atlas)
	mesh.set_meta("custom_vcol", is_custom)
	return mesh


static func _part(uv: Vector2, y: float, join_y: float, axial: bool, atlas: bool) -> String:
	if not atlas:
		return "head"
	var cell: int = clampi(floori(uv.x * 8.0), 0, 7) + 8 * clampi(floori(uv.y * 4.0), 0, 3)
	if cell in GEM_CELLS and (not axial or y > join_y - 0.12):
		return "gem"
	if not axial:
		return "grip" if cell in GRIP_CELLS else "head"
	if y < join_y - 0.12:
		return "grip"
	if y < join_y + 0.12 and cell in GRIP_CELLS:
		return "grip"
	return "guard" if y < join_y + 0.12 else "head"


static func _join_y(stem: String, bounds: AABB) -> float:
	if stem.begins_with("spear"):
		return bounds.end.y - bounds.size.y * 0.22
	if stem.begins_with("staff") or stem in ["halberd", "scythe"]:
		return bounds.end.y - bounds.size.y * 0.23
	if stem.begins_with("axe") or stem.begins_with("hammer"):
		return bounds.end.y - bounds.size.y * 0.42
	return 0.16


static func _collect(node: Node3D, parent: Transform3D, sources: Array[Dictionary]) -> void:
	var transform: Transform3D = parent * node.transform
	if node is MeshInstance3D and node.mesh != null:
		sources.append({"transform": transform, "mesh": node.mesh})
	for child: Node in node.get_children():
		if child is Node3D:
			_collect(child, transform, sources)
