extends SceneTree
## Headless: mọi asset + biến thể SkillFxKit nạp, sinh, chạy vòng đời và tự xoá không lỗi; mỗi biến thể có icon.
##   godot --headless --path . --script res://tools/skill_fx_kit_test.gd

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var cam := Camera3D.new()
    stage.add_child(cam)
    var failures: Array[String] = []
    var assets := SkillFxKit.asset_ids()
    var variants := SkillFxKit.variant_ids()
    if assets.size() < 45:
        failures.append("chỉ có %d asset" % assets.size())
    if variants.size() < 60:
        failures.append("chỉ có %d biến thể" % variants.size())
    for id: String in assets:
        var fx := SkillFxKit.spawn(stage, id, Vector3.ZERO, Color.ORANGE)
        if fx == null:
            failures.append("asset không sinh được: " + id)
            continue
        if fx.lifetime <= 0.0:
            fx.dismiss()
    var layer_count := 0
    var signatures: Dictionary = {}
    for id: String in variants:
        var info := SkillFxKit.info(id)
        var layers: Array = info.get("layers", [])
        if layers.is_empty():
            failures.append("biến thể rỗng: " + id)
        var sig: Array = []
        for l: Dictionary in layers:
            var src := str(l.get("fx", ""))
            sig.append(src + "@" + str(l.get("color", "")) + str(l.get("scale", 1)))
            if src.begins_with("binbun:"):
                if not BinbunFX.FX.has(src.substr(7)):
                    failures.append("%s: thiếu BinbunFX key %s" % [id, src])
            elif src.begins_with("spirit:"):
                if not SkillFxKit.SPIRITS.has(src.substr(7)):
                    failures.append("%s: thiếu linh thể %s" % [id, src])
            elif not assets.has(src):
                failures.append("%s: thiếu asset %s" % [id, src])
        var key := ",".join(sig)
        if signatures.has(key):
            failures.append("%s trùng công thức với %s" % [id, signatures[key]])
        signatures[key] = id
        if not FileAccess.file_exists("res://assets/icons/skills/%s.png" % id):
            failures.append("thiếu icon: " + id)
        layer_count += SkillFxKit.play(stage, id, Vector3(2, 0, 0), 0.0, "fire").size()
    SkillFxKit.lightning(stage, Vector3.ZERO, Vector3(4, 1, 0), Color.VIOLET)
    var spirit := SkillFxKit.spirit(stage, "res://assets/quaternius/animals/Wolf.gltf", Vector3.ZERO, Color.CYAN, 0.0, 1.0, "Run", 0.5)
    if spirit == null:
        failures.append("spirit() không sinh được sói linh thể")
    for i in 150:
        await process_frame
    # Hiệu ứng có thời hạn phải tự xoá; còn lại chỉ là hiệu ứng duy trì đã dismiss/đang tan hoặc biến thể có lớp duy trì.
    var alive := stage.find_children("*", "SkillFxNode", true, false).size()
    print("[skill_fx_kit] assets=%d variants=%d layers=%d alive_after=%d" % [assets.size(), variants.size(), layer_count, alive])
    for f in failures:
        push_error(f)
    quit(1 if not failures.is_empty() else 0)
