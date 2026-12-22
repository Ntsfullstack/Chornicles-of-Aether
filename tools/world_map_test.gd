extends SceneTree

const MainScene := preload("res://prototype/prototype_main.tscn")
const MapArea := preload("res://prototype/map_area.gd")
const START := Vector3(0, 0.65, 8)
const EXPLORED := Vector3(15, 0.65, -18)

func _initialize() -> void:
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-world-map-%d.json" % OS.get_process_id())
    _run.call_deferred()

func _run() -> void:
    var router := root.get_node_or_null("Router")
    if router != null:
        router.params = {"character_id": "rogue"}
    SaveSystem.save({"stats": {}})
    var game: Node = MainScene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    if not game.village_map.explored(START) or not game.village_map.explored(EXPLORED):
        _fail("Village hub should always be fully revealed")
        return
    var forest_site: Vector3 = game.world_data.poi_position("meteor_crater")
    var gate: Vector3 = game.world_data.poi_position("lighthouse_gate")
    if game.r1_map.explored(forest_site) or game.r1_map.explored(gate):
        _fail("A legacy save should start with the forest unexplored")
        return
    if game.dungeon_map.explored(game.DUNGEON_ORIGIN + Vector3(0, 0, -4)):
        _fail("Dungeon should start hidden under fog")
        return
    var map_button: Button = game.hud_root.find_child("Map", true, false) as Button
    if map_button == null:
        _fail("HUD map button is missing")
        return
    map_button.pressed.emit()
    await process_frame
    var map: PrototypeWorldMap = game.world_map
    if map == null or map.close_button.size.x < 88 or map.close_button.size.y < 88:
        _fail("World map or its touch-sized close button is missing")
        return
    var map_area: Rect2 = map._surface.get_rect()
    if not Rect2(Vector2.ZERO, map_area.size).has_point(map.marker_position(START)) \
            or not map._marker_visible(Vector3(-6, 0, 5), &"npc") \
            or map._marker_visible(Vector3(100, 0, 100), &"quest"):
        _fail("Marker placement or fog visibility is wrong")
        return
    var forest_tab: Button = map._tabs.get_node("r1_forest")
    var dungeon_tab: Button = map._tabs.get_node("dungeon_lighthouse")
    var village_tab: Button = map._tabs.get_node("r0_village")
    var coast_tab: Button = map._tabs.get_node_or_null("r2_coast") as Button
    if coast_tab == null:
        _fail("Coast tab missing")
        return
    forest_tab.pressed.emit()
    if map.area != game.r1_map or map._marker_visible(gate, &"gate") or not map._marker_visible(gate, &"quest"):
        _fail("Forest tab did not switch bounds and apply the R1 fog")
        return
    dungeon_tab.pressed.emit()
    if map.area != game.dungeon_map:
        _fail("Dungeon tab did not switch to the relocated dungeon")
        return
    village_tab.pressed.emit()
    if map.area != game.village_map:
        _fail("Village tab could not be reselected")
        return
    coast_tab.pressed.emit()
    if map.area != game.r2_map:
        _fail("Coast tab did not switch to R2")
        return
    var pointer := map.close_button.get_global_rect().get_center()
    _click(pointer, true)
    _click(pointer, false)
    if is_instance_valid(game.world_map):
        _fail("Pointer click did not close the map")
        return
    await process_frame
    map_button.pressed.emit()
    await process_frame
    map = game.world_map
    map.close_button.grab_focus()
    var cancel := InputEventKey.new()
    cancel.keycode = KEY_ESCAPE
    cancel.pressed = true
    root.push_input(cancel)
    if is_instance_valid(game.world_map):
        _fail("ESC did not close the map while the close button held focus")
        return
    await process_frame
    map_button.pressed.emit()
    await process_frame
    var outside := InputEventScreenTouch.new()
    outside.position = Vector2(3, 3)
    outside.pressed = true
    root.push_input(outside)
    if is_instance_valid(game.world_map):
        _fail("Touching the backdrop did not close the map")
        return
    outside.pressed = false
    root.push_input(outside)

    game.player.global_position = forest_site + Vector3.UP
    game._load_forest_floor()
    await process_frame
    await process_frame
    if game.minimap._area != game.r1_map or not game.r1_map.explored(forest_site):
        _fail("The minimap did not follow the player into R1")
        return
    var coast_site: Vector3 = game.world_data.poi_position("coast_fishing")
    game.player.global_position = coast_site + Vector3.UP
    game._load_forest_floor()
    await process_frame
    if game.minimap._area != game.r2_map or not game.r2_map.explored(coast_site):
        _fail("The minimap did not follow the player into R2")
        return
    game.player.global_position = forest_site + Vector3.UP
    game._load_forest_floor()
    await process_frame
    var dungeon_site: Vector3 = game.DUNGEON_ORIGIN + Vector3(0, 0, -4)
    game.dungeon_map.reveal(dungeon_site)
    game._save_game()
    game.queue_free()
    await process_frame
    var reload: Node = MainScene.instantiate()
    root.add_child(reload)
    if not reload.village_map.explored(EXPLORED) or not reload.dungeon_map.explored(dungeon_site) \
            or not reload.r1_map.explored(forest_site) or reload.r1_map.explored(gate) \
            or not reload.r2_map.explored(coast_site):
        _fail("SaveSystem did not reload the region exploration masks")
        return
    if reload.player.global_position.distance_to(forest_site) > 2.0:
        _fail("Forest save did not restore the player in the loaded chunk")
        return
    if reload.dungeon_map.explored(EXPLORED):
        _fail("Dungeon exploration leaked into village coordinates")
        return
    SaveSystem.wipe()
    print("[world_map] four tabs, minimap, fog, forest resume, close button, ESC and backdrop passed")
    quit(0)

func _click(at: Vector2, pressed: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = at
    event.pressed = pressed
    root.push_input(event, true)

func _fail(message: String) -> void:
    SaveSystem.wipe()
    push_error(message)
    quit(1)
