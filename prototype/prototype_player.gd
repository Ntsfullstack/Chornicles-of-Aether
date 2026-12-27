class_name PrototypePlayer
extends CharacterBody3D
## Người chơi. Mọi con số chiến đấu lấy từ CharacterStats (prototype/rpg/character_stats.gd)
## và SkillDB (prototype/rpg/skill_db.gd).

signal health_changed(current: float, maximum: float)
signal energy_changed(current: float, maximum: float)  # = Mana
signal action_fired(action_name: String)
signal element_strike(origin: Vector3, direction: Vector3, reach: float, area: bool, element: String)
signal defeated
signal dodge_success
signal skill_failed(reason: String)
signal statuses_changed(statuses: Array[String])
signal element_hit_number(amount: int, at: Vector3, crit: bool, hit: Dictionary)
signal mystic_skill_used(skill_id: String)

const COMBO_MULT: Array[float] = [1.0, 1.1, 1.4, 1.55, 1.7]
const BUTTON_NAMES := ["skill_one", "skill_two", "ultimate"]
const R2Layout: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const R1Layout := preload("res://prototype/world/regions/r1_layout.gd")
const R3Layout := preload("res://prototype/world/regions/r3_layout.gd")
const R5Layout := preload("res://prototype/world/regions/r5_layout.gd")
const R6Layout := preload("res://prototype/world/regions/r6_layout.gd")
const R7Layout := preload("res://prototype/world/regions/r7_layout.gd")
const VFX: GDScript = preload("res://prototype/vfx.gd")
const SkillFxKitScript: GDScript = preload("res://prototype/vfx/skill_fx_kit.gd")


var element_state: Dictionary = {}
var active_statuses: Array[String] = []
var _skill_impulse: Vector3 = Vector3.ZERO
var _status_fx_cd: float = 0.0
var stats: CharacterStats
var move_input: Vector2 = Vector2.ZERO
var health: float = 100.0
var energy: float = 80.0
var max_health: float = 100.0
var max_energy: float = 80.0
var speed: float = 6.0
var _move_speed_scale: float = 1.0
var cold_stacks: int = 0
var _cold_elapsed: float = 0.0
var _cold_direction: int = 0
var attack_cooldown: float = 0.0
var dodge_cooldown: float = 0.0
const QUICK_POTION_COOLDOWN: float = 1.3
var quick_potion_cooldown: float = 0.0
var cooldowns: Dictionary = {"jump_slash": 0.0, "whirlwind": 0.0, "sky_dance": 0.0}
## Phòng Tập (chỉ bản debug): không hồi chiêu, mana luôn đầy, không mất máu.
var training_mode: bool = false
## Phòng Tập: ép nút ULTI dùng tuyệt kỹ lớp này (rỗng = theo cấp đã học như bình thường).
var ultimate_override: String = ""
var _martial_buff_time: float = 0.0
var _martial_parry_time: float = 0.0
var _martial_reflect: float = 0.0
var _martial_buff: Dictionary = {}
var _martial_shield: float = 0.0
var _martial_shield_time: float = 0.0
## Hồi chiêu riêng của các nội tại kích hoạt (hồi sinh, bọc băng, hoá thú).
var _passive_cooldowns: Dictionary = {}
var _martial_dash: Dictionary = {}
var _martial_hits: Dictionary = {}
var _martial_effects: Array[Node3D] = []
var invulnerable_time: float = 0.0
var combo_step: int = 0
var combo_time: float = 0.0
var last_weapon_class: String = ""
var bow_draw_time: float = -1.0
var attack_target: Vector3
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
var in_stream := false
var _water_stall_time: float = 0.0
var _water_last_position := Vector3.ZERO
var _water_ripple_time: float = 0.0
var _recovery_check_time: float = 0.0
var _check_loaded_position := false
var forest_bounds: Rect2
var coast_bounds: Rect2
var swamp_bounds: Rect2
var isles_bounds: Rect2
var temple_bounds: Rect2
var highland_bounds: Rect2
var mushroom_bounds: Rect2
var snow_bounds: Rect2
## prototype/world/late_layouts.gd (vùng thêm sau R9); prototype_main gán khi tạo người chơi.
var late_layouts: GDScript
var peak_bounds: Rect2
var body_collision: CollisionShape3D
var air_jumps_used: int = 0
var _fire_seal_cooldown: float = 0.0
## Thuần Thú: ngựa cưỡi (chạy nhanh hơn ngoài trận; đánh/né/kỹ năng/trúng đòn sẽ xuống ngựa).
const MOUNT_SPEED := 1.7
const HORSE_SCALE := 0.72
const HORSE_PATH := "res://assets/quaternius/animals/Horse.gltf"
var mounted: bool = false
var _horse: Node3D
var _horse_anim: AnimationPlayer
var _horse_skeleton: Skeleton3D
var _horse_saddle_bone: int = -1
var _horse_neck_bone: int = -1
var _rider_skeleton: Skeleton3D
var _mount_reins_l: MeshInstance3D
var _mount_reins_r: MeshInstance3D
var _mount_gallop_blend: float = 0.0
var _mount_cooldown: float = 0.0

# Giữ tương thích với HUD cũ (2 nút kỹ năng đọc skill_cooldowns[0/1]).
var skill_cooldowns: Array:
    get:
        return [float(cooldowns.jump_slash), float(cooldowns.whirlwind)]


## Khoảng sát thân quái (m) luôn chém trúng dù đang quay hướng khác.
const POINT_BLANK: float = 0.9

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
    var ids: Array[String] = stats.active_skill_ids()
    var ult_ids: Array[String] = stats.ultimate_skill_ids()
    var first: String = stats.equipped_skill_one() if not stats.equipped_skill_one().is_empty() else (ids[0] if not ids.is_empty() else "")
    var second: String = stats.equipped_skill_two()
    var ultimate_id: String = ult_ids[0] if not ult_ids.is_empty() else (ids.back() if not ids.is_empty() else "")
    # Tuyệt kỹ đã học nhiều cấp nhất (hoà thì chiêu học sau) được gắn vào nút ULTI,
    # để tuyệt kỹ mở ở cấp cao (vd. Trăng Rơi) không bị kẹt sau tuyệt kỹ đầu tiên.
    var best_level: int = 0
    for ult: String in ult_ids:
        var level: int = stats.skill_level(ult)
        if level > 0 and level >= best_level:
            best_level = level
            ultimate_id = ult
    if not ultimate_override.is_empty() and ultimate_override in ult_ids:
        ultimate_id = ultimate_override
    var martial_one: String = stats.equipped_martial_node("skill_one")
    var martial_two: String = stats.equipped_martial_node("skill_two")
    var martial_ultimate: String = stats.equipped_martial_node("ultimate")
    active_skill_ids = [martial_one if not martial_one.is_empty() else first, martial_two if not martial_two.is_empty() else second, martial_ultimate if not martial_ultimate.is_empty() else ultimate_id]
    var d := stats.derived()
    var hp_ratio := health / max_health if max_health > 0.0 else 1.0
    _move_speed_scale = float(d.move_speed)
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

func begin_gathering(tool_id: String) -> void:
    skill_lock_time = maxf(skill_lock_time, 0.82)
    attack_cooldown = maxf(attack_cooldown, 0.82)
    if visual != null:
        visual.play("Digging" if tool_id.contains("shovel") else "Pickaxing")

func end_gathering() -> void:
    if visual != null:
        visual.play("Idle_A")


func combat_element() -> String:
    return str(stats.character_def()["element"]) if stats != null else "none"


var _set_regen_time: float = 0.0


func _physics_process(delta: float) -> void:
    _tick_food(delta)
    quick_potion_cooldown = maxf(0.0, quick_potion_cooldown - delta)
    _fire_seal_cooldown = maxf(0.0, _fire_seal_cooldown - delta)
    _mount_cooldown = maxf(0.0, _mount_cooldown - delta)
    if mounted and not open_world:
        dismount()
    Elements.tick(self, delta)
    _update_statuses(delta)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
    dash_windup = maxf(0.0, dash_windup - delta)
    dash_time = maxf(0.0, dash_time - delta)
    skill_lock_time = maxf(0.0, skill_lock_time - delta)
    invulnerable_time = maxf(0.0, invulnerable_time - delta)
    combo_time = maxf(0.0, combo_time - delta)
    since_hit += delta
    for k in cooldowns:
        cooldowns[k] = 0.0 if training_mode else maxf(0.0, float(cooldowns[k]) - delta)
    if training_mode and energy < max_energy:
        energy = max_energy
        energy_changed.emit(energy, max_energy)
    _martial_buff_time = maxf(0.0, _martial_buff_time - delta)
    _martial_parry_time = maxf(0.0, _martial_parry_time - delta)
    _martial_shield_time = maxf(0.0, _martial_shield_time - delta)
    for key: String in _passive_cooldowns.keys():
        _passive_cooldowns[key] = maxf(0.0, float(_passive_cooldowns[key]) - delta)
    if _martial_shield_time <= 0.0:
        _martial_shield = 0.0
    var keyboard: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var input_dir: Vector2 = keyboard if keyboard.length() > 0.05 else move_input
    var direction: Vector3 = Vector3(input_dir.x, 0.0, input_dir.y)
    in_stream = open_world and (R1Layout.is_wading(_feet_at(global_position)) or _is_coast_water(_feet_at(global_position)) or R3Layout.is_wading(_feet_at(global_position)) or R5Layout.is_wading(_feet_at(global_position)) or (late_layouts != null and late_layouts.is_wading(_feet_at(global_position))))
    var wading_scale: float = 1.0 if (not in_stream or can_use_mystic("water_walk")) else 0.6
    var movement: float = Elements.movement_scale(self) * wading_scale * cold_movement_scale() * (MOUNT_SPEED if mounted else 1.0)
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
        velocity.x = move_toward(velocity.x, direction.x * speed * movement * _move_speed_scale, delta * 30.0)
        velocity.z = move_toward(velocity.z, direction.z * speed * movement * _move_speed_scale, delta * 30.0)
        look_at(global_position + direction, Vector3.UP)
        if mounted:
            _play_horse("Gallop")
            _mount_gallop_blend = move_toward(_mount_gallop_blend, 1.0, delta * 6.0)
        elif visual != null and attack_cooldown <= 0.0 and bow_draw_time < 0.0:
            visual.play("Running_A")
    else:
        velocity.x = move_toward(velocity.x, 0.0, delta * 40.0)
        velocity.z = move_toward(velocity.z, 0.0, delta * 40.0)
        if mounted:
            _play_horse("Idle")
            _mount_gallop_blend = move_toward(_mount_gallop_blend, 0.0, delta * 6.0)
        elif visual != null and attack_cooldown <= 0.0 and bow_draw_time < 0.0:
            visual.play("Idle_A")
    if mounted:
        _update_mount_pose(delta)
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        air_jumps_used = 0
    var impulse: Vector3 = _skill_impulse
    velocity += impulse
    var previous: Vector3 = global_position
    move_and_slide()
    _resolve_martial_dash(previous)
    velocity -= impulse
    _skill_impulse = _skill_impulse.move_toward(Vector3.ZERO, delta * 24.0)
    _update_position_recovery(delta, input_dir)
    if not open_world:
        global_position.x = clampf(global_position.x, move_bounds.position.x, move_bounds.end.x)
        global_position.z = clampf(global_position.z, move_bounds.position.y, move_bounds.end.y)
    if bow_draw_time >= 0.0:
        bow_draw_time += delta
        if stats.active_weapon_class() != "bow":
            bow_draw_time = -1.0
    if Input.is_action_just_pressed("attack"):
        begin_attack()
    if Input.is_action_just_released("attack"):
        release_attack()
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
        var d: Dictionary = stats.derived()
        var set_regen: float = float(d.set_regen)
        if set_regen <= 0.0 or health <= 0.0:
            _set_regen_time = 0.0
        else:
            _set_regen_time += delta
            while _set_regen_time >= 5.0:
                _set_regen_time -= 5.0
                if health < max_health:
                    health = minf(max_health, health + max_health * set_regen)
                    health_changed.emit(health, max_health)
        if energy < max_energy:
            energy = minf(max_energy, energy + delta * float(d.mana_regen))
            energy_changed.emit(energy, max_energy)
        if since_hit > 4.0 and health < max_health:
            heal(delta * max_health * 0.02)

