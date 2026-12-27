extends SceneTree
## Chạy thử toàn bộ cốt truyện chính như người chơi: game mới → đi theo mũi tên HUD (_quest_target),
## dùng lời nhắc tương tác gần nhất (NPC, cổng, rương, bàn thờ…), hạ quái có mặt tại chỗ, vào hầm ngục.
## Không gọi thẳng API nhiệm vụ. Ghi lại: chỗ kẹt, mũi tên không dẫn tới đâu, cấp người chơi so với quái
## và số quái phải cày thêm (ước tính) khi cốt truyện đi nhanh hơn cấp.
##   godot --headless --path . --script res://tools/story_playthrough_test.gd
## Chơi hết cốt truyện của một bản phát hành (1.0, 1.2, 1.4...): thêm `-- --release=1.2`.

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
var final_quest: String = "ch7_epilogue"
const MAX_STEPS := 900
const STALL_LIMIT := 10
## Quái mạnh hơn người chơi quá mức này thì coi như phải đi cày trước.
const LEVEL_GAP := 4

var game: Main
var issues: Array[String] = []
var grind_kills: Dictionary = {}  # chapter -> số quái ước tính phải cày
var token_kills: Dictionary = {}  # chapter -> số quái ước tính để rơi vật phẩm thăng hạng
var quest_log: Array[String] = []
var waited_respawns: int = 0
var _current: String = ""
var _quest_steps: int = 0
var _quest_kills: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-story-%d.json" % OS.get_process_id())
    game = GameScene.instantiate()
    game.start_fresh = true  # Chơi mới thật: bắt đầu từ màn mở đầu Hố Sao Băng (ch0_awakening)
    root.add_child(game)
    for i: int in 5:
        await process_frame
    var quests: QuestManager = game.quest_manager
    final_quest = quests.last_main_quest()
    print("[story] bản %s · nhiệm vụ cuối %s" % [preload("res://prototype/rpg/release_gate.gd").version(), final_quest])
    var stall: int = 0
    var last_sig: String = ""
    var step: int = 0
    while step < MAX_STEPS:
        step += 1
        if quests.get_status(final_quest) == QuestManager.REWARDED:
            break
        _accept_dialogue()
        var id: String = quests.tracked_id
        if id.is_empty():
            id = _first_active()
            if id.is_empty():
                _issue("Không còn nhiệm vụ nào đang theo dõi/hoạt động sau %s" % _current)
                break
        if id != _current:
            _close_quest_log()
            _current = id
            _quest_steps = 0
            _quest_kills = 0
            print("[story] → %s (%s) · Lv %d" % [id, quests.get_quest(id).get("title", ""), game.char_stats.level])
        _quest_steps += 1
        _handle_realm()
        if game.instance_dungeon != null and game.instance_dungeon.active():
            await _run_instance()
        elif game.in_dungeon:
            await _run_lighthouse()
        else:
            await _overworld_step(id)
        var sig: String = _signature(id)
        if sig == last_sig:
            stall += 1
            if stall >= STALL_LIMIT:
                _issue("KẸT ở %s: %s" % [id, _describe(id)])
                break
        else:
            stall = 0
            last_sig = sig
    _close_quest_log()
    var done: bool = quests.get_status(final_quest) == QuestManager.REWARDED
    if not done and issues.is_empty():
        _issue("Hết %d bước mà chưa xong cốt truyện (đang ở %s)" % [MAX_STEPS, _current])
    print("\n[story] ===== Tóm tắt =====")
    for line: String in quest_log:
        print(line)
    print("[story] Cày thêm ước tính theo chương: %s" % str(grind_kills))
    print("[story] Quái để rơi vật phẩm thăng hạng theo chương: %s" % str(token_kills))
    print("[story] Số lần phải chờ quái hồi sinh: %d" % waited_respawns)
    print("[story] Cấp cuối: %d · tổng EXP %d" % [game.char_stats.level, game.char_stats.total_exp_earned])
    for line: String in issues:
        print("[story] VẤN ĐỀ · " + line)
    print("[story] %s · %d bước" % ["PASS" if done and issues.is_empty() else "FAIL", step])
    quit(0 if done and issues.is_empty() else 1)


# --- Thế giới mở ---------------------------------------------------------------------------

