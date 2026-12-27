extends SceneTree
## Sổ Tay Quái Vật (bậc, sát thương, biến thể về loài gốc, bậc 3 thưởng điểm sao), Bảng Ủy Thác
## (3 ủy thác, tiến độ khi hạ quái/chinh phục hầm, nộp → vàng/danh vọng, bậc danh vọng thưởng),
## Thành Tựu (đạt → thưởng một lần), tab Sổ Tay/Thành Tựu và bảng mở không lỗi, lưu/tải.

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var stats: CharacterStats = game.char_stats
    var player: PrototypePlayer = game.player
    # --- Sổ Tay ---
    _expect(CharacterStats.bestiary_species("coast_raider_axe") == "bandit_axe", "variant counts toward its base species")
    var tier: int = 0
    for i: int in 10:
        tier = maxi(tier, stats.record_bestiary_kill("bone_grunt"))
    _expect(tier == 1 and stats.bestiary_tier("bone_grunt") == 1, "10 kills reach tier 1")
    _expect(is_equal_approx(stats.bestiary_damage("bone_grunt"), 0.02), "tier 1 gives +2% damage")
    var grunt := PrototypeEnemy.new()
    grunt.configure_archetype("bone_grunt", 5)
    _expect(is_equal_approx(player._passive_vs(grunt, false), 1.02), "player damage applies the bestiary bonus")
    var stars_before: int = stats.star_points
    for i: int in 140:
        stats.record_bestiary_kill("bone_grunt")
    _expect(stats.bestiary_tier("bone_grunt") == 3 and stats.star_points == stars_before + 1, "tier 3 gives one star point")
    _expect(stats.record_bestiary_kill("swamp_root_mother") == 1, "a boss reaches tier 1 on the first kill")
    # --- Bảng Ủy Thác ---
    var boards: BountyBoards = game.bounty_boards
    _expect(boards.defs.size() == 11, "eleven faction boards")
    var list: Array = boards.ensure_contracts("r2_coast")
    _expect(list.size() == 3, "a board offers three contracts")
    var first: Dictionary = list[0]
    var gold_before: int = stats.gold
    var done_before: int = boards.total_done()
    _complete(game, boards, first)
    _expect(int(first["progress"]) >= int(first["count"]), "progress reaches the target (%s)" % boards.describe(first))
    _expect(boards.turn_in("r2_coast", 0), "completed contract can be turned in")
    _expect(stats.gold > gold_before and boards.total_done() == done_before + 1, "turn-in pays gold and counts")
    _expect(boards.ensure_contracts("r2_coast").size() == 3, "a new contract replaces the finished one")
    var rep_tier_before: int = int(stats.reputation_tiers_claimed.get("r2_coast", 0))
    for round: int in 8:
        var contract: Dictionary = boards.ensure_contracts("r2_coast")[0]
        _complete(game, boards, contract)
        boards.turn_in("r2_coast", 0)
    _expect(int(stats.reputation.get("r2_coast", 0)) >= 100, "reputation grows")
    _expect(int(stats.reputation_tiers_claimed.get("r2_coast", 0)) > rep_tier_before, "reputation tier reward granted")
    boards.open("r2_coast")
    await process_frame
    # --- Thành Tựu ---
    stats.level = 12
    var gold_mid: int = stats.gold
    game._check_achievements()
    _expect("level_10" in stats.achievements_done, "level achievement unlocks")
    _expect("contracts_5" in stats.achievements_done, "contract achievement unlocks")
    _expect(stats.gold > gold_mid, "achievement reward paid")
    var gold_after: int = stats.gold
    game._check_achievements()
    _expect(stats.gold == gold_after, "achievement reward paid only once")
    # --- Lưu/tải ---
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    _expect(int(restored.bestiary_kills.get("bone_grunt", 0)) == 150, "bestiary saved")
    _expect("level_10" in restored.achievements_done, "achievements saved")
    _expect(int(restored.reputation.get("r2_coast", 0)) == int(stats.reputation.get("r2_coast", 0)), "reputation saved")
    _expect((restored.contracts.get("r2_coast", []) as Array).size() == 3, "open contracts saved")
    # --- Giao diện ---
    var menu: Node = CharacterMenu.open(game.popup_layer, stats, Callable(), 7, Callable())
    await process_frame
    menu._switch(8)
    await process_frame
    _expect(is_instance_valid(menu), "journal tabs open")
    print("[journal] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _complete(game: Node3D, boards: BountyBoards, contract: Dictionary) -> void:
    match str(contract["kind"]):
        "dungeon":
            boards.on_dungeon_clear(str(contract["target"]))
        _:
            for i: int in int(contract["count"]):
                var enemy := PrototypeEnemy.new()
                enemy.configure_archetype(str(contract["target"]), 20, "elite" if str(contract["kind"]) == "elite" else "")
                boards.on_kill(enemy)
                enemy.free()


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[journal] " + message)
