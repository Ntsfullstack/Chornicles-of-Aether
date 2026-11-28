extends SceneTree
## Kiểm tra âm thanh (headless): mọi file trong data/audio.json load được, play_area/sfx/ui không lỗi,
## cooldown chặn chồng tiếng, nhạc vùng có bật lặp.
func _initialize() -> void:
    _run.call_deferred()
func _fail(msg: String) -> void:
    push_error(msg)
    quit(1)
func _run() -> void:
    await process_frame
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
    var missing: Array = []
    var count := 0
    for area: String in data["music"]:
        var path: String = data["music"][area]
        var stream := load(path) as AudioStream
        if stream == null:
            missing.append(path)
            continue
        count += 1
        if area in ["menu", "village", "forest", "dungeon", "boss"]:
            var loops := false
            if stream is AudioStreamWAV:
                loops = (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
            elif stream is AudioStreamMP3:
                loops = (stream as AudioStreamMP3).loop
            elif stream is AudioStreamOggVorbis:
                loops = (stream as AudioStreamOggVorbis).loop
            if not loops:
                _fail("Nhạc vùng không lặp: %s (%s)" % [area, path])
                return
    for event: String in data["events"]:
        for path: String in data["events"][event]["files"]:
            if load(path) == null:
                missing.append(path)
            else:
                count += 1
    if not missing.is_empty():
        _fail("Thiếu file âm thanh: %s" % str(missing))
        return
    var am: Node = root.get_node("/root/AudioManager")
    am.play_area(&"forest")
    am.play_area(&"dungeon")
    if am.current_area() != &"dungeon":
        _fail("play_area không đổi vùng")
        return
    am.sfx(&"hit_flesh", Vector3.ZERO)
    var before: int = am._next_3d
    am.sfx(&"hit_flesh", Vector3.ZERO)
    if am._next_3d != before:
        _fail("Cooldown không chặn tiếng chồng")
        return
    am.ui(&"ui_click")
    am.stinger(&"victory")
    print("[audio] ok files=", count, " events=", data["events"].size())
    quit(0)
