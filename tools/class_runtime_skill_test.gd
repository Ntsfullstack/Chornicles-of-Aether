extends SceneTree

func _initialize() -> void:
	SaveSystem.enabled = false
	var router := root.get_node_or_null("Router")
	if router != null:
		router.params = {"character_id": "mage"}
	var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	print("[runtime_skills] buttons=", scene.player.active_skill_ids)
	if scene.player.active_skill_ids[0] != "fire_bolt" or scene.player.skill_id_for_button("ultimate") != "lighthouse_fall":
		push_error("runtime skill buttons did not use class tree")
		quit(1)
		return
	if not scene.player.can_cast("fire_bolt"):
		push_error("class skill could not cast with class mana/cooldown data")
		quit(1)
		return
	quit(0)
