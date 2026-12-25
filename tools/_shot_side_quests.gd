extends SceneTree
## Ảnh khung nhiệm vụ trên HUD khi có nhiệm vụ phụ. Không đụng save thật.
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_side_quests.gd -- <thư mục> --lang=vi


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("shot-side-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	var qm: QuestManager = game.quest_manager
	for id: String in qm.definitions:
		if qm.get_quest(id).get("type") == "main":
			qm.states[id] = QuestManager.REWARDED if int(qm.get_quest(id).get("chapter", 1)) == 1 else QuestManager.LOCKED
	qm.states["ch2_opening"] = QuestManager.REWARDED
	qm.states["ch2_navy"] = QuestManager.REWARDED
	qm.states["ch2_tidepool"] = QuestManager.REWARDED
	qm.states["ch2_pirates"] = QuestManager.ACTIVE
	qm.tracked_id = "ch2_pirates"
	if game.ftue != null:
		game.ftue.apply_hud()
	for step: Array in [["0", []], ["1", ["side_forge_ore"]], ["5", ["side_coast_drowned", "side_coast_seawall", "side_coast_quarry", "side_forest_wolves"]]]:
		for id: String in step[1]:
			qm.states[id] = QuestManager.ACTIVE
		if step[0] == "5":
			qm.states["side_forest_wolves"] = QuestManager.COMPLETED
		await _shot(game, out, step[0])
	game._toggle_quest_panel()
	await _shot(game, out, "thu_gon")
	game._toggle_quest_panel()
	for id: String in ["side_forge_ore", "side_coast_drowned", "side_coast_seawall", "side_coast_quarry", "side_forest_wolves"]:
		qm.states[id] = QuestManager.REWARDED
	await _shot(game, out, "tra_het")
	quit()


func _shot(game: Node, out: String, name: String) -> void:
	game._update_progress_hud()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	print("[side] %s panel=%s" % [name, game.quest_panel.get_global_rect()])
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [Loc.current(), name]))