func can_use_mystic(skill_id: String) -> bool:
    return stats != null and bool(stats.mystic_skills.get(skill_id, false))

func activate_mystic_skill(skill_id: String) -> bool:
    if not can_use_mystic(skill_id):
        return false
    if skill_id == "fire_seal" and _fire_seal_cooldown <= 0.0:
        _fire_seal_cooldown = 1.0
        mystic_skill_used.emit(skill_id)
        return true
    if skill_id == "taming" and _mount_cooldown <= 0.0:
        _mount_cooldown = 1.0
        if mounted:
            dismount()
        elif not open_world or not is_on_floor():
            return false
        else:
            mount()
        mystic_skill_used.emit(skill_id)
        return true
    return false


func mount() -> void:
    if mounted or not ResourceLoader.exists(HORSE_PATH):
        return
    _horse = (load(HORSE_PATH) as PackedScene).instantiate() as Node3D
    _horse.name = "Mount"
    _horse.rotation.y = PI
    _horse.scale = Vector3.ONE * HORSE_SCALE
    add_child(_horse)
    KayKitCharacter.apply_toon(_horse)
    _horse_anim = _horse.find_child("AnimationPlayer", true, false) as AnimationPlayer
    _horse_skeleton = _horse.find_child("Skeleton3D", true, false) as Skeleton3D
    _horse_saddle_bone = _horse_skeleton.find_bone("Torso2") if _horse_skeleton != null else -1
    _horse_neck_bone = _horse_skeleton.find_bone("Head") if _horse_skeleton != null else -1
    if _horse_neck_bone < 0 and _horse_skeleton != null:
        _horse_neck_bone = _horse_skeleton.find_bone("Neck2")
    _build_horse_saddle()
    mounted = true
    _mount_gallop_blend = 0.0
    if visual != null:
        _rider_skeleton = visual.find_child("Skeleton3D", true, false) as Skeleton3D
        _set_held_weapons_visible(false)
        if visual.animation_player != null:
            visual.animation_player.stop()
        visual.play("Idle_A")
        if visual.animation_player != null:
            visual.animation_player.pause()
        _apply_riding_pose()
    _play_horse("Idle")
    _update_mount_pose(0.0)


func dismount() -> void:
    if not mounted:
        return
    mounted = false
    if is_instance_valid(_horse):
        _horse.queue_free()
    _horse = null
    _horse_anim = null
    _horse_skeleton = null
    _horse_saddle_bone = -1
    _horse_neck_bone = -1
    _mount_reins_l = null
    _mount_reins_r = null
    if _rider_skeleton != null and is_instance_valid(_rider_skeleton):
        _rider_skeleton.reset_bone_poses()
    _rider_skeleton = null
    if visual != null:
        visual.position = Vector3.ZERO
        visual.rotation = Vector3(0.0, PI, 0.0)
        _set_held_weapons_visible(true)
        visual.play("Idle_A")


func _set_held_weapons_visible(show_weapons: bool) -> void:
    if visual == null or visual.model == null:
        return
    var skel: Skeleton3D = visual.find_child("Skeleton3D", true, false) as Skeleton3D
    if skel == null:
        return
    for child in skel.get_children():
        if child.has_meta("held_weapon") and child is Node3D:
            (child as Node3D).visible = show_weapons


func _build_horse_saddle() -> void:
    if _horse_skeleton == null or _horse_saddle_bone < 0:
        return
    var attach := BoneAttachment3D.new()
    attach.name = "SaddleAttachment"
    attach.bone_idx = _horse_saddle_bone
    _horse_skeleton.add_child(attach)
    # Tấm lót yên + yên da phong cách stylized fantasy (gắn trên Torso2; trục cục bộ +Z của Torso2 hướng LÊN).
    var leather := StandardMaterial3D.new()
    leather.albedo_color = Color("#4E2E1A")
    leather.roughness = 0.78
    var trim := StandardMaterial3D.new()
    trim.albedo_color = Color("#C99A42")
    trim.roughness = 0.45
    var blanket_mat := StandardMaterial3D.new()
    var class_col: Color = Color(str(CharacterDB.get_def(stats.character_id).get("color", "#4F7FA8"))) if stats != null else Color("#4F7FA8")
    blanket_mat.albedo_color = class_col.darkened(0.22)
    blanket_mat.roughness = 0.85

    # Thảm lót yên ôm gọn hai bên sườn + mặt trên lưng ngựa (local +Z của Torso2 hướng LÊN).
    var blanket := MeshInstance3D.new()
    var bmesh := BoxMesh.new()
    bmesh.size = Vector3(1.16, 1.06, 0.42)
    blanket.mesh = bmesh
    blanket.material_override = blanket_mat
    blanket.position = Vector3(0.0, 0.04, 0.34)
    attach.add_child(blanket)

    # Thân yên da ngồi chính nổi rõ trên thảm lót.
    var seat := MeshInstance3D.new()
    var smesh := BoxMesh.new()
    smesh.size = Vector3(0.96, 0.84, 0.16)
    seat.mesh = smesh
    seat.material_override = leather
    seat.position = Vector3(0.0, 0.04, 0.56)
    attach.add_child(seat)

    var pommel := MeshInstance3D.new()
    var pmesh := BoxMesh.new()
    pmesh.size = Vector3(0.56, 0.16, 0.20)
    pommel.mesh = pmesh
    pommel.material_override = trim
    pommel.position = Vector3(0.0, 0.42, 0.66)
    attach.add_child(pommel)

    var cantle := MeshInstance3D.new()
    var cmesh := BoxMesh.new()
    cmesh.size = Vector3(0.64, 0.16, 0.22)
    cantle.mesh = cmesh
    cantle.material_override = leather
    cantle.position = Vector3(0.0, -0.34, 0.68)
    attach.add_child(cantle)

    # Đai bàn đạp hai bên hông ngựa.
    for side: float in [-1.0, 1.0]:
        var strap := MeshInstance3D.new()
        var stmesh := BoxMesh.new()
        stmesh.size = Vector3(0.06, 0.12, 0.62)
        strap.mesh = stmesh
        strap.material_override = leather
        strap.position = Vector3(side * 0.57, 0.06, 0.22)
        attach.add_child(strap)

    # Hai dây cương da nối từ hai bên hàm ngựa (Head) về tay người cưỡi.
    var rein_mat := StandardMaterial3D.new()
    rein_mat.albedo_color = Color("#3A2112")
    rein_mat.roughness = 0.72
    var rein_mesh := CylinderMesh.new()
    rein_mesh.top_radius = 0.016
    rein_mesh.bottom_radius = 0.016
    rein_mesh.height = 1.0
    rein_mesh.radial_segments = 6
    _mount_reins_l = MeshInstance3D.new()
    _mount_reins_l.mesh = rein_mesh
    _mount_reins_l.material_override = rein_mat
    _horse.add_child(_mount_reins_l)
    _mount_reins_r = MeshInstance3D.new()
    _mount_reins_r.mesh = rein_mesh
    _mount_reins_r.material_override = rein_mat
    _horse.add_child(_mount_reins_r)


func _update_mount_pose(_delta: float) -> void:
    if not mounted or visual == null or _horse == null:
        return
    # Neo hông người cưỡi theo xương lưng Torso2 của ngựa để nhấp nhô khớp hoàn toàn với nhịp phi nước đại.
    var saddle_local := Vector3(0.0, 1.98, -0.05)
    var pitch_x: float = 0.0
    if _horse_skeleton != null and _horse_saddle_bone >= 0:
        var bone_global: Transform3D = _horse_skeleton.global_transform * _horse_skeleton.get_bone_global_pose(_horse_saddle_bone)
        saddle_local = to_local(bone_global.origin)
        pitch_x = lerpf(0.0, -0.10, _mount_gallop_blend)
    # Đặt gốc visual sao cho hông người cưỡi ngồi chắc trên mặt yên da, hai chân buông dọc hai bên hông ngựa.
    visual.position = Vector3(saddle_local.x, saddle_local.y - 0.14, saddle_local.z + 0.10)
    visual.rotation = Vector3(pitch_x, PI, 0.0)
    _apply_riding_pose()
    _update_mount_reins()


func _apply_riding_pose() -> void:
    if _rider_skeleton == null or not is_instance_valid(_rider_skeleton):
        return
    _rider_skeleton.reset_bone_poses()
    # Thân trên thẳng oai vệ khi đứng yên, hơi chúi tới trước khi phi nước đại.
    var lean: float = lerpf(0.04, 0.22, _mount_gallop_blend)
    _set_bone_euler(_rider_skeleton, "spine", Vector3(lean * 0.55, 0.0, 0.0))
    _set_bone_euler(_rider_skeleton, "chest", Vector3(lean * 0.45, 0.0, 0.0))
    _set_bone_euler(_rider_skeleton, "head", Vector3(-lean * 0.65, 0.0, 0.0))
    # Hệ toạ độ model KayKit: +X = Trái, +Y = Lên, +Z = Trước.
    # Đùi dang rộng ôm ngoài hai sườn ngựa, cẳng chân buông thẳng xuống dọc bàn đạp.
    _aim_bone(_rider_skeleton, "upperleg.l", Vector3(0.76, -0.82, 0.24))
    _aim_bone(_rider_skeleton, "lowerleg.l", Vector3(0.14, -0.98, -0.10))
    _aim_bone(_rider_skeleton, "upperleg.r", Vector3(-0.76, -0.82, 0.24))
    _aim_bone(_rider_skeleton, "lowerleg.r", Vector3(-0.14, -0.98, -0.10))
    # Hai tay hạ tự nhiên về phía trước ngực nắm dây cương.
    _aim_bone(_rider_skeleton, "upperarm.l", Vector3(0.28, -0.78, 0.54))
    _aim_bone(_rider_skeleton, "lowerarm.l", Vector3(-0.34, -0.14, 0.93))
    _aim_bone(_rider_skeleton, "upperarm.r", Vector3(-0.28, -0.78, 0.54))
    _aim_bone(_rider_skeleton, "lowerarm.r", Vector3(0.34, -0.14, 0.93))


