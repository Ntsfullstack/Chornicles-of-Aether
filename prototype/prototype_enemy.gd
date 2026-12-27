class_name PrototypeEnemy
extends CharacterBody3D

signal defeated(enemy: PrototypeEnemy)
signal damage_number(amount: int, world_position: Vector3, crit: bool)
signal element_hit_number(amount: int, world_position: Vector3, crit: bool, hit: Dictionary)
signal phase_changed(phase: int)
signal skill_telegraph_started(skill_id: String, windup: float, radius: float)
signal skill_damage_applied(skill_id: String, amount: float)
signal guards_requested(boss: PrototypeEnemy)
signal minions_requested(caster: PrototypeEnemy, archetype: String, count: int)
signal eclipse_stance_changed(sun: bool)

const EnemyLook = preload("res://prototype/vfx/enemy_look.gd")
const MonsterKit = preload("res://prototype/vfx/monster_kit.gd")
const MAX_ACTIVE := 12
const R7Layout = preload("res://prototype/world/regions/r7_layout.gd")
const R6Layout = preload("res://prototype/world/regions/r6_layout.gd")
const R5Layout = preload("res://prototype/world/regions/r5_layout.gd")
const R1Layout := preload("res://prototype/world/regions/r1_layout.gd")

@export var enemy_name: String = "Bộ xương"
@export var maximum_health: float = 55.0
@export var attack_damage: float = 10.0
@export var exp_reward: int = 40
@export var enemy_level: int = 1
@export var rank: String = "normal"
@export var archetype_id: String = "bone_grunt"
var element_state: Dictionary = {}
var element_shield: Dictionary = {}
var boss_phase: int = 1
var attack_speed: float = 1.0
var eclipse_sun_stance: bool = true
var eclipse_stance_time: float = 8.0
var spawn_index: int = 0
var health: float = 55.0
var target: PrototypePlayer
var attack_timer: float = 1.6
var dead: bool = false
var body_mesh: MeshInstance3D
var health_bar: ProgressBar
var nameplate: Label3D
var visual: KayKitCharacter
var body_scale: float = 1.0
## Phóng to thêm (boss hầm dùng thân quái thường nhưng to hơn).
var scale_bonus: float = 1.0
var visual_height: float = 1.9
var body_radius: float = 0.55
var role: String = "melee"
var family: String = "bone"
var ai: Dictionary = {}
var move_speed: float = 2.0
var summoned_minions: Array[PrototypeEnemy] = []
var support_buff_time: float = 0.0
var support_buff_scale: float = 1.0
var _skill_guard_time: float = 0.0
var _guard_fx: Node3D
var _pack_haste_time: float = 0.0
var _strikes_left: int = 0
var _next_strike: float = 0.0
var _retreating: bool = false
var _skirmish_retreat := 0.0
var _returning: bool = false
## Thời gian đã quay về chỗ cũ; quá 3 giây (kẹt địa hình/bị người chơi chặn) thì về thẳng.
var _return_time: float = 0.0
var _spawn_position: Vector3
var awakened: bool = false
var patrol_radius: float = 0.0
var _patrol_stop: int = 0
var terrain_agent: NavigationAgent3D
var _navigation_goal := Vector3.INF
var _dry_position := Vector3.INF
var _nameplate_alert_time: float = 0.0

const SEPARATION_RADIUS := 2.0
const STOP_DISTANCE := 2.2

var slot_angle: float = 0.0  # góc đứng quanh người chơi, để quái bao vây thay vì dồn một chỗ
var combat_state := "idle"
var skill_cooldowns: Dictionary = {}
var active_skill: Dictionary = {}
var skill_windup := 0.0
var skill_target_position := Vector3.ZERO
var skill_telegraph: MeshInstance3D
var skill_direction := Vector3.FORWARD
var skill_origin := Vector3.ZERO
var _reaction_armor_open: float = 0.0
var _meteor_points: Array[Vector3] = []
var _ice_rain_points: Array[Vector3] = []
var _cannon_strike_points: Array[Vector3] = []
var skill_recovery := 0.0
var skill_duration := 0.0

func configure_archetype(id: String, level: int, rank_override: String = "") -> void:
    archetype_id = id
    var definition := EnemyDB.get_def(id)
    enemy_name = str(definition["name"])
    var stats := EnemyDB.scaled_stats(id, level, str(definition.get("rank", "normal")) if rank_override.is_empty() else rank_override)
    maximum_health = float(stats["hp"])
    health = maximum_health
    attack_damage = float(stats["attack"])
    exp_reward = roundi(float(stats["exp"]))
    enemy_level = level
    family = str(definition.get("family", "bone"))
    rank = str(definition.get("rank", "normal")) if rank_override.is_empty() else rank_override
    _init_cc_resist()

## Tinh anh/boss: choáng ngắn hơn và miễn choáng một quãng sau mỗi lần bị choáng,
## để chuỗi kỹ năng khống chế không khoá cứng chúng.
func _init_cc_resist() -> void:
    match rank:
        "elite", "champion":
            element_state["cc_scale"] = 0.5
            element_state["cc_immune"] = 4.0
        "boss":
            element_state["cc_scale"] = 0.35
            element_state["cc_immune"] = 6.0

func build_body() -> void:
    var definition := EnemyDB.get_def(archetype_id)
    body_scale = float(definition.get("scale", 1.0)) * scale_bonus
    var capsule := CollisionShape3D.new()
    capsule.name = "BodyCollision"
    var dimensions: Array = definition.get("body_size", [])
    visual_height = (1.9 if dimensions.is_empty() else float(dimensions[1]) + 0.14) * body_scale
    if dimensions.is_empty():
        capsule.shape = _capsule(0.55, 1.8)
        capsule.position.y = 0.9 * body_scale
    else:
        var height := float(dimensions[1])
        var radius := minf(float(dimensions[0]) * 0.5, height * 0.5)
        capsule.shape = _capsule(radius, height)
        capsule.position.y = height * body_scale * 0.5
    body_radius = (capsule.shape as CapsuleShape3D).radius
    add_child(capsule)
    floor_snap_length = 0.42

    var hurtbox := Area3D.new()
    hurtbox.name = "Hurtbox"
    hurtbox.collision_layer = 4
    hurtbox.collision_mask = 2
    hurtbox.position.y = 0.7 * body_scale
    var hit_shape := CollisionShape3D.new()
    if dimensions.is_empty():
        hit_shape.shape = _capsule(0.85, 1.7)
    else:
        var box := BoxShape3D.new()
        box.size = Vector3(float(dimensions[0]) + 0.16, float(dimensions[1]), float(dimensions[2])) * body_scale
        hit_shape.shape = box
        hurtbox.position.y = box.size.y * 0.5
    hurtbox.add_child(hit_shape)
    add_child(hurtbox)
    var asset := load(str(definition["asset"])) as PackedScene
    if asset == null:
        push_error("Missing enemy asset " + archetype_id)
        return
    var character := asset.instantiate() as MonsterKit
    character.name = "EnemyVisual"
    character.rotation.y = PI
    character.scale = Vector3.ONE * body_scale
    add_child(character)
    set_visual(character)
    if archetype_id == "temple_eclipse_knight" and character._left_weapon != null:
        for mesh: MeshInstance3D in character._left_weapon.find_children("*", "MeshInstance3D", true, false):
            var material: ShaderMaterial = mesh.material_override as ShaderMaterial
            if material != null:
                material.set_shader_parameter("use_texture", false)
                material.set_shader_parameter("base_color", Color("#63399A"))
    if character.rig == "dragon":
        character.play("Idle_A")
    EnemyLook.apply_aura(self, definition)
    _build_nameplate()

