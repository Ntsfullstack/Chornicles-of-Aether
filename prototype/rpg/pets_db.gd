extends RefCounted
## Thú Đồng Hành (bản 2.3): dữ liệu data/progression/pets.json, độ thân, cho ăn, tài lẻ.
## Lưu ở TÀI KHOẢN: SaveSystem.account_get("pets") =
##   {"owned": {id: điểm thân}, "tamed": {id: số lần đã cho thú hoang ăn}, "active": id|"",
##    "day": "YYYY-MM-DD", "fed": {id: lượt hôm nay}, "gifts": quà đã nhận hôm nay}
## Tài lẻ chỉ giúp nhặt đồ, thu thập, hồi phục ngoài trận: không cộng công, thủ, chí mạng.
## Không class_name: const Pets := preload("res://prototype/rpg/pets_db.gd").

const Release := preload("res://prototype/rpg/release_gate.gd")
const DATA_PATH := "res://data/progression/pets.json"
const ACCOUNT_KEY := "pets"
const PORTRAIT := "res://assets/ui/pets/%s.png"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {"pets": {}, "levels": [0], "perks": {}}
	return _data


static func def_of(id: String) -> Dictionary:
	return (data()["pets"] as Dictionary).get(id, {})


## Các con có trong bản này, theo thứ tự vùng.
static func ids() -> Array[String]:
	var out: Array[String] = []
	if not Release.feature("pets"):
		return out
	for id: String in data()["pets"]:
		if Release.region(str(def_of(id)["region"])):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return int(def_of(a)["order"]) < int(def_of(b)["order"]))
	return out


# ---------- Trạng thái ----------

static func state() -> Dictionary:
	var out: Dictionary = {"owned": {}, "tamed": {}, "active": "", "day": "", "fed": {}, "gifts": 0}
	var raw: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	if raw is Dictionary:
		for key: String in ["owned", "tamed", "fed"]:
			if (raw as Dictionary).get(key) is Dictionary:
				for id: Variant in raw[key]:
					if not def_of(str(id)).is_empty():
						out[key][str(id)] = maxi(0, int(raw[key][id]))
		out["day"] = str((raw as Dictionary).get("day", ""))
		out["gifts"] = maxi(0, int((raw as Dictionary).get("gifts", 0)))
		var active_id: String = str((raw as Dictionary).get("active", ""))
		if out["owned"].has(active_id):
			out["active"] = active_id
	return out


static func _store(st: Dictionary) -> void:
	SaveSystem.account_set(ACCOUNT_KEY, st)


## Sang ngày mới thì có lại lượt cho ăn và quà. Tua đồng hồ về ngày cũ không mở lại lượt.
static func _roll(st: Dictionary, day: String) -> void:
	if day > str(st["day"]):
		st["day"] = day
		st["fed"] = {}
		st["gifts"] = 0


static func owns(id: String) -> bool:
	return state()["owned"].has(id)


static func owned_count() -> int:
	return state()["owned"].size()


## Con đang đi cùng ("" nếu không có, hoặc bản này chưa có thú).
static func active() -> String:
	var id: String = str(state()["active"])
	return id if id in ids() else ""


static func set_active(id: String) -> void:
	var st: Dictionary = state()
	if id.is_empty() or st["owned"].has(id):
		st["active"] = id
		_store(st)


# ---------- Độ thân ----------

static func level_for(points: int) -> int:
	var level: int = 0
	for need: Variant in data()["levels"]:
		if points >= int(need):
			level += 1
	return maxi(1, level)


static func max_level() -> int:
	return (data()["levels"] as Array).size()


static func points(id: String) -> int:
	return int(state()["owned"].get(id, 0))


static func level(id: String) -> int:
	return level_for(points(id))


## Độ thân cao nhất trong các con đang có (0 nếu chưa có con nào).
static func best_level() -> int:
	var best: int = 0
	for value: Variant in state()["owned"].values():
		best = maxi(best, level_for(int(value)))
	return best


## (điểm đã có trong cấp này, điểm cần để lên cấp); (1, 1) khi đã tối đa.
static func progress(id: String) -> Vector2i:
	var now: int = level(id)
	if now >= max_level():
		return Vector2i.ONE
	var steps: Array = data()["levels"]
	return Vector2i(points(id) - int(steps[now - 1]), int(steps[now]) - int(steps[now - 1]))


static func is_food(item_id: String) -> bool:
	return item_id.begins_with("food_")


static func feed_value(id: String, item_id: String) -> int:
	if not is_food(item_id):
		return 0
	return int(data()["favorite_points"]) if item_id == str(def_of(id).get("food", "")) else int(data()["other_points"])


