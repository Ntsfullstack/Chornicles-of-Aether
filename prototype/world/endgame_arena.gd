extends RefCounted
## Tiện ích dùng chung cho Rạn Nứt Aether (B4) và Tháp Aether (B5): dựng 1 phòng hầm Blender
## (tái dùng room_library + bộ dựng hầm Hải Đăng để gộp hình tĩnh), vào/ra đấu trường, chỉ số quái
## theo cấp người chơi và các phần thưởng (mảnh vũ khí UR, đồ SSR).
## Không có class_name: tham chiếu bằng preload.

const Builder := preload("res://prototype/world/regions/dungeon_lighthouse_builder.gd")
const Library := preload("res://world/rooms/room_library.gd")
const MapAreaScript := preload("res://prototype/map_area.gd")
const DUNGEONS_PATH := "res://data/world/dungeons.json"
const ROOM_ID := "arena"

static var _dungeons: Dictionary = {}
static var _reference: Array = []


static func dungeons() -> Dictionary:
    if _dungeons.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DUNGEONS_PATH))
        if parsed is Dictionary:
            _dungeons = parsed
    return _dungeons


## Danh sách quái thường (không trùng) trong các phòng của một hầm.
static func roster(theme: String) -> Array[String]:
    var out: Array[String] = []
    var data: Dictionary = dungeons().get(theme, {})
    for room: Dictionary in data.get("rooms", []):
        for spawn: Dictionary in room.get("enemies", []):
            var id: String = str(spawn["id"])
            if id not in out:
                out.append(id)
    if out.is_empty():
        out.append("bone_grunt")
    return out


static func dungeon_level(theme: String) -> int:
    return int(dungeons().get(theme, {}).get("level", 8))


## Thông tin boss của hầm (Hải Đăng không có trong dữ liệu hầm vùng: Vệ Binh Aether).
static func boss_info(theme: String) -> Dictionary:
    var data: Dictionary = dungeons().get(theme, {})
    if data.has("boss"):
        return data["boss"]
    return {"id": "lighthouse_boss", "archetype": "stone_sentinel", "name": "Vệ Binh Aether"}


# --- Chỉ số theo cấp ---------------------------------------------------------------------

## Đường tham chiếu chỉ số quái thường theo cấp, lấy trung bình quái của 8 hầm vùng ở đúng cấp hầm.
## Dùng để mọi archetype (kể cả quái vùng cao như R7) đánh được ở cấp người chơi bất kỳ.
static func _reference_points() -> Array:
    if not _reference.is_empty():
        return _reference
    var points: Array = []
    for key: String in dungeons():
        var data: Dictionary = dungeons()[key]
        if not data.has("level"):
            continue
        var level: int = int(data["level"])
        var hp: float = 0.0
        var attack: float = 0.0
        var ids: Array[String] = roster(key)
        for id: String in ids:
            var stats: Dictionary = EnemyDB.scaled_stats(id, level, "normal")
            hp += float(stats["hp"])
            attack += float(stats["attack"])
        points.append([level, hp / ids.size(), attack / ids.size()])
    points.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
    _reference = points
    return _reference


static func reference_stats(level: int) -> Dictionary:
    var points: Array = _reference_points()
    if points.is_empty():
        return EnemyDB.scaled_stats("bone_grunt", level, "normal")
    var first: Array = points[0]
    var last: Array = points[points.size() - 1]
    if level <= int(first[0]):
        # Dưới hầm thấp nhất: giảm tuyến tính 4%/cấp, tối thiểu 30%.
        var scale: float = maxf(0.3, 1.0 - 0.04 * float(int(first[0]) - level))
        return {"hp": float(first[1]) * scale, "attack": float(first[2]) * scale}
    if level >= int(last[0]):
        var grow: float = 1.0 + 0.045 * float(level - int(last[0]))
        return {"hp": float(last[1]) * grow, "attack": float(last[2]) * (1.0 + 0.02 * float(level - int(last[0])))}
    for index in points.size() - 1:
        var a: Array = points[index]
        var b: Array = points[index + 1]
        if level >= int(a[0]) and level <= int(b[0]):
            var t: float = float(level - int(a[0])) / maxf(1.0, float(int(b[0]) - int(a[0])))
            return {"hp": lerpf(float(a[1]), float(b[1]), t), "attack": lerpf(float(a[2]), float(b[2]), t)}
    return {"hp": float(last[1]), "attack": float(last[2])}