func _build_nameplate() -> void:
    if is_instance_valid(nameplate):
        nameplate.queue_free()
    nameplate = Label3D.new()
    nameplate.name = "EnemyNameplate"
    var rank_mark: String = " ★" if rank == "elite" else ""
    nameplate.text = "%s%s · Lv %d" % [enemy_name, rank_mark, enemy_level]
    nameplate.position = Vector3(0.0, visual_height + 0.55, 0.0)
    nameplate.font = CozyTheme.font(false, 800)
    nameplate.font_size = 28 if rank != "boss" else 32
    nameplate.pixel_size = 0.0008
    nameplate.fixed_size = true
    nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    nameplate.no_depth_test = true
    nameplate.outline_size = 8
    nameplate.outline_modulate = CozyTheme.OUTLINE
    nameplate.modulate = _nameplate_color(0.0)
    nameplate.visible = false
    add_child(nameplate)

func _nameplate_color(alpha: float) -> Color:
    var color: Color = CozyTheme.CREAM
    if rank == "elite":
        color = CozyTheme.AMBER
    elif rank == "boss":
        color = CozyTheme.BAD
    return Color(color, alpha)

func _update_nameplate(delta: float = 0.0) -> void:
    if not is_instance_valid(nameplate):
        return
    if delta > 0.0:
        _nameplate_alert_time = maxf(0.0, _nameplate_alert_time - delta)
    if dead or not is_instance_valid(target):
        nameplate.visible = false
        return
    var distance: float = global_position.distance_to(target.global_position)
    var limit: float = 24.0 if _nameplate_alert_time > 0.0 else 18.0
    var alpha: float = 1.0 - smoothstep(10.0, limit, distance)
    nameplate.visible = alpha > 0.01
    nameplate.modulate = _nameplate_color(alpha)
    nameplate.outline_modulate = Color(CozyTheme.OUTLINE, alpha)

func mark_targeted(duration: float = 0.6) -> void:
    _nameplate_alert_time = maxf(_nameplate_alert_time, duration)

func _capsule(radius: float, height: float) -> CapsuleShape3D:
    var shape := CapsuleShape3D.new()
    shape.radius = radius * body_scale
    shape.height = height * body_scale
    return shape

# Quay mặt theo hướng ngang. Bỏ qua khi hướng/vị trí không hợp lệ (look_at báo lỗi mỗi khung).
var _bad_position_logged := false
func _face(direction: Vector3) -> void:
    var flat := Vector3(direction.x, 0.0, direction.z)
    if not global_position.is_finite() or not flat.is_finite():
        if not _bad_position_logged:
            _bad_position_logged = true
            push_warning("enemy %s: vị trí/hướng không hợp lệ %s %s" % [archetype_id, global_position, direction])
        return
    if flat.length_squared() < 0.0001:
        return
    var target_point := global_position + flat.normalized()
    if target_point.is_equal_approx(global_position):
        return
    look_at(target_point, Vector3.UP)


func setup(player: PrototypePlayer) -> void:
    target = player
    var definition := EnemyDB.get_def(archetype_id)
    role = str(definition.get("role", "melee"))
    ai = definition.get("ai", {})
    move_speed = float(definition.get("move_speed", 2.0))
    _spawn_position = global_position

    add_to_group("prototype_enemies")
    slot_angle = randf() * TAU
    _update_nameplate()

func use_terrain_navigation() -> void:
    if not R1Layout.is_wading(global_position):
        _dry_position = global_position
    terrain_agent = NavigationAgent3D.new()
    terrain_agent.path_desired_distance = 0.5
    terrain_agent.target_desired_distance = 0.55
    add_child(terrain_agent)

func _navigation_direction(goal: Vector3, fallback: Vector3) -> Vector3:
    if terrain_agent == null or NavigationServer3D.map_get_iteration_id(terrain_agent.get_navigation_map()) == 0:
        return fallback
    if goal.distance_squared_to(_navigation_goal) > 1.0:
        _navigation_goal = goal
        terrain_agent.target_position = goal
    var offset := terrain_agent.get_next_path_position() - global_position
    offset.y = 0.0
    return offset.normalized() if offset.length_squared() > 0.04 else Vector3.ZERO

func experience_for(player_level: int) -> int:
    return EnemyDB.exp_for(player_level, enemy_level, exp_reward, rank)

func _separation() -> Vector3:
    var push := Vector3.ZERO
    for other in get_tree().get_nodes_in_group("prototype_enemies"):
        if other == self or not is_instance_valid(other) or other.dead:
            continue
        var away: Vector3 = global_position - other.global_position
        away.y = 0.0
        var d := away.length()
        if d > 0.001 and d < SEPARATION_RADIUS:
            push += away / d * (SEPARATION_RADIUS - d) / SEPARATION_RADIUS
    return push

func set_visual(character: KayKitCharacter) -> void:
    visual = character
    if visual != null:
        visual.play("Skeletons_Inactive_Floor_Pose" if _is_bone() else "Idle_A")
        if archetype_id in ["peak_wisp", "temple_moon_wraith"]:
            var hover: Tween = visual.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
            hover.tween_property(visual, "position:y", 0.40, 0.85)
            hover.tween_property(visual, "position:y", 0.15, 0.85)

