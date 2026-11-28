extends SceneTree

func _initialize() -> void:
	var expected := ["rogue", "knight", "mage", "ranger", "barbarian"]
	for id in expected:
		var stats := CharacterStats.new()
		stats.configure_character(id)
		var d := stats.character_def()
		print("[character] %s name=%s model=%s weapon=%s attrs=%s" % [id, d.name, d.model, d.weapon, stats.attributes])
		if not CharacterDB.exists(id) or str(d.model) == "" or str(d.weapon) == "":
			push_error("invalid character profile: " + id)
			quit(1)
			return
	var saved := CharacterStats.new()
	saved.configure_character("mage")
	var restored := CharacterStats.new()
	restored.from_dict(saved.to_dict())
	print("[character_save] id=%s attrs=%s" % [restored.character_id, restored.attributes])
	if restored.character_id != "mage":
		push_error("character id did not survive save")
		quit(1)
		return
	quit(0)
