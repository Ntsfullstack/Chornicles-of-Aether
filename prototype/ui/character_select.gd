class_name CharacterSelect
extends Control
## Màn hình chọn class (theme "gỗ + giấy da").
## Bố cục: cột thẻ class bên trái · bệ xem nhân vật 3D ở giữa · bảng giấy da thông tin bên phải.

signal confirmed(character_id: String)

const ICONS := "res://assets/icons/game-icons/"
const CLASS_ICONS := {
    "rogue": "skill_jump_slash", "knight": "stat_armor", "mage": "stat_mana",
    "ranger": "skill_attack", "barbarian": "attr_str",
}
const LOCK_ICON := "res://assets/icons/game-icons/ui_lock.svg"
const Release := preload("res://prototype/rpg/release_gate.gd")
const SLOT_TAGS := ["KỸ NĂNG 1", "KỸ NĂNG 2", "", "", "CHIÊU CUỐI"]
const ATTR_MAX := 10.0

var selected_id := "rogue"
var preview: CharacterPreview
var title_label: Label
var role_label: Label
var desc_label: Label
var weapon_label: Label
var difficulty_row: HBoxContainer
var attr_bars := {}
var skill_list: VBoxContainer
var confirm_button: Button
var cards: VBoxContainer
## Nút "Thử chiêu" dưới bệ xoay: phát động tác kỹ năng đặc trưng + VFX nhỏ của lớp đang chọn.
var try_button: Button

static func open(host: Node, initial_id := "rogue") -> CharacterSelect:
    var menu := CharacterSelect.new()
    menu.selected_id = initial_id if CharacterDB.exists(initial_id) and Release.character(initial_id) else "rogue"
    host.add_child(menu)
    return menu

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme = CozyTheme.get_theme()
    process_mode = Node.PROCESS_MODE_ALWAYS
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build()
    _select(selected_id)

# ---------------------------------------------------------------- dựng khung

func _build() -> void:
    var backdrop := EntryBackdrop.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(backdrop)
    var margin := SafeArea.new()
    margin.base_margin = Vector4(48, 28, 48, 32)
    margin.combine_max = true
    add_child(margin)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 18)
    margin.add_child(root)
    root.add_child(_header())
    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 28)
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(body)
    body.add_child(_card_column())
    body.add_child(_stage())
    body.add_child(_info_panel())
    # Lớp của bản sau vẫn hiện (xếp cuối, có ổ khoá): xem và thử chiêu được, chưa chơi được.
    for locked: bool in [false, true]:
        for id: String in CharacterDB.ORDER:
            if Release.character(id) != locked:
                cards.add_child(_card(id))

func _header() -> Control:
    var center := CenterContainer.new()
    var ribbon := PanelContainer.new()
    ribbon.add_theme_stylebox_override("panel", CozyTheme.wood_panel(18))
    center.add_child(ribbon)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", -4)
    ribbon.add_child(col)
    var heading := CozyTheme.label_style(Label.new(), 44, CozyTheme.CREAM, true, 9)
    heading.text = "CHỌN NGƯỜI ĐỒNG HÀNH"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(heading)
    var sub := CozyTheme.label_style(Label.new(), 20, CozyTheme.PARCHMENT, false, 0)
    sub.text = "Mỗi lối chơi là một cách đối mặt với bóng tối dưới Hải Đăng"
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(sub)
    return center

func _card_column() -> Control:
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 455
    panel.add_theme_stylebox_override("panel", CozyTheme.wood_panel(20))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    panel.add_child(col)
    var cap := CozyTheme.label_style(Label.new(), 24, CozyTheme.CREAM, true, 6)
    cap.text = "LỐI CHƠI"
    cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(cap)
    cards = VBoxContainer.new()
    cards.add_theme_constant_override("separation", 12)
    cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cards.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_child(cards)
    return panel

