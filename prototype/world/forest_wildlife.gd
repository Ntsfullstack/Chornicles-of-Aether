extends CharacterBody3D

const Stag := preload("res://assets/characters/monsters/forest_stag.tscn")
const Layout := preload("res://prototype/world/regions/r1_layout.gd")
var observer: PrototypePlayer
var home: Vector3
var _visual: MonsterKit
var _phase: float
var _fleeing := false

func _ready() -> void:
    home = global_position
    collision_layer = 0
    collision_mask = Layout.TERRAIN_LAYER
    floor_snap_length = 0.45
    var bounds := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.31
    shape.height = 1.4
    bounds.shape = shape
    bounds.position.y = 0.7
    add_child(bounds)
    _visual = Stag.instantiate() as MonsterKit
    _visual.rotation.y = PI
    add_child(_visual)
    _phase = randf() * TAU

func _physics_process(delta: float) -> void:
    if not is_instance_valid(observer):
        return
    _phase += delta * 0.32
    var at := global_position
    var away := at - observer.global_position
    away.y = 0.0
    var distance := away.length()
    _fleeing = distance < (9.5 if _fleeing else 6.5)
    var goal := home + Vector3(cos(_phase), 0.0, sin(_phase)) * 3.5
    if _fleeing:
        var flee_from := away.normalized() if distance > 0.01 else -global_basis.z
        goal = at + flee_from * 5.5
    var offset := goal - at
    offset.y = 0.0
    var direction := offset.normalized()
    var next := at + direction * 1.1
    if absf(next.z - Layout.stream_z(next.x)) < Layout.STREAM_BANK_LIMIT or next.distance_to(home) > 14.0:
        direction = direction.slide(Vector3.BACK).normalized()
        if next.distance_to(home) > 14.0:
            direction = Vector3(home.x - at.x, 0.0, home.z - at.z).normalized()
    var speed := (5.1 if _fleeing else 1.35) if offset.length() > 0.3 else 0.0
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
    if speed > 0.0 and not direction.is_zero_approx():
        look_at(at + direction, Vector3.UP)
    _visual.play("Running_A" if _fleeing else ("Walking_A" if speed > 0.0 else "Idle_A"))
    move_and_slide()
