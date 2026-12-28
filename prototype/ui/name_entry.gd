class_name NameEntry
extends Control
## Màn đặt tên nhân vật (sau khi chọn lớp, hoặc lần đầu tải save cũ chưa có tên).
## Tối đa 16 ký tự; nút "Ngẫu nhiên" gợi ý tên kiểu fantasy phương Tây.

signal confirmed(player_name: String)

const MAX_LENGTH := 16
const NameFilter := preload("res://prototype/net/name_filter.gd")
const FIRST := ["Aren", "Lyss", "Kael", "Mira", "Dorin", "Elara", "Tobin", "Seren", "Rowan", "Isolde", "Garrick", "Nyra",
    "Bran", "Talia", "Orrin", "Vesper", "Corin", "Ilsa", "Fenwick", "Aveline", "Thorne", "Wren", "Edric", "Liora"]
const EPITHET := ["Gió Lam", "Sao Rơi", "Bạch Triều", "Tro Bạc", "Đá Xám", "Lửa Sớm", "Mây Bắc", "Trăng Non"]

var _input: LineEdit
var _confirm: Button
var _hint: Label


static func open(host: Node, character_name: String, initial: String = "") -> NameEntry:
    var entry := NameEntry.new()
    entry.name = "NameEntry"
    entry.process_mode = Node.PROCESS_MODE_ALWAYS
    host.add_child(entry)
    entry._build(character_name, initial)
    return entry


func _build(character_name: String, initial: String) -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color(0.05, 0.04, 0.08, 0.72)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(820, 0)
    panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(36))
    center.add_child(panel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 22)
    panel.add_child(col)
    var title := CozyTheme.label_style(Label.new(), 46, CozyTheme.INK, true, 0)
    title.text = "Đặt tên nhân vật"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title)
    var sub := CozyTheme.label_style(Label.new(), 26, CozyTheme.INK_SOFT, false, 0)
    sub.text = "Lớp: %s · Tên sẽ hiện trên khung nhân vật." % character_name
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(sub)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    col.add_child(row)
    _input = LineEdit.new()
    _input.name = "NameInput"
    _input.max_length = MAX_LENGTH
    _input.placeholder_text = "Nhập tên (tối đa %d ký tự)" % MAX_LENGTH
    _input.custom_minimum_size = Vector2(0, 88)
    _input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _input.add_theme_font_size_override("font_size", 34)
    _input.text = initial
    _input.text_changed.connect(func(_t: String) -> void: _validate())
    _input.text_submitted.connect(func(_t: String) -> void: _submit())
    row.add_child(_input)
    var random := Button.new()
    random.name = "RandomName"
    random.text = "Ngẫu nhiên"
    random.theme_type_variation = &"GhostButton"
    random.custom_minimum_size = Vector2(200, 88)
    random.add_theme_font_size_override("font_size", 26)
    random.pressed.connect(func() -> void:
        _input.text = random_name()
        _validate())
    row.add_child(random)
    _hint = CozyTheme.label_style(Label.new(), 22, CozyTheme.BAD, false, 0)
    _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_hint)
    _confirm = Button.new()
    _confirm.name = "ConfirmName"
    _confirm.text = "BẮT ĐẦU HÀNH TRÌNH"
    _confirm.theme_type_variation = &"PrimaryButton"
    _confirm.custom_minimum_size = Vector2(0, 96)
    _confirm.add_theme_font_size_override("font_size", 30)
    _confirm.pressed.connect(_submit)
    col.add_child(_confirm)
    if _input.text.is_empty():
        _input.text = random_name()
    _validate()


static func random_name() -> String:
    var first: String = FIRST[randi() % FIRST.size()]
    # Biệt hiệu theo ngôn ngữ đang chơi; ghép vào mà dài quá ô tên thì chỉ dùng tên.
    var full: String = "%s %s" % [first, Loc.t(EPITHET[randi() % EPITHET.size()])]
    return first if randf() < 0.5 or full.length() > MAX_LENGTH else full


static func clean(value: String) -> String:
    var text: String = value.strip_edges()
    while text.contains("  "):
        text = text.replace("  ", " ")
    return text.left(MAX_LENGTH)


func _validate() -> bool:
    var text: String = clean(_input.text)
    var ok: bool = text.length() >= 2
    _hint.text = "" if ok else "Tên cần ít nhất 2 ký tự"
    if ok and not NameFilter.allowed(text):
        ok = false
        _hint.text = "Tên này không dùng được, hãy chọn tên khác"
    _confirm.disabled = not ok
    return ok


func _submit() -> void:
    if not _validate():
        return
    confirmed.emit(clean(_input.text))
    queue_free()
