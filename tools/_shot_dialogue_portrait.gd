extends SceneTree
## Chụp hội thoại với vài NPC để soát chân dung: godot --path . --resolution 1280x720 --script res://tools/_shot_dialogue_portrait.gd -- <thư_mục>
func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    for i in 5:
        await process_frame
    var qm: QuestManager = game.quest_manager
    var k: int = 0
    for want: String in ["Eira", "Hagan", "Sylwen", "Aelin"]:
        if want == "Sylwen" or want == "Aelin":
            qm.states["side_forest_wolves"] = QuestManager.AVAILABLE
        for n: Dictionary in game.npcs:
            if str(n.get("npc_name", "")) != want:
                continue
            var npc: Node3D = n.node
            game.player.global_position = npc.global_position + Vector3(0, 1, 2.5)
            for i in 90:
                await process_frame
            game._talk_to_quest_npc(want, func(): pass)
            if game.dialogue_overlay == null:
                # NPC không có nhiệm vụ: mở hội thoại thử để chụp chân dung.
                game.dialogue_overlay = load("res://prototype/dialogue_overlay.gd").new()
                game.hud_layer.add_child(game.dialogue_overlay)
                game.dialogue_overlay.start(want, "Thử chân dung.", "Đóng", npc, game.player.global_position)
            for i in 40:
                await process_frame
            await RenderingServer.frame_post_draw
            root.get_viewport().get_texture().get_image().save_png(out + "/portrait_%d_%s.png" % [k, want])
            k += 1
            game.dialogue_overlay.queue_free()
            game.dialogue_overlay = null
            await process_frame
            break
    print("[portrait] ok ", k)
    quit()
