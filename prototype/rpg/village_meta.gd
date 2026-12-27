extends RefCounted
## Nâng Cấp Làng Lam Vụ (Đợt C1): 4 công trình cấp 1 → 5 (Lò Rèn Hagan, Vườn Dược Thảo, Ngọn Đèn Hải Đăng,
## Bến Thuyền Thám Hiểm). Số liệu ở res://data/world/village_upgrades.json.
## Không class_name: preload("res://prototype/rpg/village_meta.gd").
##
## Lưu trữ:
##   - Cấp công trình + mốc Vườn: save KHAY (khóa "village", to_save/restore; save cũ thiếu khóa → cấp 1 hết).
##   - Thám hiểm: TÀI KHOẢN (SaveSystem.account_get/account_set, khóa ACCOUNT_KEY):
##       {"trips": [{slot, class, name, level, start, hours, mult, seed}], "pending_exp": {"<slot>": {exp, class, name}}}
##     Không bao giờ ghi vào file khay khác: EXP của nhân vật phụ nằm chờ trong "pending_exp" và được cộng khi khay
##     đó được tải (apply_pending_exp, gọi từ prototype_main._village_load). Khay đã bị xoá rồi tạo nhân vật khác
##     (lớp/tên không khớp) → bỏ phần EXP chờ đó.
##   - Vật phẩm + vàng thám hiểm: vào túi NHÂN VẬT ĐANG CHƠI (người bấm Nhận) — luôn có chỗ, muốn chuyển thì dùng
##     Rương Chung.
##   - Nhân vật đang thám hiểm vẫn chọn chơi được (thẻ khay ghi "Đang thám hiểm"); chuyến đi vẫn tiếp tục.
##     Chỉ không cử được nhân vật ĐANG CHƠI.
## Đèn Hải Đăng: daily_systems (dùng chung tài khoản) nhận lantern_cap_bonus_hours = max(hiện có, của làng này) —
## trần không bao giờ tụt khi đổi sang nhân vật có đèn thấp hơn; tỉ lệ Trang Sách Cổ thêm (lantern_page_bonus)
## theo nhân vật đang chơi, chỉ trong bộ nhớ.
## Thời gian: unix giây; đồng hồ tua ngược → kẹp (không âm, không thưởng thêm).

const DATA_PATH := "res://data/world/village_upgrades.json"
const Release := preload("res://prototype/rpg/release_gate.gd")
const BUILDINGS: Array[String] = ["forge", "garden", "lighthouse", "dock"]
const ACCOUNT_KEY := "village_expeditions"
const SAVE_VERSION := 1
const DailySystemsScript := preload("res://prototype/rpg/daily_systems.gd")

## Làng của nhân vật đang chơi (prototype_main gán khi tải). Lò rèn (shop_menu) đọc hiệu ứng qua đây.
static var active: RefCounted
static var _data_cache: Dictionary = {}

## Đặt >= 0 để cố định "bây giờ" (test).
var now_unix_override: int = -1
var levels: Dictionary = {"forge": 1, "garden": 1, "lighthouse": 1, "dock": 1}
var garden_last_unix: int = 0


# ---------- Dữ liệu ----------

static func data() -> Dictionary:
	if _data_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
		_data_cache = parsed if parsed is Dictionary else {"max_level": 5, "buildings": []}
	return _data_cache


static func max_level() -> int:
	return int(data().get("max_level", 5))


static func building_def(id: String) -> Dictionary:
	for b: Variant in data().get("buildings", []):
		if b is Dictionary and str((b as Dictionary).get("id", "")) == id:
			return b
	return {}


static func building_name(id: String) -> String:
	return str(building_def(id).get("name", id))


static func level_def(id: String, lv: int) -> Dictionary:
	for entry: Variant in building_def(id).get("levels", []):
		if entry is Dictionary and int((entry as Dictionary).get("level", 0)) == lv:
			return entry
	return {}


func now_unix(now: int = -1) -> int:
	if now >= 0:
		return now
	if now_unix_override >= 0:
		return now_unix_override
	return int(Time.get_unix_time_from_system())


func level_of(id: String) -> int:
	return clampi(int(levels.get(id, 1)), 1, max_level())


