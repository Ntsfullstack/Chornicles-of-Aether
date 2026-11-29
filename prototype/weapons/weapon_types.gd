class_name WeaponTypes
extends RefCounted

const PATH: String = "res://data/weapons/types.json"
static var _profiles: Dictionary = {}


static func all() -> Dictionary:
	if _profiles.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary:
			_profiles = data.get("weapon_classes", {})
	return _profiles


static func profile(id: String) -> Dictionary:
	return all().get(id, {})


static func allowed(character: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in all():
		if character in all()[id]["classes"]:
			result.append(id)
	return result


static func summary(id: String) -> String:
	var info: Dictionary = profile(id)
	return "%s · %.1f m · %d nhịp · ×%.2f tốc độ" % [info.name, info.reach, info.combo, info.attack_speed]
