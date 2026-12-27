class_name CharacterStats
extends RefCounted
## Chỉ số, cấp độ, túi đồ, trang bị, kỹ năng của người chơi.
##
## CÂN BẰNG (nhân vật cấp 1, mỗi chỉ số gốc = 5, dao găm + áo choàng rêu):
##   HP 175+40 · Mana 80 · Tấn công 26 · Giáp 12.5 (giảm 11%) · Né 3.1% · Chí mạng 6.8%
##   Bộ xương thường: 60–90 HP, đánh 10–14 → người chơi hạ 1 con trong ~3 đòn,
##   chịu được ~20 đòn của quái. Lên cấp mỗi ~3 con quái ở đầu game.

signal changed
signal leveled_up(new_level: int)
## Cấp Sao (bản 2.1): sau cấp 100, EXP tích thành Cấp Sao không giới hạn.
signal star_gained(new_star: int)

const ATTRIBUTES := ["str", "vit", "int", "agi"]
const ATTRIBUTE_NAMES := {"str": "Sức mạnh", "vit": "Thể chất", "int": "Trí tuệ", "agi": "Nhanh nhẹn"}
const ATTRIBUTE_HINTS := {
	"str": "+2 Tấn công",
	"vit": "+15 HP, +0.5 Giáp",
	"int": "+8 Mana, +2% ST kỹ năng",
	"agi": "+Né, +Chí mạng (giảm dần)",
}
const POINTS_PER_LEVEL := 5
const SKILL_POINTS_PER_LEVEL := 1
const MAX_LEVEL := 100
const Release := preload("res://prototype/rpg/release_gate.gd")
const MAX_AWAKENING_TIER: int = 5
const AWAKENING_HP_ATK_PER_TIER: int = 4
const AWAKENING_CRIT_PER_TIER: int = 2
const CLASS_ADVANCEMENT_PATH: String = "res://data/progression/class_advancement.json"

static var _awakening_milestones: Array = []
const DODGE_CAP := 40.0
const CRIT_CAP := 60.0
const DEFAULT_QUICK_ITEMS := {"health": "stone_heal", "mana": "jar_mana"}
const QUICK_ITEM_EFFECTS := {"health": "heal", "mana": "mana"}

var awakening_tier: int = 0
var level: int = 1
var xp: int = 0
var realm_index: int = 0
var breakthrough_ready: bool = false
var breakthrough_trial_active: bool = false
var breakthrough_trial: Dictionary = {}
var tu_vi: int = 0
var star_level: int = 0
var star_exp: int = 0
var total_exp_earned: int = 0
var martial_mastery: Dictionary = {}
var martial_node_levels: Dictionary = {}
var equipped_martial_arts: Array[String] = []
var martial_bindings: Dictionary = {"skill_one": "", "skill_two": "", "ultimate": ""}
var inner_art_slots: int = 4
var inner_arts: Array[String] = []
## Ấn Ký mở sớm bằng quà 7 Ngày (daily_systems.gd giữ danh sách trong save "daily" và gán lại khi tải).
var gifted_inner_arts: Array[String] = []
var mystic_skills: Dictionary = {"fire_seal": false, "lockpick": false, "spirit_eye": false, "earth_seal": false, "water_walk": false, "taming": false}
## Sổ Tay Quái Vật: loài (archetype gốc) → số lần hạ.
var bestiary_kills: Dictionary = {}
## Thành Tựu đã đạt (id).
var achievements_done: Array[String] = []
## Bảng Ủy Thác: danh vọng theo vùng, các ủy thác đang mở, số ủy thác đã nộp, bậc danh vọng đã nhận thưởng.
var reputation: Dictionary = {}
var contracts: Dictionary = {}
var contracts_done: Dictionary = {}
var reputation_tiers_claimed: Dictionary = {}
var character_id: String = "rogue"
## Tên người chơi đặt lúc bắt đầu (rỗng = dùng tên lớp nhân vật).
var player_name: String = ""
var weapon_element: String = ""
var attributes: Dictionary = {"str": 5, "vit": 5, "int": 5, "agi": 5}
var attribute_points: int = 0
var skill_points: int = 0
var skill_levels: Dictionary = {}
var _equipped_skill_two := ""
var _equipped_skill_one := ""
var equipped: Dictionary = {"weapon": null, "armor": null, "accessory_1": null, "accessory_2": null, "ring": null}
## Túi đồ: mảng {"item": ItemData, "count": int}. Trang bị đang mặc KHÔNG nằm trong túi.
var inventory: Array[Dictionary] = []
var quick_items: Dictionary = DEFAULT_QUICK_ITEMS.duplicate()
var _affix_sequence: int = 0
var gold: int = 0
var known_recipes: Array[String] = []
var fishing_catches: Dictionary = {}
var star_points: int = 0
var constellation_stars: Dictionary = {}
var _refine_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## FTUE Đợt A (A2/A3/A7): bậc HUD hướng dẫn — 99 = đã xong (save cũ, Phòng Tập), chơi mới bắt đầu 0.
var tutorial_stage: int = 99
## Cờ một-lần của FTUE: "eira_gift", "free_forge_used", "guide" (mũi tên Chiến Kỹ → Chòm Sao), "ach_seen" (số thành tựu đã xem).
var ftue_flags: Dictionary = {}


func _init() -> void:
	changed.connect(invalidate_derived)
	configure_character("rogue")


func configure_character(id: String) -> void:
	invalidate_derived()
	character_id = id if CharacterDB.exists(id) else "rogue"
	weapon_element = ""
	_equipped_skill_two = ""
	_equipped_skill_one = ""
	attributes = CharacterDB.base_attributes(character_id)
	skill_levels.clear()
	martial_mastery.clear()
	martial_node_levels.clear()
	equipped_martial_arts.clear()
	martial_bindings = {"skill_one": "", "skill_two": "", "ultimate": ""}
	inner_arts.clear()
	inner_art_slots = 4
	awakening_tier = 0
	realm_index = 0
	star_points = 0
	constellation_stars.clear()
	known_recipes.clear()
	fishing_catches.clear()
	breakthrough_ready = false
	breakthrough_trial_active = false
	breakthrough_trial = {}
	tu_vi = 0
	total_exp_earned = 0
	mystic_skills = {"fire_seal": false, "lockpick": false, "spirit_eye": false, "earth_seal": false, "water_walk": false, "taming": false}
	bestiary_kills = {}
	achievements_done = []
	reputation = {}
	contracts = {}
	contracts_done = {}
	reputation_tiers_claimed = {}
	for skill_id in SkillDB.skill_ids(character_id):
		skill_levels[skill_id] = int(SkillDB.get_for(skill_id, character_id).get("start_level", 0))


static func awakening_milestone(tier: int) -> Dictionary:
	if tier < 1 or tier > MAX_AWAKENING_TIER:
		return {}
	if _awakening_milestones.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CLASS_ADVANCEMENT_PATH))
		if parsed is Dictionary:
			_awakening_milestones = parsed.get("milestones", [])
	return _awakening_milestones[tier - 1].duplicate() if tier <= _awakening_milestones.size() else {}


func awakening_title() -> String:
	return str(awakening_milestone(awakening_tier).get("title_suffix", ""))


func can_awaken(tier: int) -> bool:
	var milestone: Dictionary = awakening_milestone(tier)
	return not milestone.is_empty() and tier == awakening_tier + 1 and level >= int(milestone["level"])


func awaken(tier: int) -> bool:
	if not can_awaken(tier):
		return false
	awakening_tier = tier
	changed.emit()
	return true


func character_def() -> Dictionary:
	return CharacterDB.get_def(character_id)

func weapon_element_override() -> String:
	var entry: Variant = equipped.get("weapon")
	if entry is Dictionary:
		var item: ItemData = entry.item
		var element: String = str(entry.get("weapon_element", item.weapon_element))
		if element != "none" and Elements.valid(element):
			return element
	return weapon_element


func attack_element() -> String:
	var element: String = weapon_element_override()
	return element if not element.is_empty() else str(character_def().get("element", "none"))


static func weapon_class_for_entry(entry: Dictionary) -> String:
	if entry.is_empty() or entry.get("item") == null:
		return "one_hand"
	var explicit: String = str(entry.get("weapon_class", ""))
	if not explicit.is_empty():
		return explicit
	var item: ItemData = entry.item
	return item.weapon_class if not item.weapon_class.is_empty() else "one_hand"

func active_weapon_class() -> String:
	var entry: Variant = equipped.get("weapon")
	return weapon_class_for_entry(entry if entry is Dictionary else {})

static func allowed_weapon_classes(character: String) -> Array[String]:
	return WeaponTypes.allowed(character)


func can_equip_weapon(entry: Dictionary) -> bool:
	return weapon_class_for_entry(entry) in allowed_weapon_classes(character_id)

func skill_ids() -> Array:
	return SkillDB.skill_ids(character_id)

func active_skill_ids() -> Array[String]:
	return SkillDB.active_ids(character_id)

func ultimate_skill_ids() -> Array[String]:
	return SkillDB.ultimate_ids(character_id)

func skill_definition(id: String) -> Dictionary:
	var legacy: Dictionary = SkillDB.get_for(id, character_id)
	if not legacy.is_empty():
		return legacy
	var school_id: String = martial_node_school(id)
	if school_id.is_empty():
		return {}
	var node: Dictionary = MartialArtsDB.node(character_id, school_id, id)
	var school: Dictionary = MartialArtsDB.school(character_id, school_id)
	var result: Dictionary = node.duplicate(true)
	result["name"] = str(node.get("name_vi", id))
	result["desc"] = str(node.get("description", ""))
	result["element"] = str(school.get("element", "none"))
	result["martial"] = true
	result["school"] = school_id
	return result


