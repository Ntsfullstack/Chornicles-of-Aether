class_name PrototypeDialogueOverlay
extends Control
## Khung hội thoại NPC. Cách dùng cũ (giữ nguyên): start(tên, chữ, nút) → một trang + nút Nhận/Để sau.
## Story B1: play_beats(lượt, cờ) chèn trước trang đó một chuỗi lượt thoại (field `dialogue_beats` của
## data/quests.json, hoặc thoại đồng hành Lyra). Mỗi lượt: {speaker, text, side "left"/"right", portrait,
## id, next, if_flag/if_value, choices: [{text, tag, set_flag, value, next}]}. Đi hết lượt thì về trang gốc;
## không có trang gốc (chữ rỗng) thì tự _accept(). _accept() gọi thẳng (test cũ) vẫn nhận/đóng như trước.

signal accepted
signal closed
## Người chơi bấm một lựa chọn: cờ + giá trị đã ghi vào story_flags.
signal choice_made(flag: String, value: Variant)
## Đã đi hết các lượt thoại (chưa đóng).
signal beats_finished

## Ảnh mặt dự phòng khi người nói không có NPC thật trong thế giới: [model, texture, màu phủ].
const PORTRAIT_MODELS := {
	"Lyra": ["res://assets/kaykit/adventurers/characters/Mage.glb", "", Color(1, 1, 1)],
	"Nyx": ["res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb", "", Color(0.74, 0.55, 1.0)],
	"Eira": ["res://assets/kaykit/adventurers_extra/Druid.glb", "", Color(1, 1, 1)],
}
const INACTIVE := Color(0.62, 0.58, 0.56, 0.82)

var portrait_frame: PanelContainer
var right_frame: PanelContainer
var speaker := Label.new()
var name_plate: PanelContainer
var accept := Button.new()
var text_label: RichTextLabel
var choices: HBoxContainer
var full_text := ""
var visible_count := 0.0
var typing := false

# --- Lượt thoại (dialogue_beats) ---
var beats: Array = []
var beat_index := -1
var story_flags: Dictionary = {}
## func(tên người nói) -> {"node": Node3D, "key": String, "tint": Color} hoặc {} (dùng model dự phòng).
var portrait_lookup: Callable
## "speaker|side|text" từng lượt đã hiện (test kiểm thứ tự).
var beat_log: Array[String] = []
var portrait_keys := {"left": "", "right": ""}
var current_side := "left"
var beat_row: HBoxContainer
var next_button: Button
var _final_speaker := ""
var _final_text := ""
var _main_npc := ""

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
	portrait_frame = _portrait_ring()
	content_row.add_child(portrait_frame)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 12)
	content_row.add_child(copy)
	var plate := PanelContainer.new()
	plate.theme_type_variation = &"NamePlate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	copy.add_child(plate)
	name_plate = plate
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
	# Hàng nút của lượt thoại (Tiếp / các lựa chọn): chỉ hiện khi đang chạy dialogue_beats.
	beat_row = HBoxContainer.new()
	beat_row.name = "BeatRow"
	beat_row.alignment = BoxContainer.ALIGNMENT_END
	beat_row.add_theme_constant_override("separation", 16)
	beat_row.hide()
	copy.add_child(beat_row)
	# Chân dung bên phải (người đối thoại thứ hai: Lyra, Nyx, Bạn…): ẩn tới khi có lượt "right".
	right_frame = _portrait_ring()
	right_frame.name = "RightPortrait"
	right_frame.hide()
	content_row.add_child(right_frame)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)

