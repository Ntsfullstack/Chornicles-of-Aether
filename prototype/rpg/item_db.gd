class_name ItemDB
## Toàn bộ vật phẩm của prototype. Chỉnh cân bằng tại đây.
## Model lấy từ các gói KayKit (CC0); icon chụp bằng tools/bake_item_icons.gd.

const K := "res://assets/kaykit/"
const ICONS := "res://prototype/icons/items/"
## [id, tên, độ hiếm, loại, ô, chỉ số, hiệu ứng, model, mô tả]
const DEFS := [
	# --- Vũ khí ---
	["dagger_traveler", "Dao Găm Lữ Khách", "R", "equipment", "weapon", {"atk": 12, "crit": 4.0, "dodge": 3.0}, {},
		"res://assets/custom/weapons/dagger_traveler.glb", "Con dao bạn mang theo khi rơi xuống. Nhẹ, cũ, nhưng chưa từng phản bội."],
	["axe_terracotta", "Rìu Đất Nung", "R", "equipment", "weapon", {"atk": 14, "dodge": -2.0}, {},
		"res://assets/custom/weapons/axe_terracotta.glb", "Nặng tay, chém đau, nhưng làm chậm bước né."],
	["sword_mistblue", "Kiếm Lam Vụ", "SR", "equipment", "weapon", {"atk": 18, "crit": 3.0}, {},
		"res://assets/custom/weapons/sword_mistblue.glb", "Lưỡi kiếm ánh xanh, rèn từ sắt rừng Lam Vụ."],
	["sword_ancient", "Kiếm Cổ Ngữ", "SSR", "equipment", "weapon", {"atk": 28, "crit": 6.0, "mana": 20}, {},
		"res://assets/custom/weapons/sword_ancient.glb", "Khắc chữ của bầu trời. Rung nhẹ khi ở gần hải đăng."],
	["class_sword", "Kiếm Hiệp Sĩ", "R", "equipment", "weapon", {"atk": 11, "armor": 2}, {},
		K + "adventurers/props/sword_1handed.gltf", "Thanh kiếm khởi đầu của Hiệp Sĩ Aether."],
	["class_staff", "Trượng Hải Đăng", "R", "equipment", "weapon", {"atk": 9, "mana": 12}, {},
		K + "adventurers/props/staff.gltf", "Trượng dẫn dòng Aether của Pháp Sư Hải Đăng."],
	["class_bow", "Cung Lam Vụ", "R", "equipment", "weapon", {"atk": 9, "crit": 2.0}, {},
		K + "adventurers/props/bow.gltf", "Cây cung nhẹ dành cho Cung Thủ Lam Vụ."],
	["class_axe", "Rìu Cuồng Chiến", "R", "equipment", "weapon", {"atk": 15, "armor": -1}, {},
		K + "adventurers/props/axe_2handed.gltf", "Rìu nặng đổi tốc độ lấy sức phá hủy."],
	# --- Giáp ---
	["cloak_moss", "Áo Choàng Rêu", "R", "equipment", "armor", {"armor": 10, "hp": 40}, {},
		"res://assets/custom/items/cloak_moss.glb", "Áo choàng vải dày nhuộm màu rêu rừng."],
	["armor_bone", "Giáp Xương Cổ", "SR", "equipment", "armor", {"armor": 24, "hp": 70, "dodge": -1.5}, {},
		"res://assets/custom/items/armor_bone.glb", "Ghép từ xương của những kẻ gác mộ. Chắc chắn đến rợn người."],
	# --- Phụ kiện ---
	["lantern_star", "Đèn Lồng Tinh Tú", "R", "equipment", "accessory", {"mana": 30}, {},
		"res://assets/custom/items/lantern_star.glb", "Ngọn lửa nhỏ không bao giờ tắt."],
	["compass_aether", "La Bàn Aether", "SR", "equipment", "accessory", {"dodge": 4.0, "crit": 2.0}, {},
		"res://assets/custom/items/compass_aether.glb", "Kim la bàn luôn chỉ về phía hải đăng trên trời."],
	["candle_skull", "Nến Đầu Lâu", "SR", "equipment", "accessory", {"atk": 5, "crit": 4.0}, {},
		"res://assets/custom/items/candle_skull.glb", "Ánh nến xanh khiến kẻ thù để lộ chỗ yếu."],
	# --- Tiêu hao ---
	["stone_heal", "Đá Hồi Phục", "R", "consumable", "", {}, {"heal": 60},
		K + "resources/models/Stone_Chunks_Small.gltf", "Bóp vỡ để hồi 60 HP."],
	["jar_mana", "Nến Tinh Chất", "R", "consumable", "", {}, {"mana": 40},
		K + "halloween/models/candle_triple.gltf", "Thắp lên để hồi 40 Mana."],
	# --- Nguyên liệu (rơi từ quái) ---
	["sea_chart_piece", "Mảnh Hải Đồ", "SR", "key", "", {}, {}, "res://assets/quaternius/pirate/UI_Paper.gltf", "Một góc hải đồ cũ của Tobin, vẽ đường tới Vịnh Xác Tàu."],
	["aether_trace", "Mảnh Aether nứt", "R", "material", "", {}, {}, K + "resources/models/Iron_Nugget_Large.gltf", "Manh mối từ nghĩa địa Lam Vụ."],
	["ore_iron", "Quặng Sắt", "R", "material", "", {}, {}, K + "resources/models/Iron_Nugget_Large.gltf", "Nguyên liệu rèn cơ bản."],
	["ore_copper", "Quặng Đồng", "R", "material", "", {}, {}, K + "resources/models/Copper_Nugget_Large.gltf", "Nguyên liệu rèn."],
	["ore_silver", "Quặng Bạc", "SR", "material", "", {}, {}, K + "resources/models/Silver_Nugget_Large.gltf", "Nguyên liệu rèn quý."],
	["ore_gold", "Quặng Vàng", "SSR", "material", "", {}, {}, K + "resources/models/Gold_Nugget_Large.gltf", "Nguyên liệu rèn hiếm."],
	["realm_seed", "Mầm Thăng Hạng", "SR", "material", "", {}, {}, K + "resources/models/Iron_Nugget_Large.gltf", "Tinh chất dùng cho thử thách thăng hạng bậc đầu."],
	["realm_crystal", "Tinh Thể Thăng Hạng", "SSR", "material", "", {}, {}, K + "resources/models/Silver_Nugget_Large.gltf", "Tinh thể cô đặc rơi ở các vùng trung cấp."],
	["aether_core", "Lõi Aether", "UR", "material", "", {}, {}, K + "resources/models/Gold_Nugget_Large.gltf", "Lõi Aether cần cho thăng hạng bậc cao."],
	["martial_tome_fragment", "Trang Sách Cổ", "SR", "material", "", {}, {}, K + "adventurers/props/spellbook_closed.gltf", "Trang sách cổ dùng nâng Chiến Kỹ lên cấp cao."],
	["appraisal_scroll", "Cuộn Giám Định", "R", "material", "", {}, {}, K + "adventurers/props/spellbook_open.gltf", "Đọc to lời chú trên cuộn để lộ chỉ số ẩn của một món trang bị. Dùng tại lò rèn."],
	["reforge_stone", "Đá Tái Rèn", "SR", "material", "", {}, {}, K + "resources/models/Stone_Chunks_Small.gltf", "Đá nung chảy ma lực, dùng ở lò rèn để rèn lại một chỉ số ẩn."],
	# Items (Đợt B6): Khóa Dòng Affix ở Lò Rèn Hagan — id thống nhất với agent endgame (thưởng hầm khó).
	["stone_affix_lock", "Đá Khóa Dòng", "SSR", "material", "", {}, {}, K + "resources/models/Stone_Chunks_Small.gltf", "Đá khắc ấn phong, dùng ở Lò Rèn Hagan để giữ nguyên một chỉ số ẩn khi tẩy lại các dòng còn lại."],
	# Endgame (Đợt B4): tiền tệ Rạn Nứt Aether, rơi sau mỗi phòng/ván Rạn Nứt.
	["rift_point", "Điểm Rạn Nứt", "SR", "material", "", {}, {}, K + "resources/models/Gold_Nugget_Large.gltf", "Tinh thể vỡ từ Rạn Nứt Aether. Tích lũy để đổi phần thưởng endgame."],
	["arena_point", "Điểm Đấu Trường", "SR", "material", "", {}, {}, K + "resources/models/Silver_Nugget_Large.gltf", "Huy hiệu thắng Đấu Bóng Ma. Tích lũy để đổi trang phục, hào quang và đá tẩy."],  # LiveOps C2
	["aether_shard", "Mảnh Aether", "SSR", "material", "", {}, {}, K + "resources/models/Gold_Nugget_Large.gltf", "Mảnh Aether dùng cho tinh luyện cao cấp."],
	# --- Bộ trang bị vùng ---
	["grove_armor", "Giáp Lá Rừng Lam", "SR", "equipment", "armor", {"armor": 30, "hp": 90}, {}, "res://assets/custom/items/grove_armor.glb", "Một mảnh của Bộ Lá Rừng Lam."],
	["grove_amulet", "Bùa Lá Rừng Lam", "SR", "equipment", "accessory", {"hp": 45, "mana": 12}, {}, "res://assets/custom/items/grove_amulet.glb", "Một mảnh của Bộ Lá Rừng Lam."],
	["grove_charm", "Ấn Lá Rừng Lam", "SSR", "equipment", "accessory", {"armor": 12, "dodge": 3}, {}, "res://assets/custom/items/grove_charm.glb", "Một mảnh của Bộ Lá Rừng Lam."],
	["grove_ring", "Nhẫn Lá Rừng Lam", "SSR", "equipment", "ring", {"hp": 55, "crit": 2}, {}, "res://assets/custom/items/grove_ring.glb", "Một mảnh của Bộ Lá Rừng Lam."],
	["tide_armor", "Giáp Sóng Bạc", "SR", "equipment", "armor", {"armor": 34, "hp": 70}, {}, "res://assets/custom/items/tide_armor.glb", "Một mảnh của Bộ Sóng Bạc."],
	["tide_amulet", "Bùa Sóng Bạc", "SR", "equipment", "accessory", {"mana": 35, "crit": 3}, {}, "res://assets/custom/items/tide_amulet.glb", "Một mảnh của Bộ Sóng Bạc."],
	["tide_charm", "Ấn Sóng Bạc", "SSR", "equipment", "accessory", {"atk": 8, "dodge": 3}, {}, "res://assets/custom/items/tide_charm.glb", "Một mảnh của Bộ Sóng Bạc."],
	["tide_ring", "Nhẫn Sóng Bạc", "SSR", "equipment", "ring", {"mana": 40, "crit": 4}, {}, "res://assets/custom/items/tide_ring.glb", "Một mảnh của Bộ Sóng Bạc."],
	["mire_armor", "Giáp Bùn Tối", "SR", "equipment", "armor", {"armor": 42, "hp": 60}, {}, "res://assets/custom/items/mire_armor.glb", "Một mảnh của Bộ Bùn Tối."],
	["mire_amulet", "Bùa Bùn Tối", "SR", "equipment", "accessory", {"armor": 18, "hp": 35}, {}, "res://assets/custom/items/mire_amulet.glb", "Một mảnh của Bộ Bùn Tối."],
	["mire_charm", "Ấn Bùn Tối", "SSR", "equipment", "accessory", {"armor": 22, "mana": 20}, {}, "res://assets/custom/items/mire_charm.glb", "Một mảnh của Bộ Bùn Tối."],
	["mire_ring", "Nhẫn Bùn Tối", "SSR", "equipment", "ring", {"armor": 20, "crit": 4}, {}, "res://assets/custom/items/mire_ring.glb", "Một mảnh của Bộ Bùn Tối."],
	["star_armor", "Giáp Đá Sao", "SSR", "equipment", "armor", {"armor": 52, "hp": 110}, {}, "res://assets/custom/items/star_armor.glb", "Một mảnh của Bộ Đá Sao."],
	["star_amulet", "Bùa Đá Sao", "SSR", "equipment", "accessory", {"hp": 70, "mana": 30}, {}, "res://assets/custom/items/star_amulet.glb", "Một mảnh của Bộ Đá Sao."],
	["star_charm", "Ấn Đá Sao", "UR", "equipment", "accessory", {"armor": 24, "crit": 5}, {}, "res://assets/custom/items/star_charm.glb", "Một mảnh của Bộ Đá Sao."],
	["star_ring", "Nhẫn Đá Sao", "UR", "equipment", "ring", {"hp": 85, "crit": 7}, {}, "res://assets/custom/items/star_ring.glb", "Một mảnh của Bộ Đá Sao."],
	["coral_armor", "Giáp San Hô Đỏ", "SSR", "equipment", "armor", {"armor": 62, "hp": 135}, {}, "res://assets/custom/items/coral_armor.glb", "Một mảnh của Bộ San Hô Đỏ."],
	["coral_amulet", "Bùa San Hô Đỏ", "SSR", "equipment", "accessory", {"hp": 80, "mana": 40}, {}, "res://assets/custom/items/coral_amulet.glb", "Một mảnh của Bộ San Hô Đỏ."],
	["coral_charm", "Ấn San Hô Đỏ", "UR", "equipment", "accessory", {"armor": 28, "crit": 6}, {}, "res://assets/custom/items/coral_charm.glb", "Một mảnh của Bộ San Hô Đỏ."],
	["coral_ring", "Nhẫn San Hô Đỏ", "UR", "equipment", "ring", {"hp": 100, "crit": 8}, {}, "res://assets/custom/items/coral_ring.glb", "Một mảnh của Bộ San Hô Đỏ."],
	["dragonscale_armor", "Giáp Vảy Rồng", "UR", "equipment", "armor", {"armor": 92, "hp": 210}, {}, "res://assets/custom/items/dragonscale_armor.glb", "Một mảnh của Bộ Vảy Rồng."],
	["dragonscale_amulet", "Bùa Vảy Rồng", "UR", "equipment", "accessory", {"hp": 140, "mana": 62}, {}, "res://assets/custom/items/dragonscale_amulet.glb", "Một mảnh của Bộ Vảy Rồng."],
	["dragonscale_charm", "Ấn Vảy Rồng", "UR", "equipment", "accessory", {"armor": 45, "atk": 18}, {}, "res://assets/custom/items/dragonscale_charm.glb", "Một mảnh của Bộ Vảy Rồng."],
	["dragonscale_ring", "Nhẫn Vảy Rồng", "UR", "equipment", "ring", {"hp": 160, "atk": 20}, {}, "res://assets/custom/items/dragonscale_ring.glb", "Một mảnh của Bộ Vảy Rồng."],
	["eclipse_armor", "Giáp Nhật Nguyệt", "UR", "equipment", "armor", {"armor": 76, "hp": 160}, {}, "res://assets/custom/items/eclipse_armor.glb", "Một mảnh của Bộ Nhật Nguyệt."],
	["eclipse_amulet", "Bùa Nhật Nguyệt", "UR", "equipment", "accessory", {"hp": 100, "mana": 50}, {}, "res://assets/custom/items/eclipse_amulet.glb", "Một mảnh của Bộ Nhật Nguyệt."],
	["eclipse_charm", "Ấn Nhật Nguyệt", "UR", "equipment", "accessory", {"armor": 36, "mana": 35}, {}, "res://assets/custom/items/eclipse_charm.glb", "Một mảnh của Bộ Nhật Nguyệt."],
	["eclipse_ring", "Nhẫn Nhật Nguyệt", "UR", "equipment", "ring", {"hp": 120, "atk": 12}, {}, "res://assets/custom/items/eclipse_ring.glb", "Một mảnh của Bộ Nhật Nguyệt."],
]

