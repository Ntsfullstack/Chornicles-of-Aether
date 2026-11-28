extends Node
## Quản lý nhạc nền (crossfade) và hiệu ứng âm thanh.
## Thêm file vào res://assets/audio/ rồi gọi AudioManager.play_music("res://assets/audio/bgm_home.ogg").

const BUSES := ["Music", "SFX", "Voice"]

var _music_a := AudioStreamPlayer.new()
var _music_b := AudioStreamPlayer.new()
var _active: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	for p in [_music_a, _music_b]:
		p.bus = "Music"
		add_child(p)
	_active = _music_a
	for i in 6:
		var s := AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		_sfx_pool.append(s)
	GameState.settings_changed.connect(apply_volumes)
	apply_volumes()


func apply_volumes() -> void:
	_set_bus("Music", GameState.get_setting("music"))
	_set_bus("SFX", GameState.get_setting("sfx"))
	_set_bus("Voice", GameState.get_setting("voice"))


func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


func play_music(path: String, fade := 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if _active.stream == stream and _active.playing:
		return
	var next := _music_b if _active == _music_a else _music_a
	next.stream = stream
	next.volume_db = -40.0
	next.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(next, "volume_db", 0.0, fade)
	tw.tween_property(_active, "volume_db", -40.0, fade)
	tw.chain().tween_callback(_active.stop)
	_active = next


func play_sfx(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	for s in _sfx_pool:
		if not s.playing:
			s.stream = load(path)
			s.play()
			return
