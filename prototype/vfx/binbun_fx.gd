class_name BinbunFX
extends RefCounted
## Sinh hiệu ứng từ bộ Binbun VFX (CC0, assets/BinbunVFX_Vol2) + đổi màu theo kỹ năng.
## Mỗi lần sinh nhân bản material để đổi màu không lây sang hiệu ứng khác dùng chung scene.

const DIR := "res://assets/BinbunVFX_Vol2/"
const MUZZLE_DIR := "res://assets/BinbunVFX/muzzle_flash/effects/"
const BEAM_SCENE := "res://assets/BinbunVFX/beam_vfx/effects/base/base_beam_vfx.tscn"
const FX := {
    "hit": "StylizedHitFX/effects/hit/vfx_hit_01.tscn",
    "hit2": "StylizedHitFX/effects/hit/vfx_hit_02.tscn",
    "impact": "StylizedHitFX/effects/impact/vfx_impact_01.tscn",
    "impact2": "StylizedHitFX/effects/impact/vfx_impact_02.tscn",
    "big_impact": "StylizedHitFX/effects/big_impact/vfx_big_impact_01.tscn",
    "big_impact2": "StylizedHitFX/effects/big_impact/vfx_big_impact_02.tscn",
    "slash": "BattleFX/effects/slash/vfx_blank_slash.tscn",
    "swing": "BattleFX/effects/swing/vfx_blank_swing.tscn",
    "claw": "BattleFX/effects/claw/vfx_blank_claw.tscn",
    "charge": "BattleFX/effects/charge/vfx_blank_charge.tscn",
    "shield": "BattleFX/effects/shield/vfx_blank_shield_01.tscn",
    "fire_area": "ElementalMagicFX/effects/area/vfx_fire_area_01.tscn",
    "fire_cast": "ElementalMagicFX/effects/cast/vfx_fire_cast_01.tscn",
    "fire_projectile": "ElementalMagicFX/effects/projectile/vfx_fire_projectile_01.tscn",
    "zap": "ElectricFX/effects/zap/vfx_zap_lightning_01.tscn",
    "lightning_ball": "ElectricFX/effects/ball/vfx_ball_lightning_01.tscn",
    "evil_area": "DarkMagicFX/effects/area/vfx_evil_area_01.tscn",
    "evil_ball": "DarkMagicFX/effects/ball/vfx_ball_evil_01.tscn",
    "evil_projectile": "DarkMagicFX/effects/projectile/vfx_evil_projectile_01.tscn",
    "shatter": "StatusFX/effects/status/vfx_status_shatter.tscn",
    # Vol2 bổ sung: lửa cháy + nổ
    "fire": "FlameFX/effects/fire/vfx_basic_fire_01.tscn",
    "explosion_ground": "ExplosionFX/effects/ground/vfx_ground_explosion_01.tscn",
    "explosion_air": "ExplosionFX/effects/air/vfx_air_explosion_01.tscn",
    "explosion_nuke": "ExplosionFX/effects/nuke/vfx_nuke_explosion_01.tscn",
    # Vol1 (res://assets/BinbunVFX/): đạn phép, chớp nòng/lóe sáng, cổng dịch chuyển
    "mproj_basic_1": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_basic/mprojectile_basic_vfx_01.tscn",
    "mproj_basic_2": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_basic/mprojectile_basic_vfx_02.tscn",
    "mproj_basic_3": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_basic/mprojectile_basic_vfx_03.tscn",
    "mproj_basic_4": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_basic/mprojectile_basic_vfx_04.tscn",
    "mproj_wave_1": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_wave/mprojectile_wave_vfx_01.tscn",
    "mproj_wave_2": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_wave/mprojectile_wave_vfx_02.tscn",
    "mproj_wave_3": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_wave/mprojectile_wave_vfx_03.tscn",
    "mproj_wave_4": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_wave/mprojectile_wave_vfx_04.tscn",
    "mproj_javelin_1": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_javelin/mprojectile_javelin_vfx_01.tscn",
    "mproj_javelin_2": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_javelin/mprojectile_javelin_vfx_02.tscn",
    "mproj_javelin_3": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_javelin/mprojectile_javelin_vfx_03.tscn",
    "mproj_javelin_4": "res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_javelin/mprojectile_javelin_vfx_04.tscn",
    "portal": "res://assets/BinbunVFX/portal_vfx/effects/simple/simple_portal_vfx.tscn",
    "muzzle_flash_1": MUZZLE_DIR + "muzzle_flash/muzzle_flash_01.tscn",
    "muzzle_flash_2": MUZZLE_DIR + "muzzle_flash/muzzle_flash_02.tscn",
    "muzzle_flash_3": MUZZLE_DIR + "muzzle_flash/muzzle_flash_03.tscn",
    "muzzle_flash_4": MUZZLE_DIR + "muzzle_flash/muzzle_flash_04.tscn",
    "muzzle_flash_5": MUZZLE_DIR + "muzzle_flash/muzzle_flash_05.tscn",
    "muzzle_flash_6": MUZZLE_DIR + "muzzle_flash/muzzle_flash_06.tscn",
    "short_flash_1": MUZZLE_DIR + "short_flash/short_flash_01.tscn",
    "short_flash_2": MUZZLE_DIR + "short_flash/short_flash_02.tscn",
    "short_flash_3": MUZZLE_DIR + "short_flash/short_flash_03.tscn",
    "short_flash_4": MUZZLE_DIR + "short_flash/short_flash_04.tscn",
    "short_flash_5": MUZZLE_DIR + "short_flash/short_flash_05.tscn",
    "short_flash_6": MUZZLE_DIR + "short_flash/short_flash_06.tscn",
    "wide_flash_1": MUZZLE_DIR + "wide_flash/wide_flash_01.tscn",
    "wide_flash_2": MUZZLE_DIR + "wide_flash/wide_flash_02.tscn",
    "wide_flash_3": MUZZLE_DIR + "wide_flash/wide_flash_03.tscn",
    "wide_flash_4": MUZZLE_DIR + "wide_flash/wide_flash_04.tscn",
    "wide_flash_5": MUZZLE_DIR + "wide_flash/wide_flash_05.tscn",
    "wide_flash_6": MUZZLE_DIR + "wide_flash/wide_flash_06.tscn",
    "big_flash_1": MUZZLE_DIR + "big_flash/big_flash_01.tscn",
    "big_flash_2": MUZZLE_DIR + "big_flash/big_flash_02.tscn",
    "big_flash_3": MUZZLE_DIR + "big_flash/big_flash_03.tscn",
    "big_flash_4": MUZZLE_DIR + "big_flash/big_flash_04.tscn",
    "big_flash_5": MUZZLE_DIR + "big_flash/big_flash_05.tscn",
    "big_flash_6": MUZZLE_DIR + "big_flash/big_flash_06.tscn",
    "beam": BEAM_SCENE,
}
## Hệ số giảm sáng cho OmniLight của hiệu ứng (vfx_light.gd có thể đặt lại energy khi play -> xem bên dưới).
const LIGHT_SCALE := 0.3

