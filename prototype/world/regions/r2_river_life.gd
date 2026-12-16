extends Node3D
## Sự sống trên Sông Cửa Biển (R2): đàn vịt bơi theo vòng, cá koi lượn dưới mặt hồ nguồn, cá thu
## thỉnh thoảng nhảy khỏi mặt nước (gợn sóng), ếch ngồi trên lá súng.
## Vịt / vịt con / koi mỗi loại một MultiMesh (3 draw call); chỉ cập nhật khi camera ở gần.

const Layout := preload("res://prototype/world/regions/r2_layout.gd")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const VFX := preload("res://prototype/vfx.gd")
const DIR := "res://assets/custom/environment/river/"
const FISH := "res://assets/quaternius/pirate/Prop_Fish_Mackerel.gltf"
const FROG := "res://assets/summons_src/quaternius_frog.glb"
const ACTIVE_RANGE := 70.0
const DUCK_SCALE := 2.2
const DUCKLING_GAP := 0.75

## Mỗi đàn: đường vòng kín (điểm XZ), tốc độ m/s, số vịt con.
var _flocks: Array[Dictionary] = []
var _koi: Array[Dictionary] = []
var _ducks: MultiMesh
var _ducklings: MultiMesh
var _koi_mesh: MultiMesh
var _fish: Node3D
var _fish_timer: float = 2.0
var _fish_jump: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
var _center: Vector3

func setup(river_center_z: Callable) -> Node3D:
    name = "RiverLife"
    _rng.seed = 7313
    var spring: Vector2 = Layout.RIVER_SPRING
    _center = Vector3(124.0, Layout.WATER_Y, 18.0)
    # Đàn 1: vòng quanh hồ nguồn.
    var pond: PackedVector2Array = []
    for i: int in 40:
        var a: float = TAU * float(i) / 40.0
        pond.append(spring + Vector2(cos(a) * 3.3, sin(a) * 2.6))
    _flocks.append(_flock(pond, 0.42, 3))
    # Đàn 2: bơi dọc khúc sông giữa (đi bờ này, về bờ kia, quay đầu ở hai đầu).
    _flocks.append(_flock(_river_loop(river_center_z, 107.0, 124.0, 1.1), 0.5, 3))
    # Cặp vịt gần cửa sông.
    _flocks.append(_flock(_river_loop(river_center_z, 136.5, 143.5, 1.4), 0.36, 0, 2))
    _ducks = _multimesh("duck", _count_adults())
    _ducklings = _multimesh("duckling", _count_ducklings())
    for i: int in 4:
        _koi.append({"r": 1.3 + 0.55 * float(i), "speed": 0.35 + 0.08 * float(i), "phase": float(i) * 1.7,
            "dir": 1.0 if i % 2 == 0 else -1.0})
    _koi_mesh = _multimesh("koi", _koi.size())
    _fish = _load_fish()
    _add_frog(spring)
    _update(0.0)
    return self

func _flock(path: PackedVector2Array, speed: float, babies: int, adults: int = 1) -> Dictionary:
    var lengths: PackedFloat32Array = [0.0]
    for i: int in path.size():
        lengths.append(lengths[i] + path[i].distance_to(path[(i + 1) % path.size()]))
    return {"path": path, "lengths": lengths, "speed": speed, "babies": babies, "adults": adults,
        "offset": _rng.randf_range(0.0, lengths[lengths.size() - 1])}

func _river_loop(center_z: Callable, x0: float, x1: float, lateral: float) -> PackedVector2Array:
    var points: PackedVector2Array = []
    var steps: int = 16
    for i: int in steps + 1:
        var x: float = lerpf(x0, x1, float(i) / float(steps))
        points.append(Vector2(x, float(center_z.call(x)) + lateral))
    for i: int in range(1, 6):
        var a: float = PI * 0.5 - PI * float(i) / 6.0
        points.append(Vector2(x1 + cos(a) * lateral * 0.9, float(center_z.call(x1)) + sin(a) * lateral))
    for i: int in steps + 1:
        var x: float = lerpf(x1, x0, float(i) / float(steps))
        points.append(Vector2(x, float(center_z.call(x)) - lateral))
    for i: int in range(1, 6):
        var a: float = -PI * 0.5 - PI * float(i) / 6.0
        points.append(Vector2(x0 + cos(a) * lateral * 0.9, float(center_z.call(x0)) + sin(a) * lateral))
    return points

