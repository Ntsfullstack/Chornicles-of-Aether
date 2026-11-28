class_name KenneyFX
extends RefCounted
## Hiệu ứng dựng từ texture Kenney (CC0): assets/vfx/kenney_particles (vòng phép, vệt chém, sao, lửa, sét...)
## và assets/vfx/kenney_smoke (khói trắng, khói đen, chớp sáng, nổ). Texture xám -> đổi màu tự do.
## Tất cả đều CÓ depth test (không vẽ đè lên nhân vật).
##
## Tên texture particles (bỏ .png): circle_01..05, dirt_01..03, fire_01..02, flame_01..06, flare_01,
## light_01..03, magic_01..05, muzzle_01..05, scorch_01..03, scratch_01, slash_01..04, smoke_01..10,
## spark_01..07, star_01..09, symbol_01..02, trace_01..07, twirl_01..03, window_01..04.
## Nhóm khói: white_puff (whitePuff00..24), black_smoke (blackSmoke00..24), flash (flash00..08), explosion (explosion00..08).

const PARTICLES := "res://assets/vfx/kenney_particles/"
const SMOKE := "res://assets/vfx/kenney_smoke/"
const SMOKE_PREFIX := {"white_puff": "whitePuff", "black_smoke": "blackSmoke", "flash": "flash", "explosion": "explosion"}
const SMOKE_COUNT := {"white_puff": 25, "black_smoke": 25, "flash": 9, "explosion": 9}
const SHADER_MIX: Shader = preload("res://prototype/shaders/kenney_sprite_mix.gdshader")
const SHADER_ADD: Shader = preload("res://prototype/shaders/kenney_sprite_add.gdshader")

static var _tex_cache := {}

static func tex(name: String) -> Texture2D:
    if _tex_cache.has(name):
        return _tex_cache[name]
    var path := PARTICLES + name + ".png"
    var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
    _tex_cache[name] = t
    return t

static func smoke_tex(group: String, index: int) -> Texture2D:
    var key := "%s/%d" % [group, index]
    if _tex_cache.has(key):
        return _tex_cache[key]
    var path := SMOKE + group + "/" + str(SMOKE_PREFIX.get(group, group)) + ("%02d" % index) + ".png"
    var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
    _tex_cache[key] = t
    return t

static func _material(texture: Texture2D, color: Color, additive: bool, billboard: bool) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
    m.albedo_texture = texture
    m.albedo_color = color
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    if billboard:
        m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    return m

## Một sprite: billboard (mặt hướng camera) hoặc nằm phẳng dưới đất (ground=true).
## grow: hệ số phóng to trong thời gian sống. spin: số vòng quay (chỉ với ground).
static func sprite(parent: Node, texture_name: String, pos: Vector3, color: Color, size: float, duration: float,
        ground := false, grow := 1.5, spin := 0.0, additive := true, fade_in := 0.08) -> MeshInstance3D:
    var t := tex(texture_name)
    if t == null or parent == null or not parent.is_inside_tree():
        return null
    return _quad(parent, t, pos, color, size, duration, ground, grow, spin, additive, fade_in)

