class_name JournalTabs
extends RefCounted
## Hai tab chỉ đọc trong menu nhân vật: Sổ Tay Quái Vật và Thành Tựu.

const REGION_ORDER: Array[String] = ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland"]
const REGION_NAMES: Dictionary = {
    "r1_forest": "Rừng Lam Vụ", "r2_coast": "Bờ Biển Hải Đăng", "r3_swamp": "Đầm Lầy Sương Mực",
    "r4_peak": "Đỉnh Tinh Tú", "r5_isles": "Quần Đảo Hải Tặc", "r6_temple": "Thánh Điện Nhật Nguyệt",
    "r7_highland": "Cao Nguyên Rồng Ngủ", "": "Khác",
}
const ROLE_NAMES: Dictionary = {"melee": "cận chiến", "ranged": "đánh xa", "ranged_kite": "đánh xa, giữ khoảng cách",
    "tank": "chịu đòn", "flank": "đánh bọc sườn", "charger": "lao húc", "support": "hỗ trợ", "caster": "phép",
    "summoner": "triệu hồi", "exploder": "tự nổ", "boss": "trùm", "boss_guard": "hộ vệ trùm"}


static func _scroll(parent: Control) -> VBoxContainer:
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    parent.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 8)
    scroll.add_child(list)
    return list


static func _label(text: String, size: int, color: Color, bold: bool = false) -> Label:
    var label := CozyTheme.label_style(Label.new(), size, color, bold, 0)
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return label


## Loài → vùng xuất hiện (theo bãi quái trong regions.json; biến thể tính về loài gốc).
static func _species_regions() -> Dictionary:
    var world := WorldData.new()
    var map: Dictionary = {}
    for region: String in REGION_ORDER:
        for poi: Dictionary in world.region_pois(region):
            if str(poi.get("type", "")) != "spawn_zone":
                continue
            for id: Variant in poi.get("enemy_table", []):
                var species: String = CharacterStats.bestiary_species(str(id))
                if not map.has(species):
                    map[species] = region
    return map


static func build_bestiary(content: Control, stats: CharacterStats) -> void:
    var list := _scroll(content)
    var regions_of: Dictionary = _species_regions()
    var known: int = 0
    var mastered: int = 0
    var by_region: Dictionary = {}
    for id: String in EnemyDB.ids():
        var definition: Dictionary = EnemyDB.get_def(id)
        if not str(definition.get("variant_of", "")).is_empty():
            continue
        var region: String = str(regions_of.get(id, definition.get("region", "")))
        if not REGION_NAMES.has(region):
            region = ""
        if not by_region.has(region):
            by_region[region] = []
        (by_region[region] as Array).append(id)
        var tier: int = stats.bestiary_tier(id)
        known += int(tier > 0)
        mastered += int(tier >= CharacterStats.BESTIARY_TIERS.size())
    list.add_child(_label("Sổ Tay Quái Vật · %d loài đã ghi · %d loài bậc 3" % [known, mastered], 30, CozyTheme.INK, true))
    list.add_child(_label("Hạ 10/50/150 con một loài (trùm: 1/3/10) để mở trang và tăng 2/5/8% sát thương lên loài đó. Bậc 3 thưởng 1 điểm Chòm Sao.", 22, CozyTheme.INK_SOFT))
    for region: String in REGION_ORDER + [""]:
        if not by_region.has(region):
            continue
        list.add_child(_label(str(REGION_NAMES.get(region, region)), 26, CozyTheme.AMBER, true))
        var unseen: int = 0
        for id: Variant in by_region[region]:
            var species: String = str(id)
            var definition: Dictionary = EnemyDB.get_def(species)
            var kills: int = int(stats.bestiary_kills.get(species, 0))
            var tier: int = stats.bestiary_tier(species)
            var needs: Array[int] = CharacterStats.bestiary_thresholds(species)
            var next_text: String = "tối đa" if tier >= needs.size() else "bậc %d ở %d" % [tier + 1, needs[tier]]
            if kills == 0:
                unseen += 1
                continue
            var name_text: String = str(definition.get("name", species))
            var detail: String = "%s · %d lần hạ · %s" % [name_text, kills, next_text]
            if tier > 0:
                detail += "\n   %s, hệ %s · +%d%% sát thương" % [str(ROLE_NAMES.get(str(definition.get("role", "")), definition.get("role", ""))),
                    Elements.display_name(str(definition.get("element", "none"))), int(CharacterStats.BESTIARY_DAMAGE[tier - 1] * 100.0)]
            list.add_child(_label(detail, 22, CozyTheme.INK if tier > 0 else CozyTheme.INK_SOFT))
        if unseen > 0:
            list.add_child(_label("%d loài chưa gặp" % unseen, 22, CozyTheme.INK_SOFT))


static func build_achievements(content: Control, stats: CharacterStats) -> void:
    var list := _scroll(content)
    var defs: Array = Achievements.defs()
    var metrics: Dictionary = Achievements.last_metrics
    list.add_child(_label("Thành Tựu · %d/%d" % [stats.achievements_done.size(), defs.size()], 30, CozyTheme.INK, true))
    var titles: Array[String] = Achievements.titles(stats)
    if not titles.is_empty():
        list.add_child(_label("Danh hiệu: " + ", ".join(PackedStringArray(titles)), 22, CozyTheme.AMBER, true))
    for value: Variant in defs:
        var definition: Dictionary = value
        var done: bool = str(definition["id"]) in stats.achievements_done
        var target: int = int(definition["target"])
        var current: int = mini(Achievements.progress(definition, metrics), target)
        var reward: Dictionary = definition.get("reward", {})
        var reward_text: String = "%d vàng" % int(reward.get("gold", 0))
        if not (reward.get("items", []) as Array).is_empty():
            reward_text += " + %d vật phẩm" % (reward["items"] as Array).size()
        if not str(definition.get("title", "")).is_empty():
            reward_text += " + danh hiệu «%s»" % str(definition["title"])
        var line: String = "%s%s — %s\n   %s · Thưởng: %s" % ["[ĐẠT] " if done else "", str(definition["name"]),
            str(definition["description"]), "Đã đạt" if done else "%d/%d" % [current, target], reward_text]
        list.add_child(_label(line, 22, CozyTheme.GOOD if done else CozyTheme.INK))
