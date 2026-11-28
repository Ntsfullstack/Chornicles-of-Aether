class_name MonsterShapes
extends RefCounted

const ROCK := preload("res://assets/kaykit/forest/models/Rock_2_C_Color1.gltf")

static func build(kind: String, skeleton: Skeleton3D, scratch: Node3D, tint: Color) -> Array[Dictionary]:
    var parts: Array[Dictionary] = []
    if kind == "stone_sentinel":
        _golem(parts, scratch)
    elif kind == "aether_mote":
        _crystal(parts, scratch, "chest", Vector3(0, 1.22, 0), Vector3(0.55, 0.7, 0.55), Color("#9ACAC7"), true)
        for side: float in [-1.0, 1.0]:
            _crystal(parts, scratch, "chest", Vector3(0.57 * side, 1.22, 0),
                Vector3(0.18, 0.31, 0.18), Color("#DFD7A0"), true)
    elif kind == "mist_wraith":
        for side: float in [-1.0, 1.0]:
            _add(parts, scratch, SphereMesh.new(), "head", Vector3(side * 0.12, 1.62, 0.34),
                Vector3(0.095, 0.047, 0.072), tint, true)
    else:
        _slime(parts, scratch, kind, tint)
    for piece: Dictionary in parts:
        assert(skeleton.find_bone(piece["bone"]) >= 0)
    return parts


static func _golem(parts: Array[Dictionary], scratch: Node3D) -> void:
    var rock_model := ROCK.instantiate()
    var rock: Mesh = (rock_model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
    var bounds := rock.get_aabb()
    var normalize := Transform3D(Basis.IDENTITY, -bounds.get_center())
    var slate := Color("#637975")
    var granite := Color("#454F61")
    _add(parts, scratch, rock, "chest", Vector3(0, 1.03, 0), Vector3(1.33, 1.1, 0.92) / bounds.size, slate, false, normalize)
    _add(parts, scratch, rock, "head", Vector3(0, 1.71, 0.19), Vector3(0.72, 0.56, 0.57) / bounds.size, granite, false, normalize)
    _crystal(parts, scratch, "chest", Vector3(0, 1.24, 0.42), Vector3(0.32, 0.4, 0.18), Color("#7DE5D5"), true)
    for side: float in [-1.0, 1.0]:
        var suffix := ".r" if side < 0 else ".l"
        _add(parts, scratch, rock, "upperarm" + suffix, Vector3(0.51 * side, 1.19, 0), Vector3(0.52, 0.61, 0.54) / bounds.size, slate, false, normalize)
        _add(parts, scratch, rock, "lowerarm" + suffix, Vector3(0.87 * side, 1.07, 0), Vector3(0.48, 0.57, 0.5) / bounds.size, granite, false, normalize)
        _add(parts, scratch, rock, "lowerleg" + suffix, Vector3(0.29 * side, 0.36, 0), Vector3(0.51, 0.73, 0.57) / bounds.size, granite, false, normalize)
        _crystal(parts, scratch, "upperarm" + suffix, Vector3(0.57 * side, 1.55, -0.17), Vector3(0.2, 0.55, 0.28), Color("#4CBAA9"), false)
        _add(parts, scratch, SphereMesh.new(), "head", Vector3(0.14 * side, 1.72, 0.45), Vector3(0.09, 0.045, 0.07), Color("#B4FFEA"), true)
    rock_model.free()


static func _slime(parts: Array[Dictionary], scratch: Node3D, kind: String, tint: Color) -> void:
    var gel := SphereMesh.new()
    gel.radial_segments = 14
    gel.rings = 7
    _add(parts, scratch, gel, "root", Vector3(0, 0.48, 0), Vector3(1.28, 0.96, 1.12), tint)
    for side: float in [-1.0, 1.0]:
        _add(parts, scratch, gel, "root", Vector3(0.17 * side, 0.57, 0.47), Vector3(0.13, 0.18, 0.10), Color("#1B2439"))
    match kind:
        "slime_fire":
            _crystal(parts, scratch, "root", Vector3(0.06, 0.94, -0.08), Vector3(0.43, 0.53, 0.38), Color("#FFC664"), true)
        "slime_water":
            _add(parts, scratch, gel, "root", Vector3(0.08, 1.03, -0.04), Vector3(0.29, 0.36, 0.29), tint.lightened(0.35))
        "slime_earth":
            for side: float in [-1.0, 1.0]:
                _add(parts, scratch, BoxMesh.new(), "root", Vector3(0.42 * side, 0.46, 0.03), Vector3(0.44, 0.43, 0.56), tint.darkened(0.36))
        "slime_wood":
            for side: float in [-1.0, 1.0]:
                _add(parts, scratch, gel, "root", Vector3(0.25 * side, 1.02, 0.03), Vector3(0.53, 0.14, 0.3), tint.lightened(0.28), false,
                    Transform3D(Basis(Vector3.FORWARD, side * 0.34), Vector3.ZERO))
        "slime_metal":
            for side: float in [-1.0, 1.0]:
                _crystal(parts, scratch, "root", Vector3(0.32 * side, 0.86, -0.02), Vector3(0.24, 0.44, 0.26), Color("#F6E4AA"), false)


static func _crystal(parts: Array[Dictionary], scratch: Node3D, bone: String, at: Vector3,
        size: Vector3, color: Color, glow: bool) -> void:
    var point := PrismMesh.new()
    point.left_to_right = 0.42
    _add(parts, scratch, point, bone, at, size, color, glow,
        Transform3D(Basis(Vector3.UP, 0.47), Vector3.ZERO))


static func _add(parts: Array[Dictionary], scratch: Node3D, mesh: Mesh, bone: String,
        at: Vector3, size: Vector3, color: Color, glow: bool = false,
        local: Transform3D = Transform3D.IDENTITY) -> void:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    scratch.add_child(instance)
    parts.append({"mesh": instance, "bone": bone, "color": color, "glow": glow,
        "transform": Transform3D(Basis.from_scale(size), at) * local})
