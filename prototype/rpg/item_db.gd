class_name ItemDB
## Toàn bộ vật phẩm của prototype. Chỉnh cân bằng tại đây.
## Model lấy từ các gói KayKit (CC0); icon chụp bằng tools/bake_item_icons.gd.

const K := "res://assets/kaykit/"
const ICONS := "res://prototype/icons/items/"

## [id, tên, độ hiếm, loại, ô, chỉ số, hiệu ứng, model, mô tả]
const DEFS := [
	# --- Vũ khí ---
	["dagger_traveler", "Dao Găm Lữ Khách", "R", "equipment", "weapon", {"atk": 8}, {},
		K + "weapons/models/dagger_A.gltf", "Con dao bạn mang theo khi rơi xuống. Nhẹ, cũ, nhưng chưa từng phản bội."],
	["axe_terracotta", "Rìu Đất Nung", "R", "equipment", "weapon", {"atk": 14, "dodge": -2.0}, {},
		K + "weapons/models/axe_A.gltf", "Nặng tay, chém đau, nhưng làm chậm bước né."],
	["sword_mistblue", "Kiếm Lam Vụ", "SR", "equipment", "weapon", {"atk": 18, "crit": 3.0}, {},
		K + "weapons/models/sword_B.gltf", "Lưỡi kiếm ánh xanh, rèn từ sắt rừng Lam Vụ."],
	["sword_ancient", "Kiếm Cổ Ngữ", "SSR", "equipment", "weapon", {"atk": 28, "crit": 6.0, "mana": 20}, {},
		K + "weapons/models/sword_E.gltf", "Khắc chữ của bầu trời. Rung nhẹ khi ở gần hải đăng."],
	["class_sword", "Kiếm Hiệp Sĩ", "R", "equipment", "weapon", {"atk": 11, "armor": 2}, {},
		K + "adventurers/props/sword_1handed.gltf", "Thanh kiếm khởi đầu của Hiệp Sĩ Aether."],
	["class_staff", "Trượng Hải Đăng", "R", "equipment", "weapon", {"atk": 6, "mana": 12}, {},
		K + "adventurers/props/staff.gltf", "Trượng dẫn dòng Aether của Pháp Sư Hải Đăng."],
	["class_bow", "Cung Lam Vụ", "R", "equipment", "weapon", {"atk": 9, "crit": 2.0}, {},
		K + "adventurers/props/bow.gltf", "Cây cung nhẹ dành cho Cung Thủ Lam Vụ."],
	["class_axe", "Rìu Cuồng Chiến", "R", "equipment", "weapon", {"atk": 15, "armor": -1}, {},
		K + "adventurers/props/axe_2handed.gltf", "Rìu nặng đổi tốc độ lấy sức phá hủy."],
	# --- Giáp ---
	["cloak_moss", "Áo Choàng Rêu", "R", "equipment", "armor", {"armor": 10, "hp": 40}, {},
		K + "resources/models/Textiles_A.gltf", "Áo choàng vải dày nhuộm màu rêu rừng."],
	["armor_bone", "Giáp Xương Cổ", "SR", "equipment", "armor", {"armor": 24, "hp": 70, "dodge": -1.5}, {},
		K + "halloween/models/ribcage.gltf", "Ghép từ xương của những kẻ gác mộ. Chắc chắn đến rợn người."],
	# --- Phụ kiện ---
	["lantern_star", "Đèn Lồng Tinh Tú", "R", "equipment", "accessory", {"mana": 30}, {},
		K + "tools/models/lantern.gltf", "Ngọn lửa nhỏ không bao giờ tắt."],
	["compass_aether", "La Bàn Aether", "SR", "equipment", "accessory", {"dodge": 4.0, "crit": 2.0}, {},
		K + "tools/models/compass_base.gltf", "Kim la bàn luôn chỉ về phía hải đăng trên trời."],
	["candle_skull", "Nến Đầu Lâu", "SR", "equipment", "accessory", {"atk": 5, "crit": 4.0}, {},
		K + "halloween/models/skull_candle.gltf", "Ánh nến xanh khiến kẻ thù để lộ chỗ yếu."],
	# --- Tiêu hao ---
	["stone_heal", "Đá Hồi Phục", "R", "consumable", "", {}, {"heal": 60},
		K + "resources/models/Stone_Chunks_Small.gltf", "Bóp vỡ để hồi 60 HP."],
	["jar_mana", "Nến Tinh Chất", "R", "consumable", "", {}, {"mana": 40},
		K + "halloween/models/candle_triple.gltf", "Thắp lên để hồi 40 Mana."],
	# --- Nguyên liệu (rơi từ quái) ---
	["aether_trace", "Mảnh Aether nứt", "R", "material", "", {}, {}, K + "resources/models/Iron_Nugget_Large.gltf", "Manh mối từ nghĩa địa Lam Vụ."],
	["ore_iron", "Quặng Sắt", "R", "material", "", {}, {}, K + "resources/models/Iron_Nugget_Large.gltf", "Nguyên liệu rèn cơ bản."],
	["ore_copper", "Quặng Đồng", "R", "material", "", {}, {}, K + "resources/models/Copper_Nugget_Large.gltf", "Nguyên liệu rèn."],
	["ore_silver", "Quặng Bạc", "SR", "material", "", {}, {}, K + "resources/models/Silver_Nugget_Large.gltf", "Nguyên liệu rèn quý."],
	["ore_gold", "Quặng Vàng", "SSR", "material", "", {}, {}, K + "resources/models/Gold_Nugget_Large.gltf", "Nguyên liệu rèn hiếm."],
]

static var _cache: Dictionary = {}


static func all() -> Array[ItemData]:
	if _cache.is_empty():
		for d in DEFS:
			var it := ItemData.new()
			it.id = d[0]
			it.item_name = d[1]
			it.rarity = d[2]
			it.category = d[3]
			it.slot = d[4]
			it.stats = d[5]
			it.effect = d[6]
			it.model_path = d[7]
			it.description = d[8]
			it.icon_path = ICONS + it.id + ".png"
			_cache[it.id] = it
	var out: Array[ItemData] = []
	for d in DEFS:
		out.append(_cache[d[0]])
	return out


static func get_item(id: String) -> ItemData:
	if _cache.is_empty():
		all()
	return _cache.get(id)
