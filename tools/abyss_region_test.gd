extends SceneTree
## R11 Vực Thẳm: địa hình/điểm đặt, bãi quái, cả Chương 11 (khe nứt → Oren → ba ngọn đèn → Bóng Của Eira → Bóng Của Bạn →
## Nyx → cửa về nhà → Eira), khóa theo nhiệm vụ, hầm, rương + lưu/tải, chạy tự động tới mọi điểm lớn.

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const L = preload("res://prototype/world/regions/r11_layout.gd")
const Late = preload("res://prototype/world/late_layouts.gd")
const Release = preload("res://prototype/rpg/release_gate.gd")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("abyss-%d.json" % OS.get_process_id())
	var game: Main = GameScene.instantiate()
	root.add_child(game)
	game.ensure_all_regions_built()
	for i: int in 3:
		await process_frame
	_check_terrain(game)
	_check_spawns(game)
	await _play_chapter(game)
	await _check_dungeon(game)
	_check_chest_save(game)
	await _walk_everywhere(game)
	print("[abyss] %s · địa hình, quái, chương 11, khe nứt, đèn, boss, hầm, rương, lưu" % ("PASS" if _failures == 0 else "FAIL"))
	quit(0 if _failures == 0 else 1)


func _play_chapter(game: Main) -> void:
	var quests: QuestManager = game.quest_manager
	game.char_stats.level = 100
	quests.player_level = 100
	var done: Dictionary = {}
	for id: String in quests.definitions:
		if int(quests.get_quest(id).get("chapter", 0)) < 11:
			done[id] = QuestManager.REWARDED
	quests.from_dict({"states": done, "current_chapter": 10})
	_expect(game.late.story_chapter() == 0, "story stays quiet until the player arrives")
	if quests.get_status("ch11_opening") != QuestManager.ACTIVE:
		_talk(game, "glass_caravan")
	_expect(quests.get_status("ch11_opening") == QuestManager.ACTIVE and game.late.reachable(L.ID), "old save that finished chapter 10 gets chapter 11 (is %s)" % quests.get_status("ch11_opening"))
	game.late.sync_travel_points()
	_expect(game.late.roots["r10_glass"].has_node("Travel_" + L.ID), "the rift opens in the desert")
	_expect(game._route_links().any(func(link: Array) -> bool: return link[2] == game.late.maps[L.ID]), "route arrow knows the rift")
	game.player.global_position = game.world_data.poi_position("glass_rift") + Vector3.UP
	game._late_travel(L.ID)
	await _frames(90)
	_expect(Late.region_at(game.player.global_position) == L.ID, "the rift leads to the Abyss")
	quests.record_reach("abyss_landing")
	_talk(game, "abyss_keeper")
	_talk(game, "abyss_keeper")
	_expect(quests.tracked_id == "ch11_shades" and game.late.story_chapter() == 11, "Oren starts the vigil (tracked %s)" % quests.tracked_id)
	quests.record_kill("abyss_hound", [], 4)
	quests.record_kill("abyss_shade", [], 2)
	_talk(game, "abyss_keeper")
	_expect(quests.tracked_id == "ch11_lanterns", "vigil leads to the lanterns (tracked %s)" % quests.tracked_id)
	var guide: Vector3 = game._quest_target()
	_expect(guide.is_finite() and L.SWITCHES["ids"].any(func(id: String) -> bool: return guide.distance_to(game.world_data.poi_position(id)) < 1.0), "arrow points at a lantern")
	for id: String in L.SWITCHES["ids"]:
		game.player.global_position = game.world_data.poi_position(id) + Vector3(2.0, 1.0, 0.0)
		game._touch_late_switch(id)
	_expect(game.late.switches_done(L.ID) == 3 and quests.objective_progress("ch11_lanterns", 0) == 1, "three lanterns solve the puzzle")
	_talk(game, "abyss_eira")
	_talk(game, "abyss_eira")
	_expect(quests.tracked_id == "ch11_self", "Eira's reflection sends the player to the forest (tracked %s)" % quests.tracked_id)
	_expect(not _zone_open(game, "abyss_boss_spawn"), "Nyx is dormant before her quest")
	quests.record_reach("abyss_forest")
	quests.record_kill("abyss_self", [], 1)
	_talk(game, "abyss_eira")
	_expect(quests.tracked_id == "ch11_boss" and _zone_open(game, "abyss_boss_spawn"), "Nyx waits for her quest (tracked %s)" % quests.tracked_id)
	var gate: Node3D = game.late.roots[L.ID].get_node("HomeGate")
	_expect(not gate.visible, "the door home is closed before the fight")
	quests.record_reach("abyss_tower")
	_fight_boss(game)
	_expect(not _zone_open(game, "abyss_boss_spawn"), "Nyx does not come back to fight")
	_talk(game, "abyss_eira")
	_expect(gate.visible and game.npcs.any(func(npc: Dictionary) -> bool: return npc["node"] == gate), "the door home opens after the fight")
	_expect(game.late.roots[L.ID].has_node("NyxAtPeace"), "Nyx keeps watch by the lit lamp")
	_expect(quests.tracked_id == "ch11_epilogue", "Eira's reflection sends the player home (tracked %s)" % quests.tracked_id)
	_expect(game.story_flag("nyx", "") in ["sorry", "guard"], "the answer to Nyx is remembered")
	# Cửa về nhà: thẳng tới Làng Lam Vụ, gặp Eira thật.
	game.player.global_position = gate.global_position + Vector3(1.5, 1.0, 1.5)
	game._late_travel("r0_village")
	await _frames(90)
	_expect(game.player.global_position.distance_to(game.world_data.poi_position("npc_eira")) < 8.0, "the door leads home (at %s)" % game.player.global_position)
	game._talk_to_quest_npc("Eira", func() -> void: pass)
	if game.dialogue_overlay != null:
		game.dialogue_overlay._accept()
		game.dialogue_overlay = null
	_expect(quests.get_status("ch11_epilogue") == QuestManager.REWARDED, "chapter 11 closes (is %s)" % quests.get_status("ch11_epilogue"))
	_expect(game.late.story_chapter() == 0, "finale again after the chapter")
	# Khe nứt đưa trở lên Sa Mạc.
	game.player.global_position = L_landing(game)
	game._late_travel("r10_glass")
	await _frames(90)
	_expect(Late.region_at(game.player.global_position) == "r10_glass", "the rift leads back up")


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func L_landing(game: Main) -> Vector3:
	return game.world_data.poi_position("abyss_landing") + Vector3.UP