func combat_element() -> String:
    # Boss Tháp Aether: nguyên tố theo tầng (meta do aether_spire gắn), không theo luật Quang/Ám của boss.
    if has_meta("element_override"):
        return str(get_meta("element_override"))
    if archetype_id in ["isles_kraken", "highland_ancient_dragon"]:
        return EnemyDB.element_for(archetype_id)
    if archetype_id == "temple_eclipse_knight":
        return "light" if eclipse_sun_stance else "dark"
    if archetype_id == "temple_twin_gods":
        return "light" if boss_phase == 1 else "dark"
    return EnemySkills.element_for(rank, boss_phase, archetype_id)

func _tint_temple_body(color: Color) -> void:
    var kit: MonsterKit = visual as MonsterKit
    if kit == null or kit.body == null:
        return
    for index: int in kit.body.mesh.get_surface_count():
        var material: ShaderMaterial = kit.body.get_surface_override_material(index) as ShaderMaterial
        if material != null:
            material.set_shader_parameter("character_tint", color)


func set_element_shield(element: String, hp: float) -> void:
    element_shield = {"element": element, "hp": hp, "maximum": hp}

func _physics_process(delta: float) -> void:
    _update_nameplate(delta)
    if not dead:
        Elements.tick(self, delta)
    if dead or not is_instance_valid(target):
        return
    if archetype_id == "temple_eclipse_knight" and awakened:
        eclipse_stance_time -= delta
        if eclipse_stance_time <= 0.0:
            eclipse_stance_time += 8.0
            eclipse_sun_stance = not eclipse_sun_stance
            _tint_temple_body(Color("#FFD48A") if eclipse_sun_stance else Color("#A583E6"))
            eclipse_stance_changed.emit(eclipse_sun_stance)
    if terrain_agent != null:
        if R1Layout.is_wading(global_position) or R1Layout.under_bridge(global_position):
            _cancel_skill()
            global_position = _dry_position + Vector3.UP * 0.15 if _dry_position.is_finite() else _spawn_position
            velocity = Vector3.ZERO
            _returning = true
            return
        if is_on_floor() and global_position.y > R1Layout.WATER_Y + 0.12:
            _dry_position = global_position
    attack_timer -= delta * attack_speed
    _skirmish_retreat = maxf(0.0, _skirmish_retreat - delta)
    support_buff_time = maxf(support_buff_time - delta, 0.0)
    _skill_guard_time = maxf(_skill_guard_time - delta, 0.0)
    _reaction_armor_open = maxf(_reaction_armor_open - delta, 0.0)
    _pack_haste_time = maxf(_pack_haste_time - delta, 0.0)
    for key in skill_cooldowns:
        skill_cooldowns[key] = maxf(0.0, float(skill_cooldowns[key]) - delta * attack_speed)
    if bool(ai.get("stationary", false)):
        velocity = Vector3.ZERO
        if Elements.is_stunned(element_state):
            _cancel_skill()
            return
        var distance: float = _flat(global_position).distance_to(_flat(target.global_position))
        awakened = distance <= float(ai.get("aggro_distance", 8.0))
        if awakened or combat_state in ["windup", "active", "recover"]:
            _process_skill(delta)
        return
    if Elements.is_stunned(element_state):
        _cancel_skill()
        velocity.x = 0.0
        velocity.z = 0.0
        velocity.y = 0.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - 20.0 * delta
        move_and_slide()
        return
    if _returning or _should_leash():
        _return_to_spawn(delta)
        return
    if _process_skill(delta):
        if not is_on_floor():
            velocity.y -= 20.0 * delta
        else:
            velocity.y = 0.0
        move_and_slide()
        return
    var to_player: Vector3 = target.global_position - global_position
    to_player.y = 0.0
    var distance: float = to_player.length()
    var just_awakened := not awakened and distance < 9.0
    if just_awakened:
        awakened = true
        if visual != null:
            if _is_bone():
                visual.play_once("Skeletons_Awaken_Floor", func():
                    if not dead and visual.current_animation == "Skeletons_Awaken_Floor":
                        visual.play("Skeletons_Walking"))
            else:
                visual.play("Running_A")
    var desired := _chase_velocity(to_player, distance) if awakened else Vector3.ZERO
    if not awakened and patrol_radius > 0.0:
        desired = _patrol_velocity()
    if awakened and distance > 0.01:
        _face(to_player)
    elif desired.length_squared() > 0.01:
        _face(desired)
    if visual != null and (awakened or patrol_radius > 0.0) and not just_awakened and visual.current_animation != "Skeletons_Awaken_Floor":
        visual.play(("Skeletons_Walking" if _is_bone() else "Running_A") if desired.length_squared() > 0.15 else "Idle_A")
    velocity.x = move_toward(velocity.x, desired.x, delta * 14.0)
    velocity.z = move_toward(velocity.z, desired.z, delta * 14.0)
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = 0.0
    var movement := Elements.movement_scale(self) * (1.25 if _pack_haste_time > 0.0 else 1.0)
    velocity.x *= movement
    velocity.z *= movement
    move_and_slide()

func _is_bone() -> bool:
    return family == "bone"

func _distances() -> Vector2:
    var preferred := float(ai.get("preferred_distance", STOP_DISTANCE)) * body_scale
    if role in ["ranged", "ranged_kite", "support", "summoner"]:
        return Vector2(preferred, float(ai.get("retreat_distance", 0.0)) * body_scale)
    return Vector2(preferred, 0.0)

func _chase_velocity(to_player: Vector3, distance: float) -> Vector3:
    var spacing := _distances()
    var direction := to_player.normalized()
    var separation := _separation()
    if _skirmish_retreat > 0.0:
        return (-direction + separation).normalized() * move_speed
    if spacing.y > 0.0:
        if distance < spacing.y:
            _retreating = true
        elif distance >= spacing.x - 0.3:
            _retreating = false
        if _retreating:
            return (-direction + separation * 0.8).normalized() * move_speed
        if distance > spacing.x + 0.35:
            return (_navigation_direction(target.global_position, direction) + separation * 0.8).normalized() * move_speed
        return separation * 1.4
    if role == "exploder":
        return (_navigation_direction(target.global_position, direction) + separation * 0.5).normalized() * move_speed if distance > spacing.x else Vector3.ZERO

    var slot := Vector3(cos(slot_angle), 0.0, sin(slot_angle))
    if bool(ai.get("flank", false)):
        var behind := target.global_transform.basis.z
        behind.y = 0.0
        behind = behind.normalized()
        var from_target := -direction
        if from_target.dot(behind) < 0.7:
            var flank_side := 1.0 if sin(slot_angle) >= 0.0 else -1.0
            return (from_target.cross(Vector3.UP) * flank_side + direction * 0.25).normalized() * move_speed
        slot = behind
    var to_slot := to_player + slot * spacing.x
    if distance > spacing.x + 0.2:
        return (_navigation_direction(target.global_position + slot * spacing.x, to_slot.normalized()) + separation * 1.5).normalized() * move_speed
    return separation * 2.5 + (to_slot.normalized() * move_speed * 0.7 if to_slot.length() > 0.4 else Vector3.ZERO)