func _aim_bone(skel: Skeleton3D, bone_name: String, target_dir_model: Vector3) -> void:
    var idx: int = skel.find_bone(bone_name)
    if idx < 0:
        return
    var parent_idx: int = skel.get_bone_parent(idx)
    var parent_basis: Basis = skel.get_bone_global_pose(parent_idx).basis if parent_idx >= 0 else Basis.IDENTITY
    var rest_basis: Basis = parent_basis * skel.get_bone_rest(idx).basis
    var cur_dir: Vector3 = rest_basis.y.normalized()
    var want_dir: Vector3 = target_dir_model.normalized()
    if cur_dir.dot(want_dir) < -0.999:
        want_dir = (want_dir + Vector3(0.01, 0.0, 0.01)).normalized()
    var q_model := Quaternion(cur_dir, want_dir)
    var q_rest := rest_basis.get_rotation_quaternion()
    var q_local := q_rest.inverse() * q_model * q_rest
    skel.set_bone_pose_rotation(idx, q_local)


func _set_bone_euler(skel: Skeleton3D, bone_name: String, euler_rad: Vector3) -> void:
    var idx: int = skel.find_bone(bone_name)
    if idx < 0:
        return
    skel.set_bone_pose_rotation(idx, Quaternion.from_euler(euler_rad))


func _update_mount_reins() -> void:
    if _horse == null or _horse_skeleton == null or _rider_skeleton == null:
        return
    if not is_instance_valid(_mount_reins_l) or not is_instance_valid(_mount_reins_r):
        return
    if _horse_neck_bone < 0:
        return
    var neck_world: Vector3 = (_horse_skeleton.global_transform * _horse_skeleton.get_bone_global_pose(_horse_neck_bone)).origin
    var neck_local: Vector3 = _horse.to_local(neck_world)
    var hl_idx: int = _rider_skeleton.find_bone("hand.l")
    var hr_idx: int = _rider_skeleton.find_bone("hand.r")
    if hl_idx < 0 or hr_idx < 0:
        return
    var hl_world: Vector3 = (_rider_skeleton.global_transform * _rider_skeleton.get_bone_global_pose(hl_idx)).origin
    var hr_world: Vector3 = (_rider_skeleton.global_transform * _rider_skeleton.get_bone_global_pose(hr_idx)).origin
    # Nối dây cương từ hai bên hàm/cổ ngựa (hệ _horse: +Z hướng ra đầu ngựa, +X là bên trái ngựa).
    _place_rein(_mount_reins_l, neck_local + Vector3(-0.26, -0.16, 0.12), _horse.to_local(hl_world))
    _place_rein(_mount_reins_r, neck_local + Vector3(0.26, -0.16, 0.12), _horse.to_local(hr_world))


func _place_rein(mesh_node: MeshInstance3D, a: Vector3, b: Vector3) -> void:
    var diff: Vector3 = b - a
    var dist: float = diff.length()
    if dist < 0.05:
        mesh_node.visible = false
        return
    mesh_node.visible = true
    var up_axis: Vector3 = diff / dist
    var ref: Vector3 = Vector3.RIGHT if absf(up_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
    var x_axis: Vector3 = ref.cross(up_axis).normalized()
    var z_axis: Vector3 = x_axis.cross(up_axis).normalized()
    mesh_node.transform = Transform3D(Basis(x_axis, up_axis * dist, z_axis), (a + b) * 0.5)


func _play_horse(anim: String) -> void:
    if _horse_anim == null:
        return
    for name_candidate: String in [anim, "AnimalArmature|" + anim, "HorseArmature|" + anim]:
        if _horse_anim.has_animation(name_candidate):
            if _horse_anim.current_animation != name_candidate:
                _horse_anim.play(name_candidate, 0.2)
            return
    for full: String in _horse_anim.get_animation_list():
        if full.ends_with("|" + anim) or full == anim:
            if _horse_anim.current_animation != full:
                _horse_anim.play(full, 0.2)
            return


func validate_loaded_position() -> void:
    _check_loaded_position = true


func _feet_at(at: Vector3) -> Vector3:
    if not is_instance_valid(body_collision):
        return at
    var capsule := body_collision.shape as CapsuleShape3D
    return at + Vector3.UP * (body_collision.position.y - capsule.height * 0.5)


func _update_position_recovery(delta: float, input_dir: Vector2) -> void:
    if not open_world:
        _water_stall_time = 0.0
        return
    var at := global_position
    var planar := Vector2(at.x, at.z)
    var in_forest := forest_bounds.has_point(planar)
    var in_coast := coast_bounds.has_point(planar)
    var in_swamp := swamp_bounds.has_point(planar)
    var in_peak := peak_bounds.has_point(planar)
    var in_isles := isles_bounds.has_point(planar)
    var in_temple := temple_bounds.has_point(planar) and at.y > R6Layout.BASE - 40.0
    var in_highland := highland_bounds.has_point(planar) and at.y > R7Layout.BASE - 40.0
    var in_mushroom := mushroom_bounds.has_point(planar)
    var in_snow := snow_bounds.has_point(planar)
    var late_bounds: Rect2 = late_layouts.bounds_at(at) if late_layouts != null else Rect2()
    var in_late: bool = late_bounds.has_area()
    if in_stream and input_dir.length_squared() > 0.0025:
        if planar.distance_squared_to(Vector2(_water_last_position.x, _water_last_position.z)) < 0.01:
            _water_stall_time += delta
        else:
            _water_stall_time = 0.0
            _water_last_position = at
            _water_ripple_time -= delta
            if _water_ripple_time <= 0.0 and is_on_floor():
                var surface: float = at.y + 0.3 if in_late else R2Layout.WATER_Y if in_coast or in_isles else (R3Layout.WATER_Y if in_swamp else R1Layout.WATER_Y)
                VFX.water_ripple(get_parent(), Vector3(at.x, surface, at.z))
                _water_ripple_time = 0.22
    else:
        _water_stall_time = 0.0
        _water_last_position = at
    _recovery_check_time -= delta
    var below_ground := false
    var invalid_save := false
    if _check_loaded_position or ((in_forest or in_coast or in_swamp or in_peak or in_isles or in_temple or in_highland or in_mushroom or in_snow or in_late) and not is_on_floor() and _recovery_check_time <= 0.0):
        var hit := _ground_hit(at, in_forest or in_coast or in_swamp or in_peak or in_isles or in_temple or in_highland or in_mushroom or in_snow or in_late)
        below_ground = not hit.is_empty() and _feet_at(at).y < hit.position.y - 0.32
        invalid_save = _check_loaded_position and (in_stream or not _fits_at(at + Vector3.UP * 0.08))
        _check_loaded_position = false
        _recovery_check_time = 0.22
    if below_ground or invalid_save or _water_stall_time >= 3.0 or at.y < -8.0 or (in_forest and R1Layout.under_bridge(at)):
        var terrain_bounds: Rect2 = coast_bounds if in_coast else (swamp_bounds if in_swamp else (peak_bounds if in_peak else (isles_bounds if in_isles else (temple_bounds if in_temple else (highland_bounds if in_highland else (mushroom_bounds if in_mushroom else (snow_bounds if in_snow else (forest_bounds if in_forest else late_bounds))))))))
        _recover_to_walkable_ground(terrain_bounds)

func _is_coast_water(at: Vector3) -> bool:
    if not coast_bounds.has_point(Vector2(at.x, at.z)):
        return false
    if at.y >= R2Layout.WATER_Y - 0.04:
        return false
    # Biển ngoài bờ + Sông Cửa Biển (lòng sông cạn, lội được).
    return at.x > R2Layout.shore(at.z) - 0.5 or R2Layout.river_edge(Vector2(at.x, at.z)) < 0.6


func _ground_hit(at: Vector3, in_terrain: bool) -> Dictionary:
    # Tia từ đủ cao cho núi R4 (mặt đất tới ~50 m).
    var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, maxf(27.0, at.y + 30.0), at.z),
        Vector3(at.x, -8.0, at.z), R1Layout.TERRAIN_LAYER if in_terrain else 1)
    ray.exclude = [get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(ray)


func _fits_at(at: Vector3) -> bool:
    if not is_instance_valid(body_collision):
        return true
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = body_collision.shape
    query.transform = Transform3D(Basis.IDENTITY, at + body_collision.position)
    query.collision_mask = collision_mask
    query.exclude = [get_rid()]
    return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _recover_to_walkable_ground(terrain_bounds: Rect2) -> void:
    var at := global_position
    var best := Vector3.INF
    for radius: float in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 7.0, 9.0, 12.0]:
        var best_distance := INF
        for direction in (1 if radius == 0.0 else 16):
            var offset := Vector2.from_angle(TAU * direction / 16.0) * radius
            var sample := at + Vector3(offset.x, 0.0, offset.y)
            var planar: Vector2 = Vector2(sample.x, sample.z)
            if terrain_bounds.has_area() and not terrain_bounds.grow(-0.6).has_point(planar):
                continue
            if coast_bounds.has_point(planar) and not R2Layout.walkable(planar):
                continue
            var hit := _ground_hit(sample, terrain_bounds.has_area())
            if hit.is_empty() or hit.normal.y < cos(floor_max_angle):
                continue
            var point: Vector3 = hit.position
            var candidate := point + (at - _feet_at(at)) + Vector3.UP * 0.22
            var coast_water: bool = _is_coast_water(point)
            if isles_bounds.has_point(planar) and (not R5Layout.walkable(planar) or R5Layout.is_wading(point)):
                continue
            if temple_bounds.has_point(planar) and at.y > R6Layout.BASE - 40.0 and not R6Layout.walkable(planar):
                continue
            if highland_bounds.has_point(planar) and at.y > R7Layout.BASE - 40.0 and not R7Layout.walkable(planar):
                continue
            if R1Layout.is_wading(point) or R3Layout.is_wading(point) or coast_water or R1Layout.under_bridge(candidate) or not _fits_at(candidate):
                continue
            var distance := absf(at.y - point.y)
            if distance < best_distance:
                best = candidate
                best_distance = distance
        if best.is_finite():
            break
    global_position = best if best.is_finite() else respawn_point
    velocity = Vector3.ZERO
    dash_time = 0.0
    dash_windup = 0.0
    _water_stall_time = 0.0
    _water_last_position = global_position


func set_move_input(value: Vector2) -> void:
    move_input = value


