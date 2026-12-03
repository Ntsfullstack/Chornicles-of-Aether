extends SceneTree
## Chuyển (retarget) animation KayKit Rig_Medium sang khung xương kiểu UE của Quaternius
## (Fantasy Races Elf/Orc + Modular Outfits) → assets/custom/race_anims/race_humanoid.res.
## Hai rig đều tư thế chữ T, cùng hướng (+Z trước, +X trái): xoay của mỗi xương được chuyển
## bằng độ lệch toàn cục so với tư thế nghỉ; hông dịch theo tỉ lệ chiều cao hông.
##   godot --headless --path . --script res://tools/_bake_race_anims.gd

const OUT := "res://assets/custom/race_anims/race_humanoid.res"
const SOURCE_MODEL := "res://assets/kaykit/adventurers_extra/Druid.glb"
const TARGET_MODEL := "res://assets/quaternius/fantasy_races/Elf_Male.glb"
const TARGET_PATH := "Armature/Skeleton3D"
const FPS := 30.0
const BONES := {
    "hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "head": "Head",
    "upperarm.l": "upperarm_l", "lowerarm.l": "lowerarm_l", "hand.l": "hand_l",
    "upperarm.r": "upperarm_r", "lowerarm.r": "lowerarm_r", "hand.r": "hand_r",
    "upperleg.l": "thigh_l", "lowerleg.l": "calf_l", "foot.l": "foot_l", "toes.l": "ball_l",
    "upperleg.r": "thigh_r", "lowerleg.r": "calf_r", "foot.r": "foot_r", "toes.r": "ball_r",
}
## Nhân vật chibi KayKit thân rộng nên tay luôn dang xa người; với thân người thật thì khép tay thêm.
const ARM_DROP := {"upperarm_l": -24.0, "lowerarm_l": -24.0, "hand_l": -24.0,
    "upperarm_r": 24.0, "lowerarm_r": 24.0, "hand_r": 24.0}
const CLIPS := {
    "General": ["Idle_A", "Idle_B", "Interact", "PickUp", "Use_Item", "Hit_A", "Death_A", "Throw"],
    "MovementBasic": ["Walking_A", "Walking_B", "Walking_C", "Running_A"],
    "Simulation": ["Cheering", "Waving", "Sit_Chair_Idle", "Sit_Floor_Idle", "Lie_Idle"],
    "Tools": ["Holding_A", "Holding_B", "Holding_C", "Working_A", "Working_B", "Working_C", "Hammering",
        "Digging", "Chopping", "Sawing", "Pickaxing", "Fishing_Idle", "Lockpicking"],
}


func _initialize() -> void:
    var source_scene: Node = (load(SOURCE_MODEL) as PackedScene).instantiate()
    var target_scene: Node = (load(TARGET_MODEL) as PackedScene).instantiate()
    var source: Skeleton3D = source_scene.find_children("*", "Skeleton3D", true, false)[0]
    var target: Skeleton3D = target_scene.find_children("*", "Skeleton3D", true, false)[0]
    var source_rest: Array[Transform3D] = []
    for i: int in source.get_bone_count():
        source_rest.append(source.get_bone_global_rest(i))
    var target_rest: Array[Transform3D] = []
    for i: int in target.get_bone_count():
        target_rest.append(target.get_bone_global_rest(i))
    var hip_ratio: float = target_rest[target.find_bone("pelvis")].origin.y / source_rest[source.find_bone("hips")].origin.y
    var library := AnimationLibrary.new()
    for group: String in CLIPS:
        var scene: Node = (load("res://assets/kaykit/animations/Rig_Medium/Rig_Medium_%s.glb" % group) as PackedScene).instantiate()
        var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
        for clip: String in CLIPS[group]:
            if not player.has_animation(clip):
                push_warning("missing " + clip)
                continue
            library.add_animation(clip, _bake(player.get_animation(clip), source, source_rest, target, target_rest, hip_ratio))
        scene.free()
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
    var error: Error = ResourceSaver.save(library, OUT, ResourceSaver.FLAG_COMPRESS)
    print("[race_anims] %d clips → %s (err %d)" % [library.get_animation_list().size(), OUT, error])
    source_scene.free()
    target_scene.free()
    quit()


