class_name CharacterStats
extends RefCounted
## Chỉ số, cấp độ, túi đồ, trang bị, kỹ năng của người chơi.
##
## CÂN BẰNG (nhân vật cấp 1, mỗi chỉ số gốc = 5, dao găm + áo choàng rêu):
##   HP 175+40 · Mana 80 · Tấn công 26 · Giáp 12.5 (giảm 11%) · Né 3.1% · Chí mạng 6.8%
##   Bộ xương thường: 60–90 HP, đánh 10–14 → người chơi hạ 1 con trong ~3 đòn,
##   chịu được ~20 đòn của quái. Lên cấp mỗi ~3 con quái ở đầu game.

signal changed
signal leveled_up(new_level: int)

const ATTRIBUTES := ["str", "vit", "int", "agi"]
const ATTRIBUTE_NAMES := {"str": "Sức mạnh", "vit": "Thể chất", "int": "Trí tuệ", "agi": "Nhanh nhẹn"}
const ATTRIBUTE_HINTS := {
	"str": "+2 Tấn công",
	"vit": "+15 HP, +0.5 Giáp",
	"int": "+8 Mana, +2% ST kỹ năng",
	"agi": "+Né, +Chí mạng (giảm dần)",
}
const POINTS_PER_LEVEL := 5
const SKILL_POINTS_PER_LEVEL := 1
const DODGE_CAP := 40.0
const CRIT_CAP := 60.0

var level: int = 1
var xp: int = 0
var character_id: String = "rogue"
var weapon_element: String = ""
var attributes: Dictionary = {"str": 5, "vit": 5, "int": 5, "agi": 5}
var attribute_points: int = 0
var skill_points: int = 0
var skill_levels: Dictionary = {}
var _equipped_skill_two := ""
var equipped: Dictionary = {"weapon": null, "armor": null, "accessory_1": null, "accessory_2": null, "ring": null}
## Túi đồ: mảng {"item": ItemData, "count": int}. Trang bị đang mặc KHÔNG nằm trong túi.
var inventory: Array[Dictionary] = []
var gold: int = 0


func _init() -> void:
	configure_character("rogue")


func configure_character(id: String) -> void:
	character_id = id if CharacterDB.exists(id) else "rogue"
	weapon_element = ""
	_equipped_skill_two = ""
	attributes = CharacterDB.base_attributes(character_id)
	skill_levels.clear()
	for skill_id in SkillDB.skill_ids(character_id):
		skill_levels[skill_id] = int(SkillDB.get_for(skill_id, character_id).get("start_level", 0))


func character_def() -> Dictionary:
	return CharacterDB.get_def(character_id)

func weapon_element_override() -> String:
	var entry: Variant = equipped.get("weapon")
	if entry is Dictionary:
		var item: ItemData = entry.item
		var element: String = str(entry.get("weapon_element", item.weapon_element))
		if element != "none" and Elements.valid(element):
			return element
	return weapon_element


func attack_element() -> String:
	var element: String = weapon_element_override()
	return element if not element.is_empty() else str(character_def().get("element", "none"))


static func weapon_class_for_entry(entry: Dictionary) -> String:
	if entry.is_empty() or entry.get("item") == null:
		return "one_hand"
	var explicit: String = str(entry.get("weapon_class", ""))
	if not explicit.is_empty():
		return explicit
	var item: ItemData = entry.item
	return item.weapon_class if not item.weapon_class.is_empty() else "one_hand"

func active_weapon_class() -> String:
	var entry: Variant = equipped.get("weapon")
	return weapon_class_for_entry(entry if entry is Dictionary else {})

static func allowed_weapon_classes(character: String) -> Array[String]:
	return WeaponTypes.allowed(character)


func can_equip_weapon(entry: Dictionary) -> bool:
	return weapon_class_for_entry(entry) in allowed_weapon_classes(character_id)

func skill_ids() -> Array:
	return SkillDB.skill_ids(character_id)

func skill_definition(id: String) -> Dictionary:
	return SkillDB.get_for(id, character_id)


