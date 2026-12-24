extends RefCounted
## Đợt A7 — Chấm đỏ thông minh + gợi ý "Hành Trình Trưởng Thành".
## Hàm tĩnh, không giữ trạng thái: HUD gọi định kỳ (khi chỉ số đổi, tối đa 2 lần/giây),
## menu nhân vật gọi khi làm mới. Không dùng class_name (cache lớp toàn cục chỉ cập nhật khi import).

const TAB_BAG: int = 0
const TAB_EQUIP: int = 1
const TAB_SKILLS: int = 2
const TAB_MARTIAL: int = 3
const TAB_STARS: int = 5
const TAB_FRAGMENT: int = 6
const TAB_BESTIARY: int = 7
const TAB_ACHIEVEMENTS: int = 8
## Gợi ý hiện khi tiến độ tới mốc đạt từ 70%.
const HINT_RATIO: float = 0.7
## Trọng số so sánh "tổng chỉ số" của trang bị.
const GEAR_WEIGHTS: Dictionary = {"atk": 1.0, "hp": 0.12, "armor": 0.8, "mana": 0.05, "dodge": 1.5, "crit": 1.5}


## Còn điểm kỹ năng và có ít nhất một nút Chiến Kỹ học/nâng được.
static func martial_ready(stats: CharacterStats) -> bool:
    if stats == null or stats.skill_points <= 0:
        return false
    for school_value: Variant in MartialArtsDB.schools(stats.character_id):
        var school: Dictionary = school_value if school_value is Dictionary else {}
        var school_id: String = str(school.get("id", ""))
        for node_value: Variant in school.get("nodes", []):
            var node: Dictionary = node_value if node_value is Dictionary else {}
            if stats.can_learn_martial_node(school_id, str(node.get("id", ""))):
                return true
    return false


## Giá thắp ngôi sao rẻ nhất còn lại (0 nếu đã thắp hết).
static func cheapest_star_cost(stats: CharacterStats) -> int:
    var best: int = 0
    for id: String in ConstellationDB.IDS:
        var count: int = stats.constellation_count(id)
        if count >= ConstellationDB.STAR_COUNT:
            continue
        var cost: int = ConstellationDB.next_cost(count)
        if best == 0 or cost < best:
            best = cost
    return best


static func star_ready(stats: CharacterStats) -> bool:
    var cost: int = cheapest_star_cost(stats)
    return cost > 0 and stats.star_points >= cost


## "Tổng chỉ số" có trọng số của một món (rẻ: không tính lại chỉ số phái sinh của nhân vật).
static func entry_score(entry: Dictionary) -> float:
    var score: float = 0.0
    for key: String in GEAR_WEIGHTS:
        score += CharacterStats.entry_stat(entry, key) * float(GEAR_WEIGHTS[key])
    return score


## Chênh "tổng chỉ số" nếu mặc món này vào ô đích; NAN khi không mặc được. Ô trống: luôn là tăng.
static func upgrade_score(stats: CharacterStats, entry: Dictionary) -> float:
    if stats == null or entry.is_empty() or not entry.has("item"):
        return NAN
    var item: ItemData = entry.item
    if item == null or item.category != "equipment":
        return NAN
    if item.slot == "weapon" and not stats.can_equip_weapon(entry):
        return NAN
    var slot: String = stats.target_slot(item)
    if not stats.equipped.has(slot):
        return NAN
    var worn: Variant = stats.equipped.get(slot)
    if worn == null:
        return maxf(1.0, entry_score(entry))
    return entry_score(entry) - entry_score(worn)


static func is_upgrade(stats: CharacterStats, entry: Dictionary) -> bool:
    var score: float = upgrade_score(stats, entry)
    return not is_nan(score) and score > 0.5


## Cho thẻ "Mặc ngay": {"score", "diff" (chênh chỉ số thật của nhân vật), "slot"}; rỗng nếu không tốt hơn.
static func gear_gain(stats: CharacterStats, entry: Dictionary) -> Dictionary:
    if not is_upgrade(stats, entry):
        return {}
    return {"score": upgrade_score(stats, entry), "diff": stats.compare(entry), "slot": stats.target_slot(entry.item)}


static func better_gear_in_bag(stats: CharacterStats) -> bool:
    for entry: Dictionary in stats.inventory:
        var item: ItemData = entry.get("item")
        if item != null and item.category == "equipment" and is_upgrade(stats, entry):
            return true
    return false


static func equipment_ready(stats: CharacterStats) -> bool:
    return stats.attribute_points >= 5 or better_gear_in_bag(stats)


static func new_achievements(stats: CharacterStats) -> int:
    return maxi(0, stats.achievements_done.size() - int(stats.ftue_flags.get("ach_seen", 0)))


static func mark_achievements_seen(stats: CharacterStats) -> void:
    stats.ftue_flags["ach_seen"] = stats.achievements_done.size()


## {chỉ số tab: true} cho các tab đang có việc cần làm.
static func tab_badges(stats: CharacterStats) -> Dictionary:
    var result: Dictionary = {}
    if stats == null:
        return result
    if equipment_ready(stats):
        result[TAB_EQUIP] = true
    if stats.skill_points > 0:
        result[TAB_SKILLS] = true
    if martial_ready(stats):
        result[TAB_MARTIAL] = true
    if star_ready(stats):
        result[TAB_STARS] = true
    if stats.has_ready_fragment():
        result[TAB_FRAGMENT] = true
    if new_achievements(stats) > 0:
        result[TAB_ACHIEVEMENTS] = true
    return result


static func total(stats: CharacterStats) -> int:
    return tab_badges(stats).size()


