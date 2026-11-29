extends SceneTree
## Run with a rendering window, then import the three PNGs.
## godot --path . --script res://tools/render_world_map.gd -- r0_village
## godot --headless --path . --script res://tools/render_world_map.gd -- --validate r0_village

const MapArea := preload("res://prototype/map_area.gd")
const MainScene := preload("res://prototype/prototype_main.tscn")
const PIXELS_PER_METER := 24.0
const REGIONS := ["r0_village", "r1_forest", "r2_coast", "dungeon_lighthouse"]

func _initialize() -> void:
    SaveSystem.enabled = false
    _render.call_deferred()

func _render() -> void:
    var args := OS.get_cmdline_user_args()
    var validate := args.has("--validate")
    var selected := PackedStringArray()
    for arg: String in args:
        if arg == "--validate":
            continue
        if arg not in REGIONS:
            push_error("Unknown map region: " + arg)
            quit(1)
            return
        selected.append(arg)
    if selected.is_empty():
        selected = PackedStringArray(REGIONS)
    if DisplayServer.get_name() == "headless" and not validate:
        push_error("World map PNG capture requires a rendering window.")
        quit(1)
        return
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    if not validate:
        var directory := ProjectSettings.globalize_path(MapArea.DIR)
        var directory_error := DirAccess.make_dir_recursive_absolute(directory)
        if directory_error != OK:
            push_error("Cannot create world map image directory: %s" % error_string(directory_error))
            quit(1)
            return
    for region_id: String in selected:
        var error: Error = await _capture(region_id, validate)
        if error != OK:
            push_error("World map capture failed: %s" % error_string(error))
            quit(1)
            return
    quit(0)

func _capture(region_id: String, validate: bool) -> Error:
    var world := WorldData.new()
    var dungeon: bool = region_id == "dungeon_lighthouse"
    var origin := world.region_origin(region_id)
    var bounds := MapArea.new(dungeon, origin, world, region_id).bounds
    var viewport := SubViewport.new()
    viewport.own_world_3d = true
    var density := 10.0 if region_id in ["r1_forest", "r2_coast"] else PIXELS_PER_METER
    viewport.size = Vector2i(bounds.size * density)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)

    var scene: Node = MainScene.instantiate()
    scene.set_meta("capture_region", region_id)
    viewport.add_child(scene)
    for node in scene.find_children("*", "Label3D", true, false):
        (node as Label3D).hide()
    if region_id == "r0_village":
        for resident: Node3D in scene.village_root.residents:
            resident.hide()
    scene.world_environment.fog_enabled = false
    scene.world_environment.ambient_light_energy = 0.65
    scene.sun_light.rotation_degrees = Vector3(-70, -28, 0)

    var center := bounds.get_center()
    var camera: Camera3D = scene.camera_rig
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.size = bounds.size.y
    camera.position = origin + Vector3(center.x, 48.0, center.y)
    camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
    if validate:
        var valid := camera.is_current() and viewport.size.x > 0 and viewport.size.y > 0
        if region_id == "r0_village":
            valid = valid and scene.village_root.residents.size() >= 12 and scene.village_map.features.size() > 0
        viewport.free()
        print("[world_map_capture] validate ", region_id, " ", bounds, " ok=", valid)
        return OK if valid else ERR_INVALID_DATA
    await process_frame
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    var path := MapArea.IMAGE_DUNGEON if dungeon else (MapArea.IMAGE_R2 if region_id == "r2_coast" else (MapArea.IMAGE_R1 if region_id == "r1_forest" else MapArea.IMAGE_VILLAGE))
    var error := image.save_png(ProjectSettings.globalize_path(path)) if image != null else ERR_CANT_CREATE
    viewport.queue_free()
    if error == OK:
        print("[world_map_capture] ", path, " ", bounds)
    return error
