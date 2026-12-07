class_name SkillVFX
extends RefCounted
## Hiệu ứng kỹ năng. Phần lớn dùng bộ Binbun VFX (BinbunFX) — mềm, kiểu anime.
## Vòng phép dưới đất dùng shader soft_ground_fx (viền mềm, CÓ depth test -> nằm dưới chân nhân vật).

const WeaponTrailScript: GDScript = preload("res://prototype/vfx/weapon_trail.gd")
const MELEE_TRAIL: Dictionary = {
    "one_hand": [1.45, 0.25], "one_hand_shield": [1.25, 0.23], "two_hand": [1.35, 0.34],
    "polearm": [1.12, 0.3], "dual": [1.55, 0.21], "fist": [1.25, 0.18], "dagger": [1.75, 0.23]
}
const GROUND_SHADER: Shader = preload("res://prototype/shaders/soft_ground_fx.gdshader")
const TEAL := Color("#6FE3FF")
const TEAL_DEEP := Color("#1E9FD0")
const GOLD := Color("#F3D58A")
const PURPLE := Color("#B07CFF")
const PURPLE_DEEP := Color("#5B2FA8")
const RANGER_ARROW: PackedScene = preload("res://assets/kaykit/adventurers/props/arrow_bow.gltf")
const BOW_ARROW: PackedScene = preload("res://assets/kaykit/adventurers/props/arrow_bow.gltf")
const CROSSBOW_BOLT: PackedScene = preload("res://assets/kaykit/adventurers/props/arrow_crossbow.gltf")
const SKELETON_ARROW: PackedScene = preload("res://assets/kaykit/skeletons/props/Skeleton_Arrow.gltf")
const PIRATE_BOMB: PackedScene = preload("res://assets/quaternius/pirate/Prop_Bomb.gltf")
const SMOKE_BOMB: PackedScene = preload("res://assets/kaykit/adventurers/props/smokebomb.gltf")
const SPELLBOOK: PackedScene = preload("res://assets/kaykit/adventurers/props/spellbook_closed.gltf")
const SHIELD_MODEL: PackedScene = preload("res://assets/kaykit/adventurers/props/shield_badge_color.gltf")
const SKULL: PackedScene = preload("res://assets/kaykit/halloween/models/skull.gltf")
const PORTAL: PackedScene = preload("res://assets/BinbunVFX/portal_vfx/effects/simple/simple_portal_vfx.tscn")
const GREEN := Color("#7CF2A8")
const RAIN_COLORS := [Color("#C98BF0"), Color("#7E2FB8"), Color("#2E1048")]
static var _dot_tex: Texture2D
static var _pillar_mesh: CylinderMesh
static var _pillar_materials: Dictionary = {}

static func _dot() -> Texture2D:
    if _dot_tex != null:
        return _dot_tex
    var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
    for y in 32:
        for x in 32:
            var d := Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length() / 16.0
            image.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.8)))
    _dot_tex = ImageTexture.create_from_image(image)
    return _dot_tex

## Vật liệu hạt mềm (quad + chấm tròn mờ dần). Có depth test.
static func _particle_material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    m.albedo_color = color
    m.albedo_texture = _dot()
    m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m

static func _yaw_of(node: Node3D) -> float:
    return node.global_rotation.y

static func _later(node: Node, delay: float, fn: Callable) -> void:
    if node == null or not node.is_inside_tree():
        return
    node.create_tween().tween_callback(fn).set_delay(delay)

static func _kaykit_model(parent: Node, packed: PackedScene, pos: Vector3, size: float) -> Node3D:
    var model := packed.instantiate() as Node3D
    parent.add_child(model)
    model.global_position = pos
    model.scale = Vector3.ONE * size
    if model is GeometryInstance3D:
        model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in model.find_children("*", "GeometryInstance3D", true, false):
        var geometry := child as GeometryInstance3D
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return model

static func _aim_projectile(node: Node3D, direction: Vector3) -> void:
    if direction.is_zero_approx():
        return
    var up := Vector3.FORWARD if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
    node.look_at(node.global_position + direction, up)

static func _kaykit_projectile(parent: Node, packed: PackedScene, from: Vector3, to: Vector3,
        travel: float, arc_height: float, size: float, colors: Array, tail_key: String,
        trace: String, on_arrival: Callable = Callable()) -> void:
    var flight := Node3D.new()
    flight.name = "KayKitProjectile"
    parent.add_child(flight)
    flight.global_position = from
    var model := _kaykit_model(flight, packed, from, size)
    if packed in [SKELETON_ARROW, BOW_ARROW, CROSSBOW_BOLT]:
        model.rotation.x = -PI * 0.5
    elif packed == SKULL:
        for child in model.find_children("*", "MeshInstance3D", true, false):
            var mesh := child as MeshInstance3D
            var original := mesh.get_active_material(0) as StandardMaterial3D
            if original != null:
                var glowing := original.duplicate() as StandardMaterial3D
                glowing.emission_enabled = true
                glowing.emission = colors[1]
                glowing.emission_energy_multiplier = 0.8
                mesh.set_surface_override_material(0, glowing)
    if not tail_key.is_empty():
        BinbunFX.spawn(flight, tail_key, from, colors, size * 0.42, 0.0, travel - 0.04)
    KenneyFX.sprite(flight, trace, from, Color(colors[1], 0.75), size * 1.4, travel, false, 1.0, 0.0, true, 0.02)
    var path := to - from
    _aim_projectile(flight, path + Vector3.UP * (4.0 * arc_height))
    var tween := flight.create_tween()
    tween.tween_method(func(t: float):
        flight.global_position = from.lerp(to, t) + Vector3.UP * (4.0 * arc_height * t * (1.0 - t))
        _aim_projectile(flight, path + Vector3.UP * (4.0 * arc_height * (1.0 - 2.0 * t)))
        if packed == SMOKE_BOMB:
            model.rotation.z = t * TAU
    , 0.0, 1.0, travel)
    tween.tween_callback(func():
        if on_arrival.is_valid():
            on_arrival.call()
        flight.queue_free())

static func _book_orbit(parent: Node, player: Node3D, visual: Node, color: Color) -> void:
    var center := Node3D.new()
    center.name = "SpellbookOrbit"
    player.add_child(center)
    var hand := _weapon_start(player, visual)
    center.global_position = hand
    var book := _kaykit_model(center, SPELLBOOK, hand + Vector3.RIGHT * 0.55, 1.25)
    book.rotation.z = PI * 0.25
    var tween := center.create_tween().set_parallel()
    tween.tween_property(center, "rotation:y", TAU, 1.25)
    tween.tween_property(book, "position:y", 0.45, 0.65)
    tween.tween_property(book, "rotation:y", TAU, 1.25)
    tween.chain().tween_callback(center.queue_free)
    KenneyFX.sparks(parent, hand, color, "star_06", 12, 0.9, 2.4, 0.32)

