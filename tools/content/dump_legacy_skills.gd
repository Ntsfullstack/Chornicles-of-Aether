extends SceneTree
## Xuất tên/loại/icon kỹ năng gốc từ SkillDB cho build_martial_arts.py:
##   godot --headless --path . --script res://tools/content/dump_legacy_skills.gd -- <out.json>
func _initialize() -> void:
    var out: Dictionary = {}
    var ids: Array = SkillDB.DEFS.keys()
    for cid: String in SkillDB.CLASS_DEFS:
        ids.append_array((SkillDB.CLASS_DEFS[cid] as Dictionary).keys())
    for id: String in ids:
        var d: Dictionary = SkillDB.get_def(id)
        out[id] = {"name": d.get("name", id), "kind": d.get("kind", "active"), "ultimate": bool(d.get("ultimate", false)), "icon": d.get("icon", ""), "element": d.get("element", "")}
    var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
    f.store_string(JSON.stringify(out, " "))
    f.close()
    quit()