func _zone_open(game: Main, id: String) -> bool:
	for zone: Dictionary in game.spawn_zones:
		if zone["id"] == id:
			game.player.global_position = game._spawn_at(zone) + Vector3.UP
			game._load_forest_floor()
			return game._overworld_spawn_eligible(zone, game._spawn_at(zone), false)
	_expect(false, "zone %s exists" % id)
	return false


func _check_terrain(game: Main) -> void:
	for poi: Dictionary in game.world_data.region_pois(L.ID):
		var at := Vector2(float(poi.pos[0]), float(poi.pos[2]))
		_expect(L.walkable(at), "%s on dry ground" % poi.id)
		if str(poi.get("type")) != "spawn_zone":
			_expect(absf(game.world_data.poi_position(str(poi.id)).y - L.height(at)) < 0.3, "%s y follows terrain" % poi.id)
	for line: Array in [L.PATH] + L.BRANCHES:
		for i: int in range(1, line.size()):
			var a := Vector2(line[i - 1].x, line[i - 1].z)
			var b := Vector2(line[i].x, line[i].z)
			for k: int in 10:
				var p: Vector2 = a.lerp(b, k / 10.0)
				var q: Vector2 = a.lerp(b, (k + 1) / 10.0)
				_expect(absf(L.height(q) - L.height(p)) / maxf(0.01, p.distance_to(q)) < 0.9, "trail too steep near %s" % p)
	_expect(ResourceLoader.exists("res://assets/ui/map/r11_abyss_map_base.png"), "map base exists")
	_expect(FileAccess.file_exists("res://world/regions/r11_abyss/chunks/chunk_5_4.res"), "chunks baked")
	for id: String in game.world_data.region_ids():
		if id != L.ID:
			var b: Array = game.world_data.regions[id]["bounds"] if "regions" in game.world_data and game.world_data.regions is Dictionary else []
			if b.size() == 4:
				_expect(not L.BOUNDS.intersects(Rect2(b[0], b[1], b[2], b[3])), "no overlap with " + id)


func _check_spawns(game: Main) -> void:
	var zones: Array[Dictionary] = game.world_data.pois_of_type(L.ID, "spawn_zone")
	_expect(zones.size() == 8, "8 spawn zones (got %d)" % zones.size())
	var kinds: Dictionary = {}
	for zone: Dictionary in zones:
		_expect(zone.enemy_table.size() == int(zone.max_alive), "%s table matches max_alive" % zone.id)
		for id: String in zone.enemy_table:
			kinds[id] = true
			_expect(ResourceLoader.exists(str(EnemyDB.get_def(id).get("asset", ""))), "%s has a scene" % id)
			_expect(ResourceLoader.exists("res://assets/ui/bestiary/%s.png" % id), "%s has a portrait" % id)
	_expect(kinds.size() == 7, "7 archetypes (got %d)" % kinds.size())