func _patrol_velocity() -> Vector3:
    var heading: Vector2 = Vector2.from_angle(float(_patrol_stop) * TAU / 4.0)
    var goal: Vector3 = _spawn_position + Vector3(heading.x, 0.0, heading.y) * patrol_radius
    var offset: Vector3 = goal - global_position
    offset.y = 0.0
    if offset.length_squared() < 0.5:
        _patrol_stop = (_patrol_stop + 1) % 4
        return Vector3.ZERO
    return _navigation_direction(goal, offset.normalized()) * move_speed * 0.62

func _should_leash() -> bool:
    if not has_meta("overworld") or not awakened:
        return false
    var at := Vector2(global_position.x, global_position.z)
    var home := Vector2(_spawn_position.x, _spawn_position.z)
    var player_at := Vector2(target.global_position.x, target.global_position.z)
    return at.distance_to(home) > 13.0 or at.distance_to(player_at) > 17.0

func _return_to_spawn(delta: float) -> void:
    if not _returning:
        _cancel_skill()
        _return_time = 0.0
    _returning = true
    _return_time += delta
    if _return_time > 3.0:
        global_position = _spawn_position
    var offset := _spawn_position - global_position
    offset.y = 0.0
    if offset.length() < 0.4:
        _return_time = 0.0
        _returning = false
        awakened = false
        _retreating = false
        element_state.clear()
        _init_cc_resist()
        heal(maximum_health)
        attack_timer = 1.6
        if visual != null:
            visual.play("Skeletons_Inactive_Floor_Pose" if _is_bone() else "Idle_A")
        velocity = Vector3.ZERO
        return
    var direction := _navigation_direction(_spawn_position, offset.normalized())
    if direction.length_squared() > 0.0:
        _face(direction)
    velocity = direction * move_speed
    if visual != null:
        visual.play("Skeletons_Walking" if _is_bone() else "Walking_A")
    if not is_on_floor():
        velocity.y = -20.0 * delta
    move_and_slide()

func heal(amount: float) -> void:
    if dead:
        return
    health = minf(maximum_health, health + amount * Elements.healing_scale(element_state))
    if is_instance_valid(health_bar):
        health_bar.value = health

func _live_minion_count() -> int:
    summoned_minions = summoned_minions.filter(func(minion: PrototypeEnemy): return is_instance_valid(minion) and not minion.dead)
    return summoned_minions.size()

func _heal_targets(radius: float) -> Array[PrototypeEnemy]:
    var allies: Array[PrototypeEnemy] = []
    for ally: PrototypeEnemy in get_tree().get_nodes_in_group("prototype_enemies"):
        if ally != self and not ally.dead and ally.health < ally.maximum_health and ally.global_position.distance_to(global_position) <= radius:
            allies.append(ally)
    return allies

func _can_start(skill: Dictionary, distance: float) -> bool:
    var id := str(skill["id"])
    if _skirmish_retreat > 0.0 or distance > float(skill["range"]) * body_scale or float(skill_cooldowns.get(id, 0.0)) > 0.0:
        return false
    if skill.get("rear_half", false) and global_basis.z.dot(_flat(target.global_position - global_position)) < 0.0:
        return false
    if bool(skill.get("flank_only", false)):
        var toward_enemy := target.global_position.direction_to(global_position)
        if target.global_transform.basis.z.dot(toward_enemy) <= 0.65:
            return false
    match str(skill.get("behavior", "")):
        "heal":
            return not _heal_targets(float(skill["radius"]) * body_scale).is_empty()
        "summon":
            return _live_minion_count() < int(ai.get("summon_limit", 0))
    return distance >= _distances().y

func force_skill(skill_id: String) -> bool:
    var skill := EnemySkills.by_id(rank, boss_phase, skill_id, archetype_id)
    if skill.is_empty():
        return false
    _cancel_skill()
    return _begin_skill(skill)

