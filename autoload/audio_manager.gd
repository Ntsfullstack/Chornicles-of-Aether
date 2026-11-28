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
	# Mọi Button trong game kêu "click" khi bấm (không cần gắn từng nút).
	get_tree().node_added.connect(_on_node_added)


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


# ---------- Sự kiện âm thanh (data/audio.json) ----------
# Nhạc theo vùng:   AudioManager.play_area(&"forest")
# Âm 3D có vị trí:  AudioManager.sfx(&"hit_bone", enemy.global_position)
# Âm giao diện:     AudioManager.ui(&"ui_click")
const AUDIO_DATA := "res://data/audio.json"
const POOL_3D := 16

var _area_music: Dictionary = {}
var _events: Dictionary = {}
var _streams: Dictionary = {}
var _last_played: Dictionary = {}
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _next_3d := 0
var _next_ui := 0
var _area := &""


func _enter_tree() -> void:
	if FileAccess.file_exists(AUDIO_DATA):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(AUDIO_DATA))
		if parsed is Dictionary:
			var data: Dictionary = parsed
			_area_music = data.get("music", {})
			_events = data.get("events", {})
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.max_distance = 32.0
		p.unit_size = 7.0
		add_child(p)
		_pool_3d.append(p)


func play_area(area: StringName, fade := 1.6) -> void:
	if area == _area:
		return
	_area = area
	var path := str(_area_music.get(String(area), ""))
	if path.is_empty():
		return
	play_music(path, fade)


func current_area() -> StringName:
	return _area


## Phát một lần (jingle/stinger) đè lên nhạc nền, không đổi vùng.
func stinger(area: StringName) -> void:
	var path := str(_area_music.get(String(area), ""))
	if not path.is_empty():
		_play_2d(_cached(path), 0.0, 0.0)


func sfx(event: StringName, at: Vector3) -> void:
	var stream := _pick(event)
	if stream == null:
		return
	var p := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % POOL_3D
	var info: Dictionary = _events[String(event)]
	p.stream = stream
	p.global_position = at
	p.volume_db = float(info.get("volume_db", 0.0))
	var jitter := float(info.get("pitch_jitter", 0.06))
	p.pitch_scale = 1.0 + randf_range(-jitter, jitter)
	p.play()


func ui(event: StringName) -> void:
	var stream := _pick(event)
	if stream == null:
		return
	var info: Dictionary = _events[String(event)]
	_play_2d(stream, float(info.get("volume_db", 0.0)), float(info.get("pitch_jitter", 0.04)))


func _play_2d(stream: AudioStream, volume_db: float, jitter: float) -> void:
	if stream == null:
		return
	var p := _sfx_pool[_next_ui]
	_next_ui = (_next_ui + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-jitter, jitter)
	p.play()


func _pick(event: StringName) -> AudioStream:
	var key := String(event)
	if not _events.has(key):
		return null
	var info: Dictionary = _events[key]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(key, -99.0)) < float(info.get("cooldown", 0.03)):
		return null
	_last_played[key] = now
	var files: Array = info.get("files", [])
	if files.is_empty():
		return null
	return _cached(str(files.pick_random()))


func _cached(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path] as AudioStream


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sound"):
		(node as BaseButton).pressed.connect(func(): ui(&"ui_click"))
