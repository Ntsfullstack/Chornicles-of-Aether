extends RefCounted
## Bảng tên NPC dùng chung, cỡ CỐ ĐỊNH trên màn hình (như nhãn quái) và không đổi theo NPC phóng to/thu nhỏ.
## Từ dưới lên: chức danh → tên → câu thoại (village_resident.gd) → dấu !/? (prototype_main.gd). Các tầng cùng một
## điểm neo và chỉ lệch nhau bằng `offset`, nên không đè nhau ở mọi góc máy.
##   const NameTag := preload("res://prototype/world/name_tag.gd")
##   NameTag.attach(npc, "Aelin", "Trinh sát Elf", 2.7)   # 2.7 m trên mặt đất

const PIXEL := 0.0008
const NAME_SIZE := 30
const TITLE_SIZE := 23
const SPEECH_SIZE := 24
const TITLE_COLOR := Color("#FFD98A")
const VISIBLE_RANGE := 25.0


## `height` tính bằng mét thật; gọi SAU khi đã đặt npc.scale.
static func attach(npc: Node3D, who: String, title: String, height: float) -> Label3D:
	var scale_y: float = maxf(npc.scale.y, 0.01)
	var tag := Label3D.new()
	tag.name = "NameTag"
	tag.text = who
	style(tag, NAME_SIZE, CozyTheme.CREAM)
	tag.position.y = height / scale_y
	tag.scale = Vector3.ONE / scale_y
	tag.visibility_range_end = VISIBLE_RANGE
	npc.add_child(tag)
	if not title.is_empty():
		var under := Label3D.new()
		under.name = "Title"
		under.text = title
		style(under, TITLE_SIZE, TITLE_COLOR)
		under.offset.y = -30.0
		under.visibility_range_end = VISIBLE_RANGE
		tag.add_child(under)
	if "speech_offset" in npc:
		npc.set("speech_offset", height / scale_y)
	return tag


## Câu thoại: mọc lên trên tên, tự xuống dòng.
static func style_speech(label: Label3D) -> void:
	style(label, SPEECH_SIZE, Color.WHITE)
	label.width = 420.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.offset.y = 24.0
	label.no_depth_test = true  # chỉ một người nói mỗi lúc, đứng sát người chơi: đừng để cây/mái nhà che chữ
	label.render_priority = 8
	label.outline_render_priority = 7


static func style(label: Label3D, size_px: int, color: Color) -> void:
	label.font = CozyTheme.font(false, 800)
	label.font_size = size_px
	label.pixel_size = PIXEL
	label.fixed_size = true
	label.outline_size = roundi(size_px * 0.32)
	label.modulate = color
	label.outline_modulate = CozyTheme.OUTLINE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
