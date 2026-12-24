class_name InstanceDungeon
extends Node
## Hầm vùng R2–R7 (dữ liệu trong data/world/dungeons.json, trừ "lighthouse").
## Mỗi hầm: cổng ở thế giới mở → phòng nhỏ → hành lang → phòng đố đuốc → phòng lớn (có tinh anh)
## → phòng rương → phòng boss. Chơi lại được; lần đầu chinh phục thưởng thêm Trang Sách Cổ và vũ khí.
## Thoát/tải lại giữa chừng sẽ đưa người chơi về cổng (không lưu tiến độ trong hầm).

const Builder := preload("res://prototype/world/regions/dungeon_lighthouse_builder.gd")
const Library := preload("res://world/rooms/room_library.gd")
const MapAreaScript := preload("res://prototype/map_area.gd")
const DATA_PATH := "res://data/world/dungeons.json"
const DOORWAY := "res://assets/custom/dungeons/dng_world_portal.glb"
const GATE_ACTIVATE := 70.0
const QUEST_RADIUS := 14.0
const BOSS_SCALE := 1.55
## Thưởng lượt thắng hầm đầu ngày (daily_systems.gd): x2 mảnh rơi từ boss + thêm Trang Sách Cổ.
const DAILY_BONUS_TOMES := 1
const DAILY_BONUS_TEXT := "Thưởng x2 Hôm nay: x2 Mảnh Đúc Vũ Khí · +1 Trang Sách Cổ"
const ROOM_TITLES := {
    "combat_small": "PHÒNG CHIẾN ĐẤU NHỎ",
    "combat_mid": "PHÒNG PHỤC KÍCH",
    "combat_gauntlet": "ĐẠI SẢNH THỬ THÁCH",
    "combat_large": "PHÒNG CHIẾN ĐẤU LỚN",
}

var game: Node
var defs: Dictionary = {}
## Số lần chinh phục mỗi hầm (lưu vào save).
var clears: Dictionary = {}
var gates: Array[Dictionary] = []
var active_key: String = ""
var builder: Builder
var map: MapAreaScript
var boss: PrototypeEnemy
var return_position: Vector3 = Vector3.INF
var _return_respawn: Vector3
var _return_bounds: Rect2
var _order: Array[String] = []
var _cleared: Dictionary = {}
var _encounter: String = ""
var _presence: String = ""
var _puzzle_solved: bool = false
var _chest_claimed: bool = false
var _boss_done: bool = false
var _npc_entries: Array[Dictionary] = []
var _gate_clock: float = 0.0
## Sau khi chết: chờ vài giây rồi mới cho phòng hiện tại bắt đầu lại trận.
var _respawn_grace: float = 0.0
const RESPAWN_GRACE := 3.0

# ---------- Endgame (Đợt B5): 3 độ khó + khung chạy cho Rạn Nứt/Tháp ----------
## Thường giữ y nguyên hành vi cũ; Tinh Anh/Ác Mộng nhân máu/công + 1 phụ tố quái, rơi thêm đồ.
## Hầm Hải Đăng (cốt truyện, một lần) chơi lại Tinh Anh/Ác Mộng qua bản sao dựng tại replay origin.
const Arena := preload("res://prototype/world/endgame_arena.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")
const DIFFICULTY_PATH := "res://data/world/dungeon_difficulty.json"
const DIFFICULTY_ORDER: Array[String] = ["normal", "elite", "nightmare"]
var difficulty_defs: Dictionary = {}
var difficulty_affixes: Array = []
## Hầm không có cổng thế giới mở (Hải Đăng): chỉ mở Tinh Anh/Ác Mộng.
var replay_defs: Dictionary = {}
## Độ khó của lượt đang chơi.
var difficulty: String = "normal"
## Số lần thắng Tinh Anh/Ác Mộng mỗi hầm: {key: {"elite": n, "nightmare": n}} (save khóa "endgame").
var difficulty_clears: Dictionary = {}
## Rạn Nứt / Tháp đang chạy: main coi như đang ở hầm (in_instance), mọi sự kiện chuyển sang node này.
var endgame_mode: Node = null
var _picked_difficulty: String = "normal"
var _difficulty_rng := RandomNumberGenerator.new()


func setup(host: Node) -> void:
    game = host
    var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    for key: String in parsed:
        if key != "lighthouse" and Release.dungeon(key):
            defs[key] = parsed[key]
    for key: String in defs:
        _build_gate(key)
    _load_difficulty_data()
    var player: PrototypePlayer = game.player
    player.element_strike.connect(_on_strike)
    player.defeated.connect(_on_player_defeated)


func active() -> bool:
    return not active_key.is_empty() or is_instance_valid(endgame_mode)


func spec(key: String = "") -> Dictionary:
    var id: String = active_key if key.is_empty() else key
    return defs.get(id, replay_defs.get(id, {}))


func owns(node: Node) -> bool:
    if is_instance_valid(endgame_mode):
        return endgame_mode.owns(node)
    return active() and is_instance_valid(builder) and builder.is_ancestor_of(node)


func to_save() -> Dictionary:
    return clears.duplicate()


