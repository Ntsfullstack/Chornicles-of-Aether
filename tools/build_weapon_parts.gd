extends SceneTree

func _initialize() -> void:
	var output: String = "res://assets/weapons/parts"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var count: int = 0
	for file: String in DirAccess.get_files_at(WeaponParts.MODEL_ROOT):
		if file.get_extension() != "gltf":
			continue
		var path: String = WeaponParts.model_path(file)
		var mesh: ArrayMesh = WeaponParts.extract(path)
		if mesh == null or ResourceSaver.save(mesh, WeaponParts.cache_path(path), ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Cannot cache " + file)
			quit(1)
			return
		count += 1
	print("[weapon_parts] cached %d models" % count)
	quit()
