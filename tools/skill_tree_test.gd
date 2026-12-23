extends SceneTree

var _failed := false

func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    for id: String in CharacterDB.ORDER:
        var stats := CharacterStats.new()
        stats.configure_character(id)
        var ids: Array = stats.skill_ids()
        _expect(ids.size() >= 18, "%s has fewer than 18 skills" % id)
        var recipes := {}
        var active := 0
        var ultimates := 0
        for skill_id: String in ids:
            var d := stats.skill_definition(str(skill_id))
            _expect(not d.is_empty(), "%s missing definition %s" % [id, skill_id])
            _expect(int(d.get("unlock_level", 0)) >= 1 and int(d.get("unlock_level", 0)) <= 100, "%s bad unlock" % skill_id)
            var recipe := str(d.get("vfx_recipe", "legacy_" + str(skill_id)))
            _expect(not recipes.has(recipe), "%s duplicate VFX recipe" % id)
            recipes[recipe] = true
            if d.get("kind") == "active":
                active += 1
                _expect(float(d.get("mult", 0.0)) > 0.0 and float(d.get("range", 0.0)) > 0.0, "%s active skill cannot cast" % skill_id)
            if bool(d.get("ultimate", false)):
                ultimates += 1
        _expect(active >= 8, "%s needs 8 active skills" % id)
        _expect(ultimates >= 2, "%s needs 2 ultimates" % id)
        var level_20 := CharacterStats.exp_to_next(20)
        _expect(level_20 > CharacterStats.exp_to_next(1), "EXP curve must increase")
        var saved := stats.to_dict()
        saved["level"] = 20
        saved.erase("skill_points")
        var migrated := CharacterStats.new()
        migrated.from_dict(saved)
        _expect(migrated.level == 20 and migrated.skill_points >= 19, "%s legacy save migration lost points" % id)
        _expect(migrated.skill_level(str(ids[0])) == stats.skill_level(str(ids[0])), "%s legacy skill lost" % id)
    for class_id: String in ["knight", "mage", "ranger", "barbarian", "rogue"]:
        var fresh := CharacterStats.new()
        fresh.configure_character(class_id)
        _expect(fresh.skill_level(fresh.equipped_skill_two()) >= 1, "%s KN2 starts learned" % class_id)
    var crit_cap := CharacterStats.new()
    crit_cap.configure_character("barbarian")
    crit_cap.skill_levels["rage"] = 100
    _expect(float(crit_cap.derived().get("crit_dmg", 0.0)) <= 3.5, "crit damage cap")
    var cap := CharacterStats.new()
    cap.level = CharacterStats.MAX_LEVEL
    cap.add_exp(100000000)
    _expect(cap.level == CharacterStats.MAX_LEVEL and cap.tu_vi > 0, "level cap is not 100")
    print("[skill_tree] classes=%d nodes=19 active>=8 ultimates>=2 max_level=%d" % [CharacterDB.ORDER.size(), SkillDB.MAX_LEVEL])
    # Ô KN1/KN2 chọn được, gắn kỹ năng đang ở ô kia thì hai ô đổi chỗ.
    var slots := CharacterStats.new()
    slots.configure_character("mage")
    slots.level = 100
    for id: String in slots.skill_slot_options():
        slots.skill_levels[id] = 1
    var one: String = slots.equipped_skill_one()
    var two: String = slots.equipped_skill_two()
    _expect(one != two and not one.is_empty() and not two.is_empty(), "KN1/KN2 defaults differ")
    _expect(slots.equip_skill_one(two) and slots.equipped_skill_one() == two and slots.equipped_skill_two() == one, "KN1 swap")
    var restored := CharacterStats.new()
    restored.configure_character("mage")
    restored.from_dict(slots.to_dict())
    _expect(restored.equipped_skill_one() == two, "KN1 choice saved")
    quit(1 if _failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[skill_tree] " + message)
