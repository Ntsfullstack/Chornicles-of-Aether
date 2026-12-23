extends SceneTree
## Wave A QA: Character Select screen with "Thử chiêu" button + mid-animation VFX for mage, ranger, barbarian.

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveA-select-%d.json" % OS.get_process_id())
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)

func _prefix() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lang=en":
			return "en_"
	return ""

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = _prefix()

	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(0.2).timeout
	entry.splash_active = false
	entry._show_character_select()
	await create_timer(0.8).timeout

	var select := entry.layer.get_child(0) as CharacterSelect
	if select == null:
		push_error("CharacterSelect not found")
		quit(1)
		return

	# Idle shot (default rogue) showing "Thử chiêu" button under 3D pedestal
	await _shot(out.path_join(pfx + "select_idle.png"))

	# Mage: 2-step (Spellcasting -> Shoot/cast at 0.35)
	select._select("mage")
	await create_timer(0.35).timeout
	select.try_button.pressed.emit()
	await _wait_showcase_step(select.preview, "mage")
	await _shot(out.path_join(pfx + "select_try_mage.png"))

	# Ranger: 2-step (Bow_Draw -> Bow_Release/arrow at 0.15)
	select._select("ranger")
	await create_timer(0.35).timeout
	select.try_button.pressed.emit()
	await _wait_showcase_step(select.preview, "ranger")
	await _shot(out.path_join(pfx + "select_try_ranger.png"))

	# Barbarian: 1-step (2H_Attack_Chop/slam at 0.5)
	select._select("barbarian")
	await create_timer(0.35).timeout
	select.try_button.pressed.emit()
	await _wait_showcase_step(select.preview, "barbarian")
	await _shot(out.path_join(pfx + "select_try_barbarian.png"))

	entry.queue_free()
	await process_frame
	quit()

func _wait_showcase_step(preview: CharacterPreview, class_id: String) -> void:
	var ap: AnimationPlayer = preview.character.animation_player if preview.character != null else null
	if ap == null:
		await create_timer(0.5).timeout
		return
	var first_anim: String = ap.current_animation
	var first_len: float = ap.get_animation(first_anim).length if not first_anim.is_empty() and ap.has_animation(first_anim) else 0.7
	if class_id == "barbarian":
		# 1-step: FX fires at 0.5 * len; capture right after impact FX spawns
		await create_timer(first_len * 0.55).timeout
	else:
		# 2-step (mage/ranger): wait for step 0 to transition into step 1, then hit peak VFX
		var waited: float = 0.0
		while waited < first_len + 0.5:
			await process_frame
			waited += get_root().get_process_delta_time()
			if ap.current_animation != first_anim and not ap.current_animation.is_empty():
				break
		var second_anim: String = ap.current_animation
		var second_len: float = ap.get_animation(second_anim).length if not second_anim.is_empty() and ap.has_animation(second_anim) else 0.6
		var frac: float = 0.40 if class_id == "mage" else 0.22
		await create_timer(second_len * frac).timeout

## QA: --i18n-extra=<thư mục chứa <lang>.json> → gộp thêm bản dịch chưa merge vào data/i18n (chỉ để chụp ảnh).
func _extra_i18n() -> void:
	var dir := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--i18n-extra="):
			dir = arg.trim_prefix("--i18n-extra=")
	var code: String = Loc.current()
	if dir.is_empty() or code == "vi" or Loc._active == null:
		return
	var base: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/%s.json" % code))
	var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(code + ".json")))
	if base is Dictionary and extra is Dictionary:
		(base as Dictionary).merge(extra, true)
		Loc._active.load_messages(base)
		print("[i18n-extra] merged ", (extra as Dictionary).size(), " keys from ", dir)