func _count_adults() -> int:
    var n: int = 0
    for flock: Dictionary in _flocks:
        n += int(flock.adults)
    return n

func _count_ducklings() -> int:
    var n: int = 0
    for flock: Dictionary in _flocks:
        n += int(flock.babies)
    return n

func _multimesh(file: String, count: int) -> MultiMesh:
    var scene := load(DIR + file + ".glb") as PackedScene
    if scene == null or count == 0:
        return null
    var root := scene.instantiate()
    var found := root.find_children("*", "MeshInstance3D", true, false)
    var src := found.front() as MeshInstance3D if not found.is_empty() else null
    if src == null:
        root.free()
        return null
    var mesh := src.mesh.duplicate() as Mesh
    for s: int in mesh.get_surface_count():
        var material := ShaderMaterial.new()
        material.shader = VEGETATION
        material.set_shader_parameter("use_vertex_color", true)
        material.set_shader_parameter("wind", 0.0)
        material.set_shader_parameter("occlude", false)
        material.set_shader_parameter("sun_wrap", 0.4)
        mesh.surface_set_material(s, material)
    root.free()
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = count
    var node := MultiMeshInstance3D.new()
    node.name = "River_" + file
    node.multimesh = multi
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Bao trọn vùng sông để không bị cull khi đàn vịt bơi đi.
    multi.custom_aabb = AABB(Vector3(86.0, -2.0, 6.0), Vector3(72.0, 4.0, 26.0))
    node.visibility_range_end = 95.0
    add_child(node)
    return multi

func _load_fish() -> Node3D:
    if not ResourceLoader.exists(FISH):
        return null
    var fish := (load(FISH) as PackedScene).instantiate() as Node3D
    fish.name = "JumpingFish"
    fish.scale = Vector3.ONE * 0.36
    fish.visible = false
    KayKitCharacter.apply_toon(fish)
    add_child(fish)
    return fish

func _add_frog(spring: Vector2) -> void:
    if not ResourceLoader.exists(FROG):
        return
    var pad_at := spring + Vector2(-2.6, -1.6)
    var pad := (load("res://assets/custom/environment/lily_pad_cluster.glb") as PackedScene).instantiate() as Node3D
    pad.position = Vector3(pad_at.x, Layout.WATER_Y + 0.02, pad_at.y)
    pad.scale = Vector3.ONE * 1.2
    add_child(pad)
    var frog := (load(FROG) as PackedScene).instantiate() as Node3D
    frog.name = "PondFrog"
    frog.position = Vector3(pad_at.x, Layout.WATER_Y + 0.06, pad_at.y)
    frog.rotation.y = 0.8
    frog.scale = Vector3.ONE * 0.45
    add_child(frog)
    var player := frog.find_children("*", "AnimationPlayer", true, false)
    if not player.is_empty():
        var anim := player[0] as AnimationPlayer
        for name_: String in anim.get_animation_list():
            if name_.ends_with("Idle"):
                anim.get_animation(name_).loop_mode = Animation.LOOP_LINEAR
                anim.play(name_)

func _process(delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    if camera == null or camera.global_position.distance_to(_center) > ACTIVE_RANGE:
        return
    _time += delta
    _update(delta)

func _sample(flock: Dictionary, distance: float) -> Array:
    var lengths: PackedFloat32Array = flock.lengths
    var total: float = lengths[lengths.size() - 1]
    var d: float = fposmod(distance, total)
    var path: PackedVector2Array = flock.path
    var i: int = 0
    while i < path.size() - 1 and lengths[i + 1] < d:
        i += 1
    var a: Vector2 = path[i]
    var b: Vector2 = path[(i + 1) % path.size()]
    var t: float = inverse_lerp(lengths[i], lengths[i + 1], d)
    return [a.lerp(b, t), b - a]

func _duck_transform(at: Vector2, heading: Vector2, size: float, bob_phase: float) -> Transform3D:
    var yaw: float = atan2(-heading.x, -heading.y)
    var bob: float = sin(_time * 2.3 + bob_phase) * 0.018
    var rock: float = sin(_time * 1.7 + bob_phase) * 0.05
    var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, rock)
    return Transform3D(basis.scaled(Vector3.ONE * size), Vector3(at.x, Layout.WATER_Y - 0.05 * size + bob, at.y))

