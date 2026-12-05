class_name TouchScroll
extends RefCounted
## Kéo-trượt bằng ngón tay trong mọi ScrollContainer. Panel/Button mặc định chặn (MOUSE_FILTER_STOP) nên
## cú chạm bắt đầu trên thẻ không tới được ScrollContainer → không cuộn được trên điện thoại.
## Mọi Control nằm trong ScrollContainer đang chặn sẽ chuyển sang PASS (vẫn bấm được, nhưng cú kéo đi tiếp lên
## ScrollContainer); ScrollContainer có vùng chết để chạm nhẹ vẫn là bấm nút.

const DEADZONE := 14


static func install(tree: SceneTree) -> void:
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)


static func _on_node_added(node: Node) -> void:
	if node is ScrollContainer:
		(node as ScrollContainer).scroll_deadzone = DEADZONE
		return
	if not node is Control or node is ScrollBar:
		return
	var control := node as Control
	if control.mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	var parent: Node = control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		if parent is Viewport or parent is CanvasLayer:
			return
		parent = parent.get_parent()
