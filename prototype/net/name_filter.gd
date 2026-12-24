extends RefCounted
## Lọc tên hiển thị công khai (bảng xếp hạng, bóng ma). Danh sách: data/liveops/name_filter.json — backend giữ bản
## giống hệt ở backend/src/name_filter.js (có test so khớp). Server là chốt chặn thật; client chỉ báo sớm lúc đặt tên.
## Tiếng Việt so NGUYÊN TỪ CÓ DẤU ("words"): bỏ dấu sẽ bắt nhầm từ bình thường (vd. "lớn", "dịu", "các").
## Không class_name: preload("res://prototype/net/name_filter.gd").

const PATH := "res://data/liveops/name_filter.json"
static var _lists: Dictionary = {}


static func lists() -> Dictionary:
	if _lists.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_lists = parsed if parsed is Dictionary else {}
	return _lists


static func allowed(value: String) -> bool:
	var data: Dictionary = lists()
	var leet: Dictionary = data.get("leet", {})
	var fold: Dictionary = data.get("fold", {})
	var words: PackedStringArray = [""]
	for ch: String in value.to_lower():
		ch = str(leet.get(ch, ch))
		if _is_letter(ch, fold):
			words[words.size() - 1] += ch
		elif not words[words.size() - 1].is_empty():
			words.append("")
	var squashed: String = ""
	for word: String in words:
		var folded: String = _fold(word, fold)
		if word in data.get("words", []) or folded in data.get("words_folded", []):
			return false
		squashed += folded
	var collapsed: String = _collapse(squashed)
	for bad: Variant in data.get("contains", []):
		if squashed.contains(str(bad)) or collapsed.contains(str(bad)):
			return false
	return true


static func _is_letter(ch: String, fold: Dictionary) -> bool:
	if ch >= "a" and ch <= "z":
		return true
	for base: String in fold:
		if str(fold[base]).contains(ch):
			return true
	return false


static func _fold(text: String, fold: Dictionary) -> String:
	var out: String = ""
	for ch: String in text:
		var base_ch: String = ch
		for base: String in fold:
			if str(fold[base]).contains(ch):
				base_ch = base
				break
		out += base_ch
	return out


## "fuuuuck" → "fuck": chuỗi ≥ 3 chữ giống nhau rút còn 1.
static func _collapse(text: String) -> String:
	var out: String = ""
	var i: int = 0
	while i < text.length():
		var j: int = i
		while j < text.length() and text[j] == text[i]:
			j += 1
		out += text[i] if j - i >= 3 else text.substr(i, j - i)
		i = j
	return out
