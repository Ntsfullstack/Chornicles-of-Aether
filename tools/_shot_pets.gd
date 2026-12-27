extends SceneTree
## Ảnh thú đồng hành trong game (thú hoang ở vài vùng, con đi theo, popup). Cần cửa sổ, dùng hồ sơ riêng:
##   godot --path . --resolution 1280x720 --script res://tools/_shot_pets.gd -- <thư mục ảnh> <id thú>...

const Pets := preload("res://prototype/rpg/pets_db.gd")
var folder: String


func _initialize() -> void:
	create_timer(80.0).timeout.connect(quit)
	folder = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _snap(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(shot + ".png"))


func _run() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("shot-pets-%d.json" % OS.get_process_id())
	SaveSystem.account_set("pets", {})
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 5:
		await process_frame
	game.quest_manager.from_dict({"states": {"ch0_opening": "rewarded", "ch1_boss": "rewarded"}})
	for id: String in OS.get_cmdline_user_args().slice(1):
		var at: Vector3 = game.pets.wild[id].global_position
		game.player.global_position = at + Vector3(-2.6, 0.4, 1.4)
		game._load_forest_floor()
		game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
		await create_timer(1.8).timeout
		game.player.health = game.player.max_health
		await _snap("wild_" + id)
		if id == "shiba":
			game.pets.offer(id)
			await create_timer(0.5).timeout
			await _snap("friend")
	var owned: Dictionary = {"shiba": 60, "fox": 20, "sea_slime": 4, "alpaca": 170, "husky": 0}
	SaveSystem.account_set("pets", {"owned": owned, "tamed": {"wisp": 2}, "active": "fox"})
	game.pets.sync()
	for food: String in ["food_mushroom", "food_apple", "food_bread", "food_cheese"]:
		game.char_stats.add_item(ItemDB.get_item(food), 7)
	var popup: ModalPopup = load("res://prototype/ui/pets_popup.gd").open(game)
	await create_timer(0.8).timeout
	await _snap("popup")
	(popup.body.find_child("Pet_wisp", true, false) as Button).pressed.emit()
	await create_timer(0.3).timeout
	await _snap("popup_locked")
	quit()