func begin_attack() -> void:
    if stats == null or stats.active_weapon_class() != "bow":
        attack()
    elif attack_cooldown <= 0.0 and bow_draw_time < 0.0 and not Elements.is_stunned(element_state):
        bow_draw_time = 0.0
        if visual != null:
            visual.play_once("Ranged_Bow_Draw")


func release_attack() -> void:
    if bow_draw_time < 0.0:
        return
    var charge: float = clampf(bow_draw_time / 0.85, 0.0, 1.0)
    bow_draw_time = -1.0
    combo_time = 0.0
    if stats != null and stats.active_weapon_class() == "bow":
        attack(charge)


func attack(charge: float = 0.0) -> void:
    dismount()
    if attack_cooldown > 0.0 or Elements.is_stunned(element_state):
        return
    var weapon_class: String = stats.active_weapon_class() if stats != null else "one_hand"
    var profile: Dictionary = weapon_profile(weapon_class)
    var limit: int = int(profile["combo"])
    var continuing: bool = combo_time > 0.0 and last_weapon_class == weapon_class
    combo_step = combo_step % limit + 1 if continuing else 1
    last_weapon_class = weapon_class
    attack_cooldown = 0.45 / float(profile["attack_speed"])
    combo_time = attack_cooldown + 0.55
    var finisher: bool = combo_step == limit
    var ranged: bool = weapon_class in ["bow", "crossbow", "wand_orb", "staff"]
    var reach: float = float(profile["reach"])
    var arc: float = float(profile["arc"])
    var mult: float = float(profile["damage"]) * COMBO_MULT[combo_step - 1]
    if weapon_class == "bow":
        reach *= 1.0 + charge * 0.25
        mult *= 1.0 + charge * 0.65
    if finisher and weapon_class == "two_hand":
        arc = maxf(arc, 150.0)
    var enemy: Node3D = target_provider.call() if target_provider.is_valid() else null
    # Stationary melee attacks auto-face, while movement keeps the chosen direction.
    if (ranged or not _has_move_intent()) and _in_weapon_arc(enemy, reach, 360.0):
        look_at(Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z))
    var forward: Vector3 = -global_basis.z
    attack_target = global_position + forward * reach
    if _in_weapon_arc(enemy, reach, arc):
        attack_target = enemy.global_position
        if enemy is PrototypeEnemy:
            enemy.mark_targeted()
    if visual != null:
        visual.play_once(attack_animation(weapon_class, combo_step))
    action_fired.emit("attack_%d" % combo_step)
    attack_serial += 1
    var element: String = stats.attack_element() if stats != null else "none"
    _weapon_hit(attack_serial, 0.22 if ranged else 0.18, weapon_class, finisher, mult, reach, arc, element, forward)


func _has_move_intent() -> bool:
    return move_input.length_squared() > 0.01 or Input.get_vector("move_left", "move_right", "move_up", "move_down").length_squared() > 0.01


func _in_weapon_arc(target: Node3D, reach: float, arc: float, direction: Vector3 = Vector3.ZERO) -> bool:
    if not is_instance_valid(target):
        return false
    var offset: Vector3 = target.global_position - global_position
    if absf(offset.y) > 2.0:
        return false
    offset.y = 0.0
    # Reach counts to the edge of the target's body, not its centre, so big enemies are hittable up close.
    var body: float = _body_radius(target)
    var distance: float = offset.length()
    if distance - body > reach:
        return false
    # Point-blank: an enemy pressed against the player is always hit, whatever the facing.
    if distance <= body + POINT_BLANK:
        return true
    var facing: Vector3 = -global_basis.z if direction == Vector3.ZERO else direction
    # Widen the cone by the angle the body covers at this distance.
    var half: float = deg_to_rad(arc * 0.5) + atan2(body, distance)
    return facing.dot(offset.normalized()) >= cos(minf(half, PI)) - 0.001


func _body_radius(target: Object) -> float:
    var radius: Variant = target.get("body_radius")
    return float(radius) if radius != null else 0.0


## Kiểm tra thuần dùng chung cho vòng báo tầm đánh và đòn đánh cơ bản.
func basic_attack_would_hit(enemy: Node3D) -> bool:
    if not is_instance_valid(enemy) or (enemy is PrototypeEnemy and enemy.dead):
        return false
    var weapon_class: String = stats.active_weapon_class() if stats != null else "one_hand"
    var profile: Dictionary = weapon_profile(weapon_class)
    return _in_weapon_arc(enemy, float(profile["reach"]), float(profile["arc"]))


func _weapon_hit(serial: int, delay: float, weapon_class: String, finisher: bool, mult: float,
        reach: float, arc: float, element: String, forward: Vector3) -> void:
    await get_tree().create_timer(delay).timeout
    if serial != attack_serial or stats == null or Elements.is_stunned(element_state) or Elements.attack_misses(element_state):
        return
    var staff_pulse: bool = finisher and weapon_class == "staff"
    var sweep: bool = weapon_class == "two_hand" or (finisher and weapon_class in ["polearm", "staff", "crossbow"])
    element_strike.emit(global_position, forward, reach, finisher and weapon_class == "staff", element)
    var enemies: Array = enemies_provider.call() if enemies_provider.is_valid() else []
    if enemies.is_empty() and target_provider.is_valid():
        enemies = [target_provider.call()]
    var targets: Array[Node3D] = []
    for enemy: Node3D in enemies:
        if not _in_weapon_arc(enemy, reach, 360.0 if staff_pulse else arc, forward) or enemy.dead:
            continue
        if staff_pulse and enemy.global_position.distance_squared_to(attack_target) > 2.8 * 2.8:
            continue
        if finisher and weapon_class in ["polearm", "crossbow"]:
            var offset: Vector3 = enemy.global_position - global_position
            offset.y = 0.0
            if offset.slide(forward).length() > 0.72:
                continue
        targets.append(enemy)
    targets.sort_custom(func(a: Node3D, b: Node3D) -> bool:
        return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
    for index in (targets.size() if sweep else mini(targets.size(), 1)):
        var target: Node3D = targets[index]
        var damage: float = mult
        if weapon_class == "dagger" and (-target.global_basis.z).dot(forward) > 0.65:
            damage *= 1.5
        var roll: Array = stats.roll_damage(damage, false)
        var alive: bool = not target.dead
        target.take_damage(float(roll[0]) * _damage_bonus(element) * _passive_vs(target, bool(roll[1])), global_position, bool(roll[1]), element, self)
        _after_hit(target, alive, bool(roll[1]), true)
        if not finisher or target.dead or target.rank == "boss":
            continue
        if weapon_class in ["two_hand", "one_hand_shield", "fist"]:
            Elements.stun(target.element_state, 0.5 if weapon_class == "two_hand" else 0.3)
        if weapon_class == "fist":
            target.velocity.y = maxf(target.velocity.y, 4.8)
    if finisher and weapon_class == "one_hand_shield":
        invulnerable_time = maxf(invulnerable_time, 0.24)
    if _martial_buff_time > 0.0 and not targets.is_empty():
        _buff_on_hit(targets[0].global_position)


## Hiệu ứng của chiêu biến hình đang bật khi đòn đánh thường trúng: hút máu + vụ nổ/linh thú tại mục tiêu.
func _buff_on_hit(at: Vector3) -> void:
    var steal: float = float(_martial_buff.get("lifesteal", 0.0))
    if steal > 0.0:
        heal(max_health * steal * 0.1)
    var recipe: String = str(_martial_buff.get("on_hit", ""))
    if recipe.is_empty():
        return
    var element: String = str(_martial_buff.get("element", "none"))
    SkillFxKitScript.play(get_parent(), recipe, at, rotation.y, element)
    var radius: float = float(_martial_buff.get("on_hit_radius", 2.5))
    for enemy: PrototypeEnemy in _martial_enemies():
        if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(at) <= radius + _body_radius(enemy):
            _martial_hit(enemy, float(_martial_buff.get("on_hit_power", 1.0)), at, element, str(_martial_buff.get("school", "")))


static func weapon_profile(weapon_class: String) -> Dictionary:
    return WeaponTypes.profile(weapon_class)


# Động tác khi tung chiêu. "attack"/"dash"/"cast" là bí danh; còn lại là tên animation KayKit
# (Melee_Block_Attack, Melee_2H_Attack_Spin, Jump_Full_Long, Ranged_Magic_Summon, Throw...).
# Tên không có trong bộ animation thì lùi về đòn đánh của vũ khí đang cầm.
func _play_skill_anim(animation: String) -> void:
    if visual == null:
        return
    var resolved: String = {"dash": "Dodge_Forward", "cast": "Ranged_Magic_Shoot"}.get(animation, animation)
    if resolved == "attack" or not visual.has_anim(resolved):
        resolved = attack_animation(stats.active_weapon_class(), 1)
    visual.play_once(resolved)


static func attack_animation(weapon_class: String, step: int) -> String:
    var clips: Array = WeaponTypes.profile(weapon_class)["animations"]
    return str(clips[clampi(step - 1, 0, clips.size() - 1)])


## Gây sát thương sau một nhịp (khớp thời điểm vung vũ khí trong animation).
func _delayed_hit(serial: int, delay: float, mult: float, is_skill: bool, reach: float, aoe: bool, element: String,
        status: String = "", status_time: float = 1.5, center: Vector3 = Vector3.INF) -> void:
    await get_tree().create_timer(delay).timeout
    if stats == null or (center == Vector3.INF and (serial != attack_serial or Elements.is_stunned(element_state) or Elements.attack_misses(element_state))):
        return
    var hub: Vector3 = global_position if center == Vector3.INF else center
    if center == Vector3.INF:
        element_strike.emit(global_position, -global_basis.z, reach, aoe, element)
    var targets: Array = []
    if aoe and enemies_provider.is_valid():
        for e in enemies_provider.call():
            if is_instance_valid(e) and not e.dead and hub.distance_to(e.global_position) - _body_radius(e) < reach:
                targets.append(e)
    elif target_provider.is_valid():
        var enemy: Node = target_provider.call()
        if enemy != null and is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) - _body_radius(enemy) < reach:
            targets.append(enemy)
    if targets.size() == 1 and center == Vector3.INF:
        look_at(Vector3(targets[0].global_position.x, global_position.y, targets[0].global_position.z), Vector3.UP)
    for t in targets:
        var roll: Array = stats.roll_damage(mult, is_skill)
        var alive: bool = not t.dead
        t.take_damage(float(roll[0]) * _damage_bonus(element) * _passive_vs(t, bool(roll[1])), hub, bool(roll[1]), element, self)
        _after_hit(t, alive, bool(roll[1]), false)
        if t is PrototypeEnemy:
            _apply_hit_status(t, status, status_time)


func dodge() -> void:
    dismount()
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
    _martial_dash.clear()
    dash_windup = 0.12
    dash_time = 0.34
    velocity = Vector3.ZERO
    if visual != null:
        visual.play_once("Dodge_Forward")
    action_fired.emit("dodge")