func restore(data: Variant) -> void:
    clears.clear()
    if data is Dictionary:
        for key: String in data:
            clears[key] = int(data[key])


# --- Cổng ngoài thế giới mở -------------------------------------------------------------

func _build_gate(key: String) -> void:
    var data: Dictionary = defs[key]
    var gate := Node3D.new()
    gate.name = "DungeonGate_" + key
    var at: Array = data["gate"]
    gate.position = Vector3(float(at[0]), 0.0, float(at[1]))
    gate.visible = false
    game.add_child(gate)
    var portal_packed := load(DOORWAY) as PackedScene
    if portal_packed != null:
        var doorway: Node3D = portal_packed.instantiate()
        doorway.rotation_degrees.y = 180.0
        gate.add_child(doorway)
        var pmat := Library.make_arch_material(key, "wall_open")
        for child in doorway.find_children("*", "MeshInstance3D", true, false):
            var mi := child as MeshInstance3D
            mi.material_override = pmat
    var th := Library.get_theme(key)
    var prop_packed := load(Library.CUSTOM_DIR + str(th["prop"]) + ".glb") as PackedScene
    if prop_packed != null:
        var prop_mat := Library.make_arch_material(key, "prop")
        for sgn: float in [-1.0, 1.0]:
            var prop: Node3D = prop_packed.instantiate()
            prop.position = Vector3(sgn * 3.15, 0.0, 0.45)
            prop.rotation_degrees.y = sgn * 28.0
            prop.scale = Vector3.ONE * 0.82
            for child in prop.find_children("*", "MeshInstance3D", true, false):
                (child as MeshInstance3D).material_override = prop_mat
            gate.add_child(prop)
    var veil := MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(2.4, 3.3)
    veil.mesh = quad
    veil.position = Vector3(0, 1.75, 0.05)
    var accent_col := Color(str(th["accent"]))
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(accent_col, 0.62)
    material.emission_enabled = true
    material.emission = accent_col
    material.emission_energy_multiplier = 1.35
    veil.material_override = material
    gate.add_child(veil)
    var lamp := OmniLight3D.new()
    lamp.light_color = accent_col
    lamp.light_energy = 1.8
    lamp.omni_range = 8.5
    lamp.position = Vector3(0, 2.3, 1.4)
    gate.add_child(lamp)
    var room_count: int = (data.get("rooms", []) as Array).size()
    var label := Label3D.new()
    label.text = "%s\nCấp %d · %d ải" % [str(data["name"]), int(data["level"]), room_count]
    label.font_size = 44
    label.outline_size = 10
    label.pixel_size = 0.0085
    label.position = Vector3(0, 5.1, 0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    gate.add_child(label)
    var entry: Dictionary = {"node": gate, "prompt": "Vào " + str(data["name"]), "action": confirm.bind(key)}
    game.npcs.append(entry)
    gates.append({"key": key, "node": gate, "snapped": false, "label": label})


## Đặt cổng lên mặt đất khi người chơi lại gần (địa hình được nạp theo vùng) và tự nhận nhiệm vụ hầm.
func update_gates(delta: float) -> void:
    _gate_clock -= delta
    if _gate_clock > 0.0 or active():
        return
    _gate_clock = 0.4
    var player: PrototypePlayer = game.player
    for gate: Dictionary in gates:
        var node: Node3D = gate["node"]
        var flat := Vector2(node.global_position.x - player.global_position.x, node.global_position.z - player.global_position.z)
        if flat.length() > GATE_ACTIVATE:
            continue
        if not bool(gate["snapped"]):
            var ground: Vector3 = _ground_at(node.global_position)
            if not ground.is_finite():
                continue
            node.global_position = ground
            node.visible = true
            gate["snapped"] = true
        var key: String = gate["key"]
        var label: Label3D = gate["label"]
        var room_count: int = (defs[key].get("rooms", []) as Array).size()
        label.text = "%s\nCấp %d · %d ải%s" % [str(defs[key]["name"]), int(defs[key]["level"]), room_count,
            "  ·  Đã chinh phục" if int(clears.get(key, 0)) > 0 else ""]
        if _daily_bonus_open():
            label.text += "\nx2 Hôm nay"
        if flat.length() < QUEST_RADIUS:
            var quest_id: String = str(defs[key].get("quest", ""))
            var quests: QuestManager = game.quest_manager
            if quests.get_status(quest_id) == QuestManager.AVAILABLE and str(quests.get_quest(quest_id).get("type", "")) == "side":
                quests.start(quest_id)


func _ground_at(at: Vector3) -> Vector3:
    var space: PhysicsDirectSpaceState3D = (game as Node3D).get_world_3d().direct_space_state
    # Ưu tiên lớp địa hình (8); vùng dựng bằng khối tĩnh thì dò lớp 1, bỏ qua người chơi.
    for mask: int in [8, 1]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 400.0, at.z), Vector3(at.x, -200.0, at.z), mask)
        ray.exclude = [(game.player as CollisionObject3D).get_rid()]
        var hit: Dictionary = space.intersect_ray(ray)
        if not hit.is_empty():
            return hit["position"]
    return Vector3.INF


