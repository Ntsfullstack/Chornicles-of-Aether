class_name BinbunFX
extends RefCounted
## Sinh hiệu ứng từ bộ Binbun VFX (CC0, assets/BinbunVFX_Vol2) + đổi màu theo kỹ năng.
## Mỗi lần sinh nhân bản material để đổi màu không lây sang hiệu ứng khác dùng chung scene.

const DIR := "res://assets/BinbunVFX_Vol2/"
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
}
const MUZZLE_DIR := "res://assets/BinbunVFX/muzzle_flash/effects/"

## Hệ số giảm sáng cho OmniLight của hiệu ứng (vfx_light.gd có thể đặt lại energy khi play -> xem bên dưới).
const LIGHT_SCALE := 0.3

static var _cache := {}

static func _scene(key: String) -> PackedScene:
    if not _cache.has(key):
        var v := str(FX.get(key, ""))
        # Chớp sáng Vol1: "muzzle_flash_1..6", "short_flash_1..6", "wide_flash_1..6", "big_flash_1..6"
        if v == "" and key.contains("_flash_"):
            var kind := key.get_slice("_flash_", 0) + "_flash"
            var n := int(key.get_slice("_flash_", 1))
            v = MUZZLE_DIR + "%s/%s_%02d.tscn" % [kind, kind, n]
        var path: String = v if v.begins_with("res://") else DIR + v
        _cache[key] = load(path) if ResourceLoader.exists(path) else null
    return _cache[key]

## colors: [chính, phụ, tối]. Màu phụ/tối tự suy ra nếu thiếu.
## lifetime <= 0 -> dùng độ dài animation "main" của hiệu ứng.
static func spawn(parent: Node, key: String, pos: Vector3, colors: Array = [], scale := 1.0, yaw := 0.0, lifetime := 0.0, speed := 1.0) -> Node3D:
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
