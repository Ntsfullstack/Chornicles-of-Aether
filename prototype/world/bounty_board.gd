class_name BountyBoards
extends Node3D
## Bảng Ủy Thác theo phe ở mỗi vùng (data/world/bounties.json). Mỗi bảng luôn có 3 ủy thác:
## hạ N quái thường / hạ tinh anh / chinh phục hầm của vùng. Nộp ủy thác → vàng, EXP, danh vọng phe.
## Danh vọng 4 bậc (100/300/600/1000), mỗi bậc thưởng một lần. Ủy thác mới sinh theo hạt giống
## (vùng + số đã nộp) nên chơi lại không đổi kết quả. Trạng thái lưu trong CharacterStats.

const DATA_PATH := "res://data/world/bounties.json"
const SLOTS := 3
const TIERS: Array[int] = [100, 300, 600, 1000]
const TIER_NAMES: Array[String] = ["Người Lạ", "Quen Mặt", "Được Tin", "Thân Tín", "Anh Hùng"]
const TIER_REWARDS: Array[Dictionary] = [
    {"gold": 500, "items": ["martial_tome_fragment", "martial_tome_fragment"], "stars": 0},
    {"gold": 1500, "items": ["aether_shard", "aether_shard"], "stars": 0},
    {"gold": 4000, "items": ["aether_shard", "aether_shard", "aether_shard"], "stars": 1},
    {"gold": 9000, "items": ["aether_shard", "aether_shard", "aether_shard", "martial_tome_fragment"], "stars": 2},
]
const REP := {"kill": 25, "elite": 40, "dungeon": 60}

var game: Node
var defs: Dictionary = {}
var boards: Array[Dictionary] = []
var interactions: Array[Dictionary] = []
var _clock: float = 0.0


func build(host: Node) -> void:
    game = host
    name = "BountyBoards"
    host.add_child(self)
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not parsed is Dictionary:
        return
    defs = (parsed as Dictionary).get("factions", {})
    for region: String in defs.keys():
        if not preload("res://prototype/rpg/release_gate.gd").region(region):
            defs.erase(region)
            continue
        var data: Dictionary = defs[region]
        var at: Array = data["board"]
        var node := _board_mesh()
        node.name = "Board_" + region
        node.position = Vector3(float(at[0]), 0.0, float(at[1]))
        node.visible = false
        add_child(node)
        var label := Label3D.new()
        label.text = "Bảng Ủy Thác\n" + str(data["faction"])
        label.font_size = 40
        label.outline_size = 9
        label.pixel_size = 0.008
        label.position = Vector3(0, 3.0, 0)
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.visibility_range_end = 40.0
        node.add_child(label)
        boards.append({"region": region, "node": node, "snapped": false})
        interactions.append({"node": node, "prompt": "Bảng Ủy Thác", "action": open.bind(region)})


func _board_mesh() -> Node3D:
    var root := Node3D.new()
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color("#7A5636")
    var plank := StandardMaterial3D.new()
    plank.albedo_color = Color("#A27A4E")
    var paper := StandardMaterial3D.new()
    paper.albedo_color = Color("#F1E4C4")
    for x: float in [-0.95, 0.95]:
        var post := MeshInstance3D.new()
        var post_box := BoxMesh.new()
        post_box.size = Vector3(0.16, 2.3, 0.16)
        post.mesh = post_box
        post.material_override = wood
        post.position = Vector3(x, 1.15, 0)
        root.add_child(post)
    var board := MeshInstance3D.new()
    var board_box := BoxMesh.new()
    board_box.size = Vector3(2.1, 1.2, 0.1)
    board.mesh = board_box
    board.material_override = plank
    board.position = Vector3(0, 1.6, 0)
    root.add_child(board)
    for i: int in 3:
        var sheet := MeshInstance3D.new()
        var sheet_box := BoxMesh.new()
        sheet_box.size = Vector3(0.48, 0.62, 0.02)
        sheet.mesh = sheet_box
        sheet.material_override = paper
        sheet.position = Vector3(-0.62 + 0.62 * i, 1.6 + (0.05 if i == 1 else -0.03), 0.07)
        sheet.rotation.z = [0.06, -0.03, 0.08][i]
        root.add_child(sheet)
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.2, 2.3, 0.3)
    shape.shape = box
    shape.position.y = 1.15
    body.add_child(shape)
    root.add_child(body)
    return root