func skill(index: int) -> void:
    dismount()
    var safe_index := clampi(index, 0, 1)
    var slot: String = "skill_one" if safe_index == 0 else "skill_two"
    if not _cast_martial(slot, "skill_%d" % (safe_index + 1)):
        _cast(active_skill_ids[safe_index], "skill_%d" % (safe_index + 1))


func ultimate() -> void:
    dismount()
    if not _cast_martial("ultimate", "ultimate"):
        _cast(active_skill_ids[2], "ultimate")

func martial_profile_for_button(button: String) -> Dictionary:
    return stats.martial_cast_profile(button) if stats != null else {}

func _cast_martial(slot: String, action_name: String) -> bool:
    var profile := martial_profile_for_button(slot)
    if profile.is_empty():
        return false
    if str(profile.get("vfx_recipe", "")).begins_with("legacy:"):
        # Nút gốc = kỹ năng lớp cùng mã: tung đúng kỹ năng đó (số liệu, trạng thái, nhịp đánh).
        var skill_id: String = str(profile.get("vfx_recipe", "")).substr(7)
        var before: float = float(cooldowns.get(skill_id, 0.0))
        _cast(skill_id, action_name)
        if float(cooldowns.get(skill_id, 0.0)) > before:
            var reach_legacy: float = float(profile.get("range", 5.0))
            var aim: Node3D = target_provider.call() if target_provider.is_valid() else null
            var at: Vector3 = global_position - global_basis.z * reach_legacy
            if is_instance_valid(aim) and global_position.distance_to(aim.global_position) < reach_legacy:
                at = aim.global_position
            SkillVFX.class_skill(get_parent(), self, skill_id, at, visual)
        return true
    var node_id: String = str(profile.get("id", ""))
    var values: Dictionary = profile.get("stats", {})
    var cost: float = stats.skill_mana_cost(float(values.get("mana", 0.0)))
    if Elements.is_stunned(element_state) or float(cooldowns.get(node_id, 0.0)) > 0.0:
        return true
    if energy < cost:
        skill_failed.emit("Không đủ mana")
        return true
    energy -= cost
    energy_changed.emit(energy, max_energy)
    cooldowns[node_id] = stats.skill_cooldown(float(values.get("cooldown", 0.0)))
    _unique_passive_on_skill()  # Items B6: nội tại vũ khí UR (chỉ khi đang cầm)
    attack_serial += 1
    attack_cooldown = maxf(attack_cooldown, 0.45)
    var animation: String = str(profile.get("anim", "attack"))
    _play_skill_anim(animation)
    action_fired.emit(action_name)
    var mechanic: String = str(profile.get("mechanic", "combo"))
    var origin: Vector3 = global_position
    var reach: float = float(profile.get("range", 5.0))
    var lock: Node3D = target_provider.call() if target_provider.is_valid() else null
    if is_instance_valid(lock) and origin.distance_to(lock.global_position) <= reach + 2.0:
        var look: Vector3 = Vector3(lock.global_position.x, origin.y, lock.global_position.z)
        if look.distance_squared_to(origin) > 0.0001:
            look_at(look)
    var facing: Vector3 = -global_basis.z
    var recipe: String = str(profile.get("vfx_recipe", ""))
    var element: String = str(profile.get("element", "none"))
    var power: float = float(values.get("power", 1.0))
    var school: String = str(profile.get("school", ""))
    var target: Node3D = target_provider.call() if target_provider.is_valid() else null
    var aimed: Vector3 = origin + facing * minf(reach, 3.0)
    if is_instance_valid(target) and origin.distance_to(target.global_position) <= reach:
        aimed = target.global_position
    var run_values: Dictionary = values.duplicate()
    run_values["_node"] = node_id
    _run_mechanic(mechanic, recipe, element, power, reach, run_values, school, origin, facing, aimed)
    return true

## Bộ xử lý cơ chế dùng chung cho Chiến Kỹ và kỹ năng lớp có trường "mechanic".
## values (từ params của Chiến Kỹ hoặc định nghĩa kỹ năng): duration, radius, hits, targets, pierce, fan,
## arc, status, status_time, heal, heal_per_hit, shield, buff_damage, buff_dodge, buff_dr, lifesteal,
## reflect, refund, execute, invulnerable, reset_cooldowns, final_crit, backstab, detonate, aura.
func _run_mechanic(mechanic: String, recipe: String, element: String, power: float, reach: float,
        values: Dictionary, school: String, origin: Vector3, facing: Vector3, aimed: Vector3) -> void:
    var effects_parent: Node = get_parent()
    var status: String = str(values.get("status", ""))
    var status_time: float = float(values.get("status_time", 1.5))
    var hits: int = maxi(1, int(values.get("hits", 1)))
    var fx: Dictionary = values
    _martial_support(values, mechanic, origin, reach, element, school)
    match mechanic:
        "dash":
            SkillFxKitScript.play(effects_parent, recipe, origin, rotation.y, element)
            dash_direction = facing
            dash_windup = 0.0
            dash_time = clampf(reach / 16.0, 0.2, 0.7) if values.has("range") else 0.34
            _martial_dash = {"power": power / hits, "element": element, "school": school, "hits": {},
                "status": status, "status_time": status_time, "repeat": hits, "fx": fx}
        "projectile":
            SkillFxKitScript.play(effects_parent, recipe, origin, rotation.y, element, 1.0, -1.0, aimed)
            _martial_projectile(origin, facing, reach, power, element, school, maxi(1, int(values.get("pierce", 1))), status, status_time, fx)
        "field", "trap", "summon":
            var duration: float = float(values.get("duration", 5.0 if mechanic == "summon" else 3.5))
            var radius: float = float(values.get("radius", minf(reach, 6.0) if values.has("range") and mechanic != "summon" else 3.0))
            var ticks: float = maxf(1.0, ceilf(duration / (0.8 if mechanic == "summon" else 0.5)))
            # Tổng sát thương cả vùng ≈ (1,5 + 0,1×thời gian)× hệ số, chia đều cho các nhịp.
            var per_tick: float = power * (1.5 + 0.1 * duration) / ticks
            # ground_target: vùng rơi xuống chỗ quái (mưa thiên thạch, sao băng) thay vì quanh chân người chơi.
            var zone_at: Vector3 = aimed if mechanic != "field" or reach <= 6.0 or bool(values.get("ground_target", false)) else origin
            _martial_zone(recipe, zone_at, per_tick, school, element, mechanic,
                duration, radius, status if not status.is_empty() else ("slow" if mechanic == "trap" else ""), fx)
        "buff", "counter":
            SkillFxKitScript.play(effects_parent, recipe, origin, rotation.y, element)
            if mechanic == "counter":
                _martial_parry_time = float(values.get("duration", 1.25))
                _martial_reflect = float(values.get("reflect", 0.0))
        _:
            SkillFxKitScript.play(effects_parent, recipe, origin, rotation.y, element, 1.0, -1.0, aimed)
            var impact: float = 0.2
            var layers: Array = SkillFxKitScript.info(recipe).get("layers", [])
            for layer: Dictionary in layers:
                impact = maxf(impact, float(layer.get("delay", 0.0)))
            var arc: float = float(values.get("arc", 360.0 if mechanic in ["ultimate", "control", "reaction"] else 140.0))
            if bool(values.get("fan", false)):
                arc = minf(arc, 70.0)
            # ground_target: nổ tại chỗ quái (sao chổi rơi) với bán kính radius, không phải quanh người chơi.
            var ground: bool = bool(values.get("ground_target", false))
            var burst_at: Vector3 = aimed if ground else origin
            var burst_reach: float = float(values.get("radius", maxf(4.0, reach * 0.6))) if ground else reach
            if ground:
                arc = 360.0
            for hit: int in hits:
                var hit_power: float = power / hits
                if hit == hits - 1 and bool(values.get("final_crit", false)):
                    hit_power *= 1.5
                _martial_burst(impact + 0.15 * hit, burst_at, facing, burst_reach, arc, hit_power, school, element, 0,
                    mechanic == "control" and hit == 0, status, status_time, fx)

## Hiệu ứng lên bản thân khi tung chiêu: hồi máu, khiên, buff, bất tử, hồi chiêu, và trạng thái vùng quanh người.
func _martial_support(values: Dictionary, mechanic: String, origin: Vector3, reach: float, element: String, school: String) -> void:
    if values.has("heal"):
        heal(max_health * float(values["heal"]))
    if values.has("shield"):
        _martial_shield = max_health * float(values["shield"])
        _martial_shield_time = float(values.get("duration", 6.0))
    var buff: Dictionary = {}
    for key: String in ["buff_damage", "buff_dodge", "buff_dr", "lifesteal"]:
        if values.has(key) and (key != "lifesteal" or mechanic == "buff"):
            buff[key] = float(values[key])
    # Biến hình (Hợp Thể Thú Thần, Cuồng Thần, Vua Dã Thú): mỗi đòn đánh thường trúng quái kích một hiệu ứng vùng.
    if values.has("on_hit"):
        buff["on_hit"] = str(values["on_hit"])
        buff["on_hit_power"] = float(values.get("power", 1.0)) * float(values.get("on_hit_power", 0.2))
        buff["on_hit_radius"] = float(values.get("on_hit_radius", 2.5))
        buff["element"] = element
        buff["school"] = school
    if not buff.is_empty():
        _martial_buff = buff
        _martial_buff_time = float(values.get("duration", 4.0))
    if values.has("invulnerable"):
        invulnerable_time = maxf(invulnerable_time, float(values["invulnerable"]))
    if bool(values.get("reset_cooldowns", false)):
        for key: String in cooldowns.keys():
            cooldowns[key] = 0.0
    if mechanic == "buff" and (bool(values.get("aura", false)) or values.has("status")):
        var status: String = str(values.get("status", ""))
        for enemy: PrototypeEnemy in _martial_enemies():
            if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(origin) <= maxf(reach, 6.0):
                _apply_hit_status(enemy, status, float(values.get("status_time", 1.5)))

func _apply_hit_status(enemy: PrototypeEnemy, status: String, duration: float) -> void:
    if status.is_empty() or enemy == null or enemy.dead:
        return
    if status == "stun":
        Elements.stun(enemy.element_state, duration)
    elif status == "root":
        if enemy.rank not in ["elite", "champion", "boss"]:
            enemy.element_state["root"] = maxf(float(enemy.element_state.get("root", 0.0)), duration)
        else:
            Elements.apply_skill_status(enemy, "slow", duration)
    else:
        Elements.apply_skill_status(enemy, status, duration)

func _martial_enemies() -> Array:
    return enemies_provider.call() if enemies_provider.is_valid() else get_tree().get_nodes_in_group("prototype_enemies")

