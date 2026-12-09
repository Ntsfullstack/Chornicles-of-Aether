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
		"mult": 1.3, "mult_per_level": 0.2, "cooldown": 7.0, "cooldown_per_level": -0.4, "mana": 20.0, "range": 3.6, "aoe": true, "hits": 3,
		"desc": "Xoay người chém mọi kẻ địch xung quanh.",
	},
	"sky_dance": {
		"name": "Vũ Điệu Trên Không", "kind": "active", "ultimate": true, "button": "ultimate", "icon": ICONS + "skill_ultimate.svg",
		"unlock_level": 3, "start_level": 0,
		"mult": 3.2, "mult_per_level": 0.5, "cooldown": 25.0, "cooldown_per_level": -2.0, "mana": 50.0, "range": 5.0, "aoe": true, "hits": 4, "ground_target": true, "hit_delay": 0.4,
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

const BONUS_LABELS := {"hp": "Máu", "mana": "Mana", "atk": "Tấn công", "armor": "Giáp", "crit": "% Chí mạng", "crit_dmg": "Sát thương chí mạng", "damage_reduction": "Giảm sát thương", "lifesteal": "Hút máu", "healing_power": "Hồi phục", "dodge": "% Né", "skill_power": "Sức mạnh kỹ năng", "mana_regen": "Hồi mana/giây", "block": "% Chặn", "speed": "Tốc độ", "rage": "Cuồng nộ"}
const SKILL_ICONS := "res://assets/icons/skills/"
const EXTRA_DEFS := {
	"rogue_wave14_active_1": {"name": "Chém Chớp Nhoáng", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "storm_step", "mechanic": "dash", "status": "slow", "status_time": 1.5, "icon": SKILL_ICONS + "dash_streak.png", "desc": "Lướt xuyên qua mục tiêu nhanh như tia chớp, để lại một vết chém nước lạnh buốt."},
	"rogue_wave14_active_2": {"name": "Xích Thuỷ Triều", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "tide_vortex", "mechanic": "combo", "status": "slow", "status_time": 1.5, "arc": 360.0, "icon": SKILL_ICONS + "chain_hook.png", "desc": "Quăng sợi xích thuỷ triều quấn lấy kẻ địch xung quanh rồi giật mạnh liên hoàn."},
	"rogue_wave14_active_3": {"name": "Dây Bẫy", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "ranger_root_trap", "mechanic": "trap", "status": "slow", "radius": 3.0, "duration": 4.0, "icon": SKILL_ICONS + "trap_jaws.png", "desc": "Giăng dây bẫy dưới chân; kẻ địch giẫm phải bị trói chặt và rỉ máu."},
	"rogue_wave14_active_4": {"name": "Loạt Dao Bóng", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "sword_phantom_volley", "mechanic": "summon", "radius": 4.0, "duration": 5.0, "icon": SKILL_ICONS + "sword_phantom_volley.png", "desc": "Gọi những lưỡi dao bóng bay vòng quanh, tự lao vào kẻ địch gần nhất."},
	"rogue_wave14_active_5": {"name": "Lướt Ảo Ảnh", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "shadow_veil", "mechanic": "field", "status": "slow", "radius": 3.5, "duration": 4.0, "icon": SKILL_ICONS + "shadow_veil.png", "desc": "Lướt đi để lại dải sương ảo ảnh; kẻ địch trong sương bị chậm và lạc hướng."},
	"rogue_wave14_active_6": {"name": "Trăng Rơi", "kind": "active", "ultimate": true, "element": "water", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "spear_sweep_moon", "mechanic": "reaction", "icon": SKILL_ICONS + "slash_crescent.png", "desc": "Vút lên không rồi bổ xuống một nhát trăng lưỡi liềm, kích nổ hiệu ứng nguyên tố trên mục tiêu."},
	"rogue_wave14_passive_1": {"name": "Tay Nhanh", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"atk": 1.5}, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_p1", "mechanic": "passive", "icon": SKILL_ICONS + "dash_streak.png", "desc": "Tay nhanh hơn: tăng sát thương đánh thường."},
	"rogue_wave14_passive_2": {"name": "Áo Choàng Sương", "kind": "passive", "unlock_level": 5, "start_level": 0, "bonus_per_level": {"dodge": 1.2}, "branch": "wave14_1", "vfx_recipe": "wave14_rogue_p2", "mechanic": "passive", "icon": SKILL_ICONS + "shadow_veil.png", "desc": "Áo choàng sương giúp né đòn tốt hơn."},
	"rogue_wave14_passive_3": {"name": "Lưỡi Lạnh", "kind": "passive", "unlock_level": 10, "start_level": 0, "bonus_per_level": {"crit": 1.0}, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_p3", "mechanic": "passive", "icon": SKILL_ICONS + "slash_cross.png", "desc": "Lưỡi dao lạnh tìm đúng chỗ hiểm: tăng tỉ lệ chí mạng."},
	"rogue_wave14_passive_4": {"name": "Bản Năng Sát Thủ", "kind": "passive", "unlock_level": 20, "start_level": 0, "bonus_per_level": {"crit_dmg": 0.04}, "branch": "wave14_2", "vfx_recipe": "wave14_rogue_p4", "mechanic": "passive", "icon": SKILL_ICONS + "shadow_backstab.png", "desc": "Bản năng sát thủ: đòn chí mạng đau hơn."},
	"rogue_wave14_passive_5": {"name": "Tàn Ảnh", "kind": "passive", "unlock_level": 30, "start_level": 0, "bonus_per_level": {"dodge": 1.2}, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_p5", "mechanic": "passive", "icon": SKILL_ICONS + "aura_shadow.png", "desc": "Tàn ảnh đánh lừa kẻ địch, thêm cơ hội né."},
	"rogue_wave14_passive_6": {"name": "Vết Cắt Sâu", "kind": "passive", "unlock_level": 40, "start_level": 0, "bonus_per_level": {"crit_dmg": 0.04}, "branch": "wave14_3", "vfx_recipe": "wave14_rogue_p6", "mechanic": "passive", "icon": SKILL_ICONS + "claw_triple.png", "desc": "Vết cắt sâu làm chí mạng xé toạc hơn."},
	"rogue_wave14_passive_7": {"name": "Bước Lặng", "kind": "passive", "unlock_level": 60, "start_level": 0, "bonus_per_level": {"mana_regen": 0.3}, "branch": "wave14_4", "vfx_recipe": "wave14_rogue_p7", "mechanic": "passive", "icon": SKILL_ICONS + "storm_step.png", "desc": "Bước chân lặng lẽ, hồi mana nhanh hơn."},
	"rogue_wave14_passive_8": {"name": "Dự Trữ Bóng Ma", "kind": "passive", "unlock_level": 80, "start_level": 0, "bonus_per_level": {"skill_power": 0.03}, "branch": "wave14_4", "vfx_recipe": "wave14_rogue_p8", "mechanic": "passive", "icon": SKILL_ICONS + "shadow_thousand_cuts.png", "desc": "Dự trữ bóng ma tăng sức mạnh kỹ năng."},
	"knight_wave14_active_1": {"name": "Lao Khiên", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "knight_wave14_active_1", "anim": "Melee_Block", "mechanic": "dash", "status": "stun", "status_time": 0.6, "icon": SKILL_ICONS + "thrust_streak.png", "desc": "Lao khiên về phía trước, húc văng kẻ địch đầu tiên chắn đường."},
	"knight_wave14_active_2": {"name": "Phản Đòn Thép", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "knight_wave14_active_2", "anim": "Melee_Block_Hit", "mechanic": "combo", "arc": 360.0, "icon": SKILL_ICONS + "parry_glyph.png", "desc": "Đỡ đòn bằng khiên thép rồi phản công một chuỗi đòn vào mọi kẻ quanh mình."},
	"knight_wave14_active_3": {"name": "Lực Kéo Aether", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "knight_wave14_active_3", "anim": "Throw", "mechanic": "projectile", "status": "slow", "status_time": 2.0, "pierce": 1, "icon": SKILL_ICONS + "chain_grapple.png", "desc": "Phóng sợi xích Aether kéo mục tiêu về sát chân, giữ nó trong tầm kiếm."},
	"knight_wave14_active_4": {"name": "Vùng Pháo Đài", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "knight_wave14_active_4", "anim": "Interact", "mechanic": "field", "status": "burn", "radius": 4.0, "duration": 5.0, "icon": SKILL_ICONS + "zone_holy.png", "desc": "Cắm cờ pháo đài tạo vùng thánh địa; đồng minh trong vùng cứng cáp hơn, kẻ địch bị thiêu đốt."},
	"knight_wave14_active_5": {"name": "Móc Đất", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "knight_wave14_active_5", "anim": "Melee_1H_Attack_Jump_Chop", "mechanic": "trap", "status": "slow", "radius": 3.0, "duration": 3.0, "icon": SKILL_ICONS + "earth_spikes.png", "desc": "Dậm kiếm xuống đất, móc đá trồi lên ghim chân mục tiêu."},
	"knight_wave14_active_6": {"name": "Kẻ Phá Lời Thề", "kind": "active", "ultimate": true, "element": "metal", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "knight_wave14_active_6", "anim": "Ranged_Magic_Shoot", "mechanic": "reaction", "icon": SKILL_ICONS + "knight_judgement.png", "desc": "Giáng phán quyết Aether xuống kẻ phản bội lời thề, kích nổ mọi hiệu ứng nguyên tố quanh đó."},
	"knight_wave14_passive_1": {"name": "Rèn Luyện Thủ Thành", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_1", "vfx_recipe": "wave14_knight_p1", "mechanic": "passive", "icon": SKILL_ICONS + "guard_stance_aura.png", "desc": "Rèn luyện thủ thành: tăng giáp."},
	"knight_wave14_passive_2": {"name": "Giáp Nặng", "kind": "passive", "unlock_level": 5, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_1", "vfx_recipe": "wave14_knight_p2", "mechanic": "passive", "icon": SKILL_ICONS + "shield_bulwark.png", "desc": "Giáp nặng hơn, chịu đòn tốt hơn."},
	"knight_wave14_passive_3": {"name": "Thần Kinh Thép", "kind": "passive", "unlock_level": 10, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_2", "vfx_recipe": "wave14_knight_p3", "mechanic": "passive", "icon": SKILL_ICONS + "iron_skin_guard.png", "desc": "Thần kinh thép: tăng máu tối đa."},
	"knight_wave14_passive_4": {"name": "Bùa Hộ Aether", "kind": "passive", "unlock_level": 20, "start_level": 0, "bonus_per_level": {"mana": 5.0}, "branch": "wave14_2", "vfx_recipe": "wave14_knight_p4", "mechanic": "passive", "icon": SKILL_ICONS + "totem_of_ward.png", "desc": "Bùa hộ Aether: tăng mana tối đa."},
	"knight_wave14_passive_5": {"name": "Liên Kết Hộ Vệ", "kind": "passive", "unlock_level": 30, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_3", "vfx_recipe": "wave14_knight_p5", "mechanic": "passive", "icon": SKILL_ICONS + "shield_dome.png", "desc": "Liên kết hộ vệ: tăng máu tối đa."},
	"knight_wave14_passive_6": {"name": "Trận Cuối", "kind": "passive", "unlock_level": 40, "start_level": 0, "bonus_per_level": {"atk": 1.5}, "branch": "wave14_3", "vfx_recipe": "wave14_knight_p6", "mechanic": "passive", "icon": SKILL_ICONS + "knight_oath_aura.png", "desc": "Trận cuối: tăng tấn công."},
	"knight_wave14_passive_7": {"name": "Tim Đá", "kind": "passive", "unlock_level": 60, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_4", "vfx_recipe": "wave14_knight_p7", "mechanic": "passive", "icon": SKILL_ICONS + "barrier_wall.png", "desc": "Trái tim bằng đá: tăng giáp."},
	"knight_wave14_passive_8": {"name": "Tiếng Hô Chỉ Huy", "kind": "passive", "unlock_level": 80, "start_level": 0, "bonus_per_level": {"skill_power": 0.03}, "branch": "wave14_4", "vfx_recipe": "wave14_knight_p8", "mechanic": "passive", "icon": SKILL_ICONS + "sword_ring.png", "desc": "Tiếng hô chỉ huy tăng sức mạnh kỹ năng."},
	"mage_wave14_active_1": {"name": "Nhịp Phép Thuật", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "mage_wave14_active_1", "anim": "Melee_Block_Attack", "mechanic": "projectile", "status": "burn", "status_time": 2.0, "pierce": 1, "icon": SKILL_ICONS + "orb_energy.png", "desc": "Bắn ba nhịp cầu phép liên tiếp, nhịp cuối nổ bùng."},
	"mage_wave14_active_2": {"name": "Giáo Băng", "kind": "active", "ultimate": false, "element": "water", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "mage_wave14_active_2", "anim": "Melee_2H_Attack_Stab", "mechanic": "projectile", "status": "slow", "status_time": 2.0, "pierce": 3, "icon": SKILL_ICONS + "ice_spikes.png", "desc": "Ngưng tụ giáo băng phóng thành hàng, xuyên qua và làm chậm kẻ địch."},
	"mage_wave14_active_3": {"name": "Tường Lửa", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "mage_wave14_active_3", "anim": "Melee_Block", "mechanic": "field", "status": "burn", "radius": 3.0, "duration": 4.0, "icon": SKILL_ICONS + "fire_flame_pillar.png", "desc": "Dựng bức tường lửa chắn đường; kẻ địch đi qua bị thiêu cháy."},
	"mage_wave14_active_4": {"name": "Giếng Trọng Lực", "kind": "active", "ultimate": false, "element": "dark", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "mage_wave14_active_4", "anim": "Ranged_Magic_Spellcasting", "mechanic": "field", "status": "slow", "radius": 4.0, "duration": 3.5, "icon": SKILL_ICONS + "gravity_well.png", "desc": "Mở giếng trọng lực hút kẻ địch vào tâm và nghiền nát chúng."},
	"mage_wave14_active_5": {"name": "Ký Hiệu Bão", "kind": "active", "ultimate": false, "element": "metal", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "mage_wave14_active_5", "anim": "Interact", "mechanic": "trap", "radius": 3.5, "duration": 4.0, "icon": SKILL_ICONS + "rune_circle.png", "desc": "Khắc ký hiệu bão xuống đất; kẻ địch bước vào bị sét đánh liên hồi."},
	"mage_wave14_active_6": {"name": "Sao Chổi Hư Không", "kind": "active", "ultimate": true, "element": "dark", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "mage_wave14_active_6", "anim": "Ranged_Magic_Spellcasting_Long", "mechanic": "reaction", "ground_target": true, "radius": 4.5, "icon": SKILL_ICONS + "aether_starfall.png", "desc": "Gọi sao chổi từ khoảng hư không rơi xuống, kích nổ mọi phản ứng nguyên tố trong vùng."},
	"mage_wave14_passive_1": {"name": "Nghiên Cứu Than Hồng", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"skill_power": 0.03}, "branch": "wave14_1", "vfx_recipe": "wave14_mage_p1", "mechanic": "passive", "icon": SKILL_ICONS + "fire_inferno_ring.png", "desc": "Nghiên cứu than hồng: tăng sức mạnh kỹ năng."},
	"mage_wave14_passive_2": {"name": "Giếng Mana", "kind": "passive", "unlock_level": 5, "start_level": 0, "bonus_per_level": {"mana": 5.0}, "branch": "wave14_1", "vfx_recipe": "wave14_mage_p2", "mechanic": "passive", "icon": SKILL_ICONS + "aqua_heal_rain.png", "desc": "Giếng mana sâu hơn: tăng mana tối đa."},
	"mage_wave14_passive_3": {"name": "Dệt Nguyên Tố", "kind": "passive", "unlock_level": 10, "start_level": 0, "bonus_per_level": {"crit": 1.0}, "branch": "wave14_2", "vfx_recipe": "wave14_mage_p3", "mechanic": "passive", "icon": SKILL_ICONS + "reaction_overload.png", "desc": "Dệt nguyên tố: tăng tỉ lệ chí mạng."},
	"mage_wave14_passive_4": {"name": "Tập Trung Phép", "kind": "passive", "unlock_level": 20, "start_level": 0, "bonus_per_level": {"mana_regen": 0.3}, "branch": "wave14_2", "vfx_recipe": "wave14_mage_p4", "mechanic": "passive", "icon": SKILL_ICONS + "orb_energy.png", "desc": "Tập trung phép: hồi mana nhanh hơn."},
	"mage_wave14_passive_5": {"name": "Da Lăng Kính", "kind": "passive", "unlock_level": 30, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_3", "vfx_recipe": "wave14_mage_p5", "mechanic": "passive", "icon": SKILL_ICONS + "crystal_shard.png", "desc": "Da lăng kính: tăng giáp."},
	"mage_wave14_passive_6": {"name": "Tiếng Vọng Phép", "kind": "passive", "unlock_level": 40, "start_level": 0, "bonus_per_level": {"skill_power": 0.03}, "branch": "wave14_3", "vfx_recipe": "wave14_mage_p6", "mechanic": "passive", "icon": SKILL_ICONS + "storm_orb_field.png", "desc": "Tiếng vọng phép: tăng sức mạnh kỹ năng."},
	"mage_wave14_passive_7": {"name": "Hoà Nhịp Mạch Phép", "kind": "passive", "unlock_level": 60, "start_level": 0, "bonus_per_level": {"mana_regen": 0.3}, "branch": "wave14_4", "vfx_recipe": "wave14_mage_p7", "mechanic": "passive", "icon": SKILL_ICONS + "rune_circle_summon.png", "desc": "Hoà nhịp mạch phép: hồi mana nhanh hơn."},
	"mage_wave14_passive_8": {"name": "Trí Tuệ Hiền Giả", "kind": "passive", "unlock_level": 80, "start_level": 0, "bonus_per_level": {"mana": 5.0}, "branch": "wave14_4", "vfx_recipe": "wave14_mage_p8", "mechanic": "passive", "icon": SKILL_ICONS + "burst_rays.png", "desc": "Trí tuệ hiền giả: tăng mana tối đa."},
	"ranger_wave14_active_1": {"name": "Mũi Tên Gió", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": false, "branch": "wave14_1", "vfx_recipe": "ranger_wave14_active_1", "anim": "Dodge_Forward", "mechanic": "dash", "icon": SKILL_ICONS + "arrow_spectral.png", "desc": "Bắn mũi tên gió rồi lướt theo nó, giữ khoảng cách an toàn."},
	"ranger_wave14_active_2": {"name": "Bẫy Độc", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": true, "branch": "wave14_1", "vfx_recipe": "ranger_wave14_active_2", "anim": "Interact", "mechanic": "trap", "status": "poison", "radius": 3.5, "duration": 4.0, "icon": SKILL_ICONS + "poison_mist.png", "desc": "Đặt bẫy độc nổ ra làn khói làm kẻ địch trúng độc."},
	"ranger_wave14_active_3": {"name": "Diều Hâu Đồng Hành", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "ranger_wave14_active_3", "anim": "Melee_1H_Attack_Stab", "mechanic": "summon", "radius": 4.0, "duration": 5.0, "icon": SKILL_ICONS + "ranger_hawk_mark.png", "desc": "Gọi diều hâu đồng hành sà xuống mổ vào mục tiêu đã đánh dấu."},
	"ranger_wave14_active_4": {"name": "Mưa Xuyên Thấu", "kind": "active", "ultimate": false, "element": "wood", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "ranger_wave14_active_4", "anim": "Ranged_Magic_Spellcasting", "mechanic": "field", "radius": 4.0, "duration": 3.0, "icon": SKILL_ICONS + "arrow_rain.png", "desc": "Trút cơn mưa tên xuyên thấu xuống một vùng, trúng nhiều lần."},
	"ranger_wave14_active_5": {"name": "Cột Gai", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": false, "branch": "wave14_3", "vfx_recipe": "ranger_wave14_active_5", "anim": "Use_Item", "mechanic": "trap", "status": "slow", "radius": 3.0, "duration": 3.0, "icon": SKILL_ICONS + "wood_thorn_burst.png", "desc": "Gieo hạt gai; cột gai trồi lên đâm xuyên kẻ địch phía trên."},
	"ranger_wave14_active_6": {"name": "Cuộc Săn Hoang Dã", "kind": "active", "ultimate": true, "element": "wood", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "ranger_wave14_active_6", "anim": "Melee_1H_Attack_Slice_Horizontal", "mechanic": "reaction", "icon": SKILL_ICONS + "ranger_spirit_wolf.png", "desc": "Thả bầy sói linh hồn săn lùng mọi kẻ địch quanh vùng, kích nổ hiệu ứng nguyên tố."},
	"ranger_wave14_passive_1": {"name": "Lần Dấu", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"crit": 1.0}, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_p1", "mechanic": "passive", "icon": SKILL_ICONS + "ranger_hawk_mark.png", "desc": "Lần theo dấu vết: tăng tỉ lệ chí mạng."},
	"ranger_wave14_passive_2": {"name": "Tập Trung Thợ Săn", "kind": "passive", "unlock_level": 5, "start_level": 0, "bonus_per_level": {"atk": 1.5}, "branch": "wave14_1", "vfx_recipe": "wave14_ranger_p2", "mechanic": "passive", "icon": SKILL_ICONS + "bow_pierce_comet.png", "desc": "Tập trung thợ săn: tăng tấn công."},
	"ranger_wave14_passive_3": {"name": "Ngụy Trang", "kind": "passive", "unlock_level": 10, "start_level": 0, "bonus_per_level": {"dodge": 1.2}, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_p3", "mechanic": "passive", "icon": SKILL_ICONS + "aura_wind.png", "desc": "Ngụy trang giữa lá rừng, né đòn tốt hơn."},
	"ranger_wave14_passive_4": {"name": "Chế Độc", "kind": "passive", "unlock_level": 20, "start_level": 0, "bonus_per_level": {"skill_power": 0.03}, "branch": "wave14_2", "vfx_recipe": "wave14_ranger_p4", "mechanic": "passive", "icon": SKILL_ICONS + "zone_poison.png", "desc": "Chế độc: tăng sức mạnh kỹ năng."},
	"ranger_wave14_passive_5": {"name": "Mắt Chim Cắt", "kind": "passive", "unlock_level": 30, "start_level": 0, "bonus_per_level": {"crit_dmg": 0.04}, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_p5", "mechanic": "passive", "icon": SKILL_ICONS + "ranger_wind_step.png", "desc": "Mắt chim cắt: chí mạng mạnh hơn."},
	"ranger_wave14_passive_6": {"name": "Nhịp Bắn Loạt", "kind": "passive", "unlock_level": 40, "start_level": 0, "bonus_per_level": {"atk": 1.5}, "branch": "wave14_3", "vfx_recipe": "wave14_ranger_p6", "mechanic": "passive", "icon": SKILL_ICONS + "bow_scatter_fan.png", "desc": "Nhịp bắn loạt: tăng sát thương đánh thường."},
	"ranger_wave14_passive_7": {"name": "Thảo Dược Hoang", "kind": "passive", "unlock_level": 60, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_4", "vfx_recipe": "wave14_ranger_p7", "mechanic": "passive", "icon": SKILL_ICONS + "heal_bloom.png", "desc": "Thảo dược hoang: tăng máu tối đa."},
	"ranger_wave14_passive_8": {"name": "Dấu Kẻ Săn Mồi", "kind": "passive", "unlock_level": 80, "start_level": 0, "bonus_per_level": {"crit_dmg": 0.04}, "branch": "wave14_4", "vfx_recipe": "wave14_ranger_p8", "mechanic": "passive", "icon": SKILL_ICONS + "trap_rune.png", "desc": "Dấu kẻ săn mồi: chí mạng mạnh hơn."},
	"barbarian_wave14_active_1": {"name": "Tiếng Gầm Xé Toạc", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 5, "start_level": 0, "mult": 1.25, "mult_per_level": 0.12, "cooldown": 4.0, "cooldown_per_level": -0.15, "mana": 10, "range": 3.5, "aoe": true, "branch": "wave14_1", "vfx_recipe": "barbarian_wave14_active_1", "anim": "Ranged_Magic_Raise", "mechanic": "combo", "status": "stun", "status_time": 0.8, "arc": 360.0, "icon": SKILL_ICONS + "war_cry_quake.png", "desc": "Gầm lên xé toạc không khí, làm kẻ địch xung quanh choáng váng và yếu đi."},
	"barbarian_wave14_active_2": {"name": "Ném Tảng Đá", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 10, "start_level": 0, "mult": 1.40, "mult_per_level": 0.12, "cooldown": 5.5, "cooldown_per_level": -0.15, "mana": 14, "range": 4.2, "aoe": false, "branch": "wave14_1", "vfx_recipe": "barbarian_wave14_active_2", "anim": "Throw", "mechanic": "projectile", "pierce": 2, "icon": SKILL_ICONS + "meteor_rock.png", "desc": "Nhấc bổng tảng đá ném thẳng vào mục tiêu, vỡ tung thành mảnh vụn."},
	"barbarian_wave14_active_3": {"name": "Đà Máu", "kind": "active", "ultimate": false, "element": "fire", "unlock_level": 20, "start_level": 0, "mult": 1.55, "mult_per_level": 0.12, "cooldown": 7.0, "cooldown_per_level": -0.15, "mana": 18, "range": 4.9, "aoe": false, "branch": "wave14_2", "vfx_recipe": "barbarian_wave14_active_3", "anim": "Dodge_Forward", "mechanic": "dash", "low_hp_bonus": true, "icon": SKILL_ICONS + "fire_ember_dash.png", "desc": "Lao tới bằng đà máu sôi sục, càng mất máu càng húc mạnh."},
	"barbarian_wave14_active_4": {"name": "Địa Chấn Dây Chuyền", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 30, "start_level": 0, "mult": 1.70, "mult_per_level": 0.12, "cooldown": 8.5, "cooldown_per_level": -0.15, "mana": 22, "range": 5.6, "aoe": true, "branch": "wave14_2", "vfx_recipe": "barbarian_wave14_active_4", "anim": "Melee_1H_Attack_Chop", "mechanic": "combo", "arc": 60.0, "icon": SKILL_ICONS + "earth_fissure.png", "desc": "Đập rìu xuống tạo chuỗi địa chấn lan ra theo hàng."},
	"barbarian_wave14_active_5": {"name": "Trống Trận", "kind": "active", "ultimate": false, "element": "earth", "unlock_level": 40, "start_level": 0, "mult": 1.85, "mult_per_level": 0.12, "cooldown": 10.0, "cooldown_per_level": -0.15, "mana": 26, "range": 6.3, "aoe": true, "branch": "wave14_3", "vfx_recipe": "barbarian_wave14_active_5", "anim": "Interact", "mechanic": "field", "radius": 4.0, "duration": 5.0, "icon": SKILL_ICONS + "totem_of_flame.png", "desc": "Cắm trống trận xuống đất; mỗi nhịp trống làm đất quanh đó rung chuyển."},
	"barbarian_wave14_active_6": {"name": "Cú Đập Khổng Lồ", "kind": "active", "ultimate": true, "element": "earth", "unlock_level": 60, "start_level": 0, "mult": 2.00, "mult_per_level": 0.12, "cooldown": 11.5, "cooldown_per_level": -0.15, "mana": 30, "range": 7.0, "aoe": true, "branch": "wave14_3", "vfx_recipe": "barbarian_wave14_active_6", "anim": "Melee_1H_Attack_Jump_Chop", "mechanic": "reaction", "icon": SKILL_ICONS + "downward_smash.png", "desc": "Nhảy lên giáng một cú đập khổng lồ, kích nổ mọi hiệu ứng nguyên tố trên mặt đất."},
	"barbarian_wave14_passive_1": {"name": "Tôi Luyện Chiến Trận", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_p1", "mechanic": "passive", "icon": SKILL_ICONS + "war_cry_quake.png", "desc": "Tôi luyện chiến trận: tăng máu tối đa."},
	"barbarian_wave14_passive_2": {"name": "Da Dày", "kind": "passive", "unlock_level": 5, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_1", "vfx_recipe": "wave14_barbarian_p2", "mechanic": "passive", "icon": SKILL_ICONS + "earth_plates.png", "desc": "Da dày như đất nung: tăng giáp."},
	"barbarian_wave14_passive_3": {"name": "Cái Giá Bằng Máu", "kind": "passive", "unlock_level": 10, "start_level": 0, "bonus_per_level": {"atk": 1.5}, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_p3", "mechanic": "passive", "icon": SKILL_ICONS + "berserk_blood_rage.png", "desc": "Cái giá bằng máu: tăng tấn công."},
	"barbarian_wave14_passive_4": {"name": "Lò Cuồng Nộ", "kind": "passive", "unlock_level": 20, "start_level": 0, "bonus_per_level": {"crit_dmg": 0.04}, "branch": "wave14_2", "vfx_recipe": "wave14_barbarian_p4", "mechanic": "passive", "icon": SKILL_ICONS + "aura_flame.png", "desc": "Lò cuồng nộ: chí mạng mạnh hơn."},
	"barbarian_wave14_passive_5": {"name": "Thế Đứng Vững", "kind": "passive", "unlock_level": 30, "start_level": 0, "bonus_per_level": {"armor": 2.0}, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_p5", "mechanic": "passive", "icon": SKILL_ICONS + "iron_skin_guard.png", "desc": "Thế đứng vững: tăng giáp."},
	"barbarian_wave14_passive_6": {"name": "Trái Tim Chiến Binh", "kind": "passive", "unlock_level": 40, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_3", "vfx_recipe": "wave14_barbarian_p6", "mechanic": "passive", "icon": SKILL_ICONS + "buff_rise.png", "desc": "Trái tim chiến binh: tăng máu tối đa."},
	"barbarian_wave14_passive_7": {"name": "Cú Siết Nghiền", "kind": "passive", "unlock_level": 60, "start_level": 0, "bonus_per_level": {"crit": 1.0}, "branch": "wave14_4", "vfx_recipe": "wave14_barbarian_p7", "mechanic": "passive", "icon": SKILL_ICONS + "claw_triple.png", "desc": "Cú siết nghiền: tăng tỉ lệ chí mạng."},
	"barbarian_wave14_passive_8": {"name": "Sức Bền", "kind": "passive", "unlock_level": 80, "start_level": 0, "bonus_per_level": {"hp": 15.0}, "branch": "wave14_4", "vfx_recipe": "wave14_barbarian_p8", "mechanic": "passive", "icon": SKILL_ICONS + "earth_golem_call.png", "desc": "Sức bền: tăng máu tối đa."},
}

const CLASS_DEFS := {
	"knight": {
		"shield_bash": {"element": "earth", "name": "Khiên Chấn", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 5.0, "mana": 12.0, "range": 3.0, "aoe": true, "status": "stun", "status_time": 1.0, "desc": "Đập khiên làm choáng kẻ địch xung quanh."},
		"guard_wall": {"name": "Thành Lũy", "kind": "passive", "unlock_level": 1, "start_level": 0, "bonus_per_level": {"armor": 4.0}, "desc": "Tường thành vững chãi: tăng Giáp."},
		"armor_break": {"name": "Phá Giáp", "kind": "active", "unlock_level": 2, "start_level": 1, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 3.6, "desc": "Đòn chém nặng giáng thẳng vào mục tiêu."},
		"aether_oath": {"name": "Lời Thề Aether", "kind": "passive", "unlock_level": 2, "start_level": 0, "bonus_per_level": {"armor": 2.0, "hp": 12.0}, "desc": "Lời thề Aether che chở: tăng Giáp và Máu tối đa."},
		"aether_citadel": {"name": "Thành Trì Aether", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.0, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 40.0, "range": 4.5, "aoe": true, "desc": "Dựng khiên lớn và phản kích trong vùng."}
	},
	"mage": {
		"fire_bolt": {"name": "Quả Cầu Lửa", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.7, "mult_per_level": 0.25, "cooldown": 2.5, "mana": 10.0, "range": 8.0, "status": "burn", "status_time": 2.0, "desc": "Bắn một quả cầu lửa gây thiêu đốt."},
		"frost_ring": {"element": "water", "name": "Vòng Băng", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.1, "mult_per_level": 0.15, "cooldown": 8.0, "mana": 20.0, "range": 4.0, "aoe": true, "status": "slow", "status_time": 2.5, "desc": "Tạo vùng băng làm chậm kẻ địch."},
		"aether_beam": {"element": "light", "name": "Tia Aether", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.2, "mult_per_level": 0.3, "cooldown": 9.0, "mana": 26.0, "range": 8.0, "desc": "Tích tụ rồi phóng tia năng lượng."},
		"mana_shield": {"name": "Khiên Mana", "kind": "passive", "unlock_level": 2, "start_level": 0, "bonus_per_level": {"mana": 8.0, "armor": 1.5}, "desc": "Lớp khiên mana mỏng bao quanh người: tăng Mana tối đa và Giáp."},
		"lighthouse_fall": {"name": "Thiên Thạch Hải Đăng", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.4, "mult_per_level": 0.5, "cooldown": 25.0, "mana": 50.0, "range": 6.0, "aoe": true, "hits": 3, "ground_target": true, "hit_delay": 0.9, "desc": "Gọi mưa thiên thạch xuống một vùng lớn."}
	},
	"ranger": {
		"charged_shot": {"name": "Phát Bắn Nạp Lực", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.9, "mult_per_level": 0.3, "cooldown": 4.0, "mana": 8.0, "range": 10.0, "desc": "Kéo căng cung để bắn xuyên mục tiêu."},
		"root_trap": {"name": "Bẫy Rễ", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.0, "mult_per_level": 0.15, "cooldown": 9.0, "mana": 14.0, "range": 5.0, "aoe": true, "status": "root", "status_time": 2.5, "ground_target": true, "hit_delay": 0.4, "desc": "Đặt bẫy giữ chân kẻ địch."},
		"multi_shot": {"element": "fire", "name": "Bắn Loạt", "kind": "active", "unlock_level": 2, "start_level": 0, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 8.0, "mana": 18.0, "range": 10.0, "aoe": true, "desc": "Bắn nhiều mũi tên theo hình quạt."},
		"wind_step": {"name": "Bước Gió", "kind": "passive", "unlock_level": 2, "start_level": 0, "bonus_per_level": {"dodge": 1.0}, "desc": "Bước chân theo gió: tăng Né tránh."},
		"starfall_barrage": {"name": "Mưa Sao", "kind": "active", "ultimate": true, "unlock_level": 3, "start_level": 0, "mult": 3.1, "mult_per_level": 0.45, "cooldown": 24.0, "mana": 42.0, "range": 9.0, "aoe": true, "hits": 3, "ground_target": true, "hit_delay": 0.8, "desc": "Gọi loạt mũi tên ánh sao xuống khu vực chỉ định."}
	},
	"barbarian": {
		"heavy_chop": {"element": "metal", "name": "Chém Nặng", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 2.0, "mult_per_level": 0.3, "cooldown": 5.0, "mana": 10.0, "range": 3.2, "desc": "Chém nặng gây hất lùi."},
		"leap_slam": {"name": "Địa Chấn", "kind": "active", "unlock_level": 1, "start_level": 1, "mult": 1.5, "mult_per_level": 0.2, "cooldown": 8.0, "mana": 16.0, "range": 4.0, "aoe": true, "desc": "Nhảy tới và đập đất tạo shockwave."},
		"rage": {"name": "Cuồng Nộ", "kind": "passive", "unlock_level": 2, "start_level": 0, "bonus_per_level": {"atk": 2.0, "crit_dmg": 0.02}, "desc": "Máu nóng sôi sục: tăng Công và sát thương chí mạng."},
		"iron_skin": {"name": "Da Thép", "kind": "passive", "unlock_level": 2, "start_level": 0, "bonus_per_level": {"armor": 3.0, "hp": 8.0}, "desc": "Da cứng như thép: tăng Giáp và Máu tối đa."},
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
	if definition.is_empty():
		return definition
	var skill := definition.duplicate()
	if not skill.has("element"):
		skill["element"] = CharacterDB.get_def(character_id)["element"]
	var v2: String = icon_v2(character_id, id)
	if not v2.is_empty():
		skill["icon"] = v2
	return skill


## Icon kỹ năng v2 (nền nguyên tố + hình bóng game-icons), rỗng nếu chưa có.
static func icon_v2(character_id: String, id: String) -> String:
	var path: String = "res://assets/icons/skills_v2/%s_%s.png" % [character_id, id]
	return path if ResourceLoader.exists(path) else ""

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
	var bonus: Dictionary = d.get("bonus_per_level", {})
	for stat: String in bonus:
		var value := float(bonus[stat]) * level
		if stat in ["skill_power", "crit_dmg", "damage_reduction", "lifesteal", "healing_power"]:
			return "+%s%% %s" % [String.num(value * 100.0, 2).replace(".", ","), BONUS_LABELS.get(stat, stat)]
		return "+%s %s" % [String.num(value, 2), BONUS_LABELS.get(stat, stat)]
	for key in ["dodge_per_level", "crit_per_level", "armor_per_level", "block_per_level", "mana_per_level", "speed_per_level", "rage_per_level", "skill_power_per_level"]:
		if d.has(key):
			var stat_key: String = key.replace("_per_level", "")
			return "+%s %s" % [String.num(float(d[key]) * level, 2), BONUS_LABELS.get(stat_key, stat_key)]
	return ""
