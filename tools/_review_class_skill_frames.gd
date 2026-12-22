extends SceneTree
## Chụp từng kỹ năng của một lớp trong Phòng Tập bằng camera thật của game (CẦN cửa sổ).
## Mỗi kỹ năng ra một ảnh lưới 2x3 (6 khung từ lúc bấm tới 1,6 s) — đúng thứ người chơi thấy.
##   godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- <thư_mục_ảnh> <lớp> [id1,id2,...]
const TIMES := [0.08, 0.25, 0.45, 0.7, 1.05, 1.6]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://class_skill_frames"
	var class_id: String = args[1] if args.size() > 1 else "rogue"
	var only: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out)
	SaveSystem.path = OS.get_temp_dir().path_join("fantasty-frames.json")
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	entry._finish_splash()
	entry._start_game(class_id, true, "", true)
	var game: Node = null
	while game == null or not bool(game.get("booted")):
		await process_frame
		game = entry.get_node_or_null("PrototypeMain")
	var t: TrainingGrounds = game.training
	var p: PrototypePlayer = game.player
	for e: PrototypeEnemy in t.roamers:
		game._remove_enemy(e)
	await create_timer(2.0).timeout
	var jobs: Array = []
	for school_value: Variant in MartialArtsDB.schools(class_id):
		var school: Dictionary = school_value
		for node_value: Variant in MartialArtsDB.active_nodes(class_id, str(school.id)):
			var node: Dictionary = node_value
			jobs.append({"id": str(node.id), "school": str(school.id), "ult": str(node.get("kind", "")) == "ultimate"})
	for id: String in game.char_stats.skill_slot_options() + game.char_stats.ultimate_skill_ids():
		if not MartialArtsDB.all_node_ids(class_id).has(id):
			jobs.append({"id": id, "school": "", "ult": id in game.char_stats.ultimate_skill_ids()})
	for job: Dictionary in jobs:
		if not only.is_empty() and not only.has(str(job.id)):
			continue
		var slot: String = "ultimate" if bool(job.ult) else "skill_one"
		if str(job.school).is_empty():
			t._equip_class_skill(str(job.id), slot)
		else:
			t._equip_martial(str(job.school), str(job.id), slot)
		var d: PrototypeEnemy = t.dummies[1]
		# REVIEW_SIDE=1: đứng cạnh bên hình nộm → hướng phía trước nằm ngang màn hình, thấy dáng con vật/đạn từ một bên.
		p.global_position = d.global_position + (Vector3(4.0, 0, 0) if OS.has_environment("REVIEW_SIDE") else Vector3(0, 0, 4.0))
		p.velocity = Vector3.ZERO
		p.look_at(Vector3(d.global_position.x, p.global_position.y, d.global_position.z))
		await create_timer(1.2).timeout
		p.skill_lock_time = 0.0
		p.attack_cooldown = 0.0
		var started: int = Time.get_ticks_msec()
		if slot == "ultimate":
			p.ultimate()
		else:
			p.skill(0)
		var frames: Array[Image] = []
		for at: float in TIMES:
			while Time.get_ticks_msec() - started < int(at * 1000.0):
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2)
			frames.append(img)
		var w: int = frames[0].get_width()
		var h: int = frames[0].get_height()
		var grid := Image.create(w * 3, h * 2, false, frames[0].get_format())
		for i: int in frames.size():
			grid.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
		grid.save_png("%s/%s.png" % [out, job.id])
		print("[frames] %s" % job.id)
		await create_timer(1.5).timeout
	SaveSystem.enabled = true
	quit(0)
