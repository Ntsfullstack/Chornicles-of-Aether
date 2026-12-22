extends SceneTree

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const Route: GDScript = preload("res://tools/dungeon_test_route.gd")
var game: Node3D
var failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("[treasure_loot] " + message)


func _boot() -> void:
    game = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)


func _place(at: Vector3) -> void:
    game.player.global_position = at + Vector3.UP * 0.65
    game.player.velocity = Vector3.ZERO
    game._update_npcs(0.0)


func _run() -> void:
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-treasure-%d.json" % OS.get_process_id())
    SaveSystem.enabled = false
    _boot()
    var stats: CharacterStats = game.char_stats
    var forest_chest: Node3D = game.foraging.nodes["forest_chest_01"]
    var at: Vector3 = forest_chest.global_position
    _place(at)
    stats.add_item(ItemDB.get_item("key_gold"))
    game._interact()
    _expect(not game.foraging.claims.has("forest_chest_01") and stats.count_of("key_gold") == 1, "forest chest accepted the wrong key")
    stats.add_item(ItemDB.get_item("key_basic"))
    game._fragment_rng.seed = 0
    game._interact()
    game._interact()
    _expect(game.foraging.claims.has("forest_chest_01") and stats.count_of("key_basic") == 0, "forest chest did not consume one key")
    var chest: TreasureChest = forest_chest.get_child(0) as TreasureChest
    await create_timer(0.62).timeout
    _expect(chest.opened and chest.hinge.rotation.x < -1.0, "hinge tween did not open")
    _expect(game._pending_treasure.size() == 4, "missing persistent chest rewards")
    var fragment_reward: Dictionary = game._pending_treasure.get("forest_chest_01_fragments", {})
    var fragment_id: String = str(fragment_reward.get("item", ""))
    _expect(fragment_id.begins_with("frag_") and int(fragment_reward.get("count", 0)) == 2,
        "forest chest did not queue a stack of two fragments")
    SaveSystem.enabled = true
    game._save_game()
    game.free()
    _boot()
    stats = game.char_stats
    _place(at)
    game._restore_treasure_near_player()
    game._update_loot_pickup()
    game._update_loot_pickup()
    _expect(game.foraging.claims.has("forest_chest_01") and stats.gold == 24 and stats.count_of("shard_wood") == 1 and stats.count_of("scroll_note") == 1, "save/load lost chest claim or its pending rewards")
    _expect(stats.count_of(fragment_id) == 2, "save/load lost the chest fragment stack")
    var coast_id: String = "coast_chest_03"
    _place(game.r2_root._claim_nodes[coast_id].global_position)
    game._claim_coast_poi(coast_id)
    _expect(not game._coast_claims.has(coast_id), "locked coast chest did not require a key")
    stats.add_item(ItemDB.get_item("key_basic"))
    game._claim_coast_poi(coast_id)
    _expect(game._coast_claims.has(coast_id) and stats.count_of("key_basic") == 0, "basic key did not open coast chest")
    stats.add_item(ItemDB.get_item("shard_wood"), 4)
    _expect(stats.combine_shards("wood") and stats.count_of("gem_wood") == 1 and stats.count_of("shard_wood") == 0, "gem recipe did not consume five shards")
    _expect(stats.imbue_weapon_element(stats.equipped.weapon, "wood") and stats.attack_element() == "wood" and stats.count_of("gem_wood") == 0, "imbue did not change weapon element")
    stats.add_item(ItemDB.get_item("ring_water"))
    var ring: Dictionary = stats.inventory.back()
    var maximum_mana: float = stats.derived().mana
    _expect(stats.equip(ring) == "ring" and stats.derived().mana > maximum_mana and is_equal_approx(stats.elemental_bonus("water", true), 0.18), "ring did not change equipped stats")
    game._use_item(ItemDB.get_item("scroll_map"))
    _expect(game.r1_map.landmarks.any(func(marker: Dictionary) -> bool: return marker.kind == &"treasure") and game.r2_map.landmarks.any(func(marker: Dictionary) -> bool: return marker.kind == &"treasure"), "map did not reveal both cache locations")
    var previous_points: int = stats.skill_points
    game._use_item(ItemDB.get_item("scroll_skill"))
    game._use_item(ItemDB.get_item("scroll_note"))
    _expect(stats.skill_points == previous_points + 1 and game.foraging.notes.has("scroll_note"), "scroll did not update skills or journal")
    game._save_game()
    game.free()
    _boot()
    stats = game.char_stats
    _expect(stats.equipped.ring.item.id == "ring_water" and stats.attack_element() == "wood" and game.foraging.map_read and game.foraging.notes.has("scroll_note"), "ring, imbue, map or note did not persist")

    SaveSystem.enabled = false
    game.quest_manager.from_dict({"rewarded": true})
    game._enter_dungeon()
    Route.clear_guards(game)
    Route.enter_large_room(game)
    Route.clear_guards(game)
    var at_chest: Vector3 = game.dungeon_root.chest.global_position + Vector3.RIGHT * 1.4
    _place(at_chest)
    stats.consume("key_gold", stats.count_of("key_gold"))
    game._claim_dungeon_reward()
    _expect(not game.dungeon_reward_claimed, "rare chest accepted skeleton key")
    stats.add_item(ItemDB.get_item("key_gold"))
    game._claim_dungeon_reward()
    _expect(game.dungeon_reward_claimed and stats.count_of("key_gold") == 0 and stats.count_of("sword_ancient") == 1, "rare chest did not preserve legacy sword reward")
    stats.consume("key_skeleton", 1)
    stats.add_item(ItemDB.get_item("key_basic"))
    _place(game.dungeon_root.boss_gate_position())
    game._update_dungeon_room()
    _expect(not game.dungeon_root.gate_open("reward"), "boss door accepted bronze key")
    stats.add_item(ItemDB.get_item("key_skeleton"))
    game._update_dungeon_room()
    _expect(game.dungeon_root.gate_open("reward") and game._boss_gate_unlocked and stats.count_of("key_skeleton") == 0, "skeleton key did not unlock boss door")

    var count_before: int = game.loot_nodes.size()
    for i: int in 40:
        game._spawn_coin_drop(Vector3(i, 0, 15), 3)
    _expect(game.loot_nodes.size() == 30 and count_before < 30, "loot cap failed")
    game._update_loot_pickup(61.0)
    _expect(game.loot_nodes.is_empty(), "drops did not expire")
    game.free()
    SaveSystem.wipe()
    print("[treasure_loot] chest, keys, loot pickup, save, gems, ring, scrolls, cap. failures=%d" % failures)
    quit(1 if failures else 0)