func _check_dungeon(game: Main) -> void:
	var dungeon: InstanceDungeon = game.instance_dungeon
	dungeon.enter("memory_vault")
	for i: int in 5:
		await physics_frame
	_expect(dungeon.active() and dungeon.active_key == "memory_vault", "can enter the Memory Vault")
	dungeon.leave()
	for i: int in 3:
		await physics_frame
	_expect(not dungeon.active(), "can leave the Memory Vault")


func _check_chest_save(game: Main) -> void:
	var id := "abyss_chest_01"
	var chest: TreasureChest = game.late.roots[L.ID].chests[id]
	game.player.global_position = chest.global_position + Vector3(1, 0.5, 1)
	game.char_stats.add_item(ItemDB.get_item("key_basic"))
	game._claim_late_chest(id)
	_expect(chest.opened and game._swamp_claims.has(id), "chest opens with a key")
	game._use_late_shrine("abyss_shrine_1")
	var at: Vector3 = game.world_data.poi_position("abyss_shrine_1")
	_expect(game.player.respawn_point.distance_to(at) < 4.0, "respawn at the Abyss shrine")
	# Lưu rồi mở lại: đứng trong Vực Thẳm, rương/đèn/bản đồ còn nguyên.
	game.player.global_position = at + Vector3(3.0, 1.0, 0.0)
	game.char_stats.player_name = "Abyss"
	SaveSystem.enabled = true
	game._save_game()
	var saved: Dictionary = SaveSystem.load_data()
	_expect((saved.get("map_exploration", {}) as Dictionary).has(L.ID), "map exploration saved")
	var again: Main = GameScene.instantiate()
	root.add_child(again)
	_expect(Late.region_at(again.player.global_position) == L.ID, "reload stands in the Abyss (at %s)" % again.player.global_position)
	again.ensure_all_regions_built()
	_expect(again.late.roots[L.ID].chests[id].opened and again.late.roots[L.ID].lit_count() == 3, "reload keeps chest and lanterns")
	SaveSystem.enabled = false
	again.free()


## Đi bộ thật (không dịch chuyển) dọc các đường mòn: không kẹt vật cản, không rơi.
func _walk_everywhere(game: Main) -> void:
	game.char_stats.level = 100
	Engine.time_scale = 6.0
	for enemy: Node in game.enemies:
		enemy.set_physics_process(false)
	for line: Array in [L.PATH] + L.BRANCHES:
		var start: Vector3 = line[0]
		game.player.global_position = Vector3(start.x, L.height(Vector2(start.x, start.z)) + 0.6, start.z)
		game.player.velocity = Vector3.ZERO
		game._load_forest_floor()
		for i: int in range(1, line.size()):
			var goal := Vector2(line[i].x, line[i].z)
			if goal.distance_to(L.TOWER) < 1.0:
				goal = L.TOWER + Vector2(-6, 2)
			var ok: bool = false
			for frame: int in 900:
				await physics_frame
				var here := Vector2(game.player.global_position.x, game.player.global_position.z)
				if here.distance_to(goal) < 2.0:
					ok = true
					break
				game.player.set_move_input((goal - here).normalized())
			_expect(ok, "walks to %s (stopped at %s)" % [goal, game.player.global_position])
			if not ok:
				break
		_expect(game.player.global_position.y > L.height(Vector2(game.player.global_position.x, game.player.global_position.z)) - 1.0, "stays above ground")
	game.player.set_move_input(Vector2.ZERO)
	Engine.time_scale = 1.0


func _talk(game: Main, id: String) -> void:
	var npc_name: String = str(game.world_data.poi(id).get("name", ""))
	for npc: Dictionary in game.npcs:
		if npc.get("npc_name") == npc_name:
			var action: Callable = npc["action"]
			action.call()
			if game.dialogue_overlay != null:
				game.dialogue_overlay.choose(0)  # chỉ có tác dụng ở lượt có lựa chọn
				game.dialogue_overlay._accept()
				game.dialogue_overlay = null
				return
			break
	_expect(false, "expected a quest dialogue with %s (tracked %s)" % [npc_name, game.quest_manager.tracked_id])


func _fight_boss(game: Main) -> void:
	_zone_open(game, "abyss_boss_spawn")
	game._sync_overworld_spawns()
	var boss: PrototypeEnemy = null
	for enemy: PrototypeEnemy in game.enemies:
		if enemy.archetype_id == "abyss_nyx" and not enemy.dead:
			boss = enemy
	_expect(boss != null, "Nyx spawns")
	if boss != null:
		boss.take_damage(boss.maximum_health * 2.0, game.player.global_position)
	_expect(game.quest_manager.get_status("ch11_boss") == QuestManager.COMPLETED, "her death completes the quest")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("[abyss] FAIL · " + message)