func _overworld_step(id: String) -> void:
    var target: Vector3 = game._quest_target()
    if not target.is_finite():
        _issue("Mũi tên HUD không có đích ở %s (%s)" % [id, _describe(id)])
        await process_frame
        return
    await _go_to(target)
    game._record_quest_location()
    var objective: Dictionary = _open_objective(id)
    var foes: Array[PrototypeEnemy] = _foes_for(objective, target)
    if not foes.is_empty():
        await _defeat(foes[0])
        return
    game._update_npcs(0.0)
    var npc: Dictionary = game._current_npc
    if not npc.is_empty() and is_instance_valid(npc.get("node")):
        var node: Node3D = npc["node"]
        if node.global_position.distance_to(game.player.global_position) < 7.0:
            var before: String = _signature(id)
            if str(npc.get("prompt", "")) == "Xoay gương":
                await _solve_mirrors()
                return
            npc["action"].call()
            for i: int in 3:
                await process_frame
            await _confirm_popup()
            _accept_dialogue()
            await create_timer(0.2).timeout
            if game.instance_dungeon.active() or game.in_dungeon or _signature(id) != before:
                return
    # Không có gì để làm ngay: chờ quái mọc lại / địa hình tải.
    if not objective.is_empty() and str(objective.get("type", "")) in ["kill", "defeat_boss"]:
        # Tua nhanh thời gian hồi sinh của bãi quái (người chơi thật sẽ đứng chờ).
        waited_respawns += 1
        game._spawn_cooldowns.clear()
        game._sync_overworld_spawns()
    for i: int in 20:
        await physics_frame


func _go_to(target: Vector3) -> void:
    var player: PrototypePlayer = game.player
    player.velocity = Vector3.ZERO
    player.global_position = Vector3(target.x, maxf(target.y, 0.0) + 60.0, target.z)
    for i: int in 3:
        game._load_forest_floor()
        game._process(0.016)
        await physics_frame
    var ground: Vector3 = _ground_at(target)
    if ground.is_finite():
        player.global_position = ground + Vector3.UP * 0.6
    else:
        player.global_position = target + Vector3.UP
    player.velocity = Vector3.ZERO
    game._process(0.016)
    await physics_frame


func _ground_at(at: Vector3) -> Vector3:
    var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
    for mask: int in [8, 1]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 300.0, at.z), Vector3(at.x, -100.0, at.z), mask)
        ray.exclude = [game.player.get_rid()]
        var hit: Dictionary = space.intersect_ray(ray)
        if not hit.is_empty():
            return hit["position"]
    return Vector3.INF


func _open_objective(id: String) -> Dictionary:
    var quests: QuestManager = game.quest_manager
    if quests.get_status(id) != QuestManager.ACTIVE:
        return {}
    var objectives: Array = quests.get_quest(id).get("objectives", [])
    for index: int in objectives.size():
        if quests.objective_progress(id, index) < int(objectives[index].get("count", 1)):
            return objectives[index]
    return {}


func _foes_for(objective: Dictionary, target: Vector3) -> Array[PrototypeEnemy]:
    var result: Array[PrototypeEnemy] = []
    var kind: String = str(objective.get("type", ""))
    if kind not in ["kill", "defeat_boss"]:
        return result
    var archetype: String = str(objective.get("archetype", ""))
    var boss: String = str(objective.get("target", "")) if kind == "defeat_boss" else ""
    for enemy: PrototypeEnemy in game.enemies:
        if not is_instance_valid(enemy) or enemy.dead or not enemy.is_inside_tree():
            continue
        if Vector2(enemy.global_position.x - target.x, enemy.global_position.z - target.z).length() > 12.0:
            continue
        if not archetype.is_empty() and enemy.archetype_id != archetype:
            continue
        if not boss.is_empty() and enemy.archetype_id != boss and enemy.rank != "boss":
            continue
        result.append(enemy)
    result.sort_custom(func(a: PrototypeEnemy, b: PrototypeEnemy) -> bool:
        return Vector2(a.global_position.x - target.x, a.global_position.z - target.z).length() < Vector2(b.global_position.x - target.x, b.global_position.z - target.z).length())
    return result


func _defeat(enemy: PrototypeEnemy) -> void:
    _level_check(enemy)
    game.player.global_position = enemy.global_position + Vector3(0.0, 0.5, 2.0)
    enemy.take_damage(enemy.maximum_health * 20.0, game.player.global_position)
    _quest_kills += 1
    for i: int in 4:
        await physics_frame
    _pick_up_drops()


