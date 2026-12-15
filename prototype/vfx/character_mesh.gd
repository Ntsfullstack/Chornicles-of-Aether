class_name CharacterMesh
extends RefCounted

const TOON := preload("res://prototype/shaders/toon.gdshader")
const OUTLINE := preload("res://prototype/shaders/outline.gdshader")
static var _geometry: Dictionary = {}

# Each piece supplies its source mesh, an optional rigid bone, and its bind-space
# transform. Skinned pieces retain their original bind poses and bone names.
static func pieces(skeleton: Skeleton3D) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
        var parent := mesh.get_parent()
        if mesh.skin != null and parent == skeleton and mesh.transform.is_equal_approx(Transform3D.IDENTITY):
            result.append({"mesh": mesh})
        elif mesh.skin == null and parent is BoneAttachment3D:
            var bone := skeleton.find_bone(parent.bone_name)
            if bone >= 0:
                result.append({"mesh": mesh, "bone": parent.bone_name,
                    "transform": skeleton.get_bone_global_rest(bone) * mesh.transform})
    return result

static func merge(skeleton: Skeleton3D, parts: Array[Dictionary], key: String,
        width: float, tint: Color = Color.WHITE, mist: bool = false) -> MeshInstance3D:
    if not _geometry.has(key):
        _geometry[key] = _combine(skeleton, parts)
    var data: Dictionary = _geometry[key]
    var result := MeshInstance3D.new()
    result.name = "MergedBody"
    result.set_meta("merged_toon", true)
    result.mesh = data["mesh"]
    result.skin = data["skin"]
    # The mesh's skeleton path is relative to the mesh itself.
    result.skeleton = NodePath("..")
    # Animation and proportions can move a limb beyond its rest AABB.
    result.extra_cull_margin = 0.6
    skeleton.add_child(result)
    var styles: Array = data["styles"]
    for index in styles.size():
        var texture: Texture2D = styles[index]
        var material := ShaderMaterial.new()
        material.shader = TOON
        material.set_shader_parameter("use_texture", texture != null)
        material.set_shader_parameter("albedo_texture", texture)
        material.set_shader_parameter("character_vertex_color", true)
        material.set_shader_parameter("character_tint", tint)
        material.set_shader_parameter("character_mist", mist)
        var outline := ShaderMaterial.new()
        outline.shader = OUTLINE
        outline.set_shader_parameter("outline_width", width)
        outline.set_shader_parameter("character_cutout", true)
        outline.set_shader_parameter("character_mist", mist)
        material.next_pass = outline
        material.set_meta("character_outline", outline)
        result.set_surface_override_material(index, material)
    return result

static func _combine(skeleton: Skeleton3D, parts: Array[Dictionary]) -> Dictionary:
    var skin := Skin.new()
    var binds: Dictionary = {}
    var groups: Dictionary = {}
    var atlas := _first_atlas(parts)
    for part: Dictionary in parts:
        var node: MeshInstance3D = part["mesh"]
        var source := node.mesh
        var remap := PackedInt32Array()
        if node.skin != null:
            for bind in node.skin.get_bind_count():
                var name := node.skin.get_bind_name(bind)
                if name.is_empty():
                    name = skeleton.get_bone_name(node.skin.get_bind_bone(bind))
                remap.append(_bind(skin, binds, name, node.skin.get_bind_pose(bind)))
        else:
            var name: String = part["bone"]
            var rest := skeleton.get_bone_global_rest(skeleton.find_bone(name))
            remap.append(_bind(skin, binds, name, rest.affine_inverse()))
        for surface in source.get_surface_count():
            var material := node.get_active_material(surface) as StandardMaterial3D
            var texture: Texture2D = material.albedo_texture if material else null
            var surface_texture := texture if texture != null else atlas
            var key := surface_texture.get_instance_id() if surface_texture else 0
            if not groups.has(key):
                groups[key] = {"texture": surface_texture, "arrays": _empty_arrays()}
            var color := material.albedo_color if material else Color.WHITE
            if part.has("color"):
                color = part["color"]
            # Alpha encodes the shader mode and stays constant across a triangle.
            if part.get("torn", false):
                color.a = 0.25
            elif part.get("glow", false):
                color.a = 0.5
            else:
                color.a = 1.0 if texture else 0.75
            var authored: Array = source.surface_get_arrays(surface)
            _append(groups[key]["arrays"], authored, remap, color,
                part.get("transform", Transform3D.IDENTITY))
    # The merged mesh is rebuilt at runtime, so it loses the LODs the importer made.
    # Regenerate them once per model (cached in _geometry): distant villagers then
    # draw ~1/4 of the triangles in the colour, outline and shadow passes.
    var importer := ImporterMesh.new()
    var styles: Array[Texture2D] = []
    for group: Dictionary in groups.values():
        var arrays: Array = group["arrays"]
        importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
        styles.append(group["texture"])
    importer.generate_lods(25.0, 60.0, [])
    return {"mesh": importer.get_mesh(), "skin": skin, "styles": styles}