func _bake(clip: Animation, source: Skeleton3D, source_rest: Array[Transform3D], target: Skeleton3D,
        target_rest: Array[Transform3D], hip_ratio: float) -> Animation:
    var out := Animation.new()
    out.length = clip.length
    out.loop_mode = clip.loop_mode
    # Track xoay cho mọi xương được ghép, + vị trí hông.
    var tracks: Dictionary = {}
    for source_name: String in BONES:
        var track: int = out.add_track(Animation.TYPE_ROTATION_3D)
        out.track_set_path(track, NodePath("%s:%s" % [TARGET_PATH, BONES[source_name]]))
        tracks[source_name] = track
    var hip_track: int = out.add_track(Animation.TYPE_POSITION_3D)
    out.track_set_path(hip_track, NodePath("%s:pelvis" % TARGET_PATH))
    # Tra track nguồn theo tên xương.
    var source_tracks: Dictionary = {}
    for t: int in clip.get_track_count():
        var bone: String = str(clip.track_get_path(t).get_concatenated_subnames())
        var kind: int = clip.track_get_type(t)
        if kind == Animation.TYPE_ROTATION_3D or kind == Animation.TYPE_POSITION_3D:
            source_tracks["%s|%d" % [bone, kind]] = t
    var frames: int = maxi(1, int(ceil(clip.length * FPS)))
    for f: int in frames + 1:
        var time: float = minf(clip.length, f / FPS)
        var source_global: Array[Transform3D] = []
        source_global.resize(source.get_bone_count())
        for i: int in source.get_bone_count():
            var bone: String = source.get_bone_name(i)
            var local: Transform3D = source.get_bone_rest(i)
            var rot_key: String = "%s|%d" % [bone, Animation.TYPE_ROTATION_3D]
            var pos_key: String = "%s|%d" % [bone, Animation.TYPE_POSITION_3D]
            var basis: Basis = local.basis
            var origin: Vector3 = local.origin
            if source_tracks.has(rot_key):
                basis = Basis(clip.rotation_track_interpolate(source_tracks[rot_key], time))
            if source_tracks.has(pos_key):
                origin = clip.position_track_interpolate(source_tracks[pos_key], time)
            local = Transform3D(basis, origin)
            var parent: int = source.get_bone_parent(i)
            source_global[i] = local if parent < 0 else source_global[parent] * local
        var target_global: Array[Transform3D] = []
        target_global.resize(target.get_bone_count())
        var mapped: Dictionary = {}
        for source_name: String in BONES:
            mapped[BONES[source_name]] = source.find_bone(source_name)
        for i: int in target.get_bone_count():
            var parent: int = target.get_bone_parent(i)
            var parent_global: Transform3D = Transform3D.IDENTITY if parent < 0 else target_global[parent]
            var global: Transform3D = parent_global * target.get_bone_rest(i)
            var name: String = target.get_bone_name(i)
            if mapped.has(name):
                var s: int = mapped[name]
                var delta: Basis = source_global[s].basis.orthonormalized() * source_rest[s].basis.orthonormalized().inverse()
                var rest_basis: Basis = target_rest[i].basis.orthonormalized()
                if ARM_DROP.has(name):
                    rest_basis = Basis(Vector3.BACK, deg_to_rad(float(ARM_DROP[name]))) * rest_basis
                global.basis = delta * rest_basis
                if name == "pelvis":
                    global.origin = target_rest[i].origin + (source_global[s].origin - source_rest[s].origin) * hip_ratio
            target_global[i] = global
        for source_name: String in BONES:
            var i: int = target.find_bone(BONES[source_name])
            var parent: int = target.get_bone_parent(i)
            var parent_basis: Basis = Basis.IDENTITY if parent < 0 else target_global[parent].basis.orthonormalized()
            var local_rot: Quaternion = (parent_basis.inverse() * target_global[i].basis.orthonormalized()).get_rotation_quaternion()
            out.rotation_track_insert_key(tracks[source_name], time, local_rot)
        var pelvis: int = target.find_bone("pelvis")
        var pelvis_parent: int = target.get_bone_parent(pelvis)
        var local_origin: Vector3 = target_global[pelvis].origin if pelvis_parent < 0 \
            else target_global[pelvis_parent].affine_inverse() * target_global[pelvis].origin
        out.position_track_insert_key(hip_track, time, local_origin)
    return out