# ---------- Cấp độ ----------
static func exp_to_next(lv: int) -> int:
	return roundi(90.0 + 42.0 * float(lv) + 12.0 * float(lv * lv))


func add_exp(amount: int) -> int:
	var gained_levels := 0
	xp += amount
	while xp >= exp_to_next(level):
		xp -= exp_to_next(level)
		level += 1
		attribute_points += POINTS_PER_LEVEL
		skill_points += SKILL_POINTS_PER_LEVEL
		gained_levels += 1
		leveled_up.emit(level)
	changed.emit()
	return gained_levels


func has_unspent_points() -> bool:
	return attribute_points > 0 or skill_points > 0


# ---------- Chỉ số gốc ----------
func add_attribute(attr: String) -> bool:
	if attribute_points <= 0 or not attributes.has(attr):
		return false
	attributes[attr] += 1
	attribute_points -= 1
	changed.emit()
	return true


# ---------- Kỹ năng ----------
func skill_two_options() -> Array[String]:
	var skills: Array = character_def()["skills"]
	var options: Array[String] = []
	for i in range(1, skills.size() - 1):
		var id := str(skills[i])
		if skill_definition(id).get("kind") == "active":
			options.append(id)
	return options


func equipped_skill_two() -> String:
	return _equipped_skill_two if not _equipped_skill_two.is_empty() else skill_two_options()[0]


func equip_skill_two(id: String) -> bool:
	if id == equipped_skill_two() or skill_level(id) <= 0 or id not in skill_two_options():
		return false
	_equipped_skill_two = id
	changed.emit()
	return true


func skill_level(id: String) -> int:
	return int(skill_levels.get(id, 0))


func can_upgrade_skill(id: String) -> bool:
	var d := skill_definition(id)
	return skill_points > 0 and skill_level(id) < SkillDB.MAX_LEVEL and level >= int(d.get("unlock_level", 1))


func upgrade_skill(id: String) -> bool:
	if not can_upgrade_skill(id):
		return false
	skill_levels[id] = skill_level(id) + 1
	skill_points -= 1
	changed.emit()
	return true


# ---------- Chỉ số phái sinh ----------
## Trang bị lưu dạng entry {"item": ItemData, "count": 1, "plus": n} — mỗi món có cấp cường hoá riêng.
const PLUS_BONUS := 0.12  # mỗi cấp +12% chỉ số dương của món đồ...
## ...cộng thêm một lượng cố định mỗi cấp (để đồ cấp thấp rèn vẫn thấy khác biệt).
const PLUS_FLAT := {"atk": 2.0, "armor": 2.0, "hp": 15.0, "mana": 8.0, "dodge": 0.5, "crit": 0.5}
const MAX_PLUS := 5


static func entry_stat(entry: Dictionary, key: String) -> float:
	var item: ItemData = entry.item
	var v := float(item.stats.get(key, 0.0))
	if item.slot == "weapon" and key == "atk":
		var material: String = str(entry.get("material", item.material))
		v *= {"iron": 1.0, "copper": 1.06, "steel": 1.12, "silver": 1.18, "gold": 1.26, "obsidian": 1.3, "ice": 1.22, "moss": 1.1, "wood": 0.96}.get(material, 1.0)
	var plus := int(entry.get("plus", 0))
	if v > 0.0 and plus > 0:
		v = v * (1.0 + PLUS_BONUS * plus) + float(PLUS_FLAT.get(key, 0.0)) * plus
	return v


static func entry_name(entry: Dictionary) -> String:
	var plus := int(entry.get("plus", 0))
	return entry.item.item_name + (" +%d" % plus if plus > 0 else "")


