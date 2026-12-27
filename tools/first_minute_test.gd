extends SceneTree
## Phút đầu của người chơi mới, bấm NÚT THẬT trên màn hình (không gọi thẳng hàm): nút Đánh phải làm hai con sói mở màn
## mất máu và chết, bị cắn thì nút Bình HP phải hồi máu và trừ đúng một bình. Chạy cho mọi lớp có trong bản.
##   godot --headless --path . --script res://tools/first_minute_test.gd [-- --release=1.0]

const GameScene := preload("res://prototype/prototype_main.tscn")
const Release := preload("res://prototype/rpg/release_gate.gd")

var _failed: int = 0
var _game: Node


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _run() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("first-minute-%d.json" % OS.get_process_id())
	root.size = Vector2i(1920, 1080)
	for id: String in CharacterDB.ORDER:
		if Release.character(id):
			await _play(id)
	print("FIRST_MINUTE_%s failed=%d (%s)" % ["PASS" if _failed == 0 else "FAIL", _failed, Release.version()])
	quit(int(_failed > 0))


func _play(id: String) -> void:
	print("[%s]" % id)
	SaveSystem.wipe()
	var game: Node = GameScene.instantiate()
	_game = game
	game.start_fresh = true
	game.selected_character_id = id
	root.add_child(game)
	for i: int in 12:
		await physics_frame
	var player: PrototypePlayer = game.player
	_expect(player.stats != null and player.stats == game.char_stats and game.char_stats.character_id == id, "nhân vật có chỉ số")
	_expect(game.popup_layer.get_child_count() == 0 and game.hud_root.visible, "không có cửa sổ nào che nút lúc mở màn")
	var wolves: Array = game.ftue.opening_enemies.duplicate()
	_expect(wolves.size() == 2, "có hai con sói")
	var start_hp: float = player.health
	var seconds: float = 0.0
	var hurt_at: float = -1.0
	while seconds < 45.0 and not game.ftue.opening_enemies.is_empty():
		var target: Node3D = game.ftue.opening_enemies[0]
		var offset: Vector3 = target.global_position - player.global_position
		offset.y = 0.0
		player.set_move_input(Vector2(offset.x, offset.z).normalized() if offset.length() > 1.8 else Vector2.ZERO)
		await _tap("attack", 3)
		for i: int in 6:
			await physics_frame
		seconds += 9.0 / 60.0
		if hurt_at < 0.0 and wolves.any(func(w: Variant) -> bool: return not is_instance_valid(w) or w.health < w.maximum_health):
			hurt_at = seconds
	player.set_move_input(Vector2.ZERO)
	_expect(hurt_at >= 0.0, "nút Đánh làm sói mất máu (sau %.1f giây)" % hurt_at)
	_expect(game.ftue.opening_enemies.is_empty(), "hạ cả hai con sau %.1f giây" % seconds)
	print("       máu còn %d/%d" % [player.health, start_hp])
	if player.health > player.max_health - 40.0:
		player.health = player.max_health * 0.5
	var before: float = player.health
	var bottle: ItemData = game.char_stats.quick_item("health")
	var count: int = game.char_stats.count_of(bottle.id)
	_expect(count > 0, "có sẵn %d bình HP" % count)
	await _tap("potion_health", 3)
	await physics_frame
	_expect(player.health > before, "nút Bình HP hồi máu: %d → %d" % [before, player.health])
	_expect(game.char_stats.count_of(bottle.id) == count - 1, "trừ đúng một bình")
	game.queue_free()
	for i: int in 3:
		await process_frame


## Chạm vào giữa nút như người chơi: nếu có thứ khác che nút, cú chạm sẽ không tới.
func _tap(button_name: String, hold_frames: int) -> void:
	var button: Control = _game.action_buttons[button_name]
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_transform_with_canvas() * (button.size * 0.5)
	event.global_position = event.position
	event.pressed = true
	root.push_input(event, true)
	for i: int in hold_frames:
		await physics_frame
	var up: InputEventMouseButton = event.duplicate()
	up.pressed = false
	root.push_input(up, true)