func _update(delta: float) -> void:
    var adult: int = 0
    var baby: int = 0
    for f: int in _flocks.size():
        var flock: Dictionary = _flocks[f]
        var lead: float = float(flock.offset) + _time * float(flock.speed)
        for a: int in int(flock.adults):
            var s: Array = _sample(flock, lead - float(a) * 1.3)
            if _ducks != null:
                _ducks.set_instance_transform(adult, _duck_transform(s[0], s[1], DUCK_SCALE, float(adult) * 1.9))
            adult += 1
        for k: int in int(flock.babies):
            var s: Array = _sample(flock, lead - 1.1 - float(k) * DUCKLING_GAP)
            var wobble := Vector2(sin(_time * 1.3 + float(k) * 2.0), 0.0) * 0.12
            if _ducklings != null:
                _ducklings.set_instance_transform(baby, _duck_transform(s[0] + wobble, s[1], DUCK_SCALE,
                    float(baby) * 2.7 + 0.5))
            baby += 1
    if _koi_mesh != null:
        var spring: Vector2 = Layout.RIVER_SPRING
        for i: int in _koi.size():
            var koi: Dictionary = _koi[i]
            var angle: float = float(koi.phase) + _time * float(koi.speed) / float(koi.r) * float(koi.dir)
            var at: Vector2 = spring + Vector2(cos(angle), sin(angle) * 0.8) * float(koi.r)
            var tangent := Vector2(-sin(angle), cos(angle) * 0.8) * float(koi.dir)
            var yaw: float = atan2(-tangent.x, -tangent.y) + sin(_time * 6.0 + float(i)) * 0.12
            _koi_mesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 2.0),
                Vector3(at.x, Layout.WATER_Y - 0.09 - 0.03 * float(i % 2), at.y)))
    _update_fish(delta)

func _update_fish(delta: float) -> void:
    if _fish == null:
        return
    if _fish_jump.is_empty():
        _fish_timer -= delta
        if _fish_timer > 0.0:
            return
        var x: float = _rng.randf_range(103.0, 143.0)
        var line: PackedVector2Array = Layout.river_line()
        var z: float = line[0].y
        for p: Vector2 in line:
            if absf(p.x - x) < absf(line[0].x - x):
                z = p.y
        var start := Vector2(x, z + _rng.randf_range(-1.0, 1.0))
        var dir := Vector2.from_angle(_rng.randf_range(-PI, PI))
        _fish_jump = {"from": start, "to": start + dir * 1.7, "t": 0.0}
        _fish.visible = true
        VFX.water_ripple(get_parent(), Vector3(start.x, Layout.WATER_Y + 0.02, start.y))
    var jump: Dictionary = _fish_jump
    jump.t = float(jump.t) + delta / 0.85
    var t: float = float(jump.t)
    var from: Vector2 = jump.from
    var to: Vector2 = jump.to
    var at: Vector2 = from.lerp(to, t)
    var height: float = 4.0 * t * (1.0 - t) * 0.95
    var dir: Vector2 = (to - from).normalized()
    # Mô hình cá nằm dọc trục X: quay theo hướng nhảy, chúc đầu theo cung parabol.
    var yaw: float = atan2(-dir.y, dir.x)
    var pitch: float = lerpf(0.9, -0.9, t)
    _fish.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch),
        Vector3(at.x, Layout.WATER_Y - 0.1 + height, at.y)).scaled_local(Vector3.ONE * 0.36)
    if t >= 1.0:
        _fish.visible = false
        VFX.water_ripple(get_parent(), Vector3(to.x, Layout.WATER_Y + 0.02, to.y))
        _fish_jump = {}
        _fish_timer = _rng.randf_range(2.5, 5.5)