## Một dòng gợi ý: {"text": String, "tab": int, "ratio": float}; rỗng khi không có mốc nào ≥ 70%.
## Ưu tiên việc làm được ngay, sau đó mốc gần nhất.
static func growth_hint(stats: CharacterStats) -> Dictionary:
    if stats == null:
        return {}
    if stats.skill_points > 0 and martial_ready(stats):
        return {"text": Loc.t("Có %d điểm kỹ năng · Học Chiến Kỹ mới") % stats.skill_points, "tab": TAB_MARTIAL, "ratio": 1.0}
    if star_ready(stats):
        return {"text": Loc.t("Đủ Điểm Sao · Thắp sao trong Chòm Sao"), "tab": TAB_STARS, "ratio": 1.0}
    if stats.attribute_points >= 5:
        return {"text": Loc.t("Còn %d điểm nội tại chưa cộng") % stats.attribute_points, "tab": TAB_EQUIP, "ratio": 1.0}
    var best: Dictionary = {}
    var near: Dictionary = _martial_near(stats)
    if not near.is_empty():
        best = near
    var star_cost: int = cheapest_star_cost(stats)
    if star_cost > 1 and stats.star_points < star_cost:
        var ratio: float = float(stats.star_points) / float(star_cost)
        if ratio >= HINT_RATIO and ratio > float(best.get("ratio", 0.0)):
            best = {"text": Loc.t("Còn %d Điểm Sao nữa thắp sao kế tiếp") % (star_cost - stats.star_points), "tab": TAB_STARS, "ratio": ratio}
    if stats.level < CharacterStats.max_level() and stats.level < stats.realm_cap():
        var need: int = CharacterStats.exp_to_next(stats.level)
        var ratio_xp: float = float(stats.xp) / float(maxi(1, need))
        if ratio_xp >= HINT_RATIO and ratio_xp < 1.0 and ratio_xp > float(best.get("ratio", 0.0)):
            best = {"text": Loc.t("Còn %d EXP nữa lên cấp %d · +1 điểm kỹ năng") % [need - stats.xp, stats.level + 1], "tab": TAB_SKILLS, "ratio": ratio_xp}
    return best


## Nút Chiến Kỹ sắp mở (điều kiện "kỹ năng X đạt cấp N" ≥ 70%): mỗi cấp thiếu = 1 điểm kỹ năng.
static func _martial_near(stats: CharacterStats) -> Dictionary:
    var best: Dictionary = {}
    for school_value: Variant in MartialArtsDB.schools(stats.character_id):
        var school: Dictionary = school_value if school_value is Dictionary else {}
        for node_value: Variant in school.get("nodes", []):
            var node: Dictionary = node_value if node_value is Dictionary else {}
            var node_id: String = str(node.get("id", ""))
            if node_id.is_empty() or stats.martial_node_level(node_id) > 0:
                continue
            var missing: int = 0
            var have: int = 0
            var need: int = 0
            var blocked: bool = false
            for requirement_value: Variant in node.get("requires", []):
                var requirement: Dictionary = requirement_value if requirement_value is Dictionary else {}
                if requirement.has("realm") and stats.realm_cap() < int(requirement["realm"]):
                    blocked = true
                    break
                if requirement.has("skill"):
                    var level_needed: int = int(requirement.get("level", 1))
                    var current: int = stats.skill_level(str(requirement["skill"]))
                    have += mini(current, level_needed)
                    need += level_needed
                    missing += maxi(0, level_needed - current)
            if blocked or need <= 0 or missing <= 0:
                continue
            var ratio: float = float(have) / float(need)
            if ratio < HINT_RATIO or ratio <= float(best.get("ratio", 0.0)):
                continue
            var name: String = Loc.t(str(node.get("name_vi", node_id)))
            if str(node.get("kind", "")) == "variant":
                name = Loc.t("Biến thể · %s") % name
            best = {"text": Loc.t("Còn %d điểm nữa mở %s") % [missing, name], "tab": TAB_MARTIAL, "ratio": ratio}
    return best


## Viền vàng nhấp nháy (chấm sáng hướng dẫn) quanh một Control; on=false để gỡ.
static func set_glow(control: Control, on: bool, color: Color = Color("#FFD23F")) -> void:
    if control == null:
        return
    var glow: Panel = control.get_node_or_null("GuideGlow")
    if not on:
        if glow != null:
            glow.queue_free()
            control.remove_child(glow)
        return
    if glow != null:
        return
    glow = Panel.new()
    glow.name = "GuideGlow"
    glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.draw_center = false
    style.border_color = color
    # Nút hành động tròn: vòng sáng tròn ôm sát nút và vẽ dưới các nút bên cạnh (z -1), để không đè
    # nhãn "KN1" nằm ngay trên nút NÉ. Nút khác: khung bo góc như cũ.
    var round: bool = control is PrototypeActionButton
    var pad: float = 2.0 if round else 6.0
    style.set_border_width_all(4 if round else 5)
    style.set_corner_radius_all(int(control.size.x * 0.5 + pad) if round else 18)
    style.shadow_color = Color(color, 0.55)
    style.shadow_size = 8 if round else 10
    style.anti_aliasing = true
    glow.add_theme_stylebox_override("panel", style)
    if round:
        glow.z_index = -1
    control.add_child(glow)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    glow.offset_left = -pad
    glow.offset_top = -pad
    glow.offset_right = pad
    glow.offset_bottom = pad
    var tween := glow.create_tween().set_loops()
    tween.tween_property(glow, "modulate:a", 0.25, 0.55)
    tween.tween_property(glow, "modulate:a", 1.0, 0.55)