func gate_position(key: String) -> Vector3:
    for gate: Dictionary in gates:
        if gate["key"] == key:
            return (gate["node"] as Node3D).global_position
    return Vector3.INF


func confirm(key: String) -> void:
    var data: Dictionary = spec(key)
    var stats: CharacterStats = game.char_stats
    var need: int = int(data["level"]) - 10
    if stats.level < need:
        game._show_combat_text("%s · Cần đạt cấp %d" % [str(data["name"]), need])
        return
    var times: int = int(clears.get(key, 0))
    var room_count: int = (data.get("rooms", []) as Array).size()
    # Dịch từng câu trước khi ghép: chuỗi nhiều dòng ghép sẵn không khớp mẫu dịch nào (PatternTranslation).
    var record: String = Loc.t("Đã chinh phục %d lần.") % times if times > 0 \
        else Loc.t("Lần đầu chinh phục thưởng Trang Sách Cổ và vũ khí boss.")
    if replay_defs.has(key):
        record = Loc.t("Bản chơi lại Tinh Anh/Ác Mộng của hầm cốt truyện.")
    var body: String = "%s %s\n%s" % [Loc.t("Cấp đề nghị %d · %d ải.") % [int(data["level"]), room_count], record,
        Loc.t("Rời hầm giữa chừng sẽ quay về cổng.")]
    if _daily_bonus_open():
        body += "\n" + Loc.t(DAILY_BONUS_TEXT)
    _open_difficulty_popup(key, body)


# --- Vào / ra hầm ------------------------------------------------------------------------

func enter(key: String, level_of_difficulty: String = "normal") -> void:
    if active() or game.in_dungeon or spec(key).is_empty():
        return
    var data: Dictionary = spec(key)
    var player: PrototypePlayer = game.player
    active_key = key
    difficulty = level_of_difficulty if difficulty_defs.has(level_of_difficulty) else "normal"
    if replay_defs.has(key) and difficulty == "normal":
        difficulty = "elite"
    _order.clear()
    for room: Dictionary in data["rooms"]:
        _order.append(str(room["id"]))
    _cleared.clear()
    _encounter = ""
    _presence = ""
    _puzzle_solved = false
    _chest_claimed = false
    _boss_done = false
    _respawn_grace = 0.0
    var origin_coords: Array = data["origin"]
    var origin := Vector3(float(origin_coords[0]), float(origin_coords[1]), float(origin_coords[2]))
    map = MapAreaScript.new(true, origin, game.world_data, "dungeon_" + key)
    var replay_bounds: Rect2 = _replay_bounds(key, origin)
    if replay_bounds.has_area():
        map.bounds = Rect2(replay_bounds.position - Vector2(origin.x, origin.z), replay_bounds.size)
        map.landmarks.clear()
    builder = Builder.new()
    builder.build_dungeon(game, key, origin, map, str(data["name"]))
    _dress_rooms(data)
    var entry: Vector3 = builder.rooms[_order[0]].global_position + Vector3(0.0, 0.65, 3.6)
    var exit_marker := Node3D.new()
    builder.rooms[_order[0]].add_child(exit_marker)
    exit_marker.global_position = entry + Vector3(3.4, -0.65, 0.4)
    _npc_entries = [
        {"node": exit_marker, "prompt": "Ra cổng hầm", "action": leave},
        {"node": builder.chest, "prompt": "Mở rương", "action": _claim_chest},
    ]
    for npc: Dictionary in _npc_entries:
        game.npcs.append(npc)
    return_position = player.global_position
    _return_respawn = player.respawn_point
    _return_bounds = player.move_bounds
    Sfx.area(&"dungeon")
    game._sync_overworld_spawns()
    _apply_mood(true)
    player.global_position = entry
    player.velocity = Vector3.ZERO
    player.respawn_point = entry
    player.move_bounds = replay_bounds if replay_bounds.has_area() else game.world_data.region_bounds("dungeon_" + key)
    player.open_world = false
    player.invulnerable_time = 0.6
    if game.camera_rig != null:
        game.camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)
    builder.restore_puzzle(false, _required_element())
    builder.mark_chest(false)
    for id: String in builder.gates:
        builder.set_gate_open(id, id.begins_with("corridor") or id == "reward")
    builder.set_room_visibility(_order[0])
    _presence = _order[0]
    _start_combat(_order[0])


