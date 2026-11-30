extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_swamp.gd -- <output_dir>
## Chụp R3 Đầm Lầy Sương Mục từ các POI chính + đo draw call.

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const SHOTS: Array = [
    ["01_cong_dam", "swamp_gate"],
    ["02_duong_dam", "swamp_road"],
    ["03_nghia_dia", "swamp_cemetery"],
    ["04_den_co", "swamp_temple"],
    ["05_trum_dam", "swamp_boss"],
    ["06_trai_1", "swamp_camp_1"],
    ["07_tinh_linh_elf", "swamp_elf_guide"],
    ["08_bai_quai", "swamp_spawn_2"],
]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    var out: String = args[0]
    DirAccess.make_dir_recursive_absolute(out)
    var router: Node = root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game: Node = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    game._set_hud_visible(false)
    var peak_calls: int = 0
    var peak_triangles: int = 0
    for shot: Array in SHOTS:
        var at: Vector3 = game.world_data.poi_position(shot[1])
        game.player.global_position = at + Vector3.UP
        game.camera_rig.global_position = at + Vector3(10, 11, 13)
        game.camera_rig.look_at(at + Vector3.UP, Vector3.UP)
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        for _frame: int in 48:
            game.world_streamer.update_position(at)
            if game.r3_root != null:
                game.r3_root.streamer.update_position(at)
            game._sync_overworld_spawns()
            game._update_forest_mood(1.0 / 60.0, false, false, true)
            await process_frame
            await RenderingServer.frame_post_draw
        var image: Image = root.get_texture().get_image()
        image.save_png(out.path_join(str(shot[0]) + ".png"))
        var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
        var triangles: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
        peak_calls = maxi(peak_calls, draw_calls)
        peak_triangles = maxi(peak_triangles, triangles)
        print("[review_swamp] %s at=%s draw_calls=%d triangles=%d" % [shot[0], at, draw_calls, triangles])
        if shot == SHOTS[0]:
            _print_top_meshes()
    game.free()
    print("[review_swamp] peak_draw_calls=%d limit=150 peak_triangles=%d limit=350000" % [peak_calls, peak_triangles])
    quit(1 if peak_calls > 150 or peak_triangles > 350000 else 0)

func _print_top_meshes() -> void:
    var camera: Camera3D = root.get_camera_3d()
    var frustum: Array[Plane] = camera.get_frustum()
    var candidates: Array[Array] = []
    for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
        if not node.is_visible_in_tree() or (node.layers & camera.cull_mask) == 0:
            continue
        var local_bounds: AABB = node.get_aabb()
        if node is MultiMeshInstance3D and node.multimesh != null and node.multimesh.custom_aabb.has_volume():
            local_bounds = node.multimesh.custom_aabb
        var bounds: AABB = node.global_transform * local_bounds
        var distance: float = camera.global_position.distance_to(bounds.get_center())
        if node.visibility_range_end > 0.0 and distance > node.visibility_range_end + node.visibility_range_end_margin:
            continue
        var outside: bool = false
        for plane: Plane in frustum:
            var radius: float = plane.normal.abs().dot(bounds.size * 0.5)
            if plane.distance_to(bounds.get_center()) > radius:
                outside = true
                break
        if outside:
            continue
        var mesh: Mesh
        var instances: int = 1
        if node is MeshInstance3D:
            mesh = node.mesh
        elif node is MultiMeshInstance3D and node.multimesh != null:
            mesh = node.multimesh.mesh
            instances = node.multimesh.visible_instance_count
            if instances < 0:
                instances = node.multimesh.instance_count
        if mesh == null:
            continue
        var triangles: int = 0
        for surface: int in mesh.get_surface_count():
            if mesh is ArrayMesh and mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
                continue
            var arrays: Array = mesh.surface_get_arrays(surface)
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
            var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            @warning_ignore("integer_division")
            triangles += (vertices.size() if indices.is_empty() else indices.size()) / 3
        candidates.append([triangles * instances, str(node.get_path())])
    candidates.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
    for i in mini(5, candidates.size()):
        print("[review_swamp] top_mesh %d triangles=%d %s" % [i + 1, candidates[i][0], candidates[i][1]])
