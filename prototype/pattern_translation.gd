class_name PatternTranslation
extends Translation
## Bản dịch có khớp mẫu. Ngoài khớp nguyên câu, câu ghép từ code được dịch bằng:
## 1) Mẫu định dạng: msgid chứa %s/%d/%.1f… thành biểu thức chính quy; phần %s bắt được dịch đệ quy.
## 2) Mẫu số: thay các số trong câu bằng %d rồi tra ("+31 vàng" → "+%d vàng").
## 3) Tách theo dòng và theo dấu ngăn (" · ", " — ", ": ", "  ") rồi dịch từng phần.
## Kết quả (cả không tìm thấy) được nhớ đệm.

const SEPARATORS: Array[String] = ["\n", "  ·  ", " · ", " — ", " | ", ": ", ", ", "  "]
const MAX_CACHE := 30000

var _messages: Dictionary = {}
var _upper: Dictionary = {}  # "VŨ KHÍ" → "WEAPON" từ khoá "Vũ khí"
var _patterns: Array = []  # [RegEx, english_template, specs: Array[String]]
var _cache: Dictionary = {}
var _prefixes: Array = []  # [msgid kết thúc bằng khoảng trắng, bản dịch] — "Cần " + tên
var _suffixes: Array = []  # [msgid bắt đầu bằng khoảng trắng, bản dịch]
var _spec := RegEx.create_from_string("%(?:%|[-+0#]*\\d*(?:\\.\\d+)?[sdif])")
var _number := RegEx.create_from_string("\\d+")
var _letter := RegEx.create_from_string("\\p{L}")
var _numeric_tail := RegEx.create_from_string("^(.*\\p{L})( [0-9][0-9/.,%×+-]*)$")
# Phần đầu/cuối không phải chữ (số, %, dấu, ký hiệu ✦): "+0.3 Hồi mana/giây" → "+0.3 " + "Hồi mana/giây".
var _edges := RegEx.create_from_string("^([^\\p{L}]*)(.*?\\p{L})([^\\p{L}]*)$")
# "kháng hệ Lửa" → mẫu "kháng hệ %s"; số kèm % như "12%" được giữ nguyên.


func load_messages(map: Dictionary) -> void:
	_messages.clear()
	_upper.clear()
	_patterns.clear()
	_prefixes.clear()
	_suffixes.clear()
	_cache.clear()
	for key: Variant in map:
		var source: String = str(key)
		var target: String = str(map[key])
		if target.is_empty():
			continue
		_messages[source] = target
		# Câu gốc chỉ khác hoa/thường ("Huyền Thoại"/"Huyền thoại") cùng ra một khoá IN HOA: giữ bản đầu,
		# trừ khi chính câu gốc đã IN HOA — không để thứ tự trong file quyết định bản dịch.
		var upper_key: String = source.to_upper()
		if not _upper.has(upper_key) or source == upper_key:
			_upper[upper_key] = target.to_upper()
		if source.contains("%"):
			_add_pattern(source, target)
	# Lõi chữ của msgid có dấu/khoảng trắng bao quanh ("  ·  Chưa giám định" → "Chưa giám định").
	for key: String in _messages.keys():
		var core_src: RegExMatch = _edges.search(key)
		var core_dst: RegExMatch = _edges.search(_messages[key])
		if core_src != null and core_dst != null and not _messages.has(core_src.get_string(2)):
			_messages[core_src.get_string(2)] = core_dst.get_string(2)
		if not key.contains("%") and key.length() >= 3:
			if key.ends_with(" ") and not key.begins_with(" "):
				_prefixes.append([key, _messages[key]])
			elif key.begins_with(" ") and not key.ends_with(" "):
				_suffixes.append([key, _messages[key]])
	_prefixes.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]).length() > str(b[0]).length())
	_suffixes.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]).length() > str(b[0]).length())
	# Mẫu dài (nhiều chữ cố định) thử trước để khớp chính xác hơn.
	_patterns.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) > int(b[3]))


func _add_pattern(source: String, target: String) -> void:
	var specs: Array[String] = []
	var regex_text: String = "^"
	var cursor: int = 0
	var literal_len: int = 0
	for m: RegExMatch in _spec.search_all(source):
		var literal: String = source.substr(cursor, m.get_start() - cursor)
		regex_text += _escape(literal)
		literal_len += literal.length()
		var spec: String = m.get_string()
		if spec == "%%":
			regex_text += "%"
			literal_len += 1
		elif spec.ends_with("s"):
			regex_text += "(.+?)"
			specs.append("s")
		elif spec.ends_with("f"):
			regex_text += "(-?[0-9]+(?:[.,][0-9]+)?)"
			specs.append("f")
		else:
			regex_text += "(-?[0-9]+)"
			specs.append("d")
		cursor = m.get_end()
	var tail: String = source.substr(cursor)
	regex_text += _escape(tail) + "$"
	literal_len += tail.length()
	if specs.is_empty() or literal_len < 2:
		return
	var regex := RegEx.create_from_string(regex_text)
	if regex.is_valid():
		_patterns.append([regex, target, specs, literal_len])