static func _quad(parent: Node, t: Texture2D, pos: Vector3, color: Color, size: float, duration: float,
        ground: bool, grow: float, spin: float, additive: bool, fade_in: float) -> MeshInstance3D:
    var q := MeshInstance3D.new()
    var mesh: PrimitiveMesh
    if ground:
        var pm := PlaneMesh.new()
        pm.size = Vector2(size, size)
        mesh = pm
    else:
        var qm := QuadMesh.new()
        qm.size = Vector2(size, size)
        mesh = qm
    q.mesh = mesh
    var m := ShaderMaterial.new()
    m.shader = SHADER_ADD if additive else SHADER_MIX
    m.set_shader_parameter("tex", t)
    m.set_shader_parameter("billboard", not ground)
    m.set_shader_parameter("tint", Color(color, 0.0))
    q.material_override = m
    q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(q)
    q.global_position = pos + (Vector3.UP * 0.07 if ground else Vector3.ZERO)
    q.scale = Vector3.ONE * 0.6
    var set_alpha := func(v: float): m.set_shader_parameter("tint", Color(color, v))
    var tw := q.create_tween().set_parallel()
    tw.tween_method(set_alpha, 0.0, color.a, fade_in)
    tw.tween_property(q, "scale", Vector3.ONE * grow, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    if ground and spin != 0.0:
        tw.tween_property(q, "rotation:y", TAU * spin, duration)
    tw.tween_method(set_alpha, color.a, 0.0, duration * 0.55).set_delay(duration * 0.45)
    tw.chain().tween_callback(q.queue_free)
    return q

## Pháp trận dưới đất (symbol/magic/circle), xoay chậm.
static func sigil(parent: Node, pos: Vector3, color: Color, radius: float, duration: float, texture_name := "light_03", spin := 0.35) -> MeshInstance3D:
    # MIX (không cộng sáng) để đọc được trên nền cỏ sáng; màu sáng lên một chút cho có "phát quang".
    var q := sprite(parent, texture_name, pos, color.lightened(0.15), radius * 2.0, duration, true, 1.0, spin, false, 0.15)
    if q != null:
        q.scale = Vector3.ONE * 0.85
    return q

## Vệt chém trăng khuyết nằm ngang quanh nhân vật (slash_01..04), quay theo yaw.
static func slash_arc(parent: Node, pos: Vector3, yaw: float, color: Color, size := 3.0, duration := 0.28, texture_name := "slash_03") -> void:
    var q := sprite(parent, texture_name, pos, color, size, duration, true, 1.25, 0.0, true, 0.02)
    if q != null:
        q.rotation.y = yaw

## Cụm khói: các mảnh khói ngẫu nhiên bay ra rồi tan.
static func puff(parent: Node, pos: Vector3, color: Color, count := 6, group := "white_puff", size := 1.2, duration := 0.7, spread := 1.0) -> void:
    if parent == null or not parent.is_inside_tree():
        return
    for i in count:
        var t := smoke_tex(group, randi() % int(SMOKE_COUNT.get(group, 1)))
        if t == null:
            continue
        var q := _quad(parent, t, pos + Vector3.UP * 0.3, color, size * randf_range(0.7, 1.2), duration, false, 1.8, 0.0, false, 0.05)
        var dir := Vector3(randf_range(-1, 1), randf_range(0.2, 0.8), randf_range(-1, 1)).normalized()
        q.create_tween().tween_property(q, "global_position", q.global_position + dir * spread, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Chớp sáng/nổ (nhóm flash hoặc explosion) — 1 sprite lớn.
static func flash(parent: Node, pos: Vector3, color: Color, size := 2.0, group := "flash", duration := 0.3) -> void:
    if parent == null or not parent.is_inside_tree():
        return
    var t := smoke_tex(group, randi() % int(SMOKE_COUNT.get(group, 1)))
    if t != null:
        _quad(parent, t, pos, color, size, duration, false, 1.4, 0.0, true, 0.02)

## Hạt texture (spark/star/flame/magic...) bắn ra từ một điểm.
static func sparks(parent: Node, pos: Vector3, color: Color, texture_name := "spark_01", amount := 16, lifetime := 0.6, speed := 4.0, size := 0.5) -> void:
    var t := tex(texture_name)
    if t == null or parent == null or not parent.is_inside_tree():
        return
    var p := CPUParticles3D.new()
    p.one_shot = true
    p.amount = amount
    p.lifetime = lifetime
    p.explosiveness = 0.92
    p.direction = Vector3.UP
    p.spread = 80.0
    p.initial_velocity_min = speed * 0.4
    p.initial_velocity_max = speed
    p.gravity = Vector3(0, -4.0, 0)
    p.angle_min = -180.0
    p.angle_max = 180.0
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 1.0))
    curve.add_point(Vector2(1.0, 0.0))
    p.scale_amount_curve = curve
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    p.mesh = quad
    var m := _material(t, color, true, false)
    m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    p.material_override = m
    parent.add_child(p)
    p.global_position = pos
    p.emitting = true
    p.get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)
