class_name SkillDB
## Kỹ năng của Lữ Khách. Mỗi kỹ năng nâng tối đa 5 cấp bằng điểm kỹ năng.
## Sát thương kỹ năng = Tấn công × hệ số × (1 + 2% mỗi điểm Trí tuệ).

const ICONS := "res://assets/icons/game-icons/"
const MAX_LEVEL := 5

## id -> định nghĩa. "per_level" là lượng tăng mỗi cấp sau cấp 1.
const DEFS := {
	"jump_slash": {
		"name": "Nhát Chém Sao Rơi", "kind": "active", "button": "skill_one", "icon": ICONS + "skill_jump_slash.svg",
		"unlock_level": 1, "start_level": 1,
		"mult": 1.8, "mult_per_level": 0.25, "cooldown": 5.0, "cooldown_per_level": -0.3, "mana": 15.0, "range": 6.0,
		"desc": "Nhảy tới chém xuống mục tiêu gần nhất.",
	},
	"whirlwind": {
		"element": "metal",
		"name": "Lốc Xoáy Lưỡi Dao", "kind": "active", "button": "skill_two", "icon": ICONS + "skill_whirlwind.svg",
		"unlock_level": 1, "start_level": 1,
		"mult": 1.3, "mult_per_level": 0.2, "cooldown": 7.0, "cooldown_per_level": -0.4, "mana": 20.0, "range": 3.6, "aoe": true,
		"desc": "Xoay người chém mọi kẻ địch xung quanh.",
	},
	"sky_dance": {
		"name": "Vũ Điệu Thiên Không", "kind": "active", "button": "ultimate", "icon": ICONS + "skill_ultimate.svg",
		"unlock_level": 3, "start_level": 0,
		"mult": 3.2, "mult_per_level": 0.5, "cooldown": 25.0, "cooldown_per_level": -2.0, "mana": 50.0, "range": 5.0, "aoe": true,
		"desc": "Chiêu cuối: lốc kiếm liên tục, sát thương lớn lên mọi kẻ địch trong vùng. Mở khoá ở cấp 3.",
	},
	"shadow_step": {
		"name": "Bước Chân Bóng Tối", "kind": "passive", "icon": ICONS + "passive_shadow.svg",
		"unlock_level": 2, "start_level": 0, "dodge_per_level": 2.0,
		"desc": "Nội tại: tăng tỉ lệ né. Mở khoá ở cấp 2.",
	},
	"eagle_eye": {
		"name": "Mắt Ưng", "kind": "passive", "icon": ICONS + "passive_eagle.svg",
		"unlock_level": 2, "start_level": 0, "crit_per_level": 3.0, "crit_dmg_per_level": 0.06,
		"desc": "Nội tại: tăng tỉ lệ và sát thương chí mạng. Mở khoá ở cấp 2.",
	},
}

const ORDER := ["jump_slash", "whirlwind", "sky_dance", "shadow_step", "eagle_eye"]

const CLASS_DEFS := {
	"knight": {
		"shield_bash": {"element": "earth", "name": "Khiên Chấn", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 5.0, "mana": 12.0, "range": 3.0, "aoe": true, "desc": "Đập khiên và làm choáng kẻ địch phía trước."},
		"guard_wall": {"name": "Thành Lũy", "kind": "passive", "unlock_level": 1, "start_level": 0, "armor_per_level": 4.0, "desc": "Tăng Giáp và giảm sát thương khi đang hồi phục sau đòn nặng."},
		"armor_break": {"name": "Phá Giáp", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 3.6, "desc": "Đòn chém nặng làm suy yếu giáp mục tiêu."},
		"aether_oath": {"name": "Lời Thề Aether", "kind": "passive", "unlock_level": 2, "start_level": 0, "block_per_level": 4.0, "desc": "Tăng hiệu quả đỡ đòn và sức chống hất tung."},
		"aether_citadel": {"name": "Thành Trì Aether", "kind": "active", "unlock_level": 3, "start_level": 0, "mult": 3.0, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 40.0, "range": 4.5, "aoe": true, "desc": "Dựng khiên lớn và phản kích trong vùng."}
	},
	"mage": {
		"fire_bolt": {"name": "Hỏa Cầu", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.7, "mult_per_level": 0.25, "cooldown": 2.5, "mana": 10.0, "range": 8.0, "desc": "Bắn một hỏa cầu gây thiêu đốt."},
		"frost_ring": {"element": "water", "name": "Vòng Băng", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.1, "mult_per_level": 0.15, "cooldown": 8.0, "mana": 20.0, "range": 4.0, "aoe": true, "desc": "Tạo vùng băng làm chậm kẻ địch."},
		"aether_beam": {"element": "light", "name": "Tia Aether", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.2, "mult_per_level": 0.3, "cooldown": 9.0, "mana": 26.0, "range": 8.0, "desc": "Tích tụ rồi phóng tia năng lượng."},
		"mana_shield": {"name": "Khiên Mana", "kind": "passive", "unlock_level": 2, "start_level": 0, "mana_per_level": 8.0, "desc": "Tăng Mana tối đa và giảm sát thương nhận khi còn nhiều Mana."},
		"lighthouse_fall": {"name": "Thiên Thạch Hải Đăng", "kind": "active", "unlock_level": 3, "start_level": 0, "mult": 3.4, "mult_per_level": 0.5, "cooldown": 25.0, "mana": 50.0, "range": 6.0, "aoe": true, "desc": "Gọi mưa thiên thạch xuống một vùng lớn."}
	},
	"ranger": {
		"charged_shot": {"name": "Xạ Kích", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.9, "mult_per_level": 0.3, "cooldown": 4.0, "mana": 8.0, "range": 10.0, "desc": "Kéo căng cung để bắn xuyên mục tiêu."},
		"root_trap": {"name": "Bẫy Rễ", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.0, "mult_per_level": 0.15, "cooldown": 9.0, "mana": 14.0, "range": 5.0, "aoe": true, "desc": "Đặt bẫy giữ chân kẻ địch."},
		"multi_shot": {"element": "fire", "name": "Loạn Tiễn", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 10.0, "desc": "Bắn nhiều mũi tên theo hình quạt."},
		"wind_step": {"name": "Bước Gió", "kind": "passive", "unlock_level": 2, "start_level": 0, "speed_per_level": 0.08, "desc": "Tăng tốc độ di chuyển và khoảng cách né."},
		"starfall_barrage": {"name": "Mưa Sao", "kind": "active", "unlock_level": 3, "start_level": 0, "mult": 3.1, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 42.0, "range": 9.0, "aoe": true, "desc": "Gọi loạt mũi tên ánh sao xuống khu vực chỉ định."}
	},
	"barbarian": {
		"heavy_chop": {"element": "metal", "name": "Trảm Nặng", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 5.0, "mana": 10.0, "range": 3.2, "desc": "Chém nặng gây hất lùi."},
		"leap_slam": {"name": "Địa Chấn", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 8.0, "mana": 16.0, "range": 4.0, "aoe": true, "desc": "Nhảy tới và đập đất tạo shockwave."},
		"rage": {"name": "Cuồng Nộ", "kind": "passive", "unlock_level": 2, "start_level": 0, "rage_per_level": 5.0, "desc": "Tăng sát thương khi HP thấp."},
		"iron_skin": {"name": "Da Thép", "kind": "passive", "unlock_level": 2, "start_level": 0, "armor_per_level": 3.0, "desc": "Tăng Giáp và sức chống stagger."},
		"earthshatter": {"name": "Phá Địa", "kind": "active", "unlock_level": 3, "start_level": 0, "mult": 3.5, "mult_per_level": 0.5, "cooldown": 23.0, "mana": 35.0, "range": 5.0, "aoe": true, "desc": "Nện đất gây chấn động lớn quanh người."}
	}
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})

