extends Control
## Trình chạy cốt truyện kiểu visual novel.
##
## Định dạng kịch bản (data/story/*.json) — mảng các lệnh:
##   { "bg": "forest" }                                   đổi bối cảnh (preset SkyBackground)
##   { "show": "lyra", "slot": "left|center|right" }      nhân vật xuất hiện
##   { "move": "lyra", "slot": "right" }                  di chuyển nhân vật
##   { "hide": "lyra" }                                   nhân vật rời cảnh
##   { "say": "lyra", "text": "..." }                     thoại ("say": "" = người dẫn chuyện), hỗ trợ BBCode
##   { "choice": [ { "text": "...", "goto": "nhan", "set": { "flag": 1 } } ] }
##   { "label": "nhan" }  /  { "goto": "nhan" }
##   { "set": { "flag": 1 } }                             cộng dồn giá trị flag
##   { "if": "flag", "gte": 1, "goto": "nhan" }
##   { "end": true }

const SLOT_X := {"left": 0.24, "center": 0.5, "right": 0.76}
const PORTRAIT_SIZE := Vector2(720, 1000)
const BASE_CPS := 38.0  # ký tự / giây ở tốc độ 1.0x

@onready var sky: SkyBackground = %Sky
@onready var stage: Control = %Stage
@onready var text_label: RichTextLabel = %Text
@onready var name_plate: PanelContainer = %NamePlate
@onready var speaker_label: Label = %Speaker
@onready var next_icon: Control = %NextIcon
@onready var choices_box: VBoxContainer = %Choices
@onready var dialogue: Control = %Dialogue
@onready var controls: HBoxContainer = %Controls

var chapter: Dictionary = {}
var script_data: Array = []
var ip := 0
var labels := {}
var portraits := {}    # id -> CharacterPortrait
var history: Array = []  # [[speaker_name, text], ...]

var typing := false
var waiting_choice := false
var busy := true   # đang chiếu title card / kết thúc
var auto_mode := false
var skip_mode := false
var ui_hidden := false

var _type_progress := 0.0
var _auto_timer := 0.0
var _auto_btn: Button
var _skip_btn: Button
var _t := 0.0


func _ready() -> void:
	var chapter_id: String = Router.params.get("chapter", "ch01")
	chapter = GameData.chapter(chapter_id)
	script_data = GameData.story(chapter.get("file", ""))
	for i in script_data.size():
		if script_data[i].has("label"):
			labels[script_data[i]["label"]] = i
	sky.preset = chapter.get("bg", "night_sky")
	_build_controls()
	dialogue.modulate.a = 0.0
	text_label.text = ""
	name_plate.visible = false
	await _play_chapter_card()
	busy = false
	create_tween().tween_property(dialogue, "modulate:a", 1.0, 0.3)
	_step()


# ---------------- UI ----------------
func _build_controls() -> void:
	_auto_btn = _ctrl_button("auto", "Auto", _toggle_auto)
	_skip_btn = _ctrl_button("skip", "Tua", _toggle_skip)
	_ctrl_button("log", "Nhật ký", _open_log)
	_ctrl_button("eye", "Ẩn", _toggle_hide)
	_ctrl_button("back", "Thoát", _confirm_exit)


func _ctrl_button(icon: String, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"IconButton"
	b.custom_minimum_size = Vector2(150, 60)
	b.toggle_mode = icon in ["auto", "skip"]
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.add_child(VectorIcon.make(icon, 26))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	row.add_child(l)
	b.add_child(row)
	b.pressed.connect(cb)
	controls.add_child(b)
	return b


func _play_chapter_card() -> void:
	var card: Control = %ChapterCard
	%Eyebrow.text = "CHƯƠNG %d" % chapter.get("number", 1)
	%CardTitle.text = chapter.get("title", "")
	card.visible = true
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.4)
	tw.tween_property(card, "modulate:a", 0.0, 0.6)
	await tw.finished
	card.visible = false


