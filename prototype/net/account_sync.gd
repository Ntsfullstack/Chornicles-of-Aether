extends RefCounted
## Phần tài khoản được lưu đám mây (khay 15 của /api/save): Rương Chung, trang phục, quyền Mùa, 7 Ngày + Đèn,
## cộng hưởng, thám hiểm, lượt Đấu Bóng Ma. KHÔNG gửi phiên đăng nhập, mã khôi phục, cờ analytics, tóm tắt khay.
## Hàm thuần (test được); phần mạng ở liveops.gd → account_sync().

const CLOUD_SLOT := 15
const KEYS: Array[String] = ["shared_stash", "account_resonance", "daily", "cosmetics", "season_premium",
	"village_expeditions", "arena_daily", "pets"]


## Bản sao đã qua JSON để so sánh ổn định (int/float giống hệt bản tải về).
static func snapshot() -> Dictionary:
	var out: Dictionary = {}
	for key: String in KEYS:
		if SaveSystem.account().has(key):
			out[key] = SaveSystem.account()[key]
	return JSON.parse_string(JSON.stringify(out))


static func digest(data: Dictionary) -> String:
	data = data.duplicate()
	data.erase("release")  # nhãn phiên bản không tính là thay đổi
	return JSON.stringify(data, "", true).sha256_text()


static func apply(data: Dictionary) -> bool:
	for key: String in KEYS:
		if data.has(key):
			SaveSystem.account()[key] = data[key]
	SaveSystem._normalize_account(SaveSystem.account())
	return SaveSystem.save_account()


static func _dict(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


static func _list(value: Variant) -> Array:
	return (value as Array).duplicate(true) if value is Array else []


## Hai máy cùng đổi: gộp theo hướng không mất gì của người chơi.
static func merge(local: Dictionary, cloud: Dictionary) -> Dictionary:
	var out: Dictionary = cloud.duplicate(true)
	out["shared_stash"] = merge_stash(_list(local.get("shared_stash")), _list(cloud.get("shared_stash")))
	out["account_resonance"] = {"levels": _merge_max(_dict(_dict(local.get("account_resonance")).get("levels")),
		_dict(_dict(cloud.get("account_resonance")).get("levels")))}
	var premium: Dictionary = _dict(cloud.get("season_premium"))
	premium.merge(_dict(local.get("season_premium")), true)
	out["season_premium"] = premium
	out["cosmetics"] = _merge_cosmetics(_dict(local.get("cosmetics")), _dict(cloud.get("cosmetics")))
	out["daily"] = _merge_daily(_dict(local.get("daily")), _dict(cloud.get("daily")))
	out["village_expeditions"] = _merge_expeditions(_dict(local.get("village_expeditions")), _dict(cloud.get("village_expeditions")))
	out["pets"] = preload("res://prototype/rpg/pets_db.gd").merge(_dict(local.get("pets")), _dict(cloud.get("pets")))
	out["arena_daily"] = _merge_arena(_dict(local.get("arena_daily")), _dict(cloud.get("arena_daily")))
	return JSON.parse_string(JSON.stringify(out))


## Món xếp chồng: lấy số lượng lớn hơn. Trang bị: món giống hệt nhau chỉ tính một lần cho mỗi bên (tránh nhân đôi).
static func merge_stash(local: Array, cloud: Array) -> Array:
	var out: Array = cloud.duplicate(true)
	var free: Array = cloud.duplicate(true)
	for entry: Variant in local:
		if not (entry is Dictionary):
			continue
		var item: ItemData = ItemDB.get_item(str((entry as Dictionary).get("id", "")))
		if item != null and item.stackable():
			var at: int = -1
			for i: int in out.size():
				if out[i] is Dictionary and str(out[i].get("id", "")) == item.id:
					at = i
			if at >= 0:
				out[at]["count"] = maxi(int(out[at].get("count", 1)), int((entry as Dictionary).get("count", 1)))
				continue
		else:
			var key: String = JSON.stringify(entry, "", true)
			var same: int = -1
			for i: int in free.size():
				if JSON.stringify(free[i], "", true) == key:
					same = i
					break
			if same >= 0:
				free.remove_at(same)
				continue
		out.append((entry as Dictionary).duplicate(true))
	return out


static func _merge_max(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = b.duplicate(true)
	for key: Variant in a:
		out[key] = maxf(float(a[key]), float(out.get(key, 0)))
	return out


static func _union(a: Variant, b: Variant) -> Array:
	var out: Array = _list(a)
	for value: Variant in _list(b):
		if value not in out:
			out.append(value)
	return out


static func _merge_cosmetics(local: Dictionary, cloud: Dictionary) -> Dictionary:
	var equipped: Dictionary = _dict(cloud.get("equipped"))
	for kind: Variant in _dict(local.get("equipped")):
		if not str(local["equipped"][kind]).is_empty():
			equipped[kind] = local["equipped"][kind]
	return {"owned": _union(cloud.get("owned"), local.get("owned")), "equipped": equipped}


## Quà đã nhận ở máy nào cũng coi là đã nhận; số ngày lấy bên cao hơn.
static func _merge_daily(local: Dictionary, cloud: Dictionary) -> Dictionary:
	if local.is_empty() or cloud.is_empty():
		return cloud if local.is_empty() else local
	var local_newer: bool = str(local.get("last_daily_reset_date", "")) > str(cloud.get("last_daily_reset_date", ""))
	var out: Dictionary = (local if local_newer else cloud).duplicate(true)
	for key: String in ["login_days_count", "month_claimed", "lantern_last_claim_unix", "lantern_cap_bonus_hours"]:
		if local.has(key) or cloud.has(key):
			out[key] = maxf(float(local.get(key, 0)), float(cloud.get(key, 0)))
	out["seven_day_claimed"] = _union(cloud.get("seven_day_claimed"), local.get("seven_day_claimed"))
	var first_a: String = str(local.get("first_play_date", ""))
	var first_b: String = str(cloud.get("first_play_date", ""))
	out["first_play_date"] = first_b if first_a.is_empty() or (not first_b.is_empty() and first_b < first_a) else first_a
	return out


static func _merge_expeditions(local: Dictionary, cloud: Dictionary) -> Dictionary:
	var out: Dictionary = (cloud if _list(local.get("trips")).is_empty() else local).duplicate(true)
	out["trips"] = _list(out.get("trips"))
	out["pending_exp"] = _merge_max(_dict(local.get("pending_exp")), _dict(cloud.get("pending_exp")))
	return out


static func _merge_arena(local: Dictionary, cloud: Dictionary) -> Dictionary:
	if str(local.get("day", "")) == str(cloud.get("day", "")):
		return {"day": str(local.get("day", "")), "wins": maxi(int(local.get("wins", 0)), int(cloud.get("wins", 0)))}
	return local if str(local.get("day", "")) > str(cloud.get("day", "")) else cloud
