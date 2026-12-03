extends Node3D

const ToonShader: Shader = preload("res://prototype/shaders/toon.gdshader")
const MapAreaScript = preload("res://prototype/map_area.gd")


func _material(color: Color) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = ToonShader
    material.set_shader_parameter("base_color", color)
    material.set_shader_parameter("shadow_color", Color("#4A3B5C"))
    material.set_shader_parameter("highlight_color", Color("#F2E6C9"))
    material.set_shader_parameter("rim_color", Color("#6FB3B8"))
    return material

func _local_aabb(instance: Node3D) -> AABB:
    var box := AABB()
    var first := true
    for m in instance.find_children("*", "MeshInstance3D", true, false):
        var mi := m as MeshInstance3D
        var t: Transform3D = instance.global_transform.affine_inverse() * mi.global_transform
        var b: AABB = t * mi.get_aabb()
        box = b if first else box.merge(b)
        first = false
    return box

func _add_map_footprint(map_area: MapAreaScript, node: Node3D, tint: Color, rounded := false) -> void:
    var box := node.global_transform * _local_aabb(node)
    var footprint := Rect2(map_area.local(box.position), Vector2(box.size.x, box.size.z))
    if footprint.intersects(map_area.bounds) and footprint.has_area():
        map_area.features.append({"area": footprint, "color": tint, "round": rounded})


## Thêm các mức chi tiết (LOD) cho mesh ghép lúc chạy (SurfaceTool không tự tạo LOD như mesh import):
## cây ở xa vẽ bằng bản ít tam giác hơn.
static func with_lods(mesh: Mesh) -> Mesh:
    if mesh == null or not mesh is ArrayMesh:
        return mesh
    var importer := ImporterMesh.new()
    for surface: int in mesh.get_surface_count():
        importer.add_surface(mesh.surface_get_primitive_type(surface), mesh.surface_get_arrays(surface), [], {},
            mesh.surface_get_material(surface))
    importer.generate_lods(25.0, 60.0, [])
    var result: ArrayMesh = importer.get_mesh()
    return result if result != null and result.get_surface_count() > 0 else mesh


## MultiMesh chia theo ô (mặc định 32 m) để camera loại bỏ được ô ngoài khung nhìn/ở xa
## và LOD chọn theo khoảng cách từng ô (một MultiMesh phủ cả vùng thì luôn vẽ hết).
func chunked_multimesh(parent: Node3D, node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material,
        range_end: float, cast_shadow: bool = true, cell: float = 32.0) -> void:
    if mesh == null or transforms.is_empty():
        return
    var cells: Dictionary = {}
    for xf: Transform3D in transforms:
        var key := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
        if not cells.has(key):
            cells[key] = []
        (cells[key] as Array).append(xf)
    for key: Vector2i in cells:
        var list: Array = cells[key]
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh
        multi.instance_count = list.size()
        var box: AABB = (list[0] as Transform3D) * mesh.get_aabb()
        for i: int in list.size():
            var xf: Transform3D = list[i]
            multi.set_instance_transform(i, xf)
            box = box.merge(xf * mesh.get_aabb())
        multi.custom_aabb = box
        var node := MultiMeshInstance3D.new()
        node.name = "%s_%d_%d" % [node_name, key.x, key.y]
        node.multimesh = multi
        node.material_override = material
        node.visibility_range_end = range_end
        if not cast_shadow:
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(node)
