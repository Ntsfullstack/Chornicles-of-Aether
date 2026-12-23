extends SceneTree
## Headless: giám định chỉ số ẩn + lò rèn đổi một dòng.
##   godot --headless --path . --script res://tools/appraisal_reforge_test.gd

var failed: bool = false

func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    _run.call_deferred()

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[appraisal_reforge] " + message)

func _run() -> void:
    var stats := CharacterStats.new()
    stats.configure_character("knight")
    stats.gold = 5000
    stats.add_item(ItemDB.get_item("sword_ancient"))
    var entry: Dictionary = {}
    for e: Dictionary in stats.inventory:
        if e.item.id == "sword_ancient":
            entry = e
    var affixes: Dictionary = entry.get("affixes", {})
    _expect(affixes.size() == 3, "SSR phải có 3 dòng, có %d" % affixes.size())
    _expect(CharacterStats.needs_appraisal(entry), "món mới phải chưa giám định")
    stats.equip(entry)
    var before: Dictionary = stats.derived()
    _expect((before.get("affixes", {}) as Dictionary).is_empty(), "chưa giám định thì chỉ số ẩn chưa có hiệu lực")
    # Giám định bằng vàng (không có cuộn).
    _expect(stats.appraise_cost(entry).has("gold"), "không có cuộn thì trả vàng")
    var gold_before: int = stats.gold
    _expect(stats.appraise(entry), "giám định thất bại")
    _expect(stats.gold == gold_before - int(CharacterStats.APPRAISE_GOLD["SSR"]), "trừ sai vàng giám định")
    _expect(not CharacterStats.needs_appraisal(entry), "vẫn còn chưa giám định")
    _expect(not (stats.derived().get("affixes", {}) as Dictionary).is_empty(), "giám định xong phải có hiệu lực")
    _expect(not stats.appraise(entry), "không được giám định 2 lần")
    # Cuộn giám định được ưu tiên.
    stats.add_item(ItemDB.get_item("lantern_star"))
    stats.add_item(ItemDB.get_item("appraisal_scroll"))
    var lantern: Dictionary = {}
    for e: Dictionary in stats.inventory:
        if e.item.id == "lantern_star":
            lantern = e
    _expect(stats.appraise_cost(lantern).has("appraisal_scroll"), "có cuộn thì dùng cuộn")
    _expect(stats.appraise(lantern) and stats.count_of("appraisal_scroll") == 0, "cuộn không bị dùng")
    # Rèn lại: cần Đá Tái Rèn.
    var line: String = str(affixes.keys()[1])
    _expect(not stats.can_reforge(entry, line), "thiếu đá vẫn rèn được")
    stats.add_item(ItemDB.get_item("reforge_stone"), 5)
    var cost1: int = int(stats.reforge_cost(entry)["gold"])
    var result: Dictionary = stats.reforge_affix(entry, line)
    _expect(not result.is_empty(), "rèn lại không ra kết quả")
    _expect(stats.count_of("reforge_stone") == 4, "không trừ đá")
    _expect(int(stats.reforge_cost(entry)["gold"]) > cost1, "giá lần sau phải tăng")
    _expect(entry.affixes.has(line), "chưa chọn giữ thì dòng cũ phải còn")
    var keys_before: Array = entry.affixes.keys()
    stats.apply_reforge(entry, line, result)
    var keys_after: Array = entry.affixes.keys()
    _expect(keys_after.size() == 3, "số dòng phải giữ nguyên")
    _expect(keys_after[1] == str(result["id"]) and keys_after[0] == keys_before[0] and keys_after[2] == keys_before[2], "phải thay đúng vị trí, giữ dòng khác")
    # Ràng buộc: không trùng nhóm, vừa ngân sách.
    for i in 40:
        var r: Dictionary = AffixDB.reroll_one("SSR", "weapon", entry.affixes, str(entry.affixes.keys()[0]), 777 + i)
        var groups: Dictionary = {}
        var spent: int = 0
        var trial: Dictionary = entry.affixes.duplicate()
        trial.erase(entry.affixes.keys()[0])
        trial[str(r["id"])] = int(r["value"])
        for id: String in trial:
            var def: Dictionary = AffixDB.definition(id)
            _expect(not groups.has(def["group"]), "trùng nhóm sau rèn lại: " + id)
            groups[def["group"]] = true
            spent += int(def["cost"])
            _expect("weapon" in def["slots"], "dòng không hợp ô vũ khí: " + id)
        _expect(spent <= 28, "vượt ngân sách SSR")
    # Lưu/tải giữ trạng thái giám định và số lần rèn.
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    var sword: Dictionary = restored.equipped.get("weapon", {})
    _expect(not CharacterStats.needs_appraisal(sword) and int(sword.get("reforges", 0)) == 1, "lưu/tải mất trạng thái")
    _expect(sword.affixes == entry.affixes, "lưu/tải đổi chỉ số")
    # Save cũ không có trường appraised: coi như đã giám định.
    var old := CharacterStats._load_entry({"id": "sword_ancient", "affixes": {"crit": 5}})
    _expect(not CharacterStats.needs_appraisal(old), "save cũ bị khoá chỉ số")
    print("[appraisal_reforge] giám định vàng/cuộn, hiệu lực sau giám định, rèn lại 1 dòng đúng vị trí, giá tăng dần, nhóm/ngân sách, lưu/tải, save cũ")
    quit(1 if failed else 0)
