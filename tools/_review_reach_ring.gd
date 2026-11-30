extends SceneTree
## Vòng tầm đánh (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_reach_ring.gd -- <dir>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.5).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    for e: PrototypeEnemy in game.enemies.duplicate():
        game._remove_enemy(e)
    var player: PrototypePlayer = game.player
    var fwd: Vector3 = -player.global_basis.z
    fwd.y = 0.0
    fwd = fwd.normalized()
    var side: Vector3 = fwd.cross(Vector3.UP).normalized()
    var dir: Vector3 = (side * 0.9 + fwd * 0.45).normalized()
    player.look_at(player.global_position + dir, Vector3.UP)
    var enemy: PrototypeEnemy = game._create_enemy("bone_grunt", player.global_position + dir * 4.2, 1, "Xương Thử", "test")
    enemy.set_physics_process(false)
    await create_timer(0.6).timeout
    print("[ring] vis=", game.attack_range_ring.visible, " near=", game._nearest_enemy(), " hud=", game.hud_root.visible, " popups=", game.popup_layer.get_child_count(), " paused=", paused)
    await _shot(out, "ring_far")
    enemy.global_position = player.global_position + dir * 1.5
    await create_timer(0.6).timeout
    var q := PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3.UP * 0.4, enemy.global_position - Vector3.UP * 8.0)
    q.exclude = [player.get_rid(), enemy.get_rid()]
    print("[ring] near vis=", game.attack_range_ring.visible, " dist=", player.global_position.distance_to(enemy.global_position), " reach=", PrototypePlayer.weapon_profile(player.stats.active_weapon_class())["reach"], " ray=", game.get_world_3d().direct_space_state.intersect_ray(q), " epos=", enemy.global_position, " ppos=", player.global_position)
    await _shot(out, "ring_near")
    quit()
