extends RefCounted
## Rương Chung (Đợt B2): 40 ô dùng chung cho mọi nhân vật trong tài khoản, lưu ở account_save.json
## khóa "shared_stash" (mảng entry theo định dạng CharacterStats._save_entry — giữ nguyên +cấp, phụ tố,
## giám định, chất liệu, nguyên tố). Món xếp chồng (mảnh, trang sách cổ, đá...) gộp chung 1 ô theo id.
## Cất/rút luôn theo thứ tự "thêm bên nhận → lưu → bớt bên cho → lưu": lỗi giữa chừng chỉ có thể làm
## món đồ xuất hiện ở cả hai nơi, không bao giờ biến mất.
## Không class_name: preload("res://prototype/rpg/shared_stash.gd").

## Loại được gửi: trang bị, mảnh vũ khí/trang bị, nguyên liệu (Trang Sách Cổ, Đá Tái Rèn, quặng...).
## Không gửi: chìa khóa/vật phẩm cốt truyện, công cụ khởi đầu, đồ tiêu hao.
const ALLOWED_CATEGORIES: Array[String] = ["equipment", "fragment", "material"]


static func capacity() -> int:
	return SaveSystem.STASH_SIZE


static func entries() -> Array:
	var stash: Variant = SaveSystem.account().get("shared_stash", [])
	if not (stash is Array):
		stash = []
		SaveSystem.account()["shared_stash"] = stash
	return stash


static func used_slots() -> int:
	return entries().size()


static func allowed(entry: Dictionary) -> bool:
	var item: Variant = entry.get("item")
	return item is ItemData and str((item as ItemData).category) in ALLOWED_CATEGORIES


## Món trong túi có thể cất (không tính đồ đang mặc — CharacterStats.inventory không chứa đồ đang mặc).
static func depositable(stats: CharacterStats) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if stats == null:
		return out
	for entry: Dictionary in stats.inventory:
		if allowed(entry):
			out.append(entry)
	return out


static func _stack_index(item_id: String) -> int:
	var list: Array = entries()
	for i: int in list.size():
		var saved: Variant = list[i]
		if saved is Dictionary and str(saved.get("id", "")) == item_id:
			return i
	return -1


static func can_deposit(stats: CharacterStats, entry: Dictionary) -> bool:
	if stats == null or not allowed(entry) or stats.inventory_index(entry) < 0:
		return false
	var item: ItemData = entry["item"]
	if item.stackable() and _stack_index(item.id) >= 0:
		return true
	return used_slots() < capacity()


## Cất `count` (mặc định cả chồng) từ túi của `stats` vào Rương Chung. `save_slot` (vd game._save_game) được
## gọi sau khi đã bớt khỏi túi. Trả true nếu thành công.
static func deposit(stats: CharacterStats, entry: Dictionary, count: int = -1, save_slot: Callable = Callable()) -> bool:
	if not can_deposit(stats, entry):
		return false
	var item: ItemData = entry["item"]
	var have: int = int(entry.get("count", 1))
	var n: int = have if count <= 0 else mini(count, have)
	if not item.stackable():
		n = 1
	var list: Array = entries()
	var before: Array = list.duplicate(true)
	var saved: Dictionary = CharacterStats._save_entry(entry)
	saved["count"] = n
	var idx: int = _stack_index(item.id) if item.stackable() else -1
	if idx >= 0:
		list[idx]["count"] = int(list[idx].get("count", 1)) + n
	else:
		list.append(saved)
	if not SaveSystem.save_account():
		list.clear()
		list.append_array(before)
		return false
	stats.remove_entry(entry, n)
	if save_slot.is_valid():
		save_slot.call()
	return true


## Rút ô `index` (mặc định cả chồng) về túi của `stats`. Trang bị giữ nguyên toàn bộ thuộc tính.
static func withdraw(stats: CharacterStats, index: int, count: int = -1, save_slot: Callable = Callable()) -> bool:
	var list: Array = entries()
	if stats == null or index < 0 or index >= list.size() or not (list[index] is Dictionary):
		return false
	var saved: Dictionary = list[index]
	var entry: Dictionary = CharacterStats._load_entry(saved)
	if entry.is_empty():
		return false  # id không còn trong ItemDB: để nguyên trong rương, không làm mất
	var item: ItemData = entry["item"]
	var have: int = int(saved.get("count", 1))
	var n: int = have if count <= 0 else mini(count, have)
	if item.stackable():
		stats.add_item(item, n)
	else:
		n = 1
		entry["count"] = 1
		stats.inventory.append(entry)
		stats.changed.emit()
	if save_slot.is_valid():
		save_slot.call()
	if n >= have:
		list.remove_at(index)
	else:
		saved["count"] = have - n
	SaveSystem.save_account()
	return true


## Ô hiển thị: {"index", "saved", "item"(ItemData|null), "count"}.
static func view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Array = entries()
	for i: int in list.size():
		var saved: Dictionary = list[i] if list[i] is Dictionary else {}
		out.append({"index": i, "saved": saved, "item": ItemDB.get_item(str(saved.get("id", ""))), "count": int(saved.get("count", 1))})
	return out
