extends SceneTree

const MainScene := preload("res://prototype/prototype_main.tscn")
const FOREST := "r1_forest"

var _game: Node
var _streamer: WorldStreamer
var _player: PrototypePlayer
var _world: WorldData

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    _game = MainScene.instantiate()
    root.add_child(_game)
    _streamer = _game.world_streamer
    _player = _game.player
    _world = _game.world_data
    if not await _settle_chunks() or not _verify_spawns():
        _fail("Initial chunk load or spawn gating failed")
        return
    var initially_loaded := _streamer.active_chunks.keys()
    var visited_bandits := false
    var spawn_peak := 0
    for id in _world.trail(FOREST):
        var at := _world.poi_position(id)
        print("[world_stream] walking to %s %s" % [id, at])
        if not await _walk_to(at):
            _fail("Player could not walk to " + id)
            return
        if not await _settle_chunks() or not _verify_spawns():
            _fail("Chunk radius or spawn gating failed at " + id)
            return
        spawn_peak = maxi(spawn_peak, _game.enemies.size())
        if id == "forest_bandit_camp":
            visited_bandits = _game.enemies.any(func(e: PrototypeEnemy): return e.archetype_id == "bandit_archer")
    var released := initially_loaded.any(func(coord: Vector2i): return not _streamer.active_chunks.has(coord))
    if not visited_bandits or not released:
        _fail("Camp did not activate or south chunks were not released")
        return
    # A return to the village also has to unload the camp and its enemies.
    _player.global_position = Vector3(0, 1, 31)
    _player.velocity = Vector3.ZERO
    if not await _settle_chunks() or not _verify_spawns() or _game.enemies.size() != 3:
        _fail("R1 enemies persisted after their chunks were released")
        return
    print("[world_stream] radius 2/3, continuous trail and bridge, spawn cap (peak=%d) passed" % spawn_peak)
    quit(0)

func _walk_to(at: Vector3) -> bool:
    var goal := Vector2(at.x, at.z)
    var origin := Vector2(_player.global_position.x, _player.global_position.z)
    var limit := ceili(origin.distance_to(goal) * 14.0) + 120
    for frame in limit:
        var p := Vector2(_player.global_position.x, _player.global_position.z)
        var offset := goal - p
        if offset.length() < 0.28:
            _player.set_move_input(Vector2.ZERO)
            return true
        _player.set_move_input(offset.normalized())
        _player.invulnerable_time = 0.3
        await physics_frame
        if frame % 8 == 0:
            var pos := _player.global_position
            var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos - Vector3.UP * 3.0)
            ray.exclude = [_player.get_rid()]
            var hit := _player.get_world_3d().direct_space_state.intersect_ray(ray)
            if hit.is_empty() or pos.y < float(hit.position.y) - 0.3 or _game.enemies.size() > PrototypeEnemy.MAX_ACTIVE:
                print("[world_stream] floor/limit failed at ", pos, " hit=", hit)
                return false
    print("[world_stream] stalled at ", _player.global_position, " going to ", at)
    return false

func _settle_chunks() -> bool:
    var center := _streamer.chunk_coord(_player.global_position)
    for frame in 120:
        await process_frame
        var ready := true
        for z in 5:
            for x in 5:
                var coord := Vector2i(x, z)
                var difference := (coord - center).abs()
                var distance := maxi(difference.x, difference.y)
                if distance <= WorldStreamer.LOAD_RADIUS and not _streamer.active_chunks.has(coord):
                    ready = false
                # Chunk cũ chỉ được nhả ở _process kế tiếp sau khi dịch chuyển: chờ, không fail ngay.
                if distance > WorldStreamer.RELEASE_RADIUS and _streamer.active_chunks.has(coord):
                    ready = false
        if ready:
            # Spawn sync chạy mỗi 0.35 s: chờ một nhịp để quái ở chunk vừa nhả kịp được dọn.
            await create_timer(0.45).timeout
            return true
    return false

func _verify_spawns() -> bool:
    if _game.enemies.size() > PrototypeEnemy.MAX_ACTIVE:
        return false
    for index in _game.spawn_zones.size():
        var zone: Dictionary = _game.spawn_zones[index]
        if zone.region != FOREST:
            continue
        var alive: bool = _game._spawn_alive.has(index)
        var at: Vector3 = _game._spawn_at(zone)
        var active: bool = _game._overworld_spawn_eligible(zone, at, alive)
        if alive and not active:
            return false
        if not alive and active and not zone.get("local_spawn", false):
            return false
    return true

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
