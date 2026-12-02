class_name ItemModels
extends RefCounted

const HIGHLAND_MODEL_FALLBACKS: Dictionary = {
    "res://assets/custom/items/dragonscale_armor.glb": "res://assets/custom/items/eclipse_armor.glb",
    "res://assets/custom/items/dragonscale_amulet.glb": "res://assets/custom/items/eclipse_amulet.glb",
    "res://assets/custom/items/dragonscale_charm.glb": "res://assets/custom/items/eclipse_charm.glb",
    "res://assets/custom/items/dragonscale_ring.glb": "res://assets/custom/items/eclipse_ring.glb",
}

static var _meshes: Dictionary = {}


static func parts(path: String) -> Array:
    if not _meshes.has(path):
        var meshes: Array[Dictionary] = []
        var model_path: String = path if ResourceLoader.exists(path) else HIGHLAND_MODEL_FALLBACKS.get(path, "")
        var packed: PackedScene = load(model_path) as PackedScene if ResourceLoader.exists(model_path) else null
        if packed != null:
            var scene: Node3D = packed.instantiate() as Node3D
            _collect(scene, Transform3D.IDENTITY, meshes)
            scene.free()
        _meshes[path] = meshes
    return _meshes[path]


static func _collect(node: Node3D, parent: Transform3D, output: Array[Dictionary]) -> void:
    var pose: Transform3D = parent * node.transform
    if node is MeshInstance3D and node.mesh != null:
        output.append({"mesh": node.mesh, "pose": pose})
    for child: Node in node.get_children():
        if child is Node3D:
            _collect(child, pose, output)


static func bounds(path: String) -> AABB:
    var box: AABB = AABB()
    for part: Dictionary in parts(path):
        var pose: Transform3D = part["pose"]
        var mesh: Mesh = part["mesh"]
        var piece: AABB = pose * mesh.get_aabb()
        box = box.merge(piece) if box.has_volume() else piece
    return box


static func model(path: String, target_size: float = 0.0, tint: Color = Color.WHITE,
        feet: bool = false, range_end: float = 25.0) -> Node3D:
    var root: Node3D = Node3D.new()
    var fit: Transform3D = _fit(path, target_size, feet)
    for part: Dictionary in parts(path):
        var piece: MeshInstance3D = MeshInstance3D.new()
        piece.mesh = part["mesh"]
        piece.transform = fit * part["pose"]
        _style(piece, tint, range_end)
        root.add_child(piece)
    return root


static func _fit(path: String, target_size: float, feet: bool) -> Transform3D:
    if target_size <= 0.0:
        return Transform3D.IDENTITY
    var box: AABB = bounds(path)
    var factor: float = target_size / maxf(0.001, box.get_longest_axis_size())
    var center: Vector3 = box.get_center()
    if feet:
        center.y = box.position.y
    return Transform3D(Basis.from_scale(Vector3.ONE * factor), -center * factor)


static func _style(piece: GeometryInstance3D, tint: Color, range_end: float) -> void:
    piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    piece.visibility_range_end = range_end
    if tint == Color.WHITE or not piece is MeshInstance3D:
        return
    var mesh_piece: MeshInstance3D = piece as MeshInstance3D
    for surface: int in mesh_piece.mesh.get_surface_count():
        var source: StandardMaterial3D = mesh_piece.mesh.surface_get_material(surface) as StandardMaterial3D
        if source != null:
            var material: StandardMaterial3D = source.duplicate() as StandardMaterial3D
            material.albedo_color = source.albedo_color * tint
            mesh_piece.set_surface_override_material(surface, material)


static func batch(parent: Node3D, path: String, positions: Array[Vector3],
        target_size: float, range_end: float) -> void:
    var fit: Transform3D = _fit(path, target_size, true)
    for part: Dictionary in parts(path):
        var multi: MultiMesh = MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = part["mesh"]
        multi.instance_count = positions.size()
        for i: int in positions.size():
            var pose: Transform3D = Transform3D(Basis(Vector3.UP, i * 1.2), positions[i])
            multi.set_instance_transform(i, pose * fit * part["pose"])
        var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
        instance.multimesh = multi
        _style(instance, Color.WHITE, range_end)
        parent.add_child(instance)


static func hold(character: KayKitCharacter, id: String, hand: String = "r") -> Node3D:
    var item: ItemData = ItemDB.get_item(id)
    if item.category == "tool":
        var tool: Node3D = WeaponForge.build(WeaponForge.for_entry({"item": item}))
        tool.scale = Vector3.ONE * item.hold_scale
        return character.attach_weapon_node(hand, tool)
    return character.attach_weapon_node(hand, model(item.model_path, 0.43))


## Food props share the same atlas. A mixed display uses one surface.
static func food_display(parent: Node3D, at: Vector3, entries: Array[Array], range_end: float = 24.0) -> void:
    food_display_batch(parent, [[at, entries]], range_end)

static func food_display_batch(parent: Node3D, displays: Array, range_end: float = 24.0) -> void:
    var builder: SurfaceTool = SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material: Material
    for display: Array in displays:
        var at: Vector3 = display[0]
        var entries: Array = display[1]
        for entry: Array in entries:
            var path: String = "res://assets/food/" + str(entry[0]) + ".glb"
            var fit: Transform3D = _fit(path, float(entry[2]), true)
            fit.origin += at + Vector3(entry[1])
            for part: Dictionary in parts(path):
                var source: ArrayMesh = part["mesh"] as ArrayMesh
                var pose: Transform3D = fit * part["pose"]
                for surface: int in source.get_surface_count():
                    if material == null:
                        material = source.surface_get_material(surface)
                    builder.append_from(source, surface, pose)
    builder.set_material(material)
    var mesh: ArrayMesh = builder.commit()
    if mesh == null:
        return
    var display: MultiMeshInstance3D = MultiMeshInstance3D.new()
    display.multimesh = MultiMesh.new()
    display.multimesh.transform_format = MultiMesh.TRANSFORM_3D
    display.multimesh.mesh = mesh
    display.multimesh.instance_count = 1
    display.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
    display.position = Vector3.ZERO
    _style(display, Color.WHITE, range_end)
    parent.add_child(display)