static func _first_atlas(parts: Array[Dictionary]) -> Texture2D:
    for part: Dictionary in parts:
        var node: MeshInstance3D = part["mesh"]
        for index in node.mesh.get_surface_count():
            var material := node.get_active_material(index) as StandardMaterial3D
            if material != null and material.albedo_texture != null:
                return material.albedo_texture
    return null

static func _bind(skin: Skin, binds: Dictionary, name: StringName, rest: Transform3D) -> int:
    var key: Array = [name, rest]
    if not binds.has(key):
        binds[key] = skin.get_bind_count()
        skin.add_named_bind(name, rest)
    return binds[key]

static func _empty_arrays() -> Array:
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
    arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
    arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
    arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
    arrays[Mesh.ARRAY_BONES] = PackedInt32Array()
    arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array()
    return arrays

static func _append(output: Array, source: Array, remap: PackedInt32Array,
        color: Color, transform: Transform3D) -> void:
    var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL] if source[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
    var uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV] if source[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
    var bones: PackedInt32Array = source[Mesh.ARRAY_BONES] if source[Mesh.ARRAY_BONES] != null else PackedInt32Array()
    var weights: PackedFloat32Array = source[Mesh.ARRAY_WEIGHTS] if source[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
    var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX] if source[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
    var positions: PackedVector3Array = output[Mesh.ARRAY_VERTEX]
    var merged_normals: PackedVector3Array = output[Mesh.ARRAY_NORMAL]
    var merged_uv: PackedVector2Array = output[Mesh.ARRAY_TEX_UV]
    var colors: PackedColorArray = output[Mesh.ARRAY_COLOR]
    var merged_bones: PackedInt32Array = output[Mesh.ARRAY_BONES]
    var merged_weights: PackedFloat32Array = output[Mesh.ARRAY_WEIGHTS]
    var indices: PackedInt32Array = output[Mesh.ARRAY_INDEX]
    var base := positions.size()
    var stride := 8 if bones.size() == vertices.size() * 8 else (4 if not bones.is_empty() else 0)
    var normal_basis := transform.basis.inverse().transposed()
    for i in vertices.size():
        positions.append(transform * vertices[i])
        merged_normals.append((normal_basis * normals[i]).normalized() if not normals.is_empty() else Vector3.UP)
        merged_uv.append(uv[i] if not uv.is_empty() else Vector2.ZERO)
        colors.append(color)
        for j in 8:
            var index := i * stride + j
            merged_bones.append(remap[bones[index]] if j < stride else remap[0])
            merged_weights.append(weights[index] if j < stride else float(stride == 0 and j == 0))
    if source_indices.is_empty():
        for i in vertices.size():
            indices.append(base + i)
    else:
        for index in source_indices:
            indices.append(base + index)
    output[Mesh.ARRAY_VERTEX] = positions
    output[Mesh.ARRAY_NORMAL] = merged_normals
    output[Mesh.ARRAY_TEX_UV] = merged_uv
    output[Mesh.ARRAY_COLOR] = colors
    output[Mesh.ARRAY_BONES] = merged_bones
    output[Mesh.ARRAY_WEIGHTS] = merged_weights
    output[Mesh.ARRAY_INDEX] = indices
