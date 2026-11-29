extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_enemy_skills.gd -- <dir>

const COLUMNS: int = 6
const TILE: float = 26.0
var _output: String
var _gallery: Node3D
var _camera: Camera3D
var _failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Run with a Godot window and a screenshot directory.")
        quit(1)
        return
    _output = args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(args[0].trim_prefix("res://"))
    if DirAccess.make_dir_recursive_absolute(_output) != OK:
        push_error("Cannot create " + _output)
        quit(1)
        return
    _build_gallery()
    var roster: Array[PrototypeEnemy] = []
    for id: String in EnemyDB.ids():
        var enemy: PrototypeEnemy = _make_enemy(id, roster.size())
        roster.append(enemy)
    # Include the dungeon boss and every phase of its separate skill profile.
    var boss: PrototypeEnemy = _make_enemy("stone_sentinel", roster.size(), "boss")
    await physics_frame
    for enemy: PrototypeEnemy in roster:
        await _capture_kit(enemy, enemy.archetype_id)
    for phase: int in range(1, 4):
        boss.boss_phase = phase
        await _capture_kit(boss, "boss_phase_%d" % phase)
    quit(1 if _failed else 0)

func _build_gallery() -> void:
    _gallery = Node3D.new()
    root.add_child(_gallery)
    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_COLOR
    environment.environment.background_color = Color("#222D39")
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color("#DEE9F8")
    environment.environment.ambient_light_energy = 0.8
    _gallery.add_child(environment)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -35, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    _gallery.add_child(sun)
    _camera = Camera3D.new()
    _camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    _camera.size = 11.0
    _gallery.add_child(_camera)
    _camera.make_current()

func _make_enemy(id: String, index: int, rank: String = "") -> PrototypeEnemy:
    var tile := Node3D.new()
    _gallery.add_child(tile)
    tile.position = Vector3((index % COLUMNS) * TILE, 0, floorf(float(index) / COLUMNS) * TILE)
    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2.ONE * (TILE - 1.0)
    floor_mesh.mesh = plane
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#566675")
    floor_mesh.material_override = material
    tile.add_child(floor_mesh)
    var floor_body := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(TILE - 1.0, 0.2, TILE - 1.0)
    collider.shape = box
    floor_body.position.y = -0.1
    floor_body.add_child(collider)
    tile.add_child(floor_body)
    var player := PrototypePlayer.new()
    tile.add_child(player)
    player.setup(Callable())
    player.set_physics_process(false)
    var dummy := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.28
    capsule.height = 1.35
    dummy.mesh = capsule
    dummy.position.y = 0.72
    player.add_child(dummy)
    var enemy := PrototypeEnemy.new()
    enemy.configure_archetype(id, 1, rank)
    tile.add_child(enemy)
    enemy.build_body()
    enemy.setup(player)
    enemy.visual.play("Idle_A")
    enemy.set_physics_process(false)
    return enemy

func _capture_kit(enemy: PrototypeEnemy, prefix: String) -> void:
    var tile := enemy.get_parent() as Node3D
    for skill: Dictionary in EnemySkills.for_enemy(enemy.rank, enemy.boss_phase, enemy.archetype_id):
        var id: String = str(skill["id"])
        enemy.dead = false
        enemy.health = enemy.maximum_health
        enemy.position = Vector3.ZERO
        enemy.target.element_state.clear()
        enemy.target.health = 10000.0
        var reach: float = float(skill["range"]) * enemy.body_scale
        var radius: float = float(skill["radius"]) * enemy.body_scale
        var distance: float = clampf(reach * 0.63, 0.75, 6.5)
        if str(skill["telegraph"]) in ["circle", "fan", "rings", "vortex"]:
            distance = minf(distance, radius * 0.66)
        enemy.target.position = Vector3.FORWARD * distance
        var focus: Vector3 = tile.global_position + Vector3.FORWARD * (distance * 0.48)
        _camera.global_position = focus + Vector3(1.8, 8.5, 10.0)
        _camera.look_at(focus + Vector3.UP * 0.6)
        if not enemy.force_skill(id):
            push_error("Cannot force " + prefix + "/" + id)
            _failed = true
            continue
        var windup: float = enemy.skill_duration
        var before: float = windup * 0.54
        await _advance(enemy, before)
        await _shot("%s_%s_tele.png" % [prefix, id])
        await _advance(enemy, windup - before + 0.14)
        await _shot("%s_%s_hit.png" % [prefix, id])
        if enemy.archetype_id == "orc_chief":
            await _advance(enemy, 0.12)
            await _shot("%s_%s_pose.png" % [prefix, id])
            for strike: int in range(1, int(skill.get("strikes", 1))):
                await _advance(enemy, float(skill["strike_interval"]))
                await _shot("%s_%s_hit_%d.png" % [prefix, id, strike + 1])
        enemy._cancel_skill()
        await create_timer(0.8).timeout

func _advance(enemy: PrototypeEnemy, seconds: float) -> void:
    var frames: int = ceili(seconds * Engine.physics_ticks_per_second)
    for _frame: int in range(frames):
        await physics_frame
        enemy._process_skill(1.0 / Engine.physics_ticks_per_second)

func _shot(filename: String) -> void:
    await RenderingServer.frame_post_draw
    var path: String = _output.path_join(filename)
    var image: Image = root.get_texture().get_image()
    if image.is_empty() or image.save_png(path) != OK:
        _failed = true
        push_error("Cannot write " + path)
    else:
        print("[review_enemy_skills] ", path)