static func feeds_left(id: String, day: String) -> int:
	var st: Dictionary = state()
	_roll(st, day)
	return maxi(0, int(data()["feeds_per_day"]) - int(st["fed"].get(id, 0)))


## Cho thú của mình ăn. Trả về số điểm thân được cộng (0 = không cho được, không trừ đồ ăn).
static func feed(id: String, item_id: String, stats: CharacterStats, day: String) -> int:
	var gain: int = feed_value(id, item_id)
	if gain <= 0 or not owns(id) or level(id) >= max_level() or feeds_left(id, day) <= 0 or not stats.consume(item_id, 1):
		return 0
	var st: Dictionary = state()
	_roll(st, day)
	st["fed"][id] = int(st["fed"].get(id, 0)) + 1
	st["owned"][id] = int(st["owned"][id]) + gain
	_store(st)
	return gain


# ---------- Kết bạn ----------

## Số lần phải cho ăn để kết bạn; con đầu tiên ở làng là 0, lại gần là quen.
static func need_of(id: String) -> int:
	return int(def_of(id).get("need", data()["befriend_need"]))


static func tamed(id: String) -> int:
	return int(state()["tamed"].get(id, 0))


## Cho thú hoang ăn món nó thích. Trả về "" nếu không có món đó, "fed" nếu còn thiếu, "friend" khi thành bạn.
static func offer(id: String, stats: CharacterStats) -> String:
	if id not in ids() or owns(id) or (need_of(id) > 0 and not stats.consume(str(def_of(id)["food"]), 1)):
		return ""
	var st: Dictionary = state()
	st["tamed"][id] = int(st["tamed"].get(id, 0)) + 1
	var friend: bool = int(st["tamed"][id]) >= need_of(id)
	if friend:
		st["tamed"].erase(id)
		st["owned"][id] = 0
		st["active"] = id
	_store(st)
	return "friend" if friend else "fed"


# ---------- Tài lẻ ----------

static func perk_of(id: String) -> String:
	return str(def_of(id).get("perk", ""))


static func perk_name(id: String) -> String:
	return str((data()["perks"] as Dictionary).get(perk_of(id), {}).get("name", ""))


static func value_at(id: String, at_level: int) -> float:
	var span: Array = def_of(id).get("values", [0, 0])
	return lerpf(float(span[0]), float(span[1]), float(at_level - 1) / float(maxi(1, max_level() - 1)))


## Câu tả tài lẻ ở một cấp, đã dịch.
static func perk_text(id: String, at_level: int) -> String:
	var number: String = String.num(snappedf(value_at(id, at_level), 0.1), 1).trim_suffix(".0")
	return Loc.t(str((data()["perks"] as Dictionary)[perk_of(id)]["text"])) % number


## Trị số tài lẻ của con đang đi cùng nếu đúng loại, không thì 0.
static func bonus(perk: String) -> float:
	var id: String = active()
	return value_at(id, level(id)) if not id.is_empty() and perk_of(id) == perk else 0.0


static func boosted(perk: String, amount: int) -> int:
	return amount + int(round(amount * bonus(perk) / 100.0))


## Trừ một lượt quà trong ngày; false khi đã hết lượt.
static func take_gift(day: String) -> bool:
	var st: Dictionary = state()
	_roll(st, day)
	if int(st["gifts"]) >= int(data()["gifts_per_day"]):
		return false
	st["gifts"] = int(st["gifts"]) + 1
	_store(st)
	return true


## Gộp hai máy: thú và độ thân lấy bên cao hơn, lượt trong ngày lấy bên đã dùng nhiều hơn.
static func merge(local: Dictionary, cloud: Dictionary) -> Dictionary:
	var out: Dictionary = {"active": str(local.get("active", "")) if not str(local.get("active", "")).is_empty() else str(cloud.get("active", ""))}
	for key: String in ["owned", "tamed"]:
		out[key] = _larger(local.get(key), cloud.get(key))
	for id: Variant in out["owned"]:
		out["tamed"].erase(id)
	var day_a: String = str(local.get("day", ""))
	var day_b: String = str(cloud.get("day", ""))
	out["day"] = maxs(day_a, day_b)
	out["fed"] = _larger(local.get("fed") if day_a == out["day"] else {}, cloud.get("fed") if day_b == out["day"] else {})
	out["gifts"] = maxi(int(local.get("gifts", 0)) if day_a == out["day"] else 0, int(cloud.get("gifts", 0)) if day_b == out["day"] else 0)
	return out


static func maxs(a: String, b: String) -> String:
	return a if a > b else b


static func _larger(a: Variant, b: Variant) -> Dictionary:
	var out: Dictionary = (a as Dictionary).duplicate() if a is Dictionary else {}
	if b is Dictionary:
		for id: Variant in b:
			out[id] = maxi(int(out.get(id, 0)), int(b[id]))
	return out
