class_name ModalPopup
extends Control
## Popup có nền tối mờ + panel kính, dùng cho xác nhận, cài đặt, phần thưởng...
##   var p := ModalPopup.open(self, "Tiêu đề")
##   p.body.add_child(...)
##   p.add_action("Đồng ý", func(): ..., true)

signal closed

var panel := PanelContainer.new()
var body := VBoxContainer.new()
var actions := HBoxContainer.new()
var title_label := Label.new()


static func open(host: Node, title: String, width := 900.0) -> ModalPopup:
	var p := ModalPopup.new()
	p._build(title, width)
	host.add_child(p)
	p._animate_in()
	return p


static func confirm(host: Node, title: String, message: String, on_yes: Callable,
		yes_text := "Xác nhận", no_text := "Huỷ") -> ModalPopup:
	var p := open(host, title, 820)
	var l := Label.new()
	l.text = message
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.body.add_child(l)
	p.add_action(no_text, Callable(), false)
	p.add_action(yes_text, on_yes, true)
	return p


func _build(title: String, width: float) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel.theme_type_variation = &"GlassPanel"
	panel.custom_minimum_size.x = width
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	panel.add_child(col)

	title_label.text = title
	title_label.theme_type_variation = &"HeaderLabel"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title_label)
	col.add_child(HSeparator.new())

	body.add_theme_constant_override("separation", 20)
	col.add_child(body)

	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 32)
	col.add_child(actions)


func add_action(text: String, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 84)
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	b.pressed.connect(func():
		if callback.is_valid():
			callback.call()
		close())
	actions.add_child(b)
	return b


func _animate_in() -> void:
	await get_tree().process_frame
	modulate.a = 0.0
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.25)


func close() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())
