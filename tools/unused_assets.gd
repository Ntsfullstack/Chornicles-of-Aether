extends "res://tools/export_exclude_check.gd"
## Tìm asset còn nằm trong gói cài mà không mã/dữ liệu/scene nào dùng tới (tính cả vùng CHƯA phát hành, nên kết quả
## không phụ thuộc đang ở bản nào và không phải tính lại khi chuyển bản).
##   Godot --headless --path . --script res://tools/unused_assets.gd -- [preset_name] [out_file]
## Một asset được coi là ĐANG DÙNG khi: tên file có trong một chuỗi của mã/dữ liệu, khớp mẫu "%s/%d", có chuỗi kết thúc
## bằng "_" là phần đầu tên file hay bắt đầu bằng "_" là phần đuôi (ghép tên lúc chạy), nằm ngay trong một thư mục mà mã
## ghép đường dẫn ("res://assets/x/" + tên), hoặc là phụ thuộc của một file đang dùng. Thà giữ thừa còn hơn loại nhầm.

const CODE_EXT := ["gd", "json", "cfg", "godot"]
const SKIP_CODE := ["res://tools/", "res://docs/", "res://backend/", "res://data/i18n/", "res://.plans/", "res://mage/"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[1] if args.size() > 1 else ""
	_load_patterns(args[0] if args.size() > 0 else "iOS")
	var files: PackedStringArray = []
	_walk("res://", files)
	var literal := RegEx.create_from_string("\"([^\"\\n]{2,400})\"")
	var strings := {}
	for path: String in files:
		if path.get_extension() in CODE_EXT and not _skip_code(path):
			for m: RegExMatch in literal.search_all(FileAccess.get_file_as_string(path)):
				strings[m.get_string(1)] = true
	var blob := "\n".join(PackedStringArray(strings.keys()))
	var prefixes := {}
	var suffixes := {}
	var folders := {}
	var formats: Array[RegEx] = []
	for text: String in strings:
		var tail := text.get_file()
		if tail.length() >= 4 and tail.ends_with("_"):
			prefixes[tail] = true
		if text.begins_with("_") and text.length() >= 4 and not text.contains(" "):
			suffixes[text.get_basename()] = true
		if text.ends_with("/") and text.begins_with("res://assets/"):
			folders[text.trim_suffix("/")] = true
		if text.contains("%") and (text.contains("/") or text.contains("_") or text.contains(".")) and not text.contains(" "):
			var pattern := _format_regex(text)
			if pattern != null:
				formats.append(pattern)
	var queue: Array[String] = []
	var candidates: Array[String] = []
	for path: String in files:
		if _is_excluded(path) and not path.begins_with("res://world/") and not path.begins_with("res://prototype/"):
			continue
		if not path.begins_with("res://assets/") or path.get_extension() == "gd":
			if not _skip_code(path):
				queue.append(path)
			continue
		candidates.append(path)
		if strings.has(path.get_file().get_basename().rstrip("0123456789")) or folders.has(path.get_base_dir()) or _mentioned(path, blob, prefixes, suffixes, formats):
			queue.append(path)
	var used := {}
	while not queue.is_empty():
		var path: String = queue.pop_back()
		if used.has(path):
			continue
		used[path] = true
		if ResourceLoader.exists(path):
			for dep: String in ResourceLoader.get_dependencies(path):
				var dep_path := _dep_path(dep)
				if not dep_path.is_empty() and not used.has(dep_path):
					queue.append(dep_path)
	var unused: PackedStringArray = []
	var by_dir := {}
	var total := 0
	for path: String in candidates:
		if used.has(path) or not ResourceLoader.exists(path):
			continue
		var bytes := _packed_size(path)
		unused.append(path.trim_prefix("res://"))
		total += bytes
		var dir := "/".join(path.trim_prefix("res://").split("/").slice(0, 3))
		by_dir[dir] = int(by_dir.get(dir, 0)) + bytes
	unused.sort()
	print("[unused] asset trong gói=%d · không dùng=%d · %.1f MB" % [candidates.size(), unused.size(), total / 1048576.0])
	var dirs := by_dir.keys()
	dirs.sort_custom(func(a: String, b: String) -> bool: return by_dir[a] > by_dir[b])
	for dir: String in dirs.slice(0, 25):
		print("  %7.2f MB  %s" % [by_dir[dir] / 1048576.0, dir])
	for folder: String in folders:
		print("[unused] giữ cả thư mục (ghép đường dẫn): ", folder)
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(unused) + "\n")
	quit(0)


func _skip_code(path: String) -> bool:
	return SKIP_CODE.any(func(prefix: String) -> bool: return path.begins_with(prefix))


func _mentioned(path: String, blob: String, prefixes: Dictionary, suffixes: Dictionary, formats: Array[RegEx]) -> bool:
	var stem := path.get_file().get_basename()
	if blob.contains(stem):
		return true
	for prefix: String in prefixes:
		if stem.begins_with(prefix):
			return true
	for suffix: String in suffixes:
		if stem.ends_with(suffix):
			return true
	return formats.any(func(r: RegEx) -> bool: return r.search(path) != null)


## "res://a/%s_%d.png" → biểu thức khớp phần đuôi đường dẫn. Bỏ mẫu quá chung ("%s_%s").
func _format_regex(text: String) -> RegEx:
	var fixed := RegEx.create_from_string("%0?\\d*[sd]").sub(text, "", true)
	if fixed.trim_prefix("res://assets/").length() < 4:
		return null
	var out := ""
	var rest := text.trim_prefix("res://")
	var token := RegEx.create_from_string("%0?\\d*[sd]")
	var at := 0
	for m: RegExMatch in token.search_all(rest):
		out += _escape(rest.substr(at, m.get_start() - at)) + ".+"
		at = m.get_end()
	return RegEx.create_from_string("(^|/)" + out + _escape(rest.substr(at)))


func _escape(text: String) -> String:
	return RegEx.create_from_string("([\\\\.+*?\\[^\\]$(){}=!<>|:\\-])").sub(text, "\\$1", true)


## Dung lượng bản đã nhập (bỏ biến thể chỉ dành cho máy tính).
func _packed_size(path: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path + ".import") != OK:
		return FileAccess.open(path, FileAccess.READ).get_length()
	var bytes := 0
	for dest: String in cfg.get_value("deps", "dest_files", []):
		if not dest.contains(".s3tc.") and not dest.contains(".bptc.") and FileAccess.file_exists(dest):
			bytes += FileAccess.open(dest, FileAccess.READ).get_length()
	return bytes
