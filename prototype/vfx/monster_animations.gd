class_name MonsterAnimations
extends RefCounted

const BONES := {
    "hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "head": "Head",
    "upperarm.l": "upperarm_l", "lowerarm.l": "lowerarm_l", "hand.l": "hand_l",
    "upperarm.r": "upperarm_r", "lowerarm.r": "lowerarm_r", "hand.r": "hand_r",
    "upperleg.l": "thigh_l", "lowerleg.l": "calf_l", "foot.l": "foot_l", "toes.l": "ball_l",
    "upperleg.r": "thigh_r", "lowerleg.r": "calf_r", "foot.r": "foot_r", "toes.r": "ball_r",
}
const CLIPS := {
    "Idle_A": ["general", "Idle_A"], "Walking_A": ["move", "Walking_A"],
    "Running_A": ["move", "Running_A"], "Hit_B": ["general", "Hit_B"],
    "Death_A": ["general", "Death_A"], "Skeletons_Taunt": ["special", "Skeletons_Taunt"],
    "Melee_1H_Attack_Chop": ["melee", "Melee_1H_Attack_Chop"],
    "Melee_1H_Attack_Slice_Diagonal": ["melee", "Melee_1H_Attack_Slice_Diagonal"],
    "Melee_1H_Attack_Slice_Horizontal": ["melee", "Melee_1H_Attack_Slice_Horizontal"],
    "Melee_1H_Attack_Jump_Chop": ["melee", "Melee_1H_Attack_Jump_Chop"],
    "Melee_Block": ["melee", "Melee_Block"],
    "Melee_Block_Attack": ["melee", "Melee_Block_Attack"],
    "Melee_Blocking": ["melee", "Melee_Blocking"],
    "Ranged_Bow_Release": ["general", "Throw"],
    "Ranged_Magic_Raise": ["ranged", "Ranged_Magic_Raise"],
    "Ranged_Magic_Shoot": ["ranged", "Ranged_Magic_Shoot"],
}
static var _libraries: Dictionary = {}


static func library_for(rig: String, target: Skeleton3D, key: String) -> AnimationLibrary:
    if _libraries.has(key):
        return _libraries[key]
    var library := AnimationLibrary.new()
    if rig == "puglin":
        _puglin(library, target)
    elif rig == "gel":
        _gel(library, target)
    else:
        _retarget(library, target)
    _libraries[key] = library
    return library


static func _retarget(library: AnimationLibrary, target: Skeleton3D) -> void:
    var sources: Dictionary = {}
    for key: String in ["general", "move", "melee", "special", "ranged"]:
        var packed := load(KayKitCharacter.ANIMATION_SOURCES[key]) as PackedScene
        sources[key] = packed.instantiate()
    for clip_name: String in CLIPS:
        var info: Array = CLIPS[clip_name]
        var scene: Node3D = sources[info[0]]
        var source: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
        var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
        var clip := player.get_animation(info[1])
        var animation := Animation.new()
        animation.length = clip.length
        animation.loop_mode = Animation.LOOP_LINEAR if clip_name in ["Idle_A", "Walking_A", "Running_A"] else Animation.LOOP_NONE
        for source_name: String in BONES:
            var target_name: String = BONES[source_name]
            var source_index := source.find_bone(source_name)
            var target_index := target.find_bone(target_name)
            if source_index < 0 or target_index < 0:
                continue
            var old_path := NodePath("%s:%s" % [scene.get_path_to(source), source_name])
            var path := NodePath("%s:%s" % [target.get_parent().get_parent().get_path_to(target), target_name])
            _map_rotation(clip, animation, source, target, source_index, target_index,
                clip.find_track(old_path, Animation.TYPE_ROTATION_3D), path)
            if source_name == "hips":
                _map_hips(clip, animation, source, target, source_index, target_index,
                    clip.find_track(old_path, Animation.TYPE_POSITION_3D), path)
        library.add_animation(clip_name, animation)
    for scene: Node3D in sources.values():
        scene.free()