func _martial_hit(enemy: PrototypeEnemy, power: float, origin: Vector3, element: String, school: String, fx: Dictionary = {}) -> void:
    var before: float = enemy.health
    if fx.has("backstab") and (-enemy.global_basis.z).dot((enemy.global_position - origin).normalized()) > 0.3:
        power *= 1.0 + float(fx["backstab"])
    if str(fx.get("detonate", "")) == "poison" and Elements.marked(enemy.element_state, "poison"):
        power *= 1.8
    var roll: Array = stats.roll_damage(power, true)
    var alive: bool = not enemy.dead
    enemy.take_damage(float(roll[0]) * _damage_bonus(element) * _passive_vs(enemy, bool(roll[1])), origin, bool(roll[1]), element, self)
    _after_hit(enemy, alive, bool(roll[1]), false)
    var dealt: float = maxf(0.0, before - enemy.health)
    if fx.has("execute") and not enemy.dead and enemy.rank != "boss" and enemy.health <= enemy.maximum_health * float(fx["execute"]):
        enemy.take_damage(enemy.health + 1.0, origin, true, element, self)
    if dealt > 0.0:
        if fx.has("heal_per_hit"):
            heal(max_health * float(fx["heal_per_hit"]))
        if fx.has("lifesteal") and str(fx.get("run", "")) != "buff":
            heal(dealt * float(fx["lifesteal"]))
        if float(_martial_buff.get("lifesteal", 0.0)) > 0.0 and _martial_buff_time > 0.0:
            heal(dealt * float(_martial_buff["lifesteal"]))
        if fx.has("refund") and not bool(fx.get("_refunded", false)):
            fx["_refunded"] = true
            var node_id: String = str(fx.get("_node", ""))
            if cooldowns.has(node_id):
                cooldowns[node_id] = float(cooldowns[node_id]) * (1.0 - float(fx["refund"]))
    if enemy.health >= before or school.is_empty():
        return
    var hits: int = int(_martial_hits.get(school, 0)) + 1
    _martial_hits[school] = hits % 10
    if hits == 10:
        stats.record_martial_mastery(school, 1)

func _resolve_martial_dash(from: Vector3) -> void:
    if _martial_dash.is_empty():
        return
    var hit_ids: Dictionary = _martial_dash["hits"]
    for enemy: PrototypeEnemy in _martial_enemies():
        if not is_instance_valid(enemy) or enemy.dead or hit_ids.has(enemy.get_instance_id()):
            continue
        var foot: Vector3 = Geometry3D.get_closest_point_to_segment(enemy.global_position, from, global_position)
        # Người chơi va vào thân quái rồi dừng trước nó, nên tầm trúng phải cộng bán kính thân quái
        # (trước đây cố định 1,25 m: quái to như hình nộm/golem không bao giờ dính đòn lướt).
        # Đo theo mặt phẳng ngang: tâm quái thấp/cao hơn người chơi không được làm trượt đòn.
        var gap: Vector3 = enemy.global_position - foot
        if absf(gap.y) > 2.0 or Vector2(gap.x, gap.z).length() > 0.8 + _body_radius(enemy):
            continue
        hit_ids[enemy.get_instance_id()] = true
        var fx: Dictionary = _martial_dash.get("fx", {})
        for strike: int in int(_martial_dash.get("repeat", 1)):
            if enemy.dead:
                break
            _martial_hit(enemy, float(_martial_dash.power), foot, str(_martial_dash.element), str(_martial_dash.school), fx)
        _apply_hit_status(enemy, str(_martial_dash.get("status", "")), float(_martial_dash.get("status_time", 1.5)))
    if dash_time <= 0.0:
        _martial_dash.clear()

func _martial_projectile(origin: Vector3, facing: Vector3, reach: float, power: float, element: String, school: String,
        count: int, status: String = "", status_time: float = 1.5, fx: Dictionary = {}) -> void:
    await get_tree().create_timer(0.16, false, true).timeout
    if not is_inside_tree() or global_position.distance_to(origin) > 12.0:
        return
    var start: Vector3 = origin + Vector3.UP
    var exclusions: Array[RID] = [get_rid()]
    var enemies: Array = _martial_enemies()
    for enemy: PrototypeEnemy in enemies:
        if is_instance_valid(enemy):
            exclusions.append(enemy.get_rid())
    var query := PhysicsRayQueryParameters3D.create(start, start + facing * reach, 1, exclusions)
    var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    if not wall.is_empty():
        reach = start.distance_to(wall.position)
    var fan: bool = bool(fx.get("fan", false))
    var chain: int = int(fx.get("targets", 0))
    var targets: Array[PrototypeEnemy] = []
    for enemy: PrototypeEnemy in enemies:
        if not is_instance_valid(enemy) or enemy.dead:
            continue
        var offset: Vector3 = enemy.global_position - origin
        offset.y = 0.0
        var ahead: float = offset.dot(facing)
        if chain > 0:
            # Nảy/dây chuyền: các địch gần nhất trong tầm.
            if offset.length() <= reach:
                targets.append(enemy)
        elif fan:
            if ahead > 0.0 and offset.length() <= reach and facing.dot(offset.normalized()) >= cos(deg_to_rad(35.0)):
                targets.append(enemy)
        elif ahead > 0.0 and ahead <= reach and offset.slide(facing).length() <= 0.9:
            targets.append(enemy)
    targets.sort_custom(func(first: PrototypeEnemy, second: PrototypeEnemy) -> bool:
        return origin.distance_squared_to(first.global_position) < origin.distance_squared_to(second.global_position))
    var limit: int = count
    if chain > 0:
        limit = chain
    elif fan:
        limit = maxi(1, int(fx.get("hits", 3)))
    var volleys: int = 1 if fan or chain > 0 else maxi(1, int(fx.get("hits", 1)))
    for volley: int in volleys:
        for i in mini(limit, targets.size()):
            if targets[i].dead:
                continue
            _martial_hit(targets[i], power / volleys, origin, element, school, fx)
            _apply_hit_status(targets[i], status, status_time)
        if volley < volleys - 1:
            await get_tree().create_timer(0.12, false, true).timeout
            if not is_inside_tree():
                return

func _martial_burst(delay: float, origin: Vector3, facing: Vector3, reach: float, arc: float, power: float,
        school: String, element: String, limit: int, control: bool = false, status: String = "", status_time: float = 1.5,
        fx: Dictionary = {}) -> void:
    var serial: int = attack_serial
    await get_tree().create_timer(delay, false, true).timeout
    if not is_inside_tree() or serial != attack_serial or Elements.is_stunned(element_state) or Elements.attack_misses(element_state):
        return
    element_strike.emit(origin, facing, reach, arc >= 360.0, element)
    var targets: Array[PrototypeEnemy] = []
    for enemy: PrototypeEnemy in _martial_enemies():
        if not is_instance_valid(enemy) or enemy.dead:
            continue
        var offset: Vector3 = enemy.global_position - origin
        if absf(offset.y) > 2.0 or offset.length() - _body_radius(enemy) > reach:
            continue
        offset.y = 0.0
        if arc < 360.0 and offset.length() > 0.9 and facing.dot(offset.normalized()) < cos(deg_to_rad(arc * 0.5)):
            continue
        targets.append(enemy)
    targets.sort_custom(func(first: PrototypeEnemy, second: PrototypeEnemy) -> bool:
        return origin.distance_squared_to(first.global_position) < origin.distance_squared_to(second.global_position))
    var cap: int = int(fx.get("targets", 0))
    if cap > 0:
        limit = cap if limit <= 0 else mini(limit, cap)
    for i in (mini(limit, targets.size()) if limit > 0 else targets.size()):
        var enemy: PrototypeEnemy = targets[i]
        _martial_hit(enemy, power, origin, element, school, fx)
        if control and not enemy.dead:
            Elements.stun(enemy.element_state, 1.1)
        _apply_hit_status(enemy, status, status_time)

func _martial_zone(recipe: String, at: Vector3, power: float, school: String, element: String, mechanic: String,
        duration: float, radius: float = 3.0, status: String = "", fx: Dictionary = {}) -> void:
    var field := Node3D.new()
    field.name = "MartialSpirit" if mechanic == "summon" else "MartialField"
    get_parent().add_child(field, true)
    field.global_position = at
    _martial_effects.append(field)
    SkillFxKitScript.play(field, recipe, at, rotation.y, element, maxf(1.0, radius / 3.0), duration)
    var interval: float = 0.8 if mechanic == "summon" else 0.5
    var elapsed: float = 0.0
    while elapsed < duration:
        var step: float = minf(interval, duration - elapsed)
        await get_tree().create_timer(step, false, true).timeout
        if not is_instance_valid(field) or field.is_queued_for_deletion() or not is_inside_tree():
            return
        elapsed += step
        if mechanic == "summon":
            at = _summon_step(field, at, step)
        for enemy: PrototypeEnemy in _martial_enemies():
            if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(at) <= radius + _body_radius(enemy):
                _martial_hit(enemy, power, at, element, school, fx)
                _apply_hit_status(enemy, status, 0.65 if status == "slow" else minf(1.2, float(fx.get("status_time", 1.2))))
    for effect: Node in field.get_children():
        if effect is SkillFxNode:
            effect.dismiss()
    _martial_effects.erase(field)
    get_tree().create_timer(0.45, false).timeout.connect(field.queue_free)

## Linh thể triệu hồi tự đuổi quái gần nhất quanh người chơi (≤ 12 m); không có quái thì bay theo người chơi.
## Dời cả nút chứa (hiệu ứng là con của nó) trong nhịp này, trả về vị trí mới để tính sát thương.
func _summon_step(field: Node3D, at: Vector3, step: float) -> Vector3:
    var best: PrototypeEnemy = null
    var best_distance: float = 12.0
    for enemy: PrototypeEnemy in _martial_enemies():
        if is_instance_valid(enemy) and not enemy.dead:
            var gap: float = enemy.global_position.distance_to(global_position)
            if gap < best_distance:
                best_distance = gap
                best = enemy
    var goal: Vector3 = global_position + global_basis.x * 1.2
    if best != null:
        goal = best.global_position
        var back: Vector3 = goal - at
        back.y = 0.0
        if back.length() > 0.8:
            goal -= back.normalized() * 0.8
    goal.y = global_position.y
    var travel: Vector3 = goal - at
    var dest: Vector3 = at + travel.limit_length(9.0 * step)
    var tween := field.create_tween()
    tween.tween_property(field, "global_position", dest, minf(step, 0.35)).set_trans(Tween.TRANS_SINE)
    return dest


func can_cast(id: String) -> bool:
    if stats == null or Elements.is_stunned(element_state) or float(cooldowns.get(id, 0.0)) > 0.0:
        return false
    for slot: String in BUTTON_NAMES:
        if stats.equipped_martial_node(slot) == id and not id.is_empty():
            var p: Dictionary = stats.martial_cast_profile(slot)
            return not p.is_empty() and energy >= stats.skill_mana_cost(float(p.get("stats", {}).get("mana", 0.0)))
    return SkillDB.get_for(id, stats.character_id).get("kind") == "active" and stats.skill_level(id) > 0 and energy >= stats.skill_mana_cost(SkillDB.mana_cost_for(id, stats.character_id))

