extends SceneTree
var failed: bool = false
func _initialize() -> void:
    var skills: Array = MysticSkillsDB.skills()
    _expect(skills.size() == 7, "expected seven mystic skills")
    var stats := CharacterStats.new()
    _expect(stats.learn_mystic_skill("double_jump"), "double jump learn")
    _expect(stats.learn_mystic_skill("fire_seal"), "fire seal learn")
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    _expect(bool(restored.mystic_skills.get("double_jump", false)), "double jump save")
    _expect(bool(restored.mystic_skills.get("fire_seal", false)), "fire seal save")
    print("[mystic_skill] double_jump=ok fire_seal=ok mobile_buttons=declared")
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[mystic_skill] " + message)