## Người chơi kém cấp quá xa: cộng EXP như thể đi cày quái thường ở cấp đó, ghi lại số quái.
func _level_check(enemy: PrototypeEnemy) -> void:
    var stats: CharacterStats = game.char_stats
    var want: int = enemy.enemy_level - LEVEL_GAP
    if stats.level >= want:
        return
    var per_kill: int = maxi(1, enemy.experience_for(stats.level)) if enemy.rank == "normal" else 0
    if per_kill <= 1:
        per_kill = maxi(1, _normal_exp_near(enemy))
    var from: int = stats.level
    var kills: int = _grind_to(want, per_kill)
    print("[story]   cày: Lv %d → %d trước %s Lv%d (~%d quái thường)" % [from, stats.level,
        enemy.archetype_id, enemy.enemy_level, kills])


## Cộng EXP từng "con quái" tới cấp mong muốn; gặp mốc cảnh giới thì đột phá. Trả về số quái.
func _grind_to(want: int, per_kill: int) -> int:
    var stats: CharacterStats = game.char_stats
    var kills: int = 0
    while stats.level < want and kills < 200000:
        _handle_realm()
        var before: int = stats.total_exp_earned
        stats.add_exp(per_kill)
        kills += 1
        if stats.total_exp_earned == before:
            break
    var chapter: int = int(game.quest_manager.get_quest(_current).get("chapter", 0))
    grind_kills[chapter] = int(grind_kills.get(chapter, 0)) + kills
    return kills


## Chạm mốc cảnh giới: nếu thiếu vật phẩm thì ước tính số quái phải hạ (tỉ lệ rơi khi đang kẹt mốc 15%),
## rồi đột phá như khi bấm "Thăng hạng" và thắng thử thách.
func _handle_realm() -> void:
    var stats: CharacterStats = game.char_stats
    if stats.level < stats.realm_cap() or stats.level >= CharacterStats.MAX_LEVEL:
        return
    var item: String = stats.breakthrough_item()
    var missing: int = stats.breakthrough_cost() - stats.count_of(item)
    if missing > 0:
        var kills: int = int(ceil(missing / 0.15))
        var chapter: int = int(game.quest_manager.get_quest(_current).get("chapter", 0))
        token_kills[chapter] = int(token_kills.get(chapter, 0)) + kills
        stats.add_item(ItemDB.get_item(item), missing)
        print("[story]   mốc Lv %d: thiếu %d %s → ~%d quái để rơi" % [stats.level, missing, item, kills])
    if not stats.breakthrough():
        _issue("Không đột phá được ở Lv %d" % stats.level)
    else:
        print("[story]   đột phá → %s" % ProgressionSystem.realm_name(stats.realm_index))


func _normal_exp_near(enemy: PrototypeEnemy) -> int:
    for other: PrototypeEnemy in game.enemies:
        if is_instance_valid(other) and other.rank == "normal" and other != enemy:
            return other.experience_for(game.char_stats.level)
    return 100


func _pick_up_drops() -> void:
    game._update_loot_pickup()


## Xoay từng gương bằng chính lời nhắc "Xoay gương" (như người chơi dò theo tia sáng) tới khi khớp.
func _solve_mirrors() -> void:
    var peak: Node = game.r4_root
    var solution: Array = peak.MIRROR_SOLUTION
    var presses: int = 0
    for entry: Dictionary in game.npcs:
        if str(entry.get("prompt", "")) != "Xoay gương":
            continue
        var index: int = (peak._mirror_nodes as Array).find(entry["node"])
        while index >= 0 and int(peak.mirror_states[index]) != int(solution[index]) and presses < 40 and not peak.mirror_solved:
            entry["action"].call()
            presses += 1
            await process_frame
    for i: int in 10:
        await process_frame
    print("[story]   xoay gương %d lần · giải=%s" % [presses, peak.mirror_solved])


# --- Hầm ngục ------------------------------------------------------------------------------

func _run_instance() -> void:
    var dungeon: InstanceDungeon = game.instance_dungeon
    var builder: Node3D = dungeon.builder
    var player: PrototypePlayer = game.player
    for room: String in dungeon._order:
        var center: Vector3 = builder.rooms[room].global_position
        player.global_position = center + (Vector3(0, 1, 7.0) if room == "boss" else Vector3.UP)
        player.velocity = Vector3.ZERO
        dungeon.update(0.1)
        await physics_frame
        if room == "puzzle":
            var element: String = player.combat_element()
            for index: int in builder.puzzle_order:
                var torch: Node3D = builder.torches[index]
                player.element_strike.emit(torch.global_position + Vector3(0, 1, 1), Vector3.FORWARD, 3.0, false, element)
        if room.begins_with("combat") or room == "boss":
            for wave: int in 4:
                var foes: Array = game.enemies.filter(func(e: PrototypeEnemy) -> bool:
                    return is_instance_valid(e) and not e.dead and (e.has_meta("instance_enemy") or e.has_meta("instance_boss")))
                if foes.is_empty():
                    break
                for foe: PrototypeEnemy in foes:
                    _level_check(foe)
                    foe.take_damage(foe.maximum_health * 20.0, player.global_position)
                    _quest_kills += 1
                for frame: int in 3:
                    await physics_frame
        if room == "reward":
            dungeon._claim_chest()
    if dungeon.active():
        dungeon.leave()
    for i: int in 4:
        await physics_frame


