class_name BoneProportions
extends SkeletonModifier3D

# Entries are a scale, an Euler rotation in degrees, and a local translation.
var adjustments: Dictionary = {}

func _process_modification_with_delta(_delta: float) -> void:
    var skeleton := get_skeleton()
    for bone_name: String in adjustments:
        var index := skeleton.find_bone(bone_name)
        if index < 0:
            continue
        var entry: Array = adjustments[bone_name]
        var stretch: Vector3 = entry[0]
        var turn: Vector3 = entry[1]
        var offset: Vector3 = entry[2]
        skeleton.set_bone_pose_scale(index, skeleton.get_bone_pose_scale(index) * stretch)
        var rotation := Quaternion.from_euler(turn * (PI / 180.0))
        skeleton.set_bone_pose_rotation(index, (skeleton.get_bone_pose_rotation(index) * rotation).normalized())
        skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index) + offset)