func _begin_skill(skill: Dictionary) -> bool:
    if dead or not is_instance_valid(target):
        return false
    active_skill = skill
    var origin := global_position
    var destination := target.global_position
    skill_direction = _flat(origin).direction_to(_flat(destination))
    if skill_direction.is_zero_approx():
        skill_direction = -global_transform.basis.z
    if skill.get("rear_half", false):
        skill_direction = global_transform.basis.z
    else:
        _face(skill_direction)
    var in_arena: bool = has_meta("arena_center")  # trùm vùng đánh trong đấu trường, không có địa hình của vùng
    if archetype_id == "highland_ancient_dragon" and boss_phase == 2 and not in_arena:
        destination.y = R7Layout.height(Vector2(destination.x, destination.z))
    skill_origin = origin
    skill_target_position = destination
    var shape := str(skill.get("telegraph", "target"))
    if shape in ["circle", "fan", "rings", "vortex"]:
        skill_target_position = origin
    skill_duration = float(skill["windup"])
    skill_windup = skill_duration
    skill_cooldowns[skill["id"]] = float(skill["cooldown"])
    combat_state = "windup"
    var radius := float(skill["radius"]) * body_scale
    var lane_length: float = float(skill.get("lane_length", 0.0))
    if lane_length > 0.0:
        skill_target_position = origin + skill_direction * lane_length
        destination = skill_target_position
    if skill.get("motion") == "leap" and not R6Layout.walkable(Vector2(destination.x, destination.z)):
        skill_target_position = origin
    var at := skill_target_position
    var dimensions := Vector2.ONE * (radius * 2.0)
    if skill["id"] == "isles_tsunami":
        var arena: Vector3 = get_meta("arena_center", Vector3.ZERO)
        var beach: Vector2 = Vector2(arena.x, arena.z) if in_arena else R5Layout.BOSS_BEACH
        var lane_x: float = clampf(destination.x, beach.x - 6.0, beach.x + 6.0)
        skill_origin = Vector3(lane_x, arena.y if in_arena else R5Layout.height(beach), beach.y - 9.0)
        skill_target_position = Vector3(lane_x, skill_origin.y, beach.y + 9.0)
        origin = skill_origin
        destination = skill_target_position
        skill_direction = Vector3.BACK
    if shape in ["line", "crack", "rays"]:
        var length := _flat(origin).distance_to(_flat(destination))
        if skill.get("motion") == "shield_dash":
            var dash_range: float = float(skill["dash_limit"]) if skill["id"] == "isles_shark_charge" else float(skill["range"]) * body_scale
            length = minf(length, dash_range)
            destination = origin + skill_direction * length
            skill_target_position = destination
        if shape == "rays":
            length = maxf(0.5, length)
            destination = origin + skill_direction * length
            skill_target_position = destination
        at = origin.lerp(destination, 0.5)
        var cap_length: float = 0.05 if skill["id"] == "isles_tsunami" or lane_length > 0.0 else radius
        dimensions = Vector2(radius * 2.0, maxf(length, 0.2) + cap_length * 2.0)
        if shape == "rays":
            dimensions.x += length * sin(0.30) * 2.0
    var yaw := atan2(-skill_direction.x, -skill_direction.z)
    var element := EnemySkills.skill_element(skill, combat_element())
    if skill["id"] == "peak_ice_rain":
        _prepare_ice_rain(radius)
    elif skill["id"] == "highland_dragon_meteor":
        _add_ground_strike(destination, radius, element, _meteor_points)
        for index: int in 4:
            var offset: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(index) / 4.0 + PI * 0.25) * 5.5
            var point: Vector3 = destination + offset
            var ground: Vector2 = Vector2(point.x, point.z)
            if in_arena:
                _add_ground_strike(point, radius, element, _meteor_points)
                continue
            if not R7Layout.in_arena(ground):
                ground = R7Layout.CALDERA + (ground - R7Layout.CALDERA).limit_length(R7Layout.ARENA_RADIUS - 1.0)
            _add_ground_strike(Vector3(ground.x, R7Layout.height(ground), ground.y), radius, element, _meteor_points)
        for point: Vector3 in _meteor_points:
            SkillVFX.enemy_windup(skill_telegraph, skill, element, point + Vector3(1.4, 8.0, -1.0), point, radius, 0.0, 0.0)
    elif skill["id"] == "isles_cannon_support":
        for offset: Vector3 in [Vector3.ZERO, Vector3(2.8, 0.0, 1.6), Vector3(-2.8, 0.0, 1.6)]:
            var point: Vector3 = SkillVFX._ground_at(destination + offset)
            _add_ground_strike(point, radius, element, _cannon_strike_points)
            SkillVFX.enemy_windup(skill_telegraph, skill, element, point + Vector3(1.3, 6.0, -2.0), point, radius, yaw, 0.0)
    else:
        var warning_shape: String = "half_circle" if skill.get("rear_half", false) else shape
        skill_telegraph = SkillVFX.telegraph(get_parent(), at, dimensions, warning_shape, yaw, element, radius)
        if skill["id"] == "isles_tsunami" or lane_length > 0.0:
            var warning: ShaderMaterial = skill_telegraph.material_override as ShaderMaterial
            warning.set_shader_parameter("line_cap", 0.1 / dimensions.y)
        if skill["id"] in ["temple_sun_beam", "highland_dragon_breath"]:
            for index: int in [0, 2]:
                var angle: float = SkillVFX.RAY_ANGLES[index]
                var end: Vector3 = origin + (destination - origin).rotated(Vector3.UP, angle)
                var lane: MeshInstance3D = SkillVFX.telegraph(get_parent(), origin.lerp(end, 0.5),
                    dimensions, shape, yaw + angle, element, radius)
                (lane.material_override as ShaderMaterial).set_shader_parameter("line_cap", 0.1 / dimensions.y)
                lane.set_meta("sweep_lane", index)
                lane.reparent(skill_telegraph)
    if visual != null:
        visual.play_once(str(skill["windup_animation"]))
        if skill.get("motion") == "blink":
            visual.hide()
    if skill["id"] not in ["isles_cannon_support", "highland_dragon_meteor"]:
        SkillVFX.enemy_windup(skill_telegraph, skill, element, skill_origin, skill_target_position, radius, yaw, visual_height * 0.58)
    if skill.get("behavior") in ["guards", "summon"]:
        for i in 2:
            SkillVFX.portal(skill_telegraph, SkillVFX._ground_at(summon_portal_position(i)),
                SkillVFX.enemy_palette(element), 0.95, skill_duration + 0.5)
    skill_telegraph_started.emit(skill["id"], skill_duration, radius)
    return true

func _prepare_ice_rain(radius: float) -> void:
    var center: Vector3 = _spawn_position
    var aimed: Vector3 = (_flat(skill_target_position) - _flat(center)).limit_length(8.0)
    var offsets: Array[Vector3] = [aimed]
    for index: int in 4:
        offsets.append(Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 4.0 + PI * 0.25) * 6.0)
    for offset: Vector3 in offsets:
        var point: Vector3 = SkillVFX._ground_at(center + offset)
        _add_ground_strike(point, radius, "water", _ice_rain_points)
        SkillVFX.ice_rain_fall(skill_telegraph, point, skill_duration)


func _add_ground_strike(point: Vector3, radius: float, element: String, points: Array[Vector3]) -> void:
    points.append(point)
    var circle: MeshInstance3D = SkillVFX.telegraph(get_parent(), point, Vector2.ONE * radius * 2.0, "circle", 0.0, element, radius)
    if skill_telegraph == null:
        skill_telegraph = circle
    else:
        circle.reparent(skill_telegraph)
    circle.set_meta("ground_strike_circle", true)


func summon_portal_position(index: int) -> Vector3:
    return skill_origin + Vector3(-2.4 if index == 0 else 2.4, 0.0, 1.6)

func _cancel_skill() -> void:
    if is_instance_valid(skill_telegraph):
        skill_telegraph.queue_free()
    skill_telegraph = null
    _cannon_strike_points.clear()
    _ice_rain_points.clear()
    _meteor_points.clear()
    if visual != null and active_skill.get("motion") == "blink":
        visual.show()
    if visual != null and active_skill.get("motion") == "leap":
        visual.position = Vector3.ZERO
    if active_skill.get("behavior") == "guard":
        _skill_guard_time = 0.0
    if is_instance_valid(_guard_fx):
        _guard_fx.queue_free()
    _guard_fx = null
    active_skill = {}
    _strikes_left = 0
    combat_state = "idle"

