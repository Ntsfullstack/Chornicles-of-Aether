extends SceneTree

var failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    for character_id: String in CharacterDB.ORDER:
        var stats := CharacterStats.new()
        stats.configure_character(character_id)
        stats.skill_points = 1
        var host := Control.new()
        root.add_child(host)
        host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var menu := CharacterMenu.open(host, stats, Callable(), 3)
        await process_frame
        for school: Dictionary in MartialArtsDB.schools(character_id):
            var card := menu.find_child("School_" + str(school.id), true, false) as Button
            card.pressed.emit()
            var nodes: Array[Node] = menu.find_children("MartialNode_*", "Button", true, false)
            _expect(nodes.size() == 13, "%s has %d buttons" % [str(school.id), nodes.size()])
            for button: Button in nodes:
                _expect(button.custom_minimum_size.x >= 96, "touch target")
        var school: Dictionary = MartialArtsDB.schools(character_id)[1]
        var card := menu.find_child("School_" + str(school.id), true, false) as Button
        card.pressed.emit()
        var node_id: String = str((school.get("nodes", []) as Array)[0].get("id", ""))
        var button_name: String = "MartialNode_" + node_id
        var button := menu.find_child(button_name, true, false) as Button
        _expect(button.get_node("LevelBadge").text == "0/10", "unlearned badge")
        button.pressed.emit()
        var learn := menu.find_child("LearnMartialNode", true, false) as Button
        _expect(not learn.disabled, "learning button is enabled")
        learn.pressed.emit()
        var updated := menu.find_child(button_name, true, false) as Button
        _expect(updated.get_node("LevelBadge").text == "1/10", "learning did not update the visible badge")
        host.queue_free()
        await process_frame
    print("[martial_ui] 5 lớp · 15 trường phái · 195 nút · badge 0/10 → 1/10")
    quit(1 if failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[martial_ui] " + message)
