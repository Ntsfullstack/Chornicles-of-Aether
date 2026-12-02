extends SceneTree

const Game := preload("res://prototype/prototype_main.tscn")
const Stag := preload("res://assets/characters/monsters/forest_stag.tscn")
const CORE_CLIPS := ["Idle_A", "Walking_A", "Running_A", "Melee_1H_Attack_Chop", "Hit_B", "Death_A"]

var _failed := false
var _asset_paths: Dictionary = {}
var _human_signatures: Dictionary = {}
var _human_sources: Dictionary = {}
var _player_appearances: Dictionary = {}
var _npc_appearances: Dictionary = {}
var _max_surfaces := 0
var _clip_checks := 0


func _initialize() -> void:
    _run.call_deferred()


func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[monster_asset] " + message)


func _run() -> void:
    SaveSystem.enabled = false
    for id: String in CharacterDB.ORDER:
        var definition := CharacterDB.get_def(id)
        var source: String = definition["model"]
        var texture: String = definition["texture"]
        _record_human(source, id)
        _player_appearances[_appearance_key(source, [texture])] = id
    var village := Game.instantiate()
    village.set_meta("capture_region", "r0_village")
    root.add_child(village)
    var npc_count: int = village.village_root.residents.size()
    _expect(npc_count >= 12, "village roster must have at least 12 NPCs")
    for character: KayKitCharacter in village.village_root.residents:
        var source := character.model.scene_file_path
        var label := String(character.name)
        _record_human(source, label)
        var body_nodes: Array[Node] = character.model.find_children("MergedBody", "MeshInstance3D", true, false)
        var body := body_nodes[0] as MeshInstance3D if not body_nodes.is_empty() else null
        _expect(body != null, label + " missing merged body")
        if body == null:
            continue
        var textures := _body_textures(body)
        if label not in ["Eira", "Bram", "Hagan"]:
            _expect(textures.size() == 1 and textures[0].contains("_texture_alt_"),
                label + " must render with an alternate texture")
        var key := _appearance_key(source, textures)
        _expect(not _player_appearances.has(key), label + " reuses a class model and texture")
        _expect(not _npc_appearances.has(key), label + " duplicates another resident")
        _npc_appearances[key] = label
    village.free()

    for id: String in EnemyDB.ids():
        var definition := EnemyDB.get_def(id)
        var path := str(definition.get("asset", ""))
        _expect(not path.is_empty() and not _asset_paths.has(path), id + " must have its own scene")
        if path.is_empty():
            continue
        _asset_paths[path] = id
        var packed := load(path) as PackedScene if not path.is_empty() else null
        _expect(packed != null, id + " scene fails to load")
        if packed != null:
            _inspect(id, packed, float(definition["scale"]), str(definition["family"]), str(definition.get("rank", "normal")))
    _inspect("forest_stag", Stag, 1.0, "wildlife")
    print("[monster_asset] archetypes=%d wildlife=1 classes=%d npc=%d clips=%d max_body_surfaces=%d" % [
        _asset_paths.size(), CharacterDB.ORDER.size(), npc_count, _clip_checks, _max_surfaces])
    quit(1 if _failed else 0)


