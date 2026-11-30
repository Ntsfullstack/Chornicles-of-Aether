extends StaticBody3D

const FX := preload("res://prototype/vfx/skill_fx_kit.gd")

var growth_id: String
var chest_id: String

func build(id: String, vines: bool, covered_chest: String = "") -> void:
    growth_id = id
    chest_id = covered_chest
    name = id
    add_to_group("burnable_growth")
    var collider := CollisionShape3D.new()
    var barrier := BoxShape3D.new()
    barrier.size = Vector3(2.45, 1.7, 0.84)
    collider.shape = barrier
    collider.position.y = 0.85
    add_child(collider)

    var stem := CylinderMesh.new()
    stem.top_radius = 0.047
    stem.bottom_radius = 0.11
    stem.height = 1.0
    stem.radial_segments = 5
    var stems := MultiMesh.new()
    stems.transform_format = MultiMesh.TRANSFORM_3D
    stems.mesh = stem
    stems.instance_count = 19
    for i in stems.instance_count:
        var footing := Vector3(-1.1 + float(i % 7) * 0.35, 0.04, sin(i * 2.4) * 0.4)
        var tip := footing + Vector3(cos(i * 2.4) * (0.93 if vines else 0.58), 0.75 + absf(sin(i)) * 1.02, sin(i * 1.7) * 0.5)
        var delta: Vector3 = tip - footing
        var axis: Vector3 = Vector3.UP.cross(delta).normalized()
        var basis := Basis(axis, Vector3.UP.angle_to(delta))
        stems.set_instance_transform(i, Transform3D(basis * Basis.from_scale(Vector3(1.0, delta.length(), 1.0)), footing.lerp(tip, 0.5)))
    var geometry := MultiMeshInstance3D.new()
    geometry.multimesh = stems
    var surface := StandardMaterial3D.new()
    surface.albedo_color = Color("#535C30") if vines else Color("#3B4729")
    geometry.material_override = surface
    geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    geometry.visibility_range_end = 35.0
    add_child(geometry)

func burn() -> void:
    if is_queued_for_deletion():
        return
    FX.play(get_parent(), "fire_flame_pillar", global_position, rotation.y, "fire", 0.6)
    collision_layer = 0
    hide()
    queue_free()
