extends SceneTree
## Xuất danh sách kỹ năng (lớp + Chiến Kỹ) ra JSON để ghép icon.
func _initialize() -> void:
    var rows: Array = []
    for character: String in CharacterDB.ORDER:
        for sid: String in SkillDB.skill_ids(character):
            var d: Dictionary = SkillDB.get_for(sid, character)
            rows.append({"source": "class", "class": character, "id": sid, "name": str(d.get("name", sid)), "kind": "ultimate" if bool(d.get("ultimate", false)) else str(d.get("kind", "active")), "element": str(d.get("element", CharacterDB.get_def(character).get("element", "none"))), "icon": str(d.get("icon", ""))})
        for school_value: Variant in MartialArtsDB.schools(character):
            var school: Dictionary = school_value
            for node_value: Variant in school.get("nodes", []):
                var node: Dictionary = node_value
                rows.append({"source": "martial", "class": character, "school": str(school.get("id", "")), "school_name": str(school.get("name_vi", "")), "id": str(node.id), "name": str(node.get("name_vi", node.id)), "kind": str(node.get("kind", "")), "element": str(school.get("element", "none")), "icon": str(node.get("icon", "")), "recipe": str(node.get("vfx_recipe", "")), "run": str(node.get("params", {}).get("run", ""))})
    var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
    f.store_string(JSON.stringify(rows, " "))
    print("[dump] %d" % rows.size())
    quit()
