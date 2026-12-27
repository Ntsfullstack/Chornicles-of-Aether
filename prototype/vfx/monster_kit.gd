class_name MonsterKit
extends KayKitCharacter

@export var source: PackedScene
@export var omit: PackedStringArray
@export var grafts: Array[Dictionary]
@export var props: Array[Dictionary]
@export var proportions: Dictionary
@export var rig := "kaykit"
@export var generated_body: String
@export var model_scale := 1.0
@export var turn_degrees := 0.0
@export var tint := Color.WHITE
@export var torn: PackedStringArray
@export var mist := false
@export var glow := Color("#FFCE79")

var signature: Array[String] = []
## Thêm vào khoá bộ nhớ đệm lưới khi một cảnh có nhiều thân (abyss_self).
var mesh_key: String = ""
var body: MeshInstance3D
var _orbit_nodes: Array[Node3D] = []

func _ready() -> void:
    if source == null:
        push_error("Missing monster source for " + scene_file_path)
        return
    # Skeleton_Golem / *_Large dùng bộ animation Rig_Large của KayKit.
    animation_rig = "Large" if (source.resource_path.contains("Golem") or source.resource_path.contains("_Large")) else "Medium"
    setup_model(source.instantiate() as Node3D, rig == "kaykit")
    if rig == "dragon":
        _setup_dragon()
        return
    var skeleton := _find_skeleton(model)
    if skeleton == null:
        push_error("Missing monster skeleton for " + scene_file_path)
        return
    var originals := CharacterMesh.pieces(skeleton)
    var parts: Array[Dictionary] = []
    var heads: Array[String] = []
    var bodies: Array[String] = []
    var hats: Array[String] = []
    _select(originals, parts, heads, bodies, hats)
    var foreign: Array[Node3D] = []
    for graft: Dictionary in grafts:
        var donor: Node3D = (graft["source"] as PackedScene).instantiate()
        foreign.append(donor)
        var donor_parts := CharacterMesh.pieces(_find_skeleton(donor))
        _select(donor_parts, parts, heads, bodies, hats, graft["pieces"])
    var scratch := Node3D.new()
    if not generated_body.is_empty():
        var shapes := MonsterShapes.build(generated_body, skeleton, scratch, glow if mist else tint)
        if mist:
            parts.append_array(shapes)
        else:
            parts = shapes
            heads.clear()
            hats.clear()
            bodies.assign([generated_body])
    signature.assign(["+".join(heads), "+".join(bodies), "+".join(hats)])
    body = CharacterMesh.merge(skeleton, parts, scene_file_path + mesh_key, 0.012, tint if generated_body.is_empty() or mist else Color.WHITE, mist)
    for part: Dictionary in originals:
        (part["mesh"] as MeshInstance3D).free()
    for donor: Node3D in foreign:
        donor.free()
    scratch.free()
    model.scale = Vector3.ONE * model_scale
    model.rotation_degrees.y = turn_degrees
    if not proportions.is_empty():
        var modifier := BoneProportions.new()
        modifier.adjustments = proportions
        skeleton.add_child(modifier)
    for item: Dictionary in props:
        _attach(skeleton, item)
    if rig == "animal":
        _animal_animations()
    elif rig in ["retarget", "puglin", "gel"]:
        animation_player.add_animation_library(&"motion", MonsterAnimations.library_for(rig, skeleton, scene_file_path))
        var aliases: Dictionary = {}
        for clip: StringName in animation_player.get_animation_library(&"motion").get_animation_list():
            aliases[clip] = "motion/" + String(clip)
        set_meta("monster_animation_aliases", aliases)
    elif rig.begins_with("pirate"):
        var aliases: Dictionary = {"Idle_A": "Idle", "Running_A": "Run", "Walking_A": "Walk", "Melee_1H_Attack_Chop": "Sword", "Melee_1H_Attack_Stab": "Sword", "Melee_2H_Attack_Spin": "Sword", "Ranged_Magic_Shoot": "Punch", "Ranged_Magic_Spellcasting": "Idle", "Hit_B": "HitReact", "Death_A": "Death", "Melee_Block": "Idle", "Skeletons_Inactive_Floor_Pose": "Idle", "Skeletons_Awaken_Floor": "Wave", "Skeletons_Walking": "Walk", "Skeletons_Death": "Death"}
        if rig == "pirate_tentacle":
            aliases = {"Idle_A": "Tentacle_Idle", "Running_A": "Tentacle_Idle", "Walking_A": "Tentacle_Idle", "Melee_1H_Attack_Chop": "Tentacle_Attack", "Melee_1H_Attack_Stab": "Tentacle_Attack2", "Hit_B": "Tentacle_Poke", "Death_A": "Tentacle_Attack2"}
        set_meta("monster_animation_aliases", aliases)
    elif animation_rig == "Large":
        # Rig_Large của KayKit đặt tên clip khác Rig_Medium → ánh xạ các tên quái đang gọi.
        set_meta("monster_animation_aliases", {
            "Hit_B": "general/Hit_A", "Melee_1H_Attack_Chop": "melee/Melee_2H_Slam",
            "Skeletons_Taunt": "melee/Melee_2H_Idle", "Skeletons_Walking": "move/Walking_A",
            "Skeletons_Awaken_Floor": "general/Idle_B", "Skeletons_Death": "general/Death_A",
            "Melee_2H_Attack_Spin": "melee/Melee_Unarmed_Smash", "Skeletons_Idle": "general/Idle_A",
        })
    play("Idle_A", 0.0)

