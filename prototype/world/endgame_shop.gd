extends RefCounted
## Cửa hàng endgame (Đợt D): tiêu Điểm Rạn Nứt (rift_point) và Điểm Đấu Trường (arena_point).
## Dữ liệu: data/world/endgame_shop.json. Tiền tệ là vật phẩm trong túi (char_stats.count_of/consume).
## Nguyên liệu có giới hạn mua mỗi tuần ISO (prototype/net/week.gd); trang phục mua một lần, sở hữu ở cấp
## tài khoản qua prototype/rpg/cosmetics.gd (grant/owns).
## Save theo khay: khoá "endgame_shop" = {week_id, bought: {shop_id: {item_id: n}}}. Thiếu khoá → mặc định.
## Không class_name: preload("res://prototype/world/endgame_shop.gd").

const Week := preload("res://prototype/net/week.gd")
const DATA_PATH := "res://data/world/endgame_shop.json"
const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")

var config: Dictionary = {}
var week_id: String = ""
var bought: Dictionary = {}
## Test có thể ghi đè tuần hiện tại ("2026-W52"); rỗng = tuần thật.
var week_override: String = ""


func _init() -> void:
	config = load_config()


static func load_config() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return parsed if parsed is Dictionary else {}


func shop_ids() -> Array[String]:
	var out: Array[String] = []
	for id: Variant in (config.get("shops", {}) as Dictionary).keys():
		out.append(str(id))
	return out


func shop(shop_id: String) -> Dictionary:
	return (config.get("shops", {}) as Dictionary).get(shop_id, {})


func currency(shop_id: String) -> String:
	return str(shop(shop_id).get("currency", ""))


func entries(shop_id: String) -> Array:
	return shop(shop_id).get("entries", [])


static func entry_key(entry: Dictionary) -> String:
	return str(entry.get("cosmetic", entry.get("id", "")))


static func is_cosmetic(entry: Dictionary) -> bool:
	return entry.has("cosmetic")


func entry(shop_id: String, key: String) -> Dictionary:
	for e: Variant in entries(shop_id):
		if entry_key(e) == key:
			return e
	return {}


# --- Tuần & lượt mua ------------------------------------------------------------------

func current_week() -> String:
	return week_override if not week_override.is_empty() else Week.current_week_id()


## Sang tuần mới → xoá đếm lượt mua.
func roll_week() -> void:
	var now: String = current_week()
	if week_id != now:
		week_id = now
		bought.clear()


func bought_count(shop_id: String, key: String) -> int:
	roll_week()
	return int((bought.get(shop_id, {}) as Dictionary).get(key, 0))


func weekly_limit(shop_id: String, key: String) -> int:
	return int(entry(shop_id, key).get("weekly", 0))


func balance(stats: CharacterStats, shop_id: String) -> int:
	return stats.count_of(currency(shop_id))


# --- Trang phục (cấp tài khoản) ---------------------------------------------------------

static func cosmetic_owned(id: String) -> bool:
	return Cosmetics.owns(id)


static func grant_cosmetic(id: String) -> bool:
	Cosmetics.grant(id)
	return Cosmetics.owns(id)


## Định nghĩa trang phục từ cosmetics.json (tên/màu/visual); {} nếu id lạ.
static func cosmetic_def(id: String) -> Dictionary:
	return Cosmetics.def_of(id)


# --- Mua --------------------------------------------------------------------------------

## "" nếu mua được, ngược lại là lý do (câu gốc tiếng Việt).
func check(stats: CharacterStats, shop_id: String, key: String) -> String:
	var e: Dictionary = entry(shop_id, key)
	if e.is_empty():
		return "Không có món này"
	if is_cosmetic(e):
		if cosmetic_owned(key):
			return "Đã sở hữu"
		if not Cosmetics.is_known(key):
			return "Không có món này"
	else:
		if ItemDB.get_item(key) == null:
			return "Không có món này"
		var limit: int = int(e.get("weekly", 0))
		if limit > 0 and bought_count(shop_id, key) >= limit:
			return "Hết lượt tuần này"
	if balance(stats, shop_id) < int(e.get("price", 0)):
		return "Không đủ điểm"
	return ""


func buy(stats: CharacterStats, shop_id: String, key: String) -> bool:
	if not check(stats, shop_id, key).is_empty():
		return false
	var e: Dictionary = entry(shop_id, key)
	var price: int = int(e.get("price", 0))
	if price > 0 and not stats.consume(currency(shop_id), price):
		return false
	if is_cosmetic(e):
		if not grant_cosmetic(key):
			var refund: ItemData = ItemDB.get_item(currency(shop_id))
			if refund != null and price > 0:
				stats.add_item(refund, price)
			return false
	else:
		stats.add_item(ItemDB.get_item(key), maxi(1, int(e.get("count", 1))))
		var per: Dictionary = bought.get(shop_id, {})
		per[key] = int(per.get(key, 0)) + 1
		bought[shop_id] = per
	stats.changed.emit()
	return true


# --- Save -------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {"week_id": week_id, "bought": bought.duplicate(true)}


func restore(data: Variant) -> void:
	week_id = ""
	bought = {}
	if not data is Dictionary:
		return
	week_id = str((data as Dictionary).get("week_id", ""))
	var b: Variant = (data as Dictionary).get("bought", {})
	if b is Dictionary:
		for shop_id: Variant in b:
			if b[shop_id] is Dictionary:
				var per: Dictionary = {}
				for k: Variant in b[shop_id]:
					per[str(k)] = int(b[shop_id][k])
				bought[str(shop_id)] = per
