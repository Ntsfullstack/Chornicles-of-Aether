class_name WeaponLoot
extends RefCounted

const PATH: String = "res://data/weapons/loot.json"
static var _data: Dictionary = {}


static func region_profile(region: String) -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data["regions"].get(region, _data["regions"]["r1_forest"])


static func drop_chance(region: String, elite: bool) -> float:
	var profile: Dictionary = region_profile(region)
	return float(profile.get("chance", 0.0)) + (float(_data["elite_bonus"]) if elite and not profile.is_empty() else 0.0)


static func choose(region: String, character: String, elite: bool = false, boss: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var profile: Dictionary = region_profile(region)
	if profile.is_empty():
		return {}
	var random: RandomNumberGenerator = rng
	if random == null:
		random = RandomNumberGenerator.new()
		random.randomize()
	var rarity: String = str(_data["boss_rarity"]) if boss else _weighted(profile["elite_weights"] if elite else profile["weights"], random)
	var allowed: Array[String] = WeaponTypes.allowed(character)
	var compatible: bool = random.randf() < float(_data["player_class_bias"])
	var candidates: Array[Dictionary] = []
	var regional: Array[Dictionary] = []
	for recipe: Dictionary in WeaponForge.recipes():
		var weapon_class: String = str(recipe["class"])
		if (weapon_class in allowed) != compatible:
			continue
		candidates.append(recipe)
		if weapon_class in profile["classes"]:
			regional.append(recipe)
	var pool: Array[Dictionary] = regional if not regional.is_empty() else candidates
	var selected: Dictionary = pool[random.randi_range(0, pool.size() - 1)]
	var materials: Array = profile["materials"]
	var elements: Array = profile["elements"]
	return {
		"item_id": "%s_%s" % [selected["id"], rarity.to_lower()],
		"rarity": rarity,
		"material": str(materials[random.randi_range(0, materials.size() - 1)]),
		"element": str(elements[random.randi_range(0, elements.size() - 1)])
	}


static func _weighted(weights: Dictionary, random: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for key: String in weights:
		total += float(weights[key])
	var value: float = random.randf() * total
	for key: String in weights:
		value -= float(weights[key])
		if value <= 0.0:
			return key
	return str(weights.keys().back())
