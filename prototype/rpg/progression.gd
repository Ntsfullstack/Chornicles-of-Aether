class_name ProgressionSystem
## Shared level, realm and post-100 progression rules.

const MAX_LEVEL: int = 100
const REALM_CAPS: Array[int] = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
const REALM_NAMES: Array[String] = [
	"Tân Binh", "Lữ Khách", "Mạo Hiểm Giả", "Hiệp Sĩ Đồng", "Hiệp Sĩ Bạc",
	"Hiệp Sĩ Vàng", "Anh Hùng", "Nhà Vô Địch", "Bán Thần", "Sứ Giả Aether"
]
const REALM_ITEMS: Array[String] = [
	"realm_seed", "realm_seed", "realm_seed", "realm_crystal", "realm_crystal",
	"realm_crystal", "aether_core", "aether_core", "aether_core", "aether_core"
]

static func exp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return roundi(150.0 + 40.0 * float(level) + 6.0 * float(level * level) + 0.0021 * pow(float(level), 4.2))

static func realm_index_for_level(level: int) -> int:
	for index: int in REALM_CAPS.size():
		if level <= REALM_CAPS[index]:
			return index
	return REALM_CAPS.size() - 1

static func realm_name(index: int) -> String:
	return REALM_NAMES[clampi(index, 0, REALM_NAMES.size() - 1)]

static func cap_for_realm(index: int) -> int:
	return REALM_CAPS[clampi(index, 0, REALM_CAPS.size() - 1)]

static func next_realm_index(index: int) -> int:
	return mini(index + 1, REALM_CAPS.size() - 1)

static func breakthrough_item(index: int) -> String:
	return REALM_ITEMS[clampi(index, 0, REALM_ITEMS.size() - 1)]

static func breakthrough_cost(index: int) -> int:
	return 1 + int(index / 2)

static func challenge_for(index: int, character_id: String) -> Dictionary:
	var target: int = cap_for_realm(index)
	return {
		"id": "heart_demon_%02d" % target,
		"title": "Bóng Phản Chiếu · %s" % realm_name(index),
		"realm": index,
		"level": target,
		"enemy_rank": "champion" if index < 8 else "boss",
		"enemy_archetype": "heart_demon_%s" % character_id,
		"arena": "realm_arena_%02d" % target,
		"requires_item": breakthrough_item(index),
		"item_count": breakthrough_cost(index),
		"rewards": {"skill_points": 2 + index, "inner_slot": 1 if index in [1, 3, 5, 7, 9] else 0, "martial_rank": 1},
	}

static func target_tu_vi(total_exp: int) -> int:
	return maxi(0, total_exp / 10000)

