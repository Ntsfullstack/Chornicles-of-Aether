extends SceneTree
## Chỉ dẫn người mới (prototype/ui/quest_guide.gd): thứ tự gợi ý, đúng nút, mũi tên không tắt ở cửa ra khỏi làng,
## nhắc khi đi lạc, bản lưu cũ không bị dạy lại.
##   Godot --headless --path . --script res://tools/quest_guide_test.gd

var _failed := 0
var game: Node
var guide: Node


func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _settle(seconds: float = 0.5) -> void:
	await create_timer(seconds).timeout


func _run() -> void:
	game = load("res://prototype/prototype_main.tscn").instantiate()
	game.start_fresh = true
	game.selected_character_id = "rogue"
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	await _settle()
	guide = game.ftue.guide
	_expect(guide != null, "ván mới có chỉ dẫn")
	game.player.max_health = 99999.0
	game.player.health = 99999.0
	_expect(guide.hint_id == "move" and guide._ring.visible, "bước 1: dạy di chuyển, vòng sáng ở cần điều khiển (%s)" % guide.hint_id)
	guide._start_at += Vector3(9, 0, 0)
	await _settle()
	_expect(guide.hint_id == "attack" and guide._hint_control("attack") == game.action_buttons["attack"], "bước 2: dạy đánh")
	guide._on_action("attack_1")
	await _settle()
	_expect(guide.hint_id == "skill", "bước 3: dạy dùng kỹ năng")
	for wolf: PrototypeEnemy in game.ftue.opening_enemies.duplicate():
		wolf.take_damage(999999.0, game.player.global_position)
	await _settle()
	_expect(guide.hint_id == "shard" and guide.target.is_finite(), "bước 4: chỉ tới mảnh Aether (%s)" % guide.hint_id)
	if is_instance_valid(game.ftue.shard_node):
		game.player.global_position = game.ftue.shard_node.global_position + Vector3.UP * 0.3
	await _settle(1.2)
	if game.dialogue_overlay != null:
		game.dialogue_overlay.queue_free()
		game.dialogue_overlay = null
		game._set_hud_visible(true)
	game._grant_quest_reward("ch0_awakening")
	await _settle()
	_expect(guide.hint_id == "eira" and guide._arrow.visible, "bước 5: mũi tên chỉ tới Eira (%s)" % guide.hint_id)
	game.player.global_position = guide.target + Vector3(1.0, 0.5, -1.5)
	await _settle()
	_expect(guide.hint_id == "talk", "bước 6: tới nơi thì chỉ nút Nói chuyện (%s)" % guide.hint_id)
	game.quest_manager.record_event("talk", "Eira")
	game._grant_quest_reward("ch1_intro")
	await _settle()
	_expect(guide.hint_id == "track" and guide._hint_control("track") == game.quest_panel, "bước 7: chỉ bảng nhiệm vụ")
	# Đứng ngay cửa ra khỏi làng: nhiệm vụ ở vùng khác, mũi tên phải còn.
	game.player.global_position = game.world_data.poi_position("forest_entrance") + Vector3.UP * 0.5
	await _settle()
	_expect(guide._arrow.visible, "mũi tên còn ở cửa ra khỏi làng")
	# Đi lạc: không tiến gần thêm trong 25 giây → nhắc một lần, chưa nhắc lại ngay.
	guide.stray_nudges = 0
	for i: int in ceili(30.0 / guide.TICK):
		guide._refresh_stray(guide.TICK)
	_expect(guide.stray_nudges == 1, "đi lạc 30 giây được nhắc đúng một lần (%d)" % guide.stray_nudges)
	# Trong đấu trường (Rạn Nứt, Tháp…) nhiệm vụ ở ngoài: không hiện "2000 m".
	game.char_stats.level = 95
	_expect(game.boss_rush.start(), "vào đấu trường")
	await _settle()
	_expect(not guide._arrow.visible and not guide._meters.visible, "trong đấu trường không chỉ mũi tên ra ngoài")
	game.boss_rush.leave()
	await _settle()
	_expect(guide._arrow.visible, "về làng thì mũi tên hiện lại")
	# Mọi nhiệm vụ chính đang theo dõi phải có điểm đến và gợi ý không lặp lại.
	_expect(game.char_stats.ftue_flag("hint_attack") and game.char_stats.ftue_flag("hint_talk"), "bước đã xong được ghi nhớ")
	game.char_stats.tutorial_stage = 99
	await _settle()
	_expect(guide.hint_id.is_empty() and not guide._bubble.visible and guide.target.is_finite(), "bản lưu cũ: không dạy lại, vẫn có mũi tên")
	print("quest_guide_test: %s" % ("PASS" if _failed == 0 else "FAIL (%d)" % _failed))
	quit(0 if _failed == 0 else 1)