## Đặt bảng lên mặt đất khi người chơi lại gần (địa hình nạp theo vùng).
func _process(delta: float) -> void:
    _clock -= delta
    if _clock > 0.0 or game == null or game.player == null:
        return
    _clock = 0.5
    var player: PrototypePlayer = game.player
    for board: Dictionary in boards:
        if bool(board["snapped"]):
            continue
        var node: Node3D = board["node"]
        if Vector2(node.position.x - player.global_position.x, node.position.z - player.global_position.z).length() > 70.0:
            continue
        var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
        for mask: int in [8, 1]:
            var ray := PhysicsRayQueryParameters3D.create(Vector3(node.position.x, 400.0, node.position.z),
                Vector3(node.position.x, -200.0, node.position.z), mask)
            # Bỏ qua người chơi và chính khung va chạm của bảng (trước đây tia chạm nóc bảng → bảng lơ lửng 2,3 m).
            var skip: Array[RID] = [player.get_rid()]
            for own: Node in node.find_children("*", "CollisionObject3D", true, false):
                skip.append((own as CollisionObject3D).get_rid())
            ray.exclude = skip
            var hit: Dictionary = space.intersect_ray(ray)
            if not hit.is_empty():
                node.global_position = hit["position"]
                node.visible = true
                board["snapped"] = true
                break


# --- Ủy thác ------------------------------------------------------------------------------

func ensure_contracts(region: String) -> Array:
    var stats: CharacterStats = game.char_stats
    var list: Array = stats.contracts.get(region, [])
    while list.size() < SLOTS:
        list.append(_generate(region, int(stats.contracts_done.get(region, 0)) + list.size() * 7919 + _seed_bump(list)))
    stats.contracts[region] = list
    return list


func _seed_bump(list: Array) -> int:
    var bump: int = 0
    for contract: Variant in list:
        bump += int((contract as Dictionary).get("seed", 0)) % 97
    return bump


func _generate(region: String, seed_value: int) -> Dictionary:
    var data: Dictionary = defs[region]
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(region) + seed_value * 2654435761
    var level: int = int(data["level"])
    var roll: float = rng.randf()
    var kinds: Array[String] = ["kill", "kill", "elite"]
    if not str(data.get("dungeon", "")).is_empty():
        kinds.append("dungeon")
    var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
    var contract: Dictionary = {"kind": kind, "progress": 0, "seed": seed_value}
    match kind:
        "kill":
            var pool: Array = data["normals"]
            contract["target"] = str(pool[rng.randi_range(0, pool.size() - 1)])
            contract["count"] = rng.randi_range(8, 14)
        "elite":
            var elites: Array = data.get("elites", [])
            if elites.is_empty():
                contract["kind"] = "kill"
                var normals: Array = data["normals"]
                contract["target"] = str(normals[0])
                contract["count"] = 12
            else:
                contract["target"] = str(elites[rng.randi_range(0, elites.size() - 1)])
                contract["count"] = rng.randi_range(1, 2)
        "dungeon":
            contract["target"] = str(data["dungeon"])
            contract["count"] = 1
    var weight: float = {"kill": 1.0, "elite": 1.6, "dungeon": 2.4}[str(contract["kind"])]
    contract["gold"] = int(level * 28 * weight) + 60
    contract["exp"] = _contract_exp(data, contract, level)
    contract["rep"] = int(REP[str(contract["kind"])])
    return contract


## EXP ủy thác ≈ 40% EXP của số quái phải hạ (hầm ≈ 25 quái) để làm ủy thác chỉ tăng tốc
## lên cấp ~1,4× chứ không phá đường cong (trước đây tính theo % cấp: R7 nhanh gấp 8 lần).
const EXP_SHARE := 0.4