func _stage() -> Control:
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 4)
    preview = CharacterPreview.new()
    preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
    preview.custom_minimum_size = Vector2(420, 520)
    col.add_child(preview)
    col.add_child(_try_skill_row())
    title_label = CozyTheme.label_style(Label.new(), 52, CozyTheme.CREAM, true, 12)
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title_label)
    var tag_center := CenterContainer.new()
    col.add_child(tag_center)
    var tag := PanelContainer.new()
    tag.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(10))
    tag_center.add_child(tag)
    var tag_row := HBoxContainer.new()
    tag_row.add_theme_constant_override("separation", 18)
    tag.add_child(tag_row)
    role_label = CozyTheme.label_style(Label.new(), 24, CozyTheme.WOOD_DARK, true, 0)
    tag_row.add_child(role_label)
    var diff_cap := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
    diff_cap.text = "Độ khó"
    tag_row.add_child(diff_cap)
    difficulty_row = HBoxContainer.new()
    difficulty_row.add_theme_constant_override("separation", 6)
    difficulty_row.alignment = BoxContainer.ALIGNMENT_CENTER
    tag_row.add_child(difficulty_row)
    var hint := CozyTheme.label_style(Label.new(), 18, CozyTheme.PARCHMENT, false, 4)
    hint.text = "Kéo ngang để xoay nhân vật"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.modulate.a = 0.8
    col.add_child(hint)
    return col

## Hàng nút "Thử chiêu" ngay dưới bệ xem nhân vật.
func _try_skill_row() -> Control:
    var center := CenterContainer.new()
    try_button = Button.new()
    try_button.name = "TrySkillButton"
    try_button.text = "Thử chiêu"
    try_button.custom_minimum_size = Vector2(260, 64)
    try_button.focus_mode = Control.FOCUS_NONE
    try_button.add_theme_font_size_override("font_size", 26)
    try_button.pressed.connect(_try_skill)
    center.add_child(try_button)
    return center

func _try_skill() -> void:
    var accent: Color = CharacterDB.get_def(selected_id).get("accent", CozyTheme.AMBER)
    preview.play_showcase(selected_id, accent)

func _info_panel() -> Control:
    var col := VBoxContainer.new()
    col.custom_minimum_size.x = 740
    col.add_theme_constant_override("separation", 14)
    var paper := PanelContainer.new()
    paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
    paper.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(26))
    col.add_child(paper)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 7)
    paper.add_child(box)
    desc_label = CozyTheme.label_style(Label.new(), 21, CozyTheme.INK, false, 0)
    desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc_label.custom_minimum_size.y = 84
    box.add_child(desc_label)
    box.add_child(_section("CHỈ SỐ GỐC"))
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 22)
    grid.add_theme_constant_override("v_separation", 8)
    box.add_child(grid)
    for attr in CharacterStats.ATTRIBUTES:
        grid.add_child(_attr_row(attr))
    box.add_child(_section("VŨ KHÍ KHỞI ĐẦU"))
    weapon_label = CozyTheme.label_style(Label.new(), 22, CozyTheme.WOOD_DARK, true, 0)
    box.add_child(weapon_label)
    box.add_child(_section("BỘ KỸ NĂNG"))
    skill_list = VBoxContainer.new()
    skill_list.add_theme_constant_override("separation", 6)
    box.add_child(skill_list)
    confirm_button = Button.new()
    confirm_button.text = "BẮT ĐẦU HÀNH TRÌNH"
    confirm_button.theme_type_variation = &"PrimaryButton"
    confirm_button.custom_minimum_size.y = 84
    confirm_button.add_theme_font_size_override("font_size", 34)
    confirm_button.pressed.connect(func(): confirmed.emit(selected_id))
    col.add_child(confirm_button)
    return col

func _section(text: String) -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var l := CozyTheme.label_style(Label.new(), 19, CozyTheme.AMBER, true, 0)
    l.text = text
    row.add_child(l)
    var line := ColorRect.new()
    line.color = Color(CozyTheme.WOOD, 0.35)
    line.custom_minimum_size.y = 2
    line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(line)
    return row

func _attr_row(attr: String) -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_badge(ICONS + "attr_%s.svg" % attr, CozyTheme.WOOD_DARK, 34))
    var name_l := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK, false, 0)
    name_l.text = CharacterStats.ATTRIBUTE_NAMES[attr]
    name_l.custom_minimum_size.x = 104
    row.add_child(name_l)
    var bar := ProgressBar.new()
    bar.max_value = ATTR_MAX
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(90, 16)
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(CozyTheme.WOOD_DARK, 0.25)
    bg.set_corner_radius_all(8)
    var fill := StyleBoxFlat.new()
    fill.bg_color = CozyTheme.AMBER
    fill.set_corner_radius_all(8)
    bar.add_theme_stylebox_override("background", bg)
    bar.add_theme_stylebox_override("fill", fill)
    row.add_child(bar)
    var val := CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD_DARK, true, 0)
    val.custom_minimum_size.x = 26
    val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(val)
    attr_bars[attr] = [bar, val]
    return row

