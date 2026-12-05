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

## Chân dung 3D tĩnh (render 1 lần) cho khung hội thoại.
func _portrait(model_path: String) -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(186, 186)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE  # NPC "thở" (Idle) khi đang nói chuyện
	svc.add_child(vp)
	var lit := DirectionalLight3D.new()
	lit.rotation_degrees = Vector3(-30, -20, 0)
	vp.add_child(lit)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment = e
	vp.add_child(env)
	var model := KayKitCharacter.new()
	vp.add_child(model)
	model.configure(model_path)
	model.play("Idle_B")
	var cam := Camera3D.new()
	cam.fov = 32
	cam.position = Vector3(0, 1.8, 3.2)
	cam.rotation_degrees.x = -6
	vp.add_child(cam)
	return svc

## Chân dung trực tiếp: camera phụ nhìn vào chính NPC trong thế giới (chung World3D), nên mọi NPC
## (KayKit, Elf/Orc, quái) hiện đúng ngoại hình mà không cần bảng ánh xạ mô hình.
func _live_portrait(npc: Node3D, viewer: Vector3) -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(186, 186)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.world_3d = npc.get_world_3d()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(vp)
	# Đỉnh mô hình (bỏ nhãn/hạt), giới hạn để mũ/sừng/AABB da quá lớn không đẩy camera đi xa.
	var top: float = 0.0
	var npc_inverse: Transform3D = npc.global_transform.affine_inverse()
	for vi: Node in npc.find_children("*", "MeshInstance3D", true, false):
		if not (vi as Node3D).is_visible_in_tree():
			continue
		top = maxf(top, ((npc_inverse * (vi as Node3D).global_transform) * (vi as VisualInstance3D).get_aabb()).end.y)
	var scale_y: float = npc.global_transform.basis.get_scale().y
	var height: float = clampf(top * scale_y, 1.2, 3.2)
	if top <= 0.2:
		height = 1.8
	var face: Vector3 = npc.global_position + Vector3.UP * (height * 0.6)
	# Nhìn từ phía người chơi (NPC quay mặt về người chơi khi nói chuyện); camera đứng giữa người chơi
	# và NPC nên nhân vật người chơi luôn ở sau camera, không che mặt NPC.
	var forward: Vector3 = viewer - npc.global_position if viewer.is_finite() else Vector3.BACK
	forward.y = 0.0
	var gap: float = forward.length()
	forward = forward / gap if gap > 0.05 else Vector3.BACK
	var dist: float = clampf(minf(height * 1.25, gap * 0.55), 0.8, 4.0) if gap > 0.05 else height * 1.25
	var cam := Camera3D.new()
	cam.fov = rad_to_deg(2.0 * atan(height * 0.36 / dist))
	cam.near = 0.05
	vp.add_child(cam)
	# Chưa vào cây cảnh nên đặt transform cục bộ (SubViewport không có biến đổi cha = toạ độ thế giới).
	var eye: Vector3 = face + forward * dist + Vector3.UP * (height * 0.03)
	cam.transform = Transform3D(Basis.looking_at(face - eye, Vector3.UP), eye)
	return svc


func start(speaker_name: String, value: String, caption := "Nhận nhiệm vụ", npc: Node3D = null, viewer := Vector3.INF) -> void:
	speaker.text = speaker_name
	accept.text = caption
	if npc != null and is_instance_valid(npc) and npc.is_inside_tree():
		portrait_frame.add_child(_live_portrait(npc, viewer))
	else:
		var model: String = {"Hagan": "Knight", "Bram": "Barbarian"}.get(speaker_name, "Mage")
		portrait_frame.add_child(_portrait("res://assets/kaykit/adventurers/characters/%s.glb" % model))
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

func _accept() -> void:
	accepted.emit()
	_close()

func _close() -> void:
	closed.emit()
	queue_free()