func effects(id: String, lv: int = -1) -> Dictionary:
	return level_def(id, level_of(id) if lv < 0 else lv).get("effects", {})


func is_max(id: String) -> bool:
	return level_of(id) >= max_level()


## Chi phí lên cấp kế tiếp ({} khi đã tối đa).
func next_cost(id: String) -> Dictionary:
	if is_max(id):
		return {}
	return level_def(id, level_of(id) + 1).get("cost", {})


func next_min_level(id: String) -> int:
	if is_max(id):
		return 0
	return int(level_def(id, level_of(id) + 1).get("min_level", 1))


## "" nếu nâng được, ngược lại lý do (tiếng Việt, đã qua Loc.t).
func upgrade_block_reason(id: String, stats: CharacterStats) -> String:
	if not id in BUILDINGS:
		return Loc.t("Công trình không tồn tại")
	if is_max(id):
		return Loc.t("Đã đạt cấp tối đa")
	if stats == null:
		return Loc.t("Chưa có nhân vật")
	var need: int = next_min_level(id)
	if stats.level < need:
		return Loc.t("Cần nhân vật Cấp %d") % need
	if not stats.has_cost(next_cost(id)):
		return Loc.t("Thiếu nguyên liệu")
	return ""


func can_upgrade(id: String, stats: CharacterStats) -> bool:
	return upgrade_block_reason(id, stats).is_empty()


## Trả chi phí và lên 1 cấp. Vườn: chốt sản lượng đang tích theo cấp cũ không cần (tốc độ mới áp từ giờ).
func upgrade(id: String, stats: CharacterStats, now: int = -1) -> bool:
	if not can_upgrade(id, stats):
		return false
	var cost: Dictionary = next_cost(id)
	if id == "garden":
		garden_guard_clock(now)
	stats._pay(cost)
	levels[id] = level_of(id) + 1
	stats.changed.emit()
	return true


## Mô tả hiệu ứng ở cấp `lv` (đã dịch) — dùng chung cho popup và test.
func effect_lines(id: String, lv: int = -1) -> Array[String]:
	var e: Dictionary = effects(id, lv)
	var out: Array[String] = []
	match id:
		"forge":
			out.append(Loc.t("Tinh luyện từ +10: +%d%% thành công") % roundi(float(e.get("refine_bonus", 0.0)) * 100.0))
			out.append(Loc.t("Tẩy dòng: hoàn %d%% vàng") % roundi(float(e.get("reforge_discount", 0.0)) * 100.0))
			if bool(e.get("ur_recipes", false)) and Release.feature("ur_craft"):
				out.append(Loc.t("Mở thêm công thức đúc vũ khí UR"))
		"garden":
			out.append(Loc.t("%d món mỗi 4 giờ") % roundi(float(e.get("per_hour", 0.5)) * 4.0))
			out.append(Loc.t("Tích tối đa %d giờ") % int(e.get("cap_hours", 8)))
			var best: String = ""
			for pair: Variant in e.get("pool", []):
				var item: ItemData = ItemDB.get_item(str(pair[0]))
				if item != null:
					best = Loc.t(item.item_name)
			if not best.is_empty():
				out.append(Loc.t("Quý nhất: %s") % best)
		"lighthouse":
			out.append(Loc.t("Đèn tích tối đa %d giờ") % (DailySystemsScript.LANTERN_BASE_CAP_HOURS + int(e.get("cap_bonus_hours", 0))))
			out.append(Loc.t("Trang Sách Cổ +%d%%") % roundi(float(e.get("page_bonus", 0.0)) * 100.0))
		"dock":
			out.append(Loc.t("%d nhân vật phụ cùng lúc") % int(e.get("crew", 1)))
			var hours: Array[String] = []
			for h: Variant in e.get("hours", [4]):
				hours.append(str(int(h)))
			out.append(Loc.t("Chuyến %s giờ") % " / ".join(hours))
			out.append(Loc.t("Thưởng +%d%%") % roundi((float(e.get("reward_mult", 1.0)) - 1.0) * 100.0))
	return out


# ---------- Lò Rèn Hagan ----------