func leave() -> void:
    if not active() or active_key.is_empty():
        return
    var player: PrototypePlayer = game.player
    var back: Vector3 = return_position
    # Đồ còn rơi trong hầm được mang ra cổng thay vì mất.
    for drop: Node3D in game.loot_nodes.duplicate():
        if is_instance_valid(drop) and map.bounds.has_point(map.local(drop.global_position)):
            drop.global_position = back + Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(1.0, 2.2))
    for enemy: PrototypeEnemy in game.enemies.duplicate():
        if is_instance_valid(enemy) and (enemy.has_meta("instance_enemy") or enemy.has_meta("instance_boss") or enemy.has_meta("summoned_minion")):
            game._remove_enemy(enemy)
    boss = null
    if is_instance_valid(game.boss_frame):
        game.boss_frame.queue_free()
    for npc: Dictionary in _npc_entries:
        game.npcs.erase(npc)
    _npc_entries.clear()
    builder.queue_free()
    builder = null
    active_key = ""
    difficulty = "normal"
    _apply_mood(false)
    player.global_position = back + Vector3(0.0, 0.6, 2.6)
    player.respawn_point = _return_respawn
    player.move_bounds = _return_bounds
    player.open_world = true
    player.velocity = Vector3.ZERO
    return_position = Vector3.INF
    game._load_forest_floor()
    game._sync_overworld_spawns()
    SkillVFX.portal(game, player.global_position + Vector3(0, -0.5, -0.6), [Color("#B6F6FF"), Color("#2D748C")], 1.05, 1.6)
    if game.camera_rig != null:
        game.camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)
    game._queue_save()


## Nền tối che mặt nước/địa hình bên dưới + đèn trần màu riêng mỗi hầm để các hầm khác nhau.
func _dress_rooms(data: Dictionary) -> void:
    var mood: Dictionary = data.get("mood", {})
    var void_plane := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(400, 400)
    void_plane.mesh = plane
    void_plane.position = Vector3(0, -0.9, -30)
    var void_material := StandardMaterial3D.new()
    void_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    void_material.albedo_color = Color(str(mood.get("background", "#1B1418")))
    void_plane.material_override = void_material
    builder.add_child(void_plane)
    var tint := Color(str(mood.get("ambient", "#A07A68")))
    for id: String in builder.rooms:
        var lamp := OmniLight3D.new()
        lamp.light_color = tint
        lamp.light_energy = 1.4 if id == "boss" else 0.9
        lamp.omni_range = 16.0 if id == "boss" else 11.0
        lamp.position = Vector3(0, 4.5, 0)
        lamp.shadow_enabled = false
        builder.rooms[id].add_child(lamp)


func _apply_mood(inside: bool) -> void:
    game._set_dungeon_mood(inside)
    if not inside:
        return
    var mood: Dictionary = spec().get("mood", {})
    var env: Environment = game.world_environment
    if env == null:
        return
    env.background_color = Color(str(mood.get("background", "#1B1418")))
    env.ambient_light_color = Color(str(mood.get("ambient", "#A07A68")))
    env.fog_light_color = Color(str(mood.get("fog", "#2A1E22")))


# --- Diễn biến trong hầm -----------------------------------------------------------------

func update(delta: float) -> void:
    if is_instance_valid(endgame_mode):
        endgame_mode.update(delta)
        return
    if not active() or not is_instance_valid(builder):
        return
    if _respawn_grace > 0.0:
        _respawn_grace -= delta
        return
    var player: PrototypePlayer = game.player
    var room: String = builder.room_at(player.global_position, 0.85)
    if room.is_empty() or room == _presence:
        return
    _presence = room
    builder.set_room_visibility(room)
    if room.begins_with("combat") and not _cleared.has(room) and _encounter.is_empty():
        _set_previous_gate(room, false)
        _start_combat(room)
    elif room == "puzzle" and not _puzzle_solved:
        game._show_combat_text("Thắp đuốc theo thứ tự %s bằng đòn %s" % [builder.puzzle_order_text(),
            Elements.display_name(_required_element())])
    elif room == "boss" and not _boss_done and _encounter.is_empty():
        _set_previous_gate(room, false)
        _spawn_boss()


func _required_element() -> String:
    var player: PrototypePlayer = game.player
    return builder.puzzle_required_element(player.combat_element())


func _set_previous_gate(room: String, open: bool) -> void:
    var index: int = _order.find(room)
    if index > 0:
        builder.set_gate_open(_order[index - 1], open, true)


func _start_combat(room: String) -> void:
    var data: Dictionary = builder.spec_for(room)
    var roster: Array = data.get("enemies", [])
    if roster.is_empty():
        return
    _encounter = room
    var level: int = int(spec()["level"])
    var elite_index: int = int(data.get("elite", -1))
    var origin: Vector3 = builder.rooms[room].global_position
    for index in roster.size():
        var spawn: Dictionary = roster[index]
        var at: Vector3 = origin + Builder.as_position(spawn["at"]) + Vector3.UP * 0.5
        var enemy: PrototypeEnemy = game._create_enemy(str(spawn["id"]), at, level, "%s_%s_%d" % [active_key, room, index],
            "instance_enemy", "elite" if index == elite_index else "")
        if enemy != null:
            enemy.set_meta("instance_room", room)
            _apply_difficulty(enemy)
    var stage_no: int = _order.find(room) + 1
    var total_stages: int = _order.size()
    game._show_combat_text("ẢI %d/%d · %s" % [stage_no, total_stages, str(ROOM_TITLES.get(room, "CHIẾN ĐẤU"))])