func _select(candidates: Array[Dictionary], parts: Array[Dictionary], heads: Array[String],
        bodies: Array[String], hats: Array[String], selected: Array = []) -> void:
    for part: Dictionary in candidates:
        var mesh: MeshInstance3D = part["mesh"]
        var piece := String(mesh.name)
        if (selected.is_empty() and piece in omit) or (not selected.is_empty() and piece not in selected):
            continue
        match identity_slot(piece):
            0: heads.append(piece)
            1: bodies.append(piece)
            2: hats.append(piece)
        if rig == "animal" and bodies.is_empty():
            bodies.append(source.resource_path)
        if piece.ends_with("_Eyes") and rig == "kaykit":
            part["color"] = glow
            part["glow"] = true
        if piece in torn:
            part["torn"] = true
        parts.append(part)

static func identity_slot(piece: String) -> int:
    var suffix := piece.get_slice("_", piece.get_slice_count("_") - 1)
    if suffix in ["Head", "Skull"]:
        return 0
    if suffix == "Body":
        return 1
    if suffix in ["BearHat", "Hat", "Helmet", "HelmetVisor", "Mask", "Hood", "Hair"]:
        return 2
    return -1

func _attach(skeleton: Skeleton3D, item: Dictionary) -> void:
    var bone: String = item.get("bone", "")
    var socket: Node3D
    if not bone.is_empty() and skeleton.find_bone(bone) >= 0:
        var attachment := BoneAttachment3D.new()
        attachment.bone_name = bone
        skeleton.add_child(attachment)
        socket = attachment
    else:
        socket = Node3D.new()
        model.add_child(socket)
    var prop: Node3D = (item["source"] as PackedScene).instantiate()
    socket.add_child(prop)
    prop.position = item.get("position", Vector3.ZERO)
    prop.rotation_degrees = item.get("rotation", Vector3.ZERO)
    prop.scale *= float(item.get("scale", 1.0))
    if bone in ["hand_r", "handslot.r"]:
        right_weapon = prop
    elif bone in ["hand_l", "handslot.l"]:
        _left_weapon = prop
    apply_toon(socket, null, true, 0.012)
    if item.get("vertex_color", false):  # mô hình tự dựng tô bằng màu đỉnh, không có texture
        for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false) + ([prop] if prop is MeshInstance3D else []):
            for surface: int in part.mesh.get_surface_count():
                var material := part.get_active_material(surface) as ShaderMaterial
                if material != null:
                    material.set_shader_parameter("base_color", Color.WHITE)
                    material.set_shader_parameter("character_vertex_color", true)
    if item.get("orbit", false):
        _orbit_nodes.append(prop)

func _setup_dragon() -> void:
    var aliases: Dictionary = {
        "Idle_A": "DragonArmature|Dragon_Attack",
        "Running_A": "DragonArmature|Dragon_Flying",
        "Hit_B": "DragonArmature|Dragon_Hit",
        "Death_A": "DragonArmature|Dragon_Death",
    }
    for clip: StringName in animation_player.get_animation_list():
        var parts: PackedStringArray = String(clip).split("|")
        aliases[parts[-1]] = clip
    var flight: Animation = animation_player.get_animation(aliases["Dragon_Flying"]).duplicate() as Animation
    flight.loop_mode = Animation.LOOP_LINEAR
    var local_animations: AnimationLibrary = AnimationLibrary.new()
    local_animations.add_animation(&"Flying", flight)
    animation_player.add_animation_library(&"dragon", local_animations)
    aliases["Dragon_Flying"] = "dragon/Flying"
    aliases["Running_A"] = "dragon/Flying"
    set_meta("monster_animation_aliases", aliases)
    set_dragon_tint(tint)


func set_dragon_tint(color: Color, emission: float = 0.0) -> void:
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for surface: int in mesh.mesh.get_surface_count():
            var source_material: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
            if source_material == null:
                continue
            var material: StandardMaterial3D = mesh.get_surface_override_material(surface) as StandardMaterial3D
            if material == null:
                material = source_material.duplicate() as StandardMaterial3D
                mesh.set_surface_override_material(surface, material)
            material.albedo_color = source_material.albedo_color * color
            material.emission_enabled = emission > 0.0
            material.emission = color
            material.emission_energy_multiplier = emission


func _animal_animations() -> void:
    var attack := "Attack" if animation_player.has_animation("Attack") else "Attack_Headbutt"
    var windup := "Idle_2_HeadLow" if animation_player.has_animation("Idle_2_HeadLow") else "Idle_Headlow"
    var aliases := {
        "Idle_A": "Idle", "Walking_A": "Walk", "Running_A": "Gallop", "Wolf_Howl": "Idle_2",
        "Skeletons_Taunt": windup, "Melee_1H_Attack_Chop": attack,
        "Hit_B": "Idle_HitReact1", "Death_A": "Death",
    }
    set_meta("monster_animation_aliases", aliases)
    var locomotion := animation_player.get_animation_library(&"")
    for clip: String in ["Idle", "Walk", "Gallop"]:
        locomotion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

func _process(delta: float) -> void:
    super._process(delta)
    for prop: Node3D in _orbit_nodes:
        prop.get_parent().rotate_y(delta * 1.25)