static func _shield_ring(player: Node3D) -> void:
    for i in 4:
        var direction := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 4.0)
        var at := player.global_position + direction * 1.55
        var shield := _kaykit_model(player, SHIELD_MODEL, at + Vector3.UP * 0.6, 0.65)
        shield.look_at(shield.global_position + direction, Vector3.UP, true)
        var tween := shield.create_tween()
        tween.tween_property(shield, "scale", Vector3.ONE * 1.2, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        tween.tween_interval(1.1)
        tween.tween_property(shield, "scale", Vector3.ZERO, 0.28)
        tween.tween_callback(shield.queue_free)

## Điểm mặt đất thật dưới `pos` (dò tia xuống, bỏ qua nhân vật/quái). Rừng Lam Vụ có đồi nên
## không thể giả định y = 0 như làng — hiệu ứng mặt đất sẽ bị chôn dưới địa hình.
static func _ground_at(pos: Vector3) -> Vector3:
    return _ground_hit(pos)["position"] as Vector3

## Mặt đất thật dưới `pos`: {position, normal}. Dò tia từ trên cao xuống, bỏ qua nhân vật/quái.
## Rừng Lam Vụ có đồi nên không thể giả định y = 0 (hiệu ứng sẽ bị chôn dưới đất).
static func _ground_hit(pos: Vector3) -> Dictionary:
    var fallback := {"position": Vector3(pos.x, pos.y if pos.y > 60.0 else 0.0, pos.z), "normal": Vector3.UP}
    var tree := Engine.get_main_loop() as SceneTree
    if tree == null or tree.root == null or tree.root.get_world_3d() == null:
        return fallback
    var space := tree.root.get_world_3d().direct_space_state
    var query := PhysicsRayQueryParameters3D.create(Vector3(pos.x, maxf(60.0, pos.y + 5.0), pos.z), Vector3(pos.x, -30.0, pos.z))
    query.collide_with_areas = false
    var exclude: Array[RID] = []
    for _attempt in 4:
        query.exclude = exclude
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            break
        var collider: Object = hit.get("collider")
        if collider is CharacterBody3D or collider is RigidBody3D:
            exclude.append(hit["rid"] as RID)
            continue
        return {"position": hit["position"] as Vector3, "normal": (hit["normal"] as Vector3).normalized()}
    return fallback

## Basis nghiêng theo pháp tuyến mặt đất (giữ hướng yaw quanh pháp tuyến).
static func _ground_basis(normal: Vector3, yaw: float = 0.0) -> Basis:
    var up := normal if normal.y > 0.35 else Vector3.UP
    var tilt := Basis(Quaternion(Vector3.UP, up))
    return tilt * Basis(Vector3.UP, yaw)

static func _weapon_start(player: Node3D, visual: Node) -> Vector3:
    if visual is KayKitCharacter:
        return visual.get_weapon_tip_position()
    return player.global_position + Vector3.UP * 0.75 - player.global_basis.z * 0.5

static func _lingering_fire(parent: Node, pos: Vector3, colors: Array, duration: float) -> void:
    var fire := BinbunFX.spawn(parent, "fire", pos, colors, 0.68, 0.0, duration + 0.5)
    if fire == null:
        return
    var animation := fire.get_node("AnimationPlayer") as AnimationPlayer
    animation.play("open")
    fire.create_tween().tween_callback(func(): animation.play("close")).set_delay(duration)

static func portal(parent: Node, pos: Vector3, colors: Array, size: float, lifetime: float = 0.0) -> Node3D:
    var at := pos + Vector3.UP * size
    var fx: Node3D
    if lifetime > 0.0:
        fx = BinbunFX.spawn(parent, "portal", at, colors, size, 0.0, lifetime)
        fx.call("open")
        fx.create_tween().tween_callback(Callable(fx, "close")).set_delay(maxf(0.0, lifetime - 0.5))
    else:
        fx = _kaykit_model(parent, PORTAL, at, size)
        for child in fx.find_children("*", "GeometryInstance3D", true, false):
            var geometry := child as GeometryInstance3D
            if geometry.material_override != null:
                geometry.material_override = geometry.material_override.duplicate()
        fx.set("primary_color", colors[0])
        fx.set("secondary_color", colors[1])
    fx.set("portal_mode", 0)
    var light := fx.get_node("OmniLight3D") as OmniLight3D
    light.light_energy = 1.6
    return fx

static func _ground_slam(parent: Node, pos: Vector3, color: Color, radius: float, scorch: String) -> void:
    KenneyFX.sprite(parent, scorch, pos, color, radius * 1.4, 0.65, true, 1.1, 0.0, false)
    KenneyFX.sparks(parent, pos + Vector3.UP * 0.18, color.darkened(0.22), "dirt_02", 14, 0.6, 4.2, 0.48)
    KenneyFX.puff(parent, pos, Color("#B6997F"), 5, "white_puff", 0.9, 0.65, radius * 0.44)

# ------------------------------------------------------------------ nền tảng

static func attack_trail(parent: Node, player: Node3D, visual: Node, color: Color, duration := 0.36,
        reach := 2.0, segment_life := 0.26) -> void:
    var trail: Node3D = WeaponTrailScript.new()
    parent.add_child(trail)
    trail.setup(player, visual, color, duration, reach, segment_life)
    trail.global_position = player.global_position

static func weapon_color(player: Node3D, fallback: Color) -> Color:
    if player is PrototypePlayer and player.stats != null:
        var element: String = player.stats.weapon_element_override()
        if element != "none" and Elements.valid(element):
            return Elements.color(element)
    return fallback

static func impact(parent: Node, pos: Vector3, color: Color, crit := false) -> void:
    var p := pos + Vector3.UP * 0.9
    if crit:
        BinbunFX.spawn(parent, "impact", p, [color.lightened(0.3), color, color.darkened(0.6)], 0.9)
    else:
        BinbunFX.spawn(parent, "hit", p, [color.lightened(0.4), color, color.darkened(0.6)], 0.8)
    KenneyFX.flash(parent, p, color, 1.15 if not crit else 1.6, "flash", 0.2)
    KenneyFX.sparks(parent, p, color, "star_06" if crit else "spark_02", 14 if crit else 7, 0.45, 3.0, 0.28)

static func basic_attack(parent: Node, player: Node3D, visual: Node, class_id: String, target: Vector3, combo: int) -> void:
    var tint: Color = weapon_color(player, CharacterDB.get_def(class_id)["accent"] as Color)
    var colors := [tint.lightened(0.62), tint, tint.darkened(0.55)]
    var start := _weapon_start(player, visual)
    var end := _ground_at(target) + Vector3.UP * 0.9
    var weapon_class: String = {"ranger": "bow", "mage": "staff", "rogue": "dagger", "barbarian": "two_hand"}.get(class_id, "one_hand")
    if player is PrototypePlayer and player.stats != null:
        weapon_class = player.stats.active_weapon_class()
    if weapon_class in ["bow", "crossbow"]:
        var ammo: PackedScene = CROSSBOW_BOLT if weapon_class == "crossbow" else RANGER_ARROW
        _kaykit_projectile(parent, ammo, start, end, 0.22, 0.16 if weapon_class == "crossbow" else 0.35,
            0.82, colors, "fire_projectile", "trace_03")
        BinbunFX.spawn(parent, "muzzle_flash_1", start, colors, 0.42, _yaw_of(player))
        KenneyFX.flash(parent, start, tint, 1.0, "flash", 0.16)
    elif weapon_class == "staff" and combo == 3:
        shockwave(parent, _ground_at(target), tint, 2.8)
    elif weapon_class in ["staff", "wand_orb"]:
        _projectile(parent, "mproj_basic_1", start, end, colors, 0.22, "", [], 0.38)
        KenneyFX.sparks(parent, start, tint, "spark_05", 8, 0.35, 2.5, 0.24)
    else:
        var trail_cfg: Array = MELEE_TRAIL.get(weapon_class, [1.3, 0.28])
        attack_trail(parent, player, visual, tint, 0.42 if combo < 3 else 0.5,
            float(trail_cfg[0]), float(trail_cfg[1]))

## Vòng phép mềm dưới đất. mode 0 = pháp trận, 1 = sóng.
static func _ground(parent: Node, pos: Vector3, color: Color, radius: float, mode: int) -> MeshInstance3D:
    var quad := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(radius * 2.0, radius * 2.0)
    quad.mesh = plane
    var m := ShaderMaterial.new()
    m.shader = GROUND_SHADER
    m.set_shader_parameter("color", color)
    m.set_shader_parameter("mode", mode)
    m.set_shader_parameter("progress", 0.0)
    m.set_shader_parameter("alpha", 1.0)
    quad.material_override = m
    quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(quad)
    var hit := _ground_hit(pos)
    var normal: Vector3 = hit["normal"]
    quad.global_position = (hit["position"] as Vector3) + normal * 0.08
    quad.basis = _ground_basis(normal)
    quad.set_meta("ground_normal", normal)
    return quad

static func shockwave(parent: Node, pos: Vector3, color: Color, radius := 3.0, duration := 0.65) -> void:
    var q := _ground(parent, pos, color, radius, 1)
    var m := q.material_override as ShaderMaterial
    var tw := q.create_tween().set_parallel()
    tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.15, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_method(func(v: float): m.set_shader_parameter("alpha", v), 1.0, 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.chain().tween_callback(q.queue_free)

static func magic_circle(parent: Node, pos: Vector3, color: Color, radius: float, duration: float) -> MeshInstance3D:
    var q := _ground(parent, pos, color, radius, 0)
    var m := q.material_override as ShaderMaterial
    var tw := q.create_tween().set_parallel()
    tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_method(func(v: float): m.set_shader_parameter("spin", v), 0.0, PI, duration)
    tw.tween_method(func(v: float): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.4).set_delay(maxf(0.0, duration - 0.4))
    tw.chain().tween_callback(q.queue_free)
    return q

static func burst(parent: Node, pos: Vector3, color: Color, amount := 18, lifetime := 0.65) -> void:
    var particles := CPUParticles3D.new()
    particles.one_shot = true
    particles.amount = amount
    particles.lifetime = lifetime
    particles.explosiveness = 0.9
    particles.direction = Vector3.UP
    particles.spread = 70.0
    particles.initial_velocity_min = 1.5
    particles.initial_velocity_max = 4.0
    particles.gravity = Vector3(0, -3.0, 0)
    particles.scale_amount_min = 0.5
    particles.scale_amount_max = 1.0
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 1.0))
    curve.add_point(Vector2(1.0, 0.0))
    particles.scale_amount_curve = curve
    var quad := QuadMesh.new()
    quad.size = Vector2(0.32, 0.32)
    particles.mesh = quad
    particles.material_override = _particle_material(Color(color, 0.9))
    parent.add_child(particles)
    particles.global_position = pos + Vector3.UP * 0.3
    particles.emitting = true
    particles.get_tree().create_timer(lifetime + 0.3).timeout.connect(particles.queue_free)