func _portrait_ring() -> PanelContainer:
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
	return frame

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
	_main_npc = speaker_name
	_final_speaker = speaker_name
	_final_text = value
	portrait_keys["left"] = speaker_name
	var face := _face_rect()
	portrait_frame.add_child(face)
	if npc != null and is_instance_valid(npc) and npc.is_inside_tree():
		NpcFace.apply(face, speaker_name, npc)
	elif PORTRAIT_MODELS.has(speaker_name):
		_apply_model_face(face, speaker_name)
	else:
		var model_name: String = {"Hagan": "Knight", "Bram": "Barbarian"}.get(speaker_name, "Mage")
		var model := KayKitCharacter.new()
		model.configure("res://assets/kaykit/adventurers/characters/%s.glb" % model_name)
		model.play("Idle_B")
		NpcFace.apply(face, "model:" + model_name, model, true)
	_set_text(value)

func _set_text(value: String) -> void:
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


# ---------- Lượt thoại nhiều người nói (dialogue_beats) ----------

## Chạy danh sách lượt trước trang gốc. `flags` là từ điển cờ truyện (dùng chung tham chiếu: lựa chọn ghi
## thẳng vào đó). Trả về false nếu không có lượt nào hợp lệ (giữ nguyên trang gốc).
func play_beats(list: Array, flags: Dictionary = {}) -> bool:
	story_flags = flags
	beats = []
	for value: Variant in list:
		if value is Dictionary:
			beats.append(value)
	beat_index = -1
	if _next_eligible(0) < 0:
		beats = []
		return false
	choices.hide()
	beat_row.show()
	_go_to(0)
	return true

func is_playing_beats() -> bool:
	return beat_index >= 0

## Sang lượt kế (lượt có lựa chọn thì phải chọn). Nút "Tiếp" gọi hàm này sau khi chữ đã hiện hết.
func advance() -> void:
	if beat_index < 0 or beat_index >= beats.size():
		return
	var beat: Dictionary = beats[beat_index]
	if beat.has("choices"):
		return
	var jump: String = str(beat.get("next", ""))
	_go_to(_index_of(jump) if not jump.is_empty() else beat_index + 1)

## Chọn lựa chọn thứ `index` của lượt đang hiện.
func choose(index: int) -> void:
	if beat_index < 0 or beat_index >= beats.size():
		return
	var options: Array = beats[beat_index].get("choices", [])
	if index < 0 or index >= options.size():
		return
	var option: Dictionary = options[index]
	var flag: String = str(option.get("set_flag", ""))
	var value: Variant = option.get("value", true)
	if not flag.is_empty():
		story_flags[flag] = value
		choice_made.emit(flag, value)
	var jump: String = str(option.get("next", ""))
	_go_to(_index_of(jump) if not jump.is_empty() else beat_index + 1)

## Bỏ qua lời thoại: tới lượt có lựa chọn kế tiếp (không bỏ lựa chọn), hết thì về trang gốc.
func skip() -> void:
	if beat_index < 0:
		return
	for i: int in range(beat_index + 1, beats.size()):
		if _eligible(beats[i]) and (beats[i] as Dictionary).has("choices"):
			_go_to(i)
			return
	_finish_beats()

func _on_next_pressed() -> void:
	if typing:
		typing = false
		text_label.visible_characters = -1
		return
	advance()

func _index_of(id: String) -> int:
	for i: int in beats.size():
		if str(beats[i].get("id", "")) == id:
			return i
	return beats.size()

func _eligible(beat: Dictionary) -> bool:
	if not beat.has("if_flag"):
		return true
	return str(story_flags.get(str(beat["if_flag"]), "")) == str(beat.get("if_value", ""))

func _next_eligible(from: int) -> int:
	for i: int in range(maxi(0, from), beats.size()):
		if _eligible(beats[i]):
			return i
	return -1

