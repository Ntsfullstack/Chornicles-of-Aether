class_name PrototypePlayer
extends CharacterBody3D
## Người chơi. Mọi con số chiến đấu lấy từ CharacterStats (prototype/rpg/character_stats.gd)
## và SkillDB (prototype/rpg/skill_db.gd).

signal health_changed(current: float, maximum: float)
signal energy_changed(current: float, maximum: float)  # = Mana
signal action_fired(action_name: String)
signal dodge_success
signal skill_failed(reason: String)
signal element_hit_number(amount: int, at: Vector3, crit: bool, hit: Dictionary)

const COMBO_MULT := [1.0, 1.1, 1.4]
const BUTTON_NAMES := ["skill_one", "skill_two", "ultimate"]

var element_state: Dictionary = {}
var stats: CharacterStats
var move_input: Vector2 = Vector2.ZERO
var health: float = 100.0
var energy: float = 80.0
var max_health: float = 100.0
var max_energy: float = 80.0
var speed: float = 6.0
var attack_cooldown: float = 0.0
var dodge_cooldown: float = 0.0
var cooldowns: Dictionary = {"jump_slash": 0.0, "whirlwind": 0.0, "sky_dance": 0.0}
var invulnerable_time: float = 0.0
var combo_step: int = 0
var combo_time: float = 0.0
var since_hit: float = 99.0
var target_provider: Callable
var enemies_provider: Callable
var visual
var attack_serial: int = 0
var respawn_point := Vector3(0.0, 0.4, 8.0)
## Bounds for the dungeon and standalone test scenes.
var move_bounds := WorldData.new().region_bounds("r0_village")
var open_world := false
var dash_windup: float = 0.0
var dash_time: float = 0.0
var dash_direction := Vector3.ZERO
var skill_lock_time: float = 0.0
var spinning_skill := false
var active_skill_ids: Array[String] = ["jump_slash", "whirlwind", "sky_dance"]

# Giữ tương thích với HUD cũ (2 nút kỹ năng đọc skill_cooldowns[0/1]).
var skill_cooldowns: Array:
    get:
        return [float(cooldowns.jump_slash), float(cooldowns.whirlwind)]


func setup(provider: Callable, all_enemies: Callable = Callable()) -> void:
    add_to_group("prototype_players")
    target_provider = provider
    enemies_provider = all_enemies


func bind_stats(s: CharacterStats) -> void:
    if stats != null and stats.changed.is_connected(refresh_stats):
        stats.changed.disconnect(refresh_stats)
    stats = s
    stats.changed.connect(refresh_stats)
    refresh_stats(true)

func skill_id_for_button(button_name: String) -> String:
    var index := BUTTON_NAMES.find(button_name)
    return active_skill_ids[index] if index >= 0 and index < active_skill_ids.size() else ""


## Cập nhật HP/Mana tối đa khi đổi trang bị / cộng điểm / lên cấp.
func refresh_stats(fill := false) -> void:
    var ids: Array = stats.character_def()["skills"]
    active_skill_ids = [str(ids[0]), stats.equipped_skill_two(), str(ids.back())]
    var d := stats.derived()
    var hp_ratio := health / max_health if max_health > 0.0 else 1.0
    max_health = d.hp
    max_energy = d.mana
    if fill:
        health = max_health
        energy = max_energy
    else:
        health = minf(max_health, max_health * hp_ratio)
        energy = minf(energy, max_energy)
    health_changed.emit(health, max_health)
    energy_changed.emit(energy, max_energy)


func set_visual(character: Node) -> void:
    visual = character
    if visual != null:
        visual.play("Idle_A")


func combat_element() -> String:
    return str(stats.character_def()["element"]) if stats != null else "none"