static func combo_hint(character_id: String) -> String:
	var hints := {
		"rogue": "Combo: đòn thường Thủy → Lốc Xoáy Kim = Điện lan",
		"knight": "Combo: Khiên Chấn Thổ → đòn thường Kim = Vỡ giáp",
		"mage": "Combo: Vòng Băng Thủy → Hỏa Cầu Hỏa = Hơi nước",
		"ranger": "Combo: đòn thường Mộc → Loạn Tiễn Hỏa = Cháy lan",
		"barbarian": "Combo: đòn thường Thổ → Trảm Nặng Kim = Vỡ giáp",
	}
	return str(hints.get(character_id, ""))



static func element_for(id: String, character_id: String) -> String:
	return str(get_for(id, character_id).get("element", "none"))

static func get_for(id: String, character_id: String) -> Dictionary:
	var definition: Dictionary = get_def(id) if character_id == "rogue" else CLASS_DEFS.get(character_id, {}).get(id, {})
	if definition.is_empty() or definition.has("element"):
		return definition
	var skill := definition.duplicate()
	skill["element"] = CharacterDB.get_def(character_id)["element"]
	return skill

static func skill_ids(character_id: String) -> Array:
	if character_id == "rogue":
		return ORDER.duplicate()
	return CLASS_DEFS.get(character_id, {}).keys()


static func multiplier(id: String, level: int) -> float:
	var d := get_def(id)
	return float(d.get("mult", 0.0)) + float(d.get("mult_per_level", 0.0)) * maxf(0, level - 1)


static func cooldown(id: String, level: int) -> float:
	var d := get_def(id)
	return maxf(1.0, float(d.get("cooldown", 0.0)) + float(d.get("cooldown_per_level", 0.0)) * maxf(0, level - 1))

static func cooldown_for(id: String, level: int, character_id: String) -> float:
	var d := get_for(id, character_id)
	return maxf(1.0, float(d.get("cooldown", 0.0)) + float(d.get("cooldown_per_level", 0.0)) * maxf(0, level - 1))


static func mana_cost(id: String) -> float:
	return float(get_def(id).get("mana", 0.0))

static func mana_cost_for(id: String, character_id: String) -> float:
	return float(get_for(id, character_id).get("mana", 0.0))


## Mô tả hiệu ứng ở một cấp (dùng cho tab Kỹ năng: hiện cấp hiện tại và cấp sau).
static func effect_text(id: String, level: int) -> String:
	return effect_text_for(id, level, "rogue")

static func effect_text_for(id: String, level: int, character_id: String) -> String:
	var d := get_for(id, character_id)
	if level <= 0:
		return "Chưa học"
	if d.get("kind", "") == "active":
		var mult := float(d.get("mult", 0.0)) + float(d.get("mult_per_level", 0.0)) * maxf(0, level - 1)
		return "%d%% Tấn công · Hồi %.1fs · %d Mana" % [roundi(mult * 100.0), maxf(1.0, float(d.get("cooldown", 0.0)) + float(d.get("cooldown_per_level", 0.0)) * maxf(0, level - 1)), int(d.get("mana", 0.0))]
	if d.has("dodge_per_level"):
		return "+%.0f%% Né" % (float(d.dodge_per_level) * level)
	if d.has("crit_per_level"):
		return "+%.0f%% Chí mạng · +%d%% ST chí mạng" % [float(d.crit_per_level) * level, roundi(float(d.crit_dmg_per_level) * level * 100.0)]
	for key in ["armor_per_level", "block_per_level", "mana_per_level", "speed_per_level", "rage_per_level"]:
		if d.has(key):
			return "+%.0f %s" % [float(d[key]) * level, key.replace("_per_level", "")]
	return ""