func forge_refine_bonus() -> float:
	return clampf(float(effects("forge").get("refine_bonus", 0.0)), 0.0, 0.5)


func forge_reforge_discount() -> float:
	return clampf(float(effects("forge").get("reforge_discount", 0.0)), 0.0, 0.9)


func forge_ur_unlocked() -> bool:
	return Release.feature("ur_craft") and bool(effects("forge").get("ur_recipes", false))


static func active_refine_bonus() -> float:
	return active.forge_refine_bonus() if active != null else 0.0


static func active_reforge_discount() -> float:
	return active.forge_reforge_discount() if active != null else 0.0


static func active_forge_level() -> int:
	return active.level_of("forge") if active != null else 1


## Danh sách đúc vũ khí của lò: `base` (ShopMenu.CRAFT_STOCK) + công thức UR khi Lò Rèn cấp 5.
static func craft_stock(base: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate()
	if not Release.feature("ur_craft"):
		for id: String in base:
			if id.ends_with("_ur"):
				out.erase(id)
	if active == null or not active.forge_ur_unlocked():
		return out
	var extra: Dictionary = data().get("forge_ur_recipes", {})
	for id: String in extra:
		if ItemDB.get_item(id) != null and not out.has(id):
			out[id] = (extra[id] as Dictionary).duplicate()
	return out


## Gọi sau một lần tinh luyện THẤT BẠI (CharacterStats.upgrade trả false sau khi đã trả phí). `rate_before` là
## refine_rate trước khi rèn. Tỉ lệ cộng thêm b của Lò Rèn: tung lần 2 với xác suất b / (1 − rate) → tổng
## tỉ lệ thành công đúng bằng rate + b. Thành công: +1 cấp, xoá đếm thất bại. Trả true nếu Hagan "cứu" được.
static func refine_rescue(stats: CharacterStats, entry: Dictionary, rate_before: float, roll: float = -1.0) -> bool:
	var bonus: float = active_refine_bonus()
	if stats == null or entry.is_empty() or bonus <= 0.0 or rate_before >= 1.0:
		return false
	var p: float = clampf(bonus / maxf(0.0001, 1.0 - rate_before), 0.0, 1.0)
	var r: float = roll if roll >= 0.0 else randf()
	if r >= p:
		return false
	entry["plus"] = int(entry.get("plus", 0)) + 1
	entry["refine_fails"] = 0
	stats.invalidate_derived()
	stats.changed.emit()
	return true


## Hoàn lại phần vàng tẩy dòng (giảm phí) sau một lần tẩy dòng đã trả `gold_paid`. Trả số vàng đã hoàn.
static func reforge_refund(stats: CharacterStats, gold_paid: int) -> int:
	var refund: int = roundi(float(maxi(0, gold_paid)) * active_reforge_discount())
	if stats != null and refund > 0:
		stats.gold += refund
		stats.changed.emit()
	return refund


# ---------- Vườn Dược Thảo ----------

func garden_per_hour() -> float:
	return maxf(0.0, float(effects("garden").get("per_hour", 0.5)))


func garden_cap_hours() -> int:
	return maxi(1, int(effects("garden").get("cap_hours", 8)))


## Đồng hồ tua ngược (hoặc chưa từng tính) → đặt mốc = bây giờ, không thưởng. Trả true nếu đã sửa.
func garden_guard_clock(now: int = -1) -> bool:
	var at: int = now_unix(now)
	if garden_last_unix <= 0 or at < garden_last_unix:
		garden_last_unix = at
		return true
	return false


func garden_elapsed(now: int = -1) -> int:
	var at: int = now_unix(now)
	if garden_last_unix <= 0 or at < garden_last_unix:
		return 0
	return clampi(at - garden_last_unix, 0, garden_cap_hours() * 3600)


func garden_units(now: int = -1) -> int:
	return int(floor(float(garden_elapsed(now)) / 3600.0 * garden_per_hour() + 0.0001))


## {"seconds", "units", "items": {id: n}} — chia đơn vị theo trọng số pool, hạt giống theo mốc → xem trước = nhận thật.
func garden_preview(now: int = -1) -> Dictionary:
	var units: int = garden_units(now)
	var items: Dictionary = {}
	var pool: Array = []
	var total: int = 0
	for pair: Variant in effects("garden").get("pool", []):
		if pair is Array and (pair as Array).size() >= 2 and ItemDB.get_item(str(pair[0])) != null:
			pool.append([str(pair[0]), maxi(1, int(pair[1]))])
			total += maxi(1, int(pair[1]))
	if units > 0 and total > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("garden:%d:%d" % [garden_last_unix, level_of("garden")])
		for i: int in units:
			var pick: int = rng.randi_range(1, total)
			for pair: Array in pool:
				pick -= int(pair[1])
				if pick <= 0:
					items[pair[0]] = int(items.get(pair[0], 0)) + 1
					break
	return {"seconds": garden_elapsed(now), "units": units, "items": items}


func garden_ready(now: int = -1) -> bool:
	return garden_units(now) > 0


## Thu hoạch vào túi `stats`. {} nếu chưa có gì hoặc đồng hồ bị tua ngược. Phần lẻ giờ chưa đủ 1 đơn vị được giữ
## lại (trừ khi đã chạm trần — khi đó mốc về bây giờ).
func claim_garden(stats: CharacterStats, now: int = -1) -> Dictionary:
	var at: int = now_unix(now)
	if garden_guard_clock(at):
		return {}
	var preview: Dictionary = garden_preview(at)
	var units: int = int(preview["units"])
	if units <= 0:
		return {}
	if at - garden_last_unix >= garden_cap_hours() * 3600:
		garden_last_unix = at
	else:
		garden_last_unix = mini(at, garden_last_unix + int(ceil(float(units) / garden_per_hour() * 3600.0)))
	if stats != null:
		for id: String in preview["items"]:
			stats.add_item(ItemDB.get_item(id), int(preview["items"][id]))
		stats.changed.emit()
	return preview


# ---------- Ngọn Đèn Hải Đăng ----------

func lantern_cap_bonus_hours() -> int:
	return maxi(0, int(effects("lighthouse").get("cap_bonus_hours", 0)))


func lantern_page_bonus() -> float:
	return clampf(float(effects("lighthouse").get("page_bonus", 0.0)), 0.0, 0.7)


## Đẩy hiệu ứng Đèn sang daily_systems (dùng chung tài khoản). Trần = max(hiện có, của làng này).
func apply_to_daily(daily: RefCounted) -> void:
	if daily == null:
		return
	daily.lantern_cap_bonus_hours = maxi(int(daily.lantern_cap_bonus_hours), lantern_cap_bonus_hours())
	if "lantern_page_bonus" in daily:
		daily.lantern_page_bonus = lantern_page_bonus()


# ---------- Bến Thuyền Thám Hiểm (tài khoản) ----------

func expedition_crew() -> int:
	return maxi(1, int(effects("dock").get("crew", 1)))


func expedition_hours() -> Array[int]:
	var out: Array[int] = []
	for h: Variant in effects("dock").get("hours", [4]):
		if int(h) in [4, 8] and int(h) not in out:
			out.append(int(h))
	if out.is_empty():
		out.append(4)
	return out


func expedition_mult() -> float:
	return maxf(1.0, float(effects("dock").get("reward_mult", 1.0)))


static func _state() -> Dictionary:
	var raw: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	var state: Dictionary = raw if raw is Dictionary else {}
	if not (state.get("trips") is Array):
		state["trips"] = []
	if not (state.get("pending_exp") is Dictionary):
		state["pending_exp"] = {}
	SaveSystem.account()[ACCOUNT_KEY] = state
	return state


static func _commit() -> bool:
	return SaveSystem.account_set(ACCOUNT_KEY, _state())


static func trips() -> Array:
	return _state()["trips"]


static func slot_on_expedition(slot: int) -> bool:
	for trip: Variant in trips():
		if trip is Dictionary and int((trip as Dictionary).get("slot", -1)) == slot:
			return true
	return false


static func active_slot_index() -> int:
	if SaveSystem.custom_path_mode():
		return -1
	return SaveSystem.active_slot


## Nhân vật phụ cử đi được: khay đã có nhân vật, khác khay đang chơi. Mỗi mục là thẻ của SaveSystem.list_slots()
## + "busy" (đang thám hiểm).
static func alt_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if SaveSystem.custom_path_mode():
		return out
	for s: Dictionary in SaveSystem.list_slots():
		var i: int = int(s.get("index", -1))
		if bool(s.get("used", false)) and i != SaveSystem.active_slot:
			var entry: Dictionary = s.duplicate()
			entry["busy"] = slot_on_expedition(i)
			out.append(entry)
	return out


## Giây còn lại của chuyến đi. Đồng hồ tua về trước lúc khởi hành → mốc khởi hành kẹp về bây giờ.
static func trip_remaining(trip: Dictionary, now: int) -> int:
	var start: int = int(trip.get("start", now))
	if now < start:
		trip["start"] = now
		start = now
	return maxi(0, start + int(trip.get("hours", 4)) * 3600 - now)


## "" nếu khởi hành được, ngược lại lý do. Giới hạn: tổng số chuyến đang đi của tài khoản ≤ crew của Bến Thuyền.
func start_block_reason(slots: Array, hours: int) -> String:
	if SaveSystem.custom_path_mode():
		return Loc.t("Cần ít nhất 2 nhân vật trong tài khoản")
	if not hours in expedition_hours():
		return Loc.t("Bến Thuyền cấp %d chưa mở chuyến %d giờ") % [level_of("dock"), hours]
	if slots.is_empty():
		return Loc.t("Chọn nhân vật phụ để cử đi")
	if trips().size() + slots.size() > expedition_crew():
		return Loc.t("Bến Thuyền chỉ chứa %d nhân vật cùng lúc") % expedition_crew()
	var seen: Array[int] = []
	for value: Variant in slots:
		var i: int = int(value)
		if i in seen:
			return Loc.t("Chọn nhân vật phụ để cử đi")
		seen.append(i)
		if i == SaveSystem.active_slot:
			return Loc.t("Không thể cử nhân vật đang chơi")
		if i < 0 or i >= SaveSystem.SLOT_COUNT or not SaveSystem.slot_used(i):
			return Loc.t("Khay này chưa có nhân vật")
		if slot_on_expedition(i):
			return Loc.t("Nhân vật này đang thám hiểm")
	return ""


func start_expedition(slots: Array, hours: int, now: int = -1) -> String:
	var reason: String = start_block_reason(slots, hours)
	if not reason.is_empty():
		return reason
	var at: int = now_unix(now)
	var cards: Dictionary = {}
	for s: Dictionary in SaveSystem.list_slots():
		cards[int(s.get("index", -1))] = s
	var list: Array = trips()
	for value: Variant in slots:
		var i: int = int(value)
		var card: Dictionary = cards.get(i, {})
		list.append({"slot": i, "class": str(card.get("class", "")), "name": str(card.get("name", "")),
			"level": maxi(1, int(card.get("level", 1))), "start": at, "hours": hours,
			"mult": expedition_mult(), "seed": hash("expedition:%d:%d:%d" % [i, at, hours])})
	_commit()
	return ""


## Phần thưởng của một chuyến (tất định theo seed): {"gold", "items": {id: n}, "exp"}.
static func trip_rewards(trip: Dictionary) -> Dictionary:
	var spec: Dictionary = data().get("expedition", {}).get(str(int(trip.get("hours", 4))), {})
	var mult: float = maxf(1.0, float(trip.get("mult", 1.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(trip.get("seed", 0))
	var items: Dictionary = {}
	var pages: int = roundi(float(spec.get("pages", 1)) * mult)
	if pages > 0:
		items["martial_tome_fragment"] = pages
	if rng.randf() < clampf(float(spec.get("lock_chance", 0.15)) * mult, 0.0, 1.0):
		items["stone_affix_lock"] = 1
	var lv: int = maxi(1, int(trip.get("level", 1)))
	var need: int = CharacterStats.exp_to_next(lv)
	if lv >= CharacterStats.MAX_LEVEL and Release.feature("star_level"):
		need = CharacterStats.star_need(0)
	var xp_gain: int = roundi(float(need) * float(spec.get("exp_fraction", 0.35)) * mult)
	return {"gold": roundi(float(spec.get("gold", 0)) * mult), "items": items, "exp": maxi(0, xp_gain)}


static func ready_trips(now: int) -> Array:
	var out: Array = []
	for trip: Variant in trips():
		if trip is Dictionary and trip_remaining(trip, now) <= 0:
			out.append(trip)
	return out


## Nhận mọi chuyến đã về. Vàng + vật phẩm → túi `stats` (nhân vật đang chơi). EXP → khay đi thám hiểm: nếu
## chính là nhân vật đang chơi thì cộng ngay, không thì nằm chờ trong account đến khi khay đó được tải.
## Trả {"count", "gold", "items", "exp": {slot: n}} ({} nếu chưa có chuyến nào về).
func claim_expeditions(stats: CharacterStats, now: int = -1) -> Dictionary:
	var at: int = now_unix(now)
	var done: Array = ready_trips(at)
	if done.is_empty():
		return {}
	var out: Dictionary = {"count": done.size(), "gold": 0, "items": {}, "exp": {}}
	var state: Dictionary = _state()
	var pending: Dictionary = state["pending_exp"]
	for trip: Dictionary in done:
		var reward: Dictionary = trip_rewards(trip)
		out["gold"] = int(out["gold"]) + int(reward["gold"])
		for id: String in reward["items"]:
			out["items"][id] = int(out["items"].get(id, 0)) + int(reward["items"][id])
		var slot: int = int(trip.get("slot", -1))
		var xp_gain: int = int(reward["exp"])
		out["exp"][slot] = int(out["exp"].get(slot, 0)) + xp_gain
		if slot == active_slot_index() and stats != null and _matches(stats, trip):
			stats.add_exp(xp_gain)
		else:
			var key: String = str(slot)
			var prev: Dictionary = pending.get(key, {}) if pending.get(key) is Dictionary else {}
			pending[key] = {"exp": int(prev.get("exp", 0)) + xp_gain, "class": str(trip.get("class", "")), "name": str(trip.get("name", ""))}
		(state["trips"] as Array).erase(trip)
	if stats != null:
		stats.gold += int(out["gold"])
		for id: String in out["items"]:
			stats.add_item(ItemDB.get_item(id), int(out["items"][id]))
		stats.changed.emit()
	_commit()
	return out


static func _matches(stats: CharacterStats, info: Dictionary) -> bool:
	var cls: String = str(info.get("class", ""))
	var nm: String = str(info.get("name", ""))
	return (cls.is_empty() or cls == stats.character_id) and nm == stats.player_name


## Gọi khi tải khay `slot`: cộng EXP thám hiểm đang chờ cho nhân vật đó. Trả lượng EXP đã cộng.
static func apply_pending_exp(stats: CharacterStats, slot: int) -> int:
	if stats == null or slot < 0 or SaveSystem.custom_path_mode():
		return 0
	var state: Dictionary = _state()
	var pending: Dictionary = state["pending_exp"]
	var key: String = str(slot)
	if not pending.has(key):
		return 0
	var info: Dictionary = pending[key] if pending[key] is Dictionary else {}
	pending.erase(key)
	var amount: int = 0
	if _matches(stats, info):
		amount = maxi(0, int(info.get("exp", 0)))
		if amount > 0:
			stats.add_exp(amount)
	_commit()
	return amount


static func pending_exp_for(slot: int) -> int:
	var info: Variant = _state()["pending_exp"].get(str(slot), {})
	return int((info as Dictionary).get("exp", 0)) if info is Dictionary else 0


# ---------- Lưu / tải (khay) ----------

func to_save() -> Dictionary:
	return {"version": SAVE_VERSION, "levels": levels.duplicate(), "garden_last_unix": garden_last_unix}


func restore(saved: Variant) -> void:
	var d: Dictionary = saved if saved is Dictionary else {}
	var lv: Variant = d.get("levels", {})
	var src: Dictionary = lv if lv is Dictionary else {}
	levels = {}
	for id: String in BUILDINGS:
		levels[id] = clampi(int(src.get(id, 1)), 1, max_level())
	garden_last_unix = maxi(0, int(d.get("garden_last_unix", 0)))
