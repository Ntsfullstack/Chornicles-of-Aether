extends SceneTree
## Wave C QA: Hành Trình Mùa — nút HUD + chấm đỏ, dải phần thưởng, tab nhiệm vụ, thông báo stub Cao Cấp.
## Chạy cửa sổ (không headless): godot --path . --resolution 1600x900 --script res://tools/_shot_waveC_season.gd -- <thư mục> [--lang=en]
## Không chạm save thật (SaveSystem.enabled=false, đường dẫn tạm).

const GameScene := preload("res://prototype/prototype_main.tscn")
const SeasonPass := preload("res://prototype/net/season_pass.gd")
const SeasonPassPopup := preload("res://prototype/ui/season_pass_popup.gd")


func _initialize() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("waveC-season-%d.json" % OS.get_process_id())
    _run.call_deferred()


func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(path)
    print("[shot] ", path)


func _prefix() -> String:
    for arg: String in OS.get_cmdline_user_args():
        if arg == "--lang=en":
            return "en_"
    return "vi_"


func _close_popups(game: Node) -> void:
    for child: Node in game.popup_layer.get_children():
        game.popup_layer.remove_child(child)
        child.free()
    paused = false


func _run() -> void:
    _extra_i18n()
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    var size: Vector2i = DisplayServer.window_get_size()
    var pfx: String = _prefix() + "%dx%d_" % [size.x, size.y]
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await create_timer(0.8).timeout
    var s: RefCounted = game.season_pass
    var stats: CharacterStats = game.char_stats
    stats.level = 20
    stats.invalidate_derived()
    # Mùa đang chơi dở: cấp 12, đã nhận 1–5, một số nhiệm vụ có tiến độ.
    s.xp = SeasonPass.total_xp_for(12) + 90
    for lv: int in range(1, 6):
        s.claimed_free.append(lv)
    s.daily_ids.assign(["d_fish_3", "d_bounty_2", "d_login"])
    s.weekly_ids.assign(["w_rift_4", "w_kill_250", "w_fish_15", "w_daily_12", "w_boss_6"])
    s.daily_progress = {"d_fish_3": 2, "d_login": 1}
    s.weekly_progress = {"w_rift_4": 1, "w_kill_250": 143, "w_fish_15": 6, "w_daily_12": 4, "w_boss_6": 6}
    game._season_refresh()
    await create_timer(0.3).timeout
    await _shot(out.path_join(pfx + "season_hud.png"))
    game._season_open()
    await create_timer(0.6).timeout
    await _shot(out.path_join(pfx + "season_track.png"))
    _close_popups(game)
    SeasonPassPopup.open(game, s, Callable(), SeasonPassPopup.TAB_MISSIONS)
    await create_timer(0.6).timeout
    await _shot(out.path_join(pfx + "season_missions.png"))
    _close_popups(game)
    var popup: ModalPopup = SeasonPassPopup.open(game, s, Callable())
    await create_timer(0.4).timeout
    var b: Button = popup.find_child("UnlockPremium", true, false)
    if b != null:
        b.pressed.emit()
    await create_timer(0.5).timeout
    await _shot(out.path_join(pfx + "season_premium_stub.png"))
    _close_popups(game)
    game.queue_free()
    await process_frame
    quit()


## QA: --i18n-extra=<thư mục chứa <lang>.json> → gộp thêm bản dịch chưa merge (chỉ để chụp ảnh).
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
