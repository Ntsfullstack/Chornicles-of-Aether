extends SceneTree
## Run with a rendering window, then import the three PNGs.
## godot --path . --script res://tools/render_world_map.gd

const MapArea := preload("res://prototype/map_area.gd")
const MainScene := preload("res://prototype/prototype_main.tscn")
const PIXELS_PER_METER := 24.0

func _initialize() -> void:
    SaveSystem.enabled = false
    _render.call_deferred()

func _render() -> void:
    if DisplayServer.get_name() == "headless":
        push_error("World map capture requires a rendering window.")
        quit(1)
        return
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MapArea.DIR))
    if error != OK:
        push_error("Cannot create world map image directory: %s" % error_string(error))
        quit(1)
        return
    for region_id in ["r0_village", "r1_forest", "dungeon_lighthouse"]:
        error = await _capture(region_id)
        if error != OK:
            push_error("World map capture failed: %s" % error_string(error))
            quit(1)
            return
    quit(0)

func _capture(region_id: String) -> Error:
    var world := WorldData.new()
    var dungeon: bool = region_id == "dungeon_lighthouse"
    var bounds := MapArea.BOUNDS_DUNGEON if dungeon else world.region_bounds(region_id)
    var viewport := SubViewport.new()
    viewport.own_world_3d = true
    var density := 10.0 if region_id == "r1_forest" else PIXELS_PER_METER
    viewport.size = Vector2i(bounds.size * density)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)

    var scene: Node = MainScene.instantiate()
    scene.set_meta("capture_region", region_id)
    viewport.add_child(scene)
    for node in scene.find_children("*", "Label3D", true, false):
        (node as Label3D).hide()
    for npc: Dictionary in scene.npcs:
        (npc.node as Node3D).hide()
    scene.world_environment.fog_enabled = false
    scene.world_environment.ambient_light_energy = 0.65
    scene.sun_light.rotation_degrees = Vector3(-70, -28, 0)

    var center := bounds.get_center()
    var origin: Vector3 = scene.DUNGEON_ORIGIN if dungeon else Vector3.ZERO
    var camera: Camera3D = scene.camera_rig
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.size = bounds.size.y
    camera.position = origin + Vector3(center.x, 48.0, center.y)
    camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
    await process_frame
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    var path := MapArea.IMAGE_DUNGEON if dungeon else (MapArea.IMAGE_R1 if region_id == "r1_forest" else MapArea.IMAGE_VILLAGE)
    var error := image.save_png(ProjectSettings.globalize_path(path)) if image != null else ERR_CANT_CREATE
    viewport.queue_free()
    if error == OK:
        print("[world_map_capture] ", path, " ", bounds)
    return error
