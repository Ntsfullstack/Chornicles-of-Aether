extends SceneTree
## Chạy:  godot --headless --path . --script res://tools/build_theme.gd
## Sinh ra res://ui/theme/fantasy_theme.tres từ ThemeBuilder.


func _initialize() -> void:
	var theme := ThemeBuilder.build()
	var err := ResourceSaver.save(theme, "res://ui/theme/fantasy_theme.tres")
	if err == OK:
		print("[build_theme] Saved res://ui/theme/fantasy_theme.tres")
	else:
		push_error("[build_theme] Save failed: %s" % err)
	quit()
