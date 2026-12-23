extends SceneTree

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const Game := preload("res://prototype/prototype_main.tscn")
var failed: bool = false

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var game := Game.instantiate()
    root.add_child(game)
    game.world_streamer.load_all()
    game.r3_root.streamer.load_all()
    var player: PrototypePlayer = game.player
    player.invulnerable_time = 60.0
    await physics_frame
    await physics_frame

    var start := Vector3(-72.0, 5.0, Layout.GATE_Z)
    player.global_position = start
    player.velocity = Vector3.ZERO
    for i in 48:
        await physics_frame
    player.set_move_input(Vector2.LEFT)
    for i in 190:
        await physics_frame
        if player.global_position.x < -85.0:
            break
    # Lối rừng cũ sang Đầm Lầy đã bịt (vách sương độc): đi bộ không qua được.
    _expect(player.global_position.x > -81.0, "Sealed forest gate let the player through to " + str(player.global_position))

    for x: float in [-205.0, -153.0, -97.0]:
        var wet := Vector2(x, -92.0 + sin(x * 0.075) * 7.0)
        var y: float = Layout.height(wet)
        _expect(Layout.water_channel(wet), "dry test sample " + str(wet))
        for direction: float in [-1.0, 1.0]:
            # Thả thẳng xuống lòng kênh. Jolt đôi khi để capsule mắc cạnh trong của HeightMapShape ngay khi
            # dịch chuyển tức thời (normal ngang, không chạm sàn) → cơ chế cứu kẹt đưa người chơi lên bờ.
            # Đó là lỗi tiếp xúc khi teleport, không phải lỗi lội nước: thả lại lệch ±0.15 m (tối đa 3 lần).
            for offset: float in [0.0, 0.15, -0.15]:
                var drop := Vector2(wet.x + offset, wet.y)
                player.set_move_input(Vector2.ZERO)
                player.global_position = Vector3(drop.x, Layout.height(drop) + 0.32, drop.y)
                player.velocity = Vector3.ZERO
                for i in 20:
                    await physics_frame
                if player.in_stream:
                    break
            _expect(player.in_stream, "player did not wade at " + str(player.global_position))
            player.set_move_input(Vector2(0.0, direction))
            var escaped: bool = false
            for i in 160:
                await physics_frame
                if player.is_on_floor() and not player.in_stream and absf(player.global_position.z - wet.y) > 2.0:
                    escaped = true
                    break
            _expect(escaped, "could not climb out from %s toward %.0f at %s" % [wet, direction, player.global_position])
    print("[swamp_escape] lối R1 → R3 đã bịt, 6 lối lên bờ")
    game.queue_free()
    await process_frame
    quit(1 if failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[swamp_escape] " + message)
