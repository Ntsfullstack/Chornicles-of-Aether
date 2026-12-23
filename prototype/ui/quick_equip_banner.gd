extends PanelContainer
## Đợt A3 — Thẻ "Mặc ngay": nhặt được trang bị tốt hơn đồ đang mặc (hoặc ô trống) thì hiện 8 giây ở góc
## phải dưới (trên cụm nút chiến đấu): icon + mũi tên xanh +ATK/+HP + nút 1 chạm mặc luôn.
## Nhặt liên tiếp nhiều món: món mới nhất đè lên món cũ và đếm lại 8 giây (không xếp chồng nhiều thẻ).

signal equipped(slot: String, entry: Dictionary)

const SHOW_SECONDS: float = 8.0
const STAT_NAMES: Dictionary = {"atk": "ATK", "hp": "HP", "armor": "Giáp", "mana": "Mana", "dodge": "Né", "crit": "Chí mạng"}

var stats: CharacterStats
var entry: Dictionary = {}
var time_left: float = 0.0
var _icon_host: Control
var _name_label: Label
var _gain_label: Label
var _equip_button: Button


func setup(character_stats: CharacterStats) -> void:
    stats = character_stats
    name = "QuickEquipBanner"
    mouse_filter = Control.MOUSE_FILTER_STOP
    add_theme_stylebox_override("panel", CozyTheme.parchment_panel(16))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    add_child(row)
    _icon_host = Control.new()
    _icon_host.custom_minimum_size = Vector2(76, 76)
    _icon_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(_icon_host)
    var text_col := VBoxContainer.new()
    text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text_col.add_theme_constant_override("separation", 2)
    row.add_child(text_col)
    _name_label = CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, true, 0)
    _name_label.clip_text = true
    _name_label.custom_minimum_size.x = 220
    text_col.add_child(_name_label)
    _gain_label = CozyTheme.label_style(Label.new(), 22, CozyTheme.GOOD, true, 0)
    _gain_label.name = "Gain"
    _gain_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # đã ghép từ chuỗi dịch sẵn
    text_col.add_child(_gain_label)
    _equip_button = Button.new()
    _equip_button.name = "EquipNow"
    _equip_button.text = "Mặc ngay"
    _equip_button.theme_type_variation = &"PrimaryButton"
    _equip_button.custom_minimum_size = Vector2(150, 76)
    _equip_button.pressed.connect(equip_now)
    row.add_child(_equip_button)
    visible = false


## Đưa món vừa nhặt lên thẻ (đè món đang hiện). gain = SmartBadges.gear_gain(...).
func offer(new_entry: Dictionary, gain: Dictionary) -> void:
    entry = new_entry
    time_left = SHOW_SECONDS
    for child: Node in _icon_host.get_children():
        child.queue_free()
    var item: ItemData = new_entry.item
    var portrait: Control = ItemPortrait.make(item, 76)
    _icon_host.add_child(portrait)
    _name_label.text = CharacterStats.entry_name(new_entry)
    var parts: Array[String] = []
    var diff: Dictionary = gain.get("diff", {})
    for key: String in ["atk", "hp", "armor", "dodge", "crit", "mana"]:
        var delta: float = float(diff.get(key, 0.0))
        if delta > 0.05 and parts.size() < 2:
            var amount: String = ("%.1f" % delta) if key in ["dodge", "crit"] else str(roundi(delta))
            parts.append("▲ +%s %s" % [amount, Loc.t(str(STAT_NAMES[key]))])
    if parts.is_empty():
        parts.append(Loc.t("▲ Ô trống · mặc ngay"))
    _gain_label.text = "  ".join(parts)
    modulate.a = 1.0
    visible = true


func equip_now() -> void:
    if stats == null or entry.is_empty() or stats.inventory_index(entry) < 0:
        dismiss()
        return
    var slot: String = stats.equip(entry)
    var worn: Dictionary = entry
    dismiss()
    if not slot.is_empty():
        equipped.emit(slot, worn)


func dismiss() -> void:
    entry = {}
    time_left = 0.0
    visible = false


func _process(delta: float) -> void:
    if not visible:
        return
    # Món đã bị bán/mặc từ túi đồ thì gỡ thẻ.
    if entry.is_empty() or stats == null or stats.inventory_index(entry) < 0:
        dismiss()
        return
    time_left -= delta
    if time_left <= 0.0:
        dismiss()
    elif time_left < 0.6:
        modulate.a = time_left / 0.6
