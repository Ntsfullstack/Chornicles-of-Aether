extends SceneTree
var failed: bool = false
func _initialize() -> void:
    var books: Array = InnerArtsDB.books()
    _expect(books.size() == 12, "expected 12 inner arts")
    for value: Variant in books:
        var book: Dictionary = value if value is Dictionary else {}
        var effects: Dictionary = book.get("effects", {})
        for key: String in ["2", "4", "6"]:
            _expect(effects.has(key), "%s missing tier %s effect" % [book.get("id", ""), key])
        _expect(not str(book.get("system", "")).is_empty(), "missing resonance system")
    var stats := CharacterStats.new()
    stats.level = 1
    _expect(stats.owns_inner_art("inner_art_01") and not stats.owns_inner_art("inner_art_02"), "inner art ownership gates by source region level")
    _expect(not stats.equip_inner_art("inner_art_02"), "cannot equip an unowned inner art")
    stats.level = 20
    stats.inner_arts = ["inner_art_01", "inner_art_02"]
    stats.inner_art_slots = 4
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    var resonant := CharacterStats.new()
    resonant.level = 100
    var water_books: Array[String] = []
    for value: Variant in books:
        if str((value as Dictionary).get("system", "")) == "Nước":
            water_books.append(str((value as Dictionary).get("id", "")))
    var before: float = resonant.elemental_bonus("water")
    for id: String in water_books.slice(0, 2):
        resonant.equip_inner_art(id)
    _expect(resonant.elemental_bonus("water") >= before + 0.05, "resonance raises same-system element damage")
    _expect(restored.inner_arts.size() == 2, "inner arts save/load")
    _expect(InnerArtsDB.resonance("Cương", 2).has("damage_bonus"), "resonance missing")
    print("[inner_arts] books=12 slots=4..6 milestones=2/4/6 resonance=ok")
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[inner_arts] " + message)