# ---------------- Runner ----------------
func _step() -> void:
	while ip < script_data.size():
		var cmd: Dictionary = script_data[ip]
		ip += 1
		if cmd.has("label"):
			continue
		elif cmd.has("bg"):
			sky.transition_to(cmd["bg"], 0.15 if skip_mode else 0.8)
		elif cmd.has("show"):
			_show(cmd["show"], cmd.get("slot", "center"))
		elif cmd.has("move"):
			_move(cmd["move"], cmd.get("slot", "center"))
		elif cmd.has("hide"):
			_hide(cmd["hide"])
		elif cmd.has("set"):
			_apply_set(cmd["set"])
		elif cmd.has("goto") and not cmd.has("if"):
			ip = labels.get(cmd["goto"], ip)
		elif cmd.has("if"):
			if float(GameState.get_flag(cmd["if"], 0)) >= float(cmd.get("gte", 1)):
				ip = labels.get(cmd["goto"], ip)
		elif cmd.has("say"):
			_say(cmd["say"], cmd.get("text", ""))
			return
		elif cmd.has("choice"):
			_show_choices(cmd["choice"])
			return
		elif cmd.has("end"):
			_finish()
			return
	_finish()


func _say(speaker_id: String, text: String) -> void:
	if speaker_id == "":
		name_plate.visible = false
		text_label.text = "[color=#C9CFDD][i]%s[/i][/color]" % text
	else:
		var c := GameData.character(speaker_id)
		name_plate.visible = true
		speaker_label.text = c.name
		text_label.text = text
	for id in portraits:
		portraits[id].dimmed = speaker_id != "" and id != speaker_id
	history.append([GameData.character(speaker_id).name if speaker_id != "" else "", text])
	text_label.visible_characters = 0
	_type_progress = 0.0
	typing = true
	_auto_timer = 0.0
	next_icon.visible = false


func _complete_line() -> void:
	typing = false
	text_label.visible_characters = -1
	next_icon.visible = true
	_auto_timer = 0.0


func _advance() -> void:
	if busy or waiting_choice:
		return
	if typing:
		_complete_line()
	else:
		_step()


func _process(delta: float) -> void:
	_t += delta
	next_icon.modulate.a = 0.5 + 0.5 * sin(_t * 4.0)
	if typing:
		var speed := BASE_CPS * float(GameState.get_setting("text_speed"))
		if skip_mode:
			speed = 2000.0
		_type_progress += delta * speed
		text_label.visible_characters = int(_type_progress)
		if text_label.visible_characters >= text_label.get_total_character_count():
			_complete_line()
	elif not busy and not waiting_choice and (auto_mode or skip_mode):
		_auto_timer += delta
		var wait := 0.08 if skip_mode else float(GameState.get_setting("auto_delay"))
		if _auto_timer >= wait:
			_auto_timer = 0.0
			_step()


func _gui_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not tapped:
		return
	accept_event()
	if ui_hidden:
		_toggle_hide()
		return
	if skip_mode:
		_set_skip(false)
		return
	_advance()


func _unhandled_input(event: InputEvent) -> void:
	# Phím tắt khi test trên PC
	if event.is_action_pressed("ui_accept"):
		_advance()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_CTRL:
		_set_skip(true)


# ---------------- Choices ----------------
func _show_choices(options: Array) -> void:
	waiting_choice = true
	_set_skip(false)
	for c in choices_box.get_children():
		c.queue_free()
	var i := 0
	for opt in options:
		var b := Button.new()
		b.theme_type_variation = &"ChoiceButton"
		b.text = opt["text"]
		b.custom_minimum_size = Vector2(960, 96)
		var o: Dictionary = opt
		b.pressed.connect(func(): _pick_choice(o))
		choices_box.add_child(b)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
		i += 1
	choices_box.visible = true


func _pick_choice(opt: Dictionary) -> void:
	choices_box.visible = false
	waiting_choice = false
	history.append(["", "» " + str(opt["text"])])
	if opt.has("set"):
		_apply_set(opt["set"])
	if opt.has("goto"):
		ip = labels.get(opt["goto"], ip)
	_step()


func _apply_set(d: Dictionary) -> void:
	for k in d:
		GameState.set_flag(k, float(GameState.get_flag(k, 0)) + float(d[k]))


# ---------------- Portraits ----------------
func _slot_pos(slot: String) -> Vector2:
	var vp := size
	return Vector2(vp.x * SLOT_X.get(slot, 0.5) - PORTRAIT_SIZE.x * 0.5, vp.y - PORTRAIT_SIZE.y + 60)


