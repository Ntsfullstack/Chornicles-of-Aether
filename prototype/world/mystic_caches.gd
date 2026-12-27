class_name MysticCaches
extends Node3D
## Rương Bí Thuật khắp các vùng (data/world/mystic_caches.json), mỗi loại cần một Bí Thuật:
##   hidden  – Rương Ẩn, chỉ hiện khi có Linh Nhãn (spirit_eye)
##   locked  – Rương Khoá Vàng, cần Khai Khoá (lockpick)
##   earth   – phiến đá cổ đè lên rương, cần Thổ Ấn (earth_seal) để hạ đá
##   water   – rương trên bè giữa nước sâu Quần Đảo, tới được nhờ Lướt Thuỷ (water_walk)
## Học Bí Thuật từ NPC (TEACHERS) sau một nhiệm vụ chính; Thuần Thú học ở chuồng ngựa làng.

const DATA_PATH := "res://data/world/mystic_caches.json"
const DRAW_DISTANCE := 70.0
const KIND_SKILL := {"hidden": "spirit_eye", "locked": "lockpick", "earth": "earth_seal", "water": "water_walk"}
const KIND_NAME := {"hidden": "Rương Ẩn", "locked": "Rương Khoá Vàng", "earth": "Phiến Đá Cổ", "water": "Rương Trôi"}
const KIND_TINT := {"hidden": Color("#C9A8FF"), "locked": Color("#FFD56A"), "earth": Color("#D8C09A"), "water": Color("#9FE6FF")}
const KIND_ITEM := {"hidden": "martial_tome_fragment", "locked": "aether_shard", "earth": "martial_tome_fragment", "water": "aether_shard"}
const REGION_LEVEL := {"r1_forest": 5, "r2_coast": 20, "r3_swamp": 37, "r4_peak": 50, "r5_isles": 64, "r6_temple": 79, "r7_highland": 93, "r8_mushroom": 38, "r9_snowfield": 55, "r10_glass": 98, "r11_abyss": 100}
## Người dạy: tên NPC → [Bí Thuật, nhiệm vụ chính phải xong (REWARDED)].
const TEACHERS := {
    "Morten": ["lockpick", "ch2_pirates"],
    "Thương Nhân Elf Seren": ["spirit_eye", "ch3_crypt"],
    "Học Giả Orin": ["earth_seal", "ch4_mirrors"],
    "Nhà Vẽ Bản Đồ Tobin": ["water_walk", "ch5_charts"],
}
const STABLE_QUEST := "ch3_after_boss"
const SKILL_NAMES := {"lockpick": "Khai Khoá", "spirit_eye": "Linh Nhãn", "earth_seal": "Thổ Ấn", "water_walk": "Lướt Thuỷ", "taming": "Thuần Thú"}

var game: Node
var specs: Dictionary = {}
var nodes: Dictionary = {}
var claimed: Array[String] = []
var interactions: Array[Dictionary] = []
## Rương đã mở nhưng không có trong bản này: giữ nguyên khi lưu.
var _held: Array[String] = []


func build(host: Node) -> void:
    game = host
    name = "MysticCaches"
    host.add_child(self)
    var contents: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not contents is Dictionary:
        return
    for row: Variant in (contents as Dictionary).get("caches", []):
        var spec: Dictionary = row
        var id: String = str(spec["id"])
        if not _released(spec):
            continue
        specs[id] = spec
        var pos: Array = spec["pos"]
        var node := Node3D.new()
        node.name = id
        node.position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
        node.rotation.y = float(spec.get("yaw", 0.0))
        add_child(node)
        var kind: String = str(spec["kind"])
        var chest := TreasureChest.new()
        chest.name = "Chest"
        node.add_child(chest)
        chest.build(KIND_TINT[kind], DRAW_DISTANCE)
        if kind == "water":
            node.add_child(_raft())
            chest.position.y = 0.16
        elif kind == "earth":
            node.add_child(_slab())
        elif kind == "hidden":
            node.add_child(_aura(KIND_TINT[kind]))
        elif kind == "locked":
            node.add_child(_lock_label())
        node.add_child(_glow(KIND_TINT[kind]))
        nodes[id] = node
        interactions.append({"node": node, "prompt": str(KIND_NAME[kind]), "action": use.bind(id)})