func _physics_process(delta: float) -> void:
    Elements.tick(self, delta)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
    dash_windup = maxf(0.0, dash_windup - delta)
    dash_time = maxf(0.0, dash_time - delta)
    skill_lock_time = maxf(0.0, skill_lock_time - delta)
    invulnerable_time = maxf(0.0, invulnerable_time - delta)
    combo_time = maxf(0.0, combo_time - delta)
    since_hit += delta
    for k in cooldowns:
        cooldowns[k] = maxf(0.0, float(cooldowns[k]) - delta)
    var keyboard: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var input_dir: Vector2 = keyboard if keyboard.length() > 0.05 else move_input
    var direction: Vector3 = Vector3(input_dir.x, 0.0, input_dir.y)
    var movement := Elements.movement_scale(self)
    if movement <= 0.0:
        velocity.x = 0.0
        velocity.z = 0.0
        dash_time = 0.0
        dash_windup = 0.0
    elif dash_windup > 0.0:
        velocity.x = move_toward(velocity.x, 0.0, delta * 80.0)
        velocity.z = move_toward(velocity.z, 0.0, delta * 80.0)
        if visual != null:
            visual.play("Dodge_Forward")
    elif dash_time > 0.0:
        velocity.x = dash_direction.x * 16.0 * movement
        velocity.z = dash_direction.z * 16.0 * movement
        if visual != null:
            visual.play("Dodge_Forward")
    elif skill_lock_time > 0.0:
        velocity.x = move_toward(velocity.x, 0.0, delta * 35.0)
        velocity.z = move_toward(velocity.z, 0.0, delta * 35.0)
        if spinning_skill:
            rotate_y(delta * TAU * 2.6)
            if visual != null:
                visual.play("Melee_2H_Attack_Spin")
    elif direction.length() > 0.05:
        direction = direction.normalized()
        velocity.x = move_toward(velocity.x, direction.x * speed * movement, delta * 30.0)
        velocity.z = move_toward(velocity.z, direction.z * speed * movement, delta * 30.0)
        look_at(global_position + direction, Vector3.UP)
        if visual != null and attack_cooldown <= 0.0:
            visual.play("Running_A")
    else:
        velocity.x = move_toward(velocity.x, 0.0, delta * 40.0)
        velocity.z = move_toward(velocity.z, 0.0, delta * 40.0)
        if visual != null and attack_cooldown <= 0.0:
            visual.play("Idle_A")
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    move_and_slide()
    if open_world and global_position.y < -8.0:
        global_position = respawn_point
        velocity = Vector3.ZERO
    if not open_world:
        global_position.x = clampf(global_position.x, move_bounds.position.x, move_bounds.end.x)
        global_position.z = clampf(global_position.z, move_bounds.position.y, move_bounds.end.y)
    if Input.is_action_just_pressed("attack"):
        attack()
    if Input.is_action_just_pressed("dodge"):
        dodge()
    if Input.is_action_just_pressed("skill_one"):
        skill(0)
    if Input.is_action_just_pressed("skill_two"):
        skill(1)
    if Input.is_action_just_pressed("ultimate"):
        ultimate()
    # Hồi Mana liên tục; hồi HP chậm khi không bị đánh 4 giây.
    if stats != null:
        var d := stats.derived()
        if energy < max_energy:
            energy = minf(max_energy, energy + delta * float(d.mana_regen))
            energy_changed.emit(energy, max_energy)
        if since_hit > 4.0 and health < max_health:
            heal(delta * max_health * 0.02)


func set_move_input(value: Vector2) -> void:
    move_input = value


func attack() -> void:
    if attack_cooldown > 0.0 or Elements.is_stunned(element_state):
        return
    attack_cooldown = 0.45
    combo_step = combo_step + 1 if combo_time > 0.0 else 1
    combo_step = clampi(combo_step, 1, 3)
    combo_time = 0.8
    var ranged := stats != null and stats.character_id in ["ranger", "mage"]
    if ranged and target_provider.is_valid():
        var enemy: Node3D = target_provider.call()
        if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < 8.0:
            look_at(Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z))
    action_fired.emit("attack_%d" % combo_step)
    attack_serial += 1
    if visual != null:
        var attack_anim: String = ["Melee_1H_Attack_Slice_Diagonal", "Melee_1H_Attack_Slice_Horizontal", "Melee_1H_Attack_Stab"][combo_step - 1]
        if ranged:
            attack_anim = "Ranged_Bow_Release" if stats.character_id == "ranger" else "Spellcast_Shoot"
        visual.play_once(attack_anim)
    _delayed_hit(attack_serial, 0.22 if ranged else 0.18, COMBO_MULT[combo_step - 1], false, 8.0 if ranged else 4.0, false,
        stats.attack_element() if stats != null else "none")


## Gây sát thương sau một nhịp (khớp thời điểm vung vũ khí trong animation).
func _delayed_hit(serial: int, delay: float, mult: float, is_skill: bool, reach: float, aoe: bool, element: String) -> void:
    await get_tree().create_timer(delay).timeout
    if serial != attack_serial or stats == null or Elements.is_stunned(element_state) or Elements.attack_misses(element_state):
        return
    var targets: Array = []
    if aoe and enemies_provider.is_valid():
        for e in enemies_provider.call():
            if is_instance_valid(e) and not e.dead and global_position.distance_to(e.global_position) < reach:
                targets.append(e)
    elif target_provider.is_valid():
        var enemy: Node = target_provider.call()
        if enemy != null and is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < reach:
            targets.append(enemy)
    if targets.size() == 1:
        look_at(Vector3(targets[0].global_position.x, global_position.y, targets[0].global_position.z), Vector3.UP)
    for t in targets:
        var roll: Array = stats.roll_damage(mult, is_skill)
        t.take_damage(float(roll[0]), global_position, bool(roll[1]), element, self)