## Chỉ số một archetype ở cấp `level`: độ trâu tương đối của loài (so với quái cùng hầm) × đường tham chiếu.
static func scaled_for(archetype: String, level: int, rank: String = "normal") -> Dictionary:
    var native_level: int = EnemyDB.level_for(archetype, level)
    var native: Dictionary = EnemyDB.scaled_stats(archetype, native_level, "normal")
    var at_native: Dictionary = reference_stats(native_level)
    var relative_hp: float = clampf(float(native["hp"]) / maxf(1.0, float(at_native["hp"])), 0.6, 1.6)
    var relative_attack: float = clampf(float(native["attack"]) / maxf(1.0, float(at_native["attack"])), 0.6, 1.6)
    var ref: Dictionary = reference_stats(level)
    var rank_data: Dictionary = EnemyDB.get_rank(rank)
    return {"hp": float(ref["hp"]) * relative_hp * float(rank_data.get("hp", 1.0)),
        "attack": float(ref["attack"]) * relative_attack * float(rank_data.get("attack", 1.0))}


## Áp chỉ số vào quái vừa tạo (và thanh máu đã gắn).
static func set_stats(game: Node, enemy: PrototypeEnemy, hp: float, attack: float) -> void:
    enemy.maximum_health = maxf(1.0, hp)
    enemy.health = enemy.maximum_health
    enemy.attack_damage = maxf(1.0, attack)
    var bar: Variant = game.enemy_health_bars.get(enemy)
    if bar is ProgressBar and is_instance_valid(bar):
        (bar as ProgressBar).max_value = enemy.maximum_health
        (bar as ProgressBar).value = enemy.health


## Quái thường/tinh anh trong đấu trường endgame (meta instance_enemy để màn chính chuyển về hầm).
static func spawn_mob(game: Node, archetype: String, at: Vector3, level: int, rank: String, node_name: String,
        hp_scale: float = 1.0, attack_scale: float = 1.0) -> PrototypeEnemy:
    var enemy: PrototypeEnemy = game._create_enemy(archetype, at, level, node_name, "instance_enemy", rank)
    if enemy == null:
        return null
    enemy.set_meta("endgame_enemy", true)
    var stats: Dictionary = scaled_for(archetype, level, rank)
    set_stats(game, enemy, float(stats["hp"]) * hp_scale, float(stats["attack"]) * attack_scale)
    return enemy


## Boss trong đấu trường: thân to, khung máu cố định, nối tín hiệu như boss hầm.
static func spawn_boss(game: Node, archetype: String, at: Vector3, level: int, display_name: String,
        hp: float, attack: float, scale_bonus: float, node_name: String) -> PrototypeEnemy:
    var enemy := PrototypeEnemy.new()
    enemy.name = node_name
    enemy.configure_archetype(archetype, level, "boss")
    enemy.enemy_name = display_name
    enemy.scale_bonus = scale_bonus
    enemy.maximum_health = maxf(1.0, hp)
    enemy.health = enemy.maximum_health
    enemy.attack_damage = maxf(1.0, attack)
    enemy.exp_reward = maxi(1, roundi(float(EnemyDB.scaled_stats(archetype, level, "normal")["exp"]) * 3.0))
    enemy.spawn_index = -1
    enemy.set_meta("instance_boss", true)
    enemy.set_meta("endgame_enemy", true)
    enemy.position = at
    game.add_child(enemy)
    enemy.build_body()
    enemy.setup(game.player)
    enemy.awakened = true
    enemy.defeated.connect(game._on_enemy_defeated)
    enemy.skill_damage_applied.connect(game._on_enemy_skill_hit)
    enemy.element_hit_number.connect(game._on_damage_number)
    enemy.minions_requested.connect(game._summon_enemy_minions)
    game.enemies.append(enemy)
    game._attach_boss_frame(enemy, "%s  ·  %s" % [display_name.to_upper(), Loc.t("PHA %d") % 1])
    return enemy


## Phụ tố quái dùng chung (độ khó Tinh Anh/Ác Mộng, biến thể boss Rạn Nứt). Không đổi máu/công gốc.
static func apply_affix(enemy: PrototypeEnemy, affix: Dictionary) -> void:
    if affix.is_empty() or not is_instance_valid(enemy):
        return
    if affix.has("move"):
        enemy.move_speed *= float(affix["move"])
    if affix.has("attack_speed"):
        enemy.attack_speed *= float(affix["attack_speed"])
    if affix.has("cc_scale"):
        enemy.element_state["cc_scale"] = float(enemy.element_state.get("cc_scale", 1.0)) * float(affix["cc_scale"])
    if affix.has("shield"):
        var element: String = EnemyDB.element_for(enemy.archetype_id)
        if not Elements.valid(element):
            element = "metal"
        enemy.set_element_shield(element, enemy.maximum_health * float(affix["shield"]))
    enemy.set_meta("affix", str(affix.get("id", "")))
    if is_instance_valid(enemy.nameplate):
        enemy.nameplate.text += " · " + Loc.t(str(affix.get("name", "")))


