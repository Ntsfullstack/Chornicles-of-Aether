extends SceneTree
## Ảnh tư liệu quảng cáo: godot --path . --resolution 1920x1080 --script res://tools/_shot_promo.gd -- <thư_mục> [nohud]
## Mỗi vùng một ảnh sạch (tắt HUD) + vài ảnh chiến đấu có HUD (để thấy đây là game điện thoại).

const SCENIC := [
    ["01_village", "village_gate", Vector3(4, 0, 6)],
    ["02_forest", "forest_bridge", Vector3(0, 0, 8)],
    ["03_coast", "coast_docks", Vector3(-4, 0, 12)],
    ["04_swamp", "swamp_temple", Vector3(0, 0, 9)],
    ["05_glowcap_woods", "mushroom_grove", Vector3(0, 0, 9)],
    ["06_starfall_peak", "peak_ruins", Vector3(0, 0, 10)],
    ["07_northwind_snowfields", "snow_village", Vector3(0, 0, 12)],
    ["08_pirate_isles", "isles_port", Vector3(0, 0, 10)],
    ["09_sun_moon_sanctuary", "temple_hall", Vector3(0, 0, 12)],
    ["10_dragon_highland", "highland_camp", Vector3(0, 0, 10)],
]
const COMBAT := [
    ["11_combat_forest", "forest_spawn_1"],
    ["12_combat_swamp", "swamp_spawn_2"],
    ["13_combat_snow", "snow_spawn_1"],
]


func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    # Thêm "nohud" (ví dụ khi chụp khung dọc 1080x1920): ảnh chiến đấu cũng tắt HUD.
    var combat_hud: bool = not ("nohud" in OS.get_cmdline_user_args())
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 5:
        await process_frame
    game.player.invulnerable_time = 9999.0
    game._set_hud_visible(false)
    for shot: Array in SCENIC:
        var at: Vector3 = game.world_data.poi_position(str(shot[1])) + shot[2]
        await _place(game, at)
        await _save(out + "/%s.png" % shot[0])
    game._set_hud_visible(combat_hud)
    for shot: Array in COMBAT:
        var spawn: Vector3 = game.world_data.poi_position(str(shot[1]))
        if not spawn.is_finite():
            continue
        await _place(game, spawn + Vector3(0, 0, 5))
        game._sync_overworld_spawns()
        for i in 40:
            await process_frame
        for i in 20:
            await process_frame
        await _save(out + "/%s.png" % shot[0])
    print("[shot_promo] ok")
    quit()


func _place(game: Node, at: Vector3) -> void:
    game.player.global_position = Vector3(at.x, 100.0, at.z)
    game._gate_safe_position = Vector3.INF
    game._load_forest_floor()
    for i in 30:
        await physics_frame
    var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
    var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 200.0, at.z), Vector3(at.x, -30.0, at.z), 1 << 7))
    var ground: float = float(hit.position.y) if not hit.is_empty() else at.y
    game.player.global_position = Vector3(at.x, ground + 0.6, at.z)
    game.player.velocity = Vector3.ZERO
    game.player.rotation.y = 0.0
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    for i in 150:
        await process_frame


func _save(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(path)