func _cast(id: String, action_name: String) -> void:
    if stats == null or Elements.is_stunned(element_state):
        return
    var lv := stats.skill_level(id)
    if lv <= 0:
        skill_failed.emit("Chưa học kỹ năng")
        return
    if float(cooldowns.get(id, 0.0)) > 0.0:
        return
    var cost: float = stats.skill_mana_cost(SkillDB.mana_cost_for(id, stats.character_id))
    if energy < cost:
        skill_failed.emit("Không đủ Mana")
        return
    var d := SkillDB.get_for(id, stats.character_id)
    if d.get("kind") != "active":
        return
    if target_provider.is_valid() and id in ["fire_bolt", "aether_beam", "charged_shot", "multi_shot"]:
        var enemy: Node3D = target_provider.call()
        if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < float(d["range"]):
            if enemy is PrototypeEnemy:
                enemy.mark_targeted()
            var facing := Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z)
            if facing.distance_squared_to(global_position) > 0.0001:
                look_at(facing)
    energy -= cost
    energy_changed.emit(energy, max_energy)
    cooldowns[id] = stats.skill_cooldown(SkillDB.cooldown_for(id, lv, stats.character_id))
    _unique_passive_on_skill()  # Items B6: nội tại vũ khí UR (chỉ khi đang cầm)
    action_fired.emit(action_name)
    var anim := {"jump_slash": "Melee_1H_Attack_Jump_Chop", "whirlwind": "Melee_2H_Attack_Spin", "sky_dance": "Melee_2H_Attack_Spinning"}
    if visual != null:
        var fallback: String = {"knight": "Melee_1H_Attack_Chop", "mage": "Ranged_Magic_Shoot", "ranger": "Ranged_Bow_Release", "barbarian": "Melee_2H_Attack_Chop"}.get(stats.character_id, "Melee_1H_Attack_Chop")
        _play_skill_anim(str(d.get("anim", anim.get(id, fallback))))
    skill_lock_time = 1.2 if id == "whirlwind" else 0.7
    spinning_skill = id == "whirlwind"
    attack_serial += 1
    attack_cooldown = 0.5
    var multiplier := float(d["mult"]) + float(d.get("mult_per_level", 0.0)) * (lv - 1)
    if d.has("mechanic") and SkillFxKitScript.has(str(d.get("vfx_recipe", ""))):
        _cast_mechanic_skill(d, multiplier, SkillDB.element_for(id, stats.character_id))
        return
    var center: Vector3 = Vector3.INF
    if bool(d.get("ground_target", false)):
        # Trùng chỗ VFX vẽ: mục tiêu gần nhất trong tầm, không thì phía trước đúng tầm.
        var reach: float = float(d["range"])
        center = global_position - global_basis.z * reach
        var aim: Node3D = target_provider.call() if target_provider.is_valid() else null
        if is_instance_valid(aim) and global_position.distance_to(aim.global_position) < reach:
            center = aim.global_position
    var hits: int = maxi(1, int(d.get("hits", 1)))
    var element: String = SkillDB.element_for(id, stats.character_id)
    for hit: int in hits:
        _delayed_hit(attack_serial, float(d.get("hit_delay", 0.25)) + 0.25 * hit, multiplier / hits, true,
            float(d["range"]) if center == Vector3.INF else 3.5, bool(d.get("aoe", false)), element,
            str(d.get("status", "")), float(d.get("status_time", 1.5)), center)

func _cast_mechanic_skill(d: Dictionary, multiplier: float, element: String) -> void:
    var origin: Vector3 = global_position
    var reach: float = float(d.get("range", 5.0))
    var target: Node3D = target_provider.call() if target_provider.is_valid() else null
    if is_instance_valid(target) and origin.distance_to(target.global_position) <= reach + 2.0:
        var look: Vector3 = Vector3(target.global_position.x, origin.y, target.global_position.z)
        if look.distance_squared_to(origin) > 0.0001:
            look_at(look)
    var facing: Vector3 = -global_basis.z
    var aimed: Vector3 = origin + facing * minf(reach, 3.0)
    if is_instance_valid(target) and origin.distance_to(target.global_position) <= reach:
        aimed = target.global_position
    var mechanic: String = str(d["mechanic"])
    if bool(d.get("low_hp_bonus", false)) and max_health > 0.0:
        multiplier *= 1.0 + (1.0 - health / max_health)
    _run_mechanic(mechanic, str(d["vfx_recipe"]), element, multiplier, reach, d, "", origin, facing, aimed)


var food_buffs: Dictionary = {}


func use_quick_potion(slot: String) -> String:
    if stats == null or health <= 0.0 or not CharacterStats.QUICK_ITEM_EFFECTS.has(slot):
        return ""
    if slot == "health" and health >= max_health:
        return "HP đã đầy"
    if slot == "mana" and energy >= max_energy:
        return "Mana đã đầy"
    if quick_potion_cooldown > 0.0:
        return ""
    var item: ItemData = stats.consume_quick_item(slot)
    if item == null:
        return "Đã hết vật phẩm trong ô bình"
    quick_potion_cooldown = QUICK_POTION_COOLDOWN
    apply_food_effect(item)
    return ""


func apply_food_effect(item: ItemData) -> void:
    var effect: Dictionary = item.effect
    if effect.has("heal"):
        heal(float(effect["heal"]))
    if effect.has("mana"):
        energy = minf(max_energy, energy + float(effect["mana"]))
        energy_changed.emit(energy, max_energy)
    var duration: float = float(effect.get("duration", 0.0))
    if duration > 0.0:
        food_buffs[item.id] = {"remaining": duration, "effect": effect}
        if bool(effect.get("warmth", false)):
            update_peak_cold(0.0, true, false, false)


func _tick_food(delta: float) -> void:
    var recovery: float = 0.0
    for id: String in food_buffs.keys():
        var buff: Dictionary = food_buffs[id]
        recovery = maxf(recovery, minf(delta, float(buff["remaining"])) * float(buff["effect"].get("heal_per_second", 0.0)))
        buff["remaining"] = float(buff["remaining"]) - delta
        if float(buff["remaining"]) <= 0.0:
            food_buffs.erase(id)
    if recovery > 0.0:
        heal(recovery)


func food_resistance(element: String) -> float:
    var best: float = 0.0
    for buff: Dictionary in food_buffs.values():
        var resistances: Dictionary = buff["effect"].get("resist", {})
        best = maxf(best, float(resistances.get(element, 0.0)))
    return best

func has_buff_flag(key: String) -> bool:
    for buff: Dictionary in food_buffs.values():
        var effect: Dictionary = buff["effect"]
        if bool(effect.get(key, false)):
            return true
    return false


func update_peak_cold(delta: float, in_peak: bool, above_threshold: bool, near_fire: bool) -> void:
    if not in_peak or has_buff_flag("warmth"):
        cold_stacks = 0
        _cold_elapsed = 0.0
        _cold_direction = 0
        return
    var direction: int = -1 if near_fire and cold_stacks > 0 else 0
    if not near_fire and above_threshold and cold_stacks < 5:
        direction = 1
    if direction != _cold_direction:
        _cold_elapsed = 0.0
        _cold_direction = direction
    if direction == 0:
        return
    var interval: float = 6.0 if direction > 0 else 1.0
    var remaining: int = 5 - cold_stacks if direction > 0 else cold_stacks
    _cold_elapsed += delta
    var steps: int = mini(remaining, int(_cold_elapsed / interval))
    cold_stacks += steps * direction
    _cold_elapsed -= steps * interval


func cold_movement_scale() -> float:
    return 1.0 - 0.06 * cold_stacks


func _low_health_passives() -> void:
    if stats == null or max_health <= 0.0:
        return
    var ratio: float = health / max_health
    if health <= 0.0 and _passive("knight_martial_3_09") and float(_passive_cooldowns.get("revive", 0.0)) <= 0.0:
        _passive_cooldowns["revive"] = 120.0
        health = max_health * 0.3
        invulnerable_time = maxf(invulnerable_time, 1.0)
        skill_failed.emit("Hồi sinh!")
        return
    if health > 0.0 and ratio < 0.3 and _passive("mage_martial_2_09") and float(_passive_cooldowns.get("ice_shell", 0.0)) <= 0.0:
        _passive_cooldowns["ice_shell"] = 90.0
        invulnerable_time = maxf(invulnerable_time, 2.0)
    if health > 0.0 and ratio < 0.4 and _passive("barbarian_martial_3_09") and float(_passive_cooldowns.get("beast", 0.0)) <= 0.0:
        _passive_cooldowns["beast"] = 60.0
        _martial_buff = {"buff_damage": 0.3, "buff_dr": 0.3}
        _martial_buff_time = 6.0

func _passive(id: String) -> bool:
    return stats != null and stats.martial_passive_active(id)

## Nội tại Chiến Kỹ phụ thuộc mục tiêu.
func _passive_vs(enemy: Node3D, crit: bool) -> float:
    if stats == null or not (enemy is PrototypeEnemy):
        return 1.0
    var target: PrototypeEnemy = enemy
    var scale: float = 1.0
    if _passive("mage_martial_2_06") and Elements.marked(target.element_state, "water"):
        scale *= 1.10
    if _passive("mage_martial_2_03") and Elements.is_stunned(target.element_state):
        scale *= 1.15
    if _passive("rogue_martial_2_06") and target.health < target.maximum_health * 0.3:
        scale *= 1.15
    if _passive("ranger_martial_2_03") and crit and Elements.marked(target.element_state, "poison"):
        scale *= 1.10
    # Sổ Tay Quái Vật: hạ đủ nhiều một loài thì đánh loài đó mạnh hơn (2/5/8%).
    scale *= 1.0 + stats.bestiary_damage(target.archetype_id)
    return scale

## Sau mỗi đòn trúng: hút máu cận chiến, hạ địch hồi máu, chí mạng giảm hồi chiêu.
func _after_hit(enemy: Node3D, was_alive: bool, crit: bool, melee: bool) -> void:
    if stats == null:
        return
    _unique_passive_on_hit(enemy, crit, melee)  # Items B6: nội tại vũ khí UR (chỉ khi đang cầm)
    if melee and _passive("barbarian_martial_3_03"):
        heal(max_health * 0.005)
    if was_alive and enemy is PrototypeEnemy and (enemy as PrototypeEnemy).dead and _passive("rogue_martial_2_09"):
        heal(max_health * 0.03)
    if crit and _passive("mage_martial_3_06"):
        for key: String in cooldowns.keys():
            cooldowns[key] = maxf(0.0, float(cooldowns[key]) - 0.3)