static func _map_rotation(clip: Animation, animation: Animation, source: Skeleton3D, target: Skeleton3D,
        source_index: int, target_index: int, old_track: int, path: NodePath) -> void:
    var source_rest := source.get_bone_rest(source_index).basis.get_rotation_quaternion()
    var target_rest := target.get_bone_rest(target_index).basis.get_rotation_quaternion()
    var source_frame := source.get_bone_global_rest(source_index).basis.orthonormalized().get_rotation_quaternion()
    var target_frame := target.get_bone_global_rest(target_index).basis.orthonormalized().get_rotation_quaternion()
    var axes := target_frame.inverse() * source_frame
    var track := animation.add_track(Animation.TYPE_ROTATION_3D)
    animation.track_set_path(track, path)
    if old_track < 0:
        animation.rotation_track_insert_key(track, 0.0, target_rest)
        return
    for index in clip.track_get_key_count(old_track):
        var pose: Quaternion = clip.track_get_key_value(old_track, index)
        var delta := source_rest.inverse() * pose
        var mapped := (target_rest * axes * delta * axes.inverse()).normalized()
        animation.rotation_track_insert_key(track, clip.track_get_key_time(old_track, index), mapped)


static func _map_hips(clip: Animation, animation: Animation, source: Skeleton3D, target: Skeleton3D,
        source_index: int, target_index: int, old_track: int, path: NodePath) -> void:
    var source_rest := source.get_bone_rest(source_index).origin
    var target_rest := target.get_bone_rest(target_index).origin
    var source_parent := source.get_bone_global_rest(source.get_bone_parent(source_index)).basis
    var target_parent := target.get_bone_global_rest(target.get_bone_parent(target_index)).basis
    var axes := target_parent.inverse() * source_parent
    var track := animation.add_track(Animation.TYPE_POSITION_3D)
    animation.track_set_path(track, path)
    if old_track < 0:
        animation.position_track_insert_key(track, 0.0, target_rest)
        return
    for index in clip.track_get_key_count(old_track):
        var position: Vector3 = clip.track_get_key_value(old_track, index)
        var offset := axes * (position - source_rest)
        animation.position_track_insert_key(track, clip.track_get_key_time(old_track, index),
            target_rest + offset.limit_length(0.48) * 0.75)


static func _puglin(library: AnimationLibrary, skeleton: Skeleton3D) -> void:
    var root := skeleton.get_parent().get_parent()
    var rig := NodePath(root.get_path_to(skeleton))
    const REST := [0.0, 0.0, 0.0, 0.0, 0.0]
    const MOTIONS := {
        "Idle_A": [1.35, true, [0.0, 0.07, 0.0, -0.05, 0.0], [0, 3, 0, -3, 0]],
        "Walking_A": [0.70, true, [0.0, 0.16, 0.0, -0.12, 0.0], [0, 10, 2, -7, 0]],
        "Running_A": [0.46, true, [0.0, 0.27, 0.0, -0.2, 0.0], [0, 17, 4, -9, 0]],
        "Skeletons_Taunt": [0.42, false, REST, [0, -15, -22, -19, -16]],
        "Melee_1H_Attack_Chop": [0.48, false, REST, [-16, -28, 27, 15, 0]],
        "Hit_B": [0.38, false, REST, [0, -21, -9, 6, 0]],
        "Death_A": [0.64, false, REST, [0, 10, 26, 57, 72]],
    }
    for clip_name: String in MOTIONS:
        var motion: Array = MOTIONS[clip_name]
        var clip := Animation.new()
        clip.length = motion[0]
        clip.loop_mode = Animation.LOOP_LINEAR if motion[1] else Animation.LOOP_NONE
        for label: String in ["pelvis", "spine_01", "Head", "upperarm_l", "upperarm_r", "thigh_l", "thigh_r"]:
            var bone := skeleton.find_bone(label)
            var track := clip.add_track(Animation.TYPE_ROTATION_3D)
            clip.track_set_path(track, NodePath("%s:%s" % [rig, label]))
            var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
            var frame := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
            for i in 5:
                var pitch: float = motion[3][i]
                var swing: float = motion[2][i]
                var axis := frame.inverse() * Vector3.RIGHT
                var angle := deg_to_rad(pitch * (1.0 if label == "Head" else 0.4))
                if label.begins_with("upperarm") or label.begins_with("thigh"):
                    var side := 1.0 if label.ends_with("_l") else -1.0
                    var lowered := Quaternion(frame.inverse() * Vector3.BACK, side * -0.75 if label.begins_with("upperarm") else 0.0)
                    rest = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * lowered
                    angle = swing * side
                clip.rotation_track_insert_key(track, clip.length * i / 4.0, (rest * Quaternion(axis.normalized(), angle)).normalized())
        library.add_animation(clip_name, clip)