## Vùng đã phát hành và Bí Thuật cần để mở đã học được trong bản này.
func _released(spec: Dictionary) -> bool:
    if not preload("res://prototype/rpg/release_gate.gd").region(str(spec["region"])):
        return false
    for npc: String in TEACHERS:
        if TEACHERS[npc][0] == KIND_SKILL[str(spec["kind"])]:
            return not game.quest_manager.get_quest(TEACHERS[npc][1]).is_empty()
    return true


## Quầng sáng nổi trên rương chưa mở để thấy được giữa bụi cây.
func _glow(tint: Color) -> Sprite3D:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color(tint, 0.85), Color(tint, 0.0)])
    var halo := GradientTexture2D.new()
    halo.gradient = gradient
    halo.fill = GradientTexture2D.FILL_RADIAL
    halo.fill_from = Vector2(0.5, 0.5)
    halo.fill_to = Vector2(1.0, 0.5)
    var glow := Sprite3D.new()
    glow.name = "Glow"
    glow.texture = halo
    glow.pixel_size = 0.04
    glow.position.y = 1.9
    glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    glow.no_depth_test = true
    glow.visibility_range_end = 45.0
    glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return glow


func _raft() -> Node3D:
    var raft := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(2.0, 0.22, 1.7)
    raft.mesh = box
    raft.position.y = 0.04
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#8A6440")
    raft.material_override = material
    raft.name = "Raft"
    return raft


