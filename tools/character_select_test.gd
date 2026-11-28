extends SceneTree

func _initialize() -> void:
	var select := CharacterSelect.open(root, "mage")
	await process_frame
	print("[character_select] cards=", select.cards.get_child_count(), " selected=", select.selected_id)
	if select.cards.get_child_count() != CharacterDB.ORDER.size() or select.selected_id != "mage":
		push_error("character select did not build all class cards")
		quit(1)
		return
	select._select("barbarian")
	print("[character_select] changed=", select.selected_id)
	if select.selected_id != "barbarian":
		push_error("character select did not change profile")
		quit(1)
		return
	quit(0)