const WARNING_SHAPES: Dictionary = {"fan": 1, "line": 2, "vortex": 3, "rings": 4, "crack": 5, "rays": 6, "half_circle": 7}

static func telegraph(parent: Node, pos: Vector3, dimensions: Vector2, shape: String, yaw: float = 0.0,
        element: String = "none", hit_radius: float = 0.0) -> MeshInstance3D:
    var radius := maxf(dimensions.x, dimensions.y) * 0.5
    var quad := _ground(parent, pos, Elements.color(element), radius, 2)
    quad.basis = _ground_basis(quad.get_meta("ground_normal", Vector3.UP), yaw)
    (quad.mesh as PlaneMesh).size = dimensions
    var material := quad.material_override as ShaderMaterial
    material.set_shader_parameter("warning_shape", int(WARNING_SHAPES.get(shape, 0)))
    var width: float = hit_radius * 2.0 if hit_radius > 0.0 else dimensions.x
    material.set_shader_parameter("line_cap", minf(1.0, width / dimensions.y))
    material.set_shader_parameter("warning_size", dimensions)
    material.set_shader_parameter("warning_radius", width * 0.5)
    material.set_shader_parameter("alpha", 0.88)
    material.set_shader_parameter("progress", 0.0)
    return quad

# One recipe per runtime skill. Each lists its cast, impact, flight, and ground accents.
const ENEMY_FX: Dictionary = {
    "snow_frost_bite": {"hit": "claw", "accent": "ice", "flash": "short_flash_2"},
    "snow_frost_cleave": {"hit": "hit2", "accent": "ice", "flash": "wide_flash_2"},
    "snow_ice_spit": {"hit": "shatter", "accent": "mist", "cast": "short_flash_1"},
    "snow_yeti_slam": {"hit": "big_impact", "accent": "ice", "flash": "big_flash_3"},
    "snow_knight_frostline": {"hit": "big_impact2", "accent": "shatter", "flash": "wide_flash_4"},
    "snow_king_avalanche": {"hit": "explosion_ground", "accent": "ice", "cast": "big_flash_6"},
    "snow_king_quake": {"hit": "crack", "accent": "shatter", "cast": "big_flash_4"},
    "mushroom_cap_bash": {"hit": "impact2", "accent": "poison", "flash": "short_flash_3"},
    "mushroom_spore_cloud": {"hit": "evil_area", "accent": "mist", "cast": "short_flash_5"},
    "mushroom_moss_pounce": {"hit": "claw", "accent": "roots", "flash": "short_flash_4"},
    "mushroom_cultist_bolt": {"shot": "mproj_wave_3", "hit": "evil_ball", "accent": "poison"},
    "mushroom_redcap_cleave": {"hit": "big_impact2", "accent": "earth_spikes", "flash": "wide_flash_3"},
    "mushroom_queen_spores": {"hit": "evil_area", "accent": "vortex", "cast": "big_flash_5"},
    "mushroom_queen_roots": {"hit": "earth_spikes", "accent": "roots", "cast": "big_flash_2"},
    "highland_drake_bite": {"hit": "impact2", "accent": "slash"},
    "highland_drake_breath": {"hit": "explosion_air", "accent": "wave"},
    "highland_golem_slam": {"hit": "big_impact", "accent": "slam"},
    "highland_cultist_fireball": {"shot": "fire_projectile", "hit": "explosion_air"},
    "highland_rider_charge": {"hit": "big_impact2", "accent": "wave"},
    "highland_warden_zone": {"hit": "explosion_air", "accent": "fire"},
    "highland_dragon_breath": {"hit": "explosion_air", "beam": 0.5},
    "highland_dragon_tail": {"hit": "big_impact", "accent": "slash"},
    "highland_dragon_meteor": {"shot": "fire_projectile", "hit": "explosion_air", "accent": "slam"},
    "highland_dragon_doom": {"hit": "explosion_air", "accent": "fire"},
    "temple_guard_slash": {"hit": "impact2", "accent": "slash"},
    "temple_sun_bolt": {"shot": "mproj_basic_1", "hit": "impact2"},
    "temple_eclipse_bolt": {"shot": "evil_projectile", "hit": "evil_ball"},
    "temple_moon_bolt": {"shot": "mproj_basic_1", "hit": "impact2", "accent": "sparks"},
    "temple_sun_slam": {"hit": "big_impact", "accent": "slam"},
    "temple_sun_beam": {"hit": "impact2", "beam": 0.24},
    "temple_sun_orb": {"shot": "mproj_basic_1", "hit": "explosion_air", "accent": "wave"},
    "temple_moon_crescent": {"hit": "evil_ball", "accent": "storm"},
    "temple_eclipse_circle": {"hit": "evil_area", "accent": "vortex"},
    "isles_bomb_lob": {"shot": "fire_projectile", "hit": "explosion_air", "accent": "slam"},
    "isles_pistol_shot": {"shot": "fire_projectile", "flash": "muzzle_flash_2", "hit": "impact2"},
    "isles_cannon_support": {"shot": "fire_projectile", "hit": "impact2", "accent": "metal"},
    "isles_ink_spit": {"shot": "evil_projectile", "hit": "evil_ball", "accent": "mist"},
    "isles_shark_charge": {"hit": "big_impact2", "accent": "wave"},
    "isles_kraken_slam": {"hit": "big_impact", "accent": "crack"},
    "isles_tentacle_slam": {"hit": "impact2", "accent": "slash"},
    "isles_cutlass_combo": {"hit": "slash", "accent": "sparks"},
    "isles_tsunami": {"hit": "big_impact2", "accent": "wave"},
    "bone_double_chop": {"hit": "impact2", "flash": "short_flash_1", "accent": "slash"},
    "guard_counter": {"cast": "shield", "hit": "big_impact2", "flash": "wide_flash_1", "accent": "wave"},
    "shadow_backstab": {"cast": "evil_ball", "hit": "claw", "flash": "short_flash_3", "accent": "mist"},
    "bone_throw": {"shot": "mproj_javelin_2", "hit": "impact", "flash": "short_flash_5", "launch_flash": true},
    "mote_healing_ray": {"beam": 0.12, "hit": "mproj_basic_2", "flash": "big_flash_1", "accent": "sigil"},
    "mote_light_ray": {"beam": 0.16, "hit": "mproj_basic_3", "flash": "muzzle_flash_6"},
    "peak_wisp_bolt": {"shot": "mproj_basic_3", "hit": "zap", "flash": "muzzle_flash_6", "launch_flash": true},
    "peak_spear_thrust": {"hit": "impact", "accent": "sparks"},
    "peak_star_volley": {"shot": "mproj_basic_3", "hit": "zap", "flash": "muzzle_flash_6", "accent": "sparks", "launch_flash": true},
    "peak_ice_rain": {"hit": "shatter", "accent": "ice"},
    "peak_ground_slam": {"hit": "explosion_ground", "accent": "pillars"},
    "peak_bronze_slam": {"hit": "big_impact", "accent": "metal"},
    "peak_dash": {"beam": 0.11, "hit": "lightning_ball", "accent": "storm"},
    "sentinel_pillars": {"beam": 0.24, "hit": "shatter", "flash": "big_flash_2", "accent": "pillars"},
    "ember_cleave": {"hit": "slash", "flash": "wide_flash_4", "accent": "fire"},
    "ice_orb": {"shot": "mproj_basic_1", "hit": "shatter", "flash": "muzzle_flash_3", "accent": "ice", "launch_flash": true},
    "thunder_dash": {"beam": 0.11, "hit": "lightning_ball", "flash": "wide_flash_5", "accent": "storm"},
    "crossbow_bolt": {"shot": "mproj_javelin_1", "hit": "hit", "flash": "muzzle_flash_1", "accent": "bolts", "launch_flash": true},
    "exploder_blast": {"cast": "fire_cast", "hit": "explosion_ground", "flash": "big_flash_4", "accent": "wave"},
    "giant_stomp": {"cast": "charge", "hit": "big_impact2", "flash": "big_flash_5", "accent": "pillars"},
    "summon_minions": {"hit": "evil_area", "portal": true, "flash": "wide_flash_6", "accent": "sigil"},
    "necromancer_drain": {"beam": 0.14, "hit": "evil_ball", "flash": "muzzle_flash_4"},
    "swarm_bite": {"hit": "claw", "flash": "short_flash_2", "accent": "sparks"},
    "combo_slash": {"hit": "swing", "flash": "wide_flash_2", "accent": "slash"},
    "bandit_arrow": {"hit": "hit2", "flash": "muzzle_flash_5", "accent": "sparks", "launch_flash": true},
    "knife_throw": {"shot": "mproj_javelin_3", "hit": "impact2", "flash": "short_flash_4", "accent": "mist", "launch_flash": true},
    "support_pulse": {"cast": "shield", "hit": "evil_area", "flash": "big_flash_3", "accent": "sigil"},
    "hex_bolt": {"shot": "evil_projectile", "hit": "evil_ball", "flash": "muzzle_flash_2", "launch_flash": true},
    "shield_crush": {"cast": "shield", "hit": "impact2", "flash": "short_flash_6", "accent": "wave"},
    "fallen_skyblade": {"hit": "mproj_javelin_4", "flash": "big_flash_6", "accent": "zap"},
    "captain_rally": {"cast": "charge", "hit": "mproj_basic_4", "accent": "howl"},
    "captain_sweep": {"hit": "slash", "accent": "sparks"},
    "wolf_howl": {"hit": "mproj_wave_1", "accent": "howl"},
    "wolf_pounce": {"hit": "claw", "accent": "slash"},
    "fox_snap": {"hit": "mproj_wave_2", "accent": "mist"},
    "bull_stampede": {"hit": "charge", "accent": "dust"},
    "imp_fireball": {"cast": "fire_cast", "shot": "fire_projectile", "hit": "explosion_air", "accent": "wave"},
    "puglin_bites": {"hit": "hit2", "accent": "slash"},
    "orc_axe_cleave": {"hit": "slash", "flash": "wide_flash_2", "accent": "slash"},
    "orc_shield_bash": {"cast": "shield", "hit": "impact2", "flash": "short_flash_6", "accent": "metal"},
    "orc_shield_guard": {"cast": "shield", "hit": "shield", "accent": "shield"},
    "orc_triple_slam": {"hit": "big_impact", "accent": "crack"},
    "wraith_drain": {"beam": 0.13, "hit": "evil_projectile", "accent": "mist"},
    "slime_magma_drop": {"hit": "big_impact", "accent": "fire"},
    "slime_tidal_splash": {"hit": "mproj_wave_3", "accent": "ice"},
    "slime_gravel_burst": {"hit": "explosion_ground", "accent": "dust"},
    "slime_spore_pool": {"hit": "evil_area", "accent": "poison"},
    "slime_spike_fan": {"shot": "mproj_javelin_4", "hit": "lightning_ball", "accent": "sparks"},
    "drowned_vortex": {"hit": "mproj_wave_4", "accent": "vortex"},
    "captain_anchor": {"hit": "impact2", "accent": "vortex"},
    "captain_tidecut": {"hit": "swing", "accent": "ice"},
    "ground_slam": {"hit": "explosion_ground", "accent": "pillars"},
    "fan_slash": {"hit": "claw", "accent": "slash"},
    "charge": {"hit": "charge", "accent": "dust", "flash": "wide_flash_3"},
    "summon_guards": {"portal": true, "hit": "charge", "accent": "sigil"},
    "dark_rain": {"shot": "evil_projectile", "hit": "evil_area", "accent": "vortex"},
    "evil_area": {"hit": "evil_area", "accent": "poison"},
    "boss_aether_ray": {"beam": 0.3, "cast": "evil_ball", "hit": "zap", "accent": "wave"},
    "heavy_strike": {"hit": "impact", "accent": "wave"},
    "root_grasp": {"hit": "earth_spikes", "flash": "short_flash_2", "accent": "roots"},
    "druid_thorn_bloom": {"shot": "evil_projectile", "hit": "earth_spikes", "accent": "roots"},
    "rotting_pulse": {"hit": "evil_area", "flash": "wide_flash_4", "accent": "poison"},
    "poison_leap": {"hit": "explosion_ground", "flash": "short_flash_4", "accent": "poison"},
    "swamp_cataclysm": {"hit": "big_impact", "flash": "big_flash_5", "accent": "vortex"},
    "bat_dive": {"hit": "claw", "flash": "short_flash_1", "accent": "wind"},
    "slime_spit": {"shot": "evil_projectile", "hit": "evil_ball", "accent": "poison"},
    "swamp_bone_sweep": {"hit": "slash", "flash": "wide_flash_2", "accent": "mist"},
    "cultist_dark_bolt": {"shot": "evil_projectile", "hit": "evil_ball", "accent": "vortex"},
    "orc_axe_combo": {"hit": "slash", "flash": "wide_flash_2", "accent": "metal"},
    "root_mother_grasp": {"hit": "earth_spikes", "flash": "wide_flash_4", "accent": "roots"},
    "root_mother_cataclysm": {"hit": "big_impact", "flash": "big_flash_5", "accent": "vortex"},
}
const ENEMY_DAGGER: PackedScene = preload("res://assets/kaykit/adventurers/props/dagger.gltf")
const ENEMY_ANCHOR: PackedScene = preload("res://assets/kaykit/hexagon_extra/anchor.gltf")
const RAY_ANGLES: Array[float] = [-0.30, 0.0, 0.30]

