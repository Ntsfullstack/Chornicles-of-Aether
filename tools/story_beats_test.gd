extends SceneTree
## Story B1: dialogue_beats nhiều lượt (thứ tự, đổi chân dung, lựa chọn), lựa chọn lưu/đọc lại, Lyra có mặt
## đúng vùng theo chương, cảnh bóng Nyx Ch1/5/8/9, tương thích quest chỉ có dialogue_start/complete,
## cờ aether_rift_unlocked bật sau Chương 9.
##   godot --headless --path . --script res://tools/story_beats_test.gd

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const DialogueOverlay = preload("res://prototype/dialogue_overlay.gd")

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-story-beats-%d.json" % OS.get_process_id())
    SaveSystem.wipe()
    await _overlay_unit()
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần Lyra ở mọi vùng
    for i: int in 5:
        await process_frame
    _check_data(game)
    _check_lyra_regions(game)
    await _check_nyx_cues(game)
    _check_legacy_dialogue(game)
    await _check_lyra_talk(game)
    game = await _check_choice_and_save(game)
    await _check_finale(game)
    game.queue_free()
    await process_frame
    SaveSystem.enabled = false
    SaveSystem.wipe()
    print("[story_beats] %s · %d lỗi" % ["PASS" if _failures == 0 else "FAIL", _failures])
    quit(0 if _failures == 0 else 1)


# --- Khung hội thoại: lượt, chân dung, lựa chọn, nhảy id, lượt có điều kiện -------------------------------

func _overlay_unit() -> void:
    var overlay: DialogueOverlay = DialogueOverlay.new()
    root.add_child(overlay)
    await process_frame
    overlay.start("Eira", "Trang gốc của nhiệm vụ", "Tiếp tục")
    var flags: Dictionary = {}
    var picks: Array = []
    var finished: Array[bool] = [false]
    overlay.choice_made.connect(func(flag: String, value: Variant) -> void: picks.append([flag, value]))
    overlay.beats_finished.connect(func() -> void: finished[0] = true)
    var beats: Array = [
        {"speaker": "Eira", "text": "A"},
        {"speaker": "Lyra", "text": "B"},
        {"speaker": "", "text": "C"},
        {"speaker": "Nyx", "text": "D", "choices": [
            {"text": "x", "tag": "Nhân từ", "set_flag": "choice_test", "value": "mercy", "next": "m"},
            {"text": "y", "tag": "Cương quyết", "set_flag": "choice_test", "value": "resolve", "next": "r"}]},
        {"speaker": "Lyra", "text": "M", "id": "m", "next": "end"},
        {"speaker": "Lyra", "text": "R", "id": "r"},
        {"speaker": "Eira", "text": "E", "id": "end"},
        {"speaker": "Lyra", "text": "IFM", "if_flag": "choice_test", "if_value": "mercy"},
        {"speaker": "Lyra", "text": "IFR", "if_flag": "choice_test", "if_value": "resolve"},
    ]
    _expect(overlay.play_beats(beats, flags), "play_beats starts")
    _expect(overlay.beat_index == 0 and not overlay.choices.visible and overlay.beat_row.visible, "Beat row replaces quest buttons")
    _expect(overlay.portrait_keys["left"] == "Eira" and not overlay.right_frame.visible, "First beat keeps the NPC portrait on the left")
    overlay.advance()
    _expect(overlay.right_frame.visible and overlay.portrait_keys["right"] == "Lyra" and overlay.current_side == "right",
        "Second speaker gets the right portrait")
    _expect(overlay.portrait_frame.modulate != Color.WHITE and overlay.right_frame.modulate == Color.WHITE, "Active side is highlighted")
    overlay.advance()
    _expect(not overlay.name_plate.visible, "Narration hides the name plate")
    overlay.advance()
    _expect(overlay.portrait_keys["right"] == "Nyx", "Right portrait switches Lyra → Nyx")
    _expect(overlay.next_button == null and overlay.beat_row.get_child_count() == 2, "Choice beat shows two choices")
    overlay.advance()
    _expect(overlay.beat_index == 3, "Advance waits for a choice")
    overlay.choose(0)
    _expect(str(flags.get("choice_test", "")) == "mercy" and picks == [["choice_test", "mercy"]], "Choice writes the flag")
    overlay.advance()  # M → nhảy tới "end"
    overlay.advance()  # E → IFM (IFR bị bỏ qua)
    overlay.advance()
    var speakers: Array[String] = []
    var texts: Array[String] = []
    for line: String in overlay.beat_log:
        var parts: PackedStringArray = line.split("|")
        speakers.append(parts[0])
        texts.append(parts[2])
    _expect(texts == ["A", "B", "C", "D", "M", "E", "IFM"], "Beats play in order with jumps/conditions: %s" % [texts])
    _expect(speakers == ["Eira", "Lyra", "", "Nyx", "Lyra", "Eira", "Lyra"], "Speakers in order: %s" % [speakers])
    _expect(finished[0] and overlay.beat_index == -1 and overlay.choices.visible and overlay.full_text == "Trang gốc của nhiệm vụ",
        "After the beats the original quest page returns")
    var accepted: Array[bool] = [false]
    overlay.accepted.connect(func() -> void: accepted[0] = true)
    overlay._accept()
    _expect(accepted[0], "Accept still works after beats")
    # Tương thích ngược: start() không có lượt → y như cũ.
    var legacy: DialogueOverlay = DialogueOverlay.new()
    root.add_child(legacy)
    await process_frame
    legacy.start("Hagan", "Chữ cũ", "Nhận nhiệm vụ")
    _expect(legacy.choices.visible and not legacy.beat_row.visible and legacy.accept.text == "Nhận nhiệm vụ"
        and legacy.beat_index == -1, "Overlay without beats is unchanged")
    _expect(not legacy.play_beats([{"speaker": "Lyra", "text": "x", "if_flag": "nope", "if_value": "1"}], {}),
        "No eligible beat keeps the legacy page")
    _expect(legacy.choices.visible, "Legacy buttons still visible")
    legacy._accept()
    # Không có trang gốc: hết lượt thì tự đóng.
    var solo: DialogueOverlay = DialogueOverlay.new()
    root.add_child(solo)
    await process_frame
    solo.start("Lyra", "", "Đóng")
    var closed: Array[bool] = [false]
    solo.accepted.connect(func() -> void: closed[0] = true)
    solo.play_beats([{"speaker": "Lyra", "text": "Một câu"}], {})
    solo.advance()
    _expect(closed[0] and solo.is_queued_for_deletion(), "Story-only conversation closes after the last beat")
    for i: int in 3:
        await process_frame


