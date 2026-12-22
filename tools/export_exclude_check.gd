extends SceneTree
## Kiểm exclude_filter của preset export bằng phụ thuộc thật của Godot (ResourceLoader.get_dependencies):
## file bị loại mà một file được giữ cần tới (texture tách từ .glb, scene con, shader…) => in ra để giữ lại.
## Lặp tới điểm bất động (file được giữ lại cũng có phụ thuộc của nó).
## Godot --headless --path . --script res://tools/export_exclude_check.gd -- [preset_name] [out_file]
## Exit 0 nếu không có file nào bị loại nhầm, 1 nếu có.

const SKIP_DIRS := [".godot", ".git", "build", "output"]

var _patterns: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var preset_name: String = args[0] if args.size() > 0 else "Android"
	var out_path: String = args[1] if args.size() > 1 else ""
	if not _load_patterns(preset_name):
		push_error("[export_check] không tìm thấy preset " + preset_name)
		quit(2)
		return
	var files: PackedStringArray = []
	_walk("res://", files)
	var excluded := {}
	var kept: Array[String] = []
	for path: String in files:
		if _is_excluded(path):
			excluded[path] = true
		else:
			kept.append(path)
	var must_keep := {}
	var queue: Array[String] = kept.duplicate()
	var seen := {}
	while not queue.is_empty():
		var path: String = queue.pop_back()
		if seen.has(path):
			continue
		seen[path] = true
		if not ResourceLoader.exists(path):
			continue
		for dep: String in ResourceLoader.get_dependencies(path):
			var dep_path := _dep_path(dep)
			if dep_path.is_empty():
				continue
			if excluded.has(dep_path) and not must_keep.has(dep_path):
				must_keep[dep_path] = path
				queue.append(dep_path)
	var lines: PackedStringArray = []
	for path: String in must_keep:
		lines.append("%s\t<- %s" % [path, must_keep[path]])
	lines.sort()
	print("[export_check] preset=%s files=%d excluded=%d kept=%d wrongly_excluded=%d" % [
		preset_name, files.size(), excluded.size(), kept.size(), must_keep.size()])
	for line: String in lines.slice(0, 40):
		print("  " + line)
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			for path: String in must_keep:
				f.store_line(path.trim_prefix("res://"))
	quit(0 if must_keep.is_empty() else 1)


func _load_patterns(preset_name: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") != OK:
		return false
	for section: String in cfg.get_sections():
		if section.count(".") == 1 and str(cfg.get_value(section, "name", "")) == preset_name:
			for raw: String in str(cfg.get_value(section, "exclude_filter", "")).split(","):
				var pattern := raw.strip_edges()
				if not pattern.is_empty():
					_patterns.append(pattern)
			return true
	return false


func _is_excluded(path: String) -> bool:
	var rel := path.trim_prefix("res://")
	for pattern: String in _patterns:
		if rel.matchn(pattern) or path.matchn(pattern):
			return true
	return false


## "uid://x::Type::res://a/b.png", "res://a/b.png::Type" hoặc "res://a/b.png" -> "res://a/b.png".
func _dep_path(dep: String) -> String:
	var at := dep.rfind("res://")
	if at < 0:
		if dep.begins_with("uid://"):
			var id := ResourceUID.text_to_id(dep.get_slice("::", 0))
			return ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
		return ""
	var path := dep.substr(at)
	var cut := path.find("::")
	return path.substr(0, cut) if cut >= 0 else path


func _walk(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.include_hidden = false
	for sub: String in dir.get_directories():
		if sub in SKIP_DIRS or sub.begins_with("."):
			continue
		_walk(dir_path.path_join(sub), out)
	for file: String in dir.get_files():
		if file.ends_with(".import") or file.ends_with(".uid"):
			continue
		out.append(dir_path.path_join(file))