static func enemy_palette(element: String) -> Array[Color]:
    var tint: Color = Elements.color(element)
    return [tint, tint.lightened(0.45), tint.darkened(0.6)]

static func enemy_windup(warning: Node3D, skill: Dictionary, element: String,
        origin: Vector3, target: Vector3, radius: float, yaw: float, height: float) -> void:
    var id: String = str(skill["id"])
    var recipe: Dictionary = ENEMY_FX.get(id, {})
    var colors: Array[Color] = enemy_palette(element)
    var duration: float = float(skill["windup"])
    var from: Vector3 = origin + Vector3.UP * height
    var to: Vector3 = target + Vector3.UP * 0.42
    var cast: String = str(recipe.get("cast", ""))
    if not cast.is_empty():
        BinbunFX.spawn(warning, cast, from, colors, 0.65, yaw, duration)
    var projectile: String = str(skill.get("projectile", ""))
    var flash: String = str(recipe.get("flash", ""))
    if projectile.is_empty():
        return
    var travel: float = minf(duration * 0.72, maxf(0.20, from.distance_to(to) / 15.0))
    if projectile == "skulls":
        travel = 0.60
    var tween: Tween = warning.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    tween.tween_callback(_enemy_launch.bind(warning, projectile, recipe, from, to, colors, radius, yaw, travel, flash)
        ).set_delay(maxf(0.0, duration - travel - 0.035))

