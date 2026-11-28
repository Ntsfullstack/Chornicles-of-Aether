extends SceneTree

const Game := preload("res://prototype/prototype_main.tscn")
const Layout := preload("res://prototype/world/regions/r1_layout.gd")

var _game: Node
var _player: PrototypePlayer
var _peak_time := 0.0
var _max_bank_angle := 0.0

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    _game = Game.instantiate()
    root.add_child(_game)
    _player = _game.player
    _game.world_streamer.load_all()
    await physics_frame
    await physics_frame
    if not _check_bank_slopes():
        return
    for x: float in [-76.0, -65.0, -52.0, -39.0, -26.0, -13.0, -3.5, 3.5, 13.0, 26.0, 39.0, 52.0, 65.0, 76.0]:
        for side: float in [-1.0, 1.0]:
            if not await _walk_out(x, side):
                _fail("Bank blocked at x=%.1f side=%.0f: %s" % [x, side, _player.global_position])
                return
    for side: float in [-1.0, 1.0]:
        var x := side * 6.0
        _place(Vector3(x, -1.35, Layout.stream_z(x)))
        _player.set_move_input(Vector2(-side, 0.0))
        _player.dodge_cooldown = 0.0
        _player.dodge()
        for frame in 150:
            await physics_frame
            if Layout.under_bridge(_player.global_position):
                _fail("Player entered the underside of the bridge")
                return
        if absf(_player.global_position.x) > 3.0:
            _fail("Bridge movement test did not contact the underside")
            return
        for frame in 100:
            await physics_frame
        if not _player.is_on_floor() or Layout.is_wading(_player._feet_at(_player.global_position)):
            _fail("Stall recovery did not move the player onto a bank")
            return
    _game.free()
    var wet := Vector3(30.0, -1.5, Layout.stream_z(30.0))
    var old_path := SaveSystem.path
    SaveSystem.enabled = true
    SaveSystem.path = "/tmp/fantasty-stream-%d.json" % OS.get_process_id()
    SaveSystem.save({"stats": {}, "world_position": [wet.x, wet.y, wet.z]})
    if SaveSystem.load_data().is_empty():
        _fail("Could not write the stream save fixture")
        return
    _game = Game.instantiate()
    root.add_child(_game)
    _player = _game.player
    for frame in 30:
        await physics_frame
    SaveSystem.wipe()
    SaveSystem.path = old_path
    SaveSystem.enabled = false
    if not _player.is_on_floor() or Layout.is_wading(_player._feet_at(_player.global_position)) or _player.global_position.distance_to(wet) > 12.0:
        _fail("Save in stream did not resume on nearby walkable ground")
        return
    var buried := Vector3(32.0, -2.5, Layout.stream_z(32.0) + Layout.STREAM_BANK_LIMIT + 0.3)
    _place(buried)
    for frame in 30:
        await physics_frame
    if not _player.is_on_floor() or _player.global_position.distance_to(buried) > 8.0:
        _fail("Player below the terrain did not recover locally")
        return
    var forest_enemies: Array = _game.enemies.filter(
        func(actor: PrototypeEnemy) -> bool: return actor.terrain_agent != null
    )
    if forest_enemies.is_empty():
        _fail("No forest enemy available for the recovery test")
        return
    var enemy: PrototypeEnemy = forest_enemies.front()
    enemy.global_position = wet
    await physics_frame
    await physics_frame
    if Layout.is_wading(enemy.global_position):
        _fail("Forest enemy stayed in the stream")
        return
    print("[stream_escape] 28 climbs, both bridge approaches, water save, buried player, enemy. Slowest %.2f s, max bank %.1f°" %
        [_peak_time, _max_bank_angle])
    quit(0)

func _check_bank_slopes() -> bool:
    var space := _player.get_world_3d().direct_space_state
    for x in range(-78, 79):
        for sample in range(-14, 15):
            var z := Layout.stream_z(x) + 0.5 * sample
            var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 6, z),
                Vector3(x, -3, z), Layout.TERRAIN_LAYER)
            var hit := space.intersect_ray(ray)
            if hit.is_empty() or hit.normal.y < cos(_player.floor_max_angle):
                _fail("Unwalkable bank sample at (%d, %.2f): %s" % [x, z, hit])
                return false
            _max_bank_angle = maxf(_max_bank_angle, rad_to_deg(acos(clampf(hit.normal.y, -1.0, 1.0))))
    return true

func _walk_out(x: float, side: float) -> bool:
    var start := Vector3(x, -1.35, Layout.stream_z(x) + side * 0.6)
    _place(start)
    _player.set_move_input(Vector2(0.0, side))
    for frame in 240:
        await physics_frame
        if _player._water_stall_time > 2.5:
            return false
        var pos := _player.global_position
        if _player.is_on_floor() and (pos.z - start.z) * side > 5.0 and pos.y > Layout.WATER_Y + 0.1:
            _peak_time = maxf(_peak_time, float(frame + 1) / 60.0)
            return true
    return false

func _place(at: Vector3) -> void:
    _player.set_move_input(Vector2.ZERO)
    _player.global_position = at
    _player.velocity = Vector3.ZERO
    _player.invulnerable_time = 99.0

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