func _go_to(index: int) -> void:
	var found: int = _next_eligible(index)
	if found < 0:
		_finish_beats()
		return
	beat_index = found
	var beat: Dictionary = beats[found]
	var who: String = str(beat.get("speaker", ""))
	var side: String = str(beat.get("side", "left" if who == _main_npc else "right"))
	name_plate.visible = not who.is_empty()
	speaker.text = who
	if not who.is_empty():
		current_side = side
		_set_portrait(side, str(beat.get("portrait", who)))
		portrait_frame.modulate = Color.WHITE if side == "left" else INACTIVE
		right_frame.modulate = Color.WHITE if side == "right" else INACTIVE
	else:
		# Lời kể: cả hai chân dung lùi về sau.
		portrait_frame.modulate = INACTIVE
		right_frame.modulate = INACTIVE
	var text: String = str(beat.get("text", ""))
	_set_text(text)
	beat_log.append("%s|%s|%s" % [who, side if not who.is_empty() else "", text])
	for child: Node in beat_row.get_children():
		beat_row.remove_child(child)
		child.queue_free()
	var options: Array = beat.get("choices", [])
	if options.is_empty():
		var skip_button := Button.new()
		skip_button.name = "Skip"
		skip_button.text = "Bỏ qua"
		skip_button.theme_type_variation = &"GhostButton"
		skip_button.custom_minimum_size = Vector2(200, 84)
		skip_button.pressed.connect(skip)
		beat_row.add_child(skip_button)
		next_button = Button.new()
		next_button.name = "Next"
		next_button.text = "Tiếp ▸"
		next_button.theme_type_variation = &"PrimaryButton"
		next_button.custom_minimum_size = Vector2(260, 84)
		next_button.pressed.connect(_on_next_pressed)
		beat_row.add_child(next_button)
		return
	next_button = null
	for i: int in options.size():
		var option: Dictionary = options[i]
		var button := Button.new()
		button.name = "Choice%d" % i
		var tag: String = str(option.get("tag", ""))
		button.text = (tag + " · " if not tag.is_empty() else "") + str(option.get("text", ""))
		button.theme_type_variation = &"ChoiceButton"
		button.custom_minimum_size = Vector2(420, 84)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(i))
		beat_row.add_child(button)

func _finish_beats() -> void:
	beat_index = -1
	beats = []
	beat_row.hide()
	beats_finished.emit()
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if _final_text.is_empty():
		_accept()
		return
	# Về trang gốc của nhiệm vụ (chữ dialogue_start/complete + nút cũ).
	name_plate.show()
	speaker.text = _final_speaker
	current_side = "left"
	portrait_frame.modulate = Color.WHITE
	right_frame.modulate = INACTIVE
	_set_text(_final_text)
	choices.show()

func _set_portrait(side: String, key: String) -> void:
	if str(portrait_keys.get(side, "")) == key and (side == "left" or right_frame.visible):
		return
	portrait_keys[side] = key
	var frame: PanelContainer = portrait_frame if side == "left" else right_frame
	frame.show()
	if side == "right":
		text_label.custom_minimum_size.x = 800  # hai chân dung: thu cột chữ cho vừa khung 1400
	var face: TextureRect = null
	for child: Node in frame.get_children():
		if child is TextureRect:
			face = child
	if face == null:
		face = _face_rect()
		frame.add_child(face)
	face.texture = null
	face.modulate = Color.WHITE
	var found: Variant = portrait_lookup.call(key) if portrait_lookup.is_valid() else {}
	if found is Dictionary and (found as Dictionary).get("node") is Node3D:
		var node: Node3D = found["node"]
		if is_instance_valid(node) and node.is_inside_tree():
			face.modulate = found.get("tint", Color.WHITE)
			NpcFace.apply(face, str(found.get("key", key)), node)
			return
	_apply_model_face(face, key)

func _apply_model_face(face: TextureRect, key: String) -> void:
	var spec: Array = PORTRAIT_MODELS.get(key, ["res://assets/kaykit/adventurers/characters/Mage.glb", "", Color.WHITE])
	face.modulate = spec[2]
	var model := KayKitCharacter.new()
	model.configure(str(spec[0]), str(spec[1]))
	model.play("Idle_B")
	NpcFace.apply(face, "story:" + key, model, true)