static func _enemy_launch(warning: Node3D, projectile: String, recipe: Dictionary, from: Vector3,
        to: Vector3, colors: Array[Color], radius: float, yaw: float, travel: float, flash: String) -> void:
    if not flash.is_empty():
        BinbunFX.spawn(warning, flash, from, colors, 0.5, yaw, 0.25)
    var tail: String = str(recipe.get("shot", ""))
    match projectile:
        "crossbow", "spikes":
            for angle: float in RAY_ANGLES:
                var end: Vector3 = from + (to - from).rotated(Vector3.UP, angle)
                end = _ground_at(end) + Vector3.UP * 0.42
                if projectile == "crossbow":
                    _kaykit_projectile(warning, CROSSBOW_BOLT, from, end, travel, 0.12, 1.0, colors, tail, "trace_05")
                else:
                    _projectile(warning, tail, from, end, colors, travel, "", [], 0.45)
        "rain", "skulls":
            var model: PackedScene = BOW_ARROW if projectile == "rain" else SKULL
            for i: int in range(5):
                var offset := Vector3.FORWARD.rotated(Vector3.UP, float(i) * 2.399) * radius * (0.20 + i * 0.15)
                var end: Vector3 = _ground_at(to + offset) + Vector3.UP * 0.28
                var start: Vector3 = from if projectile == "rain" else end + Vector3(0.8, 6.5, -0.5)
                _kaykit_projectile(warning, model, start, end, travel, 2.0 if projectile == "rain" else 0.0,
                    0.8, colors, tail, "trace_07")
        "bone", "knife", "anchor", "bolt":
            var model: PackedScene = {"bone": SKELETON_ARROW, "knife": ENEMY_DAGGER,
                "anchor": ENEMY_ANCHOR, "bolt": CROSSBOW_BOLT}[projectile]
            _kaykit_projectile(warning, model, from, to, travel, 0.55, 0.65 if projectile == "anchor" else 1.0,
                colors, tail, "trace_05")
        "bomb":
            _kaykit_projectile(warning, PIRATE_BOMB, from, to, travel, 2.4, 0.72,
                colors, tail, "trace_05")
        "orb", "pistol", "cannon":
            _projectile(warning, tail, from, to, colors, travel, "", [], 0.7)

static func ice_rain_fall(warning: Node3D, at: Vector3, windup: float) -> void:
    var travel: float = 0.38
    var landing: Vector3 = at + Vector3.UP * 0.3
    var colors: Array[Color] = enemy_palette("water")
    var tween: Tween = warning.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    tween.tween_interval(windup - travel)
    tween.tween_callback(_projectile.bind(warning, "mproj_basic_1", landing + Vector3(0.4, 7.0, -0.4),
        landing, colors, travel, "", [], 0.9))


static func enemy_skill(parent: Node, skill_id: String, pos: Vector3, radius: float, yaw: float,
        origin: Vector3, element: String = "none", height: float = 1.15, strike: int = 0,
        zone_duration: float = 0.0, beam_end: Vector3 = Vector3.INF) -> void:
    var recipe: Dictionary = ENEMY_FX.get(skill_id, {})
    if recipe.is_empty():
        return
    var colors: Array[Color] = enemy_palette(element)
    var tint: Color = colors[0]
    var at: Vector3 = _ground_at(pos)
    var from: Vector3 = origin + Vector3.UP * height
    var hit: Vector3 = at + Vector3.UP * 0.45
    var accent: String = str(recipe.get("accent", ""))
    if recipe.has("beam") and (strike == 0 or skill_id in ["temple_sun_beam", "highland_dragon_breath"]):
        var endpoint: Vector3 = beam_end if beam_end.is_finite() else hit
        if from.distance_squared_to(endpoint) > 0.04:
            BinbunFX.beam(parent, from, endpoint, colors, float(recipe["beam"]), 0.7)
    if (skill_id != "thunder_dash" or strike > 0) and skill_id not in ["orc_shield_guard", "orc_axe_cleave", "orc_triple_slam"]:
        var hit_at: Vector3 = at if accent in ["fire", "ice", "poison", "vortex"] else hit
        if skill_id in ["exploder_blast", "ground_slam", "slime_gravel_burst"]:
            hit_at = at
        BinbunFX.spawn(parent, str(recipe["hit"]), hit_at, colors, 0.7, yaw, 0.6)
    var flash: String = str(recipe.get("flash", ""))
    if not flash.is_empty() and not recipe.get("launch_flash", false) and skill_id != "orc_axe_cleave":
        BinbunFX.spawn(parent, flash, hit, colors, 0.62, yaw, 0.32)
    match accent:
        "slash":
            if skill_id != "orc_axe_cleave":
                KenneyFX.slash_arc(parent, hit, yaw, tint, radius * 1.4, 0.35, "slash_03")
        "sparks", "bolts":
            KenneyFX.sparks(parent, hit, tint, "spark_03", 8, 0.42, 3.0, 0.4)
        "metal":
            KenneyFX.sparks(parent, hit, Color("#E9F2FF"), "star_04", 14, 0.45, 3.2, 0.28)
            KenneyFX.puff(parent, at, Color("#B8A28D"), 5, "white_puff", 0.7, 0.5, 1.15)
        "wave":
            shockwave(parent, at, tint, radius, 0.45)
        "storm":
            if strike == 0:
                KenneyFX.slash_arc(parent, origin.lerp(at, 0.5) + Vector3.UP * 0.12,
                    yaw, tint, origin.distance_to(at), 0.42, "trace_05")
            else:
                shockwave(parent, at, tint, radius, 0.4)
                BinbunFX.spawn(parent, "zap", origin.lerp(at, 0.5), colors, 0.55, yaw, 0.35)
        "howl":
            for ring: int in range(1, 4):
                shockwave(parent, at, tint, radius * ring / 3.0, 0.22 + ring * 0.12)
        "mist":
            KenneyFX.puff(parent, origin, tint, 4, "white_puff", 0.8, 0.6, 1.2)
            KenneyFX.puff(parent, at, tint, 4, "white_puff", 0.8, 0.6, 1.2)
        "dust":
            for step: int in range(3):
                KenneyFX.puff(parent, _ground_at(origin.lerp(pos, step * 0.5)), tint, 3, "white_puff", 0.75, 0.65, 0.8)
        "pillars":
            for step: int in range(1, 4):
                var point: Vector3 = _ground_at(origin.lerp(pos, step / 3.0))
                _enemy_pillar(parent, point, tint, 0.52 + step * 0.12, step * 0.055)
            KenneyFX.sparks(parent, hit, tint, "dirt_02", 10, 0.52, 3.5, 0.38)
        "zap":
            BinbunFX.spawn(parent, "zap", at, colors, 0.75, yaw, 0.65)
        "fire", "ice", "poison":
            var lifetime: float = maxf(zone_duration, 0.8)
            var mark: String = {"fire": "scorch_02", "ice": "circle_03", "poison": "twirl_03"}[accent]
            KenneyFX.sigil(parent, at, tint, radius * (0.62 if skill_id == "ember_cleave" else 1.0), lifetime, mark, 0.2)
            if accent == "fire":
                BinbunFX.spawn(parent, "fire_area", at, colors, 0.85, yaw, lifetime)
                BinbunFX.spawn(parent, "fire", at, colors, 0.65, yaw, lifetime)
        "sigil", "vortex":
            var sigil: String = "magic_02" if accent == "sigil" else "twirl_03"
            KenneyFX.sigil(parent, at, tint, radius, 1.15, sigil, -0.7)

static func enemy_shield(shield: Node3D, element: String, duration: float) -> Node3D:
    if not is_instance_valid(shield):
        return null
    return BinbunFX.spawn(shield, "shield", shield.global_position,
        enemy_palette(element), 0.55, shield.global_rotation.y, duration)

static func orc_axe(parent: Node, enemy: PrototypeEnemy, visual: KayKitCharacter, id: String,
        element: String, radius: float, center: Vector3) -> void:
    var colors: Array[Color] = enemy_palette(element)
    if id == "orc_axe_cleave":
        attack_trail(enemy, enemy, visual, colors[0], 0.36, 1.3, 0.24)
    _later(enemy, 0.19, func():
        if enemy.dead or enemy.active_skill.get("id") != id:
            return
        var blade: Array[Vector3] = visual.get_weapon_blade()
        var key: String = ENEMY_FX[id]["hit"]
        if id == "orc_axe_cleave":
            BinbunFX.spawn(parent, key, blade[0].lerp(blade[1], 0.7), colors, 0.55, enemy.global_rotation.y, 0.3)
        else:
            var impact: Vector3 = _ground_at(blade[1])
            BinbunFX.spawn(parent, key, impact, colors, 0.7, enemy.global_rotation.y, 0.6)
            _ground_slam(parent, impact, colors[0], 1.4, "scorch_03")
            shockwave(parent, center, colors[0], radius, 0.52))

