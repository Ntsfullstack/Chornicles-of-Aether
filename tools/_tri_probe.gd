extends SceneTree
## Đo tam giác thực vẽ ở một POI và phần do từng nhóm mesh gây ra (cần cửa sổ):
##   godot --path . --resolution 1311x603 --script res://tools/_tri_probe.gd -- <poi>
const GROUPS := ["flowers", "grass", "oak", "bush", "DeadTrees", "Pines", "DryGrass", "Heather", "fern", "pine"]

func _initialize() -> void:
    _run.call_deferred()

func _prims() -> int:
    var best: int = 0
    for i in 6:
        await process_frame
        best = maxi(best, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
    return best

func _run() -> void:
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    for poi: String in OS.get_cmdline_user_args():
        var at: Vector3 = game.world_data.poi_position(poi)
        game.player.global_position = at + Vector3.UP * 60.0
        game._load_forest_floor()
        for i in 90:
            await process_frame
        var base: int = await _prims()
        print("[tri] %s rendered=%dk draws=%d" % [poi, base / 1000, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
        var geo: Array[Node] = game.find_children("*", "GeometryInstance3D", true, false)
        for group: String in GROUPS:
            var hidden: Array[GeometryInstance3D] = []
            for node: Node in geo:
                var g := node as GeometryInstance3D
                var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else ((g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else null)
                var key: String = (mesh.resource_path.get_file() if mesh != null and not mesh.resource_path.is_empty() else str(g.name))
                if g.visible and key.begins_with(group):
                    g.visible = false
                    hidden.append(g)
            var without: int = await _prims()
            for g in hidden:
                g.visible = true
            if base - without > 20000:
                print("[tri]   %-10s %dk (%d nodes)" % [group, (base - without) / 1000, hidden.size()])
    quit()
