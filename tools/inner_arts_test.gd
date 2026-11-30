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
    stats.inner_arts = ["inner_art_01", "inner_art_02"]
    stats.inner_art_slots = 4
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    _expect(restored.inner_arts.size() == 2, "inner arts save/load")
    _expect(InnerArtsDB.resonance("Cương", 2).has("damage_bonus"), "resonance missing")
    print("[inner_arts] books=12 slots=4..6 milestones=2/4/6 resonance=ok")
    quit(1 if failed else 0)
func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[inner_arts] " + message)