static func _enemy_pillar(parent: Node, at: Vector3, tint: Color, height: float, delay: float) -> void:
    if _pillar_mesh == null:
        _pillar_mesh = CylinderMesh.new()
        _pillar_mesh.radial_segments = 5
        _pillar_mesh.height = 1.0
        _pillar_mesh.top_radius = 0.23
        _pillar_mesh.bottom_radius = 0.48
    if not _pillar_materials.has(tint):
        var material := StandardMaterial3D.new()
        material.albedo_color = tint.darkened(0.28)
        material.emission_enabled = true
        material.emission = tint
        material.emission_energy_multiplier = 0.45
        _pillar_materials[tint] = material
    var pillar := MeshInstance3D.new()
    pillar.mesh = _pillar_mesh
    pillar.material_override = _pillar_materials[tint]
    pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(pillar)
    pillar.global_position = at + Vector3.DOWN * height * 0.55
    pillar.scale = Vector3(1.0, height, 1.0)
    var tween := pillar.create_tween()
    tween.tween_property(pillar, "global_position", at + Vector3.UP * height * 0.45, 0.14).set_delay(delay)
    tween.tween_interval(0.32)
    tween.tween_property(pillar, "global_position", at + Vector3.DOWN * height, 0.22)
    tween.tween_callback(pillar.queue_free)

static func foxfire_echo(parent: Node, visual: Node3D, tint: Color) -> void:
    # A single copy of the merged fox silhouette at the point of departure.
    var bodies: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false)
    if bodies.is_empty():
        return
    var body := bodies[0] as MeshInstance3D
    var echo := MeshInstance3D.new()
    echo.mesh = body.mesh
    echo.skin = body.skin
    echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(tint, 0.42)
    echo.material_override = material
    parent.add_child(echo)
    echo.global_transform = body.global_transform
    var tween := echo.create_tween()
    tween.tween_property(material, "albedo_color:a", 0.0, 0.42)
    tween.tween_callback(echo.queue_free)

# ------------------------------------------------------------------ Lữ Khách

## KN1 Nhát Chém Sao Rơi: vệt chém -> tia sao rơi xuống mục tiêu -> nổ lớn + sóng.
static func jump_slash(parent: Node, player: Node3D, target: Vector3) -> void:
    attack_trail(parent, player, player.get_node_or_null("Rogue_Hooded"), TEAL, 0.5)
    BinbunFX.spawn(parent, "slash", player.global_position + Vector3.UP * 0.9, [TEAL.lightened(0.4), TEAL, TEAL_DEEP], 1.1, _yaw_of(player))
    KenneyFX.slash_arc(parent, player.global_position + Vector3.UP * 0.08, _yaw_of(player), TEAL, 3.0, 0.45, "slash_02")
    target = _ground_at(target)
    magic_circle(parent, target, TEAL, 2.4, 1.0)
    _later(player, 0.22, func():
        if not is_instance_valid(parent):
            return
        BinbunFX.spawn(parent, "zap", target, [Color("#E6FBFF"), TEAL, TEAL_DEEP], 1.0)
        BinbunFX.spawn(parent, "big_impact", target + Vector3.UP * 0.4, [Color("#E6FBFF"), TEAL, TEAL_DEEP], 0.85)
        KenneyFX.flash(parent, target, TEAL, 2.1, "explosion", 0.28)
        shockwave(parent, target, TEAL, 3.0, 0.6)
    )

## KN2 Lốc Xoáy Lưỡi Dao: các vệt chém cong xoay quanh người trong lúc khóa xoay 1.2s.
static func whirlwind(parent: Node, player: Node3D) -> void:
    var ground := _ground_at(player.global_position)
    magic_circle(parent, ground, TEAL, 2.8, 1.4)
    KenneyFX.sigil(parent, ground, TEAL, 3.1, 1.4, "twirl_02", 0.8)
    for i in 6:
        _later(player, float(i) * 0.2, func():
            if not is_instance_valid(player) or not is_instance_valid(parent):
                return
            var yaw := _yaw_of(player) + float(i) * TAU / 3.0
            BinbunFX.spawn(parent, "swing", player.global_position + Vector3.UP * (0.7 + 0.15 * float(i % 2)), [Color("#E6FBFF"), TEAL, TEAL_DEEP], 1.25, yaw, 0.0, 1.6)
            KenneyFX.slash_arc(parent, player.global_position + Vector3.UP * 0.75, yaw, TEAL, 2.7, 0.26, "slash_03")
        )
    _later(player, 1.15, func():
        if is_instance_valid(player) and is_instance_valid(parent):
            shockwave(parent, _ground_at(player.global_position), TEAL, 3.2, 0.5)
    )

## Chiêu cuối Vũ Điệu Thiên Không: pháp trận lớn, tụ lực, mưa sét tím/vàng, nổ kết thúc.
static func sky_dance(parent: Node, player: Node3D, target: Vector3, radius := 5.0) -> void:
    target = _ground_at(target)
    magic_circle(parent, target, TEAL, radius, 2.6)
    BinbunFX.spawn(parent, "charge", player.global_position, [Color("#E6FBFF"), TEAL, TEAL_DEEP], 1.0, 0.0, 1.2)
    KenneyFX.sigil(parent, target, TEAL, radius * 1.15, 2.6, "light_03", 0.7)
    for i in 8:
        _later(player, 0.35 + float(i) * 0.14, func():
            if not is_instance_valid(parent):
                return
            var ang := float(i) * 2.399
            var dist := radius * (0.25 + 0.6 * fmod(float(i) * 0.37, 1.0))
            var p := target + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
            var col := TEAL if i % 2 == 0 else GOLD
            BinbunFX.spawn(parent, "zap", p, [col.lightened(0.5), col, col.darkened(0.6)], 0.9)
            BinbunFX.spawn(parent, "hit2", p + Vector3.UP * 0.4, [col.lightened(0.5), col, col.darkened(0.6)], 0.7)
            KenneyFX.sparks(parent, p, col, "spark_06", 10, 0.42, 3.0, 0.3)
        )
    _later(player, 1.65, func():
        if not is_instance_valid(parent):
            return
        BinbunFX.spawn(parent, "big_impact2", target + Vector3.UP * 0.5, [Color("#E6FBFF"), TEAL, TEAL_DEEP], 1.4)
        shockwave(parent, target, TEAL, radius, 0.8)
        shockwave(parent, target, GOLD, radius * 0.7, 0.65)
    )

# ------------------------------------------------------------------ các class khác

