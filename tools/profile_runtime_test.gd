extends SceneTree

func _initialize() -> void:
	SaveSystem.enabled = false
	var router := root.get_node_or_null("Router")
	if router != null:
		router.params = {"character_id": "mage"}
	var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	print("[profile_runtime] id=", scene.selected_character_id, " stats=", scene.char_stats.character_id, " weapon=", scene._shown_weapon.id)
	if scene.selected_character_id != "mage" or scene.char_stats.character_id != "mage" or scene._shown_weapon.id != "class_staff":
		push_error("selected profile did not reach runtime")
		quit(1)
		return
	quit(0)