static var _cache: Dictionary = {}
static func _rarity_stat_multiplier(rarity: String) -> float:
	return {"R": 1.0, "SR": 1.28, "SSR": 1.62, "UR": 2.0}.get(rarity, 1.0)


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
			it.set_id = SetDB.set_for_item(it.id)
			it.icon_path = ICONS + it.id + ".png"
			if it.id == "class_staff":
				it.weapon_class = "staff"
			elif it.id == "class_sword":
				it.weapon_class = "one_hand"
			elif it.id == "class_bow":
				it.weapon_class = "bow"
			elif it.id == "class_axe":
				it.weapon_class = "two_hand"
			elif it.id == "dagger_traveler":
				it.weapon_class = "dagger"
				it.hold_scale = 0.65
			_cache[it.id] = it
		var definitions: Dictionary = FoodTreasure.data()["items"]
		for id: String in definitions:
			var info: Dictionary = definitions[id]
			var item: ItemData = ItemData.new()
			item.id = id
			item.item_name = info["name"]
			item.model_path = info["model"]
			item.description = info["description"]
			item.category = info["category"]
			item.slot = info["slot"]
			item.rarity = info["rarity"]
			item.stats = info["stats"]
			item.effect = info["effect"]
			item.model_tint = Color(str(info["tint"])) if not str(info["tint"]).is_empty() else Color.WHITE
			item.generated_icon_path = ICONS + id + ".png"
			_cache[id] = item
		for recipe: Dictionary in WeaponForge.recipes():
			var base_id: String = str(recipe.get("id", "weapon"))
			var base_attack: float = float(recipe.get("attack", 12.0))
			if recipe.get("source", "") == "rpg":
				var tier_item: ItemData = ItemData.new()
				tier_item.id = base_id
				tier_item.item_name = str(recipe.get("name", base_id))
				tier_item.rarity = str(recipe.get("rarity", WeaponForge.tier_rarity(int(recipe.get("tier", 1)))))
				tier_item.category = "equipment" if not recipe.get("tool", false) else "tool"
				tier_item.slot = "weapon" if not recipe.get("tool", false) else ""
				tier_item.stats = {"atk": roundf(base_attack), "crit": 2.0 if recipe.get("class", "") in ["dagger", "dual"] else 0.0}
				tier_item.description = str(recipe.get("description", ""))
				tier_item.model_path = str(recipe.get("model", ""))
				tier_item.icon_path = ""
				tier_item.generated_icon_path = "res://assets/weapons/icons/" + base_id + ".png"
				tier_item.hold_scale = float(recipe.get("hold_scale", 0.55))
				tier_item.weapon_class = str(recipe.get("class", "one_hand"))
				tier_item.material = str(recipe.get("material", "iron"))
				tier_item.weapon_element = str(recipe.get("element", "none"))
				tier_item.recipe_id = base_id
				_cache[tier_item.id] = tier_item
				continue
			# Vũ khí đặc trưng vùng: chỉ có bản UR (ghép từ mảnh / boss), giữ chất liệu gốc của model.
			var rarities: Array[String] = ["R", "SR", "SSR", "UR"]
			if recipe.get("signature", false):
				rarities = ["UR"]
			for rarity: String in rarities:
				var id: String = base_id + "_" + rarity.to_lower()
				var it: ItemData = ItemData.new()
				it.id = id
				it.item_name = str(recipe["name"])
				it.rarity = rarity
				it.category = "equipment"
				it.slot = "weapon"
				it.stats = {"atk": roundf(base_attack * _rarity_stat_multiplier(rarity)), "crit": 2.0 if str(recipe.get("class", "")) in ["dagger", "dual", "bow"] else 0.0}
				it.description = str(recipe["description"])
				it.model_path = WeaponParts.model_path(str(recipe["model"]))
				var fallback_icon: String = "dagger_traveler" if recipe["class"] in ["dagger", "dual", "fist"] else "sword_mistblue"
				if recipe["class"] == "two_hand":
					fallback_icon = "axe_terracotta"
				it.icon_path = ICONS + fallback_icon + ".png"
				it.generated_icon_path = "res://assets/weapons/icons/" + base_id + ".png"
				it.hold_scale = float(recipe.get("hold_scale", 0.55))
				it.weapon_class = str(recipe.get("class", "one_hand"))
				it.material = str(recipe["material"]) if recipe.get("keep_material", false) else {"R": "iron", "SR": "silver", "SSR": "obsidian" if recipe["element"] == "dark" else "gold", "UR": recipe["material"] if recipe["material"] in ["obsidian", "ice", "moss"] else "moss"}.get(rarity, "iron")
				it.weapon_element = str(recipe.get("element", "none"))
				it.recipe_id = base_id
				_cache[id] = it
		for target_id: String in FragmentDB.specs():
			var target: ItemData = _cache.get(target_id) as ItemData
			if target == null:
				continue
			var spec: Dictionary = FragmentDB.specs()[target_id]
			var fragment: ItemData = ItemData.new()
			fragment.id = "frag_" + target_id
			fragment.item_name = "Mảnh " + target.item_name
			fragment.rarity = target.rarity
			fragment.category = "fragment"
			fragment.model_path = "res://assets/custom/items/frag_%s.glb" % str(spec["shape"])
			fragment.model_tint = FragmentDB.TINTS[target.rarity]
			fragment.icon_path = target.icon_path
			fragment.generated_icon_path = target.generated_icon_path
			fragment.description = "Gom đủ %d mảnh để ghép %s." % [int(spec["count"]), target.item_name]
			_cache[fragment.id] = fragment
	var out: Array[ItemData] = []
	for key: String in _cache:
		out.append(_cache[key] as ItemData)
	return out


static func get_item(id: String) -> ItemData:
	if _cache.is_empty():
		all()
	return _cache.get(id)
