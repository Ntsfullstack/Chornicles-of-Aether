extends SceneTree
## Đo khựng khi vào hầm có/không làm ấm shader (CẦN cửa sổ). WARM=1 để bật.
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _run() -> void:
    root.get_node("/root/Router")._busy = true
    if OS.get_environment("WARM") == "1":
        var w := ShaderWarmup.new()
        root.add_child(w)
        await w.finished
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.0).timeout
    var worst := 0.0
    var t0 := Time.get_ticks_usec()
    var last := t0
    s.quest_manager.from_dict({"rewarded": true})
    s._enter_dungeon()
    while Time.get_ticks_usec() - t0 < 2_000_000:
        await process_frame
        var now := Time.get_ticks_usec()
        worst = maxf(worst, float(now - last) / 1000.0)
        last = now
    # Tung chiêu lần đầu (VFX mới).
    s.player.energy = 999.0
    s.player.cooldowns.clear()
    var worst_skill := 0.0
    last = Time.get_ticks_usec()
    s.player.skill(0)
    for i in 60:
        await process_frame
        var now2 := Time.get_ticks_usec()
        worst_skill = maxf(worst_skill, float(now2 - last) / 1000.0)
        last = now2
    print("[warmup] WARM=", OS.get_environment("WARM"), " worst_frame_enter_ms=", snappedf(worst, 0.1), " worst_frame_first_skill_ms=", snappedf(worst_skill, 0.1))
    quit()
