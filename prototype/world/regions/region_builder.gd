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