# --- Đấu trường một phòng ----------------------------------------------------------------

## Dựng một phòng theo theme hầm (template combat_large / boss) tại `origin`. Trả về node gốc (Builder).
static func build_room(game: Node, theme: String, template: String, origin: Vector3, title: String) -> Node3D:
    var map := MapAreaScript.new(true, origin, game.world_data, "dungeon_" + theme)
    var size: Vector2 = Library.SIZES.get(template, Vector2(16, 16))
    map.bounds = Rect2(-size * 0.5 - Vector2(2, 2), size + Vector2(4, 4))
    map.landmarks.clear()
    var builder := Builder.new()
    builder.name = "EndgameArena"
    builder.dungeon_map = map
    builder.dungeon_key = theme
    builder.title = title
    builder.position = origin
    game.add_child(builder)
    var room := Library.new()
    room.name = ROOM_ID
    builder.add_child(room)
    room.build(template, {}, map, theme)
    builder.rooms[ROOM_ID] = room
    builder.room_specs.assign([{"id": ROOM_ID, "template": template, "center": [0, 0], "doors": {}}])
    builder.first_room = ROOM_ID
    builder._batch_static_geometry()
    builder.set_meta("map", map)
    builder.set_meta("size", size)
    # Nền tối che địa hình phía dưới + đèn trần màu theme (như _dress_rooms của hầm).
    var th: Dictionary = Library.get_theme(theme)
    var void_plane := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(400, 400)
    void_plane.mesh = plane
    void_plane.position = Vector3(0, -0.9, 0)
    var void_material := StandardMaterial3D.new()
    void_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    void_material.albedo_color = Color(str(th.get("shadow", "#1B1418"))).darkened(0.55)
    void_plane.material_override = void_material
    builder.add_child(void_plane)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color(str(th.get("brazier", "#FFD8A0")))
    lamp.light_energy = 1.4
    lamp.omni_range = maxf(size.x, size.y) * 0.85
    lamp.position = Vector3(0, 5.0, 0)
    lamp.shadow_enabled = false
    room.add_child(lamp)
    # Tên đấu trường treo cao trên tường bắc (phía xa camera) để không che người chơi ở cửa vào.
    var label := Label3D.new()
    label.text = title
    label.font_size = 52
    label.outline_size = 10
    label.pixel_size = 0.0085
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color(1.0, 1.0, 1.0, 0.85)
    label.position = Vector3(0.0, 4.6, -size.y * 0.5 + 0.6)
    room.add_child(label)
    builder.set_meta("label", label)
    return builder


## Điểm tương tác "rời" cạnh lối vào (thoát giữa chừng → về cổng, giữ đồ đã nhận).
static func add_exit(game: Node, arena: Node3D, prompt: String, action: Callable) -> void:
    var marker := Node3D.new()
    marker.name = "ExitMarker"
    var size: Vector2 = arena.get_meta("size", Vector2(16, 16))
    marker.position = Vector3(3.2, 0.0, size.y * 0.5 - 2.2)
    (arena.get_node(ROOM_ID) as Node3D).add_child(marker)
    var entry: Dictionary = {"node": marker, "prompt": prompt, "action": action}
    game.npcs.append(entry)
    arena.set_meta("exit_entry", entry)


## Gỡ điểm tương tác của đấu trường rồi giải phóng node.
static func free_arena(game: Node, arena: Node3D) -> void:
    if not is_instance_valid(arena):
        return
    if arena.has_meta("exit_entry"):
        game.npcs.erase(arena.get_meta("exit_entry"))
    arena.queue_free()


static func arena_map(arena: Node3D) -> MapAreaScript:
    return arena.get_meta("map") as MapAreaScript if is_instance_valid(arena) and arena.has_meta("map") else null


static func entry_point(arena: Node3D) -> Vector3:
    var size: Vector2 = arena.get_meta("size", Vector2(16, 16))
    return arena.global_position + Vector3(0.0, 0.65, size.y * 0.5 - 2.6)


## Cột x (theo phòng rộng 16 m) cho điểm sinh quái: xen trái/phải để hai quái liền nhau cách ≥ 3 m.
const SPAWN_COLUMNS: Array[float] = [-4.6, 4.6, -1.6, 1.6, -5.4, 5.4, 0.0]
## Khoảng cách tối thiểu giữa hai quái (m).
const SPAWN_MIN_GAP: float = 2.5


