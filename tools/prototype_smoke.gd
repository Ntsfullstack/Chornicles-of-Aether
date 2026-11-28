extends SceneTree

var frames: int = 0

func _initialize() -> void:
    SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
    var scene: PackedScene = load("res://prototype/prototype_main.tscn")
    if scene == null:
        push_error("Không thể nạp prototype_main.tscn")
        quit(1)
        return
    var instance: Node = scene.instantiate()
    root.add_child(instance)
    process_frame.connect(_tick)

func _tick() -> void:
    frames += 1
    if frames == 60:
        var scene := root.get_node_or_null("PrototypeMain")
        if scene != null:
            var camera: Camera3D = scene.camera_rig
            var foot := camera.unproject_position(scene.player.global_position)
            var head := camera.unproject_position(scene.player.global_position + Vector3.UP * 1.9)
            var height_pct := absf(head.y - foot.y) / 1080.0 * 100.0
            print("[char_height_pct] %.2f" % height_pct)
            print("[anim] player ", scene.player.visual.current_animation if scene.player.visual != null else "none")
            for enemy in scene.enemies:
                print("[anim] ", enemy.name, " ", enemy.visual.current_animation if enemy.visual != null else "none")
            var names: Array = scene.action_buttons.keys()
            var overlap := false
            for i in names.size():
                for j in range(i + 1, names.size()):
                    var a: Rect2 = scene.action_buttons[names[i]].get_global_rect()
                    var b: Rect2 = scene.action_buttons[names[j]].get_global_rect()
                    print("[action_rect] %s %s" % [names[i], a])
                    var center_distance := a.get_center().distance_to(b.get_center())
                    var radius_sum := minf(a.size.x, a.size.y) * 0.5 + minf(b.size.x, b.size.y) * 0.5
                    if center_distance < radius_sum:
                        overlap = true
                        print("[action_overlap_pair] %s %s" % [names[i], names[j]])
            if names.size() > 0:
                print("[action_rect] %s %s" % [names[names.size() - 1], scene.action_buttons[names[names.size() - 1]].get_global_rect()])
            print("[action_overlap] %s" % ("found" if overlap else "none"))
            var attack_center: Vector2 = scene.action_buttons["attack"].get_global_rect().get_center()
            var arc_ok := true
            for key in ["dodge", "skill_one", "skill_two", "ultimate"]:
                var center: Vector2 = scene.action_buttons[key].get_global_rect().get_center()
                var distance := center.distance_to(attack_center)
                arc_ok = arc_ok and absf(distance - 220.0) <= 10.0
            print("[action_arc] %s" % ("ok" if arc_ok else "bad"))
            var grass_on_path := 0
            for grass in scene.find_children("Bụi cỏ", "MultiMeshInstance3D", true, false):
                if grass.multimesh != null:
                    for index in grass.multimesh.visible_instance_count:
                        if scene._is_path_or_square(grass.multimesh.get_instance_transform(index).origin):
                            grass_on_path += 1
            if DisplayServer.get_name() == "headless":
                # Renderer giả của chế độ headless không lưu transform MultiMesh -> không đo được.
                print("[grass_on_path] skipped (headless; chạy có cửa sổ để đo)")
            else:
                print("[grass_on_path] %d" % grass_on_path)
            var mesh_count := 0
            var multimesh_count := 0
            for node in scene.find_children("*", "Node", true, false):
                if node is MeshInstance3D:
                    mesh_count += 1
                if node is MultiMeshInstance3D:
                    multimesh_count += 1
            print("[scene_stats] meshes=%d multimesh_instances=%d" % [mesh_count, multimesh_count])
    if frames >= 120:
        quit(0)