static func _escape(text: String) -> String:
	var out: String = ""
	for c: String in text:
		if "\\^$.|?*+()[]{}".contains(c):
			out += "\\" + c
		else:
			out += c
	return out


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var src: String = String(src_message)
	if _messages.has(src):
		return StringName(_messages[src])
	if _upper.has(src) and src == src.to_upper():
		return StringName(_upper[src])
	if _cache.has(src):
		return _cache[src]
	var result: String = _compose(src, 0)
	if _cache.size() > MAX_CACHE:
		_cache.clear()
	var value: StringName = StringName(result) if result != src else StringName()
	_cache[src] = value
	return value


func _lookup(text: String, depth: int) -> String:
	if _messages.has(text):
		return _messages[text]
	if _upper.has(text) and text == text.to_upper():
		return _upper[text]
	return _compose(text, depth + 1)


## Trả về bản dịch, hoặc chính `src` nếu không dịch được phần nào.
func _compose(src: String, depth: int) -> String:
	if depth > 4 or src.strip_edges().is_empty() or _letter.search(src) == null:
		return src
	# Đuôi tiến độ/số ("Hạ bộ xương 0/3"): nếu phần đầu là câu có sẵn thì dịch nguyên câu đó,
	# tránh mẫu "Hạ %s" nuốt cả "bộ xương 0/3" rồi bỏ sót tên.
	var tail_match: RegExMatch = _numeric_tail.search(src)
	if tail_match != null and _messages.has(tail_match.get_string(1)):
		return _messages[tail_match.get_string(1)] + tail_match.get_string(2)
	for p: Array in _patterns:
		var m: RegExMatch = (p[0] as RegEx).search(src)
		if m == null:
			continue
		var out: String = p[1]
		var specs: Array = p[2]
		var values: Array = []
		for i: int in specs.size():
			var piece: String = m.get_string(i + 1)
			values.append(_lookup(piece, depth) if specs[i] == "s" else piece)
		return _fill(out, values)
	# Giữ khoảng trắng đầu/cuối.
	var stripped: String = src.strip_edges()
	if stripped != src:
		var lead: String = src.substr(0, src.find(stripped))
		var trail: String = src.substr(lead.length() + stripped.length())
		var inner: String = _lookup(stripped, depth)
		return lead + inner + trail if inner != stripped else src
	var numbers: Array[RegExMatch] = _number.search_all(src)
	if not numbers.is_empty():
		var template: String = _number.sub(src, "%d", true)
		if _messages.has(template):
			var nums: Array = []
			for n: RegExMatch in numbers:
				nums.append(n.get_string())
			return _fill(_messages[template], nums)
	for sep: String in SEPARATORS:
		if not src.contains(sep):
			continue
		var parts: PackedStringArray = src.split(sep)
		var changed: bool = false
		for i: int in parts.size():
			var translated: String = _lookup(parts[i], depth) if not parts[i].is_empty() else parts[i]
			if translated != parts[i]:
				parts[i] = translated
				changed = true
		if changed:
			return sep.join(parts)
	for pair: Array in _prefixes:
		if src.begins_with(pair[0]) and src.length() > str(pair[0]).length():
			var rest: String = src.substr(str(pair[0]).length())
			# Bản dịch bắt đầu bằng khoảng trắng = đứng sau ("Mảnh " + "Lửa" → "Fire" + " Fragment").
			if str(pair[1]).begins_with(" "):
				return _lookup(rest, depth) + str(pair[1])
			return str(pair[1]) + _lookup(rest, depth)
	for pair: Array in _suffixes:
		if src.ends_with(pair[0]) and src.length() > str(pair[0]).length():
			var head: String = src.substr(0, src.length() - str(pair[0]).length())
			return _lookup(head, depth) + str(pair[1])
	var edges: RegExMatch = _edges.search(src)
	if edges != null and (not edges.get_string(1).is_empty() or not edges.get_string(3).is_empty()):
		var core: String = edges.get_string(2)
		var core_t: String = _lookup(core, depth)
		if core_t != core:
			return edges.get_string(1) + core_t + edges.get_string(3)
	return src


## Điền giá trị theo thứ tự vào mẫu đích (giữ nguyên định dạng số của bản gốc đã khớp).
func _fill(template: String, values: Array) -> String:
	var out: String = ""
	var cursor: int = 0
	var index: int = 0
	for m: RegExMatch in _spec.search_all(template):
		out += template.substr(cursor, m.get_start() - cursor)
		if m.get_string() == "%%":
			out += "%"
		else:
			out += str(values[index]) if index < values.size() else ""
			index += 1
		cursor = m.get_end()
	return out + template.substr(cursor)
