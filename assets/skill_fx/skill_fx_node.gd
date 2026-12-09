class_name SkillFxNode
extends Node3D
## Gốc của mọi asset hiệu ứng kỹ năng trong assets/skill_fx/scenes/.
## Tự chạy vòng đời 3 pha: bùng mở (overshoot nhanh) -> duy trì -> tan (instance uniform "progress" 0 = hiện rõ, 1 = tan hết),
## xoay, bay lên, di chuyển về phía trước (-Z cục bộ), quay mặt về camera.
## lifetime <= 0: tồn tại tới khi gọi dismiss() (vùng duy trì, aura, khiên, totem).

@export var lifetime: float = 0.8
@export var grow_time: float = 0.12
@export var start_scale: float = 0.6
@export var end_scale: float = 1.0
@export var overshoot: float = 0.08 ## độ nảy nhẹ ở pha bùng mở (0 = tắt)
@export var fade_start: float = 0.55 ## tỉ lệ lifetime bắt đầu tan
@export var fade_time: float = 0.35 ## dùng khi lifetime <= 0 và gọi dismiss()
@export var spin_speed: float = 0.0 ## rad/s quanh trục Y
@export var rise_speed: float = 0.0 ## m/s
@export var travel_speed: float = 0.0 ## m/s theo -Z cục bộ (vệt chém bay, đạn)
## Hướng bay cố định (toàn cục). Khác 0 thì bay theo hướng này thay vì -Z cục bộ: billboard/tilt
## xoay node nên -Z cục bộ có thể chĩa về camera hoặc lên trời.
var travel_dir := Vector3.ZERO
@export var appear_from_progress: bool = false ## gai/pha lê mọc lên: progress 1 -> 0 trong grow_time
@export var billboard: bool = false
@export var bob_amplitude: float = 0.0
@export var category: String = ""

var tint := Color(1, 1, 1, 1)
var _t := 0.0
var _dismiss_at := -1.0
var _geoms: Array[GeometryInstance3D] = []
var _particles: Array[CPUParticles3D] = []
var _bob_prev := 0.0
var _particles_stopped := false

func _ready() -> void:
	refresh_geoms()
	_apply(0.0)

## Quét lại các GeometryInstance3D/CPUParticles3D con (dùng cho spirit:* dựng con sau add_child).
func refresh_geoms() -> void:
	_geoms.clear()
	_particles.clear()
	_particles_stopped = false
	for node in find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_geoms.append(g)
		if g is CPUParticles3D:
			var cp := g as CPUParticles3D
			_particles.append(cp)
			if cp.one_shot:
				cp.restart()
			cp.emitting = true
	set_tint(tint)

func set_tint(color: Color) -> void:
	tint = color
	for g in _geoms:
		if is_instance_valid(g) and not g.has_meta("custom_tint"):
			g.set_instance_shader_parameter("tint", color)

## Bắt đầu tan ngay (cho hiệu ứng duy trì) rồi tự xoá.
func dismiss() -> void:
	if _dismiss_at < 0.0:
		_dismiss_at = _t
		_stop_looping_particles()

func _stop_looping_particles() -> void:
	if _particles_stopped:
		return
	_particles_stopped = true
	for cp in _particles:
		if is_instance_valid(cp) and not cp.one_shot:
			cp.emitting = false

func _process(delta: float) -> void:
	_t += delta
	if spin_speed != 0.0:
		rotate_object_local(Vector3.UP, spin_speed * delta)
	if travel_speed != 0.0:
		if travel_dir != Vector3.ZERO:
			global_position += travel_dir * travel_speed * delta
		else:
			translate_object_local(Vector3.FORWARD * travel_speed * delta)
	# Dịch tương đối (vị trí được đặt SAU add_child nên không lưu toạ độ gốc).
	var bob := sin(_t * 3.0) * bob_amplitude
	position.y += rise_speed * delta + bob - _bob_prev
	_bob_prev = bob
	if billboard:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:
			var to_cam := cam.global_position - global_position
			to_cam.y = 0.0
			if to_cam.length_squared() > 0.0001:
				global_basis = Basis.looking_at(-to_cam.normalized(), Vector3.UP).scaled(global_basis.get_scale())
	_apply(delta)

func _apply(_delta: float) -> void:
	var grow := clampf(_t / maxf(grow_time, 0.001), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - grow, 3.0)
	# Pha bùng mở (anticipation / overshoot nhẹ): bật mạnh rồi ổn định ở end_scale
	var s := lerpf(start_scale, end_scale, eased)
	if overshoot > 0.0 and not appear_from_progress and grow < 1.0 and absf(end_scale - start_scale) > 0.001:
		var bump := sin(grow * PI) * (1.0 - grow * 0.35) * overshoot * end_scale
		s += bump
	scale = Vector3.ONE * maxf(s, 0.001)
	var progress := 0.0
	if appear_from_progress and grow < 1.0:
		progress = 1.0 - eased
	if lifetime > 0.0:
		var fade_from := lifetime * fade_start
		if _t > fade_from:
			progress = clampf((_t - fade_from) / maxf(lifetime - fade_from, 0.001), 0.0, 1.0)
			if progress > 0.12:
				_stop_looping_particles()
		if _t >= lifetime:
			queue_free()
			return
	elif _dismiss_at >= 0.0:
		progress = clampf((_t - _dismiss_at) / maxf(fade_time, 0.001), 0.0, 1.0)
		if progress >= 1.0:
			queue_free()
			return
	for g in _geoms:
		if is_instance_valid(g):
			g.set_instance_shader_parameter("progress", progress)