func _slab() -> Node3D:
    var slab := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.7, 1.25, 1.5)
    slab.mesh = box
    slab.position = Vector3(0, 0.6, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#8D8576")
    material.roughness = 1.0
    slab.material_override = material
    slab.name = "Slab"
    # Vành ấn cổ màu vàng quanh phiến đá.
    var band := MeshInstance3D.new()
    var band_box := BoxMesh.new()
    band_box.size = Vector3(1.78, 0.14, 1.58)
    band.mesh = band_box
    var band_material := StandardMaterial3D.new()
    band_material.albedo_color = Color("#E9C46A")
    band_material.emission_enabled = true
    band_material.emission = Color("#8A6A20")
    band.material_override = band_material
    band.position.y = 0.15
    slab.add_child(band)
    return slab


func _aura(tint: Color) -> Node3D:
    var light := OmniLight3D.new()
    light.light_color = tint
    light.light_energy = 1.2
    light.omni_range = 3.5
    light.position.y = 1.0
    light.name = "Aura"
    return light


func _lock_label() -> Sprite3D:
    var lock := Sprite3D.new()
    lock.texture = load("res://assets/icons/game-icons/ui_lock.svg")
    lock.pixel_size = 0.6 / float(maxi(1, lock.texture.get_height()))
    lock.modulate = Color("#FFD56A")
    lock.position = Vector3(0, 1.4, 0)
    lock.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lock.visibility_range_end = 30.0
    lock.name = "Lock"
    return lock


func restore(saved: Variant) -> void:
    claimed.clear()
    _held.clear()
    if saved is Array:
        for id: Variant in saved:
            if id is String and nodes.has(id) and id not in claimed:
                claimed.append(id)
            elif id is String and not nodes.has(id) and id not in _held:
                _held.append(id)
    refresh()


func to_save() -> Array:
    return claimed + _held


## Ẩn/hiện theo Bí Thuật đã học và trạng thái đã mở.
func refresh() -> void:
    var stats: CharacterStats = game.char_stats
    for id: String in nodes:
        var node: Node3D = nodes[id]
        var kind: String = str(specs[id]["kind"])
        var done: bool = id in claimed
        node.set_meta("claimed", done)
        var chest: TreasureChest = node.get_node("Chest")
        chest.set_open(done)
        if kind == "hidden":
            node.visible = bool(stats.mystic_skills.get("spirit_eye", false))
            var aura: Node = node.get_node_or_null("Aura")
            if aura != null:
                aura.visible = not done
        var slab: Node3D = node.get_node_or_null("Slab")
        if slab != null and done:
            slab.position.y = -1.0
            slab.visible = false
        var lock: Node3D = node.get_node_or_null("Lock")
        if lock != null:
            lock.visible = not done
        (node.get_node("Glow") as Node3D).visible = not done


func use(id: String) -> void:
    if id in claimed or not nodes.has(id):
        return
    var spec: Dictionary = specs[id]
    var kind: String = str(spec["kind"])
    var skill: String = str(KIND_SKILL[kind])
    var stats: CharacterStats = game.char_stats
    if not bool(stats.mystic_skills.get(skill, false)):
        game._show_combat_text("%s · Cần Bí Thuật %s" % [str(KIND_NAME[kind]), str(SKILL_NAMES[skill])])
        return
    var node: Node3D = nodes[id]
    claimed.append(id)
    node.set_meta("claimed", true)
    var slab: Node3D = node.get_node_or_null("Slab")
    if slab != null:
        var tween := slab.create_tween()
        tween.tween_property(slab, "position:y", -1.0, 0.7).set_trans(Tween.TRANS_QUAD)
        tween.tween_callback(slab.hide)
        SkillVFX.shockwave(game, node.global_position, Color("#C8A46A"), 2.6, 0.6)
    var lock: Node3D = node.get_node_or_null("Lock")
    if lock != null:
        lock.hide()
    var aura: Node = node.get_node_or_null("Aura")
    if aura != null:
        aura.set("visible", false)
    (node.get_node("Glow") as Node3D).hide()
    (node.get_node("Chest") as TreasureChest).set_open(true, true)
    var region: String = str(spec["region"])
    var level: int = int(REGION_LEVEL.get(region, 10))
    var gold: int = level * (18 if kind == "locked" else 12)
    var at: Vector3 = node.global_position + Vector3(0.0, 0.2, 1.1)
    game._treasure_reward(id, at, gold, str(KIND_ITEM[kind]))
    game._drop_chest_fragments(id, at, region)
    Sfx.at(&"chest_open", node.global_position)
    game._show_combat_text("%s · Đã mở" % str(KIND_NAME[kind]))
    game._queue_save()


## Gọi khi nói chuyện với NPC: dạy Bí Thuật nếu đủ điều kiện. Trả về true nếu vừa học.
func try_teach(npc_name: String) -> bool:
    if not TEACHERS.has(npc_name):
        return false
    var entry: Array = TEACHERS[npc_name]
    return _teach(str(entry[0]), str(entry[1]))


func try_teach_stables() -> bool:
    var stats: CharacterStats = game.char_stats
    if bool(stats.mystic_skills.get("taming", false)):
        game._show_combat_text("Chuồng ngựa · Bấm nút CƯỠI để gọi ngựa")
        return false
    if not _teach("taming", STABLE_QUEST):
        game._show_combat_text("Chuồng ngựa · Ngựa chưa quen bạn (xong chương 3 rồi quay lại)")
        return false
    return true


func _teach(skill: String, quest_id: String) -> bool:
    var stats: CharacterStats = game.char_stats
    if bool(stats.mystic_skills.get(skill, false)):
        return false
    if game.quest_manager.get_status(quest_id) != QuestManager.REWARDED:
        return false
    if not stats.learn_mystic_skill(skill):
        return false
    game._show_progress_banner("Học Bí Thuật · %s" % str(SKILL_NAMES[skill]))
    Sfx.stinger(&"victory")
    game._apply_mystic_world_state()
    return true


func counts(region_prefix: String = "") -> Vector2i:
    var found: int = 0
    var total: int = 0
    for id: String in nodes:
        if region_prefix.is_empty() or id.begins_with(region_prefix):
            total += 1
            found += int(id in claimed)
    return Vector2i(found, total)