func _process_skill(delta: float) -> bool:
    match combat_state:
        "idle", "chase":
            if not awakened or attack_timer > 0.0:
                return false
            combat_state = "chase"
            var offset := target.global_position - global_position
            offset.y = 0.0
            var distance := offset.length()
            for skill: Dictionary in EnemySkills.for_enemy(rank, boss_phase, archetype_id):
                if _can_start(skill, distance):
                    return _begin_skill(skill)
            return false
        "windup":
            skill_windup -= delta
            velocity.x = 0.0
            velocity.z = 0.0
            if skill_windup > 0.0:
                var material := skill_telegraph.material_override as ShaderMaterial
                var progress: float = 1.0 - skill_windup / skill_duration
                material.set_shader_parameter("progress", progress)
                if active_skill.get("motion") == "leap" and visual != null:
                    var leap: float = smoothstep(0.5, 1.0, progress)
                    var offset: Vector3 = skill_target_position - global_position
                    visual.position = global_basis.inverse() * (offset * leap + Vector3.UP * sin(leap * PI) * 1.25)
                for warning: Node in skill_telegraph.get_children():
                    if warning.has_meta("ground_strike_circle") or warning.has_meta("sweep_lane"):
                        ((warning as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("progress", progress)
                return true
            combat_state = "active"
            _strikes_left = int(active_skill.get("strikes", 1))
            _next_strike = 0.0
            return true
        "active":
            _next_strike -= delta
            if _next_strike > 0.0:
                return true
            if is_instance_valid(skill_telegraph) and (active_skill["id"] not in ["temple_sun_beam", "highland_dragon_breath"] or _strikes_left == 1):
                if active_skill.get("behavior") in ["guards", "summon"]:
                    for portal_fx: Node in skill_telegraph.get_children():
                        portal_fx.reparent(get_parent())
                skill_telegraph.queue_free()
                skill_telegraph = null
            _strikes_left -= 1
            _resolve_skill()
            if dead:
                return true
            if _strikes_left > 0:
                _next_strike = float(active_skill["strike_interval"])
                return true
            skill_recovery = float(active_skill.get("guard_duration", 0.55))
            combat_state = "recover"
            attack_timer = 0.9
            return true
        "recover":
            skill_recovery -= delta * attack_speed
            if skill_recovery > 0.0:
                return true
            _cancel_skill()
    return false

func _resolve_skill() -> void:
    var id: String = str(active_skill["id"])
    var radius: float = float(active_skill["radius"]) * body_scale
    var shape: String = str(active_skill["telegraph"])
    var strike: int = int(active_skill.get("strikes", 1)) - _strikes_left - 1
    var destination: Vector3 = _flat(target.global_position)
    var origin: Vector3 = _flat(skill_origin)
    var aim: Vector3 = _flat(skill_target_position)
    var offset: Vector3 = destination - aim
    var hits: bool = offset.length() <= radius
    match shape:
        "fan":
            hits = hits and (offset.is_zero_approx() or skill_direction.dot(offset.normalized()) >= (0.0 if active_skill.get("rear_half", false) else 0.5))
        "line", "crack", "rays":
            hits = false
            var angles: Array[float] = []
            if shape == "rays":
                angles.assign(SkillVFX.RAY_ANGLES)
            else:
                angles.append(0.0)
            for angle: float in angles:
                var end: Vector3 = origin + (aim - origin).rotated(Vector3.UP, angle)
                var closest: Vector3 = Geometry3D.get_closest_point_to_segment(destination, origin, end)
                hits = hits or closest.distance_to(destination) <= radius
    if id == "isles_tsunami":
        hits = absf(destination.x - aim.x) <= radius and destination.z >= origin.z and destination.z <= aim.z
    var lane_angle: float = SkillVFX.RAY_ANGLES[strike] if id in ["temple_sun_beam", "highland_dragon_breath"] else 0.0
    if float(active_skill.get("lane_length", 0.0)) > 0.0:
        var direction: Vector3 = skill_direction.rotated(Vector3.UP, lane_angle)
        var along: float = (destination - origin).dot(direction)
        hits = along >= 0.0 and along <= origin.distance_to(aim) and (destination - origin - direction * along).length() <= radius
    if id in ["temple_sun_beam", "highland_dragon_breath"] and is_instance_valid(skill_telegraph):
        if strike == 1:
            (skill_telegraph.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.0)
        else:
            for lane: Node in skill_telegraph.get_children():
                if lane.get_meta("sweep_lane", -1) == strike:
                    lane.queue_free()
    hits = hits and absf(target.global_position.y - skill_target_position.y) <= 2.25
    if id in ["peak_ice_rain", "isles_cannon_support", "highland_dragon_meteor"]:
        var strike_element: String = "water" if id == "peak_ice_rain" else "fire"
        hits = false
        var points: Array[Vector3] = _ice_rain_points if id == "peak_ice_rain" else _cannon_strike_points
        if id == "highland_dragon_meteor":
            points = _meteor_points
        for point: Vector3 in points:
            hits = hits or (_flat(point).distance_to(destination) <= radius and absf(point.y - target.global_position.y) <= 2.25)
            SkillVFX.enemy_skill(get_parent(), id, point, radius, 0.0, skill_origin, strike_element)
    if strike == 0:
        _skill_motion()
        if active_skill.get("motion") == "leap":
            hits = hits and (_flat(global_position).distance_to(aim) <= radius)
    if active_skill.get("motion") == "shield_dash":
        var reached: Vector3 = _flat(global_position)
        var closest: Vector3 = Geometry3D.get_closest_point_to_segment(destination, origin, reached)
        hits = hits and closest.distance_to(destination) <= radius
    if visual != null:
        var release_animation: String = str(active_skill["animation"])
        if strike > 0 and active_skill.has("followup_animation"):
            release_animation = str(active_skill["followup_animation"])
        elif strike > 0 and active_skill["id"] == "orc_triple_slam":
            visual.animation_player.stop()
        visual.play_once(release_animation)
    var element: String = EnemySkills.skill_element(active_skill, combat_element())
    var behavior: String = str(active_skill.get("behavior", ""))
    var zone_duration: float = float(active_skill.get("zone_duration", 0.0))
    var zone_at: Vector3 = skill_target_position
    if id == "ember_cleave":
        zone_at += skill_direction * radius * 0.46
    elif id == "orc_shield_bash":
        zone_at = global_position + skill_direction * 0.65 * body_scale
    var beam_end := Vector3.INF
    if id in ["temple_sun_beam", "highland_dragon_breath"]:
        zone_at = skill_origin + (skill_target_position - skill_origin).rotated(Vector3.UP, lane_angle)
        beam_end = zone_at + Vector3.UP * (visual_height * 0.58)
    if hits and id in ["necromancer_drain", "wraith_drain", "mote_light_ray", "boss_aether_ray"]:
        beam_end = target.global_position + Vector3.UP * 0.9
    var allies: Array[PrototypeEnemy] = []
    if behavior == "heal":
        allies = _heal_targets(radius)
        if id == "mote_healing_ray":
            beam_end = (allies[0].global_position + Vector3.UP if not allies.is_empty()
                else skill_origin + skill_direction * radius + Vector3.UP * 0.8)
    if id not in ["peak_ice_rain", "isles_cannon_support", "highland_dragon_meteor"]:
        SkillVFX.enemy_skill(get_parent(), id, zone_at, radius, global_rotation.y + lane_angle, skill_origin, element,
            visual_height * 0.58, strike, 0.0 if id == "highland_warden_zone" and strike > 0 else zone_duration, beam_end)
    if visual != null and id in ["orc_axe_cleave", "orc_triple_slam"]:
        SkillVFX.orc_axe(get_parent(), self, visual, id, element, radius, skill_target_position)
    match behavior:
        "guard":
            _skill_guard_time = float(active_skill["guard_duration"])
            if visual is MonsterKit:
                _guard_fx = SkillVFX.enemy_shield(visual._left_weapon, element, _skill_guard_time)
            return
        "howl":
            _alert_wolf_pack()
            return
        "rally":
            for ally: PrototypeEnemy in get_tree().get_nodes_in_group("prototype_enemies"):
                if not ally.dead and ally.family == family and ally.global_position.distance_to(global_position) <= radius:
                    ally.support_buff_scale = 1.18
                    ally.support_buff_time = 4.0
            return
        "guards":
            guards_requested.emit(self)
            return
        "summon":
            var count: int = int(ai.get("summon_limit", 0)) - _live_minion_count()
            if count > 0:
                minions_requested.emit(self, str(ai["summon_archetype"]), count)
            return
        "heal":
            for ally: PrototypeEnemy in allies:
                ally.heal(ally.maximum_health * float(ai.get("heal_ratio", 0.22)))
                ally.support_buff_scale = float(ai.get("buff_scale", 1.0))
                ally.support_buff_time = float(ai.get("buff_duration", 0.0))
                if active_skill.get("guard_allies", false):
                    ally._skill_guard_time = 2.0
            return
    if zone_duration > 0.0 and id != "highland_warden_zone":
        Elements.skill_zone(get_parent(), zone_at, radius * (0.62 if id == "ember_cleave" else 1.0),
            str(active_skill["zone"]), zone_duration)
    if hits and not Elements.attack_misses(element_state):
        var buff: float = support_buff_scale if support_buff_time > 0.0 else 1.0
        var amount: float = attack_damage * float(active_skill["damage_mult"]) * buff
        var previous_health: float = target.health
        var taken: float = target.take_damage(amount, global_position, element, self)
        _skirmish_retreat = float(ai.get("skirmish_retreat", 0.0)) + 0.55 if ai.has("skirmish_retreat") else 0.0
        if taken > 0.0:
            skill_damage_applied.emit(id, taken)
            if active_skill.has("drain"):
                heal(taken * float(active_skill["drain"]))
            if taken < previous_health:
                Elements.apply_skill_status(target, str(active_skill.get("status", "")),
                    float(active_skill.get("status_duration", 0.5)))
                var impulse: float = float(active_skill.get("impulse", 0.0))
                if not is_zero_approx(impulse):
                    var direction: Vector3 = aim.direction_to(destination) if shape == "vortex" else skill_direction
                    if direction.is_zero_approx():
                        direction = skill_direction
                    target.apply_skill_impulse(direction * impulse)
    if behavior == "explode":
        _apply_damage(health, false)

func _skill_motion() -> void:
    var motion: String = str(active_skill.get("motion", ""))
    if motion.is_empty():
        return
    var destination: Vector3 = skill_target_position
    if motion == "blink":
        destination += _flat(target.global_basis.z) * 1.1
    elif motion == "shield_dash":
        var dash_distance: float = minf(_flat(skill_target_position - skill_origin).length(),
            float(active_skill.get("dash_limit", 2.65)))
        destination = skill_origin + skill_direction * dash_distance
    var offset: Vector3 = _flat(destination - global_position)
    # Keep the dash on the walkable side of walls and other bodies.
    if not offset.is_zero_approx():
        if archetype_id == "mist_fox" and is_instance_valid(visual) and DisplayServer.get_name() != "headless":
            SkillVFX.foxfire_echo(get_parent(), visual, Elements.color(combat_element()))
        move_and_collide(offset * Elements.movement_scale(self))
    if motion == "blink" and visual != null:
        visual.show()
    elif motion == "leap" and visual != null:
        visual.position = Vector3.ZERO

static func _flat(at: Vector3) -> Vector3:
    return Vector3(at.x, 0.0, at.z)

func _alert_wolf_pack() -> void:
    var pack: String = get_meta("pack", "") if has_meta("pack") else ""
    for ally: PrototypeEnemy in get_tree().get_nodes_in_group("prototype_enemies"):
        if ally == self or ally.dead or ally.archetype_id != archetype_id:
            continue
        if ally.get_meta("pack", "") == pack and ally.global_position.distance_to(global_position) <= 14.0:
            ally.awakened = true
            ally.attack_timer = minf(ally.attack_timer, 0.45)
            ally.skill_cooldowns["wolf_howl"] = 24.0
            ally._pack_haste_time = 4.0
    _pack_haste_time = 4.0


func take_damage(amount: float, source: Vector3, crit: bool = false, element: String = "", attacker: Node3D = null) -> void:
    if dead:
        return
    if _returning and has_meta("overworld"):
        # Đang rút về chỗ cũ: miễn sát thương, để không thể kéo quái ra rồi đánh không phản kháng.
        return
    if element == "fire":
        amount *= float(ai.get("fire_damage_scale", 1.0))
    if archetype_id == "temple_eclipse_knight":
        var weakness: String = "dark" if eclipse_sun_stance else "light"
        if element != weakness:
            amount *= 0.5
    if role == "tank" and not Elements.is_stunned(element_state):
        var from_enemy := source - global_position
        from_enemy.y = 0.0
        if -global_transform.basis.z.dot(from_enemy.normalized()) >= 0.5:
            amount *= float(ai.get("front_damage_scale", 0.4))
    if _skill_guard_time > 0.0 and active_skill.get("behavior") == "guard":
        var incoming: Vector3 = source - global_position
        incoming.y = 0.0
        var front: bool = not incoming.is_zero_approx() and -global_transform.basis.z.dot(incoming.normalized()) >= 0.15
        if front and not Elements.is_stunned(element_state):
            amount *= float(active_skill["guard_front_scale"])
    elif _skill_guard_time > 0.0 or (combat_state == "windup" and active_skill.get("guard", false)):
        amount *= 0.65
    if is_instance_valid(attacker) and attacker is PrototypePlayer and attacker.stats != null:
        amount *= attacker.stats.wading_damage_scale(attacker.in_stream)
    var hit: Dictionary = {}
    if element != "":
        var armor_element: String = str(ai.get("armor_open_element", ""))
        var was_burning: bool = not armor_element.is_empty() and Elements.marked(element_state, armor_element)
        hit = Elements.apply_hit(self, element, amount, attacker)
        amount = float(hit["damage"])
        var reacted: bool = not str(hit.get("reaction_id", "")).is_empty()
        if armor_element.is_empty() and reacted:
            _reaction_armor_open = float(ai.get("reaction_armor_duration", 0.0))
        elif not armor_element.is_empty():
            var fire_consumed: bool = was_burning and reacted and not Elements.marked(element_state, armor_element)
            if element == armor_element or hit.get("reaction_element") == armor_element or fire_consumed:
                _reaction_armor_open = float(ai["reaction_armor_duration"])
                Elements.apply_skill_status(self, "burn", _reaction_armor_open)
    amount *= _reaction_armor_scale()
    if amount > 0.0:
        var damage_done: float = minf(amount, health)
        _nameplate_alert_time = 2.5
        _apply_damage(amount, crit)
        if is_instance_valid(attacker) and attacker is PrototypePlayer and attacker.stats != null:
            var stolen: float = damage_done * attacker.stats.affix_bonus("lifesteal") * 0.01
            if stolen > 0.0 and attacker.health > 0.0:
                attacker.heal(stolen)
        var knockback := global_position - source
        knockback.y = 0.0
        if not bool(ai.get("stationary", false)) and rank not in ["elite", "champion", "boss"]:
            # Đẩy lùi không cộng dồn vô hạn: nhiều đòn liên tiếp chỉ giữ tốc trượt tối đa 5 m/s.
            var push: Vector3 = Vector3(velocity.x, 0.0, velocity.z) + knockback.normalized() * 5.0
            push = push.limit_length(5.0)
            velocity.x = push.x
            velocity.z = push.z
    if amount > 0.0 or not hit.is_empty():
        element_hit_number.emit(roundi(amount), global_position + Vector3.UP * (visual_height + 0.2), crit, hit)

func _reaction_armor_scale() -> float:
    return float(ai.get("reaction_armor_scale", 1.0)) if _reaction_armor_open <= 0.0 else 1.0


func receive_element_damage(amount: float) -> bool:
    if not dead and element_shield.is_empty():
        _apply_damage(amount * _reaction_armor_scale(), false)
    return dead

func _apply_damage(amount: float, crit: bool) -> void:
    health = maxf(0.0, health - amount)
    if rank == "boss" and health > 0.0:
        var ratio := health / maximum_health if maximum_health > 0.0 else 0.0
        var next_phase := 1
        if archetype_id == "highland_ancient_dragon":
            if ratio <= 0.25:
                next_phase = 3
            elif ratio <= 0.60:
                next_phase = 2
        elif archetype_id in ["peak_star_keeper", "isles_kraken", "temple_twin_gods"]:
            next_phase = 2 if ratio <= 0.5 else 1
        elif ratio <= 0.3:
            next_phase = 3
        elif ratio <= 0.65:
            next_phase = 2
        if next_phase > boss_phase:
            _cancel_skill()
            boss_phase = next_phase
            if archetype_id == "peak_star_keeper":
                minions_requested.emit(self, "peak_wisp", 2)
            elif archetype_id == "isles_kraken":
                minions_requested.emit(self, "isles_tentacle", 3)
            elif archetype_id == "temple_twin_gods":
                _tint_temple_body(Color("#C5D4EB"))
                minions_requested.emit(self, "temple_moon_wraith", 2)
            elif archetype_id == "highland_ancient_dragon":
                if visual != null:
                    visual.position.y = 3.0 if boss_phase == 2 else 0.0
                if boss_phase == 2:
                    if visual != null:
                        visual.play("Dragon_Flying")
                    minions_requested.emit(self, "highland_drake", 2)
                else:
                    attack_speed = 1.25
                    if visual is MonsterKit:
                        (visual as MonsterKit).set_dragon_tint(Color("#FF7440"), 0.65)
            elif boss_phase == 2:
                var shield := Elements.shield_profile("boss")
                set_element_shield(str(shield["element"]), float(shield["hp"]))
            else:
                element_shield.clear()
            if archetype_id != "highland_ancient_dragon":
                attack_damage *= 1.22
            attack_timer = minf(attack_timer, 0.65)
            phase_changed.emit(boss_phase)
    if visual != null:
        if not (archetype_id == "highland_ancient_dragon" and boss_phase == 2 and health > 0.0) and (active_skill.get("behavior") != "guard" or _skill_guard_time <= 0.0):
            visual.play_once("Hit_B")
        EnemyLook.flash(self)
    if health_bar != null:
        health_bar.value = health
        health_bar.visible = health < maximum_health or health_bar.has_meta("fixed_hud")
    damage_number.emit(int(amount), global_position + Vector3.UP * (visual_height + 0.2), crit)
    if health <= 0.0:
        dead = true
        if is_instance_valid(nameplate):
            nameplate.visible = false
        var aura := get_node_or_null("ElementAura")
        if aura != null:
            aura.hide()
        for collider: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
            collider.set_deferred("disabled", true)
        _cancel_skill()
        defeated.emit(self)
        if visual != null:
            if archetype_id == "highland_ancient_dragon":
                visual.position.y = 0.0
            visual.play("Skeletons_Death" if _is_bone() else "Death_A")
        var tw: Tween = create_tween()
        tw.tween_interval(2.0)
        # Node3D không có modulate: thu nhỏ model rồi xoá.
        if visual != null:
            tw.tween_property(visual, "scale", Vector3(0.01, 0.01, 0.01), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
        tw.tween_callback(queue_free)
