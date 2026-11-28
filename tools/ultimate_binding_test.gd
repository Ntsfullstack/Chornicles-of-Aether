extends SceneTree
## Nút ULTI của mọi class phải gắn vào chiêu cuối (kind active, vị trí cuối trong hồ sơ class).
##   godot --headless --path . --script res://tools/ultimate_binding_test.gd
func _initialize() -> void:
	var ok := true
	for id in CharacterDB.ORDER:
		var st := CharacterStats.new()
		if st.has_method("configure_character"):
			st.configure_character(id)
		else:
			st.character_id = id
		var p := PrototypePlayer.new()
		p.bind_stats(st)
		var ult := p.skill_id_for_button("ultimate")
		var expected: String = CharacterDB.get_def(id).skills[4]
		var kind: String = str(st.skill_definition(ult).get("kind", "?"))
		print("[ult_binding] %s ult=%s kind=%s expected=%s" % [id, ult, kind, expected])
		ok = ok and ult == expected
		p.free()
	print("[ult_binding] %s" % ("ok" if ok else "FAIL"))
	quit(0 if ok else 1)