static var _cache: Dictionary = {}

## A reusable beam wrapper. The endpoint is kept under the same owner so the
## beam controller can follow it without capturing a soon-to-be-freed node.
static func beam(parent: Node, from: Vector3, to: Vector3, colors: Array,
        radius: float = 0.2, duration: float = 0.8) -> Node3D:
    if parent == null or not parent.is_inside_tree() or from.distance_squared_to(to) < 0.0001:
        return null
    var packed: PackedScene = _scene("beam")
    if packed == null:
        return null
    var owner := Node3D.new()
    owner.name = "ElementBeam"
    parent.add_child(owner)
    owner.global_position = from
    var end_point := Node3D.new()
    end_point.name = "EndPoint"
    owner.add_child(end_point)
    end_point.global_position = to
    var beam := packed.instantiate() as Node3D
    for geometry: GeometryInstance3D in beam.find_children("*", "GeometryInstance3D", true, false):
        if geometry.material_override != null:
            geometry.material_override = geometry.material_override.duplicate()
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if geometry is MeshInstance3D:
            geometry.mesh = geometry.mesh.duplicate()
        elif geometry is GPUParticles3D:
            geometry.process_material = geometry.process_material.duplicate()
    owner.add_child(beam)
    beam.global_position = from
    beam.set("end_point", end_point)
    beam.set("beam_length", from.distance_to(to))
    beam.set("start_amount", 14)
    beam.set("end_amount", 12)
    beam.call("follow_node")
    beam.set("beam_radius", radius)
    var primary: Color = colors[0] if not colors.is_empty() else Color.WHITE
    var secondary: Color = colors[1] if colors.size() > 1 else primary.darkened(0.3)
    var tertiary: Color = colors[2] if colors.size() > 2 else primary.darkened(0.7)
    beam.set("primary_color", primary)
    beam.set("secondary_color", secondary)
    beam.set("tertiary_color", tertiary)
    beam.set("open_amount", 0.0)
    var open_time := minf(0.16, duration * 0.2)
    var close_time := minf(0.18, duration * 0.22)
    var hold_time := maxf(0.0, duration - open_time - close_time)
    var tween := beam.create_tween()
    tween.tween_property(beam, "open_amount", 1.0, open_time)
    tween.tween_interval(hold_time)
    tween.tween_property(beam, "open_amount", 0.0, close_time)
    owner.get_tree().create_timer(duration + 0.35).timeout.connect(owner.queue_free)
    return owner

static func _scene(key: String) -> PackedScene:
    if not _cache.has(key):
        var v := str(FX.get(key, ""))
        var path: String = v if v.begins_with("res://") else DIR + v
        _cache[key] = load(path) if ResourceLoader.exists(path) else null
    return _cache[key]