# ---------- Cấp độ ----------
static func exp_to_next(lv: int) -> int:
	return ProgressionSystem.exp_to_next(lv)

func realm_cap() -> int:
	return ProgressionSystem.cap_for_realm(realm_index)

func realm_name() -> String:
	return ProgressionSystem.realm_name(realm_index)

func breakthrough_item() -> String:
	return ProgressionSystem.breakthrough_item(realm_index)

func breakthrough_cost() -> int:
	return ProgressionSystem.breakthrough_cost(realm_index)

func can_breakthrough() -> bool:
	if level < realm_cap() or realm_index >= ProgressionSystem.REALM_CAPS.size() - 1:
		return false
	return count_of(breakthrough_item()) >= breakthrough_cost()

func start_breakthrough_trial() -> Dictionary:
	if breakthrough_trial_active or not can_breakthrough():
		return {}
	breakthrough_trial = ProgressionSystem.challenge_for(realm_index, character_id)
	breakthrough_trial_active = true
	changed.emit()
	return breakthrough_trial.duplicate(true)

func complete_breakthrough_trial(victory: bool) -> bool:
	if not breakthrough_trial_active:
		return false
	breakthrough_trial_active = false
	breakthrough_trial = {}
	if victory:
		return breakthrough()
	changed.emit()
	return false

func breakthrough() -> bool:
	if not can_breakthrough():
		return false
	consume(breakthrough_item(), breakthrough_cost())
	realm_index = ProgressionSystem.next_realm_index(realm_index)
	invalidate_derived()
	star_points += 3
	breakthrough_ready = false
	var rewards: Dictionary = ProgressionSystem.challenge_for(realm_index, character_id).get("rewards", {})
	inner_art_slots = mini(6, inner_art_slots + int(rewards.get("inner_slot", 0)))
	skill_points += int(rewards.get("skill_points", 0))
	changed.emit()
	return true

func record_martial_mastery(art_id: String, amount: int = 1) -> void:
	martial_mastery[art_id] = clampi(int(martial_mastery.get(art_id, 0)) + maxi(0, amount), 0, 30)
	changed.emit()

func martial_mastery_level(art_id: String) -> int:
	return int(martial_mastery.get(art_id, 0))

func martial_node_level(node_id: String) -> int:
	# Nút trùng mã kỹ năng lớp dùng chung một cấp với tab Kỹ năng.
	if _is_class_skill(node_id):
		return int(skill_levels.get(node_id, 0))
	return int(martial_node_levels.get(node_id, 0))

func _is_class_skill(id: String) -> bool:
	return not id.is_empty() and id in SkillDB.skill_ids(character_id)

## Gộp cấp nút Chiến Kỹ "gốc" cũ vào cấp kỹ năng lớp (save cũ lưu 2 nơi).
func _merge_legacy_martial_levels() -> void:
	for node_id: String in martial_node_levels.keys():
		if _is_class_skill(node_id):
			skill_levels[node_id] = maxi(int(skill_levels.get(node_id, 0)), int(martial_node_levels[node_id]))
			martial_node_levels.erase(node_id)

func can_learn_martial_node(school_id: String, node_id: String) -> bool:
	var node: Dictionary = MartialArtsDB.node(character_id, school_id, node_id)
	if node.is_empty() or martial_node_level(node_id) >= SkillDB.MAX_LEVEL:
		return false
	var target_level: int = martial_node_level(node_id) + 1
	if target_level > 5 and count_of("martial_tome_fragment") <= 0:
		return false
	for requirement_value: Variant in node.get("requires", []):
		var requirement: Dictionary = requirement_value if requirement_value is Dictionary else {}
		if requirement.has("skill") and skill_level(str(requirement["skill"])) < int(requirement.get("level", 1)):
			return false
		if requirement.has("realm") and realm_cap() < int(requirement["realm"]):
			return false
	return skill_points > 0

func learn_martial_node(school_id: String, node_id: String) -> bool:
	if not can_learn_martial_node(school_id, node_id):
		return false
	var next: int = martial_node_level(node_id) + 1
	if next > 5:
		_pay({"martial_tome_fragment": 1})
	if _is_class_skill(node_id):
		skill_levels[node_id] = next
	else:
		martial_node_levels[node_id] = next
	skill_points -= 1
	changed.emit()
	return true

func equip_martial_art(art_id: String) -> bool:
	if MartialArtsDB.school(character_id, art_id).is_empty() or art_id in equipped_martial_arts or equipped_martial_arts.size() >= 2:
		return false
	equipped_martial_arts.append(art_id)
	changed.emit()
	return true

func unequip_martial_art(art_id: String) -> bool:
	var index: int = equipped_martial_arts.find(art_id)
	if index < 0:
		return false
	equipped_martial_arts.remove_at(index)
	for slot: String in martial_bindings:
		var bound: String = str(martial_bindings[slot])
		if not bound.is_empty() and not MartialArtsDB.node(character_id, art_id, bound).is_empty():
			martial_bindings[slot] = ""
	changed.emit()
	return true

func equip_martial_node(school_id: String, node_id: String, slot: String) -> bool:
	if slot not in ["skill_one", "skill_two", "ultimate"] or martial_node_level(node_id) <= 0:
		return false
	var node: Dictionary = MartialArtsDB.node(character_id, school_id, node_id)
	if node.is_empty() or str(node.get("kind", "")) == "passive":
		return false
	if (slot == "ultimate") != (str(node.get("kind", "")) == "ultimate"):
		return false
	if not equipped_martial_arts.has(school_id):
		if equipped_martial_arts.size() >= 2:
			return false
		equipped_martial_arts.append(school_id)
	martial_bindings[slot] = node_id
	changed.emit()
	return true

func equipped_martial_node(slot: String) -> String:
	return str(martial_bindings.get(slot, ""))

## Nội tại Chiến Kỹ có hiệu lực khi đã học và trường phái của nó đang được trang bị.
func martial_passive_active(node_id: String) -> bool:
	return martial_node_level(node_id) > 0 and martial_node_school(node_id) in equipped_martial_arts

func martial_node_school(node_id: String) -> String:
	for school_value: Variant in MartialArtsDB.schools(character_id):
		var school: Dictionary = school_value if school_value is Dictionary else {}
		if not MartialArtsDB.node(character_id, str(school.get("id", "")), node_id).is_empty():
			return str(school.get("id", ""))
	return ""

func martial_cast_profile(slot: String) -> Dictionary:
	var node_id: String = equipped_martial_node(slot)
	if node_id.is_empty():
		return {}
	var school_id: String = martial_node_school(node_id)
	return MartialArtsDB.cast_profile(character_id, school_id, node_id, martial_node_level(node_id))

func owns_inner_art(book_id: String) -> bool:
	return not InnerArtsDB.get_book(book_id).is_empty() and (level >= InnerArtsDB.unlock_level(book_id) and InnerArtsDB.released(book_id) or book_id in gifted_inner_arts)

func can_equip_inner_art(book_id: String) -> bool:
	return owns_inner_art(book_id) and book_id not in inner_arts and inner_arts.size() < inner_art_slots

func equip_inner_art(book_id: String) -> bool:
	if not can_equip_inner_art(book_id):
		return false
	inner_arts.append(book_id)
	changed.emit()
	return true

func unequip_inner_art(book_id: String) -> bool:
	var index: int = inner_arts.find(book_id)
	if index < 0:
		return false
	inner_arts.remove_at(index)
	changed.emit()
	return true

func learn_mystic_skill(skill_id: String) -> bool:
	if not mystic_skills.has(skill_id) or bool(mystic_skills[skill_id]):
		return false
	mystic_skills[skill_id] = true
	changed.emit()
	return true


## Cấp tối đa của bản đang phát hành (data/release.json).
static func max_level() -> int:
	return Release.level_cap(MAX_LEVEL)


## Trần cấp hiện cho người chơi: cảnh giới hoặc bản phát hành, cái nào thấp hơn.
func shown_cap() -> int:
	return maxi(level, mini(realm_cap(), max_level()))


## ---------- Cấp Sao (bản 2.1) ----------
## Mỗi Cấp Sao: +1 Điểm Sao, +0,2% Công và Máu (dừng cộng ở Sao 50, sau đó vẫn nhận Điểm Sao).
const STAR_BONUS_CAP: int = 50
const STAR_BONUS_PERCENT: float = 0.2
## Trước bản 2.1 EXP dư ở cấp 100 vẫn để dành, tối đa chừng này Cấp Sao.
const STAR_BANK: int = 5


static func star_need(star: int) -> int:
	return 100000 + 4000 * maxi(0, star)


func stars_open() -> bool:
	return level >= MAX_LEVEL and Release.feature("star_level")


## EXP cần cho mốc kế tiếp và EXP đang có, dùng cho mọi thanh EXP (cấp thường hoặc Cấp Sao).
func bar_need() -> int:
	return star_need(star_level) if stars_open() else exp_to_next(level)


func bar_exp() -> int:
	return star_exp if stars_open() else xp


func star_bonus_percent() -> float:
	return float(mini(star_level, STAR_BONUS_CAP)) * STAR_BONUS_PERCENT if stars_open() else 0.0


func _gain_star_exp(amount: int) -> void:
	star_exp += amount
	if not stars_open():
		var bank: int = 0
		for i: int in STAR_BANK:
			bank += star_need(star_level + i)
		star_exp = mini(star_exp, bank)
		return
	while star_exp >= star_need(star_level):
		star_exp -= star_need(star_level)
		star_level += 1
		star_points += 1
		invalidate_derived()
		star_gained.emit(star_level)


