extends SceneTree
## Smoke test: nạp từng scene, chạy vài frame, chạy hết kịch bản các chương.
##   godot --headless --path . --script res://tools/smoke_test.gd

const SCENES := ["res://scenes/title/title_screen.tscn", "res://scenes/home/home_screen.tscn",
	"res://scenes/chapter/chapter_select.tscn", "res://scenes/story/story_scene.tscn"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for path in SCENES:
		var packed: PackedScene = load(path)
		var inst := packed.instantiate()
		root.add_child(inst)
		for i in 10:
			await process_frame
		print("[smoke] OK ", path)
		inst.queue_free()
		await process_frame

	# Chạy toàn bộ chương 1 & 2, chọn lựa chọn đầu tiên ở mỗi ngã rẽ
	for ch in ["ch01", "ch02"]:
		root.get_node("/root/Router").params = {"chapter": ch}
		var s: Node = load("res://scenes/story/story_scene.tscn").instantiate()
		root.add_child(s)
		s.busy = false
		s._step()
		var guard := 0
		while not s.busy and guard < 500:
			guard += 1
			if s.waiting_choice:
				s.choices_box.get_child(0).pressed.emit()
			else:
				s._complete_line()
				s._step()
			await process_frame
		print("[smoke] story %s finished after %d steps, lines=%d" % [ch, guard, s.history.size()])
		s.queue_free()
		await process_frame
	print("[smoke] save: ", root.get_node("/root/GameState").data.story)
	quit()