func _spawn_boss() -> void:
    var data: Dictionary = spec()
    var info: Dictionary = data["boss"]
    _encounter = "boss"
    Sfx.stinger(&"boss_intro")
    Sfx.area(&"boss")
    var enemy := PrototypeEnemy.new()
    enemy.name = "Boss_" + active_key
    enemy.configure_archetype(str(info["archetype"]), int(data["level"]) + 1, "boss")
    enemy.enemy_name = str(info["name"])
    enemy.scale_bonus = BOSS_SCALE
    # Chỉ số boss hầm đặt thẳng theo boss thế giới cùng vùng (~45% máu, ~75% sát thương):
    # hệ số theo hạng của từng loài quái chênh nhau quá nhiều để dùng chung.
    if info.has("hp"):
        enemy.maximum_health = float(info["hp"])
        enemy.health = enemy.maximum_health
        enemy.attack_damage = float(info["attack"])
    # EXP boss = tổng EXP quái thường trong hầm (EXP hạng boss mặc định cho tới 3 cấp/lượt ở R2).
    var mob_exp: int = 0
    for room: Dictionary in data["rooms"]:
        for spawn: Dictionary in room.get("enemies", []):
            mob_exp += roundi(float(EnemyDB.scaled_stats(str(spawn["id"]), int(data["level"]), "normal")["exp"]))
    # exp_for nhân thêm hệ số hạng boss (×12) nên chia lại.
    enemy.exp_reward = maxi(1, roundi(float(mob_exp) / float(EnemyDB.get_rank("boss").get("exp", 1.0))))
    enemy.spawn_index = -1
    enemy.set_meta("instance_boss", true)
    enemy.position = builder.rooms["boss"].global_position + Vector3(0.0, 0.5, -6.0)
    game.add_child(enemy)
    enemy.build_body()
    enemy.setup(game.player)
    enemy.awakened = true
    enemy.defeated.connect(game._on_enemy_defeated)
    enemy.skill_damage_applied.connect(game._on_enemy_skill_hit)
    enemy.element_hit_number.connect(game._on_damage_number)
    enemy.minions_requested.connect(game._summon_enemy_minions)
    enemy.phase_changed.connect(_on_boss_phase)
    _apply_difficulty(enemy)
    game.enemies.append(enemy)
    game._attach_boss_frame(enemy, "%s  ·  PHA 1" % str(info["name"]).to_upper())
    boss = enemy
    game._show_combat_text(str(info["name"]).to_upper() + " · PHÒNG BOSS")


func _on_boss_phase(phase: int) -> void:
    if not is_instance_valid(boss):
        return
    var title: String = "%s  ·  PHA %d" % [boss.enemy_name.to_upper(), phase]
    _difficulty_boss_phase(phase)
    SkillVFX.shockwave(game, boss.global_position, Color("#FF8A5B"), 4.5, 0.7)
    game._show_combat_text(title)
    if is_instance_valid(game.boss_name_label):
        game.boss_name_label.text = title


## Gọi từ _on_enemy_defeated của màn chính (sau khi đã xoá thanh máu).
func on_enemy_defeated(enemy: PrototypeEnemy) -> void:
    if is_instance_valid(endgame_mode) and enemy.has_meta("endgame_enemy"):
        endgame_mode.on_enemy_defeated(enemy)
        return
    var stats: CharacterStats = game.char_stats
    var region: String = str(spec().get("region", "r1_forest"))
    game.enemies.erase(enemy)
    var earned: int = enemy.experience_for(stats.level)
    stats.add_exp(earned)
    game._show_combat_text("+%d EXP" % earned)
    game.quest_manager.record_kill(enemy.archetype_id, [] as Array[String])
    if enemy == boss:
        _finish(enemy, region)
        return
    if not enemy.has_meta("instance_enemy"):
        return
    game._roll_regional_loot(enemy, region)
    if randf() < 0.6:
        game._spawn_coin_drop(game._enemy_loot_position(enemy), randi_range(8, 24) + int(spec()["level"]))
    var room: String = str(enemy.get_meta("instance_room", ""))
    for other: Variant in game.enemies:
        if is_instance_valid(other) and not (other as PrototypeEnemy).dead and (other as PrototypeEnemy).get_meta("instance_room", "") == room:
            return
    _cleared[room] = true
    _encounter = ""
    builder.set_gate_open(room, true, true)
    _set_previous_gate(room, true)
    game._show_combat_text("Phòng đã sạch · cửa mở")


