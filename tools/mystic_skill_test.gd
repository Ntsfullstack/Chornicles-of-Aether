extends SceneTree
var failed: bool = false
func _initialize() -> void:
    var skills: Array = MysticSkillsDB.skills()
    _expect(skills.size() == 6, "expected six mystic skills (got %d)" % skills.size())
    var stats := CharacterStats.new()
    _expect(stats.learn_mystic_skill("fire_seal"), "fire seal learn")
    _expect(stats.learn_mystic_skill("taming"), "taming learn")
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    _expect(bool(restored.mystic_skills.get("fire_seal", false)), "fire seal save")
    _expect(bool(restored.mystic_skills.get("taming", false)), "taming save")
    print("[mystic_skill] fire_seal=ok taming=ok count=6")
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[mystic_skill] " + message)
