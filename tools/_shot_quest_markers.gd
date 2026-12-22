extends SceneTree
## Chụp NPC đang có nhiệm vụ (dấu !/?) và in đích mũi tên: godot --path . --resolution 1280x720 --script res://tools/_shot_quest_markers.gd -- <thư_mục>
func _initialize() -> void:
    SaveSystem.enabled = false
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    for i in 5:
        await process_frame
    var qm: QuestManager = game.quest_manager
    print("[mk] tracked=", qm.tracked_id, " status=", qm.get_status(qm.tracked_id), " target=", game._quest_target())
    var k: int = 0
    for n: Dictionary in game.npcs:
        var nm: String = str(n.get("npc_name", ""))
        var qid: String = game._npc_quest(nm) if nm != "" else ""
        if qid.is_empty():
            continue
        var npc: Node3D = n.node
        var fwd: Vector3 = Vector3(sin(npc.global_rotation.y), 0, cos(npc.global_rotation.y))
        game.player.global_position = npc.global_position + fwd * 5.0 + Vector3.UP
        for i in 120:
            await process_frame
        var marker: Label3D = n.get("quest_marker")
        print("[mk] %s quest=%s status=%s marker=%s visible=%s" % [nm, qid, qm.get_status(qid), marker != null, marker.is_visible_in_tree() if marker != null else false])
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(args[0] + "/mk_%02d.png" % k)
        k += 1
    game._open_world_map()
    for i in 30:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(args[0] + "/mk_map.png")
    game._close_world_map()
    # Elf Dẫn Đường đầm lầy (trước không có dấu): mở nhiệm vụ chương 3 rồi đứng trước mặt.
    if args.size() > 1 and args[1] == "swamp":
        qm.states["ch3_swamp_opening"] = QuestManager.AVAILABLE
        for n: Dictionary in game.npcs:
            if str(n.get("npc_name", "")) == "Tinh Linh Dẫn Đường Elowen":
                var npc: Node3D = n.node
                game.player.global_position = npc.global_position + Vector3(0, 1, 5)
                for i in 200:
                    await process_frame
                print("[mk] elf quest=", game._npc_quest("Tinh Linh Dẫn Đường Elowen"), " marker=", n.get("quest_marker") != null)
                await RenderingServer.frame_post_draw
                root.get_viewport().get_texture().get_image().save_png(args[0] + "/mk_elf.png")
    quit()