static func _is_static_blast(key: String) -> bool:
    for prefix: String in ["explosion_", "shatter", "evil_area", "fire_area", "big_flash", "wide_flash"]:
        if key.begins_with(prefix):
            return true
    return false

## Asset Binbun có hướng (đạn phép, chớp nòng/chớp lúc tung chiêu, lửa phóng, vệt chém) được vẽ hướng tới +X.
static func _faces_plus_x(key: String) -> bool:
    if key in ["fire_projectile", "evil_projectile", "fire_cast"]:
        return true
    for prefix: String in ["mproj_", "muzzle_flash_", "short_flash_", "wide_flash_", "big_flash_"]:
        if key.begins_with(prefix):
            return true
    return false

## colors: [chính, phụ, tối]. Màu phụ/tối tự suy ra nếu thiếu.
## lifetime <= 0 -> dùng độ dài animation "main" của hiệu ứng.
static func spawn(parent: Node, key: String, pos: Vector3, colors: Array = [], scale := 1.0, yaw := 0.0, lifetime := 0.0, speed := 1.0) -> Node3D:
    if key == "beam":
        return null
    var packed := _scene(key)
    if packed == null or parent == null or not parent.is_inside_tree():
        return null
    var fx := packed.instantiate() as Node3D
    for node in fx.find_children("*", "GeometryInstance3D", true, false):
        var g := node as GeometryInstance3D
        if g.material_override != null:
            g.material_override = g.material_override.duplicate()
        g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Đèn đi kèm hiệu ứng: nhiều hiệu ứng cùng lúc (mưa tên, mưa cầu) cộng dồn gây lóa trắng.
    # Giảm năng lượng + tầm chiếu, và tắt bóng đổ để nhẹ cho mobile.
    for node in fx.find_children("*", "OmniLight3D", true, false):
        var l := node as OmniLight3D
        # Vol2 (VFXOmniLightBB) và Vol1 (VFX_Light) đặt lại light_energy theo animation từ các biến gốc này.
        if "vfx_light_energy" in l:
            l.set("vfx_light_energy", float(l.get("vfx_light_energy")) * LIGHT_SCALE)
        elif "base_energy" in l:
            l.set("base_energy", float(l.get("base_energy")) * LIGHT_SCALE)
        else:
            l.light_energy *= LIGHT_SCALE
        l.omni_range = minf(l.omni_range, 3.0)
        l.shadow_enabled = false
    # Hạt GPU mặc định chạy ở toạ độ thế giới nên fx.scale gần như không làm nhỏ vụ nổ (nổ 0.2 vẫn to
    # hơn người). Hiệu ứng nổ/vùng đứng yên: chuyển hạt sang toạ độ cục bộ để scale có tác dụng thật.
    if absf(scale - 1.0) > 0.001 and _is_static_blast(key):
        for node in fx.find_children("*", "GPUParticles3D", true, false):
            (node as GPUParticles3D).local_coords = true
    # Asset có hướng vẽ tới +X, còn mọi chỗ gọi ngắm theo −Z (look_at / yaw): xoay phần con 90° quanh Y.
    # Trước đây cầu lửa bay ngang, chớp năng lượng lúc tung chiêu nằm vuông góc hướng nhìn.
    # Vệt chém "slash" thì ngược lại: quét về −X.
    if _faces_plus_x(key) or key == "slash":
        var turn := Basis(Vector3.UP, PI * 0.5 if key != "slash" else -PI * 0.5)
        for child in fx.get_children():
            if child is Node3D:
                (child as Node3D).transform = Transform3D(turn, Vector3.ZERO) * (child as Node3D).transform
    if "one_shot" in fx:
        fx.one_shot = true
    if "autoplay" in fx:
        fx.autoplay = false
    parent.add_child(fx)
    fx.global_position = pos
    fx.rotation.y = yaw
    fx.scale = Vector3.ONE * scale
    if not colors.is_empty():
        var c1: Color = colors[0]
        var c2: Color = colors[1] if colors.size() > 1 else c1.darkened(0.3)
        var c3: Color = colors[2] if colors.size() > 2 else c1.darkened(0.7)
        for prop in [["primary_color", c1], ["secondary_color", c2], ["tertiary_color", c3], ["light_color", c1]]:
            if prop[0] in fx:
                fx.set(prop[0], prop[1])
    if "speed_scale" in fx and speed != 1.0:
        fx.speed_scale = speed
    var life := lifetime
    var anim := fx.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if life <= 0.0:
        life = 1.5
        if anim != null and anim.has_animation("main"):
            life = anim.get_animation("main").length / maxf(speed, 0.01) + 0.4
    if fx.has_method("play"):
        fx.play()
    # Kết nối thẳng vào method của fx: nếu fx bị xoá trước (cha bị giải phóng) thì Godot tự gỡ
    # kết nối, không gọi lambda có biến bắt đã bị giải phóng (lỗi "Lambda capture ... was freed").
    fx.get_tree().create_timer(life).timeout.connect(fx.queue_free)
    return fx