func add_exp(amount: int) -> int:
	var cap: int = max_level()
	var gained_levels := 0
	var gained: int = maxi(0, amount)
	total_exp_earned += gained
	if level >= MAX_LEVEL:
		tu_vi = ProgressionSystem.target_tu_vi(total_exp_earned)
		_gain_star_exp(gained)
		changed.emit()
		return 0
	var xp_before: int = xp
	xp += gained
	while level < cap and level < realm_cap() and xp >= exp_to_next(level):
		xp -= exp_to_next(level)
		level += 1
		invalidate_derived()
		star_points += 1
		attribute_points += POINTS_PER_LEVEL
		skill_points += SKILL_POINTS_PER_LEVEL
		gained_levels += 1
		leveled_up.emit(level)
	if level >= cap and level < MAX_LEVEL:
		# Trần của bản phát hành: đầy thanh EXP thì dừng, bản sau chỉ lên ngay 1 cấp.
		var kept: int = mini(xp, maxi(exp_to_next(level), xp_before if gained_levels == 0 else 0))
		total_exp_earned -= xp - kept
		xp = kept
	if level >= realm_cap() and level < cap:
		breakthrough_ready = true
	if level >= MAX_LEVEL:
		tu_vi = ProgressionSystem.target_tu_vi(total_exp_earned)
	changed.emit()
	return gained_levels


func has_unspent_points() -> bool:
	return attribute_points > 0 or skill_points > 0


# ---------- Chỉ số gốc ----------
func add_attribute(attr: String) -> bool:
	if attribute_points <= 0 or not attributes.has(attr):
		return false
	attributes[attr] += 1
	invalidate_derived()
	attribute_points -= 1
	changed.emit()
	return true


# ---------- Kỹ năng ----------
## Kỹ năng thường (không phải tuyệt kỹ) có thể gắn vào ô KN1/KN2.
func skill_slot_options() -> Array[String]:
	var options: Array[String] = []
	for id: String in skill_ids():
		if skill_definition(id).get("kind") == "active" and not bool(skill_definition(id).get("ultimate", false)):
			options.append(id)
	return options


## Giữ tên cũ cho test/UI: các lựa chọn của ô KN2.
func skill_two_options() -> Array[String]:
	return skill_slot_options()


func equipped_skill_one() -> String:
	var options := skill_slot_options()
	if not _equipped_skill_one.is_empty() and _equipped_skill_one in options:
		return _equipped_skill_one
	return options[0] if not options.is_empty() else ""


func equipped_skill_two() -> String:
	var options := skill_slot_options()
	if not _equipped_skill_two.is_empty() and _equipped_skill_two in options and _equipped_skill_two != equipped_skill_one():
		return _equipped_skill_two
	for id: String in options:
		if id != equipped_skill_one():
			return id
	return ""


## Gắn vào ô KN1; nếu kỹ năng đang ở ô KN2 thì hai ô đổi chỗ cho nhau.
## Gắn kỹ năng lớp vào ô KN1/KN2 sẽ gỡ Chiến Kỹ đang chiếm ô đó (Chiến Kỹ được ưu tiên khi bắn chiêu,
## nên trước đây kỹ năng lớp gắn vào không bao giờ hiện ra).
func class_skill_in_slot(slot: String, id: String) -> bool:
	var current: String = equipped_skill_one() if slot == "skill_one" else equipped_skill_two()
	return id == current and equipped_martial_node(slot).is_empty()


func equip_skill_one(id: String) -> bool:
	if class_skill_in_slot("skill_one", id) or skill_level(id) <= 0 or id not in skill_slot_options():
		return false
	martial_bindings["skill_one"] = ""
	if id == equipped_skill_one():
		changed.emit()
		return true
	var previous: String = equipped_skill_one()
	if id == equipped_skill_two():
		_equipped_skill_two = previous
	_equipped_skill_one = id
	changed.emit()
	return true


func equip_skill_two(id: String) -> bool:
	if class_skill_in_slot("skill_two", id) or skill_level(id) <= 0 or id not in skill_slot_options():
		return false
	martial_bindings["skill_two"] = ""
	if id == equipped_skill_two():
		changed.emit()
		return true
	if id == equipped_skill_one():
		_equipped_skill_one = equipped_skill_two()
	_equipped_skill_two = id
	changed.emit()
	return true


func skill_level(id: String) -> int:
	# Điều kiện mở khoá trường phái có thể trỏ tới kỹ năng gốc hoặc nút trường phái khác.
	if _is_class_skill(id):
		return int(skill_levels.get(id, 0))
	return int(martial_node_levels.get(id, 0))


func can_upgrade_skill(id: String) -> bool:
	var d := skill_definition(id)
	return skill_points > 0 and skill_level(id) < SkillDB.MAX_LEVEL and level >= int(d.get("unlock_level", 1))


func upgrade_skill(id: String) -> bool:
	if not can_upgrade_skill(id):
		return false
	skill_levels[id] = skill_level(id) + 1
	skill_points -= 1
	changed.emit()
	return true


# ---------- Chỉ số phái sinh ----------
## Trang bị lưu dạng entry {"item": ItemData, "count": 1, "plus": n} — mỗi món có cấp cường hoá riêng.
const PLUS_BONUS := 0.12  # mỗi cấp +12% chỉ số dương của món đồ...
## ...cộng thêm một lượng cố định mỗi cấp (để đồ cấp thấp rèn vẫn thấy khác biệt).
const PLUS_FLAT := {"atk": 2.0, "armor": 2.0, "hp": 15.0, "mana": 8.0, "dodge": 0.5, "crit": 0.5}
const SAFE_REFINE_PLUS := 10
const MAX_PLUS := 15


static func entry_stat(entry: Dictionary, key: String) -> float:
	var item: ItemData = entry.item
	var v := float(item.stats.get(key, 0.0))
	if item.slot == "weapon" and key == "atk":
		var material: String = str(entry.get("material", item.material))
		v *= {"iron": 1.0, "copper": 1.06, "steel": 1.12, "silver": 1.18, "gold": 1.26, "obsidian": 1.3, "ice": 1.22, "moss": 1.1, "wood": 0.96}.get(material, 1.0)
	var plus := int(entry.get("plus", 0))
	if v > 0.0 and plus > 0:
		var effective_plus: float = float(mini(plus, SAFE_REFINE_PLUS)) + 1.5 * float(maxi(0, plus - SAFE_REFINE_PLUS))
		v = v * (1.0 + PLUS_BONUS * effective_plus) + float(PLUS_FLAT.get(key, 0.0)) * effective_plus
	return v


static func entry_name(entry: Dictionary) -> String:
	var plus := int(entry.get("plus", 0))
	return entry.item.item_name + (" +%d" % plus if plus > 0 else "")


