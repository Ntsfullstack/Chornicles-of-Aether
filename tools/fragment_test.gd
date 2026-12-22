extends SceneTree

const COUNTS: Dictionary = {"R": 8, "SR": 15, "SSR": 25, "UR": 40}
const SHAPES: Dictionary = {"weapon": "blade", "armor": "plate", "accessory": "jewel", "ring": "jewel"}

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    _check_registry()
    _check_inventory()
    _check_drops()
    await _check_menu(Vector2i(1280, 720))
    await _check_menu(Vector2i(1920, 1080))
    print("[fragment_test] %s · %d targets, crafting, exchange, loot, save and UI" %
        ["PASS" if _failures == 0 else "FAIL", FragmentDB.specs().size()])
    quit(int(_failures > 0))


func _check_registry() -> void:
    var specs: Dictionary = FragmentDB.specs()
    _expect(not specs.is_empty(), "fragment table loaded")
    for item: ItemData in ItemDB.all():
        # Danh sách mục tiêu được chọn lọc (đồ bộ + vài món hiếm + 1 vũ khí UR mỗi vùng) để mảnh không bị loãng.
        if not item.set_id.is_empty():
            _expect(specs.has(item.id), "missing required target " + item.id)
    for target_id: String in specs:
        var target: ItemData = ItemDB.get_item(target_id)
        var fragment: ItemData = ItemDB.get_item("frag_" + target_id)
        _expect(target != null and fragment != null, target_id + " registered")
        if target == null or fragment == null:
            continue
        var spec: Dictionary = specs[target_id]
        var count: int = int(COUNTS[target.rarity])
        _expect(FragmentDB.required(target_id) == count, target_id + " rarity cost")
        _expect(spec["shape"] == SHAPES.get(target.slot, "rune"), target_id + " fragment shape")
        _expect(fragment.category == "fragment" and fragment.stackable() and fragment.rarity == target.rarity, target_id + " fragment properties")
        _expect(fragment.description == "Gom đủ %d mảnh để ghép %s." % [count, target.item_name], target_id + " fragment description")
        _expect(ResourceLoader.exists(fragment.model_path), target_id + " fragment model")


func _check_inventory() -> void:
    const TARGET: String = "star_armor"
    var stats: CharacterStats = CharacterStats.new()
    var fragment: ItemData = ItemDB.get_item("frag_" + TARGET)
    var required: int = FragmentDB.required(TARGET)
    stats.add_item(fragment, required - 1)
    _expect(not stats.combine_fragment(TARGET) and stats.count_of(fragment.id) == required - 1,
        "insufficient fragments leave the inventory unchanged")
    stats.add_item(fragment)
    _expect(stats.inventory.size() == 1 and stats.has_ready_fragment(), "fragments share one stack")
    _expect(stats.combine_fragment(TARGET) and stats.count_of(fragment.id) == 0 and stats.count_of(TARGET) == 1,
        "combining consumes exactly the cost and adds a target")
    _expect(CharacterStats.needs_appraisal(stats.inventory[0]), "crafted gear has hidden affixes")

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 13
    stats.add_item(fragment, 4)
    _expect(stats.exchange_fragment(fragment.id, rng) == null and stats.count_of(fragment.id) == 4,
        "exchange requires five fragments")
    stats.add_item(fragment, 3)
    var exchanged: ItemData = stats.exchange_fragment(fragment.id, rng)
    _expect(exchanged != null and exchanged.rarity == fragment.rarity and exchanged.id != fragment.id, "exchange keeps rarity and changes target")
    if exchanged == null:
        return
    _expect(stats.count_of(exchanged.id) == 1 and stats.count_of(fragment.id) == 2, "exchange pays five and grants one")

    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-fragment-test-%d.json" % OS.get_process_id())
    SaveSystem.save(stats.to_dict())
    var restored: CharacterStats = CharacterStats.new()
    restored.from_dict(SaveSystem.load_data())
    _expect(restored.count_of(fragment.id) == 2 and restored.count_of(exchanged.id) == 1, "saved fragment stacks survive loading")
    SaveSystem.wipe()