static func class_skill(parent: Node, player: Node3D, skill_id: String, target: Vector3, visual: Node = null) -> void:
    target = SkillFxKit.ground_snap(parent, target)
    var fwd := -player.global_transform.basis.z
    var yaw := _yaw_of(player)
    var fire := [Color("#FFE0A0"), Color("#FF8A3B"), Color("#7A2A10")]
    var holy := [Color("#FFF6D8"), GOLD, Color("#7A5A1C")]
    var green := [Color("#E8FFF0"), Color("#7CF2A8"), Color("#1E6B3A")]
    var ember := [Color("#FFE0A0"), Color("#FF8A5B"), Color("#6A2A10")]
    var at := _ground_at(player.global_position)
    target = _ground_at(target)
    var arc_center := at + fwd * 1.6
    var violet := [Color("#F0D9FF"), PURPLE, PURPLE_DEEP]
    var hand := _weapon_start(player, visual)
    match skill_id:
        "jump_slash":
            jump_slash(parent, player, target)
        "whirlwind":
            whirlwind(parent, player)
        "sky_dance":
            sky_dance(parent, player, target)
        "fire_bolt":
            BinbunFX.spawn(parent, "fire_cast", hand, fire, 0.55, yaw)
            BinbunFX.spawn(parent, "muzzle_flash_2", hand, fire, 0.62, yaw)
            # Quả cầu lửa to, bay chậm cho thấy rõ; vụ nổ gọn cỡ một người (trước đây cùng một hệ số 0.62).
            _projectile(parent, "fire_projectile", hand, target + Vector3.UP * 0.8, fire, 0.4, "explosion_air", fire, 2.1, 0.45)
            _later(player, 0.4, func():
                if is_instance_valid(parent):
                    shockwave(parent, target, fire[1], 1.3, 0.4)
                    KenneyFX.sprite(parent, "flame_05", target + Vector3.UP * 0.55, fire[1], 0.9, 0.42))
        "aether_beam":
            var beam_colors: Array[Color] = enemy_palette("light")
            BinbunFX.spawn(parent, "wide_flash_3", hand, beam_colors, 0.7, yaw)
            BinbunFX.beam(parent, hand, target + Vector3.UP * 0.8, beam_colors, 0.16, 0.64)
            KenneyFX.sparks(parent, hand, beam_colors[0], "spark_07", 10, 0.45, 3.5, 0.32)
            magic_circle(parent, target, beam_colors[0], 1.8, 0.85)
        "frost_ring":
            var ice := [Color("#E8FBFF"), Color("#8FDCFF"), Color("#2B6FA8")]
            BinbunFX.spawn(parent, "fire_area", at, ice, 1.3, yaw, 1.4)
            BinbunFX.spawn(parent, "shatter", at + Vector3.UP * 0.5, ice, 1.2)
            magic_circle(parent, at, ice[1], 4.0, 1.2)
            KenneyFX.puff(parent, at, Color("#DDF8FF"), 8, "white_puff", 1.0, 0.8, 1.8)
        "lighthouse_fall":
            _book_orbit(parent, player, visual, PURPLE)
            BinbunFX.spawn(parent, "big_flash_3", hand, violet, 0.72, yaw)
            KenneyFX.sigil(parent, target, fire[1], 3.8, 2.2, "magic_01", -0.4)
            magic_circle(parent, target, fire[1], 4.2, 2.2)
            for i in 5:
                var p := target + Vector3(cos(float(i) * 1.26), 0.0, sin(float(i) * 1.26)) * (0.9 + 0.35 * float(i))
                _later(player, 0.2 + float(i) * 0.22, func():
                    if is_instance_valid(parent):
                        _projectile(parent, "fire_projectile", p + Vector3(-2.0, 7.0, 1.5), p + Vector3.UP * 0.3, fire, 0.4, "explosion_ground", fire, 0.85, 0.32))
            _later(player, 1.52, func():
                if is_instance_valid(parent):
                    BinbunFX.spawn(parent, "explosion_nuke", target, fire, 0.33)
                    _lingering_fire(parent, target, fire, 1.6)
                    KenneyFX.flash(parent, target + Vector3.UP * 0.6, fire[1], 3.5, "explosion", 0.65))
        "shield_bash":
            BinbunFX.spawn(parent, "shield", at + Vector3.UP * 0.9 + fwd * 0.9, holy, 0.38, yaw, 0.45)
            BinbunFX.spawn(parent, "impact2", arc_center + Vector3.UP * 0.8, holy, 0.8)
            shockwave(parent, arc_center, GOLD, 2.2, 0.45)
            KenneyFX.slash_arc(parent, arc_center, yaw, GOLD, 2.8, 0.35, "slash_03")
        "armor_break":
            BinbunFX.spawn(parent, "claw", arc_center + Vector3.UP * 0.9, holy, 1.05, yaw)
            BinbunFX.spawn(parent, "shatter", target + Vector3.UP * 0.5, holy, 0.88)
            shockwave(parent, target, GOLD, 1.8, 0.52)
            KenneyFX.sparks(parent, target, GOLD, "star_04", 16, 0.5, 3.5, 0.3)
        "aether_citadel":
            # Bỏ quả cầu "shield" Binbun ở đây: phóng to thành cục mây trắng che kín nhân vật.
            BinbunFX.spawn(parent, "charge", at, holy, 1.0, yaw)
            _shield_ring(player)
            magic_circle(parent, at, GOLD, 4.5, 1.8)
            KenneyFX.sigil(parent, at, GOLD, 4.2, 1.8, "light_02", 0.3)
            KenneyFX.sparks(parent, at + Vector3.UP * 0.4, GOLD, "star_07", 20, 0.8, 4.5, 0.36)
        "charged_shot", "multi_shot":
            var single := skill_id == "charged_shot"
            var count := 1 if single else 5
            var distance := at.distance_to(target)
            var heading := at.direction_to(target) if distance > 0.05 else fwd
            BinbunFX.spawn(parent, "muzzle_flash_4" if single else "wide_flash_4", hand, green, 0.42 if single else 0.34, yaw)
            if single:
                _projectile(parent, "mproj_javelin_3", hand, target + Vector3.UP * 0.8, green, 0.3, "", [], 0.55)
            KenneyFX.sparks(parent, hand, GREEN, "trace_03", 10, 0.4, 3.0, 0.29)
            for k in count:
                var spread := (float(k) - float(count - 1) * 0.5) * 0.16
                var dest := at + heading.rotated(Vector3.UP, spread) * distance + Vector3.UP * 0.8
                _kaykit_projectile(parent, RANGER_ARROW, hand, dest, 0.25, 0.32, 0.9 if single else 0.67,
                    green, "fire_projectile", "trace_03", func():
                        BinbunFX.spawn(parent, "short_flash_4" if single else "hit", dest, green, 0.62))
            shockwave(parent, target if single else at, GREEN, 1.6 if single else 2.8, 0.48)
        "root_trap":
            BinbunFX.spawn(parent, "evil_area", target, green, 0.9, yaw, 1.8)
            _lingering_fire(parent, target, green, 1.6)
            BinbunFX.spawn(parent, "shatter", target + Vector3.UP * 0.2, green, 0.75)
            magic_circle(parent, target, green[1], 2.6, 1.6)
            KenneyFX.sigil(parent, target, green[1], 2.8, 1.5, "circle_03", 0.55)
        "starfall_barrage":
            magic_circle(parent, target, green[1], 4.5, 2.2)
            KenneyFX.sigil(parent, target, green[1], 5.0, 2.2, "light_01", 0.5)
            for i in 7:
                var p := target + Vector3(cos(float(i) * 2.4), 0.0, sin(float(i) * 2.4)) * 3.0 * fmod(float(i) * 0.41 + 0.3, 1.0)
                _later(player, 0.2 + float(i) * 0.15, func():
                    if is_instance_valid(parent):
                        _kaykit_projectile(parent, RANGER_ARROW, p + Vector3(1, 5, 0), p + Vector3.UP * 0.28, 0.32, 0.0, 0.78,
                            green, "fire_projectile", "trace_06", func():
                                BinbunFX.spawn(parent, "zap", p, green, 0.55)
                                KenneyFX.sprite(parent, "star_08", p + Vector3.UP * 0.25, GREEN, 0.95, 0.32)))
        "heavy_chop":
            BinbunFX.spawn(parent, "slash", arc_center + Vector3.UP, ember, 1.2, yaw)
            BinbunFX.spawn(parent, "big_impact", target + Vector3.UP * 0.4, ember, 0.85)
            shockwave(parent, target, ember[1], 2.2, 0.48)
            KenneyFX.slash_arc(parent, arc_center, yaw, ember[1], 3.1, 0.38, "slash_04")
        "leap_slam":
            BinbunFX.spawn(parent, "impact2", at + Vector3.UP * 0.35, ember, 0.95)
            BinbunFX.spawn(parent, "shatter", at, ember, 1.05)
            _ground_slam(parent, at, ember[1], 4.0, "scorch_01")
            shockwave(parent, at, ember[1], 4.0, 0.62)
        "earthshatter":
            BinbunFX.spawn(parent, "explosion_ground", at, ember, 0.76)
            BinbunFX.spawn(parent, "fire_area", at, ember, 1.4)
            _ground_slam(parent, at, ember[1], 5.0, "scorch_03")
            shockwave(parent, at, ember[1], 5.0, 0.75)
            KenneyFX.flash(parent, at, ember[1], 4.4, "explosion", 0.55)

