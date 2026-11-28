class_name GameData
## Đọc dữ liệu tĩnh (nhân vật, chương, kịch bản) từ res://data/*.json. Có cache.

static var _cache := {}


static func _json(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_error("Thiếu file dữ liệu: %s" % path)
		return null
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if v == null:
		push_error("JSON lỗi: %s" % path)
	_cache[path] = v
	return v


static func characters() -> Dictionary:
	var v: Variant = _json("res://data/characters.json")
	return v if v is Dictionary else {}


static func character(id: String) -> Dictionary:
	return characters().get(id, {"name": id, "title": "", "color": "#EDE6D6", "lines": []})


static func chapters() -> Array:
	var v: Variant = _json("res://data/chapters.json")
	return v if v is Array else []


static func chapter(id: String) -> Dictionary:
	for c in chapters():
		if c.id == id:
			return c
	return {}


static func story(path: String) -> Array:
	var v: Variant = _json(path)
	return v if v is Array else []