static func _contract_exp(data: Dictionary, contract: Dictionary, level: int) -> int:
    var kind: String = str(contract["kind"])
    var archetype: String = str(contract["target"]) if kind != "dungeon" else str((data["normals"] as Array)[0])
    var rank: String = "elite" if kind == "elite" else "normal"
    var base: int = roundi(float(EnemyDB.scaled_stats(archetype, level, rank)["exp"]))
    var per_kill: int = EnemyDB.exp_for(level, level, base, rank)
    var kills: int = 25 if kind == "dungeon" else int(contract["count"])
    return maxi(10, int(per_kill * kills * EXP_SHARE))


func describe(contract: Dictionary) -> String:
    var target: String = str(contract["target"])
    match str(contract["kind"]):
        "kill":
            return "Hạ %d %s" % [int(contract["count"]), str(EnemyDB.get_def(target).get("name", target))]
        "elite":
            return "Hạ %d tinh anh %s" % [int(contract["count"]), str(EnemyDB.get_def(target).get("name", target))]
        "dungeon":
            var dungeon: Dictionary = game.instance_dungeon.defs.get(target, {}) if game.instance_dungeon != null else {}
            return "Chinh phục %s" % str(dungeon.get("name", target))
    return target


## Ghi tiến độ khi hạ quái (gọi từ _on_enemy_defeated).
func on_kill(enemy: PrototypeEnemy) -> void:
    var stats: CharacterStats = game.char_stats
    var species: String = CharacterStats.bestiary_species(enemy.archetype_id)
    var changed: bool = false
    for region: String in stats.contracts:
        for contract: Variant in stats.contracts[region]:
            var c: Dictionary = contract
            if int(c["progress"]) >= int(c["count"]):
                continue
            var target: String = str(c["target"])
            if str(c["kind"]) == "kill" and (target == enemy.archetype_id or target == species):
                c["progress"] = int(c["progress"]) + 1
                changed = true
            elif str(c["kind"]) == "elite" and (target == enemy.archetype_id or target == species) and enemy.rank in ["elite", "champion", "boss"]:
                c["progress"] = int(c["progress"]) + 1
                changed = true
            if changed and int(c["progress"]) >= int(c["count"]):
                game._show_combat_text("Ủy thác hoàn thành · về Bảng Ủy Thác để nộp")
    if changed:
        stats.changed.emit()


func on_dungeon_clear(key: String) -> void:
    var stats: CharacterStats = game.char_stats
    for region: String in stats.contracts:
        for contract: Variant in stats.contracts[region]:
            var c: Dictionary = contract
            if str(c["kind"]) == "dungeon" and str(c["target"]) == key and int(c["progress"]) < int(c["count"]):
                c["progress"] = int(c["count"])
                game._show_combat_text("Ủy thác hoàn thành · về Bảng Ủy Thác để nộp")


func turn_in(region: String, index: int) -> bool:
    var stats: CharacterStats = game.char_stats
    var list: Array = ensure_contracts(region)
    if index < 0 or index >= list.size():
        return false
    var c: Dictionary = list[index]
    if int(c["progress"]) < int(c["count"]):
        return false
    list.remove_at(index)
    stats.gold += int(c["gold"])
    stats.add_exp(_contract_exp(defs[region], c, int(defs[region]["level"])))
    stats.contracts_done[region] = int(stats.contracts_done.get(region, 0)) + 1
    if game.has_method("_season_record"):
        game._season_record("bounty")  # Season pass C2
    var before: int = tier_of(int(stats.reputation.get(region, 0)))
    stats.reputation[region] = int(stats.reputation.get(region, 0)) + int(c["rep"])
    # Ủy Thác Ngày (Đợt A6): ủy thác thứ 3 trong ngày → danh vọng của 3 ủy thác được nhân đôi + 1 Điểm Sao.
    var daily_bonus: Dictionary = game._daily_on_contract_turned_in(region, int(c["rep"])) if game.has_method("_daily_on_contract_turned_in") else {}
    var bonus_rep: Dictionary = daily_bonus.get("bonus_rep", {})
    for other: String in bonus_rep:
        if other == region or not defs.has(other):
            continue
        var other_before: int = tier_of(int(stats.reputation.get(other, 0)))
        stats.reputation[other] = int(stats.reputation.get(other, 0)) + int(bonus_rep[other])
        for tier: int in range(other_before + 1, tier_of(int(stats.reputation[other])) + 1):
            _grant_tier(other, tier)
    stats.reputation[region] = int(stats.reputation[region]) + int(bonus_rep.get(region, 0))
    stats.star_points += int(daily_bonus.get("stars", 0))
    var after: int = tier_of(int(stats.reputation[region]))
    ensure_contracts(region)
    for tier: int in range(before + 1, after + 1):
        _grant_tier(region, tier)
    stats.changed.emit()
    game._show_combat_text("+%d vàng · +%d danh vọng %s" % [int(c["gold"]), int(c["rep"]), str(defs[region]["faction"])])
    if not daily_bonus.is_empty():
        game._show_progress_banner("Ủy Thác Ngày 3/3 · x2 Danh Vọng + 1 Điểm Sao")
    game._queue_save()
    return true