# --- Dữ liệu -----------------------------------------------------------------------------------------------

func _check_data(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    var with_beats: int = 0
    for id: String in quests.definitions:
        var block: Variant = quests.get_quest(id).get("dialogue_beats", {})
        if block is Dictionary and not (block as Dictionary).is_empty():
            with_beats += 1
            for key: String in block:
                _expect(key.begins_with("start") or key.begins_with("complete"), "%s: beat key %s" % [id, key])
                for beat: Variant in block[key]:
                    _expect(beat is Dictionary and (beat as Dictionary).has("text"), "%s: beat has text" % id)
    _expect(with_beats >= 12, "Story beats woven into %d quests" % with_beats)
    for cue_id: String in ["ch1", "ch5", "ch8", "ch9"]:
        _expect((game._story_data()["nyx"] as Dictionary).has(cue_id), "Nyx cue data " + cue_id)
    _expect(float(game._story_data()["nyx"]["ch1"]["duration"]) == 12.0, "Chapter 1 Nyx cue lasts 12 s")
    var lyra: Dictionary = game._story_data()["lyra"]
    for chapter: int in range(1, 10):
        _expect(lyra.has(str(chapter)), "Lyra companion talk for chapter %d" % chapter)


# --- Lyra ở đúng vùng ----------------------------------------------------------------------------------------

func _check_lyra_regions(game: Main) -> void:
    var roots: Dictionary = {"r0_village": game.village_root, "r2_coast": game._r2_root, "r3_swamp": game._r3_root,
        "r4_peak": game._r4_root, "r5_isles": game._r5_root, "r6_temple": game._r6_root, "r7_highland": game._r7_root,
        "r8_mushroom": game._r8_root, "r9_snowfield": game._r9_root}
    var by_region: Dictionary = {}
    for node: Node in game.get_tree().get_nodes_in_group("story_lyra"):
        by_region[str(node.get_meta("story_region", ""))] = node
    for region: String in roots:
        var lyra: Node3D = by_region.get(region)
        _expect(lyra != null, "Lyra placed in " + region)
        if lyra == null:
            continue
        _expect(roots[region] != null and (roots[region] as Node).is_ancestor_of(lyra), "Lyra belongs to the %s builder" % region)
        var entry_found: bool = false
        var anchor_d: float = INF
        for entry: Dictionary in game.npcs:
            var node: Node3D = entry.get("node") as Node3D
            if node == lyra:
                entry_found = str(entry.get("npc_name", "")) == "Lyra"
                continue
            if not is_instance_valid(node) or str(entry.get("npc_name", "")).is_empty():
                continue
            if not (roots[region] as Node).is_ancestor_of(node):
                continue
            var d: float = Vector2(node.global_position.x - lyra.global_position.x, node.global_position.z - lyra.global_position.z).length()
            if str(entry.get("npc_name", "")) == str(lyra.get_meta("story_anchor", "")):
                anchor_d = d
            _expect(d >= 4.0, "Lyra in %s keeps clear of %s (%.1f m)" % [region, entry.get("npc_name"), d])
        _expect(entry_found, "Lyra is an interactable npc entry in " + region)
        _expect(anchor_d < 12.0, "Lyra in %s stands near %s (%.1f m)" % [region, lyra.get_meta("story_anchor", ""), anchor_d])
    # Hiện theo chương.
    var quests: QuestManager = game.quest_manager
    var saved_states: Dictionary = quests.states.duplicate()
    var saved_chapter: int = quests.current_chapter
    quests.states["ch0_awakening"] = QuestManager.REWARDED
    quests.states["ch1_boss"] = QuestManager.ACTIVE
    quests.states["ch7_epilogue"] = QuestManager.LOCKED
    var chapter_region: Dictionary = game.STORY_REGION_CHAPTER
    for region: String in chapter_region:
        quests.current_chapter = int(chapter_region[region])
        game._story_sync_companions()
        var shown: Array[String] = []
        for key: String in by_region:
            if (by_region[key] as Node3D).visible:
                shown.append(key)
        _expect(shown == [region], "Chapter %d shows Lyra only in %s (got %s)" % [quests.current_chapter, region, shown])
    quests.current_chapter = 1
    quests.states["ch1_boss"] = QuestManager.REWARDED
    game._story_sync_companions()
    _expect(not (by_region["r0_village"] as Node3D).visible and (by_region["r2_coast"] as Node3D).visible,
        "After the Lighthouse Vault Lyra has gone ahead to the coast")
    quests.states["ch7_epilogue"] = QuestManager.REWARDED
    quests.current_chapter = 9
    game._story_sync_companions()
    _expect((by_region["r0_village"] as Node3D).visible and not (by_region["r7_highland"] as Node3D).visible,
        "After the finale Lyra stays in the village")
    quests.states = saved_states
    quests.current_chapter = saved_chapter
    game._story_sync_companions()


# --- Cảnh bóng Nyx -----------------------------------------------------------------------------------------

func _check_nyx_cues(game: Main) -> void:
    game.story_cue_time_scale = 0.25
    for cue_id: String in ["ch1", "ch5", "ch8", "ch9"]:
        var cue: Node3D = game._story_play_nyx_cue(cue_id, true)
        _expect(cue != null and cue.get_node_or_null("NyxShadow") != null, "Nyx cue %s spawns the shadow" % cue_id)
        if cue == null:
            continue
        _expect(cue.get_node_or_null("NyxSubtitles") != null, "Nyx cue %s has subtitles" % cue_id)
        if cue_id == "ch1":
            _expect(cue.get_node_or_null("StarCore") != null, "Chapter 1: Nyx takes the star-shard core")
        await create_timer(0.5).timeout
        var line: Label = (cue.get_node_or_null("NyxSubtitles/Panel").find_child("Line", true, false) as Label) if is_instance_valid(cue) else null
        _expect(line != null and not line.text.is_empty(), "Nyx cue %s shows a line" % cue_id)
        await create_timer(float(cue.get_meta("duration")) + 0.4).timeout
        _expect(not is_instance_valid(cue), "Nyx cue %s cleans itself up" % cue_id)
    # Kích hoạt thật: hạ boss Đỉnh Tinh Tú (ch4_summit hoàn thành) → cảnh Ch5, một lần.
    game.story_state["cues"].erase("ch5")
    game._story_on_quest_completed("ch4_summit")
    await process_frame
    await process_frame
    _expect(is_instance_valid(game._story_active_cue) and str(game._story_active_cue.get_meta("cue_id", "")) == "ch5",
        "Completing the summit boss plays the chapter 5 Nyx cue")
    _expect(game._story_play_nyx_cue("ch5") == null, "A Nyx cue only plays once")
    if is_instance_valid(game._story_active_cue):
        game._story_active_cue.queue_free()
    game.story_cue_time_scale = 1.0
    await process_frame


# --- Tương thích: nhiệm vụ chỉ có dialogue_start/complete --------------------------------------------------

func _check_legacy_dialogue(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    var definition: Dictionary = quests.get_quest("ch2_navy")
    _expect(not definition.has("dialogue_beats"), "ch2_navy is a legacy quest")
    quests.states["ch2_navy"] = QuestManager.ACTIVE
    quests.progress["ch2_navy"] = []
    game._talk_to_quest_npc("Đội trưởng Varric")
    var overlay: Node = game.dialogue_overlay
    _expect(overlay != null, "Legacy quest opens a dialogue")
    if overlay == null:
        return
    _expect(not overlay.is_playing_beats() and overlay.choices.visible, "Legacy dialogue shows the single page")
    _expect(overlay.full_text == "\n\n".join(PackedStringArray(definition["dialogue_start"])), "Legacy page text unchanged")
    overlay._accept()
    _expect(quests.get_status("ch2_navy") == QuestManager.REWARDED, "Legacy accept still completes the talk quest")


# --- Nói chuyện với Lyra -----------------------------------------------------------------------------------

func _check_lyra_talk(game: Main) -> void:
    game.quest_manager.current_chapter = 3
    game._story_talk_lyra()
    var overlay: Node = game.dialogue_overlay
    _expect(overlay != null and overlay.is_playing_beats(), "Talking to Lyra plays companion beats")
    if overlay != null:
        overlay.advance()
    await process_frame
    _expect(game.dialogue_overlay == null, "Lyra's companion talk closes itself")
    _expect(bool(game.story_state["seen"].get("lyra:3", false)), "Lyra talk marked as seen")


# --- Lựa chọn lưu & đọc lại ---------------------------------------------------------------------------------

func _check_choice_and_save(game: Main) -> Main:
    var quests: QuestManager = game.quest_manager
    quests.states["chs_king"] = QuestManager.COMPLETED
    game._talk_to_quest_npc("Bà Lão Sigrid")
    var overlay: Node = game.dialogue_overlay
    _expect(overlay != null and overlay.is_playing_beats(), "Sigrid's turn-in plays story beats")
    if overlay != null:
        _expect(str(overlay.beat_log[0]).begins_with("Bà Lão Sigrid|left|"), "Quest NPC speaks first on the left")
        for i: int in 6:
            if overlay.beat_index >= 0 and overlay.beats[overlay.beat_index].has("choices"):
                break
            overlay.advance()
        _expect(overlay.beat_index >= 0 and overlay.beats[overlay.beat_index].has("choices"), "Reached the Mercy/Resolve choice")
        overlay.choose(0)
        _expect(str(game.story_flag("choice_ch6", "")) == "mercy", "Mercy choice stored in story flags")
        for i: int in 6:
            if not overlay.is_playing_beats():
                break
            overlay.advance()
        _expect(not overlay.is_playing_beats() and bool(game.story_state["seen"].get("chs_king:complete", false)),
            "Beats finished and marked seen")
        overlay._accept()
    _expect(quests.get_status("chs_king") == QuestManager.REWARDED, "Quest reward still granted after the beats")
    # Lần sau không phát lại lượt đã xem.
    quests.states["chs_king"] = QuestManager.COMPLETED
    game._talk_to_quest_npc("Bà Lão Sigrid")
    if game.dialogue_overlay != null:
        _expect(not game.dialogue_overlay.is_playing_beats(), "Seen beats do not replay")
        game.dialogue_overlay._close()
    quests.states["chs_king"] = QuestManager.REWARDED
    game.story_state["flags"]["choice_ch7"] = "mercy"
    SaveSystem.enabled = true
    game._save_game()
    var saved: Dictionary = SaveSystem.load_data()
    _expect(saved.get("story", {}) is Dictionary and str(saved["story"].get("flags", {}).get("choice_ch6", "")) == "mercy",
        "Save file has the story key")
    game.queue_free()
    await process_frame
    var reloaded: Main = GameScene.instantiate()
    root.add_child(reloaded)
    for i: int in 3:
        await process_frame
    SaveSystem.enabled = false
    _expect(str(reloaded.story_flag("choice_ch6", "")) == "mercy" and str(reloaded.story_flag("choice_ch7", "")) == "mercy",
        "Choices survive save → load")
    _expect(bool(reloaded.story_state["seen"].get("chs_king:complete", false)), "Seen beats survive save → load")
    # Save cũ không có khoá story / khoá hỏng: mặc định an toàn.
    var backup: Dictionary = reloaded.story_state.duplicate(true)
    reloaded._story_load({})
    _expect((reloaded.story_state["flags"] as Dictionary).is_empty() or reloaded.story_state["flags"].keys() == ["aether_rift_unlocked"],
        "Old save without story key loads defaults")
    reloaded._story_load({"story": "hỏng"})
    _expect(reloaded.story_state["seen"] is Dictionary and reloaded.story_state["cues"] is Dictionary, "Broken story key falls back safely")
    reloaded.story_state = backup
    return reloaded


# --- Chương 9: kết 3 tuyến + cờ Rạn Nứt Aether ------------------------------------------------------------

func _check_finale(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    game.story_state["flags"]["choice_ch8"] = "mercy"
    game.story_state["flags"].erase("aether_rift_unlocked")
    _expect(not game.is_aether_rift_unlocked(), "Rift locked before chapter 9")
    var events: Array = []
    game.story_flag_changed.connect(func(flag: String, value: Variant) -> void: events.append([flag, value]))
    for id: String in quests.definitions:
        if str(quests.get_quest(id).get("type", "")) == "main" and id != "ch7_epilogue":
            quests.states[id] = QuestManager.REWARDED
    quests.states["ch7_epilogue"] = QuestManager.ACTIVE
    quests.progress["ch7_epilogue"] = []
    quests.current_chapter = 9
    game._talk_to_quest_npc("Người Giữ Lửa Brann")
    var overlay: Node = game.dialogue_overlay
    _expect(overlay != null and overlay.is_playing_beats(), "Brann's finale plays story beats")
    if overlay != null:
        for i: int in 8:
            if not overlay.is_playing_beats():
                break
            if overlay.beats[overlay.beat_index].has("choices"):
                overlay.choose(0)
            else:
                overlay.advance()
        var log: String = "\n".join(PackedStringArray(overlay.beat_log))
        _expect(log.contains("tha thứ cho cả những kẻ lạc lối"), "Mercy ending line plays")
        _expect(not log.contains("chưa từng lùi bước"), "Resolve ending line skipped")
        _expect(str(game.story_flag("ending", "")) == "stay_home", "Ending choice stored")
        overlay._accept()
    _expect(quests.get_status("ch7_epilogue") == QuestManager.REWARDED, "Chapter 9 closes")
    _expect(game.is_aether_rift_unlocked() and bool(game.story_flag("aether_rift_unlocked", false)), "aether_rift_unlocked set after chapter 9")
    _expect(events.has(["aether_rift_unlocked", true]), "story_flag_changed fired for the rift")
    var lines: Array[String] = game._story_ending_lines(["a", "b", "c", "z"] as Array[String])
    _expect(lines.size() == 4 and lines[0].begins_with("a\n") and lines[3] == "z", "Ending keeps line count, folds stay/path/rift in: %s" % [lines])
    _expect(lines[1].contains("tha thứ") and lines[2].contains("vết nứt Aether"), "Ending folds mercy + rift lines")
    game._check_achievements()
    _expect("story_path_mercy" in game.char_stats.achievements_done and "story_lighthouse_soul" in game.char_stats.achievements_done,
        "Story titles unlocked from the choices")
    _expect("Ngọn Đèn Nhân Từ" in Achievements.titles(game.char_stats), "Mercy title listed")
    _expect(not ("story_path_resolve" in game.char_stats.achievements_done), "Resolve title not granted")
    var ending: Node = game.hud_layer.find_child("StoryEndingOverlay", true, false)
    _expect(ending != null, "Finale cinematic plays")
    # Save cũ đã xong cốt truyện (không có khoá story) vẫn mở Rạn Nứt.
    game._story_load({})
    _expect(game.is_aether_rift_unlocked(), "Finished old saves unlock the rift")
    for i: int in 3:
        await process_frame


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[story_beats] FAIL · " + message)
    else:
        print("[story_beats] ok · " + message)