func _finish(enemy: PrototypeEnemy, region: String) -> void:
    var data: Dictionary = spec()
    var stats: CharacterStats = game.char_stats
    _boss_done = true
    _encounter = ""
    boss = null
    if is_instance_valid(game.boss_frame):
        game.boss_frame.queue_free()
    for other: Variant in game.enemies.duplicate():
        if is_instance_valid(other) and (other as Node).has_meta("summoned_minion"):
            game._remove_enemy(other)
    if difficulty == "normal":
        clears[active_key] = int(clears.get(active_key, 0)) + 1
    else:
        _record_difficulty_clear(active_key, difficulty)
    var first: bool = difficulty == "normal" and int(clears.get(active_key, 0)) == 1
    var at: Vector3 = game._enemy_loot_position(enemy)
    game._drop_regional_gear(at, region, false, true)
    # Lượt thắng hầm đầu tiên trong ngày (Đợt A6): x2 Mảnh Đúc Vũ Khí + 1 Trang Sách Cổ.
    var daily_bonus: bool = game.has_method("_daily_consume_dungeon_bonus") and game._daily_consume_dungeon_bonus()
    _drop_boss_fragments(enemy, region, at, daily_bonus)
    game._spawn_coin_drop(at + Vector3(0.6, 0.0, 0.3), int(data["level"]) * (60 if first else 20), true)
    game._spawn_item_drop(at + Vector3(-0.6, 0.0, 0.4), "martial_tome_fragment", {}, "",
        (3 if first else 1) + (DAILY_BONUS_TOMES if daily_bonus else 0))
    if first or randf() < 0.35:
        var weapon: Dictionary = WeaponLoot.choose(region, stats.character_id, false, true)
        if not weapon.is_empty():
            game._drop_forged_weapon(at + Vector3(0.0, 0.0, 1.0), weapon)
    _drop_difficulty_rewards(at, region)
    var boss_id: String = str(data["boss"]["id"])
    game.quest_manager.record_boss_defeat(boss_id)
    if game.has_method("_season_record"):
        game._season_record("dungeon_clear")  # Season pass C2
    if game.bounty_boards != null:
        game.bounty_boards.on_dungeon_clear(active_key)
    var quest_id: String = str(data.get("quest", ""))
    if not quest_id.is_empty() and str(game.quest_manager.get_quest(quest_id).get("giver_npc", "")).is_empty():
        game._grant_quest_reward(quest_id)
    builder.set_gate_open("reward", true, true)
    Sfx.stinger(&"victory")
    var name_text: String = str(data["name"])
    if difficulty != "normal":
        name_text = "%s · %s" % [Loc.t(name_text), Loc.t(difficulty_name(difficulty))]
    game._show_progress_banner("%s · Chinh phục%s" % [name_text, " lần đầu" if first else ""])
    var popup := ModalPopup.open(game.popup_layer, name_text + " đã được chinh phục", 760)
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    popup.body.add_child(game._make_label("Nhặt chiến lợi phẩm rồi ra cổng hầm. Có thể quay lại chinh phục bất cứ lúc nào."))
    if daily_bonus:
        popup.body.add_child(game._make_label(DAILY_BONUS_TEXT))
    popup.add_action("Nhặt chiến lợi phẩm", Callable(), true)
    popup.add_action("Ra cổng hầm", leave)
    game._save_game()


## Như _drop_enemy_fragments của màn chính (cùng RNG, cùng vị trí); lượt x2 nhân đôi số mảnh.
func _drop_boss_fragments(enemy: PrototypeEnemy, region: String, at: Vector3, doubled: bool) -> void:
    var bundle: Dictionary = FragmentDB.roll_enemy(region, enemy.rank, enemy.archetype_id, game._fragment_rng)
    if bundle.is_empty() and doubled:
        var fallback: String = FragmentDB.pick(region, game._fragment_rng)
        if not fallback.is_empty():
            bundle = {"id": fallback, "count": 2}
    if bundle.is_empty():
        return
    game._spawn_item_drop(at + Vector3(-0.4, 0.0, 0.6), str(bundle["id"]), {}, "", int(bundle["count"]) * (2 if doubled else 1))


func _daily_bonus_open() -> bool:
    return game != null and game.has_method("_daily_dungeon_bonus_available") and game._daily_dungeon_bonus_available()


func _claim_chest() -> void:
    if _chest_claimed or not is_instance_valid(builder):
        return
    _chest_claimed = true
    builder.mark_chest(true, true)
    var region: String = str(spec().get("region", "r1_forest"))
    var at: Vector3 = builder.chest.global_position + Vector3(0.0, 0.0, 1.2)
    game._drop_regional_gear(at, region, true, false)
    game._spawn_coin_drop(at + Vector3(0.6, 0.0, 0.0), int(spec()["level"]) * 15)
    Sfx.ui(&"quest_new")


func _on_strike(origin: Vector3, direction: Vector3, reach: float, area: bool, element: String) -> void:
    if not active() or _puzzle_solved or not is_instance_valid(builder):
        return
    var result: int = builder.strike_torch(origin, direction, reach, area, element, _required_element())
    match result:
        Builder.TorchStrike.WRONG_ELEMENT:
            game._show_combat_text("Sai nguyên tố")
        Builder.TorchStrike.WRONG_ORDER:
            game._show_combat_text("Sai thứ tự · thử lại")
        Builder.TorchStrike.SOLVED:
            _puzzle_solved = true
            builder.set_gate_open("puzzle", true, true)
            game._show_combat_text("Ba ngọn đuốc đã sáng · cửa mở")


## Chết trong hầm: hồi sinh ở phòng đầu, trận đang dở được dọn để vào lại phòng là đánh lại.
func _on_player_defeated() -> void:
    if is_instance_valid(endgame_mode):
        endgame_mode.on_player_defeated()
        return
    if not active():
        return
    for enemy: Variant in game.enemies.duplicate():
        if is_instance_valid(enemy) and ((enemy as Node).has_meta("instance_enemy") or (enemy as Node).has_meta("instance_boss") or (enemy as Node).has_meta("summoned_minion")):
            game._remove_enemy(enemy)
    if is_instance_valid(game.boss_frame):
        game.boss_frame.queue_free()
    boss = null
    if not _encounter.is_empty():
        _set_previous_gate(_encounter, true)
    _encounter = ""
    _presence = ""
    _respawn_grace = RESPAWN_GRACE