func dodge() -> void:
    if dodge_cooldown > 0.0 or Elements.movement_scale(self) <= 0.0:
        return
    dodge_cooldown = 1.2
    invulnerable_time = 0.48
    var direction: Vector3 = Vector3(move_input.x, 0.0, move_input.y)
    var keyboard: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if keyboard.length() > 0.05:
        direction = Vector3(keyboard.x, 0.0, keyboard.y)
    if direction.length() < 0.1:
        direction = -global_transform.basis.z
    dash_direction = direction.normalized()
    dash_windup = 0.12
    dash_time = 0.34
    velocity = Vector3.ZERO
    if visual != null:
        visual.play_once("Dodge_Forward")
    action_fired.emit("dodge")


func skill(index: int) -> void:
    var safe_index := clampi(index, 0, 1)
    _cast(active_skill_ids[safe_index], "skill_%d" % (safe_index + 1))


func ultimate() -> void:
    _cast(active_skill_ids[2], "ultimate")


func can_cast(id: String) -> bool:
    return stats != null and not Elements.is_stunned(element_state) and SkillDB.get_for(id, stats.character_id).get("kind") == "active" and stats.skill_level(id) > 0 and float(cooldowns.get(id, 0.0)) <= 0.0 and energy >= SkillDB.mana_cost_for(id, stats.character_id)


func _cast(id: String, action_name: String) -> void:
    if stats == null or Elements.is_stunned(element_state):
        return
    var lv := stats.skill_level(id)
    if lv <= 0:
        skill_failed.emit("Chưa học kỹ năng")
        return
    if float(cooldowns.get(id, 0.0)) > 0.0:
        return
    var cost := SkillDB.mana_cost_for(id, stats.character_id)
    if energy < cost:
        skill_failed.emit("Không đủ Mana")
        return
    var d := SkillDB.get_for(id, stats.character_id)
    if d.get("kind") != "active":
        return
    if target_provider.is_valid() and id in ["fire_bolt", "aether_beam", "charged_shot", "multi_shot"]:
        var enemy: Node3D = target_provider.call()
        if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < float(d["range"]):
            var facing := Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z)
            if facing.distance_squared_to(global_position) > 0.0001:
                look_at(facing)
    energy -= cost
    energy_changed.emit(energy, max_energy)
    cooldowns[id] = SkillDB.cooldown_for(id, lv, stats.character_id)
    action_fired.emit(action_name)
    var anim := {"jump_slash": "Melee_1H_Attack_Jump_Chop", "whirlwind": "Melee_2H_Attack_Spin", "sky_dance": "Melee_2H_Attack_Spinning"}
    if visual != null:
        var fallback: String = {"knight": "Melee_1H_Attack_Chop", "mage": "Spellcast_Shoot", "ranger": "Ranged_Bow_Release", "barbarian": "Melee_2H_Attack_Chop"}.get(stats.character_id, "Melee_1H_Attack_Chop")
        visual.play_once(str(anim.get(id, fallback)))
    skill_lock_time = 1.2 if id == "whirlwind" else 0.7
    spinning_skill = id == "whirlwind"
    attack_serial += 1
    attack_cooldown = 0.5
    var multiplier := float(d["mult"]) + float(d.get("mult_per_level", 0.0)) * (lv - 1)
    _delayed_hit(attack_serial, 0.25, multiplier, true, float(d["range"]), bool(d.get("aoe", false)), SkillDB.element_for(id, stats.character_id))


func heal(amount: float) -> void:
    health = minf(max_health, health + amount * Elements.healing_scale(element_state))
    health_changed.emit(health, max_health)


func take_damage(amount: float, source: Vector3, element: String = "", attacker: Node3D = null) -> float:
    if invulnerable_time > 0.0:
        dodge_success.emit()
        return 0.0
    var armor := Elements.armor_scale(element_state)
    var taken := stats.incoming_damage(amount, armor) if stats != null else amount
    if taken < 0.0:
        dodge_success.emit()
        return 0.0
    if element != "":
        var hit := Elements.apply_hit(self, element, amount, attacker)
        var raw := float(hit["damage"])
        taken = stats.incoming_damage(raw, armor, false) if stats != null else raw
        element_hit_number.emit(roundi(taken), global_position + Vector3.UP * 2.1, false, hit)
    if visual != null:
        visual.play_once("Hit_A")
    var knockback := global_position - source
    knockback.y = 0.0
    velocity += knockback.normalized() * 4.0
    receive_element_damage(taken)
    return taken


func receive_element_damage(amount: float) -> bool:
    since_hit = 0.0
    health = maxf(0.0, health - amount)
    health_changed.emit(health, max_health)
    if health > 0.0:
        return false
    element_state.clear()
    attack_serial += 1
    health = max_health
    energy = max_energy
    global_position = respawn_point
    health_changed.emit(health, max_health)
    energy_changed.emit(energy, max_energy)
    return true