func _run_lighthouse() -> void:
    var Route: GDScript = load("res://tools/dungeon_test_route.gd")
    Route.clear_guards(game)
    Route.enter_large_room(game)
    Route.clear_guards(game)
    Route.enter_boss_room(game)
    for enemy: PrototypeEnemy in game.enemies.duplicate():
        if is_instance_valid(enemy) and enemy.rank == "boss" and not enemy.dead:
            _level_check(enemy)
            enemy.take_damage(enemy.maximum_health * 20.0, game.player.global_position)
    for i: int in 4:
        await physics_frame
    if game.in_dungeon:
        game._leave_dungeon()
    await physics_frame


# --- Tiện ích -------------------------------------------------------------------------------

func _accept_dialogue() -> void:
    for i: int in 4:
        if game.dialogue_overlay == null or not is_instance_valid(game.dialogue_overlay):
            return
        game.dialogue_overlay._accept()


func _confirm_popup() -> void:
    for popup: Node in game.popup_layer.find_children("*", "ModalPopup", true, false):
        for button: Button in popup.find_children("*", "Button", true, false):
            if button.text == "Vào hầm" or button.text.begins_with("Đồng ý") or button.text == "Xác nhận":
                button.pressed.emit()
                for i: int in 3:
                    await physics_frame
                return
    # Cổng hầm báo thiếu cấp: cày tới cấp yêu cầu rồi thử lại.
    var key: String = _gate_key_near()
    if not key.is_empty() and not game.instance_dungeon.active():
        var need: int = int(game.instance_dungeon.defs[key]["level"]) - 10
        var stats: CharacterStats = game.char_stats
        if stats.level < need:
            var kills: int = _grind_to(need, maxi(1, _normal_exp_near(null)))
            print("[story]   cày để mở hầm %s (cần Lv %d): ~%d quái thường" % [key, need, kills])


func _gate_key_near() -> String:
    var dungeon: InstanceDungeon = game.instance_dungeon
    for key: String in dungeon.defs:
        var at: Vector3 = dungeon.gate_position(key)
        if at.is_finite() and at.distance_to(game.player.global_position) < 8.0:
            return key
    return ""


func _first_active() -> String:
    for id: String in game.quest_manager.active_quests():
        if str(game.quest_manager.get_quest(id).get("type", "")) == "main":
            return id
    return ""


func _signature(id: String) -> String:
    var quests: QuestManager = game.quest_manager
    var parts: PackedStringArray = [quests.tracked_id, quests.get_status(id), str(game.char_stats.level)]
    var objectives: Array = quests.get_quest(id).get("objectives", [])
    for index: int in objectives.size():
        parts.append(str(quests.objective_progress(id, index)))
    parts.append(str(game.instance_dungeon != null and game.instance_dungeon.active()))
    parts.append(str(game.in_dungeon))
    return "|".join(parts)


func _describe(id: String) -> String:
    var objective: Dictionary = _open_objective(id)
    game._update_npcs(0.0)
    var npc: Dictionary = game._current_npc
    var near: String = "không có" if npc.is_empty() else "%s (%s, %.1fm)" % [str(npc.get("prompt", "")),
        str(npc.get("npc_name", "")), (npc["node"] as Node3D).global_position.distance_to(game.player.global_position)]
    return "trạng thái=%s mục tiêu=%s đích=%s người chơi=%s lời nhắc gần nhất=%s" % [
        game.quest_manager.get_status(id), JSON.stringify(objective), str(game._quest_target().snapped(Vector3.ONE * 0.1)),
        str(game.player.global_position.snapped(Vector3.ONE * 0.1)), near]


func _issue(text: String) -> void:
    issues.append(text)
    printerr("[story] " + text)


func _close_quest_log() -> void:
    if _current.is_empty():
        return
    quest_log.append("[story]   %-18s · %3d bước · %3d quái · xong ở Lv %d" % [_current, _quest_steps, _quest_kills, game.char_stats.level])