func _check_drops() -> void:
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 202619
    for region: String in ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "dungeon_lighthouse"]:
        for attempt: int in 20:
            var archetype: String = "peak_star_keeper" if region == "r4_peak" else "unknown_boss"
            var bundle: Dictionary = FragmentDB.roll_enemy(region, "boss", archetype, rng)
            var spec: Dictionary = _drop_spec(bundle)
            _expect(region in spec.get("regions", []) and int(bundle.get("count", 0)) in [3, 4, 5], "boss bundle belongs to " + region)
            if region == "r4_peak":
                _expect(spec.get("boss", "") == archetype, "peak boss prefers its own fragments")
    for rank: String in ["normal", "elite"]:
        var drops: int = 0
        for attempt: int in 750:
            var bundle: Dictionary = FragmentDB.roll_enemy("r1_forest", rank, "", rng)
            if bundle.is_empty():
                continue
            drops += 1
            var count: int = int(bundle["count"])
            _expect(count == 1 or (rank == "elite" and count == 2), rank + " bundle size")
            _expect("r1_forest" in _drop_spec(bundle)["regions"], rank + " bundle location")
        _expect(drops >= 10 and drops <= 65 if rank == "normal" else drops >= 160 and drops <= 300,
            rank + " seeded frequency")
    for region: String in ["r1_forest", "r2_coast", "r3_swamp"]:
        var jewel: String = FragmentDB.pick(region, rng, "jewel")
        var spec: Dictionary = _drop_spec({"id": jewel})
        _expect(spec.get("shape", "") == "jewel" and region in spec.get("regions", []), "regional fishing jewel")


func _drop_spec(bundle: Dictionary) -> Dictionary:
    var id: String = str(bundle.get("id", "")).trim_prefix("frag_")
    return FragmentDB.specs().get(id, {})


func _check_menu(resolution: Vector2i) -> void:
    var viewport: SubViewport = SubViewport.new()
    viewport.size = resolution
    root.add_child(viewport)
    var host: Control = Control.new()
    viewport.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var stats: CharacterStats = CharacterStats.new()
    var fragment: ItemData = ItemDB.get_item("frag_star_armor")
    stats.add_item(fragment, FragmentDB.required("star_armor") - 1)
    var menu: CharacterMenu = CharacterMenu.open(host, stats, Callable(), CharacterMenu.FRAGMENT_TAB)
    var tab: Button = menu._tab_buttons[CharacterMenu.FRAGMENT_TAB]
    var badge: Panel = tab.get_node("Badge")
    await process_frame
    await process_frame
    var frame: Rect2 = Rect2(Vector2.ZERO, Vector2(resolution))
    var combine: Button = menu.find_child("FragmentCombine", true, false)
    var exchange: Button = menu.find_child("FragmentExchange", true, false)
    _expect(combine != null and combine.disabled and combine.text == "Thiếu 1 mảnh" and not badge.visible,
        "missing state at %s" % resolution)
    if combine != null and exchange != null:
        _expect(frame.encloses(combine.get_global_rect()) and combine.size.y >= 88 and frame.encloses(exchange.get_global_rect()),
            "actions fit %s" % resolution)
        stats.add_item(fragment)
        combine = menu.find_child("FragmentCombine", true, false)
        _expect(not combine.disabled and badge.visible and frame.encloses(badge.get_global_rect()), "ready state at %s" % resolution)
        combine.pressed.emit()
        combine = menu.find_child("FragmentCombine", true, false)
        # Ghép hết mảnh → danh sách trống, khung chi tiết không còn nút Ghép.
        combine = menu.find_child("FragmentCombine", true, false)
        _expect((combine == null or combine.disabled) and not badge.visible and stats.count_of("star_armor") == 1, "combine acts through the UI")
        var labels: Array[Node] = menu.find_children("*", "Label", true, false)
        _expect(labels.any(func(node: Node) -> bool: return (node as Label).text == "Đã ghép Giáp Đá Sao"), "combine toast")
    viewport.queue_free()
    await process_frame


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("[fragment_test] FAIL " + message)
