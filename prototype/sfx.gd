class_name Sfx
extends RefCounted
## Gọi âm thanh an toàn: nếu autoload AudioManager không có (test chạy không autoload) thì bỏ qua.

static func _manager() -> Node:
    var tree := Engine.get_main_loop() as SceneTree
    if tree == null or tree.root == null:
        return null
    return tree.root.get_node_or_null("AudioManager")

static func at(event: StringName, position: Vector3) -> void:
    var m := _manager()
    if m != null:
        m.sfx(event, position)

static func ui(event: StringName) -> void:
    var m := _manager()
    if m != null:
        m.ui(event)

static func area(name: StringName) -> void:
    var m := _manager()
    if m != null:
        m.play_area(name)

static func stinger(name: StringName) -> void:
    var m := _manager()
    if m != null:
        m.stinger(name)