static func tier_of(rep: int) -> int:
    var tier: int = 0
    for need: int in TIERS:
        if rep >= need:
            tier += 1
    return tier


func _grant_tier(region: String, tier: int) -> void:
    var stats: CharacterStats = game.char_stats
    if int(stats.reputation_tiers_claimed.get(region, 0)) >= tier:
        return
    stats.reputation_tiers_claimed[region] = tier
    var reward: Dictionary = TIER_REWARDS[tier - 1]
    stats.gold += int(reward["gold"])
    for item_id: Variant in reward["items"]:
        stats.add_item(ItemDB.get_item(str(item_id)))
    stats.star_points += int(reward["stars"])
    game._show_progress_banner("%s · Danh vọng %s" % [str(defs[region]["faction"]), TIER_NAMES[tier]])


func total_done() -> int:
    var stats: CharacterStats = game.char_stats
    var total: int = 0
    for region: String in stats.contracts_done:
        total += int(stats.contracts_done[region])
    return total


func max_tier() -> int:
    var stats: CharacterStats = game.char_stats
    var best: int = 0
    for region: String in stats.reputation:
        best = maxi(best, tier_of(int(stats.reputation[region])))
    return best


# --- Giao diện ----------------------------------------------------------------------------

func open(region: String) -> void:
    if not defs.has(region):
        return
    var stats: CharacterStats = game.char_stats
    var list: Array = ensure_contracts(region)
    var data: Dictionary = defs[region]
    var rep: int = int(stats.reputation.get(region, 0))
    var tier: int = tier_of(rep)
    var popup := ModalPopup.open(game.popup_layer, "Bảng Ủy Thác · " + str(data["faction"]), 860)
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var next_text: String = " · bậc kế: %d" % TIERS[tier] if tier < TIERS.size() else " · bậc cao nhất"
    popup.body.add_child(game._make_label("Danh vọng: %d (%s)%s" % [rep, TIER_NAMES[tier], next_text]))
    if game.has_method("_daily_contract_status_text"):
        var daily_line: Label = game._make_label(game._daily_contract_status_text())
        daily_line.name = "DailyContracts"
        popup.body.add_child(daily_line)
    for index: int in list.size():
        var c: Dictionary = list[index]
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 16)
        var done: bool = int(c["progress"]) >= int(c["count"])
        var text: Label = game._make_label("%s  (%d/%d)\nThưởng: %d vàng · %d EXP · %d danh vọng" % [describe(c),
            mini(int(c["progress"]), int(c["count"])), int(c["count"]), int(c["gold"]), int(c["exp"]), int(c["rep"])])
        text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(text)
        var button := Button.new()
        button.text = "Nộp" if done else "Đang làm"
        button.disabled = not done
        button.custom_minimum_size = Vector2(150, 64)
        button.pressed.connect(func() -> void:
            if turn_in(region, index):
                popup.close()
                open(region))
        row.add_child(button)
        popup.body.add_child(row)
    popup.add_action("Đóng", Callable(), true)