func _equip_bonus(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		var entry = equipped[slot]
		if entry != null:
			total += entry_stat(entry, key)
	return total


func elemental_bonus(element: String, resistance: bool = false) -> float:
	return _equip_bonus(("resist_" if resistance else "damage_") + element)


func equipped_item(slot: String) -> ItemData:
	var entry = equipped.get(slot)
	return entry.item if entry != null else null


func derived() -> Dictionary:
	var s: int = attributes["str"]
	var v: int = attributes["vit"]
	var i: int = attributes["int"]
	var a: int = attributes["agi"]
	var lv_bonus := level - 1
	var hp := 100.0 + 15.0 * v + 10.0 * lv_bonus + _equip_bonus("hp")
	var mana := 40.0 + 8.0 * i + 4.0 * lv_bonus + _equip_bonus("mana")
	var atk := 8.0 + 2.0 * s + 1.0 * lv_bonus + _equip_bonus("atk")
	var armor := 0.5 * v + _equip_bonus("armor")
	# Giảm dần hiệu quả: chỉ số càng cao, mỗi điểm thêm càng ít tác dụng.
	var dodge := 40.0 * a / (a + 60.0) + _equip_bonus("dodge") + float(skill_level("shadow_step")) * float(SkillDB.get_def("shadow_step").dodge_per_level)
	var crit := 5.0 + 30.0 * a / (a + 80.0) + _equip_bonus("crit") + float(skill_level("eagle_eye")) * float(SkillDB.get_def("eagle_eye").crit_per_level)
	var crit_dmg := 1.5 + float(skill_level("eagle_eye")) * float(SkillDB.get_def("eagle_eye").crit_dmg_per_level)
	return {
		"hp": roundf(hp),
		"mana": roundf(mana),
		"atk": roundf(atk),
		"armor": armor,
		"damage_reduction": armor / (armor + 100.0),
		"dodge": clampf(dodge, 0.0, DODGE_CAP),
		"crit": clampf(crit, 0.0, CRIT_CAP),
		"crit_dmg": crit_dmg,
		"skill_power": 1.0 + 0.02 * i,
		"mana_regen": 3.0 + 0.2 * i,
	}


## Sát thương một đòn của người chơi. Trả về [sát thương, có chí mạng không].
func roll_damage(multiplier: float, is_skill: bool) -> Array:
	var d := derived()
	var dmg: float = d.atk * multiplier * (d.skill_power if is_skill else 1.0)
	dmg *= randf_range(0.92, 1.08)
	var crit: bool = randf() * 100.0 < d.crit
	if crit:
		dmg *= d.crit_dmg
	return [roundf(dmg), crit]


## Sát thương người chơi nhận. Trả về -1 nếu né được.
func incoming_damage(raw: float, armor_scale: float = 1.0, roll_dodge: bool = true) -> float:
	var d := derived()
	if roll_dodge and randf() * 100.0 < d.dodge:
		return -1.0
	var armor := float(d.armor) * armor_scale
	return maxf(1.0, roundf(raw * 100.0 / (armor + 100.0)))


# ---------- Túi đồ & trang bị ----------
func add_item(item: ItemData, count: int = 1) -> void:
	if item == null:
		return
	if item.stackable():
		for entry in inventory:
			if entry.item == item:
				entry.count += count
				changed.emit()
				return
		inventory.append({"item": item, "count": count, "plus": 0})
	else:
		for n in count:
			inventory.append({"item": item, "count": 1, "plus": 0})
	changed.emit()


func count_of(item_id: String) -> int:
	for entry in inventory:
		if entry.item.id == item_id:
			return int(entry.count)
	return 0


## Trừ nguyên liệu theo id. Trả false (không trừ gì) nếu thiếu.
func consume(item_id: String, count: int) -> bool:
	for entry in inventory:
		if entry.item.id == item_id and int(entry.count) >= count:
			remove_entry(entry, count)
			return true
	return false


func remove_entry(entry: Dictionary, count: int = 1) -> void:
	entry.count -= count
	if entry.count <= 0:
		inventory.erase(entry)
	changed.emit()


## Ô trang bị đích cho một món (phụ kiện vào ô trống trước).
func target_slot(item: ItemData) -> String:
	if item.slot == "ring":
		return "ring"
	if item.slot == "accessory":
		if equipped.accessory_1 == null:
			return "accessory_1"
		if equipped.accessory_2 == null:
			return "accessory_2"
		return "accessory_1"
	return item.slot


## Mặc thẳng một món mới (dùng cho đồ khởi đầu).
func equip_new(item: ItemData) -> void:
	equipped[target_slot(item)] = {"item": item, "count": 1, "plus": 0, "weapon_class": item.weapon_class, "material": item.material, "weapon_element": item.weapon_element}
	changed.emit()


func equip(entry: Dictionary) -> String:
	var item: ItemData = entry.item
	if item.category != "equipment" or not owns_entry(entry):
		return ""
	if item.slot == "weapon" and not can_equip_weapon(entry):
		return ""
	var slot := target_slot(item)
	var old = equipped.get(slot)
	equipped[slot] = entry
	inventory.erase(entry)
	if old != null:
		inventory.append(old)
	changed.emit()
	return slot


func unequip(slot: String) -> void:
	var old = equipped.get(slot)
	if old == null:
		return
	equipped[slot] = null
	inventory.append(old)
	changed.emit()


## So sánh chỉ số nếu mặc món này (cho panel chi tiết). Trả về {key: chênh lệch}.
func compare(entry: Dictionary) -> Dictionary:
	var before := derived()
	var slot := target_slot(entry.item)
	var old = equipped.get(slot)
	equipped[slot] = entry
	var after := derived()
	equipped[slot] = old
	var diff := {}
	for k in ["hp", "mana", "atk", "armor", "dodge", "crit"]:
		var delta: float = after[k] - before[k]
		if absf(delta) > 0.01:
			diff[k] = delta
	return diff


# ---------- Lò rèn ----------
## Chi phí rèn từ +plus lên +plus+1: {"gold": n, "ore_x": n, ...}
static func upgrade_cost(entry: Dictionary) -> Dictionary:
	var plus := int(entry.get("plus", 0))
	var rarity_mult: int = {"R": 1, "SR": 2, "SSR": 3, "UR": 4}.get(entry.item.rarity, 1)
	var cost := {"gold": 40 * (plus + 1) * rarity_mult}
	match plus:
		0, 1:
			cost["ore_iron"] = 2 + plus
		2:
			cost["ore_iron"] = 3
			cost["ore_copper"] = 2
		3:
			cost["ore_copper"] = 3
			cost["ore_silver"] = 2
		_:
			cost["ore_silver"] = 3
			cost["ore_gold"] = 1
	return cost


func can_upgrade(entry: Dictionary) -> bool:
	if not owns_entry(entry) or entry.item.category != "equipment" or int(entry.get("plus", 0)) >= MAX_PLUS:
		return false
	return has_cost(upgrade_cost(entry))


func upgrade(entry: Dictionary) -> bool:
	if not can_upgrade(entry):
		return false
	_pay(upgrade_cost(entry))
	entry.plus = int(entry.get("plus", 0)) + 1
	changed.emit()
	return true


static func next_weapon_tier(entry: Dictionary) -> ItemData:
	if entry.is_empty():
		return null
	var item: ItemData = entry["item"]
	if item.slot != "weapon":
		return null
	var tier: int = WeaponForge.tier_for_recipe(WeaponForge.recipe(item.recipe_id))
	if tier == 0 or tier == 7:
		return null
	var prefix: String = item.recipe_id.trim_suffix("%02d" % tier)
	return ItemDB.get_item(prefix + "%02d" % (tier + 1))


static func weapon_tier_cost(entry: Dictionary) -> Dictionary:
	if next_weapon_tier(entry) == null:
		return {}
	var item: ItemData = entry["item"]
	var tier: int = WeaponForge.tier_for_recipe(WeaponForge.recipe(item.recipe_id))
	var ore: String = "ore_iron" if tier <= 2 else ("ore_copper" if tier <= 4 else "ore_silver")
	var cost: Dictionary = {"gold": 35 * tier, ore: tier + 1}
	if tier >= 5:
		cost["ore_gold"] = tier - 4
	return cost


func upgrade_weapon_tier(entry: Dictionary) -> bool:
	var next: ItemData = next_weapon_tier(entry)
	if next == null or not owns_entry(entry):
		return false
	var cost: Dictionary = weapon_tier_cost(entry)
	if not has_cost(cost):
		return false
	_pay(cost)
	var previous: ItemData = entry["item"]
	var element: String = str(entry.get("weapon_element", previous.weapon_element))
	var material: String = str(entry.get("material", previous.material))
	entry["item"] = next
	entry["weapon_class"] = next.weapon_class
	entry["weapon_element"] = next.weapon_element if element in ["", "none"] else element
	entry["material"] = next.material if material == previous.material else material
	changed.emit()
	return true


func combine_shards(element: String) -> bool:
	if not element in FoodTreasure.GEM_ELEMENTS:
		return false
	var cost: Dictionary = {"shard_" + element: 5}
	if not has_cost(cost):
		return false
	_pay(cost)
	add_item(ItemDB.get_item("gem_" + element))
	return true


func cook(id: String) -> bool:
	var recipes: Dictionary = FoodTreasure.data()["cooking"]
	return recipes.has(id) and craft_item(ItemDB.get_item(id), recipes[id])


const MATERIAL_COSTS: Dictionary = {
	"iron": {"gold": 50, "ore_iron": 2},
	"copper": {"gold": 90, "ore_copper": 3}, "steel": {"gold": 130, "ore_iron": 4, "ore_copper": 2},
	"silver": {"gold": 220, "ore_silver": 3}, "gold": {"gold": 360, "ore_gold": 2, "ore_silver": 2},
	"obsidian": {"gold": 420, "ore_gold": 2, "ore_silver": 4}, "ice": {"gold": 300, "ore_silver": 4}, "moss": {"gold": 180, "ore_copper": 3}, "wood": {"gold": 70, "ore_copper": 2}
}

func has_cost(cost: Dictionary) -> bool:
	for key: String in cost:
		if (gold if key == "gold" else count_of(key)) < int(cost[key]):
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for key: String in cost:
		var count: int = int(cost[key])
		if key == "gold":
			gold -= count
		else:
			for entry: Dictionary in inventory:
				if entry.item.id == key:
					entry.count -= count
					if entry.count <= 0:
						inventory.erase(entry)
					break


func owns_entry(entry: Dictionary) -> bool:
	for owned: Variant in equipped.values() + inventory:
		if is_same(owned, entry):
			return true
	return false


func add_weapon_drop(item: ItemData, material: String, element: String) -> void:
	inventory.append({"item": item, "count": 1, "plus": 0, "material": material, "weapon_element": element})
	changed.emit()


func craft_weapon(item: ItemData, cost: Dictionary) -> bool:
	return item != null and item.slot == "weapon" and craft_item(item, cost)


func craft_item(item: ItemData, cost: Dictionary) -> bool:
	if item == null or not has_cost(cost):
		return false
	_pay(cost)
	add_item(item)
	return true


func change_weapon_material(entry: Dictionary, material: String) -> bool:
	if entry.is_empty() or entry.item.slot != "weapon" or not MATERIAL_COSTS.has(material):
		return false
	if str(entry.get("material", entry.item.material)) == material:
		return false
	var cost: Dictionary = MATERIAL_COSTS[material]
	if not owns_entry(entry) or not has_cost(cost):
		return false
	_pay(cost)
	entry["material"] = material
	changed.emit()
	return true

func imbue_weapon_element(entry: Dictionary, element: String) -> bool:
	if entry.is_empty() or entry.item.slot != "weapon" or not Elements.valid(element) or element == "none":
		return false
	var gem_id: String = "gem_" + element
	if not owns_entry(entry) or count_of(gem_id) < 1 or str(entry.get("weapon_element", entry.item.weapon_element)) == element:
		return false
	_pay({gem_id: 1})
	entry["weapon_element"] = element
	changed.emit()
	return true


# ---------- Cửa hàng ----------
const SELL_PRICE := {"R": 15, "SR": 45, "SSR": 120, "UR": 230}
const MATERIAL_PRICE := {"ore_iron": 4, "ore_copper": 7, "ore_silver": 18, "ore_gold": 45}


static func sell_price(entry: Dictionary) -> int:
	var item: ItemData = entry.item
	if MATERIAL_PRICE.has(item.id):
		return MATERIAL_PRICE[item.id]
	if item.category == "key":
		return 0
	if item.category == "consumable":
		var food_stock: Dictionary = FoodTreasure.data()["food_stock"]
		return mini(8, int(food_stock.get(item.id, 16)) / 2)
	return int(SELL_PRICE.get(item.rarity, 10) * (1.0 + 0.5 * int(entry.get("plus", 0))))


func sell(entry: Dictionary) -> void:
	if not owns_entry(entry) or sell_price(entry) <= 0:
		return
	gold += sell_price(entry)
	remove_entry(entry, 1)


func buy(item: ItemData, price: int) -> bool:
	if item == null or price < 0 or gold < price:
		return false
	gold -= price
	add_item(item)
	return true


# ---------- Lưu / tải ----------
func to_dict() -> Dictionary:
	var inv := []
	for e in inventory:
		inv.append({"id": e.item.id, "count": e.count, "plus": e.get("plus", 0), "weapon_class": e.get("weapon_class", e.item.weapon_class), "material": e.get("material", e.item.material), "weapon_element": e.get("weapon_element", e.item.weapon_element)})
	var eq := {}
	for slot in equipped:
		var e = equipped[slot]
		eq[slot] = {"id": e.item.id, "plus": e.get("plus", 0), "weapon_class": e.get("weapon_class", e.item.weapon_class), "material": e.get("material", e.item.material), "weapon_element": e.get("weapon_element", e.item.weapon_element)} if e != null else null
	return {"character_id": character_id, "weapon_element": weapon_element, "level": level, "xp": xp, "attributes": attributes, "attribute_points": attribute_points,
		"skill_points": skill_points, "skill_levels": skill_levels, "skill_two": _equipped_skill_two, "equipped": eq, "inventory": inv, "gold": gold}


func from_dict(d: Dictionary) -> void:
	configure_character(str(d.get("character_id", "rogue")))
	level = int(d.get("level", 1))
	var saved_element := str(d.get("weapon_element", ""))
	weapon_element = saved_element if Elements.valid(saved_element) else ""
	xp = int(d.get("xp", 0))
	for k in d.get("attributes", {}):
		attributes[k] = int(d.attributes[k])
	attribute_points = int(d.get("attribute_points", 0))
	skill_points = int(d.get("skill_points", 0))
	for k in d.get("skill_levels", {}):
		skill_levels[k] = int(d.skill_levels[k])
	var saved_skill := str(d.get("skill_two", ""))
	if skill_level(saved_skill) > 0 and saved_skill in skill_two_options():
		_equipped_skill_two = saved_skill
	gold = int(d.get("gold", 0))
	inventory.clear()
	for e in d.get("inventory", []):
		var it := ItemDB.get_item(str(e.id))
		if it != null:
			inventory.append({"item": it, "count": int(e.count), "plus": int(e.get("plus", 0)), "weapon_class": str(e.get("weapon_class", it.weapon_class)), "material": str(e.get("material", it.material)), "weapon_element": str(e.get("weapon_element", it.weapon_element))})
	for slot in equipped:
		equipped[slot] = null
		var e = d.get("equipped", {}).get(slot)
		if e != null:
			var it := ItemDB.get_item(str(e.id))
			if it != null:
				equipped[slot] = {"item": it, "count": 1, "plus": int(e.get("plus", 0)), "weapon_class": str(e.get("weapon_class", it.weapon_class)), "material": str(e.get("material", it.material)), "weapon_element": str(e.get("weapon_element", it.weapon_element))}
	changed.emit()
