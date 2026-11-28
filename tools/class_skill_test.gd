extends SceneTree

func _initialize() -> void:
	for id in CharacterDB.ORDER:
		var stats := CharacterStats.new()
		stats.configure_character(id)
		var ids := stats.skill_ids()
		print("[class_skills] %s count=%d first=%s" % [id, ids.size(), ids[0] if not ids.is_empty() else "none"])
		if ids.size() != 5 or stats.skill_level(str(ids[0])) <= 0:
			push_error("class skill tree invalid: " + id)
			quit(1)
			return
	quit(0)
