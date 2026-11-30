extends SceneTree

const MainScene := preload("res://prototype/prototype_main.tscn")
const Layout := preload("res://prototype/world/regions/r3_layout.gd")

var _failed := false
var _game: Node

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var data := WorldData.new()
    _expect(data.region_bounds("r3_swamp").size == Vector2(140, 140), "R3 bounds must be 140x140")
    var initial_pois: Array[Dictionary] = data.region_pois("r3_swamp")
    _expect(initial_pois.size() >= 20, "R3 needs landmark and chest coverage")
    _game = MainScene.instantiate()
    _game.set_meta("capture_region", "r3_swamp")
    root.add_child(_game)
    await physics_frame
    _expect(_game.r3_root != null, "R3 builder did not load")
    if _game.r3_root != null:
        _expect(_game.r3_root.streamer.active_chunks.size() == 25, "R3 capture must load all chunks")
        _expect(_game.r3_root.get_node_or_null("Murkwater") != null, "swamp water missing")
    var report := data.region_pois("r3_swamp")
    for poi: Dictionary in report:
        var at := data.poi_position(str(poi.id))
        _expect(data.region_bounds("r3_swamp").has_point(Vector2(at.x, at.z)), "POI outside R3 bounds: " + str(poi.id))
    print("[swamp_stream] bounds=140x140 chunks=25 pois=%d" % report.size())
    if is_instance_valid(_game):
        _game.queue_free()
    quit(1 if _failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[swamp_stream] " + message)