## Huy hiệu tròn màu + biểu tượng trắng ở giữa.
func _badge(icon_path: String, color: Color, size: float) -> Control:
    var p := Panel.new()
    p.custom_minimum_size = Vector2(size, size)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var sb := StyleBoxFlat.new()
    sb.bg_color = color
    sb.set_corner_radius_all(int(size / 2.0))
    sb.border_color = CozyTheme.OUTLINE
    sb.set_border_width_all(2)
    p.add_theme_stylebox_override("panel", sb)
    if ResourceLoader.exists(icon_path):
        var icon := TextureRect.new()
        icon.texture = load(icon_path)
        icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var pad := size * 0.2
        icon.offset_left = pad
        icon.offset_top = pad
        icon.offset_right = -pad
        icon.offset_bottom = -pad
        p.add_child(icon)
    return p

func _pip(on: bool) -> Control:
    var p := Panel.new()
    p.custom_minimum_size = Vector2(18, 18)
    p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := StyleBoxFlat.new()
    sb.bg_color = CozyTheme.AMBER if on else Color(CozyTheme.WOOD_DARK, 0.18)
    sb.border_color = CozyTheme.OUTLINE if on else Color(CozyTheme.WOOD_DARK, 0.4)
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(9)
    p.add_theme_stylebox_override("panel", sb)
    return p

# ---------------------------------------------------------------- thẻ class

