class_name CharacterDB
## Registry class nhan vat. Model/weapon path nam o day de UI, save va gameplay dung chung.

const ORDER := ["rogue", "knight", "mage", "ranger", "barbarian"]

const DEFS := {
	"rogue": {
		"element": "water",
		"starter_item": "dagger_traveler", "desc": "Kẻ lữ hành ẩn mình trong sương lam. Lao vào, chém nhanh rồi biến mất trước khi kẻ địch kịp phản đòn.",
		"name": "Lữ Khách Bóng Lam", "role": "Áp sát · Chí mạng", "difficulty": 2,
		"model": "res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb",
		"texture": "res://assets/kaykit/adventurers/characters/Rogue_Hooded_rogue_texture.png",
		"weapon": "res://assets/kaykit/adventurers/props/dagger.gltf",
		"weapon_scale": 0.55, "accent": Color("#6FE3FF"),
		"base_attributes": {"str": 5, "vit": 5, "int": 5, "agi": 7},
		"skills": ["jump_slash", "whirlwind", "shadow_step", "eagle_eye", "sky_dance"]
	},
	"knight": {
		"element": "metal",
		"starter_item": "class_sword", "desc": "Tấm khiên vững chãi của làng. Đứng tuyến đầu, chịu đòn và phá giáp những kẻ cứng đầu nhất.",
		"name": "Hiệp Sĩ Aether", "role": "Chống chịu · Phá giáp", "difficulty": 1,
		"model": "res://assets/kaykit/adventurers/characters/Knight.glb",
		"texture": "res://assets/kaykit/adventurers/characters/Knight_knight_texture.png",
		"weapon": "res://assets/kaykit/adventurers/props/sword_1handed.gltf",
		"weapon_scale": 0.62, "accent": Color("#F3D58A"),
		"base_attributes": {"str": 7, "vit": 8, "int": 3, "agi": 4},
		"skills": ["shield_bash", "guard_wall", "armor_break", "aether_oath", "aether_citadel"]
	},
	"mage": {
		"element": "fire",
		"starter_item": "class_staff", "desc": "Người giữ ngọn lửa Hải Đăng. Khống chế từ xa bằng lửa, băng và tia Aether, nhưng thân thể mong manh.",
		"name": "Pháp Sư Hải Đăng", "role": "Tầm xa · Kiểm soát", "difficulty": 3,
		"model": "res://assets/kaykit/adventurers/characters/Mage.glb",
		"texture": "res://assets/kaykit/adventurers/characters/Mage_mage_texture.png",
		"weapon": "res://assets/kaykit/adventurers/props/staff.gltf",
		"weapon_scale": 0.62, "accent": Color("#B07CFF"),
		"base_attributes": {"str": 3, "vit": 4, "int": 8, "agi": 5},
		"skills": ["fire_bolt", "frost_ring", "aether_beam", "mana_shield", "lighthouse_fall"]
	},
	"ranger": {
		"element": "wood",
		"starter_item": "class_bow", "desc": "Thợ săn rừng Lam Vụ. Giữ khoảng cách, đặt bẫy và trút mưa tên xuống bầy quái.",
		"name": "Cung Thủ Lam Vụ", "role": "Tầm xa · Bẫy", "difficulty": 2,
		"model": "res://assets/kaykit/adventurers/characters/Ranger.glb",
		"texture": "res://assets/kaykit/adventurers/characters/Ranger_ranger_texture.png",
		"weapon": "res://assets/kaykit/adventurers/props/bow.gltf",
		"weapon_scale": 0.6, "accent": Color("#7CF2A8"),
		"base_attributes": {"str": 5, "vit": 4, "int": 4, "agi": 8},
		"skills": ["charged_shot", "root_trap", "multi_shot", "wind_step", "starfall_barrage"]
	},
	"barbarian": {
		"element": "earth",
		"starter_item": "class_axe", "desc": "Chiến binh đất nung không biết lùi bước. Càng bị thương càng đánh mạnh, mỗi nhát rìu làm rung chuyển mặt đất.",
		"name": "Cuồng Chiến Đất Nung", "role": "Cận chiến · Cuồng nộ", "difficulty": 2,
		"model": "res://assets/kaykit/adventurers/characters/Barbarian.glb",
		"texture": "res://assets/kaykit/adventurers/characters/Barbarian_barbarian_texture.png",
		"weapon": "res://assets/kaykit/adventurers/props/axe_2handed.gltf",
		"weapon_scale": 0.68, "accent": Color("#FF8A5B"),
		"base_attributes": {"str": 9, "vit": 7, "int": 2, "agi": 3},
		"skills": ["heavy_chop", "leap_slam", "rage", "iron_skin", "earthshatter"]
	}
}

static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, DEFS["rogue"])

static func exists(id: String) -> bool:
	return DEFS.has(id)

static func display_name(id: String) -> String:
	return str(get_def(id).get("name", id))

static func base_attributes(id: String) -> Dictionary:
	return get_def(id).get("base_attributes", {}).duplicate(true)