## Điểm sinh quái rải từ tường bắc tới giữa phòng: mỗi quái một hàng z riêng (cách ≥ ~1,2 m) và cột x
## xen kẽ, nên thân quái cách nhau ≥ 2,5 m và bảng tên (Label3D cỡ cố định, rất rộng) xếp so le theo
## chiều dọc màn hình thay vì chồng thành một đống.
static func spawn_points(arena: Node3D, count: int, rng: RandomNumberGenerator) -> Array[Vector3]:
    var size: Vector2 = arena.get_meta("size", Vector2(16, 16))
    var out: Array[Vector3] = []
    if count <= 0:
        return out
    var z_far: float = -size.y * 0.5 + 1.6
    var z_near: float = size.y * 0.5 - 6.5
    var x_scale: float = clampf(size.x / 16.0, 0.75, 1.25)
    for index in count:
        var t: float = 0.5 if count == 1 else float(index) / float(count - 1)
        var z: float = lerpf(z_far, z_near, t)
        var x: float = SPAWN_COLUMNS[index % SPAWN_COLUMNS.size()] * x_scale
        var at := Vector3(x + rng.randf_range(-0.3, 0.3), 0.5, z + rng.randf_range(-0.2, 0.2))
        # Phòng nhiều quái hơn số cột: đẩy điểm trùng sang bên cho đủ khoảng cách.
        for other: Vector3 in out:
            if Vector2(at.x - other.x, at.z - other.z).length() < SPAWN_MIN_GAP:
                at.x = clampf(other.x + (SPAWN_MIN_GAP if other.x <= 0.0 else -SPAWN_MIN_GAP), -size.x * 0.5 + 1.2, size.x * 0.5 - 1.2)
        out.append(arena.global_position + at)
    return out


static func boss_point(arena: Node3D) -> Vector3:
    var size: Vector2 = arena.get_meta("size", Vector2(16, 16))
    return arena.global_position + Vector3(0.0, 0.5, -size.y * 0.25)


static func world_bounds(arena: Node3D) -> Rect2:
    var size: Vector2 = arena.get_meta("size", Vector2(16, 16))
    var half: Vector2 = size * 0.5 - Vector2(0.8, 0.8)
    return Rect2(Vector2(arena.global_position.x, arena.global_position.z) - half, half * 2.0)


## Đưa người chơi vào đấu trường. Trả về {position, respawn, bounds} để trả lại khi rời.
static func enter(game: Node, arena: Node3D, mode: Node) -> Dictionary:
    var player: PrototypePlayer = game.player
    var back: Dictionary = {"position": player.global_position, "respawn": player.respawn_point, "bounds": player.move_bounds}
    var dungeon: Node = game.instance_dungeon
    dungeon.endgame_mode = mode
    dungeon.return_position = player.global_position
    dungeon.map = arena_map(arena)
    Sfx.area(&"dungeon")
    game._sync_overworld_spawns()
    game._set_dungeon_mood(true)
    back["hidden"] = hide_world(game)
    place_player(game, arena)
    return back


## Ẩn mặt biển toàn cục (CoastSea của R2 phủ ±5 km ở y = 0, trùng cao độ sàn đấu trường → tràn qua
## gạch sàn và bao quanh phòng). Trả về các node đã ẩn để `leave` bật lại.
static func hide_world(game: Node) -> Array:
    var hidden: Array = []
    var coast: Variant = game.get("_r2_root")
    if coast is Node and is_instance_valid(coast):
        var sea := (coast as Node).get_node_or_null("CoastSea") as Node3D
        if sea != null and sea.visible:
            sea.visible = false
            hidden.append(sea)
    return hidden


static func restore_world(back: Dictionary) -> void:
    for node: Variant in back.get("hidden", []):
        if node is Node3D and is_instance_valid(node):
            (node as Node3D).visible = true
    back.erase("hidden")


static func place_player(game: Node, arena: Node3D) -> void:
    var player: PrototypePlayer = game.player
    var entry: Vector3 = entry_point(arena)
    player.global_position = entry
    player.velocity = Vector3.ZERO
    player.respawn_point = entry
    player.move_bounds = world_bounds(arena)
    player.open_world = false
    player.invulnerable_time = 0.8
    game.instance_dungeon.map = arena_map(arena)
    if game.camera_rig != null:
        game.camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)


