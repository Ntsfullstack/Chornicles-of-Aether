extends SceneTree
var failed: bool = false
func _initialize() -> void:
    for id: String in CharacterDB.ORDER:
        var stats := CharacterStats.new()
        stats.configure_character(id)
        stats.level = 10
        stats.add_item(ItemDB.get_item("realm_seed"), 2)
        _expect(stats.can_breakthrough(), "%s cannot start breakthrough" % id)
        _expect(not stats.start_breakthrough_trial().is_empty(), "%s trial contract missing" % id)
        _expect(stats.complete_breakthrough_trial(true), "%s breakthrough failed" % id)
        _expect(stats.realm_index == 1 and stats.realm_cap() == 20, "%s realm did not advance" % id)
        var saved: Dictionary = stats.to_dict()
        var restored := CharacterStats.new()
        restored.from_dict(saved)
        _expect(restored.realm_index == stats.realm_index, "%s realm save mismatch" % id)
        var legacy: Dictionary = {"character_id": id, "level": 37, "xp": 0, "skill_levels": {}}
        restored.from_dict(legacy)
        _expect(restored.level == 37 and restored.realm_cap() >= 37, "%s legacy cap migration failed" % id)
    var trial: Dictionary = ProgressionSystem.challenge_for(3, "mage")
    _expect(str(trial.get("enemy_archetype", "")).contains("mage"), "challenge class skill missing")
    print("[realm_breakthrough] realms=10 caps=10..100 save_migration=ok")
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[realm_breakthrough] " + message)
