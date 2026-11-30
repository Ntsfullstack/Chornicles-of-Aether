class_name SkillDB
## Kỹ năng của Lữ Khách. Mỗi kỹ năng nâng tối đa 5 cấp bằng điểm kỹ năng.
## Sát thương kỹ năng = Tấn công × hệ số × (1 + 2% mỗi điểm Trí tuệ).

const ICONS := "res://assets/icons/game-icons/"
const MAX_LEVEL := 10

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
		"name": "Vũ Điệu Trên Không", "kind": "active", "ultimate": true, "button": "ultimate", "icon": ICONS + "skill_ultimate.svg",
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

const EXTRA_DEFS := {
	"rogue_wave14_active_1": {"name": "Chém Chớp Nhoáng", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_1", "mechanic": "dash"},
	"rogue_wave14_active_2": {"name": "Xích Thuỷ Triều", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_2", "mechanic": "combo"},
	"rogue_wave14_active_3": {"name": "Dây Bẫy", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_3", "mechanic": "trap"},
	"rogue_wave14_active_4": {"name": "Loạt Dao Bóng", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_4", "mechanic": "summon"},
	"rogue_wave14_active_5": {"name": "Lướt Ảo Ảnh", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_5", "mechanic": "field"},
	"rogue_wave14_active_6": {"name": "Trăng Rơi", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_6", "mechanic": "reaction"},
	"rogue_wave14_passive_1": {"name": "Tay Nhanh", "kind": "passive", "unlock_level": 1, "start_level": 0, "dodge_per_level": 1.2, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_p1", "mechanic": "passive"},
	"rogue_wave14_passive_2": {"name": "Áo Choàng Sương", "kind": "passive", "unlock_level": 5, "start_level": 0, "armor_per_level": 2.0, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_p2", "mechanic": "passive"},
	"rogue_wave14_passive_3": {"name": "Lưỡi Lạnh", "kind": "passive", "unlock_level": 10, "start_level": 0, "crit_per_level": 1.0, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_p3", "mechanic": "passive"},
	"rogue_wave14_passive_4": {"name": "Bản Năng Sát Thủ", "kind": "passive", "unlock_level": 20, "start_level": 0, "mana_per_level": 5.0, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_p4", "mechanic": "passive"},
	"rogue_wave14_passive_5": {"name": "Tàn Ảnh", "kind": "passive", "unlock_level": 30, "start_level": 0, "speed_per_level": 0.04, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_p5", "mechanic": "passive"},
	"rogue_wave14_passive_6": {"name": "Vết Cắt Sâu", "kind": "passive", "unlock_level": 40, "start_level": 0, "rage_per_level": 3.0, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_p6", "mechanic": "passive"},
	"rogue_wave14_passive_7": {"name": "Bước Lặng", "kind": "passive", "unlock_level": 60, "start_level": 0, "block_per_level": 2.0, "branch": "wave14_4", "vfx_recipe": "wave14_rogue_p7", "mechanic": "passive"},
	"rogue_wave14_passive_8": {"name": "Dự Trữ Bóng Ma", "kind": "passive", "unlock_level": 80, "start_level": 0, "skill_power_per_level": 0.03, "branch": "wave14_4", "vfx_recipe": "wave14_rogue_p8", "mechanic": "passive"},
	"knight_wave14_active_1": {"name": "Lao Khiên", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "wave14_knight_1", "mechanic": "dash"},
	"knight_wave14_active_2": {"name": "Phản Đòn Thép", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "wave14_knight_2", "mechanic": "combo"},
	"knight_wave14_active_3": {"name": "Lực Kéo Aether", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "wave14_knight_3", "mechanic": "trap"},
	"knight_wave14_active_4": {"name": "Vùng Pháo Đài", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "wave14_knight_4", "mechanic": "summon"},
	"knight_wave14_active_5": {"name": "Móc Đất", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "wave14_knight_5", "mechanic": "field"},
	"knight_wave14_active_6": {"name": "Kẻ Phá Lời Thề", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "wave14_knight_6", "mechanic": "reaction"},
	"knight_wave14_passive_1": {"name": "Rèn Luyện Thủ Thành", "kind": "passive", "unlock_level": 1, "start_level": 0, "dodge_per_level": 1.2, "branch": "wave14_1", "vfx_recipe": "wave14_knight_p1", "mechanic": "passive"},
	"knight_wave14_passive_2": {"name": "Giáp Nặng", "kind": "passive", "unlock_level": 5, "start_level": 0, "armor_per_level": 2.0, "branch": "wave14_1", "vfx_recipe": "wave14_knight_p2", "mechanic": "passive"},
	"knight_wave14_passive_3": {"name": "Thần Kinh Thép", "kind": "passive", "unlock_level": 10, "start_level": 0, "crit_per_level": 1.0, "branch": "wave14_2", "vfx_recipe": "wave14_knight_p3", "mechanic": "passive"},
	"knight_wave14_passive_4": {"name": "Bùa Hộ Aether", "kind": "passive", "unlock_level": 20, "start_level": 0, "mana_per_level": 5.0, "branch": "wave14_2", "vfx_recipe": "wave14_knight_p4", "mechanic": "passive"},
	"knight_wave14_passive_5": {"name": "Liên Kết Hộ Vệ", "kind": "passive", "unlock_level": 30, "start_level": 0, "speed_per_level": 0.04, "branch": "wave14_3", "vfx_recipe": "wave14_knight_p5", "mechanic": "passive"},
	"knight_wave14_passive_6": {"name": "Trận Cuối", "kind": "passive", "unlock_level": 40, "start_level": 0, "rage_per_level": 3.0, "branch": "wave14_3", "vfx_recipe": "wave14_knight_p6", "mechanic": "passive"},
	"knight_wave14_passive_7": {"name": "Tim Đá", "kind": "passive", "unlock_level": 60, "start_level": 0, "block_per_level": 2.0, "branch": "wave14_4", "vfx_recipe": "wave14_knight_p7", "mechanic": "passive"},
	"knight_wave14_passive_8": {"name": "Tiếng Hô Chỉ Huy", "kind": "passive", "unlock_level": 80, "start_level": 0, "skill_power_per_level": 0.03, "branch": "wave14_4", "vfx_recipe": "wave14_knight_p8", "mechanic": "passive"},
	"mage_wave14_active_1": {"name": "Nhịp Phép Thuật", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "wave14_mage_1", "mechanic": "dash"},
	"mage_wave14_active_2": {"name": "Giáo Băng", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "wave14_mage_2", "mechanic": "combo"},
	"mage_wave14_active_3": {"name": "Tường Lửa", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "wave14_mage_3", "mechanic": "trap"},
	"mage_wave14_active_4": {"name": "Giếng Trọng Lực", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "wave14_mage_4", "mechanic": "summon"},
	"mage_wave14_active_5": {"name": "Ký Hiệu Bão", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "wave14_mage_5", "mechanic": "field"},
	"mage_wave14_active_6": {"name": "Sao Chổi Hư Không", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "wave14_mage_6", "mechanic": "reaction"},
	"mage_wave14_passive_1": {"name": "Nghiên Cứu Than Hồng", "kind": "passive", "unlock_level": 1, "start_level": 0, "dodge_per_level": 1.2, "branch": "wave14_1", "vfx_recipe": "wave14_mage_p1", "mechanic": "passive"},
	"mage_wave14_passive_2": {"name": "Giếng Mana", "kind": "passive", "unlock_level": 5, "start_level": 0, "armor_per_level": 2.0, "branch": "wave14_1", "vfx_recipe": "wave14_mage_p2", "mechanic": "passive"},
	"mage_wave14_passive_3": {"name": "Dệt Nguyên Tố", "kind": "passive", "unlock_level": 10, "start_level": 0, "crit_per_level": 1.0, "branch": "wave14_2", "vfx_recipe": "wave14_mage_p3", "mechanic": "passive"},
	"mage_wave14_passive_4": {"name": "Tập Trung Phép", "kind": "passive", "unlock_level": 20, "start_level": 0, "mana_per_level": 5.0, "branch": "wave14_2", "vfx_recipe": "wave14_mage_p4", "mechanic": "passive"},
	"mage_wave14_passive_5": {"name": "Da Lăng Kính", "kind": "passive", "unlock_level": 30, "start_level": 0, "speed_per_level": 0.04, "branch": "wave14_3", "vfx_recipe": "wave14_mage_p5", "mechanic": "passive"},
	"mage_wave14_passive_6": {"name": "Tiếng Vọng Phép", "kind": "passive", "unlock_level": 40, "start_level": 0, "rage_per_level": 3.0, "branch": "wave14_3", "vfx_recipe": "wave14_mage_p6", "mechanic": "passive"},
	"mage_wave14_passive_7": {"name": "Hoà Nhịp Mạch Phép", "kind": "passive", "unlock_level": 60, "start_level": 0, "block_per_level": 2.0, "branch": "wave14_4", "vfx_recipe": "wave14_mage_p7", "mechanic": "passive"},
	"mage_wave14_passive_8": {"name": "Trí Tuệ Hiền Giả", "kind": "passive", "unlock_level": 80, "start_level": 0, "skill_power_per_level": 0.03, "branch": "wave14_4", "vfx_recipe": "wave14_mage_p8", "mechanic": "passive"},
	"ranger_wave14_active_1": {"name": "Mũi Tên Gió", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_1", "mechanic": "dash"},
	"ranger_wave14_active_2": {"name": "Bẫy Độc", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_2", "mechanic": "combo"},
	"ranger_wave14_active_3": {"name": "Diều Hâu Đồng Hành", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_3", "mechanic": "trap"},
	"ranger_wave14_active_4": {"name": "Mưa Xuyên Thấu", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_4", "mechanic": "summon"},
	"ranger_wave14_active_5": {"name": "Cột Gai", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_5", "mechanic": "field"},
	"ranger_wave14_active_6": {"name": "Cuộc Săn Hoang Dã", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_6", "mechanic": "reaction"},
	"ranger_wave14_passive_1": {"name": "Lần Dấu", "kind": "passive", "unlock_level": 1, "start_level": 0, "dodge_per_level": 1.2, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_p1", "mechanic": "passive"},
	"ranger_wave14_passive_2": {"name": "Tập Trung Thợ Săn", "kind": "passive", "unlock_level": 5, "start_level": 0, "armor_per_level": 2.0, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_p2", "mechanic": "passive"},
	"ranger_wave14_passive_3": {"name": "Ngụy Trang", "kind": "passive", "unlock_level": 10, "start_level": 0, "crit_per_level": 1.0, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_p3", "mechanic": "passive"},
	"ranger_wave14_passive_4": {"name": "Chế Độc", "kind": "passive", "unlock_level": 20, "start_level": 0, "mana_per_level": 5.0, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_p4", "mechanic": "passive"},
	"ranger_wave14_passive_5": {"name": "Mắt Chim Cắt", "kind": "passive", "unlock_level": 30, "start_level": 0, "speed_per_level": 0.04, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_p5", "mechanic": "passive"},
	"ranger_wave14_passive_6": {"name": "Nhịp Bắn Loạt", "kind": "passive", "unlock_level": 40, "start_level": 0, "rage_per_level": 3.0, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_p6", "mechanic": "passive"},
	"ranger_wave14_passive_7": {"name": "Thảo Dược Hoang", "kind": "passive", "unlock_level": 60, "start_level": 0, "block_per_level": 2.0, "branch": "wave14_4", "vfx_recipe": "wave14_ranger_p7", "mechanic": "passive"},
	"ranger_wave14_passive_8": {"name": "Dấu Kẻ Săn Mồi", "kind": "passive", "unlock_level": 80, "start_level": 0, "skill_power_per_level": 0.03, "branch": "wave14_4", "vfx_recipe": "wave14_ranger_p8", "mechanic": "passive"},
	"barbarian_wave14_active_1": {"name": "Tiếng Gầm Xé Toạc", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_1", "mechanic": "dash"},
	"barbarian_wave14_active_2": {"name": "Ném Tảng Đá", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_2", "mechanic": "combo"},
	"barbarian_wave14_active_3": {"name": "Đà Máu", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_3", "mechanic": "trap"},
	"barbarian_wave14_active_4": {"name": "Địa Chấn Dây Chuyền", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_4", "mechanic": "summon"},
	"barbarian_wave14_active_5": {"name": "Trống Trận", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_5", "mechanic": "field"},
	"barbarian_wave14_active_6": {"name": "Cú Đập Khổng Lồ", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_6", "mechanic": "reaction"},
	"barbarian_wave14_passive_1": {"name": "Tôi Luyện Chiến Trận", "kind": "passive", "unlock_level": 1, "start_level": 0, "dodge_per_level": 1.2, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_p1", "mechanic": "passive"},
	"barbarian_wave14_passive_2": {"name": "Da Dày", "kind": "passive", "unlock_level": 5, "start_level": 0, "armor_per_level": 2.0, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_p2", "mechanic": "passive"},
	"barbarian_wave14_passive_3": {"name": "Cái Giá Bằng Máu", "kind": "passive", "unlock_level": 10, "start_level": 0, "crit_per_level": 1.0, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_p3", "mechanic": "passive"},
	"barbarian_wave14_passive_4": {"name": "Lò Cuồng Nộ", "kind": "passive", "unlock_level": 20, "start_level": 0, "mana_per_level": 5.0, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_p4", "mechanic": "passive"},
	"barbarian_wave14_passive_5": {"name": "Thế Đứng Vững", "kind": "passive", "unlock_level": 30, "start_level": 0, "speed_per_level": 0.04, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_p5", "mechanic": "passive"},
	"barbarian_wave14_passive_6": {"name": "Trái Tim Chiến Binh", "kind": "passive", "unlock_level": 40, "start_level": 0, "rage_per_level": 3.0, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_p6", "mechanic": "passive"},
	"barbarian_wave14_passive_7": {"name": "Cú Siết Nghiền", "kind": "passive", "unlock_level": 60, "start_level": 0, "block_per_level": 2.0, "branch": "wave14_4", "vfx_recipe": "wave14_barbarian_p7", "mechanic": "passive"},
	"barbarian_wave14_passive_8": {"name": "Sức Bền", "kind": "passive", "unlock_level": 80, "start_level": 0, "skill_power_per_level": 0.03, "branch": "wave14_4", "vfx_recipe": "wave14_barbarian_p8", "mechanic": "passive"},
}

const CLASS_DEFS := {
	"knight": {
		"shield_bash": {"element": "earth", "name": "Khiên Chấn", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 5.0, "mana": 12.0, "range": 3.0, "aoe": true, "desc": "Đập khiên và làm choáng kẻ địch phía trước."},
		"guard_wall": {"name": "Thành Lũy", "kind": "passive", "unlock_level": 1, "start_level": 0, "armor_per_level": 4.0, "desc": "Tăng Giáp và giảm sát thương khi đang hồi phục sau đòn nặng."},
		"armor_break": {"name": "Phá Giáp", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 3.6, "desc": "Đòn chém nặng làm suy yếu giáp mục tiêu."},
		"aether_oath": {"name": "Lời Thề Aether", "kind": "passive", "unlock_level": 2, "start_level": 0, "block_per_level": 4.0, "desc": "Tăng hiệu quả đỡ đòn và sức chống hất tung."},
		"aether_citadel": {"name": "Thành Trì Aether", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.0, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 40.0, "range": 4.5, "aoe": true, "desc": "Dựng khiên lớn và phản kích trong vùng."}
	},
	"mage": {
		"fire_bolt": {"name": "Quả Cầu Lửa", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.7, "mult_per_level": 0.25, "cooldown": 2.5, "mana": 10.0, "range": 8.0, "desc": "Bắn một quả cầu lửa gây thiêu đốt."},
		"frost_ring": {"element": "water", "name": "Vòng Băng", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.1, "mult_per_level": 0.15, "cooldown": 8.0, "mana": 20.0, "range": 4.0, "aoe": true, "desc": "Tạo vùng băng làm chậm kẻ địch."},
		"aether_beam": {"element": "light", "name": "Tia Aether", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.2, "mult_per_level": 0.3, "cooldown": 9.0, "mana": 26.0, "range": 8.0, "desc": "Tích tụ rồi phóng tia năng lượng."},
		"mana_shield": {"name": "Khiên Mana", "kind": "passive", "unlock_level": 2, "start_level": 0, "mana_per_level": 8.0, "desc": "Tăng Mana tối đa và giảm sát thương nhận khi còn nhiều Mana."},
		"lighthouse_fall": {"name": "Thiên Thạch Hải Đăng", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.4, "mult_per_level": 0.5, "cooldown": 25.0, "mana": 50.0, "range": 6.0, "aoe": true, "desc": "Gọi mưa thiên thạch xuống một vùng lớn."}
	},
	"ranger": {
		"charged_shot": {"name": "Phát Bắn Nạp Lực", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.9, "mult_per_level": 0.3, "cooldown": 4.0, "mana": 8.0, "range": 10.0, "desc": "Kéo căng cung để bắn xuyên mục tiêu."},
		"root_trap": {"name": "Bẫy Rễ", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.0, "mult_per_level": 0.15, "cooldown": 9.0, "mana": 14.0, "range": 5.0, "aoe": true, "desc": "Đặt bẫy giữ chân kẻ địch."},
		"multi_shot": {"element": "fire", "name": "Bắn Loạt", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 10.0, "desc": "Bắn nhiều mũi tên theo hình quạt."},
		"wind_step": {"name": "Bước Gió", "kind": "passive", "unlock_level": 2, "start_level": 0, "speed_per_level": 0.08, "desc": "Tăng tốc độ di chuyển và khoảng cách né."},
		"starfall_barrage": {"name": "Mưa Sao", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.1, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 42.0, "range": 9.0, "aoe": true, "desc": "Gọi loạt mũi tên ánh sao xuống khu vực chỉ định."}
	},
	"barbarian": {
		"heavy_chop": {"element": "metal", "name": "Chém Nặng", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 5.0, "mana": 10.0, "range": 3.2, "desc": "Chém nặng gây hất lùi."},
		"leap_slam": {"name": "Địa Chấn", "kind": "active", "unlock_level": 1, "start_level": 0, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 8.0, "mana": 16.0, "range": 4.0, "aoe": true, "desc": "Nhảy tới và đập đất tạo shockwave."},
		"rage": {"name": "Cuồng Nộ", "kind": "passive", "unlock_level": 2, "start_level": 0, "rage_per_level": 5.0, "desc": "Tăng sát thương khi HP thấp."},
		"iron_skin": {"name": "Da Thép", "kind": "passive", "unlock_level": 2, "start_level": 0, "armor_per_level": 3.0, "desc": "Tăng Giáp và sức chống stagger."},
		"earthshatter": {"name": "Xé Đất", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.5, "mult_per_level": 0.5, "cooldown": 23.0, "mana": 35.0, "range": 5.0, "aoe": true, "desc": "Nện đất gây chấn động lớn quanh người."}
	}
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, EXTRA_DEFS.get(id, {}))

static func combo_hint(character_id: String) -> String:
	var hints := {
		"rogue": "Combo: đòn thường Nước → Lốc Xoáy Thép = Điện lan",
		"knight": "Combo: Khiên Chấn Đất → đòn thường Thép = Vỡ giáp",
		"mage": "Combo: Vòng Băng Nước → Quả Cầu Lửa = Hơi nước",
		"ranger": "Combo: đòn thường Rừng → Bắn Loạt Lửa = Cháy lan",
		"barbarian": "Combo: đòn thường Đất → Chém Nặng Thép = Vỡ giáp",
	}
	return str(hints.get(character_id, ""))

static func _extra_for(id: String, character_id: String) -> Dictionary:
	if not EXTRA_DEFS.has(id):
		return {}
	if not id.begins_with(character_id + "_"):
		return {}
	return EXTRA_DEFS[id]

static func element_for(id: String, character_id: String) -> String:
	return str(get_for(id, character_id).get("element", "none"))

static func get_for(id: String, character_id: String) -> Dictionary:
	var definition: Dictionary = get_def(id) if character_id == "rogue" else CLASS_DEFS.get(character_id, {}).get(id, {})
	if definition.is_empty():
		definition = _extra_for(id, character_id)
	if definition.is_empty() or definition.has("element"):
		return definition
	var skill := definition.duplicate()
	skill["element"] = CharacterDB.get_def(character_id)["element"]
	return skill

static func skill_ids(character_id: String) -> Array[String]:
	var result: Array[String] = []
	if character_id == "rogue":
		result.assign(ORDER)
	else:
		result.assign(CLASS_DEFS.get(character_id, {}).keys())
	for id: String in EXTRA_DEFS.keys():
		if id.begins_with(character_id + "_"):
			result.append(id)
	return result

static func active_ids(character_id: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in skill_ids(character_id):
		if get_for(id, character_id).get("kind") == "active":
			result.append(id)
	return result

static func ultimate_ids(character_id: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in active_ids(character_id):
		if bool(get_for(id, character_id).get("ultimate", false)):
			result.append(id)
	return result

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

static func effect_text(id: String, level: int) -> String:
	return effect_text_for(id, level, "rogue")

static func effect_text_for(id: String, level: int, character_id: String) -> String:
	var d := get_for(id, character_id)
	if level <= 0:
		return "Chưa học"
	if d.get("kind", "") == "active":
		var mult := float(d.get("mult", 0.0)) + float(d.get("mult_per_level", 0.0)) * maxf(0, level - 1)
		return "%d%% Tấn công · Hồi %.1fs · %d Mana" % [roundi(mult * 100.0), maxf(1.0, float(d.get("cooldown", 0.0)) + float(d.get("cooldown_per_level", 0.0)) * maxf(0, level - 1)), int(d.get("mana", 0.0))]
	for key in ["dodge_per_level", "crit_per_level", "armor_per_level", "block_per_level", "mana_per_level", "speed_per_level", "rage_per_level", "skill_power_per_level"]:
		if d.has(key):
			return "+%.2f %s" % [float(d[key]) * level, key.replace("_per_level", "")]
	return ""