## Dọn quái endgame còn sống (kể cả quái triệu hồi) và khung máu boss.
static func clear_enemies(game: Node) -> void:
    for other: Variant in game.enemies.duplicate():
        if not is_instance_valid(other):
            continue
        var enemy: PrototypeEnemy = other
        if enemy.has_meta("endgame_enemy") or enemy.has_meta("summoned_minion"):
            game._remove_enemy(enemy)
    if is_instance_valid(game.boss_frame):
        game.boss_frame.queue_free()


## Rời đấu trường: đồ còn rơi được mang ra cổng, trả vị trí/giới hạn cũ.
static func leave(game: Node, arena: Node3D, back: Dictionary) -> void:
    var player: PrototypePlayer = game.player
    var to: Vector3 = back.get("position", player.global_position)
    var map: MapAreaScript = arena_map(arena)
    if map != null:
        for drop: Node3D in game.loot_nodes.duplicate():
            if is_instance_valid(drop) and map.bounds.has_point(map.local(drop.global_position)):
                drop.global_position = to + Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(1.0, 2.2))
    clear_enemies(game)
    free_arena(game, arena)
    var dungeon: Node = game.instance_dungeon
    dungeon.endgame_mode = null
    dungeon.map = null
    dungeon.return_position = Vector3.INF
    game._set_dungeon_mood(false)
    restore_world(back)
    player.global_position = to + Vector3(0.0, 0.6, 2.4)
    player.respawn_point = back.get("respawn", player.respawn_point)
    player.move_bounds = back.get("bounds", player.move_bounds)
    player.open_world = true
    player.velocity = Vector3.ZERO
    game._load_forest_floor()
    game._sync_overworld_spawns()
    SkillVFX.portal(game, player.global_position + Vector3(0, -0.5, -0.6), [Color("#D9B6FF"), Color("#5B2FA8")], 1.05, 1.6)
    if game.camera_rig != null:
        game.camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)


# --- Phần thưởng -------------------------------------------------------------------------

const Release := preload("res://prototype/rpg/release_gate.gd")

## Mảnh vũ khí UR (ưu tiên vùng; không có thì lấy bất kỳ).
static func ur_fragment_id(region: String, rng: RandomNumberGenerator) -> String:
    var regional: Array[String] = []
    var every: Array[String] = []
    for target: String in FragmentDB.specs():
        if not target.ends_with("_ur"):
            continue
        var item: ItemData = ItemDB.get_item(target)
        if item == null or item.slot != "weapon":
            continue
        every.append("frag_" + target)
        if region in (FragmentDB.specs()[target]["regions"] as Array):
            regional.append("frag_" + target)
    var pool: Array[String] = regional if not regional.is_empty() else every
    if pool.is_empty():
        return ""
    return pool[rng.randi_range(0, pool.size() - 1)]


## Một món trang bị SSR (ưu tiên bộ đồ của vùng).
static func ssr_item_id(region: String, rng: RandomNumberGenerator) -> String:
    var regional: Array[String] = []
    var every: Array[String] = []
    var profile: Dictionary = WeaponLoot.region_profile(region)
    var set_id: String = str(profile.get("set_id", ""))
    var set_items: Array = (SetDB.DATA.get(set_id, {}) as Dictionary).get("items", [])
    for item: ItemData in ItemDB.all():
        if item.rarity != "SSR" or item.category != "equipment" or item.slot == "weapon":
            continue
        every.append(item.id)
        if item.id in set_items:
            regional.append(item.id)
    var pool: Array[String] = regional if not regional.is_empty() else every
    if pool.is_empty():
        return ""
    pool.sort()
    return pool[rng.randi_range(0, pool.size() - 1)]


## Trao thẳng vào túi một gói [[id, số lượng], ...]; "ur_fragment" = mảnh vũ khí UR ngẫu nhiên.
## Trả về các dòng mô tả (đã dịch) để hiện popup.
static func grant_bundle(game: Node, bundle: Array, region: String, rng: RandomNumberGenerator) -> Array[String]:
    var lines: Array[String] = []
    var stats: CharacterStats = game.char_stats
    for entry: Variant in bundle:
        var pair: Array = entry
        var id: String = str(pair[0])
        var count: int = int(pair[1])
        if id == "rift_point" and not Release.feature("rift_shop") or id == "arena_point" and not Release.feature("arena_shop"):
            continue  # chưa có cửa hàng để tiêu
        if id == "ur_fragment":
            id = ur_fragment_id(region, rng)
        var item: ItemData = ItemDB.get_item(id) if not id.is_empty() else null
        if item == null or count <= 0:
            continue
        stats.add_item(item, count)
        lines.append("%s ×%d" % [Loc.t(item.item_name), count])
    return lines