func _equip_bonus(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		var entry = equipped[slot]
		if entry != null:
			total += entry_stat(entry, key)
	return total


func elemental_bonus(element: String, resistance: bool = false) -> float:
	var key: String = ("resist_" if resistance else "damage_") + element
	var total: float = _equip_bonus(key) + affix_bonus(key) * 0.01
	if not resistance and element != "" and element != "none" and Elements.valid(element):
		total += constellation_bonus("elemental_damage") * 0.01
	if inner_arts.is_empty():
		return total
	var system_key: String = str({"metal": "cương", "water": "thủy", "dark": "ảo", "fire": "hỏa", "wood": "mộc", "earth": "nhu"}.get(element, element))
	var inner_key: String = ("resist_" if resistance else "damage_") + system_key
	var derived_stats: Dictionary = derived()
	if resistance:
		total += float((derived_stats.get("inner_resistances", {}) as Dictionary).get(inner_key, 0.0)) * 0.01
	else:
		for value: Variant in (derived_stats.get("inner_resonance", {}) as Dictionary).values():
			var resonance: Dictionary = value if value is Dictionary else {}
			var bonus: Dictionary = resonance.get("bonus", {})
			total += float(bonus.get(inner_key, 0.0))
			# Cộng hưởng 2+ ấn cùng hệ: tăng sát thương nguyên tố của hệ đó.
			var system_label: String = str({"metal": "Bền", "water": "Nước", "dark": "Ảo", "fire": "Lửa", "wood": "Rừng", "earth": "Mềm"}.get(element, ""))
			if str(resonance.get("system", "")) == system_label:
				total += float(resonance.get("damage_bonus", 0.0))
	return total


func affix_bonus(id: String) -> float:
	var total: float = 0.0
	if id == "damage_water" or id == "reaction_damage":
		var tide: int = int(SetDB.counts(equipped).get("tide", 0))
		total = 12.0 if id == "damage_water" and tide >= 2 else (20.0 if id == "reaction_damage" and tide >= 4 else 0.0)
	if id == "damage_fire" and int(SetDB.counts(equipped).get("coral", 0)) >= 2:
		total = 15.0
	if id == "damage_fire" and int(SetDB.counts(equipped).get("dragonscale", 0)) >= 2:
		total += 15.0
	if id in ["damage_light", "damage_dark"] and int(SetDB.counts(equipped).get("eclipse", 0)) >= 2:
		total = 15.0
	for entry: Variant in equipped.values():
		if entry != null:
			var affixes: Dictionary = active_affixes(entry)
			total += float(affixes.get(id, 0.0))
	return total


func wading_damage_scale(in_water: bool) -> float:
	return 1.1 if in_water and int(SetDB.counts(equipped).get("coral", 0)) >= 4 else 1.0


func skill_cooldown(base: float) -> float:
	var set_scale: float = 0.9 if int(SetDB.counts(equipped).get("mire", 0)) >= 4 else 1.0
	var affix_scale: float = 1.0 - clampf(affix_bonus("cooldown_rate") * 0.01, 0.0, 0.8)
	return base * affix_scale * set_scale * (1.0 - constellation_bonus("cooldown_rate") * 0.01)


func constellation_count(id: String) -> int:
	return int(constellation_stars.get(id, 0))


func constellation_totals() -> Dictionary:
	var totals: Dictionary = {}
	for id: String in constellation_stars:
		var bonuses: Dictionary = ConstellationDB.totals(id, constellation_count(id))
		for key: String in bonuses:
			totals[key] = float(totals.get(key, 0.0)) + float(bonuses[key])
	return totals


func constellation_bonus(key: String) -> float:
	return float(constellation_totals().get(key, 0.0))


func can_unlock_star(id: String) -> bool:
	var count: int = constellation_count(id)
	return ConstellationDB.DATA.has(id) and count < ConstellationDB.STAR_COUNT and star_points >= ConstellationDB.next_cost(count)


func unlock_star(id: String, index: int) -> bool:
	var count: int = constellation_count(id)
	if index != count or not can_unlock_star(id):
		return false
	star_points -= ConstellationDB.next_cost(count)
	constellation_stars[id] = count + 1
	changed.emit()
	return true


func equipped_item(slot: String) -> ItemData:
	var entry = equipped.get(slot)
	return entry.item if entry != null else null


## Chỉ số phái sinh được nhớ trong cùng một khung hình và xoá khi có tín hiệu changed:
## mỗi đòn đánh gọi derived() vài lần (roll_damage, elemental_bonus, heal…), trên điện thoại
## một chiêu diện rộng trúng nhiều quái từng tốn vài ms mỗi khung hình.
var _derived_cache: Dictionary = {}
var _derived_frame: int = -1

func invalidate_derived() -> void:
	_derived_frame = -1

func derived() -> Dictionary:
	var frame: int = Engine.get_process_frames()
	if frame > 0 and frame == _derived_frame:
		return _derived_cache
	_derived_cache = _compute_derived()
	_derived_frame = frame
	return _derived_cache

func _compute_derived() -> Dictionary:
	var s: int = attributes["str"]
	var v: int = attributes["vit"]
	var i: int = attributes["int"]
	var a: int = attributes["agi"]
	var lv_bonus := level - 1
	var hp := 100.0 + 15.0 * v + 10.0 * lv_bonus + _equip_bonus("hp")
	var mana := 40.0 + 8.0 * i + 4.0 * lv_bonus + _equip_bonus("mana")
	var atk := 8.0 + 2.0 * s + 1.0 * lv_bonus + _equip_bonus("atk")
	var armor := 0.5 * v + _equip_bonus("armor")
	var set_counts: Dictionary = SetDB.counts(equipped)
	# Giảm dần hiệu quả: chỉ số càng cao, mỗi điểm thêm càng ít tác dụng.
	var dodge := 40.0 * a / (a + 60.0) + _equip_bonus("dodge") + float(skill_levels.get("shadow_step", 0)) * float(SkillDB.get_def("shadow_step").dodge_per_level)
	var crit := 5.0 + 30.0 * a / (a + 80.0) + _equip_bonus("crit") + float(skill_levels.get("eagle_eye", 0)) * float(SkillDB.get_def("eagle_eye").crit_per_level)
	var crit_dmg := 1.5 + float(skill_levels.get("eagle_eye", 0)) * float(SkillDB.get_def("eagle_eye").crit_dmg_per_level)
	var bonuses: Dictionary = {}
	for school_id: String in equipped_martial_arts:
		for node: Dictionary in MartialArtsDB.nodes(character_id, school_id):
			if node.get("kind") != "passive":
				continue
			var node_level: int = martial_node_level(str(node.get("id", "")))
			var values: Dictionary = node.get("bonus_per_level", {})
			for key: String in values:
				# Dữ liệu Chiến Kỹ ghi giảm sát thương theo %, chỉ số dùng tỉ lệ 0–1.
				var scale: float = 0.01 if key == "damage_reduction" else 1.0
				bonuses[key] = float(bonuses.get(key, 0.0)) + float(values[key]) * node_level * scale
	# Nội tại lớp nhân vật (tab Kỹ năng) cộng thẳng vào chỉ số.
	for skill_id: String in skill_ids():
		var skill_level: int = int(skill_levels.get(skill_id, 0))
		if skill_level <= 0:
			continue
		var skill_bonus: Dictionary = SkillDB.get_for(skill_id, character_id).get("bonus_per_level", {})
		for key: String in skill_bonus:
			bonuses[key] = float(bonuses.get(key, 0.0)) + float(skill_bonus[key]) * skill_level
	var intellect_bonus: float = float(bonuses.get("int", 0.0))
	hp += float(bonuses.get("hp", 0.0))
	mana += float(bonuses.get("mana", 0.0)) + 8.0 * intellect_bonus
	atk += float(bonuses.get("atk", 0.0))
	armor += float(bonuses.get("armor", 0.0))
	crit += float(bonuses.get("crit", 0.0))
	crit_dmg += float(bonuses.get("crit_dmg", 0.0))
	dodge += float(bonuses.get("dodge", 0.0))
	var inner_skill_power := 0.0
	var inner_resist := {}
	var inner_resonance := {}
	var inner_count: int = inner_arts.size()
	for book_id: String in inner_arts:
		for tier: int in [6, 4, 2]:
			if tier > inner_count:
				continue
			var effect: Dictionary = InnerArtsDB.milestone_effect(book_id, tier)
			if effect.is_empty():
				continue
			var stat: String = str(effect.get("stat", ""))
			if stat == "skill_power":
				inner_skill_power += float(effect.get("value", 0.0))
			elif stat.begins_with("resist_"):
				inner_resist[stat] = float(inner_resist.get(stat, 0.0)) + float(effect.get("value", 0.0))
			else:
				var amount: float = float(effect.get("value", 0.0))
				match stat:
					"hp": hp += amount
					"mana": mana += amount
					"atk": atk += amount
					"crit": crit += amount
					"crit_dmg": crit_dmg += amount
					"dodge": dodge += amount
					"mana_regen": bonuses["mana_regen"] = float(bonuses.get("mana_regen", 0.0)) + amount
					_: armor += amount
	var systems: Dictionary = {}
	for book_id: String in inner_arts:
		var book: Dictionary = InnerArtsDB.get_book(book_id)
		var system: String = str(book.get("system", ""))
		systems[system] = int(systems.get(system, 0)) + 1
	for system: String in systems:
		if int(systems[system]) >= 2:
			var resonance: Dictionary = InnerArtsDB.resonance(system, int(systems[system]))
			var resonance_bonus: Dictionary = {}
			for book_id: String in inner_arts:
				var book: Dictionary = InnerArtsDB.get_book(book_id)
				if str(book.get("system", "")) != system:
					continue
				var effect_data: Dictionary = book.get("effects", {})
				var bonus_data: Dictionary = effect_data.get("resonance", {}).get("bonus", {})
				for bonus_key: String in bonus_data:
					resonance_bonus[bonus_key] = float(resonance_bonus.get(bonus_key, 0.0)) + float(bonus_data[bonus_key])
			resonance["bonus"] = resonance_bonus
			inner_resonance[system] = resonance
	var affixes: Dictionary = {}
	for entry: Variant in equipped.values():
		if entry != null:
			var item_affixes: Dictionary = active_affixes(entry)
			for id: String in item_affixes:
				affixes[id] = float(affixes.get(id, 0.0)) + float(item_affixes[id])
	hp *= 1.0 + float(affixes.get("hp_percent", 0.0)) * 0.01
	atk *= 1.0 + float(affixes.get("atk_percent", 0.0)) * 0.01
	armor *= 1.0 + float(affixes.get("armor_percent", 0.0)) * 0.01
	crit += float(affixes.get("crit", 0.0))
	var constellation_bonus: Dictionary = constellation_totals()
	hp = (hp + float(constellation_bonus.get("hp", 0.0))) * (1.0 + float(constellation_bonus.get("hp_percent", 0.0)) * 0.01)
	atk = (atk + float(constellation_bonus.get("atk", 0.0))) * (1.0 + float(constellation_bonus.get("atk_percent", 0.0)) * 0.01)
	crit += float(constellation_bonus.get("crit", 0.0))
	armor += float(constellation_bonus.get("armor", 0.0))
	mana += float(constellation_bonus.get("mana", 0.0))
	var constellation_skill: float = float(constellation_bonus.get("skill_power", 0.0))
	var constellation_mana_regen: float = float(constellation_bonus.get("mana_regen_percent", 0.0))
	if int(set_counts.get("grove", 0)) >= 2:
		hp *= 1.10
	if int(set_counts.get("mire", 0)) >= 2:
		armor *= 1.12
	var starstone_pieces: int = int(set_counts.get("starstone", 0))
	var dragonscale_active: bool = int(set_counts.get("dragonscale", 0)) >= 4
	var eclipse_active: bool = int(set_counts.get("eclipse", 0)) >= 4
	if int(set_counts.get("dragonscale", 0)) >= 2:
		armor *= 1.10
	if dragonscale_active:
		hp *= 1.15
	if eclipse_active:
		crit += 10.0
	var awakening_multiplier: float = 1.0 + awakening_tier * AWAKENING_HP_ATK_PER_TIER * 0.01
	hp *= awakening_multiplier
	atk *= awakening_multiplier
	# Slots (Đợt B2): Cộng Hưởng Toàn Tài Khoản — +% ATK / +% HP / + Chí mạng theo mốc cấp của từng lớp.
	var account_res: Dictionary = resonance_bonus(); hp *= 1.0 + float(account_res.hp_percent) * 0.01; atk *= 1.0 + float(account_res.atk_percent) * 0.01; crit += float(account_res.crit)
	# Items (Đợt B6): Codex Stat Bonus từ Sổ Tay — +% ATK (Sổ Quái) / +% HP (Sổ Cá) / + Sức mạnh kỹ năng & Chí mạng (vùng 100%).
	var codex: Dictionary = codex_bonus(); hp *= 1.0 + float(codex.hp_percent) * 0.01; atk *= 1.0 + float(codex.atk_percent) * 0.01; crit += float(codex.crit); bonuses["skill_power"] = float(bonuses.get("skill_power", 0.0)) + float(codex.skill_power) * 0.01
	crit += awakening_tier * AWAKENING_CRIT_PER_TIER
	var star_bonus: float = 1.0 + star_bonus_percent() * 0.01
	hp *= star_bonus
	atk *= star_bonus
	var reduction := clampf(armor / (armor + 100.0) + float(bonuses.get("damage_reduction", 0.0)), 0.0, 0.8)
	return {
		"hp": roundf(hp),
		"mana": roundf(mana),
		"atk": roundf(atk),
		"damage_scale": 1.12 if dragonscale_active else 1.0,
		"armor": armor,
		"damage_reduction": reduction,
		"dodge": clampf(dodge, 0.0, DODGE_CAP),
		"crit": clampf(crit, 0.0, CRIT_CAP),
		"skill_power": (1.0 + 0.02 * (i + intellect_bonus) + float(bonuses.get("skill_power", 0.0)) + inner_skill_power + float(affixes.get("skill_power", 0.0)) * 0.01 + constellation_skill * 0.01) * (1.15 if starstone_pieces >= 4 else 1.0) * (1.12 if eclipse_active else 1.0),
		"skill_mana_scale": _skill_mana_scale(starstone_pieces),
		"skill_crit": clampf(crit + float(affixes.get("skill_crit", 0.0)), 0.0, CRIT_CAP),
		"affixes": affixes,
		"move_speed": 1.0 + float(constellation_bonus.get("move_speed", 0.0)) * 0.01,
		"damage_taken": 1.0 - float(constellation_bonus.get("damage_taken_percent", 0.0)) * 0.01,
		"healing_power": (1.0 + (float(affixes.get("healing_power", 0.0)) + float(constellation_bonus.get("healing_power", 0.0)) + (15.0 if int(set_counts.get("grove", 0)) >= 4 else 0.0)) * 0.01) * (1.0 + float(constellation_bonus.get("healing_percent", 0.0)) * 0.01),
		"set_counts": set_counts,
		"set_regen": 0.01 if int(set_counts.get("grove", 0)) >= 4 else 0.0,
		"mana_regen": (3.0 + 0.2 * (i + intellect_bonus) + float(bonuses.get("mana_regen", 0.0))) * (1.0 + constellation_mana_regen * 0.01),
		"crit_dmg": minf(3.5, crit_dmg * (1.0 + float(constellation_bonus.get("crit_dmg_percent", 0.0)) * 0.01) * (1.15 if starstone_pieces >= 2 else 1.0)),
		"inner_resistances": inner_resist,
		"inner_resonance": inner_resonance,
	}


func skill_mana_cost(base_cost: float) -> float:
	return base_cost * _skill_mana_scale(int(SetDB.counts(equipped).get("starstone", 0)))


func _skill_mana_scale(starstone_pieces: int) -> float:
	return 0.90 if starstone_pieces >= 4 else 1.0


## Sát thương một đòn của người chơi. Trả về [sát thương, có chí mạng không].
func roll_damage(multiplier: float, is_skill: bool) -> Array:
	var d := derived()
	var dmg: float = d.atk * d.damage_scale * multiplier * (d.skill_power if is_skill else 1.0)
	dmg *= randf_range(0.92, 1.08)
	var crit: bool = randf() * 100.0 < float(d.skill_crit if is_skill else d.crit)
	if crit:
		dmg *= d.crit_dmg
	return [roundf(dmg), crit]


## Sát thương người chơi nhận. Trả về -1 nếu né được.
func incoming_damage(raw: float, armor_scale: float = 1.0, roll_dodge: bool = true) -> float:
	var d := derived()
	if roll_dodge and randf() * 100.0 < d.dodge:
		return -1.0
	var armor := float(d.armor) * armor_scale
	var extra: float = float(d.damage_reduction) - float(d.armor) / (float(d.armor) + 100.0)
	return maxf(1.0, roundf(raw * (1.0 - clampf(armor / (armor + 100.0) + extra, 0.0, 0.95)) * float(d.damage_taken)))


# ---------- Túi đồ & trang bị ----------
func add_item(item: ItemData, count: int = 1) -> void:
	if item == null or count <= 0:
		return
	if item.stackable():
		for entry in inventory:
			if entry.item == item:
				entry.count += count
				changed.emit()
				return
		var entry: Dictionary = _new_item_entry(item)
		entry["count"] = count
		inventory.append(entry)
	else:
		for n in count:
			inventory.append(_new_item_entry(item))
	changed.emit()


func _new_item_entry(item: ItemData) -> Dictionary:
	var entry: Dictionary = {"item": item, "count": 1, "plus": 0, "weapon_class": item.weapon_class, "material": item.material, "weapon_element": item.weapon_element}
	if item.category == "equipment":
		_affix_sequence += 1
		var seed: int = hash("%s:%s:%d" % [character_id, item.id, _affix_sequence])
		entry["affixes"] = AffixDB.roll(item.rarity, item.slot, seed)
		# Chỉ số ẩn phải giám định mới hiện và có hiệu lực.
		entry["appraised"] = (entry["affixes"] as Dictionary).is_empty()
	return entry


# ---------- Giám định / đổi chỉ số ----------
const APPRAISE_GOLD := {"R": 20, "SR": 60, "SSR": 150, "UR": 400}
const REFORGE_GOLD := {"R": 40, "SR": 100, "SSR": 240, "UR": 600}


static func active_affixes(entry: Dictionary) -> Dictionary:
	if not bool(entry.get("appraised", true)):
		return {}
	return entry.get("affixes", {})


static func needs_appraisal(entry: Dictionary) -> bool:
	return not entry.is_empty() and not bool(entry.get("appraised", true)) and not (entry.get("affixes", {}) as Dictionary).is_empty()


func appraise_cost(entry: Dictionary) -> Dictionary:
	if count_of("appraisal_scroll") > 0:
		return {"appraisal_scroll": 1}
	return {"gold": int(APPRAISE_GOLD.get((entry["item"] as ItemData).rarity, 20))}


func appraise(entry: Dictionary) -> bool:
	if not needs_appraisal(entry) or not owns_entry(entry):
		return false
	var cost: Dictionary = appraise_cost(entry)
	if not has_cost(cost):
		return false
	_pay(cost)
	entry["appraised"] = true
	changed.emit()
	return true


func reforge_cost(entry: Dictionary) -> Dictionary:
	var base: int = int(REFORGE_GOLD.get((entry["item"] as ItemData).rarity, 40))
	# Mỗi lần đổi trên cùng món tăng 50% vàng, tối đa ×4.
	var scale: float = minf(1.0 + 0.5 * int(entry.get("reforges", 0)), 4.0)
	return {"reforge_stone": 1, "gold": roundi(base * scale)}


func can_reforge(entry: Dictionary, affix_id: String) -> bool:
	return owns_entry(entry) and bool(entry.get("appraised", true)) \
		and (entry.get("affixes", {}) as Dictionary).has(affix_id) and has_cost(reforge_cost(entry))


## Tung lại một dòng; trả {id, value} của dòng mới (chưa áp dụng) để người chơi chọn giữ hay bỏ.
func reforge_affix(entry: Dictionary, affix_id: String) -> Dictionary:
	if not can_reforge(entry, affix_id):
		return {}
	var item: ItemData = entry["item"]
	_affix_sequence += 1
	var seed: int = hash("reforge:%s:%s:%s:%d" % [character_id, item.id, affix_id, _affix_sequence])
	var result: Dictionary = AffixDB.reroll_one(item.rarity, item.slot, entry.get("affixes", {}), affix_id, seed)
	if result.is_empty():
		return {}
	_pay(reforge_cost(entry))
	entry["reforges"] = int(entry.get("reforges", 0)) + 1
	changed.emit()
	return result


## Giữ dòng mới: thay đúng vị trí dòng cũ (giữ thứ tự hiển thị).
func apply_reforge(entry: Dictionary, old_id: String, result: Dictionary) -> void:
	var affixes: Dictionary = entry.get("affixes", {})
	if not affixes.has(old_id) or result.is_empty():
		return
	var rebuilt: Dictionary = {}
	for id: String in affixes:
		if id == old_id:
			rebuilt[str(result["id"])] = int(result["value"])
		else:
			rebuilt[id] = affixes[id]
	entry["affixes"] = rebuilt
	changed.emit()


func quick_item(slot: String) -> ItemData:
	return ItemDB.get_item(str(quick_items.get(slot, "")))


static func can_assign_quick_item(slot: String, item: ItemData) -> bool:
	return item != null and item.category == "consumable" and QUICK_ITEM_EFFECTS.has(slot) and float(item.effect.get(QUICK_ITEM_EFFECTS[slot], 0.0)) > 0.0


func assign_quick_item(slot: String, item: ItemData) -> bool:
	if not can_assign_quick_item(slot, item) or count_of(item.id) <= 0:
		return false
	quick_items[slot] = item.id
	changed.emit()
	return true


func consume_quick_item(slot: String) -> ItemData:
	var item: ItemData = quick_item(slot)
	if not can_assign_quick_item(slot, item) or not consume(item.id, 1):
		return null
	return item


func combine_fragment(target_id: String) -> bool:
	var count: int = FragmentDB.required(target_id)
	return count > 0 and craft_item(ItemDB.get_item(target_id), {"frag_" + target_id: count})


func exchange_fragment(fragment_id: String, rng: RandomNumberGenerator = null) -> ItemData:
	var cost: Dictionary = {fragment_id: FragmentDB.EXCHANGE_COST}
	if not has_cost(cost):
		return null
	var options: Array[ItemData] = FragmentDB.exchange_options(ItemDB.get_item(fragment_id))
	if options.is_empty():
		return null
	var index: int = rng.randi_range(0, options.size() - 1) if rng != null else randi_range(0, options.size() - 1)
	var result: ItemData = options[index]
	return result if craft_item(result, cost) else null


func has_ready_fragment() -> bool:
	for entry: Dictionary in inventory:
		var item: ItemData = entry.item
		if item.category == "fragment" and int(entry.count) >= FragmentDB.required(item.id.trim_prefix("frag_")):
			return true
	return false


func count_of(item_id: String) -> int:
	for entry in inventory:
		if entry.item.id == item_id:
			return int(entry.count)
	return 0


## Trừ nguyên liệu theo id. Trả false (không trừ gì) nếu thiếu.
func consume(item_id: String, count: int) -> bool:
	for entry in inventory:
		if entry.item.id == item_id and int(entry.count) >= count:
			remove_entry(entry, count)
			return true
	return false


func inventory_index(entry: Dictionary) -> int:
	for i in inventory.size():
		if is_same(inventory[i], entry):
			return i
	return -1


func remove_entry(entry: Dictionary, count: int = 1) -> void:
	entry.count -= count
	if entry.count <= 0:
		var idx: int = inventory_index(entry)
		if idx >= 0:
			inventory.remove_at(idx)
		else:
			inventory.erase(entry)
	changed.emit()


## Ô trang bị đích cho một món (phụ kiện vào ô trống trước).
func target_slot(item: ItemData) -> String:
	if item.slot == "ring":
		return "ring"
	if item.slot == "accessory":
		if equipped.accessory_1 == null:
			return "accessory_1"
		if equipped.accessory_2 == null:
			return "accessory_2"
		return "accessory_1"
	return item.slot


## Mặc thẳng một món mới (dùng cho đồ khởi đầu).
func equip_new(item: ItemData) -> void:
	var entry: Dictionary = _new_item_entry(item)
	# Đồ khởi đầu đã được giám định sẵn.
	entry["appraised"] = true
	equipped[target_slot(item)] = entry
	invalidate_derived()
	changed.emit()


func equip(entry: Dictionary) -> String:
	var item: ItemData = entry.item
	if item.category != "equipment":
		return ""
	var idx: int = inventory_index(entry)
	if idx < 0:
		return ""
	if item.slot == "weapon" and not can_equip_weapon(entry):
		return ""
	var slot := target_slot(item)
	var old = equipped.get(slot)
	inventory.remove_at(idx)
	equipped[slot] = entry
	invalidate_derived()
	if old != null and not is_same(old, entry):
		inventory.append(old)
	changed.emit()
	return slot


func unequip(slot: String) -> void:
	var old = equipped.get(slot)
	if old == null:
		return
	equipped[slot] = null
	invalidate_derived()
	inventory.append(old)
	changed.emit()


## So sánh chỉ số nếu mặc món này (cho panel chi tiết). Trả về {key: chênh lệch}.
func compare(entry: Dictionary) -> Dictionary:
	var before := derived()
	var slot := target_slot(entry.item)
	var old = equipped.get(slot)
	equipped[slot] = entry
	invalidate_derived()
	invalidate_derived()
	var after := derived()
	equipped[slot] = old
	invalidate_derived()
	var diff := {}
	for k in ["hp", "mana", "atk", "armor", "dodge", "crit"]:
		var delta: float = after[k] - before[k]
		if absf(delta) > 0.01:
			diff[k] = delta
	return diff


# ---------- Lò rèn ----------
## Chi phí rèn từ +plus lên +plus+1: {"gold": n, "ore_x": n, ...}
static func upgrade_cost(entry: Dictionary) -> Dictionary:
	var plus := int(entry.get("plus", 0))
	var rarity_mult: int = {"R": 1, "SR": 2, "SSR": 3, "UR": 4}.get(entry.item.rarity, 1)
	var cost := {"gold": 40 * (plus + 1) * rarity_mult}
	match plus:
		0, 1:
			cost["ore_iron"] = 2 + plus
		2:
			cost["ore_iron"] = 3
			cost["ore_copper"] = 2
		3:
			cost["ore_copper"] = 3
			cost["ore_silver"] = 2
		4:
			cost["ore_silver"] = 3
			cost["ore_gold"] = 1
		5, 6, 7, 8, 9:
			cost["ore_silver"] = 3
			cost["ore_gold"] = 2 + floori(float(plus - 5) / 3.0)
		_:
			cost["ore_silver"] = 3
			cost["ore_gold"] = 3
			cost["aether_shard"] = 1 + floori(float(plus - 10) / 3.0)
	return cost


static func refine_base_rate(plus: int) -> float:
	if plus >= MAX_PLUS:
		return 0.0
	return 1.0 if plus < SAFE_REFINE_PLUS else float(17 - plus) / 10.0


func refine_rate(entry: Dictionary) -> float:
	var plus: int = int(entry.get("plus", 0))
	if plus >= MAX_PLUS:
		return 0.0
	return minf(1.0, refine_base_rate(plus) + 0.1 * float(entry.get("refine_fails", 0)))


func set_refine_seed(seed: int) -> void:
	_refine_rng.seed = seed


func can_upgrade(entry: Dictionary) -> bool:
	if not owns_entry(entry) or entry.item.category != "equipment" or int(entry.get("plus", 0)) >= MAX_PLUS:
		return false
	return has_cost(upgrade_cost(entry))


func upgrade(entry: Dictionary) -> bool:
	if not can_upgrade(entry):
		return false
	_pay(upgrade_cost(entry))
	var plus: int = int(entry.get("plus", 0))
	var rate: float = refine_rate(entry)
	if rate < 1.0 and _refine_rng.randf() >= rate:
		entry["refine_fails"] = int(entry.get("refine_fails", 0)) + 1
		changed.emit()
		return false
	entry.plus = plus + 1
	entry["refine_fails"] = 0
	changed.emit()
	return true


static func next_weapon_tier(entry: Dictionary) -> ItemData:
	if entry.is_empty():
		return null
	var item: ItemData = entry["item"]
	if item.slot != "weapon":
		return null
	var tier: int = WeaponForge.tier_for_recipe(WeaponForge.recipe(item.recipe_id))
	if tier == 0 or tier == 7:
		return null
	var prefix: String = item.recipe_id.trim_suffix("%02d" % tier)
	return ItemDB.get_item(prefix + "%02d" % (tier + 1))


static func weapon_tier_cost(entry: Dictionary) -> Dictionary:
	if next_weapon_tier(entry) == null:
		return {}
	var item: ItemData = entry["item"]
	var tier: int = WeaponForge.tier_for_recipe(WeaponForge.recipe(item.recipe_id))
	var ore: String = "ore_iron" if tier <= 2 else ("ore_copper" if tier <= 4 else "ore_silver")
	var cost: Dictionary = {"gold": 35 * tier, ore: tier + 1}
	if tier >= 5:
		cost["ore_gold"] = tier - 4
	return cost


func upgrade_weapon_tier(entry: Dictionary) -> bool:
	var next: ItemData = next_weapon_tier(entry)
	if next == null or not owns_entry(entry):
		return false
	var cost: Dictionary = weapon_tier_cost(entry)
	if not has_cost(cost):
		return false
	_pay(cost)
	var previous: ItemData = entry["item"]
	var element: String = str(entry.get("weapon_element", previous.weapon_element))
	var material: String = str(entry.get("material", previous.material))
	entry["item"] = next
	entry["weapon_class"] = next.weapon_class
	entry["weapon_element"] = next.weapon_element if element in ["", "none"] else element
	entry["material"] = next.material if material == previous.material else material
	changed.emit()
	return true


func combine_shards(element: String) -> bool:
	if not element in FoodTreasure.GEM_ELEMENTS:
		return false
	var cost: Dictionary = {"shard_" + element: 5}
	if not has_cost(cost):
		return false
	_pay(cost)
	add_item(ItemDB.get_item("gem_" + element))
	return true


func cook(id: String) -> bool:
	var recipes: Dictionary = FoodTreasure.data()["cooking"]
	return recipes.has(id) and craft_item(ItemDB.get_item(id), recipes[id])

func alchemy_unlocked(recipe: Dictionary) -> bool:
	var book: String = str(recipe.get("unlock", ""))
	return book.is_empty() or known_recipes.has(book)


func brew_cost(recipe: Dictionary, count: int) -> Dictionary:
	var total: Dictionary = {"gold": int(recipe.get("gold", 0)) * count}
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for key: String in ingredients:
		total[key] = int(ingredients[key]) * count
	return total


func brew(id: String, count: int = 1) -> bool:
	var recipes: Dictionary = FoodTreasure.data().get("alchemy", {})
	var recipe: Dictionary = recipes.get(id, {})
	if count not in [1, 5] or recipe.is_empty() or not alchemy_unlocked(recipe):
		return false
	return craft_item(ItemDB.get_item(id), brew_cost(recipe, count), count)


func learn_recipe(book_id: String) -> bool:
	if book_id not in ["book_alchemy_1", "book_alchemy_2"] or known_recipes.has(book_id):
		return false
	if count_of(book_id) < 1:
		return false
	known_recipes.append(book_id)
	consume(book_id, 1)
	return true


func record_fishing_catch(item_id: String) -> void:
	var item: ItemData = ItemDB.get_item(item_id)
	if item == null:
		return
	fishing_catches[item_id] = int(fishing_catches.get(item_id, 0)) + 1
	add_item(item)
	if randf() < 0.1:
		add_item(ItemDB.get_item("scale_glimmer"))


const MATERIAL_COSTS: Dictionary = {
	"iron": {"gold": 50, "ore_iron": 2},
	"copper": {"gold": 90, "ore_copper": 3}, "steel": {"gold": 130, "ore_iron": 4, "ore_copper": 2},
	"silver": {"gold": 220, "ore_silver": 3}, "gold": {"gold": 360, "ore_gold": 2, "ore_silver": 2},
	"obsidian": {"gold": 420, "ore_gold": 2, "ore_silver": 4}, "ice": {"gold": 300, "ore_silver": 4}, "moss": {"gold": 180, "ore_copper": 3}, "wood": {"gold": 70, "ore_copper": 2}
}

func has_cost(cost: Dictionary) -> bool:
	for key: String in cost:
		if (gold if key == "gold" else count_of(key)) < int(cost[key]):
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for key: String in cost:
		var count: int = int(cost[key])
		if key == "gold":
			gold -= count
		else:
			for entry: Dictionary in inventory:
				if entry.item.id == key:
					entry.count -= count
					if entry.count <= 0:
						inventory.erase(entry)
					break


func owns_entry(entry: Dictionary) -> bool:
	for owned: Variant in equipped.values() + inventory:
		if is_same(owned, entry):
			return true
	return false


func add_weapon_drop(item: ItemData, material: String, element: String) -> void:
	var entry: Dictionary = _new_item_entry(item)
	entry["material"] = material
	entry["weapon_element"] = element
	inventory.append(entry)
	changed.emit()


func craft_weapon(item: ItemData, cost: Dictionary) -> bool:
	return item != null and item.slot == "weapon" and craft_item(item, cost)


func craft_item(item: ItemData, cost: Dictionary, count: int = 1) -> bool:
	if item == null or count <= 0 or not has_cost(cost):
		return false
	_pay(cost)
	add_item(item, count)
	return true


func change_weapon_material(entry: Dictionary, material: String) -> bool:
	if entry.is_empty() or entry.item.slot != "weapon" or not MATERIAL_COSTS.has(material):
		return false
	if str(entry.get("material", entry.item.material)) == material:
		return false
	var cost: Dictionary = MATERIAL_COSTS[material]
	if not owns_entry(entry) or not has_cost(cost):
		return false
	_pay(cost)
	entry["material"] = material
	changed.emit()
	return true

func imbue_weapon_element(entry: Dictionary, element: String) -> bool:
	if entry.is_empty() or entry.item.slot != "weapon" or not Elements.valid(element) or element == "none":
		return false
	var gem_id: String = "gem_" + element
	if not owns_entry(entry) or count_of(gem_id) < 1 or str(entry.get("weapon_element", entry.item.weapon_element)) == element:
		return false
	_pay({gem_id: 1})
	entry["weapon_element"] = element
	changed.emit()
	return true


# ---------- Cửa hàng ----------
const SELL_PRICE := {"R": 15, "SR": 45, "SSR": 120, "UR": 230}
const MATERIAL_PRICE := {"ore_iron": 4, "ore_copper": 7, "ore_silver": 18, "ore_gold": 45}


static func sell_price(entry: Dictionary) -> int:
	var item: ItemData = entry.item
	if MATERIAL_PRICE.has(item.id):
		return MATERIAL_PRICE[item.id]
	if item.category == "fragment":
		return int({"R": 8, "SR": 15, "SSR": 30, "UR": 60}.get(item.rarity, 8))
	if item.category == "key":
		return 0
	if item.category == "consumable":
		var food_stock: Dictionary = FoodTreasure.data()["food_stock"]
		return mini(8, int(food_stock.get(item.id, 16)) / 2)
	return int(SELL_PRICE.get(item.rarity, 10) * (1.0 + 0.5 * int(entry.get("plus", 0))))


func sell(entry: Dictionary) -> void:
	if not owns_entry(entry) or sell_price(entry) <= 0:
		return
	gold += sell_price(entry)
	remove_entry(entry, 1)


func buy(item: ItemData, price: int) -> bool:
	if item == null or price < 0 or gold < price:
		return false
	gold -= price
	add_item(item)
	return true


# ---------- Lưu / tải ----------
static func _save_entry(entry: Dictionary) -> Dictionary:
	var item: ItemData = entry["item"]
	var affixes: Dictionary = entry.get("affixes", {})
	return {
		"id": item.id, "count": entry.get("count", 1), "plus": entry.get("plus", 0), "refine_fails": entry.get("refine_fails", 0),
		"weapon_class": entry.get("weapon_class", item.weapon_class),
		"material": entry.get("material", item.material),
		"weapon_element": entry.get("weapon_element", item.weapon_element),
		"affixes": affixes.duplicate(),
		"appraised": bool(entry.get("appraised", true)),
		"reforges": int(entry.get("reforges", 0)),
	}


static func _load_entry(saved: Dictionary) -> Dictionary:
	var item: ItemData = ItemDB.get_item(str(saved.get("id", "")))
	if item == null:
		return {}
	var affixes: Variant = saved.get("affixes", {})
	return {
		"item": item, "count": int(saved.get("count", 1)), "plus": int(saved.get("plus", 0)), "refine_fails": int(saved.get("refine_fails", 0)),
		"weapon_class": str(saved.get("weapon_class", item.weapon_class)),
		"material": str(saved.get("material", item.material)),
		"weapon_element": str(saved.get("weapon_element", item.weapon_element)),
		"affixes": affixes.duplicate() if affixes is Dictionary else {},
		# Save cũ chưa có trường này: coi như đã giám định để không mất chỉ số đang dùng.
		"appraised": bool(saved.get("appraised", true)),
		"reforges": int(saved.get("reforges", 0)),
	}


func to_dict() -> Dictionary:
	var inv: Array[Dictionary] = []
	for entry: Dictionary in inventory:
		inv.append(_save_entry(entry))
	var eq: Dictionary = {}
	for slot: String in equipped:
		var entry: Variant = equipped[slot]
		eq[slot] = _save_entry(entry) if entry != null else null
	return {"character_id": character_id, "player_name": player_name, "weapon_element": weapon_element, "level": level, "xp": xp, "awakening_tier": awakening_tier, "attributes": attributes, "attribute_points": attribute_points,
		"skill_points": skill_points, "skill_levels": skill_levels, "skill_two": _equipped_skill_two, "skill_one": _equipped_skill_one, "equipped": eq, "inventory": inv, "gold": gold,
		"realm_index": realm_index, "breakthrough_ready": breakthrough_ready, "tu_vi": tu_vi, "star_level": star_level, "star_exp": star_exp, "total_exp_earned": total_exp_earned,
		"breakthrough_trial_active": breakthrough_trial_active, "breakthrough_trial": breakthrough_trial,
		"martial_mastery": martial_mastery, "equipped_martial_arts": equipped_martial_arts, "inner_art_slots": inner_art_slots,
		"martial_node_levels": martial_node_levels,
		"martial_bindings": martial_bindings,
		"inner_arts": inner_arts, "mystic_skills": mystic_skills, "quick_items": quick_items.duplicate(),
		"affix_sequence": _affix_sequence, "stars": constellation_stars.duplicate(), "star_points": star_points,
		"known_recipes": known_recipes.duplicate(), "fishing_catches": fishing_catches.duplicate(),
		"bestiary_kills": bestiary_kills.duplicate(), "achievements_done": achievements_done.duplicate(),
		"reputation": reputation.duplicate(), "contracts": contracts.duplicate(true),
		"contracts_done": contracts_done.duplicate(), "reputation_tiers_claimed": reputation_tiers_claimed.duplicate(),
		"tutorial_stage": tutorial_stage, "ftue_flags": ftue_flags.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	invalidate_derived()
	configure_character(str(d.get("character_id", "rogue")))
	player_name = str(d.get("player_name", "")).strip_edges().left(16)
	_affix_sequence = maxi(0, int(d.get("affix_sequence", 0)))
	quick_items = DEFAULT_QUICK_ITEMS.duplicate()
	var saved_recipes: Variant = d.get("known_recipes", [])
	if saved_recipes is Array:
		for recipe: Variant in saved_recipes:
			if str(recipe) in ["book_alchemy_1", "book_alchemy_2"]:
				known_recipes.append(str(recipe))
	var saved_catches: Variant = d.get("fishing_catches", {})
	if saved_catches is Dictionary:
		fishing_catches = saved_catches.duplicate()
	var saved_quick: Variant = d.get("quick_items", {})
	if saved_quick is Dictionary:
		for slot: String in quick_items:
			var quick_id: String = str(saved_quick.get(slot, quick_items[slot]))
			if can_assign_quick_item(slot, ItemDB.get_item(quick_id)):
				quick_items[slot] = quick_id
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	awakening_tier = clampi(int(d.get("awakening_tier", 0)), 0, MAX_AWAKENING_TIER)
	var legacy_realm: int = ProgressionSystem.realm_index_for_level(level)
	realm_index = clampi(int(d.get("realm_index", legacy_realm)), 0, ProgressionSystem.REALM_CAPS.size() - 1)
	if level >= ProgressionSystem.cap_for_realm(realm_index) and level > 1:
		realm_index = legacy_realm
	var legacy_star_points: int = (level - 1) + 3 * realm_index if not d.has("stars") else 0
	star_points = maxi(0, int(d.get("star_points", legacy_star_points)))
	var saved_stars: Variant = d.get("stars", {})
	if saved_stars is Dictionary:
		for id: String in ConstellationDB.IDS:
			var unlocked: int = clampi(int(saved_stars.get(id, 0)), 0, ConstellationDB.STAR_COUNT)
			if unlocked > 0:
				constellation_stars[id] = unlocked
	breakthrough_ready = bool(d.get("breakthrough_ready", level >= realm_cap() and level < max_level()))
	breakthrough_trial_active = bool(d.get("breakthrough_trial_active", false))
	var saved_trial: Variant = d.get("breakthrough_trial", {})
	breakthrough_trial = saved_trial.duplicate(true) if saved_trial is Dictionary else {}
	tu_vi = maxi(0, int(d.get("tu_vi", 0)))
	star_level = maxi(0, int(d.get("star_level", 0)))
	star_exp = maxi(0, int(d.get("star_exp", 0)))
	total_exp_earned = maxi(0, int(d.get("total_exp_earned", 0)))
	var saved_mastery: Variant = d.get("martial_mastery", {})
	martial_mastery = saved_mastery.duplicate() if saved_mastery is Dictionary else {}
	var saved_nodes: Variant = d.get("martial_node_levels", {})
	martial_node_levels = saved_nodes.duplicate() if saved_nodes is Dictionary else {}
	var saved_loadout: Variant = d.get("equipped_martial_arts", [])
	if saved_loadout is Array:
		for art: Variant in saved_loadout:
			if equipped_martial_arts.size() < 2 and art is String and art not in equipped_martial_arts and not MartialArtsDB.school(character_id, art).is_empty():
				equipped_martial_arts.append(art)
	var saved_bindings: Variant = d.get("martial_bindings", {})
	if saved_bindings is Dictionary:
		for slot: String in martial_bindings:
			var id: String = str(saved_bindings.get(slot, ""))
			var school_id: String = martial_node_school(id)
			if id.is_empty() or school_id not in equipped_martial_arts or martial_node_level(id) <= 0:
				continue
			var kind: String = str(MartialArtsDB.node(character_id, school_id, id).get("kind", ""))
			if kind in ["active", "variant", "ultimate"] and (slot == "ultimate") == (kind == "ultimate"):
				martial_bindings[slot] = id
	inner_art_slots = clampi(int(d.get("inner_art_slots", 4)), 4, 6)
	var saved_inner: Variant = d.get("inner_arts", [])
	if saved_inner is Array:
		for book: Variant in saved_inner:
			if book is String and can_equip_inner_art(book):
				inner_arts.append(book)
	for key: String in ["bestiary_kills", "reputation", "contracts_done", "reputation_tiers_claimed"]:
		var saved_map: Variant = d.get(key, {})
		var target: Dictionary = {}
		if saved_map is Dictionary:
			for entry: String in saved_map:
				target[entry] = int(saved_map[entry])
		set(key, target)
	var saved_contracts: Variant = d.get("contracts", {})
	contracts = (saved_contracts as Dictionary).duplicate(true) if saved_contracts is Dictionary else {}
	achievements_done.clear()
	var saved_achievements: Variant = d.get("achievements_done", [])
	if saved_achievements is Array:
		for id: Variant in saved_achievements:
			achievements_done.append(str(id))
	var saved_mystic: Variant = d.get("mystic_skills", {})
	if saved_mystic is Dictionary:
		for key: String in saved_mystic:
			if mystic_skills.has(key):
				mystic_skills[key] = bool(saved_mystic[key])
	var saved_element := str(d.get("weapon_element", ""))
	weapon_element = saved_element if Elements.valid(saved_element) else ""
	xp = int(d.get("xp", 0))
	for k in d.get("attributes", {}):
		attributes[k] = int(d.attributes[k])
	attribute_points = int(d.get("attribute_points", 0))
	skill_points = int(d.get("skill_points", maxi(0, level - 1)))
	for k in d.get("skill_levels", {}):
		skill_levels[k] = int(d.skill_levels[k])
	_merge_legacy_martial_levels()
	var saved_one := str(d.get("skill_one", ""))
	if skill_level(saved_one) > 0 and saved_one in skill_slot_options():
		_equipped_skill_one = saved_one
	var saved_skill := str(d.get("skill_two", ""))
	if skill_level(saved_skill) > 0 and saved_skill in skill_two_options():
		_equipped_skill_two = saved_skill
	gold = int(d.get("gold", 0))
	inventory.clear()
	for saved: Dictionary in d.get("inventory", []):
		var entry: Dictionary = _load_entry(saved)
		if not entry.is_empty():
			inventory.append(entry)
	var saved_equipment: Dictionary = d.get("equipped", {})
	for slot: String in equipped:
		var saved: Variant = saved_equipment.get(slot)
		var entry: Dictionary = _load_entry(saved) if saved is Dictionary else {}
		equipped[slot] = entry if not entry.is_empty() else null
		invalidate_derived()
	_load_ftue(d)
	changed.emit()


# ---------- FTUE (Đợt A) ----------
func _load_ftue(d: Dictionary) -> void:
	tutorial_stage = clampi(int(d.get("tutorial_stage", 99)), 0, 99)
	var saved_flags: Variant = d.get("ftue_flags", null)
	ftue_flags = (saved_flags as Dictionary).duplicate(true) if saved_flags is Dictionary else {}
	if not d.has("ftue_flags"):
		# Save cũ: coi mọi thành tựu đã đạt là đã xem (không bật chấm đỏ hàng loạt).
		ftue_flags["ach_seen"] = achievements_done.size()

func ftue_flag(key: String) -> bool:
	return bool(ftue_flags.get(key, false))

## Lần tinh luyện đầu tiên ở Lò Rèn Hagan miễn phí (luôn +1 vì dưới mốc an toàn).
func free_upgrade_available(entry: Dictionary) -> bool:
	if ftue_flag("free_forge_used") or entry.is_empty() or not owns_entry(entry):
		return false
	return entry.item.category == "equipment" and int(entry.get("plus", 0)) < SAFE_REFINE_PLUS

func upgrade_free(entry: Dictionary) -> bool:
	if not free_upgrade_available(entry):
		return false
	entry.plus = int(entry.get("plus", 0)) + 1
	entry["refine_fails"] = 0
	ftue_flags["free_forge_used"] = true
	invalidate_derived()
	changed.emit()
	return true


# =====================================================================
# Sổ Tay Quái Vật
# =====================================================================
const BESTIARY_TIERS: Array[int] = [10, 50, 150]
const BESTIARY_BOSS_TIERS: Array[int] = [1, 3, 10]
## Thưởng sát thương lên loài đó ở mỗi bậc (không cộng dồn: lấy theo bậc cao nhất).
const BESTIARY_DAMAGE: Array[float] = [0.02, 0.05, 0.08]


static func bestiary_species(archetype: String) -> String:
	var definition: Dictionary = EnemyDB.get_def(archetype)
	var base: String = str(definition.get("variant_of", ""))
	return base if not base.is_empty() else archetype


static func bestiary_thresholds(species: String) -> Array[int]:
	var definition: Dictionary = EnemyDB.get_def(species)
	var boss: bool = str(definition.get("rank", "normal")) == "boss" or str(definition.get("role", "")) == "boss"
	return BESTIARY_BOSS_TIERS if boss else BESTIARY_TIERS


func bestiary_tier(species: String) -> int:
	var kills: int = int(bestiary_kills.get(species, 0))
	var tier: int = 0
	for need: int in bestiary_thresholds(species):
		if kills >= need:
			tier += 1
	return tier


## Ghi một lần hạ; trả về bậc mới vừa đạt (0 nếu không lên bậc). Bậc 3 thưởng 1 điểm Chòm Sao.
func record_bestiary_kill(archetype: String) -> int:
	if archetype.is_empty() or not EnemyDB.ids().has(archetype):
		return 0
	var species: String = bestiary_species(archetype)
	var before: int = bestiary_tier(species)
	bestiary_kills[species] = int(bestiary_kills.get(species, 0)) + 1
	var after: int = bestiary_tier(species)
	if after > before and after == BESTIARY_TIERS.size():
		star_points += 1
	return after if after > before else 0


func bestiary_damage(archetype: String) -> float:
	var tier: int = bestiary_tier(bestiary_species(archetype))
	return BESTIARY_DAMAGE[tier - 1] if tier > 0 else 0.0


## Tên hiện trên HUD: tên người chơi đặt, hoặc tên lớp nhân vật nếu chưa đặt.
func display_name() -> String:
	return player_name if not player_name.is_empty() else str(character_def().get("name", "Lữ Khách"))


# ---------- Slots (Đợt B2): Cộng Hưởng Toàn Tài Khoản ----------
## Mỗi lớp trong tài khoản đạt Cấp 30 / 60 / 100 cộng vĩnh viễn +3% ATK / +3% HP / +2% Chí mạng cho MỌI nhân vật
## (tối đa 5 lớp = +15% ATK, +15% HP, +10% Chí mạng). Đọc bảng cấp đã ghi trong account_save.json (cập nhật mỗi lần
## lưu khay, kể cả nhân vật đang chơi vừa lên cấp → có hiệu lực sau lần tự lưu kế tiếp). Tắt lưu / test cũ dùng đường dẫn
## tùy chỉnh → bảng rỗng → không cộng gì (chỉ số y như trước Đợt B2).
## Trả {"atk_percent", "hp_percent", "crit", "classes"} — xem SaveSystem.resonance_totals.
func resonance_bonus() -> Dictionary:
	return SaveSystem.resonance_totals(SaveSystem.resonance_levels())


# ---------- Items (Đợt B6): Codex Stat Bonus ----------
## Sổ Quái: mỗi 10 loài đạt mốc săn đầu +1% ATK · Sổ Cá: mỗi 5 loài +2% HP tối đa ·
## mỗi vùng xong 100% Tinh Thể Aether + Rương Bí Thuật: +1% Sức mạnh kỹ năng & +1% Chí mạng.
## Số vùng hoàn tất do prototype_main đẩy vào (_items_sync_codex) từ crystals_found/mystic_caches đã lưu,
## nên không có field save mới — save cũ load bình thường.
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")
var codex_regions_complete: int = 0

## Trả {"atk_percent", "hp_percent", "skill_power", "crit", "bestiary_species", "fish_species", "regions_complete"}.
func codex_bonus() -> Dictionary:
	return ItemsItemization.codex_bonus_for(self)
