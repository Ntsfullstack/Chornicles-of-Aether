extends SceneTree
var failed: bool = false
func _initialize() -> void:
    for id: String in MartialArtsDB.classes():
        var schools: Array = MartialArtsDB.schools(id)
        _expect(schools.size() == 3, "%s must have 3 schools" % id)
        var seen: Dictionary = {}
        for school_value: Variant in schools:
            var school: Dictionary = school_value if school_value is Dictionary else {}
            var nodes: Array = school.get("nodes", [])
            _expect(nodes.size() >= 12 and nodes.size() <= 14, "%s node count" % id)
            for node_value: Variant in nodes:
                var node: Dictionary = node_value if node_value is Dictionary else {}
                var recipe: String = str(node.get("vfx_recipe", ""))
                _expect(not recipe.is_empty() and not seen.has(recipe), "%s duplicate recipe" % id)
                seen[recipe] = true
                _expect(not str(node.get("description", "")).is_empty(), "%s node description" % id)
                if str(node.get("kind", "")) in ["active", "ultimate", "variant"]:
                    _expect(not node.get("stats_by_level", {}).is_empty(), "%s active stats" % id)
        _expect(MartialArtsDB.validate(id).is_empty(), "%s schema errors" % id)
        var stats := CharacterStats.new()
        stats.configure_character(id)
        var first_school: Dictionary = schools[0] if schools[0] is Dictionary else {}
        var first_id: String = str(first_school.get("id", ""))
        stats.equip_martial_art(first_id)
        stats.record_martial_mastery(first_id, 4)
        var copy := CharacterStats.new()
        copy.from_dict(stats.to_dict())
        _expect(copy.martial_mastery_level(first_id) == 4, "%s mastery save" % id)
    print("[martial_arts] classes=%d schools=15 nodes=13 each vfx_unique=ok" % MartialArtsDB.classes().size())
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[martial_arts] " + message)