func _card(id: String) -> Button:
    var d := CharacterDB.get_def(id)
    var card := Button.new()
    card.name = id
    card.custom_minimum_size = Vector2(0, 112)
    card.focus_mode = Control.FOCUS_NONE
    card.pressed.connect(func(): _select(id))
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    row.offset_left = 16
    row.offset_right = -14
    row.add_theme_constant_override("separation", 14)
    card.add_child(row)
    var accent: Color = d.get("accent", CozyTheme.AMBER)
    row.add_child(_badge(ICONS + str(CLASS_ICONS.get(id, "skill_attack")) + ".svg", accent.darkened(0.35), 68))
    var text := VBoxContainer.new()
    text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    text.alignment = BoxContainer.ALIGNMENT_CENTER
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.add_theme_constant_override("separation", -2)
    row.add_child(text)
    var n := CozyTheme.label_style(Label.new(), 25, CozyTheme.WOOD_DARK, true, 0)
    n.name = "Name"
    n.text = str(d.name)
    n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    # Tên dài (Tây Ban Nha, Bồ Đào Nha…): thu chữ cho vừa thẻ thay vì cắt.
    var room: float = 295.0 if Release.character(id) else 262.0
    var wide: float = n.get_theme_font("font").get_string_size(Loc.t(n.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
    if wide > room:
        n.add_theme_font_size_override("font_size", maxi(18, int(25.0 * room / wide)))
    text.add_child(n)
    var r := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
    r.text = str(d.role) if Release.character(id) else "Sắp ra mắt"
    text.add_child(r)
    var pips := HBoxContainer.new()
    pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pips.add_theme_constant_override("separation", 4)
    for i in 3:
        var pip := _pip(i < int(d.difficulty))
        pip.custom_minimum_size = Vector2(12, 12)
        pips.add_child(pip)
    text.add_child(pips)
    if not Release.character(id):
        var lock := _badge(LOCK_ICON, CozyTheme.WOOD_DARK, 34)
        row.add_theme_constant_override("separation", 8)  # nhường chỗ cho tên dài
        lock.name = "Lock"
        row.add_child(lock)
    return card

func _style_card(card: Button, selected: bool) -> void:
    var d := CharacterDB.get_def(String(card.name))
    var accent: Color = d.get("accent", CozyTheme.AMBER)
    var normal := CozyTheme.slot_box(accent.darkened(0.25) if selected else Color(CozyTheme.WOOD_DARK, 0.55), selected)
    if selected:
        normal.bg_color = Color("#FFF4DC")
    else:
        normal.bg_color = Color("#E9D7AE")
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#F6E8C8")
    for s in ["normal", "focus", "disabled"]:
        card.add_theme_stylebox_override(s, normal)
    card.add_theme_stylebox_override("hover", hover)
    card.add_theme_stylebox_override("pressed", normal)
    card.modulate = Color.WHITE if selected else Color(1, 1, 1, 0.92)
    if not selected and not Release.character(String(card.name)):
        card.modulate = Color(0.72, 0.70, 0.74, 0.92)

# ---------------------------------------------------------------- chọn class

func _select(id: String) -> void:
    selected_id = id if CharacterDB.exists(id) else "rogue"
    var d := CharacterDB.get_def(selected_id)
    var playable: bool = Release.character(selected_id)
    confirm_button.disabled = not playable
    confirm_button.text = "BẮT ĐẦU HÀNH TRÌNH" if playable else "Sắp ra mắt"
    title_label.text = str(d.name)
    role_label.text = "%s  ·  %s" % [d.role, Elements.display_name(str(d.element))]
    desc_label.text = "%s\n%s" % [str(d.get("desc", "")), SkillDB.combo_hint(selected_id)]
    for c in difficulty_row.get_children():
        c.queue_free()
    for i in 3:
        difficulty_row.add_child(_pip(i < int(d.difficulty)))
    var attrs: Dictionary = d.get("base_attributes", {})
    for attr in attr_bars:
        var v := int(attrs.get(attr, 0))
        (attr_bars[attr][0] as ProgressBar).value = v
        (attr_bars[attr][1] as Label).text = str(v)
    var weapon := ItemDB.get_item(str(d.get("starter_item", "")))
    weapon_label.text = weapon.item_name if weapon != null else "—"
    if weapon != null:
        weapon_label.add_theme_color_override("font_color", CozyTheme.RARITY.get(weapon.rarity, CozyTheme.WOOD_DARK))
    _fill_skills(d.get("skills", []))
    preview.setup(d.model, d.texture)
    preview.set_weapon(weapon)
    preview.camera.position = Vector3(0, 1.65, 7.6)
    for card in cards.get_children():
        _style_card(card, card.name == selected_id)

func _fill_skills(ids: Array) -> void:
    for c in skill_list.get_children():
        c.queue_free()
    for i in ids.size():
        var sid := str(ids[i])
        var sd := SkillDB.get_for(sid, selected_id)
        var passive := str(sd.get("kind", "")) == "passive"
        var tag := "NỘI TẠI" if passive else "KỸ NĂNG PHỤ"
        if i < 2 or i == 4:
            tag = SLOT_TAGS[i]
        var icon := str(sd.get("icon", ""))
        if icon == "":
            icon = ICONS + ("skill_ultimate.svg" if i == 4 else ("passive_shadow.svg" if passive else "skill_attack.svg"))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        var col: Color = CozyTheme.AMBER if i == 4 else (Color("#5E7A3A") if passive else CozyTheme.WOOD)
        row.add_child(_badge(icon, col, 46))
        var txt := VBoxContainer.new()
        txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        txt.add_theme_constant_override("separation", -4)
        row.add_child(txt)
        var n := CozyTheme.label_style(Label.new(), 21, CozyTheme.INK, true, 0)
        n.text = str(sd.get("name", sid))
        txt.add_child(n)
        var dl := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
        # Dịch cả câu trước rồi mới bỏ nhãn "Nội tại:"/"Chiêu cuối:" (cắt trước thì không khớp bảng dịch).
        var source := str(sd.get("desc", ""))
        var desc := Loc.t(source)
        if source.begins_with("Nội tại: ") or source.begins_with("Chiêu cuối: "):
            desc = desc.substr(desc.find(":") + 1).strip_edges()
        dl.text = desc.left(1).to_upper() + desc.substr(1)
        dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        dl.custom_minimum_size.x = 100
        txt.add_child(dl)
        var t := CozyTheme.label_style(Label.new(), 16, col.darkened(0.15), true, 0)
        t.text = tag
        row.add_child(t)
        row.add_child(CozyTheme.element_pill(str(sd.get("element", "none")), 15))
        skill_list.add_child(row)