static func _gel(library: AnimationLibrary, skeleton: Skeleton3D) -> void:
    var model := skeleton.get_parent().get_parent()
    var path := "%s:root" % model.get_path_to(skeleton)
    var index := skeleton.find_bone("root")
    var rest := skeleton.get_bone_rest(index).origin
    const CLIP_MOTIONS := {
        "Idle_A": [1.2, true, [0.0, 0.08, 0.0, -0.04, 0.0]],
        "Walking_A": [0.70, true, [0.0, 0.11, 0.23, 0.11, 0.0]],
        "Running_A": [0.45, true, [0.0, 0.16, 0.28, 0.08, 0.0]],
        "Skeletons_Taunt": [0.55, false, [0.0, -0.10, -0.17, -0.20, -0.23]],
        "Jump_Start": [0.85, false, [0.0, -0.12, -0.15, 0.55, 0.37]],
        "Jump_Land": [0.45, false, [0.37, -0.24, -0.10, 0.1, 0.0]],
        "Mote_Gather": [0.8, false, [0.0, -0.11, 0.08, 0.25, 0.36]],
        "Mote_Heal": [0.55, false, [0.36, 0.52, 0.3, 0.2, 0.0]],
        "Mote_Fire": [0.48, false, [0.36, 0.15, 0.06, -0.09, 0.0]],
        "Melee_1H_Attack_Chop": [0.48, false, [-0.23, 0.1, 0.29, 0.06, 0.0]],
        "Ranged_Bow_Release": [0.55, false, [-0.08, 0.1, 0.21, 0.05, 0.0]],
        "Hit_B": [0.32, false, [0.0, -0.18, -0.08, 0.02, 0.0]],
        "Death_A": [0.75, false, [0.0, -0.17, -0.37, -0.58, -0.80]],
    }
    for label: String in CLIP_MOTIONS:
        var info: Array = CLIP_MOTIONS[label]
        var clip := Animation.new()
        clip.length = info[0]
        clip.loop_mode = Animation.LOOP_LINEAR if info[1] else Animation.LOOP_NONE
        var vertical := clip.add_track(Animation.TYPE_POSITION_3D)
        clip.track_set_path(vertical, NodePath(path))
        var stretch := clip.add_track(Animation.TYPE_SCALE_3D)
        clip.track_set_path(stretch, NodePath(path))
        var parent_index := skeleton.get_bone_parent(index)
        var parent_frame := skeleton.get_bone_global_rest(parent_index).basis if parent_index >= 0 else Basis.IDENTITY
        var up := parent_frame.inverse() * Vector3.UP
        var local_up := (skeleton.get_bone_global_rest(index).basis.inverse() * Vector3.UP).abs()
        for i in 5:
            var height: float = info[2][i]
            var at := clip.length * i / 4.0
            clip.position_track_insert_key(vertical, at, rest + up * maxf(height, 0.0))
            var width := 1.0 - height * 0.36
            clip.scale_track_insert_key(stretch, at, Vector3.ONE * width + local_up * (1.0 + height - width))
        library.add_animation(label, clip)