# ---------- Endgame (Đợt B5): độ khó hầm ----------

func _load_difficulty_data() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIFFICULTY_PATH))
    if not parsed is Dictionary:
        return
    difficulty_defs = (parsed as Dictionary).get("difficulties", {})
    difficulty_affixes = (parsed as Dictionary).get("affixes", [])
    replay_defs.clear()
    var replays: Dictionary = (parsed as Dictionary).get("replays", {})
    for key: String in replays:
        var info: Dictionary = (replays[key] as Dictionary).duplicate(true)
        var base: Dictionary = Builder.load_spec(key)
        info["rooms"] = base.get("rooms", [])
        replay_defs[key] = info
    _difficulty_rng.randomize()


func difficulty_name(level_of_difficulty: String) -> String:
    return str(difficulty_defs.get(level_of_difficulty, {}).get("name", "Bình Thường"))


## Mọi hầm có độ khó: 8 hầm vùng + Hải Đăng (bản chơi lại).
func difficulty_keys() -> Array[String]:
    var keys: Array[String] = []
    keys.assign(defs.keys())
    for key: String in replay_defs:
        keys.append(key)
    return keys


func difficulty_clear_count(key: String, level_of_difficulty: String) -> int:
    if level_of_difficulty == "normal":
        if replay_defs.has(key):
            return 1 if bool(game.get("dungeon_cleared")) else 0
        return int(clears.get(key, 0))
    return int((difficulty_clears.get(key, {}) as Dictionary).get(level_of_difficulty, 0))


## Thường luôn mở (trừ Hải Đăng: bản Thường là cốt truyện một lần); Tinh Anh mở sau khi thắng Thường;
## Ác Mộng mở sau khi thắng Tinh Anh.
func difficulty_unlocked(key: String, level_of_difficulty: String) -> bool:
    if level_of_difficulty != "normal" and not Release.feature(level_of_difficulty):
        return false
    match level_of_difficulty:
        "normal":
            return not replay_defs.has(key)
        "elite":
            return difficulty_clear_count(key, "normal") > 0
        "nightmare":
            return difficulty_clear_count(key, "elite") > 0
    return false


func _record_difficulty_clear(key: String, level_of_difficulty: String) -> void:
    var entry: Dictionary = difficulty_clears.get(key, {})
    entry[level_of_difficulty] = int(entry.get(level_of_difficulty, 0)) + 1
    difficulty_clears[key] = entry


func difficulty_to_save() -> Dictionary:
    return difficulty_clears.duplicate(true)


func restore_difficulty(data: Variant) -> void:
    difficulty_clears.clear()
    if not data is Dictionary:
        return
    for key: String in data:
        var entry: Variant = data[key]
        if not entry is Dictionary:
            continue
        var clean: Dictionary = {}
        for level_of_difficulty: String in ["elite", "nightmare"]:
            var count: int = int((entry as Dictionary).get(level_of_difficulty, 0))
            if count > 0:
                clean[level_of_difficulty] = count
        if not clean.is_empty():
            difficulty_clears[key] = clean


## Hải Đăng đã chinh phục cốt truyện: mở popup chọn Tinh Anh/Ác Mộng. Trả về true nếu đã mở.
func offer_lighthouse_replay() -> bool:
    if not Release.feature("elite") or not replay_defs.has("lighthouse") or not bool(game.get("dungeon_cleared")) or active() or game.in_dungeon:
        return false
    confirm("lighthouse")
    return true


func _replay_bounds(key: String, origin: Vector3) -> Rect2:
    if not replay_defs.has(key):
        return Rect2()
    var info: Dictionary = replay_defs[key]
    var region: String = str(info.get("map_region", "dungeon_" + key))
    var canon: Array = info.get("canonical_origin", [origin.x, origin.y, origin.z])
    var world: Rect2 = game.world_data.region_bounds(region)
    return Rect2(world.position - Vector2(float(canon[0]), float(canon[2])) + Vector2(origin.x, origin.z), world.size)