func _show(id: String, slot: String) -> void:
	if portraits.has(id):
		_move(id, slot)
		return
	var p := CharacterPortrait.new()
	p.character_id = id
	p.tint = Color(GameData.character(id).get("color", "#6FE3FF"))
	p.size = PORTRAIT_SIZE
	var target := _slot_pos(slot)
	p.position = target + Vector2(0, 40)
	p.modulate.a = 0.0
	stage.add_child(p)
	portraits[id] = p
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.35)
	tw.tween_property(p, "position", target, 0.45)


func _move(id: String, slot: String) -> void:
	if not portraits.has(id):
		_show(id, slot)
		return
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT) \
		.tween_property(portraits[id], "position", _slot_pos(slot), 0.5)


func _hide(id: String) -> void:
	if not portraits.has(id):
		return
	var p: Control = portraits[id]
	portraits.erase(id)
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


# ---------------- Controls ----------------
func _toggle_auto() -> void:
	auto_mode = _auto_btn.button_pressed
	if auto_mode:
		_set_skip(false)


func _toggle_skip() -> void:
	_set_skip(_skip_btn.button_pressed)


func _set_skip(on: bool) -> void:
	skip_mode = on
	_skip_btn.set_pressed_no_signal(on)
	if on:
		auto_mode = false
		_auto_btn.set_pressed_no_signal(false)


func _toggle_hide() -> void:
	ui_hidden = not ui_hidden
	var a := 0.0 if ui_hidden else 1.0
	var tw := create_tween().set_parallel()
	tw.tween_property(dialogue, "modulate:a", a, 0.2)
	tw.tween_property(controls, "modulate:a", a, 0.2)
	tw.tween_property($Shade, "modulate:a", a, 0.2)


func _open_log() -> void:
	var p := ModalPopup.open(self, "Nhật Ký Hội Thoại", 1300)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 620)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	scroll.add_child(list)
	for entry in history:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		if entry[0] != "":
			var n := Label.new()
			n.text = entry[0]
			n.theme_type_variation = &"GoldLabel"
			row.add_child(n)
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		t.fit_content = true
		t.scroll_active = false
		t.text = entry[1]
		t.add_theme_font_size_override("normal_font_size", 26)
		row.add_child(t)
		list.add_child(row)
	p.add_action("Đóng", Callable(), true)
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _confirm_exit() -> void:
	var was_auto := auto_mode
	auto_mode = false
	_set_skip(false)
	var p := ModalPopup.confirm(self, "Rời cốt truyện?", "Tiến trình chương này sẽ không được lưu.",
		func(): Router.go("chapters"), "Rời đi", "Ở lại")
	p.closed.connect(func():
		auto_mode = was_auto
		_auto_btn.set_pressed_no_signal(was_auto))


# ---------------- End ----------------
func _finish() -> void:
	if busy:
		return
	busy = true
	auto_mode = false
	_set_skip(false)
	var id: String = chapter.get("id", "")
	var first_clear := not GameState.is_chapter_cleared(id)
	var reward: Dictionary = chapter.get("reward", {})
	if first_clear:
		if reward.has("crystal"):
			GameState.add_currency("crystal", int(reward.crystal))
		if reward.has("exp"):
			GameState.add_exp(int(reward.exp))
		GameState.clear_chapter(id, chapter.get("next", ""))
	else:
		GameState.save_game()

	create_tween().tween_property(dialogue, "modulate:a", 0.0, 0.3)
	var p := ModalPopup.open(self, "Hoàn Thành Chương %d" % chapter.get("number", 1), 760)
	var sub := Label.new()
	sub.text = chapter.get("title", "")
	sub.theme_type_variation = &"GoldLabel"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.body.add_child(sub)
	if first_clear and not reward.is_empty():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 40)
		for item in [["gem", "crystal", "Tinh thể"], ["star", "exp", "EXP"]]:
			if not reward.has(item[1]):
				continue
			var cell := VBoxContainer.new()
			var ic := VectorIcon.make(item[0], 72)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(ic)
			var l := Label.new()
			l.text = "%s ×%d" % [item[2], reward[item[1]]]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(l)
			row.add_child(cell)
		p.body.add_child(row)
	else:
		var l := Label.new()
		l.text = "Đã nhận thưởng lần đầu trước đó."
		l.theme_type_variation = &"MutedLabel"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.body.add_child(l)
	p.add_action("Tiếp tục", Callable(), true)
	p.closed.connect(func(): Router.go("chapters"))