func _damage_bonus(element: String) -> float:
    var best: float = 0.0
    for buff: Dictionary in food_buffs.values():
        best = maxf(best, float(buff["effect"].get("attack", 0.0)))
    var rage: float = 0.0
    if _passive("barbarian_martial_1_09") and max_health > 0.0:
        # Mỗi 10% máu đã mất: +3% sát thương.
        rage = floorf((1.0 - health / max_health) * 10.0) * 0.03
    return (1.0 + best + rage + stats.elemental_bonus(element) + (float(_martial_buff.get("buff_damage", 0.0)) if _martial_buff_time > 0.0 else 0.0)) * (1.0 - 0.05 * cold_stacks)


func heal(amount: float) -> void:
    var power: float = float(stats.derived().healing_power) if stats != null else 1.0
    health = minf(max_health, health + amount * power * Elements.healing_scale(element_state))
    health_changed.emit(health, max_health)


func take_damage(amount: float, source: Vector3, element: String = "", attacker: Node3D = null) -> float:
    if training_mode:
        return 0.0
    if _martial_parry_time > 0.0:
        _martial_parry_time = 0.0
        if is_instance_valid(attacker) and attacker is PrototypeEnemy:
            Elements.stun(attacker.element_state, 1.1)
            if _martial_reflect > 0.0 and not attacker.dead:
                attacker.take_damage(amount * _martial_reflect, global_position, false, "", self)
        dodge_success.emit()
        return 0.0
    if _martial_buff_time > 0.0 and randf() * 100.0 < float(_martial_buff.get("buff_dodge", 0.0)):
        dodge_success.emit()
        return 0.0
    if _martial_buff_time > 0.0:
        amount *= 1.0 - clampf(float(_martial_buff.get("buff_dr", 0.0)), 0.0, 0.6)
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
        var resistance: float = food_resistance(element) + (stats.elemental_bonus(element, true) if stats != null else 0.0)
        var raw: float = float(hit["damage"]) * (1.0 - minf(resistance, 0.8))
        taken = stats.incoming_damage(raw, armor, false) if stats != null else raw
        element_hit_number.emit(roundi(taken), global_position + Vector3.UP * 2.1, false, hit)
    if visual != null:
        visual.play_once("Hit_A")
    var knockback := global_position - source
    knockback.y = 0.0
    velocity += knockback.normalized() * 4.0
    if _martial_shield > 0.0:
        var absorbed: float = minf(_martial_shield, taken)
        _martial_shield -= absorbed
        taken -= absorbed
    receive_element_damage(taken, true)
    return taken


func receive_element_damage(amount: float, mitigated: bool = false) -> bool:
    if amount > 0.0:
        dismount()
    if not mitigated and stats != null:
        amount *= 1.0 - stats.constellation_bonus("damage_taken_percent") * 0.01
    since_hit = 0.0
    health = maxf(0.0, health - amount)
    _low_health_passives()
    health_changed.emit(health, max_health)
    if health > 0.0:
        return false
    element_state.clear()
    _martial_dash.clear()
    _martial_buff_time = 0.0
    _martial_parry_time = 0.0
    _martial_buff.clear()
    _martial_shield = 0.0
    for field: Node3D in _martial_effects:
        if is_instance_valid(field):
            field.queue_free()
    _martial_effects.clear()
    _skill_impulse = Vector3.ZERO
    _update_statuses(0.0)
    attack_serial += 1
    health = max_health
    energy = max_energy
    global_position = respawn_point
    health_changed.emit(health, max_health)
    energy_changed.emit(energy, max_energy)
    defeated.emit()
    return true

func apply_skill_impulse(impulse: Vector3) -> void:
    _skill_impulse = (_skill_impulse + impulse).limit_length(12.0)


func _update_statuses(delta: float) -> void:
    var current: Array[String] = Elements.active_skill_statuses(element_state)
    if active_statuses != current:
        active_statuses = current
        statuses_changed.emit(active_statuses)
        _status_fx_cd = 0.0
    _status_fx_cd -= delta
    if not current.is_empty() and _status_fx_cd <= 0.0 and DisplayServer.get_name() != "headless":
        _status_fx_cd = 0.8
        for status: String in current:
            SkillVFX.player_status(self, status)


# ---------- Items (Đợt B6): Nội tại Đổi Cơ Chế của vũ khí UR ----------
## Dữ liệu ở "unique_passive" của công thức trong data/weapons/recipes.json, chỉ bậc UR có hiệu lực
## (xem prototype/rpg/itemization.gd). Không cầm vũ khí như vậy thì mọi hàm dưới đây trả về ngay,
## không đổi chỉ số hay hành vi. Sát thương nội tại gọi thẳng take_damage (không qua _after_hit) nên
## không tự kích hoạt dây chuyền.
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")
var _unique_last_proc: Dictionary = {}
var _unique_hit_count: int = 0
var _unique_last_serial: int = -1
var _unique_busy: bool = false
## Số lần nội tại đã kích hoạt theo id (để kiểm thử / thống kê).
var unique_passive_procs: Dictionary = {}


func equipped_unique_passive() -> Dictionary:
    if stats == null:
        return {}
    var entry: Variant = stats.equipped.get("weapon")
    return ItemsItemization.unique_passive(entry if entry is Dictionary else {})


func _unique_ready(passive: Dictionary) -> bool:
    var id: String = str(passive.get("id", ""))
    var gap_ms: float = float(passive.get("internal_cooldown", 0.0)) * 1000.0
    var now: int = Time.get_ticks_msec()
    if _unique_last_proc.has(id) and float(now - int(_unique_last_proc[id])) < gap_ms:
        return false
    _unique_last_proc[id] = now
    return true


func _unique_count(passive: Dictionary) -> void:
    var id: String = str(passive.get("id", ""))
    unique_passive_procs[id] = int(unique_passive_procs.get(id, 0)) + 1


## Móc từ _after_hit: chí mạng (sóng lửa), đòn thường thứ 3 (xoáy kéo quái), độc bùng phát, bắn xa hồi mana.
func _unique_passive_on_hit(enemy: Node3D, crit: bool, melee: bool) -> void:
    if _unique_busy or not (enemy is PrototypeEnemy):
        return
    var passive: Dictionary = equipped_unique_passive()
    if passive.is_empty():
        return
    var target: PrototypeEnemy = enemy
    match str(passive.get("trigger", "")):
        "crit":
            if crit and _unique_ready(passive):
                _unique_area(passive, target.global_position, Color("#FF7A2E"))
        "third_hit":
            # Đếm theo nhịp vung (một đòn quét trúng nhiều quái vẫn là một đòn).
            if melee and attack_serial != _unique_last_serial:
                _unique_last_serial = attack_serial
                _unique_hit_count += 1
                if _unique_hit_count >= maxi(1, int(passive.get("every", 3))):
                    _unique_hit_count = 0
                    _unique_vortex(passive, target.global_position)
        "poison_hit":
            if melee:
                if Elements.marked(target.element_state, "poison") and _unique_ready(passive):
                    _unique_area(passive, target.global_position, Color("#7BE05A"))
                if not target.dead:
                    Elements.apply_skill_status(target, "poison", 3.0)
        "far_hit":
            var far: float = float(passive.get("min_distance", 7.0))
            if melee and global_position.distance_to(target.global_position) >= far:
                energy = minf(max_energy, energy + float(passive.get("mana", 0.0)))
                energy_changed.emit(energy, max_energy)
                _unique_count(passive)
                if not target.dead:
                    _unique_damage(target, passive, global_position)


## Móc ngay sau khi kỹ năng/Chiến Kỹ vào hồi chiêu: roll < chance → tia sáng + giảm hồi chiêu mọi kỹ năng.
## Trả true nếu kích hoạt. roll < 0 = tự tung randf() (chỉ khi đang cầm vũ khí, để không đổi chuỗi
## ngẫu nhiên lúc không cầm); kiểm thử truyền roll cố định.
func _unique_passive_on_skill(roll: float = -1.0) -> bool:
    var passive: Dictionary = equipped_unique_passive()
    if passive.is_empty() or str(passive.get("trigger", "")) != "skill_cast":
        return false
    if roll < 0.0:
        roll = randf()
    if roll >= float(passive.get("chance", 0.0)):
        return false
    _unique_count(passive)
    var cut: float = float(passive.get("cooldown_cut", 0.0))
    for key: Variant in cooldowns.keys():
        cooldowns[key] = maxf(0.0, float(cooldowns[key]) - cut)
    var reach: float = float(passive.get("range", 10.0))
    var best: PrototypeEnemy = null
    var best_distance: float = INF
    for value: Variant in _martial_enemies():
        if not (value is PrototypeEnemy) or not is_instance_valid(value) or (value as PrototypeEnemy).dead:
            continue
        var distance: float = global_position.distance_to((value as PrototypeEnemy).global_position)
        if distance <= reach and distance < best_distance:
            best = value
            best_distance = distance
    if best != null:
        _unique_damage(best, passive, best.global_position)
        _unique_fx(best.global_position, Color("#FFE89A"), 1.4)
    return true


func _unique_damage(target: PrototypeEnemy, passive: Dictionary, origin: Vector3) -> void:
    if stats == null or target == null or target.dead:
        return
    var element: String = str(passive.get("element", "none"))
    var roll: Array = stats.roll_damage(float(passive.get("power", 0.3)), false)
    _unique_busy = true
    target.take_damage(float(roll[0]) * _damage_bonus(element), origin, bool(roll[1]), element, self)
    _unique_busy = false


func _unique_area(passive: Dictionary, center: Vector3, color: Color) -> void:
    _unique_count(passive)
    var radius: float = float(passive.get("radius", 3.0))
    for value: Variant in _martial_enemies():
        if not (value is PrototypeEnemy) or not is_instance_valid(value):
            continue
        var enemy: PrototypeEnemy = value
        if not enemy.dead and enemy.global_position.distance_to(center) <= radius + _body_radius(enemy):
            _unique_damage(enemy, passive, center)
    _unique_fx(center, color, radius)


## Sóng xoáy: kéo quái thường/tinh anh trong bán kính về tâm (trùm đứng yên), rồi gây sát thương vùng.
func _unique_vortex(passive: Dictionary, center: Vector3) -> void:
    var radius: float = float(passive.get("radius", 5.0))
    var pull: float = clampf(float(passive.get("pull", 0.6)), 0.0, 1.0)
    for value: Variant in _martial_enemies():
        if not (value is PrototypeEnemy) or not is_instance_valid(value):
            continue
        var enemy: PrototypeEnemy = value
        if enemy.dead or enemy.rank == "boss" or enemy.global_position.distance_to(center) > radius + _body_radius(enemy):
            continue
        var goal := Vector3(center.x, enemy.global_position.y, center.z)
        enemy.global_position = enemy.global_position.lerp(goal, pull)
    _unique_area(passive, center, Color("#5FC8F0"))


func _unique_fx(at: Vector3, color: Color, radius: float) -> void:
    var parent: Node = get_parent()
    if parent != null and is_inside_tree() and DisplayServer.get_name() != "headless":
        SkillVFX.shockwave(parent, at, color, radius, 0.5)
