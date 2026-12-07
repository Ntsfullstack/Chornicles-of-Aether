class_name PrototypeDialogueOverlay
extends Control

signal accepted
signal closed

var portrait_frame: PanelContainer
var speaker := Label.new()
var accept := Button.new()
var text_label: RichTextLabel
var choices: HBoxContainer
var full_text := ""
var visible_count := 0.0
var typing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.06, 0.03, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	# Khung gỗ + lõi giấy da, neo đáy màn hình (đủ chỗ cho nút lựa chọn).
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(14))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -700
	panel.offset_right = 700
	panel.offset_top = -360
	panel.offset_bottom = -28
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN  # nội dung dài thì nở lên trên, không tràn đáy
	add_child(panel)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(22))
	panel.add_child(paper)
	var content_row := HBoxContainer.new()
	content_row.add_theme_constant_override("separation", 22)
	paper.add_child(content_row)
	# Chân dung: model Mage thật (Eira) trong khung tròn gỗ.
	var frame := PanelContainer.new()
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color("#F3E5C3")
	ring.border_color = CozyTheme.WOOD
	ring.set_border_width_all(7)
	ring.set_corner_radius_all(110)
	ring.shadow_color = Color(0.23, 0.14, 0.08, 0.4)
	ring.shadow_offset = Vector2(0, 6)
	ring.shadow_size = 2
	frame.add_theme_stylebox_override("panel", ring)
	frame.custom_minimum_size = Vector2(200, 200)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content_row.add_child(frame)
	portrait_frame = frame
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 12)
	content_row.add_child(copy)
	var plate := PanelContainer.new()
	plate.theme_type_variation = &"NamePlate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	copy.add_child(plate)
	speaker.text = "Eira · Người giữ cổng"
	speaker.theme_type_variation = &"NameLabel"
	plate.add_child(speaker)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.custom_minimum_size = Vector2(1000, 96)
	text_label.add_theme_font_override("normal_font", CozyTheme.font(false, 700))
	text_label.add_theme_font_size_override("normal_font_size", 30)
	text_label.add_theme_color_override("default_color", CozyTheme.INK)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(text_label)
	choices = HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_END
	choices.add_theme_constant_override("separation", 20)
	copy.add_child(choices)
	var later := Button.new()
	later.text = "Để sau"
	later.custom_minimum_size = Vector2(220, 84)
	later.pressed.connect(_close)
	choices.add_child(later)
	accept.text = "Nhận nhiệm vụ"
	accept.theme_type_variation = &"PrimaryButton"
	accept.custom_minimum_size = Vector2(320, 84)
	accept.pressed.connect(_accept)
	choices.add_child(accept)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)

## Ảnh mặt NPC (chụp một lần, cắt tròn) cho khung hội thoại.
func _face_rect() -> TextureRect:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.custom_minimum_size = Vector2(186, 186)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader = preload("res://ui/components/circle_mask.gdshader")
	rect.material = mask
	return rect


func start(speaker_name: String, value: String, caption := "Nhận nhiệm vụ", npc: Node3D = null, viewer := Vector3.INF) -> void:
	speaker.text = speaker_name
	accept.text = caption
	var face := _face_rect()
	portrait_frame.add_child(face)
	if npc != null and is_instance_valid(npc) and npc.is_inside_tree():
		NpcFace.apply(face, speaker_name, npc)
	else:
		var model_name: String = {"Hagan": "Knight", "Bram": "Barbarian"}.get(speaker_name, "Mage")
		var model := KayKitCharacter.new()
		model.configure("res://assets/kaykit/adventurers/characters/%s.glb" % model_name)
		model.play("Idle_B")
		NpcFace.apply(face, "model:" + model_name, model, true)
	full_text = value
	visible_count = 0.0
	typing = true
	text_label.text = full_text
	text_label.visible_characters = 0

func _process(delta: float) -> void:
	if typing:
		visible_count += delta * 42.0
		text_label.visible_characters = int(visible_count)
		if text_label.visible_characters >= text_label.get_total_character_count():
			typing = false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if typing:
			typing = false
			text_label.visible_characters = -1

## Nút dịch vụ thường ngày của NPC (Rèn đồ, Mua bán, Đi thuyền…) bên cạnh nhiệm vụ: người chơi
## không bắt buộc nhận nhiệm vụ mới dùng được dịch vụ.
func add_service(label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(240, 84)
	button.pressed.connect(func() -> void:
		_close()
		action.call())
	choices.add_child(button)
	choices.move_child(button, 0)

func _accept() -> void:
	accepted.emit()
	_close()

func _close() -> void:
	closed.emit()
	queue_free()
