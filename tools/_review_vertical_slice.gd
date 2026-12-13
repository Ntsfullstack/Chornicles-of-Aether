extends SceneTree
## godot --path . --resolution 1280x720 --script res://tools/_review_vertical_slice.gd -- <output_dir>

const SLICE_SCENE := preload("res://scenes/vertical_slice/forest_river_slice.tscn")
const SHOTS := [
    ["01_slice_bridge", Vector3(-6.0, 0.0, -1.0), Vector3(-5.0, 12.0, 14.5), Vector3(-1.5, 0.5, 0.0)],
    ["02_slice_crystal", Vector3(10.0, 0.0, -7.0), Vector3(13.0, 11.5, 6.5), Vector3(13.0, 0.8, -8.0)],
    ["03_slice_stream_bank", Vector3(-1.5, 0.0, 6.0), Vector3(7.5, 9.5, 16.0), Vector3(-1.5, -0.2, 3.0)],
]


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Run with a window and pass output directory after --")
        quit(1)
        return
    var dir := ProjectSettings.globalize_path(args[0])
    if DirAccess.make_dir_recursive_absolute(dir) != OK:
        push_error("Cannot create " + dir)
        quit(1)
        return
    var slice: Node3D = SLICE_SCENE.instantiate()
    root.add_child(slice)
    slice.set_process(false)
    var cam := slice.get_node_or_null("_camera") as Camera3D
    if cam == null:
        for c in slice.find_children("*", "Camera3D", true, false):
            cam = c as Camera3D
            break
    for shot: Array in SHOTS:
        if cam != null:
            cam.global_position = shot[2]
            cam.look_at(shot[3], Vector3.UP)
        for _f in 24:
            await process_frame
            await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        var err := img.save_png(dir.path_join(str(shot[0]) + ".png"))
        print("[review_slice] %s fps=%.0f calls=%.0f primitives=%.0f objects=%.0f err=%s" % [
            shot[0],
            Performance.get_monitor(Performance.TIME_FPS),
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
            error_string(err)])
        if err != OK:
            quit(1)
            return
    slice.free()
    quit(0)
