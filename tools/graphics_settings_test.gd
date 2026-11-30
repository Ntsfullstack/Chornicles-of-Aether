extends SceneTree
## Headless: tuỳ chọn đồ hoạ Thấp/Vừa/Cao đổi mật độ cây cỏ + thân cây va chạm của R1.
##   godot --headless --path . --script res://tools/graphics_settings_test.gd

var failed: bool = false

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[graphics] " + message)

func _count(game: Node) -> Vector2i:
    var instances := 0
    for mm: MultiMeshInstance3D in game.r1_root.find_children("*", "MultiMeshInstance3D", true, false):
        if mm.get_parent().name.begins_with("Vegetation_"):
            instances += mm.multimesh.instance_count
    var trunks := 0
    for chunk: Node3D in game.r1_root.streamer.active_chunks.values():
        var body := chunk.get_node_or_null("Trunks")
        if body != null:
            trunks += body.get_child_count()
    return Vector2i(instances, trunks)

func _run() -> void:
    _expect(GraphicsSettings.tier_for_index(0) == 0 and GraphicsSettings.tier_for_index(1) == 1 and GraphicsSettings.tier_for_index(3) == 2, "bậc mật độ sai")
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(0.5).timeout
    game.player.global_position = game.world_data.poi_position("meteor_crater") + Vector3.UP
    for i in 30:
        await process_frame
    var counts: Dictionary = {}
    for level: String in ["high", "medium", "low"]:
        game.apply_graphics(level)
        for i in 4:
            await process_frame
        counts[level] = _count(game)
        print("[graphics] %s cây cỏ=%d thân cây=%d scale=%.2f" % [level, counts[level].x, counts[level].y, root.scaling_3d_scale])
    var high: Vector2i = counts["high"]
    var medium: Vector2i = counts["medium"]
    var low: Vector2i = counts["low"]
    _expect(high.x > 0 and high.y > 0, "Cao không có cây")
    _expect(absf(float(medium.x) / high.x - 0.667) < 0.08, "Vừa không ≈ 2/3 (%d/%d)" % [medium.x, high.x])
    _expect(absf(float(low.x) / high.x - 0.5) < 0.08, "Thấp không ≈ 1/2 (%d/%d)" % [low.x, high.x])
    _expect(low.y < medium.y and medium.y < high.y, "thân cây va chạm không giảm theo mức")
    _expect(is_equal_approx(root.scaling_3d_scale, 0.75), "Thấp phải vẽ 3D ở 75%")
    _expect(is_equal_approx(game.sun_light.directional_shadow_max_distance, 30.0), "Thấp phải giảm tầm bóng")
    print("[graphics] Thấp/Vừa/Cao: mật độ 1/2 · 2/3 · đủ, thân cây khớp, độ phân giải và bóng đổ đúng")
    quit(1 if failed else 0)