func _inspect(id: String, packed: PackedScene, scale: float, family: String, rank: String = "normal") -> void:
    var character := packed.instantiate() as MonsterKit
    _expect(character != null, id + " missing MonsterKit")
    if character == null:
        return
    character.scale = Vector3.ONE * scale
    root.add_child(character)
    var body := character.body
    if character.rig == "dragon":
        # Rồng dựng khung xương riêng trong MonsterKit._setup_dragon(): chỉ cần có hoạt ảnh.
        _expect(character.animation_player != null or character.get_child_count() > 0, id + " dragon has no model")
        character.free()
        return
    var skeleton := body.get_parent() as Skeleton3D if body != null else null
    var player := character.animation_player
    _expect(skeleton != null and player != null, id + " missing animated skeleton")
    if skeleton == null or player == null:
        character.free()
        return
    var signature := _signature_key(character.signature)
    _expect(not _human_signatures.has(signature),
        id + " duplicates head/body/headwear from " + str(_human_signatures.get(signature, "")))
    if character.rig in ["animal", "retarget", "puglin"]:
        _expect(not _human_sources.has(character.source.resource_path), id + " reuses a class/NPC source")
    var appearance := _appearance_key(character.source.resource_path, _body_textures(body))
    _expect(not _npc_appearances.has(appearance), id + " duplicates an NPC model and texture")
    var surfaces := body.mesh.get_surface_count()
    _expect(surfaces in [1, 2, 3], id + " has %d body surfaces" % surfaces)
    _max_surfaces = maxi(_max_surfaces, surfaces)
    for surface in surfaces:
        var material := body.get_surface_override_material(surface) as ShaderMaterial
        _expect(material != null and material.next_pass != null, id + " needs toon and outline per atlas")
        if material != null:
            var texture := material.get_shader_parameter("albedo_texture") as Texture2D
            _expect(texture == null or maxi(texture.get_width(), texture.get_height()) <= 1024,
                id + " uses a texture larger than 1024")
    var height := (body.global_transform * body.get_aabb()).size.y
    var height_range := Vector2(0.62, 3.8) if character.rig in ["animal", "retarget", "puglin"] else Vector2(0.45, 6.0)
    if rank == "boss":
        height_range.y = 10.0 # boss khổng lồ (Kraken, Song Thần)
    _expect(height >= height_range.x and height <= height_range.y, id + " height " + str(height))
    for item: Dictionary in character.props:
        var bone: String = item.get("bone", "")
        if not bone.is_empty():
            var attached := false
            for child: Node in skeleton.get_children():
                if child is BoneAttachment3D and child.bone_name == bone and child.get_child_count() == 1:
                    var prop := child.get_child(0)
                    attached = attached or prop.scene_file_path == (item["source"] as PackedScene).resource_path
            _expect(attached, id + " cannot mount prop on " + bone)

    var clips: Array[String] = []
    clips.assign(CORE_CLIPS)
    if family == "bone":
        clips.append_array(["Skeletons_Awaken_Floor", "Skeletons_Walking", "Skeletons_Death"])
    if id == "imp_ember":
        clips.append("Ranged_Bow_Release")
    if id == "forest_wolf":
        clips.append("Wolf_Howl")
    for clip: String in clips:
        _inspect_clip(character, skeleton, clip, id)
    character.free()


func _inspect_clip(character: MonsterKit, skeleton: Skeleton3D, clip: String, id: String) -> void:
    var player := character.animation_player
    player.stop()
    character.play(clip, 0.0)
    var animation := player.get_animation(player.current_animation) if player.is_playing() else null
    _expect(animation != null and animation.get_track_count() > 0, id + " cannot animate " + clip)
    if animation == null or animation.get_track_count() == 0:
        return
    _clip_checks += 1
    var rest_pose: Array[Transform3D] = []
    for sample: float in [0.0, 0.23, 0.48, 0.76]:
        player.seek(animation.length * sample, true)
        skeleton.force_update_all_bone_transforms()
        var finite := true
        var moving := false
        for index in skeleton.get_bone_count():
            var pose := skeleton.get_bone_global_pose(index)
            finite = finite and pose.is_finite() and pose.origin.length() < 18.0
            if sample == 0.0:
                rest_pose.append(pose)
            else:
                moving = moving or not pose.is_equal_approx(rest_pose[index])
        _expect(finite, id + " invalid bone transform in " + clip)
        if moving:
            return
    _expect(false, id + " clip " + clip + " has no changing pose")


func _record_human(path: String, label: String) -> void:
    _human_sources[path] = label
    var packed := load(path) as PackedScene
    var model := packed.instantiate()
    var slots: Array[String] = ["", "", ""]
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        var identity := MonsterKit.identity_slot(String(mesh.name))
        if identity >= 0:
            slots[identity] += ("+" if not slots[identity].is_empty() else "") + String(mesh.name)
    _human_signatures[_signature_key(slots)] = label
    model.free()


func _signature_key(slots: Array[String]) -> String:
    var normalized: Array[String] = []
    for slot: String in slots:
        var pieces := slot.split("+", false)
        pieces.sort()
        normalized.append("+".join(pieces))
    return "|".join(normalized)


func _body_textures(body: MeshInstance3D) -> Array[String]:
    var textures: Array[String] = []
    for surface in body.mesh.get_surface_count():
        var material := body.get_surface_override_material(surface) as ShaderMaterial
        if material == null:
            continue
        var texture := material.get_shader_parameter("albedo_texture") as Texture2D
        if texture != null and texture.resource_path not in textures:
            textures.append(texture.resource_path)
    return textures

func _appearance_key(source: String, textures: Array[String]) -> String:
    textures.sort()
    return source + "|" + "|".join(textures)