## Popup vào hầm có 3 nút độ khó (khóa thì mờ + ghi điều kiện); mặc định Thường (Hải Đăng: Tinh Anh).
func _open_difficulty_popup(key: String, body_text: String) -> void:
    var data: Dictionary = spec(key)
    _picked_difficulty = "normal" if difficulty_unlocked(key, "normal") else "elite"
    var popup := ModalPopup.open(game.popup_layer, str(data["name"]), 860)
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var text := Label.new()
    text.text = body_text
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.body.add_child(text)
    var row := HBoxContainer.new()
    row.name = "DifficultyRow"
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 14)
    row.visible = Release.feature("elite")
    popup.body.add_child(row)
    var info := Label.new()
    info.visible = row.visible
    info.name = "DifficultyInfo"
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.theme_type_variation = &"MutedLabel"
    var buttons: Dictionary = {}
    for level_of_difficulty: String in DIFFICULTY_ORDER:
        if level_of_difficulty != "normal" and not Release.feature(level_of_difficulty):
            continue
        var button := Button.new()
        button.name = "Difficulty_" + level_of_difficulty
        button.toggle_mode = true
        button.custom_minimum_size = Vector2(230, 72)
        var unlocked: bool = difficulty_unlocked(key, level_of_difficulty)
        button.disabled = not unlocked
        button.text = Loc.t(difficulty_name(level_of_difficulty)) if unlocked \
            else "%s (%s)" % [Loc.t(difficulty_name(level_of_difficulty)), Loc.t("Khóa")]
        button.theme_type_variation = &"GhostButton"
        buttons[level_of_difficulty] = button
        row.add_child(button)
    var refresh := func() -> void:
        for id: String in buttons:
            (buttons[id] as Button).set_pressed_no_signal(id == _picked_difficulty)
            (buttons[id] as Button).theme_type_variation = &"PrimaryButton" if id == _picked_difficulty else &"GhostButton"
        info.text = _difficulty_hint(key, _picked_difficulty)
    for id: String in buttons:
        (buttons[id] as Button).pressed.connect(func() -> void:
            _picked_difficulty = id
            refresh.call())
    popup.body.add_child(info)
    refresh.call()
    popup.add_action("Huỷ", Callable(), false)
    popup.add_action("Vào hầm", func() -> void: enter(key, _picked_difficulty), true)


func _difficulty_hint(key: String, level_of_difficulty: String) -> String:
    var def: Dictionary = difficulty_defs.get(level_of_difficulty, {})
    var lines: Array[String] = []
    if level_of_difficulty == "normal":
        lines.append(Loc.t("Bình Thường · chỉ số gốc như cốt truyện."))
    else:
        lines.append("%s · %s" % [Loc.t(difficulty_name(level_of_difficulty)), Loc.t(str(def.get("summary", "")))])
        var wins: int = difficulty_clear_count(key, level_of_difficulty)
        if wins > 0:
            lines.append(Loc.t("Đã thắng %d lần.") % wins)
    if not difficulty_unlocked(key, "elite"):
        lines.append(Loc.t("Thắng Bình Thường để mở Tinh Anh."))
    elif Release.feature("nightmare") and not difficulty_unlocked(key, "nightmare"):
        lines.append(Loc.t("Thắng Tinh Anh để mở Ác Mộng."))
    return "\n".join(PackedStringArray(lines))


## Gọi cho mọi quái/boss hầm vừa tạo. Thường: không đổi gì.
func _apply_difficulty(enemy: PrototypeEnemy) -> void:
    if difficulty == "normal" or not is_instance_valid(enemy):
        return
    var def: Dictionary = difficulty_defs.get(difficulty, {})
    enemy.maximum_health *= float(def.get("hp", 1.0))
    enemy.health = enemy.maximum_health
    enemy.attack_damage *= float(def.get("attack", 1.0))
    enemy.set_meta("difficulty", difficulty)
    if is_instance_valid(enemy.health_bar):
        enemy.health_bar.max_value = enemy.maximum_health
        enemy.health_bar.value = enemy.health
    for index in int(def.get("affixes", 0)):
        if difficulty_affixes.is_empty():
            break
        var affix: Dictionary = difficulty_affixes[_difficulty_rng.randi_range(0, difficulty_affixes.size() - 1)]
        Arena.apply_affix(enemy, affix)


## Ác Mộng: boss vào pha 2–3 đánh nhanh hơn.
func _difficulty_boss_phase(phase: int) -> void:
    if difficulty != "nightmare" or phase < 2 or not is_instance_valid(boss):
        return
    var haste: float = float(difficulty_defs.get("nightmare", {}).get("boss_phase_haste", 1.25))
    boss.attack_speed *= haste
    boss.move_speed *= 1.0 + (haste - 1.0) * 0.5
    boss.set_meta("nightmare_haste", int(boss.get_meta("nightmare_haste", 0)) + 1)


func _drop_difficulty_rewards(at: Vector3, region: String) -> void:
    if difficulty == "normal":
        return
    var rewards: Dictionary = difficulty_defs.get(difficulty, {}).get("rewards", {})
    for index in int(rewards.get("ssr_gear", 0)):
        var ssr: String = Arena.ssr_item_id(region, _difficulty_rng)
        if not ssr.is_empty():
            game._spawn_item_drop(at + Vector3(-1.0, 0.0, -0.8 - 0.4 * index), ssr)
    var shards: int = int(rewards.get("ur_fragments", 0))
    if shards > 0:
        var fragment: String = Arena.ur_fragment_id(region, _difficulty_rng)
        if not fragment.is_empty():
            game._spawn_item_drop(at + Vector3(1.0, 0.0, -0.8), fragment, {}, "", shards)
    var items: Array = rewards.get("items", [])
    for index in items.size():
        var pair: Array = items[index]
        game._spawn_item_drop(at + Vector3(0.4 * index - 0.4, 0.0, 1.6), str(pair[0]), {}, "", int(pair[1]))