## Đạn bay từ a -> b rồi nổ hiệu ứng `impact_key` tại b.
## impact_scale < 0: dùng chung scale_factor (giữ hành vi cũ).
static func _projectile(parent: Node, key: String, from: Vector3, to: Vector3, colors: Array, travel: float, impact_key: String, impact_colors: Array, scale_factor := 0.8, impact_scale := -1.0) -> void:
    var boom := impact_scale if impact_scale >= 0.0 else scale_factor
    var fx := BinbunFX.spawn(parent, key, from, colors, scale_factor, 0.0, travel + 0.05)
    if fx == null:
        if not impact_key.is_empty():
            BinbunFX.spawn(parent, impact_key, to, impact_colors, boom)
        return
    _aim_projectile(fx, to - from)
    var tw := fx.create_tween()
    tw.tween_property(fx, "global_position", to, travel).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    tw.tween_callback(_projectile_impact.bind(parent.get_instance_id(), to, impact_key, impact_colors, boom))

static func _projectile_impact(parent_id: int, to: Vector3, impact_key: String, impact_colors: Array, scale_factor: float) -> void:
    var parent := instance_from_id(parent_id) as Node
    if parent != null and not impact_key.is_empty():
        BinbunFX.spawn(parent, impact_key, to, impact_colors, scale_factor)

# ------------------------------------------------------------------ né / chí mạng

static func afterimages(parent: Node, player: Node3D, visual: Node, color: Color) -> void:
    for i in 4:
        var ghost_root := Node3D.new()
        parent.add_child(ghost_root)
        ghost_root.global_position = player.global_position - player.global_transform.basis.z * float(i + 1) * 0.52
        var source_meshes: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false) if visual != null else []
        var copied := 0
        for source in source_meshes:
            if copied >= 8:
                break
            var source_mesh: MeshInstance3D = source as MeshInstance3D
            var ghost_mesh := MeshInstance3D.new()
            ghost_mesh.mesh = source_mesh.mesh
            var gm := StandardMaterial3D.new()
            gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            gm.albedo_color = Color(color, 0.32)
            ghost_mesh.material_override = gm
            ghost_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ghost_root.add_child(ghost_mesh)
            ghost_mesh.global_transform = source_mesh.global_transform
            copied += 1
        var tw := ghost_root.create_tween().set_parallel()
        tw.tween_property(ghost_root, "scale", Vector3.ONE * 1.06, 0.42).set_delay(float(i) * 0.04)
        for child in ghost_root.get_children():
            tw.tween_property(child.material_override, "albedo_color:a", 0.0, 0.42).set_delay(float(i) * 0.04)
        tw.chain()
        tw.tween_callback(ghost_root.queue_free)

static func dodge_flash(parent: Node, pos: Vector3, color: Color, yaw: float, success := false) -> void:
    var ground := _ground_at(pos)
    if success:
        shockwave(parent, ground, color, 1.6, 0.35)
    BinbunFX.spawn(parent, "short_flash_1", pos + Vector3.UP * 0.45, [Color.WHITE, color, color.darkened(0.5)], 0.4, yaw)
    KenneyFX.puff(parent, ground, Color("#F4FBFF"), 5, "white_puff", 0.8, 0.65, 1.0)
    KenneyFX.slash_arc(parent, ground + Vector3.UP * 0.08, yaw, color, 2.3, 0.34, "slash_02")

static func dodge_model(parent: Node, player: Node3D) -> void:
    var from := player.global_position + Vector3.UP * 0.6
    var to := _ground_at(from + player.global_basis.z * 1.3) + Vector3.UP * 0.18
    var gray := [Color("#F4FBFF"), Color("#A4ACB4"), Color("#626B76")]
    _kaykit_projectile(parent, SMOKE_BOMB, from, to, 0.3, 0.42, 0.85, gray, "", "trace_02", func():
        BinbunFX.spawn(parent, "hit2", to, gray, 0.67)
        burst(parent, to, gray[1], 12, 0.45)
        KenneyFX.puff(parent, to, Color("#D9E1E8"), 6, "white_puff", 0.95, 0.8, 1.2))

static func enemy_death(parent: Node, pos: Vector3, boss: bool) -> void:
    BinbunFX.spawn(parent, "shatter", pos + Vector3.UP * 0.5, [Color("#D9E1E8"), Color("#7C8791"), Color("#343B43")], 0.65)
    if boss:
        BinbunFX.spawn(parent, "explosion_nuke", _ground_at(pos), RAIN_COLORS, 0.33)
    KenneyFX.puff(parent, _ground_at(pos), Color("#424A52"), 5, "black_smoke", 0.85, 0.75, 0.8)
    KenneyFX.sparks(parent, pos + Vector3.UP * 0.25, Color("#B5C1C8"), "dirt_02", 12, 0.65, 3.5, 0.32)

static func crit_marker(parent: Node, pos: Vector3) -> void:
    BinbunFX.spawn(parent, "hit2", pos + Vector3.UP * 0.2, [Color("#FFFBE0"), Color("#FFD24A"), Color("#8A5A10")], 1.0)


static func element_impact(parent: Node, pos: Vector3, element: String, reaction: String = "") -> void:
    if DisplayServer.get_name() == "headless":
        return
    var tint := Elements.color(element)
    var hit := pos + Vector3.UP * 0.8
    match reaction:
        "chain_lightning":
            BinbunFX.spawn(parent, "zap", hit, [tint, Color.WHITE], 0.7)
            shockwave(parent, pos, Color(tint, 0.65), 1.8, 0.32)
        "wildfire":
            BinbunFX.spawn(parent, "fire", pos, [tint, Color("#FFD16A")], 0.8, 0.0, 1.2)
        "steam":
            KenneyFX.puff(parent, hit, Color(0.8, 0.95, 1.0, 0.75), 8, "white_puff", 1.3, 0.75)
        "mud":
            KenneyFX.sparks(parent, pos + Vector3.UP * 0.3, tint, "dirt_01", 8, 0.4, 2.4, 0.35)
        "shatter":
            BinbunFX.spawn(parent, "shatter", hit, [tint, Color.WHITE], 0.75)
        "growth":
            KenneyFX.sigil(parent, pos, Color(tint, 0.7), 1.4, 0.8, "magic_03")
        "purify":
            KenneyFX.flash(parent, hit, Color(tint, 0.7), 1.3)
            KenneyFX.sigil(parent, pos, Color(tint, 0.7), 1.6, 0.65, "symbol_01")
        _:
            match element:
                "fire":
                    BinbunFX.spawn(parent, "explosion_air", hit, [tint, Color("#FFD16A")], 0.27)
                "metal":
                    BinbunFX.spawn(parent, "zap", hit, [tint, Color.WHITE], 0.32)
                "water":
                    KenneyFX.sparks(parent, hit, tint, "trace_02", 7, 0.32, 2.8, 0.24)
                    BinbunFX.spawn(parent, "shatter", hit, [tint, Color("#359BC9")], 0.28)
                "wood":
                    KenneyFX.sparks(parent, hit, tint, "trace_03", 8, 0.45, 2.8, 0.35)
                "earth":
                    BinbunFX.spawn(parent, "explosion_ground", pos, [tint, Color("#71503A")], 0.35)
                "light":
                    KenneyFX.flash(parent, hit, Color(tint, 0.6), 1.0)
                "dark":
                    BinbunFX.spawn(parent, "evil_area", pos, [tint, PURPLE_DEEP], 0.36, 0.0, 0.55)


static func element_mud(parent: Node, pos: Vector3, radius: float, duration: float) -> void:
    if DisplayServer.get_name() != "headless":
        KenneyFX.sprite(parent, "dirt_01", pos, Color(0.45, 0.28, 0.16, 0.72),
            radius * 2.0, duration, true, 1.0, 0.0, false)
        KenneyFX.sigil(parent, pos, Color(0.70, 0.47, 0.29, 0.55), radius, duration, "circle_03", 0.0)

static func player_status(player: Node3D, status: String) -> void:
    var tint: Color = {"burn": Elements.color("fire"), "slow": Elements.color("water"),
        "poison": Elements.color("wood"), "stun": Elements.color("earth")}.get(status, Color.WHITE)
    var parent: Node = player.get_parent()
    if parent == null:
        return
    BinbunFX.spawn(parent, "fire" if status == "burn" else ("shatter" if status == "slow" else "evil_ball"),
        player.global_position + Vector3.UP * 1.0, [tint.lightened(0.35), tint, tint.darkened(0.5)], 0.28, 0.0, 0.55)
