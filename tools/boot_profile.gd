extends SceneTree
## Đo boot: thời gian nạp + _ready() của prototype_main, RAM tĩnh, số mesh lúc boot.
## Godot --headless --path . --script res://tools/boot_profile.gd

var frames := 0
var t0 := 0


func _initialize() -> void:
    SaveSystem.enabled = false
    t0 = Time.get_ticks_msec()
    var scene: PackedScene = load("res://prototype/prototype_main.tscn")
    var t_load := Time.get_ticks_msec() - t0
    var instance: Node = scene.instantiate()
    root.add_child(instance)
    var t_ready := Time.get_ticks_msec() - t0
    print("[boot] load_ms=%d ready_ms=%d" % [t_load, t_ready])
    # Đợt D (ram): RAM tĩnh chính xác ngay cuối _ready (chỉ tiêu < 260 MB) — trước khi R2/R3 dựng lười.
    if instance.has_signal("boot_finished"):
        instance.boot_finished.connect(func() -> void:
            print("[boot] ready_static_mb=%.2f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)),
            CONNECT_ONE_SHOT)
    process_frame.connect(_tick)


func _tick() -> void:
    frames += 1
    if frames == 1:
        print("[boot] first_frame_ms=%d" % (Time.get_ticks_msec() - t0))
    if frames == 30:
        var scene := root.get_node_or_null("PrototypeMain")
        var meshes := 0
        var multimeshes := 0
        for node in scene.find_children("*", "Node", true, false):
            if node is MeshInstance3D:
                meshes += 1
            elif node is MultiMeshInstance3D:
                multimeshes += 1
        print("[boot] static_mb=%.1f meshes=%d multimesh_instances=%d nodes=%d" % [
            Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, meshes, multimeshes,
            Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
        quit(0)
