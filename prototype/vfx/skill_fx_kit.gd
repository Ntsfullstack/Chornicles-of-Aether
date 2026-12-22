class_name SkillFxKit
extends RefCounted
## Thư viện hiệu ứng kỹ năng (Claude dựng). Hai nguồn:
##  1. Asset riêng: assets/skill_fx/scenes/<id>.tscn (catalog: assets/skill_fx/catalog.json) — mesh/shader thủ tục.
##  2. Biến thể ghép: data/skills/fx_variants.json — mỗi biến thể là nhiều lớp (asset riêng hoặc BinbunFX key)
##     với màu/tỉ lệ/tốc độ/độ lệch riêng, nên cùng base nhưng nhìn khác hẳn.
## Gọi: SkillFxKit.play(parent, "frost_lotus", pos, yaw, "water")  -> Array[Node3D] các lớp đã sinh.
##      SkillFxKit.spawn(parent, "slash_wave", pos, Elements.color("fire"), yaw)  -> SkillFxNode

const CATALOG := "res://assets/skill_fx/catalog.json"
const VARIANTS := "res://data/skills/fx_variants.json"
const SPIRIT_SHADER := preload("res://assets/skill_fx/shaders/fx_ghost.gdshader")
const SH_ENERGY := preload("res://assets/skill_fx/shaders/fx_energy.gdshader")
const SH_SLASH := preload("res://assets/skill_fx/shaders/fx_slash.gdshader")
const SH_RUNE := preload("res://assets/skill_fx/shaders/fx_rune.gdshader")
const SH_CRYSTAL := preload("res://assets/skill_fx/shaders/fx_crystal.gdshader")
const SH_PARTICLE := preload("res://assets/skill_fx/shaders/fx_particle.gdshader")
const SH_PARTICLE_ALPHA := preload("res://assets/skill_fx/shaders/fx_particle_alpha.gdshader")
const SH_FIREBALL_VFX := preload("res://assets/vfx/custom/fireball_vfx.gdshader")
const SH_FROST_CRYSTAL_VFX := preload("res://assets/vfx/custom/frost_crystal_vfx.gdshader")
const SH_AETHER_BEAM_VFX := preload("res://assets/vfx/custom/aether_beam_vfx.gdshader")
const SH_METEOR_MAGMA_VFX := preload("res://assets/vfx/custom/meteor_magma_vfx.gdshader")
const SH_KNIGHT_HOLY_VFX := preload("res://assets/vfx/custom/knight_holy_vfx.gdshader")
const SH_ROGUE_SHADOW_VFX := preload("res://assets/vfx/custom/rogue_shadow_vfx.gdshader")
const SH_RANGER_NATURE_VFX := preload("res://assets/vfx/custom/ranger_nature_vfx.gdshader")
const SH_BARB_MAGMA_VFX := preload("res://assets/vfx/custom/barb_magma_vfx.gdshader")

const GLB_FIREBALL_CORE := "res://assets/vfx/custom/fireball_core.glb"
const GLB_FIREBALL_FLAMES := "res://assets/vfx/custom/fireball_flames.glb"
const GLB_FIREBALL_BURST := "res://assets/vfx/custom/fireball_burst.glb"
const GLB_FROST_CROWN := "res://assets/vfx/custom/frost_ring_crown.glb"
const GLB_FROST_SIGIL := "res://assets/vfx/custom/frost_ring_sigil.glb"
const GLB_FROST_SHARD := "res://assets/vfx/custom/frost_shard_cluster.glb"
const GLB_ICE_DECOY_STATUE := "res://assets/vfx/custom/ice_decoy_statue.glb"
const GLB_ICE_DECOY_TRAIL := "res://assets/vfx/custom/ice_decoy_trail.glb"
const GLB_ICE_DECOY_SHARD := "res://assets/vfx/custom/ice_decoy_shard.glb"
const GLB_AETHER_SIGIL := "res://assets/vfx/custom/aether_sigil_ring.glb"
const GLB_AETHER_BEAM := "res://assets/vfx/custom/aether_beam_helix.glb"
const GLB_METEOR_BOULDER := "res://assets/vfx/custom/meteor_boulder.glb"
const GLB_METEOR_CRATER := "res://assets/vfx/custom/meteor_crater.glb"
const GLB_ICE_LANCE := "res://assets/vfx/custom/ice_lance.glb"
const GLB_FIREWALL_PILLAR := "res://assets/vfx/custom/firewall_flame_pillar.glb"
const GLB_ARCANE_BOLT := "res://assets/vfx/custom/arcane_crystal_bolt.glb"
const GLB_ICE_CAGE := "res://assets/vfx/custom/ice_cage.glb"
const GLB_ICE_CRESCENT := "res://assets/vfx/custom/ice_crescent_blade.glb"
const GLB_SPIRIT_WISP := "res://assets/vfx/custom/spirit_wisp.glb"
const GLB_PHOENIX_FEATHER := "res://assets/vfx/custom/phoenix_feather.glb"
const GLB_STAR_CRYSTAL := "res://assets/vfx/custom/star_crystal_3d.glb"
const GLB_TIME_CLOCK := "res://assets/vfx/custom/time_clock_dial.glb"
const GLB_STORM_PYLON := "res://assets/vfx/custom/storm_pylon.glb"
const GLB_GRAVITY_VORTEX := "res://assets/vfx/custom/gravity_vortex_core.glb"
const GLB_KNIGHT_SHIELD := "res://assets/vfx/custom/knight_heraldic_shield.glb"
const GLB_KNIGHT_SPEAR := "res://assets/vfx/custom/knight_storm_spear.glb"
const GLB_KNIGHT_DRAGON_HEAD := "res://assets/vfx/custom/knight_wind_dragon_head.glb"
const GLB_KNIGHT_CITADEL := "res://assets/vfx/custom/knight_citadel_tower.glb"
const GLB_KNIGHT_MACE := "res://assets/vfx/custom/knight_holy_mace.glb"
const GLB_KNIGHT_WING := "res://assets/vfx/custom/knight_angel_wing.glb"
const GLB_KNIGHT_SUN := "res://assets/vfx/custom/knight_holy_sun.glb"
const GLB_KNIGHT_SWORD := "res://assets/vfx/custom/knight_oathbreaker_sword.glb"
const GLB_KNIGHT_CLAW := "res://assets/vfx/custom/knight_earth_claw.glb"
const GLB_ROGUE_KUNAI := "res://assets/vfx/custom/rogue_wind_kunai.glb"
const GLB_ROGUE_DAGGER := "res://assets/vfx/custom/rogue_shadow_dagger.glb"
const GLB_ROGUE_FANG := "res://assets/vfx/custom/rogue_viper_fang.glb"
const GLB_ROGUE_SHACKLE := "res://assets/vfx/custom/rogue_shadow_shackle.glb"
const GLB_ROGUE_PLAGUE_PETAL := "res://assets/vfx/custom/rogue_plague_petal.glb"
const GLB_ROGUE_STAKE := "res://assets/vfx/custom/rogue_snare_stake.glb"
const GLB_RANGER_ARROW := "res://assets/vfx/custom/ranger_elven_arrow.glb"
const GLB_RANGER_BOLT := "res://assets/vfx/custom/ranger_heavy_bolt.glb"
const GLB_RANGER_THORN_ARROW := "res://assets/vfx/custom/ranger_thorn_arrow.glb"
const GLB_RANGER_MINE := "res://assets/vfx/custom/ranger_rune_mine.glb"
const GLB_RANGER_BEAR_JAW := "res://assets/vfx/custom/ranger_bear_jaw.glb"
const GLB_RANGER_THORN_SPIRE := "res://assets/vfx/custom/ranger_thorn_spire.glb"
const GLB_BARB_WAR_AXE := "res://assets/vfx/custom/barb_war_axe.glb"
const GLB_BARB_BLOOD_MOON := "res://assets/vfx/custom/barb_blood_moon.glb"
const GLB_BARB_RAGE_HORNS := "res://assets/vfx/custom/barb_rage_horns.glb"
const GLB_BARB_WAR_DRUM := "res://assets/vfx/custom/barb_war_drum.glb"
const GLB_BARB_EARTH_SPIRE := "res://assets/vfx/custom/barb_earth_spire.glb"
const GLB_BARB_CLAW_ARC := "res://assets/vfx/custom/barb_beast_claw_arc.glb"

const TEX_FBM := preload("res://assets/skill_fx/textures/noise_fbm.png")
const TEX_STREAKS := preload("res://assets/skill_fx/textures/noise_streaks.png")
const TEX_VORONOI := preload("res://assets/skill_fx/textures/noise_voronoi.png")
const TEX_SLASH_ARC := preload("res://assets/skill_fx/textures/slash_arc_mask.png")
const TEX_SHOCKWAVE := preload("res://assets/skill_fx/textures/shockwave_ring.png")
const TEX_RUNE_ARCANE := preload("res://assets/skill_fx/textures/rune_arcane.png")
const TEX_SOFT_GLOW := preload("res://assets/skill_fx/textures/soft_glow.png")
const TEX_FLAME_WISP := preload("res://assets/skill_fx/textures/flame_wisp.png")

const K_SPARK_01 := preload("res://assets/vfx/kenney_particles/spark_01.png")
const K_STAR_07 := preload("res://assets/vfx/kenney_particles/star_07.png")
const K_STAR_08 := preload("res://assets/vfx/kenney_particles/star_08.png")
const K_SMOKE_04 := preload("res://assets/vfx/kenney_particles/smoke_04.png")
const K_FLAME_01 := preload("res://assets/vfx/kenney_particles/flame_01.png")
const K_SCORCH_01 := preload("res://assets/vfx/kenney_particles/scorch_01.png")
const K_TRACE_01 := preload("res://assets/vfx/kenney_particles/trace_01.png")
const K_FLARE_01 := preload("res://assets/vfx/kenney_particles/flare_01.png")
const K_MAGIC_05 := preload("res://assets/vfx/kenney_particles/magic_05.png")

static var _shared_shader_mats: Dictionary = {}
static var _custom_vfx_meshes: Dictionary = {}
## Linh thể dùng được trong lớp biến thể: {"fx": "spirit:wolf"} -> [model, anim gợi ý].
## [model, animation, hệ số cỡ]: hươu/bò/ngựa gốc to gấp đôi nhân vật nên thu nhỏ về cỡ ngang sói.
const SPIRITS := {
    "wolf": ["res://assets/quaternius/animals/Wolf.gltf", "Gallop", 0.9],
    "stag": ["res://assets/quaternius/animals/Stag.gltf", "Gallop", 0.6],
    "fox": ["res://assets/quaternius/animals/Fox.gltf", "Gallop", 0.85],
    "bull": ["res://assets/quaternius/animals/Bull.gltf", "Gallop", 0.52],
    "horse": ["res://assets/quaternius/animals/Horse_White.gltf", "Gallop", 0.65],
    "deer": ["res://assets/quaternius/animals/Deer.gltf", "Gallop", 0.65],
    "husky": ["res://assets/quaternius/animals/Husky.gltf", "Gallop", 0.85],
    "ghost": ["", "", 1.0],
    "smoke": ["", "", 1.0],
    "mist": ["", "", 1.0],
    "venom_burst": ["", "", 1.0],
    "vine": ["", "", 1.0],
    "flower": ["", "", 1.0],
    "shield_emblem": ["", "", 1.0],
    "armor_shatter": ["", "", 1.0],
    "taunt_mark": ["", "", 1.0],
    "mount": ["", "", 1.0],
    "fortress": ["", "", 1.0],
    "spear_fx": ["", "", 1.0],
    "chain_lightning": ["", "", 1.0],
    "holy_mace": ["", "", 1.0],
    "angel_wings": ["", "", 1.0],
    "holy_pillar": ["", "", 1.0],
    "holy_sun": ["", "", 1.0],
    "guardian_aura": ["", "", 1.0],
    "oathbreaker": ["", "", 1.0],
    "aether_chain": ["", "", 1.0],
    "earth_clamp": ["", "", 1.0],
    "comet_fall": ["", "", 1.0],
    "fire_wall": ["", "", 1.0],
    "fire_volley": ["", "", 1.0],
    "mage_wisp": ["", "", 1.0],
    "ice_crystal": ["", "", 1.0],
    "star_fx": ["", "", 1.0],
    "storm_cloud": ["", "", 1.0],
    "time_clock": ["", "", 1.0],
    "gravity_abyss": ["", "", 1.0],
    "rogue_blades": ["", "", 1.0],
    "ranger_arrow": ["", "", 1.0],
    "ranger_rain": ["", "", 1.0],
    "ranger_trap": ["", "", 1.0],
    "ranger_beast": ["", "", 1.0],
    "barb_axe": ["", "", 1.0],
    "barb_earth": ["", "", 1.0],
    "barb_beast": ["", "", 1.0],
}

## Điều khiển bổ sung thuần hình ảnh (không va chạm, không AI):
## - Bóng ảo của người tung chiêu (đứng yên / bám theo người chơi, mờ dần theo progress).
## - Vật thể quay quanh tâm/người chơi rồi lao về phía kẻ địch gần nhất (dao bóng, cáo linh hồn).
class _FxController extends SkillFxNode:
    var follow_ref: WeakRef = null
    var follow_offset := Vector3.ZERO
    var follow_use_yaw := true
    var follow_lerp := 12.0
    var ghost_mats: Array[StandardMaterial3D] = []
    var ghost_alpha := 0.65
    var orbit_radius := 0.0
    var orbit_speed := 0.0
    var orbit_angle := 0.0
    var orbit_height := 1.1
    var orbit_center := Vector3.ZERO
    var orbit_face_tangent := true
    var dart_delay := -1.0
    var dart_speed := 18.0
    var dart_color := Color.WHITE
    var dart_impact := ""
    var dart_impact_scale := 0.55
    var dart_index := 0
    var orbit_flip := false
    var pounce_duration := 0.0
    var pounce_start := Vector3.ZERO
    var pounce_ctrl := Vector3.ZERO
    var pounce_end := Vector3.ZERO
    var _darting := false
    var _dart_target_pos := Vector3.ZERO
    var _dart_target_ref: WeakRef = null
    var _dart_hit := false
    var _base_yaw := 0.0

    func dismiss() -> void:
        super.dismiss()
        for child in get_children():
            if child is SkillFxNode:
                (child as SkillFxNode).dismiss()

    func _process(delta: float) -> void:
        if orbit_radius > 0.0:
            _step_orbit(delta)
        elif follow_ref != null:
            var target_node := follow_ref.get_ref() as Node3D
            if target_node != null and is_instance_valid(target_node) and target_node.is_inside_tree():
                var target_yaw := target_node.rotation.y if follow_use_yaw else _base_yaw
                var desired := target_node.global_position + Basis(Vector3.UP, target_yaw) * follow_offset
                global_position = global_position.lerp(desired, clampf(follow_lerp * delta, 0.0, 1.0))
                if follow_use_yaw:
                    rotation.y = lerp_angle(rotation.y, target_yaw + _base_yaw, clampf(follow_lerp * delta, 0.0, 1.0))
        super._process(delta)
        if not ghost_mats.is_empty():
            var alpha := ghost_alpha
            if lifetime > 0.0:
                var fade_from := lifetime * fade_start
                if _t > fade_from:
                    var p := clampf((_t - fade_from) / maxf(lifetime - fade_from, 0.001), 0.0, 1.0)
                    alpha *= (1.0 - p)
            elif _dismiss_at >= 0.0:
                var p := clampf((_t - _dismiss_at) / maxf(fade_time, 0.001), 0.0, 1.0)
                alpha *= (1.0 - p)
            for mat in ghost_mats:
                if mat != null:
                    mat.albedo_color.a = alpha

    func _step_orbit(delta: float) -> void:
        if follow_ref != null:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                orbit_center = host.global_position
        if pounce_duration > 0.0 and _t < pounce_duration:
            var u := clampf(_t / pounce_duration, 0.0, 1.0)
            var inv := 1.0 - u
            global_position = inv * inv * pounce_start + 2.0 * inv * u * pounce_ctrl + u * u * pounce_end
            var vel := 2.0 * inv * (pounce_ctrl - pounce_start) + 2.0 * u * (pounce_end - pounce_ctrl)
            var look_dir := Vector3(vel.x, 0.0, vel.z)
            if look_dir.length_squared() > 0.0001:
                look_at(global_position + look_dir.normalized(), Vector3.UP)
            return
        if dart_delay >= 0.0 and _t >= dart_delay:
            if not _darting:
                _darting = true
                _pick_dart_target()
            if _dart_target_ref != null:
                var enemy := _dart_target_ref.get_ref() as Node3D
                if enemy != null and is_instance_valid(enemy) and enemy.is_inside_tree() and not bool(enemy.get("dead")):
                    _dart_target_pos = enemy.global_position + Vector3(0.0, 1.0, 0.0)
            var to_target := _dart_target_pos - global_position
            var dist := to_target.length()
            if dist > 0.05:
                var dir := to_target / dist
                var step := minf(dist, dart_speed * delta)
                global_position += dir * step
                if dir.length_squared() > 0.001 and absf(dir.dot(Vector3.UP)) < 0.99:
                    look_at(global_position + dir, Vector3.UP)
            if dist <= 0.45 and not _dart_hit:
                _dart_hit = true
                if not dart_impact.is_empty() and get_parent() != null and get_parent().is_inside_tree():
                    if dart_impact.begins_with("binbun:"):
                        BinbunFX.spawn(get_parent(), dart_impact.substr(7), global_position, [dart_color, dart_color.darkened(0.25), dart_color.darkened(0.6)], dart_impact_scale, rotation.y)
                    else:
                        SkillFxKit.spawn(get_parent(), dart_impact, global_position, dart_color, rotation.y, dart_impact_scale, 0.35)
                queue_free()
            return
        orbit_angle += orbit_speed * delta
        var offset := Vector3(cos(orbit_angle) * orbit_radius, orbit_height, sin(orbit_angle) * orbit_radius)
        global_position = orbit_center + offset
        if orbit_face_tangent:
            var sgn := (1.0 if orbit_speed >= 0.0 else -1.0) * (-1.0 if orbit_flip else 1.0)
            var tangent := Vector3(-sin(orbit_angle) * sgn, 0.0, cos(orbit_angle) * sgn)
            if tangent.length_squared() > 0.001:
                look_at(global_position + tangent, Vector3.UP)

    func _pick_dart_target() -> void:
        var candidates: Array[Node3D] = []
        if is_inside_tree():
            for e in get_tree().get_nodes_in_group("prototype_enemies"):
                if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                    if (e as Node3D).global_position.distance_squared_to(orbit_center) <= 144.0:
                        candidates.append(e as Node3D)
        if not candidates.is_empty():
            candidates.sort_custom(func(a: Node3D, b: Node3D) -> bool:
                return a.global_position.distance_squared_to(orbit_center) < b.global_position.distance_squared_to(orbit_center))
            var chosen: Node3D = candidates[dart_index % candidates.size()]
            _dart_target_ref = weakref(chosen)
            _dart_target_pos = chosen.global_position + Vector3(0.0, 1.0, 0.0)
        else:
            _dart_target_pos = orbit_center + Basis(Vector3.UP, _base_yaw) * Vector3(0.0, orbit_height, -7.0)

static var _catalog: Dictionary = {}
static var _variants: Dictionary = {}
static var _scenes: Dictionary = {}

static func _load() -> void:
    if _catalog.is_empty():
        _catalog = _read(CATALOG).get("assets", {})
    if _variants.is_empty():
        _variants = _read(VARIANTS).get("variants", {})

static func _read(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return parsed if parsed is Dictionary else {}

static func asset_ids() -> Array:
    _load()
    return _catalog.keys()

static func variant_ids() -> Array:
    _load()
    return _variants.keys()

static func has(id: String) -> bool:
    _load()
    return _catalog.has(id) or _variants.has(id)

static func info(id: String) -> Dictionary:
    _load()
    if _variants.has(id):
        return _variants[id]
    return _catalog.get(id, {})

## Sinh một asset riêng. lifetime < 0: giữ mặc định của asset; = 0: duy trì tới khi dismiss().
static func spawn(parent: Node, id: String, pos: Vector3, color: Color, yaw: float = 0.0,
        scale: float = 1.0, lifetime: float = -1.0) -> SkillFxNode:
    _load()
    if parent == null or not parent.is_inside_tree() or not _catalog.has(id):
        return null
    var path: String = _catalog[id]["scene"]
    if not _scenes.has(path):
        _scenes[path] = load(path)
    var packed := _scenes[path] as PackedScene
    if packed == null:
        return null
    var fx := packed.instantiate() as SkillFxNode
    fx.tint = color
    if lifetime >= 0.0:
        fx.lifetime = lifetime
    fx.start_scale *= scale
    fx.end_scale *= scale
    parent.add_child(fx)
    fx.global_position = pos
    fx.rotation.y = yaw
    return fx

## Phát một biến thể (hoặc asset riêng nếu id là asset). element: tên hành để lấy màu khi lớp không ghi màu.
## Đẩy điểm đặt hiệu ứng lên mặt đất nếu nó đang nằm dưới địa hình (đứng ở dốc,
## điểm phía trước cao hơn chân nhân vật). Chỉ nâng lên, không hạ hiệu ứng trên không.
static func ground_snap(parent: Node, pos: Vector3) -> Vector3:
    if parent == null or not parent.is_inside_tree():
        return pos
    var world: World3D = parent.get_viewport().find_world_3d()
    if world == null:
        return pos
    var space: PhysicsDirectSpaceState3D = world.direct_space_state
    # Chỉ dò lớp địa hình (TERRAIN_LAYER = 8) để không nâng hiệu ứng lên tán cây/thân quái.
    var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 6.0, pos, 8)
    var hit: Dictionary = space.intersect_ray(query)
    if hit.is_empty():
        return pos
    return Vector3(pos.x, maxf(pos.y, float(hit.position.y) + 0.03), pos.z)

static func play(parent: Node, id: String, pos: Vector3, yaw: float = 0.0, element: String = "none",
        scale: float = 1.0, zone_lifetime: float = -1.0, target: Vector3 = Vector3.INF) -> Array[Node3D]:
    _load()
    pos = ground_snap(parent, pos)
    # Lớp có "at": "target" (vụ nổ/tia sét của đạn) đặt tại điểm trúng thay vì chân người tung chiêu.
    var hit_pos := ground_snap(parent, target) if target.is_finite() else pos
    var out: Array[Node3D] = []
    var base_color := Elements.color(element) if Elements.valid(element) else Color(0.9, 0.9, 1.0)
    if not _variants.has(id):
        var single := spawn(parent, id, pos, base_color, yaw, scale, zone_lifetime)
        if single != null:
            out.append(single)
        return out
    var v: Dictionary = _variants[id]
    var caster: Node3D = _find_caster(parent, pos)
    for original: Dictionary in v.get("layers", []):
        var layer: Dictionary = original
        var src: String = str(layer.get("fx", ""))
        var is_custom_spirit := src in [
            "spirit:ghost", "spirit:smoke", "spirit:mist", "spirit:venom_burst", "spirit:vine", "spirit:flower",
            "spirit:shield_emblem", "spirit:armor_shatter", "spirit:taunt_mark", "spirit:mount", "spirit:fortress",
            "spirit:spear_fx", "spirit:chain_lightning", "spirit:holy_mace", "spirit:angel_wings", "spirit:holy_pillar",
            "spirit:holy_sun", "spirit:guardian_aura", "spirit:oathbreaker", "spirit:aether_chain", "spirit:earth_clamp",
            "spirit:comet_fall", "spirit:fire_wall", "spirit:fire_volley", "spirit:mage_wisp", "spirit:ice_crystal",
            "spirit:star_fx", "spirit:storm_cloud", "spirit:time_clock", "spirit:gravity_abyss", "spirit:rogue_blades",
            "spirit:ranger_arrow", "spirit:ranger_rain", "spirit:ranger_trap", "spirit:ranger_beast",
            "spirit:barb_axe", "spirit:barb_earth", "spirit:barb_beast"
        ]
        if zone_lifetime > 0.0 and ((is_custom_spirit and not original.has("lifetime")) or (not is_custom_spirit and (src.begins_with("spirit:") or src.begins_with("zone_") or src.begins_with("summon_") or src in ["trap_jaws", "trap_rune"]))):
            layer = original.duplicate()
            layer["lifetime"] = maxf(0.1, zone_lifetime - float(layer.get("delay", 0.0)))
        var color := Color(str(layer["color"])) if layer.has("color") else base_color
        if layer.has("shift"):
            color = color.lerp(Color(str(layer["shift"])), 0.5)
        var offset := _vec(layer.get("offset", [0, 0, 0]))
        var at_mode := str(layer.get("at", ""))
        var base := hit_pos if at_mode == "target" else (caster.global_position if at_mode == "caster" and caster != null else pos)
        var base_yaw := caster.rotation.y if at_mode == "caster" and caster != null else yaw
        var offset_scale := 1.0 if (at_mode == "caster" and is_custom_spirit) else scale
        var at := base + Basis(Vector3.UP, base_yaw) * (offset * offset_scale)
        var layer_yaw := base_yaw + deg_to_rad(float(layer.get("yaw", 0.0)))
        var s := scale * float(layer.get("scale", 1.0))
        var delay := float(layer.get("delay", 0.0))
        if delay > 0.0 and parent.is_inside_tree():
            # Nơi chứa có thể đã bị xoá trước khi hết hẹn giờ (rời hầm ngục, nạp lại game): bỏ qua lớp đó.
            var parent_ref: WeakRef = weakref(parent)
            var caster_ref: WeakRef = weakref(caster) if caster != null else null
            parent.get_tree().create_timer(delay).timeout.connect(func() -> void:
                var holder: Node = parent_ref.get_ref() as Node
                if holder != null and holder.is_inside_tree():
                    var spawn_at := at
                    var spawn_yaw := layer_yaw
                    if at_mode == "caster" and caster_ref != null:
                        var live_caster := caster_ref.get_ref() as Node3D
                        if live_caster != null and is_instance_valid(live_caster) and live_caster.is_inside_tree():
                            spawn_at = live_caster.global_position + Basis(Vector3.UP, live_caster.rotation.y) * (offset * offset_scale)
                            spawn_yaw = live_caster.rotation.y + deg_to_rad(float(layer.get("yaw", 0.0)))
                    _play_layer(holder, layer, spawn_at, spawn_yaw, color, s, scale, hit_pos))
            continue
        var node := _play_layer(parent, layer, at, layer_yaw, color, s, scale, hit_pos)
        if node != null:
            out.append(node)
    return out

static func _find_caster(parent: Node, near: Vector3) -> Node3D:
    if parent == null or not parent.is_inside_tree():
        return null
    var best: Node3D = null
    var best_d := INF
    for p in parent.get_tree().get_nodes_in_group("prototype_players"):
        if p is Node3D and is_instance_valid(p):
            var d: float = (p as Node3D).global_position.distance_squared_to(near)
            if d < best_d:
                best_d = d
                best = p as Node3D
    return best

static func _play_layer(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, root_scale: float = 1.0, hit_pos: Vector3 = Vector3.INF) -> Node3D:
    if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
        return null
    var src := str(layer.get("fx", ""))
    var life := float(layer.get("lifetime", -1.0))
    if src == "spirit:ghost":
        return _spawn_caster_ghost(parent, layer, at, yaw, color, s, life, root_scale)
    if src == "spirit:smoke":
        return _spawn_smoke_cloud(parent, layer, at, yaw, color, s, life)
    if src == "spirit:mist":
        return _spawn_toxic_mist(parent, layer, at, yaw, color, s, life)
    if src == "spirit:venom_burst":
        return _spawn_venom_burst(parent, layer, at, yaw, color, s, life)
    if src == "spirit:vine":
        return _spawn_poison_vine(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:flower":
        return _spawn_plague_flower(parent, layer, at, yaw, color, s, life)
    if src == "spirit:shield_emblem":
        return _spawn_shield_emblem(parent, layer, at, yaw, color, s, life)
    if src == "spirit:armor_shatter":
        return _spawn_armor_shatter(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:taunt_mark":
        return _spawn_taunt_mark(parent, layer, at, yaw, color, s, life)
    if src == "spirit:mount":
        return _spawn_light_mount(parent, layer, at, yaw, color, s, life)
    if src == "spirit:fortress":
        return _spawn_fortress(parent, layer, at, yaw, color, s, life)
    if src == "spirit:spear_fx":
        return _spawn_spear_fx(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:chain_lightning":
        return _spawn_chain_lightning(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:holy_mace":
        return _spawn_holy_mace(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:angel_wings":
        return _spawn_angel_wings(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:holy_pillar":
        return _spawn_holy_pillar(parent, layer, at, yaw, color, s, life)
    if src == "spirit:holy_sun":
        return _spawn_holy_sun(parent, layer, at, yaw, color, s, life)
    if src == "spirit:guardian_aura":
        return _spawn_guardian_aura(parent, layer, at, yaw, color, s, life)
    if src == "spirit:oathbreaker":
        return _spawn_oathbreaker(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:aether_chain":
        return _spawn_aether_chain(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:earth_clamp":
        return _spawn_earth_clamp(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:comet_fall":
        return _spawn_comet_fall(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:fire_wall":
        return _spawn_fire_wall(parent, layer, at, yaw, color, s, life)
    if src == "spirit:fire_volley":
        return _spawn_fire_volley(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:mage_wisp":
        return _spawn_mage_wisp(parent, layer, at, yaw, color, s, life)
    if src == "spirit:ice_crystal":
        return _spawn_ice_crystal(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:star_fx":
        return _spawn_star_fx(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:storm_cloud":
        return _spawn_storm_cloud(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:time_clock":
        return _spawn_time_clock(parent, layer, at, yaw, color, s, life)
    if src == "spirit:gravity_abyss":
        return _spawn_gravity_abyss(parent, layer, at, yaw, color, s, life)
    if src == "spirit:rogue_blades":
        return _spawn_rogue_blades(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:ranger_arrow":
        return _spawn_ranger_arrow(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:ranger_rain":
        return _spawn_ranger_rain(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:ranger_trap":
        return _spawn_ranger_trap(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:ranger_beast":
        return _spawn_ranger_beast(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:barb_axe":
        return _spawn_barb_axe(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:barb_earth":
        return _spawn_barb_earth(parent, layer, at, yaw, color, s, life, hit_pos)
    if src == "spirit:barb_beast":
        return _spawn_barb_beast(parent, layer, at, yaw, color, s, life, hit_pos)
    if src.begins_with("binbun:"):
        var colors: Array = [color, color.darkened(0.25), color.darkened(0.6)]
        return BinbunFX.spawn(parent, src.substr(7), at, colors, s, yaw, maxf(life, 0.0), float(layer.get("speed", 1.0)))
    var orbit_r := float(layer.get("orbit_radius", 0.0))
    var node: SkillFxNode
    if orbit_r > 0.0:
        return _spawn_orbit_layer(parent, layer, src, at, yaw, color, s, life, orbit_r)
    if src.begins_with("spirit:"):
        var spec: Array = SPIRITS.get(src.substr(7), [])
        if spec.is_empty():
            return null
        node = spirit(parent, str(spec[0]), at, color, yaw, s * float(spec[2]), str(spec[1]), life if life > 0.0 else 1.6)
    else:
        node = spawn(parent, src, at, color, yaw, s, life)
    if node != null:
        _apply_layer_mods(node, layer, yaw)
    return node

static func _apply_layer_mods(node: SkillFxNode, layer: Dictionary, yaw: float) -> void:
    if layer.has("spin"):
        node.spin_speed = float(layer["spin"])
    if layer.has("travel"):
        node.travel_speed = float(layer["travel"])
        node.travel_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
    if layer.has("rise"):
        node.rise_speed = float(layer["rise"])
    if layer.has("bob"):
        node.bob_amplitude = float(layer["bob"])
    if layer.has("fade_start"):
        node.fade_start = float(layer["fade_start"])
    if layer.has("grow_time"):
        node.grow_time = float(layer["grow_time"])
    if layer.has("tilt"):
        node.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(layer["tilt"])))
    if layer.has("roll"):
        node.rotate_object_local(Vector3.FORWARD, deg_to_rad(float(layer["roll"])))
    if layer.has("scale_xyz"):
        var sv := _vec(layer["scale_xyz"])
        if sv.length_squared() > 0.001:
            for child in node.get_children():
                if child is Node3D:
                    (child as Node3D).scale *= sv

## Bản sao ảo ảnh của người tung chiêu (thuần hình ảnh, không va chạm, không AI, tự huỷ khi hết hạn).
static func _spawn_caster_ghost(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, root_scale: float) -> SkillFxNode:
    var caster := _find_caster(parent, at)
    if caster == null or not caster.is_inside_tree():
        return null
    var visual_var: Variant = caster.get("visual")
    var source: Node3D = visual_var as Node3D if visual_var is Node3D else caster
    if source == null or not source.is_inside_tree():
        return null
    var ghost_s := float(layer.get("scale", 1.0))
    var holder := _FxController.new()
    holder.lifetime = life if life >= 0.0 else 1.2
    holder.grow_time = float(layer.get("grow_time", 0.08))
    holder.start_scale = ghost_s * 0.92
    holder.end_scale = ghost_s
    holder.fade_start = float(layer.get("fade_start", 0.55))
    holder.fade_time = 0.35
    holder.tint = color.lightened(0.25)
    holder.ghost_alpha = float(layer.get("alpha", 0.7))
    var base_mat := StandardMaterial3D.new()
    base_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    base_mat.albedo_color = Color(color.darkened(0.28), holder.ghost_alpha)
    var rim_mat := ShaderMaterial.new()
    rim_mat.shader = SPIRIT_SHADER
    rim_mat.set_shader_parameter("intensity", 2.4)
    rim_mat.set_shader_parameter("body_alpha", 0.24)
    rim_mat.set_shader_parameter("rim_power", 1.7)
    base_mat.next_pass = rim_mat
    holder.ghost_mats.append(base_mat)
    var inv_caster := caster.global_transform.affine_inverse()
    var mesh_count := 0
    for node in source.find_children("*", "MeshInstance3D", true, false):
        var src_mesh := node as MeshInstance3D
        if not src_mesh.is_visible_in_tree() or src_mesh.mesh == null:
            continue
        var copy := MeshInstance3D.new()
        var skin_ref := src_mesh.get_skin_reference()
        var can_bake := src_mesh.skin != null and skin_ref != null and skin_ref.get_skeleton().is_valid() and DisplayServer.get_name() != "headless"
        var baked: Mesh = src_mesh.bake_mesh_from_current_skeleton_pose() if can_bake else src_mesh.mesh
        copy.mesh = baked if baked != null else src_mesh.mesh
        copy.material_override = base_mat
        copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        copy.transform = inv_caster * src_mesh.global_transform
        holder.add_child(copy)
        mesh_count += 1
    if mesh_count == 0:
        holder.queue_free()
        return null
    parent.add_child(holder)
    holder.global_position = at
    holder.rotation.y = yaw
    if bool(layer.get("follow", false)):
        holder.follow_ref = weakref(caster)
        holder.follow_offset = _vec(layer.get("offset", [0, 0, 0]))
        holder._base_yaw = deg_to_rad(float(layer.get("yaw", 0.0)))
        holder.follow_lerp = float(layer.get("follow_lerp", 10.0))
    _apply_layer_mods(holder, layer, yaw)
    return holder

## Lớp xoay quanh người chơi/tâm (dao bóng, cáo linh hồn...), có thể lao vào kẻ địch gần nhất sau dart_delay.
static func _spawn_orbit_layer(parent: Node, layer: Dictionary, src: String, at: Vector3, yaw: float, color: Color, s: float, life: float, orbit_r: float) -> SkillFxNode:
    var ctrl := _FxController.new()
    ctrl.lifetime = life if life >= 0.0 else 2.2
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.85))
    ctrl.fade_time = 0.25
    ctrl.orbit_radius = orbit_r
    ctrl.orbit_speed = float(layer.get("orbit_speed", 4.5))
    ctrl.orbit_angle = deg_to_rad(float(layer.get("orbit_angle", 0.0)))
    ctrl.orbit_height = float(layer.get("orbit_height", 1.15))
    ctrl.orbit_center = at
    ctrl.orbit_face_tangent = bool(layer.get("orbit_tangent", true))
    ctrl.orbit_flip = bool(layer.get("orbit_flip", false))
    ctrl.dart_delay = float(layer.get("dart_delay", -1.0))
    ctrl.dart_speed = float(layer.get("dart_speed", 20.0))
    ctrl.dart_color = color
    ctrl.dart_impact = str(layer.get("dart_impact", ""))
    ctrl.dart_impact_scale = float(layer.get("dart_impact_scale", 0.55))
    ctrl.dart_index = int(layer.get("dart_index", 0))
    ctrl._base_yaw = yaw
    var pounce_from_caster := bool(layer.get("pounce_from_caster", false))
    if bool(layer.get("follow", false)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.orbit_center = caster.global_position
    if pounce_from_caster:
        var pounce_caster := _find_caster(parent, at)
        var cyaw := pounce_caster.rotation.y if pounce_caster != null else yaw
        var fwd := Basis(Vector3.UP, cyaw) * Vector3.FORWARD
        var lead := float(layer.get("pounce_lead", 0.75))
        var start_y := float(layer.get("pounce_start_y", 0.45))
        ctrl.orbit_angle = -cyaw if ctrl.orbit_speed < 0.0 else PI - cyaw
        ctrl.pounce_duration = float(layer.get("pounce_duration", 0.42))
        ctrl.pounce_start = (pounce_caster.global_position + fwd * lead + Vector3(0.0, start_y, 0.0)) if pounce_caster != null else (ctrl.orbit_center - fwd * 3.2 + Vector3(0.0, start_y, 0.0))
        ctrl.pounce_end = ctrl.orbit_center + Vector3(cos(ctrl.orbit_angle) * orbit_r, ctrl.orbit_height, sin(ctrl.orbit_angle) * orbit_r)
        var pdist := maxf(1.5, ctrl.pounce_start.distance_to(ctrl.pounce_end))
        ctrl.pounce_ctrl = ctrl.pounce_start + fwd * (pdist * 0.62) + Vector3(0.0, float(layer.get("pounce_height", 0.85)), 0.0)
    parent.add_child(ctrl)
    if pounce_from_caster:
        ctrl.global_position = ctrl.pounce_start
        var init_dir := ctrl.pounce_ctrl - ctrl.pounce_start
        if init_dir.length_squared() > 0.0001:
            ctrl.look_at(ctrl.global_position + Vector3(init_dir.x, 0.0, init_dir.z).normalized(), Vector3.UP)
    else:
        ctrl.global_position = ctrl.orbit_center + Vector3(cos(ctrl.orbit_angle) * orbit_r, ctrl.orbit_height, sin(ctrl.orbit_angle) * orbit_r)
    var inner: SkillFxNode = null
    if src.begins_with("spirit:"):
        var spec: Array = SPIRITS.get(src.substr(7), [])
        if not spec.is_empty():
            inner = spirit(ctrl, str(spec[0]), ctrl.global_position, color, 0.0, s * float(spec[2]), str(spec[1]), 0.0)
    else:
        inner = spawn(ctrl, src, ctrl.global_position, color, 0.0, s, 0.0)
    if inner == null:
        ctrl.queue_free()
        return null
    inner.position = Vector3.ZERO
    inner.rotation = Vector3.ZERO
    var already_flipped := false
    if src.begins_with("spirit:"):
        var spec_chk: Array = SPIRITS.get(src.substr(7), [])
        if not spec_chk.is_empty() and str(spec_chk[0]).contains("quaternius/animals"):
            already_flipped = true
    if bool(layer.get("model_flip", false)) and not already_flipped:
        inner.rotation.y = PI
    if layer.has("tilt"):
        inner.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(layer["tilt"])))
    if layer.has("roll"):
        inner.rotate_object_local(Vector3.FORWARD, deg_to_rad(float(layer["roll"])))
    if layer.has("spin"):
        inner.spin_speed = float(layer["spin"])
    return ctrl

static func _vec(a: Variant) -> Vector3:
    if a is Array and (a as Array).size() >= 3:
        return Vector3(float(a[0]), float(a[1]), float(a[2]))
    return Vector3.ZERO

## Khói dày cuộn thấp dùng texture kenney_smoke (Màn Khói Đen, khói nổ vừa của Đoá Hoa).
class _SmokeCloudFx extends SkillFxNode:
    var puffs: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var fade_from := lifetime * fade_start if lifetime > 0.0 else 9999.0
        for p: Dictionary in puffs:
            var node: Node3D = p["node"]
            var mat: StandardMaterial3D = p["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var local_t := t - float(p["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            var dur := maxf(0.15, lifetime - float(p["delay"]))
            var u := clampf(local_t / dur, 0.0, 1.0)
            var spread_u := 1.0 - pow(1.0 - minf(1.0, local_t / minf(0.85, dur * 0.65)), 2.5)
            var r := lerpf(float(p["r0"]), float(p["r1"]), spread_u)
            var ang := float(p["angle"]) + float(p["swirl"]) * local_t
            var y := lerpf(float(p["y0"]), float(p["y1"]), spread_u) + sin(local_t * 2.1 + float(p["phase"])) * 0.08
            node.position = Vector3(cos(ang) * r, y, sin(ang) * r)
            var sc := lerpf(float(p["s0"]), float(p["s1"]), minf(1.0, spread_u * 0.7 + u * 0.3))
            node.scale = Vector3.ONE * sc
            if bool(p["flat"]):
                node.rotation.y = float(p["rot0"]) + float(p["spin"]) * local_t
            var fade_in := clampf(local_t / maxf(float(p["fade_in"]), 0.01), 0.0, 1.0)
            var fade_out := 1.0
            if lifetime > 0.0 and t > fade_from:
                fade_out = 1.0 - clampf((t - fade_from) / maxf(lifetime - fade_from, 0.01), 0.0, 1.0)
            elif _dismiss_at >= 0.0:
                fade_out = 1.0 - clampf((t - _dismiss_at) / maxf(fade_time, 0.01), 0.0, 1.0)
            mat.albedo_color.a = float(p["alpha"]) * fade_in * fade_out
        super._process(delta)

## Sương độc mỏng trôi lững lờ sát đất + hạt bào tử/phấn độc lơ lửng (Sương Độc, phấn hoa Đoá Hoa).
class _ToxicMistFx extends SkillFxNode:
    var wisps: Array[Dictionary] = []
    var spores: Array[Dictionary] = []
    var burst_spores := false

    func _process(delta: float) -> void:
        var t := _t + delta
        var fade_from := lifetime * fade_start if lifetime > 0.0 else 9999.0
        var global_out := 1.0
        if lifetime > 0.0 and t > fade_from:
            global_out = 1.0 - clampf((t - fade_from) / maxf(lifetime - fade_from, 0.01), 0.0, 1.0)
        elif _dismiss_at >= 0.0:
            global_out = 1.0 - clampf((t - _dismiss_at) / maxf(fade_time, 0.01), 0.0, 1.0)
        for w: Dictionary in wisps:
            var node: Node3D = w["node"]
            var mat: StandardMaterial3D = w["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var local_t := t - float(w["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            var spread_u := 1.0 - pow(1.0 - minf(1.0, local_t / 1.15), 2.0)
            var r := lerpf(float(w["r0"]), float(w["r1"]), spread_u)
            var ang := float(w["angle"]) + float(w["drift_ang"]) * local_t
            var drift: Vector3 = w["drift"]
            node.position = Vector3(cos(ang) * r, float(w["y"]), sin(ang) * r) + drift * local_t
            node.scale = Vector3.ONE * lerpf(float(w["s0"]), float(w["s1"]), spread_u)
            if bool(w["flat"]):
                node.rotation.y = float(w["rot0"]) + float(w["spin"]) * local_t
            var fade_in := clampf(local_t / maxf(float(w["fade_in"]), 0.01), 0.0, 1.0)
            var breath := 0.85 + 0.15 * sin(local_t * 1.6 + float(w["phase"]))
            mat.albedo_color.a = float(w["alpha"]) * fade_in * global_out * breath
        for sp: Dictionary in spores:
            var node: Node3D = sp["node"]
            var mat: StandardMaterial3D = sp["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var local_t := t - float(sp["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            if burst_spores:
                var vel: Vector3 = sp["vel"]
                vel *= exp(-2.3 * delta)
                vel.y -= 0.45 * delta
                sp["vel"] = vel
                node.position += vel * delta
                if node.position.y < 0.08:
                    node.position.y = 0.08
                var fade_in := clampf(local_t / 0.08, 0.0, 1.0)
                mat.albedo_color.a = float(sp["alpha"]) * fade_in * global_out
            else:
                var base_p: Vector3 = sp["base"]
                var drift: Vector3 = sp["drift"]
                var phase := float(sp["phase"])
                var bob := sin(local_t * float(sp["bob_freq"]) + phase) * 0.22
                var sway_x := cos(local_t * 1.1 + phase) * 0.25
                var sway_z := sin(local_t * 0.9 + phase * 1.3) * 0.25
                node.position = base_p + drift * local_t + Vector3(sway_x, bob, sway_z)
                var fade_in := clampf(local_t / 0.35, 0.0, 1.0)
                var twinkle := 0.65 + 0.35 * sin(local_t * 3.4 + phase)
                mat.albedo_color.a = float(sp["alpha"]) * fade_in * global_out * twinkle
        super._process(delta)

## Vụ nổ độc: giọt/bọt nọc văng theo cung parabol, bong bóng phồng vỡ, vũng độc loang trên đất (Kích Nổ Nọc).
class _VenomBurstFx extends SkillFxNode:
    var puddles: Array[Dictionary] = []
    var droplets: Array[Dictionary] = []
    var bubbles: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var fade_from := lifetime * fade_start if lifetime > 0.0 else 9999.0
        var global_out := 1.0
        if lifetime > 0.0 and t > fade_from:
            global_out = 1.0 - clampf((t - fade_from) / maxf(lifetime - fade_from, 0.01), 0.0, 1.0)
        for pd: Dictionary in puddles:
            var node: Node3D = pd["node"]
            var mat: StandardMaterial3D = pd["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var local_t := t - float(pd["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            var grow := 1.0 - pow(1.0 - clampf(local_t / 0.22, 0.0, 1.0), 3.0)
            var sv: Vector3 = pd["scale_xyz"]
            node.scale = sv * lerpf(0.25, 1.0, grow)
            mat.albedo_color.a = float(pd["alpha"]) * global_out
        for d: Dictionary in droplets:
            var node: Node3D = d["node"]
            var mat: StandardMaterial3D = d["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            if not bool(d["landed"]):
                var vel: Vector3 = d["vel"]
                vel.y -= 14.5 * delta
                d["vel"] = vel
                node.position += vel * delta
                if node.position.y <= 0.06:
                    node.position.y = 0.06
                    d["landed"] = true
                    node.rotation = Vector3.ZERO
                    var r := float(d["size"])
                    node.scale = Vector3(r * 2.1, r * 0.28, r * 2.1)
                elif vel.length_squared() > 0.05:
                    var dir := vel.normalized()
                    if absf(dir.dot(Vector3.UP)) < 0.98:
                        node.look_at(node.global_position + dir, Vector3.UP)
            mat.albedo_color.a = float(d["alpha"]) * global_out
        for b: Dictionary in bubbles:
            var node: Node3D = b["node"]
            var ring: Node3D = b["ring"]
            var mat: StandardMaterial3D = b["mat"]
            var rmat: StandardMaterial3D = b["ring_mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var local_t := t - float(b["delay"])
            var pop_t := float(b["pop_t"])
            if local_t < 0.0:
                node.visible = false
                if is_instance_valid(ring):
                    ring.visible = false
                continue
            if local_t < pop_t:
                node.visible = true
                if is_instance_valid(ring):
                    ring.visible = false
                var u := clampf(local_t / maxf(pop_t, 0.05), 0.0, 1.0)
                var base_p: Vector3 = b["base"]
                node.position = base_p + Vector3(0.0, float(b["rise"]) * u, 0.0)
                var sc := float(b["size"]) * lerpf(0.22, 1.35, 1.0 - pow(1.0 - u, 2.0))
                node.scale = Vector3.ONE * sc
                mat.albedo_color.a = float(b["alpha"]) * (0.85 + 0.15 * u)
            else:
                node.visible = false
                var after := local_t - pop_t
                if is_instance_valid(ring) and rmat != null and after < 0.24:
                    ring.visible = true
                    ring.position = node.position
                    var pu := clampf(after / 0.24, 0.0, 1.0)
                    ring.scale = Vector3.ONE * float(b["size"]) * lerpf(1.1, 2.9, pu)
                    rmat.albedo_color.a = 0.85 * (1.0 - pu)
                elif is_instance_valid(ring):
                    ring.visible = false
        super._process(delta)

## Dây leo độc phóng đường cong từ tay nhân vật tới địch phía trước, có gai/lá, quấn quanh mục tiêu (Dây Leo Độc).
class _PoisonVineFx extends SkillFxNode:
    var whip_parts: Array[Dictionary] = []
    var coil_parts: Array[Dictionary] = []
    var whip_mats: Array[StandardMaterial3D] = []
    var coil_mats: Array[StandardMaterial3D] = []
    var shoot_time := 0.28
    var coil_start := 0.22
    var coil_grow := 0.34
    var whip_fade_start := 0.65

    func _process(delta: float) -> void:
        var t := _t + delta
        var shoot_u := clampf(t / maxf(shoot_time, 0.05), 0.0, 1.0)
        for p: Dictionary in whip_parts:
            var node: Node3D = p["node"]
            if not is_instance_valid(node):
                continue
            var seg_u := float(p["u"])
            if shoot_u < seg_u:
                node.visible = false
            else:
                node.visible = true
                var pop := clampf((shoot_u - seg_u) / 0.14, 0.0, 1.0)
                var eased := 1.0 - pow(1.0 - pop, 3.0)
                var target_s: Vector3 = p["scale"]
                node.scale = target_s * lerpf(0.15, 1.0, eased)
        var whip_a := 1.0
        if t > whip_fade_start:
            whip_a = 1.0 - clampf((t - whip_fade_start) / maxf(lifetime - whip_fade_start, 0.15), 0.0, 1.0)
        for m in whip_mats:
            if m != null:
                m.albedo_color.a = whip_a
        var coil_u := clampf((t - coil_start) / maxf(coil_grow, 0.05), 0.0, 1.0)
        var squeeze := 1.0 - 0.1 * sin(clampf((t - coil_start - coil_grow) * 5.0, 0.0, PI))
        for cp: Dictionary in coil_parts:
            var node: Node3D = cp["node"]
            if not is_instance_valid(node):
                continue
            var seg_u := float(cp["u"])
            if coil_u <= seg_u:
                node.visible = false
            else:
                node.visible = true
                var pop := clampf((coil_u - seg_u) / 0.16, 0.0, 1.0)
                var eased := 1.0 - pow(1.0 - pop, 3.0)
                var target_s: Vector3 = cp["scale"]
                node.scale = target_s * lerpf(0.1, 1.0, eased) * squeeze
        var coil_a := 1.0
        var fade_from := lifetime * fade_start if lifetime > 0.0 else 9999.0
        if lifetime > 0.0 and t > fade_from:
            coil_a = 1.0 - clampf((t - fade_from) / maxf(lifetime - fade_from, 0.01), 0.0, 1.0)
        for m in coil_mats:
            if m != null:
                m.albedo_color.a = coil_a
        super._process(delta)

## Đoá hoa dịch bệnh 3D: chế độ "bloom" (cánh hoa xoè nở dần từ đất, không khói) và "burst" (cánh hoa văng tung toé).
class _PlagueFlowerFx extends SkillFxNode:
    var mode := "bloom"
    var hinges: Array[Dictionary] = []
    var core_node: Node3D = null
    var core_base_scale := 1.0
    var bloom_time := 0.42
    var flying_petals: Array[Dictionary] = []
    var fade_mats: Array[StandardMaterial3D] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        if mode == "bloom":
            var u := clampf(t / maxf(bloom_time, 0.05), 0.0, 1.0)
            var eased := 1.0 - pow(1.0 - u, 2.5)
            for h: Dictionary in hinges:
                var node: Node3D = h["node"]
                if not is_instance_valid(node):
                    continue
                var deg := lerpf(float(h["closed_deg"]), float(h["open_deg"]), eased)
                node.rotation.x = deg_to_rad(deg)
            if core_node != null and is_instance_valid(core_node):
                var pulse := 1.0 + 0.14 * sin(t * 14.0)
                core_node.scale = Vector3.ONE * core_base_scale * lerpf(0.35, 1.25, eased) * pulse
            var alpha := 1.0
            if lifetime > 0.0 and t > lifetime * fade_start:
                alpha = 1.0 - clampf((t - lifetime * fade_start) / maxf(lifetime * (1.0 - fade_start), 0.01), 0.0, 1.0)
            for m in fade_mats:
                if m != null:
                    m.albedo_color.a = alpha
        else:
            var fade_from := lifetime * fade_start if lifetime > 0.0 else 9999.0
            var alpha := 1.0
            if lifetime > 0.0 and t > fade_from:
                alpha = 1.0 - clampf((t - fade_from) / maxf(lifetime - fade_from, 0.01), 0.0, 1.0)
            for fp: Dictionary in flying_petals:
                var node: Node3D = fp["node"]
                if not is_instance_valid(node):
                    continue
                var vel: Vector3 = fp["vel"]
                vel *= exp(-1.15 * delta)
                vel.y -= 6.8 * delta
                fp["vel"] = vel
                node.position += vel * delta
                if node.position.y < 0.06:
                    node.position.y = 0.06
                    vel.x *= 0.65
                    vel.z *= 0.65
                    vel.y = 0.0
                    fp["vel"] = vel
                else:
                    var spin: Vector3 = fp["spin"]
                    node.rotation += spin * delta
            for m in fade_mats:
                if m != null:
                    m.albedo_color.a = alpha
        super._process(delta)

static func _make_sprite_mat(texture: Texture2D, color: Color, additive: bool, billboard: bool) -> StandardMaterial3D:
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
        m.billboard_keep_scale = true
    return m

static func _spawn_smoke_cloud(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _SmokeCloudFx.new()
    ctrl.lifetime = life if life > 0.0 else 3.8
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    ctrl.fade_time = 0.45
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var group := str(layer.get("group", "black_smoke"))
    var count := maxi(4, int(layer.get("count", 18)))
    var puff_size := float(layer.get("puff_size", 1.9)) * s
    var r_start := float(layer.get("radius_start", 0.35)) * s
    var r_end := float(layer.get("radius_end", 2.8)) * s
    var h_min := float(layer.get("height_min", 0.22))
    var h_max := float(layer.get("height_max", 1.0))
    var base_alpha := float(layer.get("alpha", 0.85))
    var swirl := float(layer.get("swirl", 0.35))
    var fade_in := float(layer.get("fade_in", 0.16))
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.darkened(0.25)
    var max_idx := int(KenneyFX.SMOKE_COUNT.get(group, 1))
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(at.round()) + group + str(count))) ^ int(Time.get_ticks_usec() & 0xFFFF)
    for i in count:
        var tex := KenneyFX.smoke_tex(group, rng.randi() % max_idx)
        if tex == null:
            continue
        var is_flat := (i % 3 == 0)
        var mi := MeshInstance3D.new()
        var sz := puff_size * rng.randf_range(0.75, 1.28)
        if is_flat:
            var pm := PlaneMesh.new()
            pm.size = Vector2(sz * 1.25, sz * 1.25)
            mi.mesh = pm
        else:
            var qm := QuadMesh.new()
            qm.size = Vector2(sz, sz)
            mi.mesh = qm
        var c := color.lerp(color2, rng.randf())
        var a := base_alpha * rng.randf_range(0.78, 1.0)
        var mat := _make_sprite_mat(tex, Color(c, 0.0), false, not is_flat)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        var ang := (TAU * float(i) / float(count)) + rng.randf_range(-0.35, 0.35)
        var radial_frac := rng.randf_range(0.08, 1.0)
        var r0 := r_start * radial_frac
        var r1 := lerpf(r_start * 0.4, r_end, pow(radial_frac, 0.72))
        var y0 := (0.08 + float(i % 5) * 0.03) if is_flat else rng.randf_range(h_min, (h_min + h_max) * 0.65)
        var y1 := y0 + (0.06 if is_flat else rng.randf_range(0.08, maxf(0.12, h_max - y0)))
        ctrl.puffs.append({
            "node": mi, "mat": mat, "alpha": a, "angle": ang,
            "r0": r0, "r1": r1, "y0": y0, "y1": y1,
            "s0": rng.randf_range(0.42, 0.68), "s1": rng.randf_range(1.05, 1.42),
            "delay": rng.randf_range(0.0, 0.22), "fade_in": fade_in,
            "swirl": swirl * rng.randf_range(0.55, 1.35) * (1.0 if i % 2 == 0 else -0.8),
            "rot0": rng.randf_range(0.0, TAU), "spin": rng.randf_range(-0.55, 0.55),
            "phase": rng.randf_range(0.0, TAU), "flat": is_flat,
        })
    return ctrl

static func _spawn_toxic_mist(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _ToxicMistFx.new()
    ctrl.lifetime = life if life > 0.0 else 5.5
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    ctrl.fade_time = 0.6
    ctrl.burst_spores = bool(layer.get("burst_spores", false))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var mist_count := int(layer.get("mist_count", 18))
    var mist_size := float(layer.get("mist_size", 2.6)) * s
    var mist_alpha := float(layer.get("mist_alpha", 0.26))
    var r_start := float(layer.get("radius_start", 0.8)) * s
    var r_end := float(layer.get("radius_end", 3.6)) * s
    var drift_speed := float(layer.get("drift_speed", 0.35))
    var spore_count := int(layer.get("spore_count", 32))
    var spore_size := float(layer.get("spore_size", 0.16)) * maxf(0.8, minf(s, 1.35))
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.lightened(0.35)
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(at.round()) + "mist" + str(mist_count))) ^ int(Time.get_ticks_usec() & 0xFFFF)
    var drift_base := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * drift_speed
    var max_puff := int(KenneyFX.SMOKE_COUNT.get("white_puff", 1))
    for i in mist_count:
        var tex := KenneyFX.smoke_tex("white_puff", rng.randi() % max_puff)
        if tex == null:
            continue
        var is_flat := (i % 4 != 0)
        var mi := MeshInstance3D.new()
        var sz := mist_size * rng.randf_range(0.78, 1.32)
        if is_flat:
            var pm := PlaneMesh.new()
            pm.size = Vector2(sz, sz)
            mi.mesh = pm
        else:
            var qm := QuadMesh.new()
            qm.size = Vector2(sz * 0.72, sz * 0.42)
            mi.mesh = qm
        var c := color.lerp(color2, rng.randf() * 0.55)
        var mat := _make_sprite_mat(tex, Color(c, 0.0), false, not is_flat)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        var ang := (TAU * float(i) / float(maxi(mist_count, 1))) + rng.randf_range(-0.4, 0.4)
        var frac := rng.randf_range(0.1, 1.0)
        ctrl.wisps.append({
            "node": mi, "mat": mat, "alpha": mist_alpha * rng.randf_range(0.7, 1.05),
            "angle": ang, "r0": r_start * frac, "r1": r_end * pow(frac, 0.78),
            "y": (0.06 + float(i % 6) * 0.045) if is_flat else rng.randf_range(0.22, 0.48),
            "s0": rng.randf_range(0.55, 0.8), "s1": rng.randf_range(1.15, 1.55),
            "delay": rng.randf_range(0.0, 0.22), "fade_in": rng.randf_range(0.22, 0.42),
            "drift_ang": rng.randf_range(-0.18, 0.18), "drift": drift_base * rng.randf_range(0.3, 1.0),
            "rot0": rng.randf_range(0.0, TAU), "spin": rng.randf_range(-0.22, 0.22),
            "phase": rng.randf_range(0.0, TAU), "flat": is_flat,
        })
    var spore_tex := KenneyFX.tex("spark_01")
    if spore_tex == null:
        spore_tex = KenneyFX.tex("circle_05")
    for i in spore_count:
        var mi := MeshInstance3D.new()
        var qm := QuadMesh.new()
        var sz := spore_size * rng.randf_range(0.75, 1.55)
        qm.size = Vector2(sz, sz)
        mi.mesh = qm
        var c := color2.lerp(Color(0.95, 1.0, 0.65), rng.randf() * 0.45)
        var mat := _make_sprite_mat(spore_tex, Color(c, 0.0), false, true)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        if ctrl.burst_spores:
            var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.25, 1.15), rng.randf_range(-1.0, 1.0)).normalized()
            var spd := rng.randf_range(2.6, 6.8) * maxf(0.75, minf(s, 1.4))
            mi.position = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.35, 0.9), rng.randf_range(-0.35, 0.35))
            ctrl.spores.append({
                "node": mi, "mat": mat, "alpha": rng.randf_range(0.85, 1.0),
                "delay": rng.randf_range(0.0, 0.08), "vel": dir * spd,
            })
        else:
            var ang := rng.randf_range(0.0, TAU)
            var rr := rng.randf_range(0.2, r_end * 0.98)
            var base_p := Vector3(cos(ang) * rr, rng.randf_range(0.25, 1.65), sin(ang) * rr)
            mi.position = base_p
            ctrl.spores.append({
                "node": mi, "mat": mat, "alpha": rng.randf_range(0.8, 1.0),
                "delay": rng.randf_range(0.0, 0.28), "base": base_p,
                "drift": drift_base * rng.randf_range(0.2, 0.8) + Vector3(0.0, rng.randf_range(0.03, 0.1), 0.0),
                "phase": rng.randf_range(0.0, TAU), "bob_freq": rng.randf_range(1.4, 2.8),
            })
    return ctrl

static func _spawn_venom_burst(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _VenomBurstFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.85
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.65))
    ctrl.fade_time = 0.35
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.lightened(0.35)
    var puddle_col := Color(str(layer["puddle_color"])) if layer.has("puddle_color") else color.darkened(0.42)
    var puddle_count := int(layer.get("puddle_count", 9))
    var droplet_count := int(layer.get("droplet_count", 34))
    var bubble_count := int(layer.get("bubble_count", 16))
    var spread := float(layer.get("spread", 3.0)) * s
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(at.round()) + "venom")) ^ int(Time.get_ticks_usec() & 0xFFFF)
    var max_puff := int(KenneyFX.SMOKE_COUNT.get("white_puff", 1))
    # 1. Vũng độc loang không đều trên đất (KHÔNG tạo vòng tròn hình học).
    for i in puddle_count:
        var tex := KenneyFX.smoke_tex("white_puff", rng.randi() % max_puff)
        if tex == null:
            continue
        var mi := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        var sz := (2.6 if i == 0 else rng.randf_range(1.2, 2.25)) * s
        pm.size = Vector2(sz, sz)
        mi.mesh = pm
        var c := puddle_col.lerp(color, rng.randf() * 0.48)
        var mat := _make_sprite_mat(tex, Color(c, 0.92), false, false)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        var rr := 0.0 if i == 0 else rng.randf_range(0.5, spread * 0.88)
        var ang := rng.randf_range(0.0, TAU)
        mi.position = Vector3(cos(ang) * rr, 0.05 + float(i) * 0.005, sin(ang) * rr)
        mi.rotation.y = rng.randf_range(0.0, TAU)
        ctrl.puddles.append({
            "node": mi, "mat": mat, "alpha": rng.randf_range(0.84, 0.96),
            "delay": 0.0 if i < 2 else rng.randf_range(0.03, 0.18),
            "scale_xyz": Vector3(rng.randf_range(0.75, 1.4), 1.0, rng.randf_range(0.7, 1.35)),
        })
    # 2. Giọt/bọt nọc xanh văng ra theo cung parabol.
    var drop_mesh := SphereMesh.new()
    drop_mesh.radius = 0.15
    drop_mesh.height = 0.30
    drop_mesh.radial_segments = 8
    drop_mesh.rings = 5
    for i in droplet_count:
        var mi := MeshInstance3D.new()
        mi.mesh = drop_mesh
        var c := color.lerp(color2, rng.randf())
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(c, 0.95)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        var sz := rng.randf_range(0.65, 1.45) * maxf(0.8, minf(s, 1.35))
        mi.scale = Vector3(sz * 0.72, sz * 0.72, sz * 1.9)
        mi.position = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.35, 0.85), rng.randf_range(-0.3, 0.3))
        var ang := rng.randf_range(0.0, TAU)
        var vh := rng.randf_range(2.2, 6.4) * maxf(0.85, minf(s, 1.35))
        var vy := rng.randf_range(3.6, 7.6)
        ctrl.droplets.append({
            "node": mi, "mat": mat, "alpha": 0.95, "size": sz,
            "vel": Vector3(cos(ang) * vh, vy, sin(ang) * vh), "landed": false,
        })
    # 3. Bong bóng độc phồng lên rồi vỡ tan.
    var bub_mesh := SphereMesh.new()
    bub_mesh.radius = 0.29
    bub_mesh.height = 0.58
    bub_mesh.radial_segments = 10
    bub_mesh.rings = 6
    var ring_tex := KenneyFX.tex("circle_01")
    for i in bubble_count:
        var mi := MeshInstance3D.new()
        mi.mesh = bub_mesh
        var c := color2.lerp(Color(0.88, 1.0, 0.55), rng.randf() * 0.5)
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(c, 0.82)
        mi.material_override = mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mi)
        var ring_mi := MeshInstance3D.new()
        var rq := QuadMesh.new()
        rq.size = Vector2(0.55, 0.55)
        ring_mi.mesh = rq
        var rmat := _make_sprite_mat(ring_tex, Color(color2, 0.0), false, true)
        ring_mi.material_override = rmat
        ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ring_mi.visible = false
        ctrl.add_child(ring_mi)
        var ang := rng.randf_range(0.0, TAU)
        var rr := rng.randf_range(0.15, spread * 0.72)
        var base_p := Vector3(cos(ang) * rr, rng.randf_range(0.12, 0.32), sin(ang) * rr)
        mi.position = base_p
        ctrl.bubbles.append({
            "node": mi, "ring": ring_mi, "mat": mat, "ring_mat": rmat,
            "base": base_p, "size": rng.randf_range(0.75, 1.45) * maxf(0.8, minf(s, 1.3)),
            "rise": rng.randf_range(0.35, 1.05), "alpha": 0.82,
            "delay": rng.randf_range(0.02, 0.35), "pop_t": rng.randf_range(0.24, 0.78),
        })
    return ctrl

static func _build_leaf_mesh(length: float, width: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var p0 := Vector3(0.0, 0.0, 0.0)
    var p1 := Vector3(-width * 0.5, 0.04, -length * 0.42)
    var p2 := Vector3(width * 0.5, 0.04, -length * 0.42)
    var p3 := Vector3(0.0, -0.02, -length)
    for v: Vector3 in [p0, p1, p3, p0, p3, p2]:
        st.add_vertex(v)
    st.generate_normals()
    return st.commit()

static func _add_vine_segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
    var seg := b - a
    var seg_len := seg.length()
    if seg_len < 0.005:
        return null
    var cm := CylinderMesh.new()
    cm.top_radius = radius * 0.92
    cm.bottom_radius = radius
    cm.height = seg_len * 1.12
    cm.radial_segments = 6
    var mi := MeshInstance3D.new()
    mi.mesh = cm
    mi.material_override = mat
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mi)
    mi.position = (a + b) * 0.5
    var up_dir := seg / seg_len
    var ref := Vector3.UP if absf(up_dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
    var x_axis := ref.cross(up_dir).normalized()
    var z_axis := x_axis.cross(up_dir).normalized()
    mi.basis = Basis(x_axis, up_dir, z_axis)
    return mi

static func _spawn_poison_vine(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _PoisonVineFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.4
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    ctrl.shoot_time = float(layer.get("shoot_time", 0.28))
    ctrl.coil_start = float(layer.get("coil_start", 0.22))
    ctrl.coil_grow = float(layer.get("coil_grow", 0.34))
    ctrl.whip_fade_start = float(layer.get("whip_fade_start", 0.68))
    var caster := _find_caster(parent, at)
    var base_origin := caster.global_position if caster != null else at
    var base_yaw := caster.rotation.y if caster != null else yaw
    var basis_yaw := Basis(Vector3.UP, base_yaw)
    var fwd := basis_yaw * Vector3.FORWARD
    var right := basis_yaw * Vector3.RIGHT
    var start_world := base_origin + basis_yaw * Vector3(0.28, 1.12, -0.35)
    # Tìm kẻ địch phía trước (trong tầm ~5.5 m) để dây leo phóng thẳng tới và quấn quanh địch.
    var target_world := base_origin + fwd * 3.8
    if hit_pos.is_finite() and hit_pos.distance_to(base_origin) >= 1.5:
        target_world = hit_pos
    if parent.is_inside_tree():
        var best_d := 5.6
        for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
            if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                var to_e := (e as Node3D).global_position - base_origin
                var dist := to_e.length()
                if dist > 0.8 and dist < best_d and to_e.normalized().dot(fwd) > 0.55:
                    best_d = dist
                    target_world = (e as Node3D).global_position
    var end_world := target_world + Vector3(0.0, 0.95, 0.0)
    parent.add_child(ctrl)
    ctrl.global_position = base_origin
    ctrl.rotation = Vector3.ZERO
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.lightened(0.35)
    var thorn_col := Color(str(layer["thorn_color"])) if layer.has("thorn_color") else Color("#8A2BE2")
    var mat_main := StandardMaterial3D.new()
    mat_main.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_main.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_main.albedo_color = color.lightened(0.08)
    var mat_sub := StandardMaterial3D.new()
    mat_sub.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_sub.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_sub.albedo_color = Color(color2.r * 1.35, color2.g * 1.35, color2.b * 1.35, 1.0)
    var mat_thorn := StandardMaterial3D.new()
    mat_thorn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_thorn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_thorn.albedo_color = Color(thorn_col.r * 1.3, thorn_col.g * 1.3, thorn_col.b * 1.3, 1.0)
    var mat_coil_main := mat_main.duplicate() as StandardMaterial3D
    var mat_coil_sub := mat_sub.duplicate() as StandardMaterial3D
    var mat_coil_thorn := mat_thorn.duplicate() as StandardMaterial3D
    ctrl.whip_mats = [mat_main, mat_sub, mat_thorn]
    ctrl.coil_mats = [mat_coil_main, mat_coil_sub, mat_coil_thorn]
    var p0 := start_world - base_origin
    var p3 := end_world - base_origin
    var p1 := p0.lerp(p3, 0.34) + right * 1.45 + Vector3(0.0, 0.72, 0.0)
    var p2 := p0.lerp(p3, 0.68) - right * 1.15 + Vector3(0.0, 0.52, 0.0)
    var leaf_mesh := _build_leaf_mesh(1.05 * s, 0.62 * s)
    var thorn_mesh := CylinderMesh.new()
    thorn_mesh.top_radius = 0.01
    thorn_mesh.bottom_radius = 0.135 * s
    thorn_mesh.height = 0.68 * s
    thorn_mesh.radial_segments = 5
    # 1. Đường dây leo uốn lượn phóng từ tay nhân vật tới địch (2 sợi xoắn + gai + lá).
    var steps := 20
    var prev_a := p0
    var prev_b := p0
    for i in range(1, steps + 1):
        var u := float(i) / float(steps)
        var inv := 1.0 - u
        var center_pt := inv * inv * inv * p0 + 3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u * p3
        var twist_ang := u * TAU * 2.5
        var tw_r := 0.24 * sin(u * PI)
        var tw_off := right * cos(twist_ang) * tw_r + Vector3.UP * sin(twist_ang) * tw_r
        var cur_a := center_pt + tw_off
        var cur_b := center_pt - tw_off
        var rad := lerpf(0.22, 0.15, u) * s
        var seg_a := _add_vine_segment(ctrl, prev_a, cur_a, rad, mat_main)
        if seg_a != null:
            seg_a.visible = false
            ctrl.whip_parts.append({"node": seg_a, "u": u * 0.92, "scale": seg_a.scale})
        var seg_b := _add_vine_segment(ctrl, prev_b, cur_b, rad * 0.72, mat_sub)
        if seg_b != null:
            seg_b.visible = false
            ctrl.whip_parts.append({"node": seg_b, "u": u * 0.92, "scale": seg_b.scale})
        if i % 2 == 0 and i < steps:
            var sgn := 1.0 if (i % 4 == 0) else -1.0
            var leaf := MeshInstance3D.new()
            leaf.mesh = leaf_mesh
            leaf.material_override = mat_sub
            leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(leaf)
            leaf.position = cur_a
            leaf.rotation = Vector3(deg_to_rad(18.0 * sgn), base_yaw + deg_to_rad(60.0 * sgn), deg_to_rad(25.0 * sgn))
            leaf.visible = false
            ctrl.whip_parts.append({"node": leaf, "u": u * 0.92, "scale": Vector3.ONE})
            var thorn := MeshInstance3D.new()
            thorn.mesh = thorn_mesh
            thorn.material_override = mat_thorn
            thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(thorn)
            thorn.position = cur_b
            thorn.rotation = Vector3(deg_to_rad(55.0), base_yaw - deg_to_rad(65.0 * sgn), deg_to_rad(-45.0 * sgn))
            thorn.visible = false
            ctrl.whip_parts.append({"node": thorn, "u": u * 0.92, "scale": Vector3.ONE})
        prev_a = cur_a
        prev_b = cur_b
    # 2. Vòng xoắn dây leo gai quấn quanh thân mục tiêu (ngoài thân hình nộm, độ cao 0.35-1.85 m, không mọc từ đất).
    var target_local := target_world - base_origin
    var coil_steps := 30
    var coil_r := 1.48 * s
    var prev_c := target_local + Vector3(coil_r, 0.35, 0.0)
    for i in range(1, coil_steps + 1):
        var u := float(i) / float(coil_steps)
        var ang := u * TAU * 2.8 + base_yaw
        var r_now := coil_r * lerpf(1.08, 0.88, u)
        var cur_c := target_local + Vector3(cos(ang) * r_now, lerpf(0.35, 2.25, u), sin(ang) * r_now)
        var seg_c := _add_vine_segment(ctrl, prev_c, cur_c, lerpf(0.20, 0.135, u) * s, mat_coil_main if i % 2 == 0 else mat_coil_sub)
        if seg_c != null:
            seg_c.visible = false
            ctrl.coil_parts.append({"node": seg_c, "u": u * 0.92, "scale": seg_c.scale})
        if i % 3 == 0:
            var out_dir := Vector3(cos(ang), 0.25, sin(ang)).normalized()
            var leaf := MeshInstance3D.new()
            leaf.mesh = leaf_mesh
            leaf.material_override = mat_coil_sub
            leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(leaf)
            leaf.position = cur_c
            leaf.look_at(ctrl.global_position + cur_c + out_dir, Vector3.UP)
            leaf.visible = false
            ctrl.coil_parts.append({"node": leaf, "u": u * 0.92, "scale": Vector3.ONE * 1.15})
            var thorn := MeshInstance3D.new()
            thorn.mesh = thorn_mesh
            thorn.material_override = mat_coil_thorn
            thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(thorn)
            thorn.position = cur_c + out_dir * 0.05
            var x_ax := Vector3.UP.cross(out_dir).normalized()
            var z_ax := x_ax.cross(out_dir).normalized()
            thorn.basis = Basis(x_ax, out_dir, z_ax)
            thorn.visible = false
            ctrl.coil_parts.append({"node": thorn, "u": u * 0.92, "scale": Vector3.ONE * 1.15})
        prev_c = cur_c
    return ctrl

static func _build_petal_mesh(length: float, width: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Cánh hoa 3D cong nhẹ dạng hoa sen/đại hoa (gốc tại 0, vươn theo -Z, hơi cong lõm lên).
    var rows := [
        [0.0, 0.16, 0.0, 0.0],
        [0.28, 0.46, 0.14, 0.08],
        [0.62, 0.50, 0.18, 0.12],
        [0.86, 0.26, 0.10, 0.05],
        [1.0, 0.0, -0.04, 0.0],
    ]
    for r in range(rows.size() - 1):
        var a: Array = rows[r]
        var b: Array = rows[r + 1]
        var za := -float(a[0]) * length
        var zb := -float(b[0]) * length
        var wa := float(a[1]) * width
        var wb := float(b[1]) * width
        var ya_c := float(a[2]) * length * 0.55
        var yb_c := float(b[2]) * length * 0.55
        var ya_e := ya_c + float(a[3]) * width
        var yb_e := yb_c + float(b[3]) * width
        var al := Vector3(-wa, ya_e, za)
        var ac := Vector3(0.0, ya_c, za)
        var ar := Vector3(wa, ya_e, za)
        var bl := Vector3(-wb, yb_e, zb)
        var bc := Vector3(0.0, yb_c, zb)
        var br := Vector3(wb, yb_e, zb)
        var ca_e := Color.WHITE * lerpf(0.55, 1.15, float(a[0]))
        var ca_c := Color.WHITE * lerpf(0.42, 0.95, float(a[0]))
        var cb_e := Color.WHITE * lerpf(0.55, 1.15, float(b[0]))
        var cb_c := Color.WHITE * lerpf(0.42, 0.95, float(b[0]))
        var verts := [[al, ca_e], [bl, cb_e], [ac, ca_c], [ac, ca_c], [bl, cb_e], [bc, cb_c],
            [ac, ca_c], [bc, cb_c], [ar, ca_e], [ar, ca_e], [bc, cb_c], [br, cb_e]]
        for vc: Array in verts:
            st.set_color(vc[1])
            st.add_vertex(vc[0])
    st.generate_normals()
    return st.commit()

static func _spawn_plague_flower(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _PlagueFlowerFx.new()
    ctrl.mode = str(layer.get("mode", "bloom"))
    ctrl.lifetime = life if life > 0.0 else (0.72 if ctrl.mode == "bloom" else 1.25)
    ctrl.grow_time = float(layer.get("grow_time", 0.24 if ctrl.mode == "bloom" else 0.01))
    ctrl.start_scale = 0.25 if ctrl.mode == "bloom" else 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.9 if ctrl.mode == "bloom" else 0.62))
    ctrl.bloom_time = float(layer.get("bloom_time", 0.44))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.lightened(0.35)
    var petal_count := maxi(3, int(layer.get("petal_count", 7 if ctrl.mode == "bloom" else 24)))
    var p_len := float(layer.get("petal_length", 1.7)) * s
    var p_wid := float(layer.get("petal_width", 0.92)) * s
    var custom_petal := _load_custom_vfx_mesh(GLB_ROGUE_PLAGUE_PETAL)
    var petal_mesh: Mesh = custom_petal if custom_petal != null else _build_petal_mesh(p_len, p_wid)
    var petal_sh := _get_shared_mat("custom_rogue_petal_sh", SH_ROGUE_SHADOW_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.28, "vein_glow": 0.34, "rim_power": 2.2, "rim_glow": 0.52,
        "shimmer_speed": 3.2, "tex_scale": 1.6, "base_alpha": 0.96, "tint_mix": 0.26,
    })
    if ctrl.mode == "bloom":
        var closed_deg := float(layer.get("closed_deg", 78.0))
        var open_deg := float(layer.get("open_deg", 22.0))
        var ring_r := float(layer.get("ring_radius", 0.22)) * s
        var base_y := float(layer.get("base_y", 0.22)) * s
        var yaw_off := deg_to_rad(float(layer.get("yaw_offset", 0.0)))
        var mat1 := StandardMaterial3D.new()
        mat1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat1.vertex_color_use_as_albedo = true
        mat1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat1.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat1.albedo_color = color
        var mat2 := StandardMaterial3D.new()
        mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat2.vertex_color_use_as_albedo = true
        mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat2.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat2.albedo_color = color2
        ctrl.fade_mats = [mat1, mat2]
        if bool(layer.get("has_base", false)):
            var stem_m := CylinderMesh.new()
            stem_m.top_radius = 0.42 * s
            stem_m.bottom_radius = 0.24 * s
            stem_m.height = 0.34 * s
            stem_m.radial_segments = 10
            var stem := MeshInstance3D.new()
            stem.mesh = stem_m
            var smat := StandardMaterial3D.new()
            smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            smat.albedo_color = Color("#1F5A1E")
            stem.material_override = smat
            stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            stem.position = Vector3(0.0, 0.16 * s, 0.0)
            ctrl.add_child(stem)
            ctrl.fade_mats.append(smat)
        for i in petal_count:
            var ang := yaw_off + TAU * float(i) / float(petal_count)
            var holder := Node3D.new()
            holder.position = Vector3(sin(ang) * ring_r, base_y, cos(ang) * ring_r)
            holder.rotation.y = ang + PI
            ctrl.add_child(holder)
            var hinge := Node3D.new()
            hinge.rotation.x = deg_to_rad(closed_deg)
            holder.add_child(hinge)
            var mi := MeshInstance3D.new()
            mi.mesh = petal_mesh
            if custom_petal != null:
                mi.scale = Vector3(p_wid * 1.9, p_len * 0.85, p_len)
                mi.material_override = petal_sh
                _set_inst_tint(mi, color if i % 2 == 0 else color2)
            else:
                mi.material_override = mat1 if i % 2 == 0 else mat2
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            hinge.add_child(mi)
            ctrl.hinges.append({"node": hinge, "closed_deg": closed_deg, "open_deg": open_deg})
        if bool(layer.get("has_core", false)):
            var core_m := SphereMesh.new()
            core_m.radius = 0.42 * s
            core_m.height = 0.68 * s
            core_m.radial_segments = 12
            core_m.rings = 8
            var core := MeshInstance3D.new()
            core.mesh = core_m
            var cmat := StandardMaterial3D.new()
            cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            cmat.albedo_color = Color("#C8FF48")
            core.material_override = cmat
            core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            core.position = Vector3(0.0, base_y + 0.25 * s, 0.0)
            ctrl.add_child(core)
            ctrl.core_node = core
            ctrl.core_base_scale = 1.0
            ctrl.fade_mats.append(cmat)
    else:
        var mat1 := StandardMaterial3D.new()
        mat1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat1.vertex_color_use_as_albedo = true
        mat1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat1.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat1.albedo_color = color
        var mat2 := StandardMaterial3D.new()
        mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat2.vertex_color_use_as_albedo = true
        mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat2.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat2.albedo_color = color2
        ctrl.fade_mats = [mat1, mat2]
        var rng := RandomNumberGenerator.new()
        rng.seed = int(hash(str(at.round()) + "flower_burst")) ^ int(Time.get_ticks_usec() & 0xFFFF)
        for i in petal_count:
            var mi := MeshInstance3D.new()
            mi.mesh = petal_mesh
            if custom_petal != null:
                mi.material_override = petal_sh
                _set_inst_tint(mi, color if i % 2 == 0 else color2)
            else:
                mi.material_override = mat1 if i % 2 == 0 else mat2
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(mi)
            var ang := (TAU * float(i) / float(petal_count)) + rng.randf_range(-0.22, 0.22)
            mi.position = Vector3(cos(ang) * 0.35 * s, rng.randf_range(0.35, 0.75), sin(ang) * 0.35 * s)
            var sc_f := rng.randf_range(0.45, 0.88)
            mi.scale = Vector3(p_wid * 1.5, p_len * 0.7, p_len) * sc_f if custom_petal != null else Vector3.ONE * sc_f
            mi.rotation = Vector3(rng.randf_range(-0.8, 0.8), ang, rng.randf_range(-0.8, 0.8))
            var vh := rng.randf_range(2.8, 7.2) * maxf(0.85, minf(s, 1.35))
            var vy := rng.randf_range(3.2, 6.8)
            ctrl.flying_petals.append({
                "node": mi,
                "vel": Vector3(cos(ang) * vh, vy, sin(ang) * vh),
                "spin": Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(-6.0, 6.0), rng.randf_range(-7.5, 7.5)),
            })
    return ctrl

## Tia sét gấp khúc giữa 2 điểm (sinh mesh mỗi lần, tự tắt).
static func lightning(parent: Node, from: Vector3, to: Vector3, color: Color, life: float = 0.25, jag: float = 0.35) -> Node3D:
    if parent == null or not parent.is_inside_tree():
        return null
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var dir := to - from
    var length := dir.length()
    var steps := maxi(4, int(length / 0.45))
    var side := dir.cross(Vector3.UP).normalized()
    if side.length_squared() < 0.01:
        side = Vector3.RIGHT
    var pts: Array[Vector3] = []
    for i in steps + 1:
        var u := float(i) / steps
        var off := Vector3.ZERO if i == 0 or i == steps else (side * randf_range(-jag, jag) + Vector3.UP * randf_range(-jag, jag))
        pts.append(from.lerp(to, u) + off)
    var w := 0.06
    for i in steps:
        var a := pts[i]
        var b := pts[i + 1]
        var u0 := float(i) / steps
        var u1 := float(i + 1) / steps
        for axis: Vector3 in [Vector3.UP, side]:
            var quad := [[a - axis * w, Vector2(u0, 0)], [b - axis * w, Vector2(u1, 0)], [a + axis * w, Vector2(u0, 1)], [b + axis * w, Vector2(u1, 1)]]
            for idx: int in [0, 1, 2, 1, 3, 2]:
                st.set_uv(quad[idx][1])
                st.add_vertex(quad[idx][0])
    var mesh_node := MeshInstance3D.new()
    mesh_node.mesh = st.commit()
    var mat := ShaderMaterial.new()
    mat.shader = load("res://assets/skill_fx/shaders/fx_energy.gdshader")
    mat.set_shader_parameter("intensity", 4.0)
    mat.set_shader_parameter("head_fade", 0.01)
    mat.set_shader_parameter("scroll_speed", 10.0)
    mesh_node.material_override = mat
    mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var holder := SkillFxNode.new()
    holder.lifetime = life
    holder.grow_time = 0.01
    holder.start_scale = 1.0
    holder.fade_start = 0.3
    holder.tint = color
    holder.add_child(mesh_node)
    parent.add_child(holder)
    holder.global_transform = Transform3D.IDENTITY
    return holder

## Cấu hình chuẩn cho mọi linh thú Quaternius: 4 chân chạm đất, thân nằm ngang, đầu hướng −Z,
## chạy animation lặp liên tục (Gallop/Run/Walk), vật liệu có khối 3D (toon lit) + viền linh hồn.
static func _setup_animal_spirit(model: Node3D, model_path: String, color: Color,
        anim_hint: String = "Gallop", anim_speed: float = 1.5, body_alpha: float = 0.78) -> StandardMaterial3D:
    if model_path.contains("quaternius/animals"):
        # Model thú Quaternius gốc quay mặt về +Z -> xoay PI quanh Y để đầu hướng −Z (phía trước).
        model.rotation = Vector3(0.0, PI, 0.0)
    var base_mat := StandardMaterial3D.new()
    base_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
    base_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    base_mat.albedo_color = Color(color.darkened(0.14), body_alpha)
    base_mat.emission_enabled = true
    base_mat.emission = color
    base_mat.emission_energy_multiplier = 0.30
    base_mat.roughness = 0.68
    var rim_mat := ShaderMaterial.new()
    rim_mat.shader = SPIRIT_SHADER
    rim_mat.set_shader_parameter("noise_tex", TEX_FBM)
    rim_mat.set_shader_parameter("intensity", 1.35)
    rim_mat.set_shader_parameter("body_alpha", 0.08)
    rim_mat.set_shader_parameter("rim_power", 2.2)
    base_mat.next_pass = rim_mat
    var rim_tint := color.lightened(0.28)
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        mi.material_override = base_mat
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mi.set_instance_shader_parameter("tint", rim_tint)
        mi.set_instance_shader_parameter("progress", 0.0)
    var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if player != null:
        var anims := player.get_animation_list()
        var chosen := ""
        var hint_l := anim_hint.to_lower()
        # Ưu tiên khớp chính xác tên clip (vd. "Gallop" trước "Gallop_Jump")
        for candidate: String in [hint_l, "gallop", "run", "walk", "idle"]:
            if candidate.is_empty():
                continue
            for an in anims:
                var al := String(an).to_lower()
                if al == candidate or al.ends_with("|" + candidate):
                    chosen = String(an)
                    break
            if not chosen.is_empty():
                break
        if chosen.is_empty():
            for an in anims:
                var al := String(an).to_lower()
                if hint_l in al and not ("jump" in al or "death" in al or "hit" in al):
                    chosen = String(an)
                    break
        if not chosen.is_empty():
            var anim_res := player.get_animation(chosen)
            if anim_res != null:
                anim_res.loop_mode = Animation.LOOP_LINEAR
            player.speed_scale = anim_speed
            player.play(chosen)
    return base_mat

## Linh thể triệu hồi từ một model có sẵn (thú Quaternius, xương KayKit...): đứng 4 chân ngang, đầu −Z, lặp anim.
static func spirit(parent: Node, model_path: String, pos: Vector3, color: Color, yaw: float = 0.0,
        scale: float = 1.0, anim_hint: String = "Gallop", lifetime: float = 0.0) -> SkillFxNode:
    if parent == null or not parent.is_inside_tree():
        return null
    var packed := load(model_path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate() as Node3D
    var holder := _FxController.new()
    holder.lifetime = lifetime
    holder.grow_time = 0.18
    holder.start_scale = 0.55 * scale
    holder.end_scale = scale
    holder.fade_time = 0.35
    holder.tint = color.lightened(0.25)
    holder.ghost_alpha = 0.78
    if model_path.contains("quaternius/animals"):
        var base_mat := _setup_animal_spirit(model, model_path, color, anim_hint, 1.5, 0.78)
        holder.ghost_mats.append(base_mat)
    else:
        var mat := ShaderMaterial.new()
        mat.shader = SPIRIT_SHADER
        mat.set_shader_parameter("noise_tex", TEX_FBM)
        for node in model.find_children("*", "MeshInstance3D", true, false):
            (node as MeshInstance3D).material_override = mat
        var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
        if player != null:
            for anim_name in player.get_animation_list():
                if anim_hint.to_lower() in String(anim_name).to_lower():
                    var ar := player.get_animation(anim_name)
                    if ar != null:
                        ar.loop_mode = Animation.LOOP_LINEAR
                    player.play(anim_name)
                    break
    holder.add_child(model)
    parent.add_child(holder)
    holder.global_position = pos
    holder.rotation.y = yaw
    return holder

## Tàn ảnh của một nhân vật (lướt/ảo ảnh): sao chép mesh tĩnh tại tư thế hiện tại.
static func afterimage(parent: Node, source: Node3D, color: Color, life: float = 0.45) -> SkillFxNode:
    if parent == null or source == null or not parent.is_inside_tree():
        return null
    var holder := SkillFxNode.new()
    holder.lifetime = life
    holder.grow_time = 0.01
    holder.start_scale = 1.0
    holder.fade_start = 0.0
    holder.tint = color
    var mat := ShaderMaterial.new()
    mat.shader = SPIRIT_SHADER
    parent.add_child(holder)
    for node in source.find_children("*", "MeshInstance3D", true, false):
        var src := node as MeshInstance3D
        if not src.is_visible_in_tree() or src.mesh == null:
            continue
        var copy := MeshInstance3D.new()
        # Nướng tư thế xương hiện tại thành mesh tĩnh (nếu có skin), không thì dùng mesh gốc.
        copy.mesh = src.bake_mesh_from_current_skeleton_pose() if src.skin != null else src.mesh
        copy.material_override = mat
        holder.add_child(copy)
        copy.global_transform = src.global_transform
    holder._ready()
    return holder

# ==============================================================================
# CÁC LỚP HIỆU ỨNG BỔ SUNG CHO HIỆP SĨ AETHER (KNIGHT) — KHÔNG ĐỔI LỚP CŨ
# ==============================================================================

static func _get_shared_mat(key: String, shader: Shader, params: Dictionary) -> ShaderMaterial:
    if _shared_shader_mats.has(key):
        return _shared_shader_mats[key] as ShaderMaterial
    var m := ShaderMaterial.new()
    m.shader = shader
    for k in params:
        m.set_shader_parameter(k, params[k])
    _shared_shader_mats[key] = m
    return m

static func _set_inst_tint(g: GeometryInstance3D, color: Color) -> void:
    g.set_meta("custom_tint", true)
    g.set_instance_shader_parameter("tint", color)
    g.set_instance_shader_parameter("progress", 0.0)

static func _load_custom_vfx_mesh(glb_path: String) -> Mesh:
    if _custom_vfx_meshes.has(glb_path):
        return _custom_vfx_meshes[glb_path] as Mesh
    var found: Mesh = null
    if ResourceLoader.exists(glb_path):
        var res := load(glb_path)
        if res is PackedScene:
            var inst := (res as PackedScene).instantiate()
            if inst != null:
                for child in inst.find_children("*", "MeshInstance3D", true, false):
                    var mi := child as MeshInstance3D
                    if mi != null and mi.mesh != null:
                        found = mi.mesh
                        break
                inst.free()
        elif res is Mesh:
            found = res as Mesh
    _custom_vfx_meshes[glb_path] = found
    return found

static func _make_band_mesh(r_bottom: float, r_top: float, height: float, seg: int = 24, twist: float = 0.0) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := 5
    var grid: Array = []
    for j in rows + 1:
        var v := float(j) / float(rows)
        var row: Array = []
        for i in seg + 1:
            var u := float(i) / float(seg)
            var a := u * TAU + twist * v
            var r := lerpf(r_bottom, r_top, v)
            row.append([Vector3(cos(a) * r, v * height, sin(a) * r), Vector2(u, v), Vector3(cos(a), 0.0, sin(a))])
        grid.append(row)
    for j in rows:
        for i in seg:
            var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
            for idx: int in [0, 1, 2, 1, 3, 2]:
                st.set_normal(q[idx][2])
                st.set_uv(q[idx][1])
                st.add_vertex(q[idx][0])
    return st.commit()

static func _make_ground_quad(size: float) -> ArrayMesh:
    var p := PlaneMesh.new()
    p.size = Vector2(size, size)
    var st := SurfaceTool.new()
    st.create_from(p, 0)
    return st.commit()

static func _make_billboard_halo(size: float, tex: Texture2D, color: Color, intensity: float = 1.45) -> MeshInstance3D:
    var p := PlaneMesh.new()
    p.size = Vector2(size, size)
    p.orientation = PlaneMesh.FACE_Z
    var mi := MeshInstance3D.new()
    mi.mesh = p
    var key := "halo_%s_%.2f" % [tex.resource_path.get_file(), intensity]
    mi.material_override = _get_shared_mat(key, SH_ENERGY, {
        "main_tex": tex, "noise_tex": TEX_FBM, "billboard_quad": true,
        "intensity": intensity, "edge_soft": 0.05, "head_fade": 0.05,
        "distort_strength": 0.02, "scroll_speed": 0.6, "core_boost": 0.9,
    })
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _set_inst_tint(mi, color)
    return mi

static func _make_rock_mesh(r: float, jitter: float, seed_val: int = 411) -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_val
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2.0
    s.radial_segments = 10
    s.rings = 6
    var arrays := s.surface_get_arrays(0)
    var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var cache: Dictionary = {}
    for i in verts.size():
        var key := Vector3i(roundi(verts[i].x * 1000), roundi(verts[i].y * 1000), roundi(verts[i].z * 1000))
        if not cache.has(key):
            cache[key] = 1.0 + rng.randf_range(-jitter, jitter)
        verts[i] *= float(cache[key])
    arrays[Mesh.ARRAY_VERTEX] = verts
    var tmp := ArrayMesh.new()
    tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var st := SurfaceTool.new()
    st.create_from(tmp, 0)
    st.generate_normals()
    return st.commit()

static func _make_cpu_particles(cfg: Dictionary, tint_color: Color) -> CPUParticles3D:
    var cp := CPUParticles3D.new()
    cp.amount = mini(int(cfg.get("amount", 20)), 36)
    cp.lifetime = float(cfg.get("lifetime", 0.65))
    cp.one_shot = bool(cfg.get("one_shot", true))
    cp.explosiveness = float(cfg.get("explosiveness", 0.85 if cp.one_shot else 0.08))
    cp.randomness = float(cfg.get("randomness", 0.35))
    cp.local_coords = bool(cfg.get("local_coords", true))
    cp.emitting = true
    cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var qm := QuadMesh.new()
    var sz := float(cfg.get("size", 0.28))
    qm.size = Vector2(sz, sz)
    var tex: Texture2D = cfg.get("tex", K_SPARK_01)
    var is_alpha := bool(cfg.get("alpha_blend", false))
    if is_alpha:
        var opacity := float(cfg.get("opacity", 0.52))
        var key := "ptc_a_%s_%.2f" % [tex.resource_path.get_file(), opacity]
        qm.material = _get_shared_mat(key, SH_PARTICLE_ALPHA, {"particle_tex": tex, "noise_tex": TEX_FBM, "opacity": opacity, "tint_mix": 0.65})
    else:
        var inten := float(cfg.get("intensity", 1.75))
        var key := "ptc_%s_%.2f" % [tex.resource_path.get_file(), inten]
        qm.material = _get_shared_mat(key, SH_PARTICLE, {"particle_tex": tex, "intensity": inten, "core_boost": 0.82})
    cp.mesh = qm
    var shape := str(cfg.get("shape", "ring"))
    if shape == "ring":
        cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
        cp.emission_ring_radius = float(cfg.get("radius", 1.8))
        cp.emission_ring_inner_radius = float(cfg.get("inner_radius", 0.35))
        cp.emission_ring_height = float(cfg.get("ring_height", 0.25))
        cp.emission_ring_axis = Vector3.UP
    elif shape == "box":
        cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
        cp.emission_box_extents = cfg.get("extents", Vector3(1.0, 0.2, 1.0))
    else:
        cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
        cp.emission_sphere_radius = float(cfg.get("radius", 0.5))
    cp.direction = cfg.get("direction", Vector3.UP)
    cp.spread = float(cfg.get("spread", 45.0))
    cp.initial_velocity_min = float(cfg.get("vel_min", 1.0))
    cp.initial_velocity_max = float(cfg.get("vel_max", 3.5))
    cp.gravity = cfg.get("gravity", Vector3(0.0, -2.5, 0.0))
    cp.damping_min = float(cfg.get("damping", 0.8))
    cp.damping_max = float(cfg.get("damping", 1.8))
    cp.radial_accel_min = float(cfg.get("radial_min", 0.0))
    cp.radial_accel_max = float(cfg.get("radial_max", 0.0))
    cp.tangential_accel_min = float(cfg.get("tangential", 0.0))
    cp.tangential_accel_max = float(cfg.get("tangential", 0.0))
    cp.scale_amount_min = float(cfg.get("scale_min", 0.6))
    cp.scale_amount_max = float(cfg.get("scale_max", 1.35))
    var sc := Curve.new()
    sc.add_point(Vector2(0.0, 0.3))
    sc.add_point(Vector2(0.22, 1.0))
    sc.add_point(Vector2(1.0, 0.05))
    cp.scale_amount_curve = sc
    var grad := Gradient.new()
    grad.set_color(0, Color(1, 1, 1, 0.0))
    grad.add_point(0.15, Color(1, 1, 1, 1.0))
    grad.add_point(0.68, Color(1, 1, 1, 0.7))
    grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
    cp.color_ramp = grad
    if cfg.has("pos"):
        cp.position = cfg["pos"]
    _set_inst_tint(cp, tint_color)
    return cp

static func _make_fx_mat(color: Color, alpha: float = 0.9, additive: bool = false, double_sided: bool = true) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
    if double_sided:
        m.cull_mode = BaseMaterial3D.CULL_DISABLED
    if additive:
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
        m.albedo_color = Color(color.r * 1.65, color.g * 1.65, color.b * 1.65, alpha)
        m.albedo_texture = TEX_FBM
        m.uv1_triplanar = true
        m.uv1_scale = Vector3(0.55, 0.55, 0.55)
    else:
        m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
        m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        m.roughness = 0.42
        m.albedo_color = Color(color.r, color.g, color.b, alpha)
        m.albedo_texture = TEX_FBM
        m.uv1_triplanar = true
        m.uv1_scale = Vector3(0.65, 0.65, 0.65)
        m.emission_enabled = true
        m.emission = color
        m.emission_energy_multiplier = 0.52
        m.rim_enabled = true
        m.rim = 0.65
        m.rim_tint = 0.35
    return m

static func _build_kite_shield_mesh(w: float, h: float, thick: float = 0.08) -> ArrayMesh:
    # Hình khiên hiệp sĩ (heater/kite shield) kèm UV để áp shader năng lượng & vân caustic.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var pts: Array[Vector2] = [
        Vector2(0.0, h * 0.54),
        Vector2(w * 0.50, h * 0.44),
        Vector2(w * 0.47, h * 0.04),
        Vector2(w * 0.28, -h * 0.30),
        Vector2(0.0, -h * 0.54),
        Vector2(-w * 0.28, -h * 0.30),
        Vector2(-w * 0.47, h * 0.04),
        Vector2(-w * 0.50, h * 0.44),
    ]
    var c_f := Vector3(0.0, 0.0, -thick * 0.65)
    var c_b := Vector3(0.0, 0.0, thick * 0.45)
    var inv_w := 1.0 / maxf(w, 0.01)
    var inv_h := 1.0 / maxf(h, 0.01)
    var n := pts.size()
    for i in n:
        var p0: Vector2 = pts[i]
        var p1: Vector2 = pts[(i + 1) % n]
        var f0 := Vector3(p0.x, p0.y, -thick * 0.25)
        var f1 := Vector3(p1.x, p1.y, -thick * 0.25)
        var b0 := Vector3(p0.x, p0.y, thick * 0.25)
        var b1 := Vector3(p1.x, p1.y, thick * 0.25)
        for v: Vector3 in [c_f, f1, f0]:
            st.set_uv(Vector2(v.x * inv_w + 0.5, v.y * inv_h + 0.5))
            st.add_vertex(v)
        for v: Vector3 in [c_b, b0, b1]:
            st.set_uv(Vector2(v.x * inv_w + 0.5, v.y * inv_h + 0.5))
            st.add_vertex(v)
        for v: Vector3 in [f0, f1, b1, f0, b1, b0]:
            st.set_uv(Vector2(v.x * inv_w + 0.5, v.y * inv_h + 0.5))
            st.add_vertex(v)
    st.generate_normals()
    return st.commit()

static func _build_heraldic_shield_node(w: float, h: float, body_mat: Material, trim_mat: Material, crest_mat: Material) -> Node3D:
    var root := Node3D.new()
    var custom_sh := _load_custom_vfx_mesh(GLB_KNIGHT_SHIELD)
    if custom_sh != null:
        var mi := MeshInstance3D.new()
        mi.mesh = custom_sh
        mi.scale = Vector3(w, h / 1.28, maxf(w, h) * 0.95)
        mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.52, "vein_glow": 0.42, "rim_power": 2.1, "rim_glow": 0.65,
            "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.96, "tint_mix": 0.24,
        })
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(mi, Color("#FFD858"))
        root.add_child(mi)
        return root
    var body := MeshInstance3D.new()
    body.mesh = _build_kite_shield_mesh(w, h, 0.09)
    body.material_override = body_mat
    body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(body)
    var rim := MeshInstance3D.new()
    rim.mesh = _build_kite_shield_mesh(w * 1.15, h * 1.13, 0.05)
    rim.material_override = trim_mat
    rim.position = Vector3(0.0, 0.0, 0.03)
    rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(rim)
    var bar_v := MeshInstance3D.new()
    var bvm := BoxMesh.new()
    bvm.size = Vector3(w * 0.16, h * 0.72, 0.16)
    bar_v.mesh = bvm
    bar_v.material_override = crest_mat
    bar_v.position = Vector3(0.0, -h * 0.02, 0.0)
    bar_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(bar_v)
    var bar_h := MeshInstance3D.new()
    var bhm := BoxMesh.new()
    bhm.size = Vector3(w * 0.68, h * 0.15, 0.16)
    bar_h.mesh = bhm
    bar_h.material_override = crest_mat
    bar_h.position = Vector3(0.0, h * 0.12, 0.0)
    bar_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(bar_h)
    return root

static func _build_ring_mesh(r_inner: float, r_outer: float, segs: int = 36) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in segs:
        var u0 := float(i) / float(segs)
        var u1 := float(i + 1) / float(segs)
        var a0 := TAU * u0
        var a1 := TAU * u1
        var i0 := Vector3(cos(a0) * r_inner, 0.0, sin(a0) * r_inner)
        var o0 := Vector3(cos(a0) * r_outer, 0.0, sin(a0) * r_outer)
        var i1 := Vector3(cos(a1) * r_inner, 0.0, sin(a1) * r_inner)
        var o1 := Vector3(cos(a1) * r_outer, 0.0, sin(a1) * r_outer)
        var verts := [[i0, Vector2(u0, 0.0)], [o0, Vector2(u0, 1.0)], [o1, Vector2(u1, 1.0)], [i0, Vector2(u0, 0.0)], [o1, Vector2(u1, 1.0)], [i1, Vector2(u1, 0.0)]]
        for item: Array in verts:
            st.set_normal(Vector3.UP)
            st.set_uv(item[1])
            st.add_vertex(item[0])
    return st.commit()

static func _build_spear_node(length: float, shaft_mat: Material, head_mat: Material, glow_mat: Material) -> Node3D:
    # Ngọn giáo 3D điêu khắc chĩa thẳng theo -Z (gốc tại 0, mũi tại -length).
    var root := Node3D.new()
    var custom_sp := _load_custom_vfx_mesh(GLB_KNIGHT_SPEAR)
    if custom_sp != null:
        var mi := MeshInstance3D.new()
        mi.mesh = custom_sp
        mi.scale = Vector3(length * 0.48, length * 0.48, length)
        mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.52, "vein_glow": 0.42, "rim_power": 2.1, "rim_glow": 0.65,
            "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.96, "tint_mix": 0.24,
        })
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(mi, Color("#78E4FF"))
        root.add_child(mi)
        return root
    var shaft_len := length * 0.72
    var head_len := length * 0.34
    var shaft := MeshInstance3D.new()
    var sm := CylinderMesh.new()
    sm.top_radius = 0.045
    sm.bottom_radius = 0.065
    sm.height = shaft_len
    sm.radial_segments = 8
    shaft.mesh = sm
    shaft.material_override = shaft_mat
    shaft.rotation.x = PI * 0.5
    shaft.position = Vector3(0.0, 0.0, -shaft_len * 0.5)
    shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(shaft)
    # Thanh chắn ngang dưới mũi giáo
    var guard := MeshInstance3D.new()
    var gm := BoxMesh.new()
    gm.size = Vector3(0.42, 0.08, 0.1)
    guard.mesh = gm
    guard.material_override = head_mat
    guard.position = Vector3(0.0, 0.0, -shaft_len)
    guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(guard)
    # Mũi giáo nhọn dài (hình thoi 4 cạnh)
    var tip := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.004
    tm.bottom_radius = 0.16
    tm.height = head_len
    tm.radial_segments = 4
    tip.mesh = tm
    tip.material_override = head_mat
    tip.rotation.x = -PI * 0.5
    tip.position = Vector3(0.0, 0.0, -shaft_len - head_len * 0.5)
    tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(tip)
    # Nón khí năng lượng bọc quanh mũi giáo
    var cone := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.01
    cm.bottom_radius = 0.32
    cm.height = length * 0.65
    cm.radial_segments = 10
    cone.mesh = cm
    cone.material_override = glow_mat
    cone.rotation.x = -PI * 0.5
    cone.position = Vector3(0.0, 0.0, -length * 0.65)
    cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(cone)
    return root

static func _build_feather_mesh(length: float, width: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [
        [0.0, 0.08, 0.0],
        [0.2, 0.38, 0.06],
        [0.52, 0.50, 0.10],
        [0.82, 0.30, 0.05],
        [1.0, 0.0, -0.02],
    ]
    for r in range(rows.size() - 1):
        var a: Array = rows[r]
        var b: Array = rows[r + 1]
        var za := -float(a[0]) * length
        var zb := -float(b[0]) * length
        var wa := float(a[1]) * width
        var wb := float(b[1]) * width
        var ya := float(a[2]) * length
        var yb := float(b[2]) * length
        var al := Vector3(-wa, ya * 0.6, za)
        var ac := Vector3(0.0, ya, za)
        var ar := Vector3(wa, ya * 0.6, za)
        var bl := Vector3(-wb, yb * 0.6, zb)
        var bc := Vector3(0.0, yb, zb)
        var br := Vector3(wb, yb * 0.6, zb)
        for v: Vector3 in [al, bl, ac, ac, bl, bc, ac, bc, ar, ar, bc, br]:
            st.add_vertex(v)
    st.generate_normals()
    return st.commit()

static func _fade_factor(t: float, life: float, fade_start_ratio: float, dismiss_at: float, fade_t: float) -> float:
    if life > 0.0:
        var ff := life * fade_start_ratio
        if t > ff:
            return 1.0 - clampf((t - ff) / maxf(life - ff, 0.01), 0.0, 1.0)
    elif dismiss_at >= 0.0:
        return 1.0 - clampf((t - dismiss_at) / maxf(fade_t, 0.01), 0.0, 1.0)
    return 1.0

# 1. HÌNH KHIÊN HIỆP SĨ: wave (sóng vòng khiên), front (khiên trước mặt/lao), ring (4 khiên xoay), slam (đập khiên xuống đất)
class _ShieldEmblemFx extends SkillFxNode:
    var mode := "wave"
    var shields: Array[Dictionary] = []
    var ring_node: Node3D = null
    var ring_r0 := 0.8
    var ring_r1 := 3.6
    var orbit_speed := 1.8
    var follow_ref: WeakRef = null
    var follow_offset := Vector3.ZERO
    var follow_lerp := 16.0
    var fade_mats: Array[Dictionary] = []
    var slam_y0 := 2.2
    var slam_y1 := 0.55

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                var desired := host.global_position + Basis(Vector3.UP, host.rotation.y) * follow_offset
                global_position = global_position.lerp(desired, clampf(follow_lerp * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(follow_lerp * delta, 0.0, 1.0))
        if mode == "wave":
            var u := clampf(t / maxf(lifetime * 0.82, 0.12), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 2.2)
            var r := lerpf(ring_r0, ring_r1, ease_u)
            for item: Dictionary in shields:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                var ang: float = float(item["angle"])
                node.position = Vector3(sin(ang) * r, lerpf(0.75, 0.95, ease_u), -cos(ang) * r)
                node.scale = Vector3.ONE * lerpf(0.7, 1.25, ease_u)
            if ring_node != null and is_instance_valid(ring_node):
                ring_node.scale = Vector3(r, 1.0, r)
        elif mode == "ring":
            for item: Dictionary in shields:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                var ang: float = float(item["angle"]) + orbit_speed * t
                var r: float = float(item["radius"])
                var bob_y := sin(t * 2.8 + float(item["angle"])) * 0.12
                node.position = Vector3(sin(ang) * r, float(item["height"]) + bob_y, -cos(ang) * r)
                node.rotation.y = -ang
        elif mode == "front":
            for item: Dictionary in shields:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                var pulse := 1.0 + 0.06 * sin(t * 5.0)
                node.scale = Vector3.ONE * pulse
                if bool(item.get("spin_rays", false)):
                    node.rotation.z = t * 0.9
        elif mode == "slam":
            var u := clampf(t / 0.16, 0.0, 1.0)
            var ease_u := u * u
            for item: Dictionary in shields:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                node.position.y = lerpf(slam_y0, slam_y1, ease_u)
            if ring_node != null and is_instance_valid(ring_node):
                var ru := clampf((t - 0.12) / maxf(lifetime - 0.12, 0.15), 0.0, 1.0)
                var rr := lerpf(0.4, ring_r1, 1.0 - pow(1.0 - ru, 2.5))
                ring_node.visible = t >= 0.10
                ring_node.scale = Vector3(rr, 1.0, rr)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_shield_emblem(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _ShieldEmblemFx.new()
    ctrl.mode = str(layer.get("mode", "wave"))
    ctrl.lifetime = life if life > 0.0 else (0.75 if ctrl.mode in ["wave", "slam"] else 4.0)
    ctrl.grow_time = float(layer.get("grow_time", 0.08))
    ctrl.start_scale = 0.65 if ctrl.mode == "front" else 1.0
    ctrl.end_scale = 1.0
    ctrl.overshoot = 0.08
    ctrl.fade_start = float(layer.get("fade_start", 0.65))
    ctrl.fade_time = 0.3
    ctrl.ring_r0 = float(layer.get("radius_start", 0.9)) * s
    ctrl.ring_r1 = float(layer.get("radius_end", 3.5)) * s
    ctrl.orbit_speed = float(layer.get("orbit_speed", 1.35))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var color2 := Color(str(layer["color2"])) if layer.has("color2") else color.lightened(0.35)
    # Vật liệu dùng chung (không nhân bản): thân khiên năng lượng trong suốt có vân caustic + viền kim loại phát sáng
    var body_mat := _get_shared_mat("shield_body_sh", SH_ENERGY, {
        "main_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "use_fresnel": true, "rim_power": 1.8,
        "intensity": 1.15, "core_boost": 0.45, "uv_scale": Vector2(2.2, 2.2), "scroll_dir": Vector2(0.0, -0.8),
        "scroll_speed": 1.2, "edge_soft": 0.04, "head_fade": 0.04,
    })
    var trim_mat := _get_shared_mat("shield_trim_sh", SH_CRYSTAL, {
        "base_color": Color(0.88, 0.72, 0.38), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 1.15, "vein_glow": 0.85, "rim_power": 2.0, "height": 4.0,
    })
    var crest_mat := _get_shared_mat("shield_crest_sh", SH_CRYSTAL, {
        "base_color": Color(1.0, 0.96, 0.82), "detail_tex": TEX_FBM, "noise_tex": TEX_FBM,
        "glow": 1.35, "vein_glow": 0.6, "rim_power": 1.8, "height": 4.0,
    })
    var ring_mat := _get_shared_mat("shield_ring_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 0.92, "spin": 0.5, "distort_strength": 0.05, "noise_scroll": 0.85, "fill": 0.02,
    })
    var sw := float(layer.get("shield_w", 1.05)) * s
    var sh := float(layer.get("shield_h", 1.32)) * s
    var tint_shield := func(sh_node: Node3D) -> void:
        var ch := sh_node.get_children()
        if ch.size() >= 1 and ch[0] is GeometryInstance3D:
            _set_inst_tint(ch[0] as GeometryInstance3D, color)
        if ch.size() >= 2 and ch[1] is GeometryInstance3D:
            _set_inst_tint(ch[1] as GeometryInstance3D, color2)
        for ci in range(2, ch.size()):
            if ch[ci] is GeometryInstance3D:
                _set_inst_tint(ch[ci] as GeometryInstance3D, Color("#FFF4CC"))
    if ctrl.mode == "wave":
        var count := maxi(4, int(layer.get("count", 8)))
        for i in count:
            var ang := TAU * float(i) / float(count)
            var sh_node := _build_heraldic_shield_node(sw, sh, body_mat, trim_mat, crest_mat)
            tint_shield.call(sh_node)
            sh_node.rotation.y = -ang
            sh_node.rotate_object_local(Vector3.RIGHT, deg_to_rad(-32.0))
            sh_node.position = Vector3(sin(ang) * ctrl.ring_r0, 0.85, -cos(ang) * ctrl.ring_r0)
            ctrl.add_child(sh_node)
            ctrl.shields.append({"node": sh_node, "angle": ang})
        var ring_mi := MeshInstance3D.new()
        ring_mi.mesh = _make_ground_quad(2.2)
        ring_mi.material_override = ring_mat
        ring_mi.position = Vector3(0.0, 0.08, 0.0)
        _set_inst_tint(ring_mi, color2)
        ctrl.add_child(ring_mi)
        ctrl.ring_node = ring_mi
        ctrl.add_child(_make_cpu_particles({"amount": 18, "lifetime": 0.48, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": ctrl.ring_r0, "inner_radius": ctrl.ring_r0 * 0.6, "direction": Vector3(0, 0.4, 0), "spread": 80.0, "vel_min": 2.0, "vel_max": 4.8, "radial_min": 3.5, "radial_max": 6.0, "pos": Vector3(0, 0.35, 0)}, color2))
    elif ctrl.mode == "ring":
        var count := maxi(2, int(layer.get("count", 4)))
        var rad := float(layer.get("radius", 1.65)) * s
        var height := float(layer.get("height", 1.15))
        for i in count:
            var ang := TAU * float(i) / float(count)
            var sh_node := _build_heraldic_shield_node(sw, sh, body_mat, trim_mat, crest_mat)
            tint_shield.call(sh_node)
            sh_node.position = Vector3(sin(ang) * rad, height, -cos(ang) * rad)
            sh_node.rotation.y = -ang
            sh_node.rotate_object_local(Vector3.RIGHT, deg_to_rad(-24.0))
            ctrl.add_child(sh_node)
            ctrl.shields.append({"node": sh_node, "angle": ang, "radius": rad, "height": height})
        var ring_mi := MeshInstance3D.new()
        ring_mi.mesh = _make_ground_quad(rad * 2.25)
        ring_mi.material_override = _get_shared_mat("shield_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.25,
            "intensity": 1.25, "spin": 0.45, "distort_strength": 0.03,
        })
        ring_mi.position = Vector3(0.0, 0.07, 0.0)
        _set_inst_tint(ring_mi, color2)
        ctrl.add_child(ring_mi)
        ctrl.ring_node = ring_mi
        ctrl.add_child(_make_cpu_particles({"amount": 16, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.2, "shape": "ring", "radius": rad, "inner_radius": rad * 0.75, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.4, "vel_max": 1.2, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.3, 0)}, color2))
    elif ctrl.mode == "front":
        var sh_node := _build_heraldic_shield_node(sw * 1.38, sh * 1.32, body_mat, trim_mat, crest_mat)
        tint_shield.call(sh_node)
        sh_node.position = Vector3(0.0, float(layer.get("height", 1.72)), float(layer.get("forward_z", -1.42)) * s)
        # Nghiêng ngửa về camera góc 3/4 để nhìn rõ mặt khiên hiệp sĩ (không dựng mép mỏng)
        sh_node.rotate_object_local(Vector3.RIGHT, deg_to_rad(-34.0))
        ctrl.add_child(sh_node)
        ctrl.shields.append({"node": sh_node})
        var front_ring := MeshInstance3D.new()
        front_ring.mesh = _make_ground_quad(2.85 * s)
        front_ring.material_override = ring_mat
        front_ring.position = Vector3(0.0, 0.08, -0.45 * s)
        _set_inst_tint(front_ring, color2)
        ctrl.add_child(front_ring)
        if bool(layer.get("dawn_rays", false)):
            var rays_holder := Node3D.new()
            rays_holder.position = sh_node.position + Vector3(0.0, 0.15, 0.18)
            ctrl.add_child(rays_holder)
            var flare := _make_billboard_halo(3.6 * s, K_STAR_08, Color("#FFE082"), 2.1)
            rays_holder.add_child(flare)
            ctrl.shields.append({"node": rays_holder, "spin_rays": true})
            for side_sgn: float in [-1.0, 1.0]:
                var side_sh := _build_heraldic_shield_node(sw * 0.92, sh * 0.92, body_mat, trim_mat, crest_mat)
                tint_shield.call(side_sh)
                side_sh.position = Vector3(side_sgn * 1.48 * s, 1.55, -0.35 * s)
                side_sh.rotation.y = -side_sgn * deg_to_rad(52.0)
                side_sh.rotate_object_local(Vector3.RIGHT, deg_to_rad(-28.0))
                ctrl.add_child(side_sh)
                ctrl.shields.append({"node": side_sh})
            ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 1.1, "one_shot": false, "tex": K_STAR_07, "size": 0.28, "shape": "ring", "radius": 1.8 * s, "inner_radius": 0.9 * s, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.6, "vel_max": 1.5, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.35, -0.4)}, Color("#FFF0A0")))
        elif bool(layer.get("plow", false)):
            # Lao Khiên: sóng chữ V năng lượng rẽ khí trước mặt khiên + tia lửa va chạm
            var plow_mat := _get_shared_mat("shield_plow_sh", SH_SLASH, {
                "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 2.2, "scroll_speed": 4.2, "distort_strength": 0.08, "sweep": 0.0,
            })
            var plow := MeshInstance3D.new()
            plow.mesh = _build_crescent_mesh(2.65 * s, 1.25 * s, 145.0, 22)
            plow.material_override = plow_mat
            plow.position = Vector3(0.0, 1.15, -1.65 * s)
            _set_inst_tint(plow, color2)
            ctrl.add_child(plow)
            ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.48, "tex": K_SPARK_01, "size": 0.32, "shape": "sphere", "radius": 0.7, "direction": Vector3(0, 0.35, 1.0), "spread": 55.0, "vel_min": 4.0, "vel_max": 8.0, "pos": Vector3(0, 1.1, -1.7 * s)}, color2))
        elif bool(layer.get("steel_rush", false)):
            # Xung Phong Khiên Thép: 2 vòng gió thép xoáy dẫn đường + bụi tia vàng phía sau
            var rush_mat := _get_shared_mat("shield_rush_sh", SH_ENERGY, {
                "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 1.95, "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 4.5, "edge_soft": 0.14, "head_fade": 0.14,
            })
            var cone := MeshInstance3D.new()
            cone.mesh = _make_band_mesh(1.55 * s, 0.45 * s, 3.2 * s, 18, 2.2)
            cone.material_override = rush_mat
            cone.rotation.x = -PI * 0.5
            cone.position = Vector3(0.0, 1.18, 0.5 * s)
            _set_inst_tint(cone, color2)
            ctrl.add_child(cone)
            ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.52, "tex": K_SPARK_01, "size": 0.3, "shape": "ring", "radius": 1.2 * s, "inner_radius": 0.4 * s, "direction": Vector3(0, 0.4, 1.0), "spread": 40.0, "vel_min": 3.0, "vel_max": 6.5, "pos": Vector3(0, 0.9, -1.2 * s)}, color2))
        elif bool(layer.get("parry_dome", false)):
            # Đỡ Đòn Phản Công: vòm chắn lục giác + tia loé phản công rực rỡ
            var dome_mat := _get_shared_mat("shield_parry_dome_sh", SH_RUNE, {
                "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.35, "intensity": 2.0, "spin": 1.6, "distort_strength": 0.04, "fill": 0.12,
            })
            var dg := MeshInstance3D.new()
            dg.mesh = _make_ground_quad(4.2 * s)
            dg.material_override = dome_mat
            dg.position = Vector3(0.0, 0.10, 0.0)
            _set_inst_tint(dg, color2)
            ctrl.add_child(dg)
            var flare := _make_billboard_halo(3.4 * s, K_STAR_08, Color("#FFF0A4"), 2.15)
            flare.position = sh_node.position + Vector3(0.0, 0.1, 0.1)
            ctrl.add_child(flare)
            ctrl.shields.append({"node": flare, "spin_rays": true})
            ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.32, "shape": "ring", "radius": 1.5 * s, "inner_radius": 0.6 * s, "direction": Vector3(0, 0.5, 0), "spread": 95.0, "vel_min": 3.5, "vel_max": 7.5, "pos": Vector3(0, 1.0, 0)}, Color("#FFE484")))
    elif ctrl.mode == "slam":
        var sh_node := _build_heraldic_shield_node(sw * 1.35, sh * 1.35, body_mat, trim_mat, crest_mat)
        tint_shield.call(sh_node)
        sh_node.position = Vector3(0.0, ctrl.slam_y0, float(layer.get("forward_z", -1.25)) * s)
        sh_node.rotate_object_local(Vector3.RIGHT, deg_to_rad(14.0))
        ctrl.add_child(sh_node)
        ctrl.shields.append({"node": sh_node})
        var ring_mi := MeshInstance3D.new()
        ring_mi.mesh = _make_ground_quad(2.2)
        ring_mi.material_override = ring_mat
        ring_mi.position = Vector3(0.0, 0.08, float(layer.get("forward_z", -1.25)) * s)
        ring_mi.visible = false
        _set_inst_tint(ring_mi, color2)
        ctrl.add_child(ring_mi)
        ctrl.ring_node = ring_mi
        ctrl.add_child(_make_cpu_particles({"amount": 20, "lifetime": 0.45, "tex": K_SPARK_01, "size": 0.24, "shape": "ring", "radius": 0.9, "inner_radius": 0.2, "direction": Vector3(0, 0.7, 0), "spread": 75.0, "vel_min": 2.5, "vel_max": 5.5, "pos": Vector3(0, 0.25, float(layer.get("forward_z", -1.25)) * s)}, color2))
    if bool(layer.get("follow", false)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = _vec(layer.get("offset", [0, 0, 0]))
            ctrl.follow_lerp = float(layer.get("follow_lerp", 16.0))
    _apply_layer_mods(ctrl, layer, yaw)
    ctrl.refresh_geoms()
    return ctrl

# 2. MẢNH GIÁP VỠ TUNG + VẾT NỨT ĐẤT (Phá Giáp)
class _ArmorShatterFx extends SkillFxNode:
    var shards: Array[Dictionary] = []
    var cracks: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var crack_grow := 1.0 - pow(1.0 - clampf(t / 0.14, 0.0, 1.0), 3.0)
        for c: Node3D in cracks:
            if is_instance_valid(c):
                c.scale = Vector3(1.0, 1.0, lerpf(0.1, 1.0, crack_grow))
        for sh: Dictionary in shards:
            var node: Node3D = sh["node"]
            if not is_instance_valid(node):
                continue
            var vel: Vector3 = sh["vel"]
            vel.y -= 13.5 * delta
            sh["vel"] = vel
            node.position += vel * delta
            if node.position.y < 0.08:
                node.position.y = 0.08
                vel.x *= 0.65
                vel.z *= 0.65
                vel.y = absf(vel.y) * 0.28
                sh["vel"] = vel
            else:
                var spin: Vector3 = sh["spin"]
                node.rotation += spin * delta
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_armor_shatter(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _ArmorShatterFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.35
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.68))
    ctrl.tint = color
    var target_p := hit_pos if hit_pos.is_finite() else (at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -2.4))
    parent.add_child(ctrl)
    ctrl.global_position = target_p
    ctrl.rotation.y = yaw
    var steel_mat := _get_shared_mat("armor_steel_crys_sh", SH_CRYSTAL, {
        "base_color": Color(0.84, 0.90, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 1.65, "vein_glow": 1.25, "rim_power": 1.7, "height": 3.0,
    })
    var gold_mat := _get_shared_mat("armor_gold_crys_sh", SH_CRYSTAL, {
        "base_color": Color(1.0, 0.82, 0.34), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 2.0, "vein_glow": 1.5, "rim_power": 1.6, "height": 3.0,
    })
    var crack_mat := _make_fx_mat(Color("#FFBE42"), 0.98, true)
    var dark_crack_mat := _make_fx_mat(Color("#2B1A0E"), 0.94, false)
    ctrl.fade_mats = [
        {"mat": crack_mat, "alpha": 0.98},
        {"mat": dark_crack_mat, "alpha": 0.94},
    ]
    # Vòng chấn nứt đất sáng rực + hố đá nứt 3D điêu khắc + vệt chém bổ kiếm lớn nghiêng về camera
    var impact_ring := MeshInstance3D.new()
    impact_ring.mesh = _make_ground_quad(5.4 * s)
    impact_ring.material_override = _get_shared_mat("armor_break_ring_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_VORONOI, "procedural_mix": 0.0,
        "intensity": 1.35, "spin": 0.25, "distort_strength": 0.07, "noise_scroll": 0.45, "fill": 0.04,
    })
    impact_ring.position = Vector3(0.0, 0.11, 0.0)
    _set_inst_tint(impact_ring, Color("#FFAA32"))
    ctrl.add_child(impact_ring)
    var cleave := MeshInstance3D.new()
    cleave.mesh = _build_crescent_mesh(3.1 * s, 1.45 * s, 155.0, 24)
    cleave.material_override = _get_shared_mat("armor_cleave_sh", SH_SLASH, {
        "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.85, "scroll_speed": 3.8, "distort_strength": 0.08, "sweep": 0.18,
    })
    cleave.position = Vector3(0.0, 1.55, 0.35)
    cleave.rotation = Vector3(deg_to_rad(-28.0), 0.0, deg_to_rad(52.0))
    _set_inst_tint(cleave, Color("#FFE288"))
    ctrl.add_child(cleave)
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(target_p.round()) + "armor")) ^ int(Time.get_ticks_usec() & 0xFFFF)
    # Hố đá nứt 3D điêu khắc + gai đá rìa thay cho 7 thanh BoxMesh nâu phẳng
    var custom_crater := _load_custom_vfx_mesh(GLB_METEOR_CRATER)
    if custom_crater != null:
        var cr_mi := MeshInstance3D.new()
        cr_mi.mesh = custom_crater
        cr_mi.scale = Vector3(2.85 * s, 1.45 * s, 2.85 * s)
        cr_mi.position = Vector3(0.0, 0.05, 0.0)
        cr_mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.48,
            "shimmer_speed": 3.0, "tex_scale": 1.45, "base_alpha": 0.96, "tint_mix": 0.38,
        })
        cr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(cr_mi, Color("#D88E2E"))
        ctrl.add_child(cr_mi)
    else:
        for i in 7:
            var ang := (TAU * float(i) / 7.0) + rng.randf_range(-0.22, 0.22)
            var holder := Node3D.new()
            holder.position = Vector3(0.0, 0.12, 0.0)
            holder.rotation.y = ang
            ctrl.add_child(holder)
            var clen := rng.randf_range(2.6, 3.9) * s
            var dk := MeshInstance3D.new()
            var dm := BoxMesh.new()
            dm.size = Vector3(0.42 * s, 0.05, clen)
            dk.mesh = dm
            dk.material_override = dark_crack_mat
            dk.position = Vector3(0.0, 0.0, -clen * 0.5)
            dk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(dk)
            ctrl.cracks.append(holder)
    # Mảnh giáp & mảnh khiên 3D điêu khắc văng tung toé (thay hộp BoxMesh trắng phẳng)
    var custom_sh_frag := _load_custom_vfx_mesh(GLB_KNIGHT_SHIELD)
    var custom_claw_frag := _load_custom_vfx_mesh(GLB_KNIGHT_CLAW)
    var frag_sh := _get_shared_mat("custom_knight_frag_sh", SH_KNIGHT_HOLY_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.36, "vein_glow": 0.35, "rim_power": 2.2, "rim_glow": 0.55,
        "shimmer_speed": 3.5, "tex_scale": 1.4, "base_alpha": 0.96, "tint_mix": 0.42,
    })
    var count := mini(18, int(layer.get("count", 18)))
    for i in count:
        var shard := MeshInstance3D.new()
        var is_gold := i % 2 == 0
        if custom_sh_frag != null and custom_claw_frag != null:
            if i % 3 == 0:
                shard.mesh = custom_sh_frag
                shard.scale = Vector3(rng.randf_range(0.32, 0.48), rng.randf_range(0.28, 0.42), rng.randf_range(0.32, 0.48)) * s
            else:
                shard.mesh = custom_claw_frag
                shard.scale = Vector3(rng.randf_range(0.22, 0.36), rng.randf_range(0.22, 0.36), rng.randf_range(0.24, 0.38)) * s
            shard.material_override = frag_sh
            _set_inst_tint(shard, Color("#F2B838") if is_gold else Color("#78A4D8"))
        else:
            var bm := BoxMesh.new()
            var w := rng.randf_range(0.42, 0.68) * s
            var h := rng.randf_range(0.36, 0.60) * s
            bm.size = Vector3(w, h, 0.12 * s)
            shard.mesh = bm
            shard.material_override = gold_mat if is_gold else steel_mat
            _set_inst_tint(shard, Color("#FFD25A") if is_gold else Color("#D8ECFF"))
        shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(shard)
        var ang := (TAU * float(i) / float(count)) + rng.randf_range(-0.22, 0.22)
        shard.position = Vector3(cos(ang) * 0.45, rng.randf_range(1.1, 2.0), sin(ang) * 0.45)
        shard.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
        var vh := rng.randf_range(3.6, 7.2) * s
        var vy := rng.randf_range(5.2, 8.8)
        ctrl.shards.append({
            "node": shard,
            "vel": Vector3(cos(ang) * vh, vy, sin(ang) * vh),
            "spin": Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)),
        })
    ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.62, "tex": K_SPARK_01, "size": 0.36, "shape": "sphere", "radius": 0.8, "direction": Vector3.UP, "spread": 135.0, "vel_min": 4.2, "vel_max": 9.0, "pos": Vector3(0, 1.2, 0)}, Color("#FFE278")))
    ctrl.refresh_geoms()
    return ctrl

# 3. KHIÊN THÁCH ĐẤU: vòng khiêu khích đỏ-vàng 6m + dấu "!" trên đầu địch + mũi tên kéo về phía người chơi
class _TauntMarkFx extends SkillFxNode:
    var arrows: Array[Dictionary] = []
    var marks: Array[Dictionary] = []
    var ring_pulse: Node3D = null
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if ring_pulse != null and is_instance_valid(ring_pulse):
            var p := fmod(t * 1.4, 1.0)
            var sc := lerpf(1.0, 0.22, p)
            ring_pulse.scale = Vector3(sc, 1.0, sc)
        for m: Dictionary in marks:
            var node: Node3D = m["node"]
            if not is_instance_valid(node):
                continue
            var base_p: Vector3 = m["base"]
            var enemy_ref: WeakRef = m.get("enemy_ref", null)
            if enemy_ref != null:
                var en := enemy_ref.get_ref() as Node3D
                if en != null and is_instance_valid(en) and en.is_inside_tree():
                    base_p = en.global_position - global_position + Vector3(0.0, 3.05, 0.0)
            node.position = base_p + Vector3(0.0, sin(t * 7.5 + float(m["phase"])) * 0.16, 0.0)
            node.rotation.y = t * 2.2
        for a: Dictionary in arrows:
            var node: Node3D = a["node"]
            if not is_instance_valid(node):
                continue
            var p_from: Vector3 = a["from"]
            var p_to: Vector3 = a["to"]
            var u := fmod(t * 1.55 + float(a["phase"]), 1.0)
            node.position = p_from.lerp(p_to, u)
            var sc := sin(u * PI)
            node.scale = Vector3.ONE * lerpf(0.45, 1.15, sc)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_exclamation_node(red_mat: Material, gold_mat: Material, s: float) -> Node3D:
    var root := Node3D.new()
    var bar := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.24 * s, 0.82 * s, 0.24 * s)
    bar.mesh = bm
    bar.material_override = red_mat
    bar.position = Vector3(0.0, 0.52 * s, 0.0)
    bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(bar)
    var dot := MeshInstance3D.new()
    var dm := SphereMesh.new()
    dm.radius = 0.16 * s
    dm.height = 0.32 * s
    dot.mesh = dm
    dot.material_override = gold_mat
    dot.position = Vector3(0.0, -0.05 * s, 0.0)
    dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(dot)
    var halo := MeshInstance3D.new()
    halo.mesh = _build_ring_mesh(0.32 * s, 0.44 * s, 16)
    halo.material_override = gold_mat
    halo.rotation.x = PI * 0.5
    halo.position = Vector3(0.0, 0.32 * s, 0.0)
    halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(halo)
    return root

static func _build_chevron_arrow(mat: Material, s: float) -> Node3D:
    var root := Node3D.new()
    for sgn: float in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.14 * s, 0.09 * s, 0.56 * s)
        arm.mesh = bm
        arm.material_override = mat
        arm.position = Vector3(sgn * 0.16 * s, 0.0, 0.14 * s)
        arm.rotation.y = sgn * deg_to_rad(36.0)
        arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(arm)
    return root

static func _spawn_taunt_mark(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _TauntMarkFx.new()
    ctrl.lifetime = life if life > 0.0 else 2.6
    ctrl.grow_time = 0.12
    ctrl.start_scale = 0.7
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation = Vector3.ZERO
    var radius := float(layer.get("radius", 5.8)) * s
    var red_col := Color(str(layer.get("red_color", "#FF3B2F")))
    var gold_col := color
    var red_mat := _make_fx_mat(red_col, 0.94, true)
    var gold_mat := _make_fx_mat(gold_col, 0.92, true)
    var solid_red := _make_fx_mat(red_col, 0.96, false)
    ctrl.fade_mats = [
        {"mat": red_mat, "alpha": 0.94},
        {"mat": gold_mat, "alpha": 0.92},
        {"mat": solid_red, "alpha": 0.96},
    ]
    # Vòng khiêu khích đỏ-vàng 6m trên đất
    var outer := MeshInstance3D.new()
    outer.mesh = _build_ring_mesh(radius * 0.90, radius, 48)
    outer.material_override = red_mat
    outer.position = Vector3(0.0, 0.07, 0.0)
    outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(outer)
    var inner := MeshInstance3D.new()
    inner.mesh = _build_ring_mesh(radius * 0.80, radius * 0.88, 48)
    inner.material_override = gold_mat
    inner.position = Vector3(0.0, 0.09, 0.0)
    inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(inner)
    var pulse := MeshInstance3D.new()
    pulse.mesh = _build_ring_mesh(radius * 0.84, radius * 0.96, 40)
    pulse.material_override = red_mat
    pulse.position = Vector3(0.0, 0.11, 0.0)
    pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(pulse)
    ctrl.ring_pulse = pulse
    # Tìm các kẻ địch trong bán kính 6m để gắn dấu "!" + mũi tên kéo về người chơi
    var targets: Array[Dictionary] = []
    if parent.is_inside_tree():
        for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
            if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                var pos_rel := (e as Node3D).global_position - at
                if pos_rel.length() <= radius + 1.2:
                    targets.append({"rel": pos_rel, "ref": weakref(e)})
    # Luôn có thêm mũi tên kéo quanh vòng tròn để thấy rõ hướng khiêu khích ngay cả khi ít địch
    for i in 8:
        var ang := yaw + TAU * float(i) / 8.0
        var from_p := Vector3(sin(ang) * radius * 0.92, 0.45, -cos(ang) * radius * 0.92)
        var to_p := Vector3(sin(ang) * 0.95, 0.45, -cos(ang) * 0.95)
        var arr := _build_chevron_arrow(red_mat if i % 2 == 0 else gold_mat, s * 1.1)
        arr.position = from_p
        arr.rotation.y = atan2(-(to_p.x - from_p.x), -(to_p.z - from_p.z))
        ctrl.add_child(arr)
        ctrl.arrows.append({"node": arr, "from": from_p, "to": to_p, "phase": float(i % 2) * 0.5})
    if targets.is_empty():
        for ang_deg: float in [-28.0, 0.0, 28.0]:
            var a := yaw + deg_to_rad(ang_deg)
            targets.append({"rel": Vector3(sin(a) * 3.8, 0.0, -cos(a) * 3.8), "ref": null})
    for idx in targets.size():
        var td: Dictionary = targets[idx]
        var rel: Vector3 = td["rel"]
        var ex := _build_exclamation_node(solid_red, gold_mat, s * 1.48)
        var mark_base := Vector3(rel.x, 3.05, rel.z)
        ex.position = mark_base
        ctrl.add_child(ex)
        ctrl.marks.append({"node": ex, "base": mark_base, "enemy_ref": td["ref"], "phase": float(idx) * 1.1})
        # 2 mũi tên đỏ-vàng kéo trực tiếp từ địch về phía hiệp sĩ
        var from_e := Vector3(rel.x, 1.25, rel.z)
        var to_c := Vector3(0.0, 1.05, 0.0)
        for k in 2:
            var arr := _build_chevron_arrow(red_mat if k == 0 else gold_mat, s * 1.35)
            arr.position = from_e
            if from_e.distance_squared_to(to_c) > 0.05:
                arr.rotation.y = atan2(-(to_c.x - from_e.x), -(to_c.z - from_e.z))
            ctrl.add_child(arr)
            ctrl.arrows.append({"node": arr, "from": from_e, "to": to_c, "phase": float(k) * 0.5})
    return ctrl

# 4. CHIẾN MÃ ÁNH SÁNG (Horse_White.gltf đứng 4 chân nằm ngang, đầu −Z, lặp Gallop, tô khối 3D ánh sáng vàng)
class _LightMountFx extends SkillFxNode:
    var follow_ref: WeakRef = null
    var follow_offset := Vector3(1.05, 0.0, -0.85)
    var follow_time := 0.55
    var gallop_speed := 10.5
    var gallop_dir := Vector3.FORWARD
    var curve_rate := -0.55
    var fade_mats: Array[Dictionary] = []
    var sparks: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null and t <= follow_time:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                var desired := host.global_position + Basis(Vector3.UP, host.rotation.y) * follow_offset
                global_position = global_position.lerp(desired, clampf(14.0 * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y - deg_to_rad(20.0), clampf(14.0 * delta, 0.0, 1.0))
                gallop_dir = Basis(Vector3.UP, rotation.y) * Vector3.FORWARD
        else:
            rotation.y += curve_rate * delta
            gallop_dir = Basis(Vector3.UP, rotation.y) * Vector3.FORWARD
            global_position += gallop_dir * gallop_speed * delta
        for sp: Dictionary in sparks:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var u := fmod(t * 2.8 + float(sp["phase"]), 1.0)
            node.position = Vector3(float(sp["x"]), lerpf(0.10, 0.52, u), lerpf(0.35, 2.4, u))
            node.scale = Vector3.ONE * lerpf(1.0, 0.15, u)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_light_mount(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _LightMountFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.5
    ctrl.grow_time = 0.12
    ctrl.start_scale = 0.78
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.74))
    ctrl.follow_time = float(layer.get("follow_time", 0.42))
    ctrl.gallop_speed = float(layer.get("travel", 8.5))
    ctrl.gallop_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var horse_path := "res://assets/quaternius/animals/Horse_White.gltf"
    var packed := load(horse_path) as PackedScene
    if packed != null:
        var horse := packed.instantiate() as Node3D
        # Horse_White.gltf gốc cao ~4.8m -> scale 0.62 cho chiều cao ~2.4m (cao hơn hiệp sĩ 1.77m), 4 chân chạm đất, đầu −Z
        var base_mat := _setup_animal_spirit(horse, horse_path, color, "Gallop", 1.75, 0.88)
        ctrl.fade_mats.append({"mat": base_mat, "alpha": 0.88})
        var hs := clampf(float(layer.get("horse_scale", 0.72)), 0.65, 0.74) * s
        horse.scale = Vector3.ONE * hs
        ctrl.add_child(horse)
    # Vầng sáng chạm đất dưới 4 vó ngựa để thấy rõ ngựa chạy trên mặt đất
    var hoof_mat := _make_fx_mat(Color("#FFD56A"), 0.55, true)
    ctrl.fade_mats.append({"mat": hoof_mat, "alpha": 0.55})
    var hoof_ring := MeshInstance3D.new()
    var hrm := TorusMesh.new()
    hrm.inner_radius = 0.65 * s
    hrm.outer_radius = 1.05 * s
    hrm.rings = 16
    hoof_ring.mesh = hrm
    hoof_ring.material_override = hoof_mat
    hoof_ring.position = Vector3(0.0, 0.06, 0.1)
    hoof_ring.scale = Vector3(0.85, 0.2, 1.35)
    hoof_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(hoof_ring)
    # Hai dải ánh sáng mảnh hai bên sườn + tia vó ngựa
    var trail_mat := _make_fx_mat(Color("#FFE07A"), 0.65, true)
    ctrl.fade_mats.append({"mat": trail_mat, "alpha": 0.65})
    for side_x: float in [-0.58, 0.58]:
        var rib := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.05 * s, 0.18 * s, 2.2 * s)
        rib.mesh = bm
        rib.material_override = trail_mat
        rib.position = Vector3(side_x * s, 0.85 * s, 0.55 * s)
        rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(rib)
    var spark_m := SphereMesh.new()
    spark_m.radius = 0.11 * s
    spark_m.height = 0.22 * s
    for i in 10:
        var sp := MeshInstance3D.new()
        sp.mesh = spark_m
        sp.material_override = trail_mat
        sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(sp)
        ctrl.sparks.append({"node": sp, "x": (-0.38 if i % 2 == 0 else 0.38) * s, "phase": float(i) / 10.0})
    if bool(layer.get("follow", true)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = _vec(layer.get("offset", [1.05, 0.0, -0.85]))
    return ctrl

# 5. PHÁO ĐÀI BẤT KHẢ XÂM / THÀNH TRÌ AETHER / VÙNG PHÁO ĐÀI (tường đá-thép, cột, mái vòm khiên, cờ, khiên góc)
class _FortressFx extends SkillFxNode:
    var walls_holder: Node3D = null
    var dome_node: Node3D = null
    var banners: Array[Node3D] = []
    var embers: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var rise_u := 1.0 - pow(1.0 - clampf(t / 0.32, 0.0, 1.0), 3.0)
        if walls_holder != null and is_instance_valid(walls_holder):
            walls_holder.scale = Vector3(1.0, lerpf(0.05, 1.0, rise_u), 1.0)
        if dome_node != null and is_instance_valid(dome_node):
            dome_node.rotation.y = t * 0.25
        for idx in banners.size():
            var b: Node3D = banners[idx]
            if is_instance_valid(b):
                b.rotation.z = sin(t * 4.2 + float(idx)) * 0.09
        for em: Dictionary in embers:
            var node: Node3D = em["node"]
            if not is_instance_valid(node):
                continue
            var u := fmod(t * 0.85 + float(em["phase"]), 1.0)
            var base_p: Vector3 = em["base"]
            node.position = base_p + Vector3(sin(t * 3.0 + float(em["phase"]) * 6.0) * 0.18, u * 2.4, 0.0)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_fortress(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _FortressFx.new()
    var mode := str(layer.get("mode", "citadel"))
    ctrl.lifetime = life if life > 0.0 else (8.0 if mode == "citadel" else 5.0)
    ctrl.grow_time = 0.05
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.84))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var radius := float(layer.get("radius", 4.6 if mode == "citadel" else 3.6)) * s
    var stone_mat := _make_fx_mat(Color("#7C8594") if mode != "aether_bastion" else Color("#5FA8E8"), 0.94, false)
    var gold_mat := _make_fx_mat(color, 0.95, false)
    var glow_mat := _make_fx_mat(Color("#FFF2B8"), 0.82, true)
    var dome_mat := _make_fx_mat(color.lightened(0.25), 0.16, true)
    var banner_mat := _make_fx_mat(Color("#D83B2D") if mode == "banner_camp" else Color("#F5C443"), 0.94, false)
    ctrl.fade_mats = [
        {"mat": stone_mat, "alpha": 0.94},
        {"mat": gold_mat, "alpha": 0.95},
        {"mat": glow_mat, "alpha": 0.82},
        {"mat": dome_mat, "alpha": 0.16},
        {"mat": banner_mat, "alpha": 0.94},
    ]
    var holder := Node3D.new()
    ctrl.add_child(holder)
    ctrl.walls_holder = holder
    # Vòng nền thành trì
    var base_ring := MeshInstance3D.new()
    base_ring.mesh = _build_ring_mesh(radius * 0.88, radius * 1.06, 40)
    base_ring.material_override = glow_mat
    base_ring.position = Vector3(0.0, 0.06, 0.0)
    base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(base_ring)
    if mode == "citadel" or mode == "aether_bastion":
        var custom_citadel := _load_custom_vfx_mesh(GLB_KNIGHT_CITADEL)
        if custom_citadel != null:
            var cit_mi := MeshInstance3D.new()
            cit_mi.mesh = custom_citadel
            cit_mi.scale = Vector3(radius, radius * (0.95 if mode == "citadel" else 0.78), radius)
            cit_mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
                "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
                "glow": 0.52, "vein_glow": 0.42, "rim_power": 2.1, "rim_glow": 0.65,
                "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.96, "tint_mix": 0.24,
            })
            cit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(cit_mi, Color("#FFD658") if mode == "citadel" else Color("#68B4FF"))
            holder.add_child(cit_mi)
            for i in 4:
                var a0 := TAU * float(i) / 4.0
                var sh := _build_heraldic_shield_node(0.95, 1.15, gold_mat, glow_mat, glow_mat)
                sh.position = Vector3(sin(a0) * (radius + 0.36), 1.35, -cos(a0) * (radius + 0.36))
                sh.rotation.y = -a0
                holder.add_child(sh)
        else:
            var sides := 8
            var seg_w := 2.0 * radius * sin(PI / float(sides)) * 0.86
            var wall_h := 1.45 if mode == "citadel" else 1.25
            for i in sides:
                var a0 := TAU * float(i) / float(sides)
                var pil := MeshInstance3D.new()
                var pm := BoxMesh.new()
                pm.size = Vector3(0.55, wall_h + 0.95, 0.55)
                pil.mesh = pm
                pil.material_override = stone_mat
                pil.position = Vector3(sin(a0) * radius, (wall_h + 0.95) * 0.5, -cos(a0) * radius)
                pil.rotation.y = -a0
                holder.add_child(pil)
        # Mái vòm khiên trong suốt + 2 vòng gân sáng
        var dome_holder := Node3D.new()
        ctrl.add_child(dome_holder)
        ctrl.dome_node = dome_holder
        var hemi := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = radius * 0.96
        sm.height = radius * 1.15
        sm.is_hemisphere = true
        sm.radial_segments = 16
        sm.rings = 8
        hemi.mesh = sm
        hemi.material_override = dome_mat
        hemi.position = Vector3(0.0, 0.4, 0.0)
        hemi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        dome_holder.add_child(hemi)
        for h_frac: float in [0.42, 0.72]:
            var rr := radius * 0.95 * cos(h_frac * PI * 0.45)
            var yy := 0.4 + radius * 1.15 * sin(h_frac * PI * 0.45) * 0.55
            var rib := MeshInstance3D.new()
            rib.mesh = _build_ring_mesh(rr - 0.07, rr + 0.07, 24)
            rib.material_override = glow_mat
            rib.position = Vector3(0.0, yy, 0.0)
            rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            dome_holder.add_child(rib)
        ctrl.refresh_geoms()
    else:
        # mode == "banner_camp" (Vùng Pháo Đài): cắm cờ chiến uy nghi với đỉnh giáo vàng + 4 khiên huy hiệu + tia lửa thiêu đốt
        var pole := MeshInstance3D.new()
        var pom := CylinderMesh.new()
        pom.top_radius = 0.075
        pom.bottom_radius = 0.095
        pom.height = 4.2
        pole.mesh = pom
        pole.material_override = gold_mat
        pole.position = Vector3(0.0, 2.1, 0.0)
        pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(pole)
        var finial_mesh := _load_custom_vfx_mesh(GLB_KNIGHT_SPEAR)
        if finial_mesh != null:
            var fin := MeshInstance3D.new()
            fin.mesh = finial_mesh
            fin.scale = Vector3(0.75, 0.75, 0.95)
            fin.rotation.x = PI * 0.5
            fin.position = Vector3(0.0, 4.05, 0.0)
            fin.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
                "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
                "glow": 0.52, "vein_glow": 0.42, "rim_power": 2.1, "rim_glow": 0.65,
                "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.96, "tint_mix": 0.25,
            })
            fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(fin, Color("#FFD658"))
            holder.add_child(fin)
        var xbar := MeshInstance3D.new()
        var xbm := CylinderMesh.new()
        xbm.top_radius = 0.045
        xbm.bottom_radius = 0.045
        xbm.height = 1.68
        xbar.mesh = xbm
        xbar.material_override = gold_mat
        xbar.rotation.z = PI * 0.5
        xbar.position = Vector3(0.82, 3.98, 0.0)
        xbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(xbar)
        var flag_root := Node3D.new()
        flag_root.position = Vector3(0.0, 3.45, 0.0)
        holder.add_child(flag_root)
        var flag := MeshInstance3D.new()
        var fm := BoxMesh.new()
        fm.size = Vector3(1.52, 1.02, 0.05)
        flag.mesh = fm
        flag.material_override = banner_mat
        flag.position = Vector3(0.78, 0.0, 0.0)
        flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        flag_root.add_child(flag)
        var emblem := MeshInstance3D.new()
        var em_b := BoxMesh.new()
        em_b.size = Vector3(0.18, 0.62, 0.08)
        emblem.mesh = em_b
        emblem.material_override = gold_mat
        emblem.position = Vector3(0.78, 0.0, 0.0)
        emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        flag_root.add_child(emblem)
        var emblem_h := MeshInstance3D.new()
        var em_bh := BoxMesh.new()
        em_bh.size = Vector3(0.46, 0.16, 0.08)
        emblem_h.mesh = em_bh
        emblem_h.material_override = gold_mat
        emblem_h.position = Vector3(0.78, 0.10, 0.0)
        emblem_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        flag_root.add_child(emblem_h)
        ctrl.banners.append(flag_root)
        for i in 4:
            var ang := TAU * float(i) / 4.0 + PI * 0.25
            var sh := _build_heraldic_shield_node(0.95, 1.18, stone_mat, gold_mat, glow_mat)
            sh.position = Vector3(sin(ang) * radius * 0.88, 0.85, -cos(ang) * radius * 0.88)
            sh.rotation.y = -ang
            holder.add_child(sh)
        var fire_mat := _make_fx_mat(Color("#FF8A2B"), 0.9, true)
        ctrl.fade_mats.append({"mat": fire_mat, "alpha": 0.9})
        var em_m := SphereMesh.new()
        em_m.radius = 0.14
        em_m.height = 0.28
        for i in 16:
            var ang := TAU * float(i) / 16.0
            var r_e := radius * (0.35 + 0.55 * float(i % 3) / 2.0)
            var em := MeshInstance3D.new()
            em.mesh = em_m
            em.material_override = fire_mat
            var bp := Vector3(sin(ang) * r_e, 0.2, -cos(ang) * r_e)
            em.position = bp
            em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(em)
            ctrl.embers.append({"node": em, "base": bp, "phase": float(i) / 16.0})
    return ctrl

# 6. HỆ THỐNG GIÁO / THƯƠNG 3D (thrust, vortex, boomerang, dash_flick, v_dash, rain, barrage, dragon)
class _SpearFx extends SkillFxNode:
    var mode := "thrust"
    var items: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []
    var trail_node: Node3D = null
    var spear_main: Node3D = null
    var distance := 14.0
    var caster_ref: WeakRef = null
    var dragon_segs: Array[Node3D] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if mode == "thrust":
            var u := clampf(t / maxf(lifetime * 0.45, 0.08), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 3.0)
            if spear_main != null and is_instance_valid(spear_main):
                spear_main.position.z = lerpf(-0.2, -distance * 0.55, ease_u)
                spear_main.scale = Vector3(1.48, 1.48, lerpf(0.45, 1.25, ease_u))
            for item: Dictionary in items:
                var node: Node3D = item["node"]
                if is_instance_valid(node):
                    var ru := clampf((t - float(item["delay"])) / 0.28, 0.0, 1.0)
                    node.visible = t >= float(item["delay"])
                    node.scale = Vector3.ONE * lerpf(0.55, 1.85, ru)
        elif mode == "vortex":
            for item: Dictionary in items:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                if bool(item.get("is_ribbon", false)):
                    node.rotation.y = float(item["ang"]) + float(item["spd"]) * t
                    continue
                var ang: float = float(item["ang"]) + float(item["spd"]) * t
                var r: float = float(item["r"])
                var y: float = float(item["y"]) + sin(t * 4.0 + float(item["ang"])) * 0.22
                node.position = Vector3(cos(ang) * r, y, sin(ang) * r)
                node.rotation.y = -ang + PI * 0.5
        elif mode == "boomerang":
            var u := clampf(t / maxf(lifetime, 0.2), 0.0, 1.0)
            var z_pos := 0.0
            var x_off := 0.0
            var yaw_spin := 0.0
            if u < 0.46:
                var f := 1.0 - pow(1.0 - (u / 0.46), 1.8)
                z_pos = -lerpf(0.6, distance, f)
                yaw_spin = 0.0
            elif u < 0.56:
                var b := (u - 0.46) / 0.10
                z_pos = -distance - sin(b * PI) * 0.8
                x_off = sin(b * PI) * 1.35
                yaw_spin = lerpf(0.0, PI, b)
            else:
                var r_u := (u - 0.56) / 0.44
                var ease_r := r_u * r_u * (3.0 - 2.0 * r_u)
                z_pos = -lerpf(distance, 0.5, ease_r)
                x_off = sin(r_u * PI) * 0.65
                yaw_spin = PI
            if spear_main != null and is_instance_valid(spear_main):
                spear_main.position = Vector3(x_off, 1.15, z_pos)
                spear_main.rotation.y = yaw_spin
                spear_main.rotation.z = t * 14.0
            if trail_node != null and is_instance_valid(trail_node):
                var tr_len := maxf(0.4, absf(z_pos))
                trail_node.scale = Vector3(1.0, 1.0, tr_len)
                trail_node.position = Vector3(x_off * 0.3, 1.15, z_pos * 0.5)
        elif mode == "dash_flick":
            var u := clampf(t / maxf(lifetime * 0.72, 0.15), 0.0, 1.0)
            if spear_main != null and is_instance_valid(spear_main):
                var z_pos := -lerpf(0.5, distance, u)
                var flick_y := 1.05 + (pow((u - 0.65) / 0.35, 2.0) * 1.85 if u > 0.65 else 0.0)
                spear_main.position = Vector3(0.0, flick_y, z_pos)
                spear_main.rotation.x = deg_to_rad(lerpf(0.0, 48.0, clampf((u - 0.6) / 0.4, 0.0, 1.0)))
                spear_main.rotation.z = t * 10.0
            for item: Dictionary in items:
                var node: Node3D = item["node"]
                if is_instance_valid(node):
                    var ru := clampf((t - float(item["delay"])) / 0.25, 0.0, 1.0)
                    node.visible = t >= float(item["delay"])
                    node.rotation.z = t * 9.0
                    node.scale = Vector3.ONE * lerpf(0.5, 1.35, ru)
        elif mode == "v_dash":
            var leg1_t := lifetime * 0.38
            var leg2_t := lifetime * 0.76
            for item: Dictionary in items:
                var node: Node3D = item["node"]
                if not is_instance_valid(node):
                    continue
                var kind: String = str(item["kind"])
                if kind == "leg1_beam":
                    var u1 := clampf(t / maxf(leg1_t, 0.1), 0.0, 1.0)
                    node.scale = Vector3(1.0, 1.0, lerpf(0.05, 1.0, u1))
                elif kind == "leg2_beam":
                    if t < leg1_t * 0.75:
                        node.visible = false
                    else:
                        node.visible = true
                        var u2 := clampf((t - leg1_t * 0.75) / maxf(leg2_t - leg1_t * 0.75, 0.1), 0.0, 1.0)
                        node.scale = Vector3(1.0, 1.0, lerpf(0.05, 1.0, u2))
                elif kind == "spear1":
                    var u1 := clampf(t / maxf(leg1_t, 0.1), 0.0, 1.0)
                    var p0: Vector3 = item["p0"]
                    var p1: Vector3 = item["p1"]
                    node.position = p0.lerp(p1, u1)
                    node.visible = t <= leg1_t + 0.22
                elif kind == "spear2":
                    if t < leg1_t * 0.75:
                        node.visible = false
                    else:
                        node.visible = true
                        var u2 := clampf((t - leg1_t * 0.75) / maxf(leg2_t - leg1_t * 0.75, 0.1), 0.0, 1.0)
                        var p0: Vector3 = item["p0"]
                        var p1: Vector3 = item["p1"]
                        node.position = p0.lerp(p1, u2)
        elif mode == "rain":
            for item: Dictionary in items:
                var sp: Node3D = item["spear"]
                var scar: Node3D = item["scar"]
                var lt := t - float(item["delay"])
                if lt < 0.0:
                    if is_instance_valid(sp):
                        sp.visible = false
                    if is_instance_valid(scar):
                        scar.visible = false
                    continue
                var fall_dur: float = float(item["fall_dur"])
                var fu := clampf(lt / fall_dur, 0.0, 1.0)
                var p0: Vector3 = item["start"]
                var p1: Vector3 = item["end"]
                if is_instance_valid(sp):
                    sp.visible = true
                    sp.position = p0.lerp(p1, fu * fu)
                if is_instance_valid(scar):
                    scar.visible = fu >= 0.92
                    if scar.visible:
                        var su := clampf((lt - fall_dur * 0.92) / 0.22, 0.0, 1.0)
                        scar.scale = Vector3.ONE * lerpf(0.35, 1.25, su)
        elif mode == "barrage":
            for item: Dictionary in items:
                var sp: Node3D = item["node"]
                if not is_instance_valid(sp):
                    continue
                var lt := t - float(item["delay"])
                if lt < 0.0 or lt > 0.52:
                    sp.visible = false
                    continue
                sp.visible = true
                var u := clampf(lt / 0.36, 0.0, 1.0)
                var dir: Vector3 = item["dir"]
                var base_p: Vector3 = item["base"]
                sp.position = base_p + dir * lerpf(0.3, 6.2, u)
        elif mode == "dragon":
            var travel_d := 2.4 + distance * clampf(t / maxf(lifetime * 0.72, 0.2), 0.0, 1.0)
            for idx in dragon_segs.size():
                var seg: Node3D = dragon_segs[idx]
                if not is_instance_valid(seg):
                    continue
                var lag := float(idx) * 0.68
                var z_s := -(travel_d - lag)
                seg.visible = z_s < -0.15
                var wave_x := sin(t * 11.0 - float(idx) * 0.65) * 0.55
                var wave_y := 1.25 + cos(t * 9.0 - float(idx) * 0.55) * 0.35
                seg.position = Vector3(wave_x, wave_y, z_s)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_spear_fx(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _SpearFx.new()
    ctrl.mode = str(layer.get("mode", "thrust"))
    var def_life: float = float({"thrust": 0.42, "vortex": 3.0, "boomerang": 1.35, "dash_flick": 0.68, "v_dash": 0.95, "rain": 1.65, "barrage": 1.35, "dragon": 1.25}.get(ctrl.mode, 0.8))
    ctrl.lifetime = life if life > 0.0 else def_life
    ctrl.grow_time = 0.03
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.74))
    ctrl.distance = float(layer.get("distance", 5.2 if ctrl.mode == "thrust" else 13.5)) * s
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var core_col := Color(str(layer["color2"])) if layer.has("color2") else Color("#EEF8FF")
    var shaft_mat := _make_fx_mat(color.darkened(0.24), 0.96, false)
    var head_mat := _make_fx_mat(core_col, 0.98, true)
    var glow_mat := _make_fx_mat(color, 0.78, false)
    ctrl.fade_mats = [
        {"mat": shaft_mat, "alpha": 0.96},
        {"mat": head_mat, "alpha": 0.98},
        {"mat": glow_mat, "alpha": 0.78},
    ]
    if ctrl.mode == "thrust":
        var sp := _build_spear_node(ctrl.distance * 1.15, shaft_mat, head_mat, glow_mat)
        sp.scale = Vector3(1.48, 1.48, 1.18)
        sp.position = Vector3(float(layer.get("side_x", 0.0)), float(layer.get("height", 1.55)), -0.25)
        ctrl.add_child(sp)
        ctrl.spear_main = sp
        # Luồng tia năng lượng xuyên thẳng dài theo -Z để nhìn cực rõ từ camera trên cao
        var lance_beam := MeshInstance3D.new()
        var lbm := PlaneMesh.new()
        lbm.size = Vector2(1.45 * s, ctrl.distance * 1.25)
        lance_beam.mesh = lbm
        lance_beam.material_override = _get_shared_mat("spear_thrust_beam_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.3, "core_boost": 0.95,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 4.8, "edge_soft": 0.16, "head_fade": 0.12,
        })
        lance_beam.position = Vector3(float(layer.get("side_x", 0.0)), float(layer.get("height", 1.55)) - 0.1, -ctrl.distance * 0.62)
        _set_inst_tint(lance_beam, color)
        ctrl.add_child(lance_beam)
        for k in 4:
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(0.42 * s, 0.78 * s, 20)
            ring.material_override = head_mat if k % 2 == 0 else glow_mat
            ring.rotation.x = PI * 0.5
            ring.position = Vector3(float(layer.get("side_x", 0.0)), float(layer.get("height", 1.55)), -1.0 - float(k) * 1.45)
            ring.visible = false
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(ring)
            ctrl.items.append({"node": ring, "delay": float(k) * 0.035})
        ctrl.add_child(_make_cpu_particles({"amount": 18, "lifetime": 0.42, "tex": K_SPARK_01, "size": 0.3, "shape": "box", "extents": Vector3(0.4, 0.25, ctrl.distance * 0.5), "direction": Vector3(0, 0.2, -1), "spread": 25.0, "vel_min": 4.0, "vel_max": 9.0, "pos": Vector3(float(layer.get("side_x", 0.0)), 1.45, -ctrl.distance * 0.5)}, core_col))
        ctrl.refresh_geoms()
    elif ctrl.mode == "vortex":
        # Thương cắm thẳng ở tâm cột lốc + cột gió xoáy shader (KHÔNG trụ đặc phẳng) + 12 ngọn giáo lớn xoay cao
        var center_sp := _build_spear_node(5.2 * s, shaft_mat, head_mat, glow_mat)
        center_sp.scale = Vector3(1.8, 1.8, 1.0)
        center_sp.rotation.x = -PI * 0.5
        center_sp.position = Vector3(0.0, 5.1 * s, 0.0)
        ctrl.add_child(center_sp)
        var funnel_mat := _get_shared_mat("spear_vortex_funnel_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 1.85, "core_boost": 0.75,
            "scroll_dir": Vector2(1.2, 0.7), "scroll_speed": 3.4, "edge_soft": 0.14, "head_fade": 0.18, "distort_strength": 0.1,
        })
        for fi in 2:
            var funnel := MeshInstance3D.new()
            funnel.mesh = _make_band_mesh((0.85 + float(fi) * 0.55) * s, (2.45 + float(fi) * 0.75) * s, 5.4 * s, 28, 3.2 if fi == 0 else -2.6)
            funnel.material_override = funnel_mat
            funnel.position = Vector3(0.0, 0.15, 0.0)
            _set_inst_tint(funnel, color if fi == 0 else core_col)
            ctrl.add_child(funnel)
            ctrl.items.append({"node": funnel, "ang": float(fi), "spd": 4.5 if fi == 0 else -3.8, "is_ribbon": true})
        var base_ring := MeshInstance3D.new()
        base_ring.mesh = _make_ground_quad(6.4 * s)
        base_ring.material_override = _get_shared_mat("spear_vortex_base_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.65, "spin": 2.4, "distort_strength": 0.08, "noise_scroll": 1.0,
        })
        base_ring.position = Vector3(0.0, 0.08, 0.0)
        _set_inst_tint(base_ring, color)
        ctrl.add_child(base_ring)
        var spear_count := maxi(12, int(layer.get("count", 12)))
        for i in spear_count:
            var ang := TAU * float(i) / float(spear_count)
            var frac := float(i % 4) / 3.0
            var r := lerpf(1.65, 3.35, frac) * s
            var y := lerpf(1.25, 4.65, frac) * s
            var sp := _build_spear_node(3.4 * s, shaft_mat, head_mat, glow_mat)
            sp.scale = Vector3(1.85, 1.85, 1.0)
            sp.rotation.x = deg_to_rad(-28.0)
            sp.position = Vector3(cos(ang) * r, y, sin(ang) * r)
            ctrl.add_child(sp)
            ctrl.items.append({"node": sp, "ang": ang, "r": r, "y": y, "spd": 5.6 + frac * 2.0})
        for k in 3:
            var rb := MeshInstance3D.new()
            rb.mesh = _build_ring_mesh((1.4 + float(k) * 0.65) * s, (1.72 + float(k) * 0.65) * s, 28)
            rb.material_override = head_mat
            rb.position = Vector3(0.0, (0.95 + float(k) * 1.45) * s, 0.0)
            rb.rotation.x = deg_to_rad(12.0 if k % 2 == 0 else -12.0)
            rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(rb)
            ctrl.items.append({"node": rb, "ang": float(k) * 1.2, "spd": -7.5 if k % 2 == 0 else 8.5, "is_ribbon": true})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.95, "one_shot": false, "tex": K_SPARK_01, "size": 0.3, "shape": "ring", "radius": 2.6 * s, "inner_radius": 0.9 * s, "ring_height": 3.5 * s, "direction": Vector3.UP, "spread": 25.0, "vel_min": 1.8, "vel_max": 4.2, "tangential": 6.5, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.5, 0)}, core_col))
        ctrl.refresh_geoms()
    elif ctrl.mode == "boomerang":
        # MỘT ngọn giáo ánh sáng to bay thẳng ra rồi quay vòng về tay + vệt sáng dài
        var big_sp := _build_spear_node(3.4 * s, shaft_mat, head_mat, glow_mat)
        big_sp.scale = Vector3(1.5, 1.5, 1.15)
        big_sp.position = Vector3(0.0, 1.15, -0.6)
        ctrl.add_child(big_sp)
        ctrl.spear_main = big_sp
        var trail := MeshInstance3D.new()
        var tm := BoxMesh.new()
        tm.size = Vector3(0.32 * s, 0.14 * s, 1.0)
        trail.mesh = tm
        trail.material_override = glow_mat
        trail.position = Vector3(0.0, 1.15, -1.0)
        trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(trail)
        ctrl.trail_node = trail
    elif ctrl.mode == "dash_flick":
        var sp := _build_spear_node(4.6 * s, shaft_mat, head_mat, glow_mat)
        sp.scale = Vector3(1.48, 1.48, 1.2)
        sp.position = Vector3(0.0, 1.45, -0.5)
        ctrl.add_child(sp)
        ctrl.spear_main = sp
        # Ống gió xoắn ốc dài dọc quãng lao dùng shader vệt gió
        var spiral := MeshInstance3D.new()
        spiral.mesh = _make_band_mesh(1.35 * s, 0.55 * s, ctrl.distance * 0.92, 22, 5.2)
        spiral.material_override = _get_shared_mat("spear_dash_spiral_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.1, "core_boost": 0.85,
            "scroll_dir": Vector2(0.8, 1.2), "scroll_speed": 4.2, "edge_soft": 0.14, "head_fade": 0.14,
        })
        spiral.rotation.x = -PI * 0.5
        spiral.position = Vector3(0.0, 1.35, -0.4)
        _set_inst_tint(spiral, color)
        ctrl.add_child(spiral)
        # Vòng gió xoáy + vệt hất lên rực rỡ ở cuối cú lao
        for k in 5:
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(0.68 * s, 1.15 * s, 20)
            ring.material_override = head_mat if k % 2 == 0 else glow_mat
            ring.rotation.x = PI * 0.5
            ring.position = Vector3(0.0, 1.35, -1.0 - float(k) * (ctrl.distance / 5.5))
            ring.visible = false
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(ring)
            ctrl.items.append({"node": ring, "delay": float(k) * 0.045})
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.3, "shape": "box", "extents": Vector3(0.65, 0.35, ctrl.distance * 0.45), "direction": Vector3(0, 0.6, -0.4), "spread": 45.0, "vel_min": 3.0, "vel_max": 7.0, "pos": Vector3(0, 1.2, -ctrl.distance * 0.45)}, core_col))
        ctrl.refresh_geoms()
    elif ctrl.mode == "v_dash":
        # Hai đường lao đối xứng tạo CHỮ V khổng lồ rực rỡ dùng shader vệt gió (KHÔNG hộp phẳng)
        var p0 := Vector3(0.0, 1.35, -0.30)
        var p_apex := Vector3(-3.35 * s, 1.35, -5.85 * s)
        var p_end := Vector3(3.45 * s, 1.35, -0.55 * s)
        var ribbon_mat := _get_shared_mat("spear_vdash_ribbon_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.25, "core_boost": 0.92,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 4.4, "edge_soft": 0.20, "head_fade": 0.10, "distort_strength": 0.06,
        })
        for seg_idx in 2:
            var a_p := p0 if seg_idx == 0 else p_apex
            var b_p := p_apex if seg_idx == 0 else p_end
            var seg_v := b_p - a_p
            var seg_len := seg_v.length()
            var seg_yaw := atan2(-seg_v.x, -seg_v.z)
            var beam_holder := Node3D.new()
            beam_holder.position = a_p
            beam_holder.rotation.y = seg_yaw
            ctrl.add_child(beam_holder)
            var rib_top := MeshInstance3D.new()
            var rtm := PlaneMesh.new()
            rtm.size = Vector2(1.55 * s, seg_len)
            rib_top.mesh = rtm
            rib_top.material_override = ribbon_mat
            rib_top.position = Vector3(0.0, -0.1, -seg_len * 0.5)
            _set_inst_tint(rib_top, color if seg_idx == 0 else core_col)
            beam_holder.add_child(rib_top)
            var rib_g := MeshInstance3D.new()
            var rgm := PlaneMesh.new()
            rgm.size = Vector2(1.95 * s, seg_len)
            rib_g.mesh = rgm
            rib_g.material_override = ribbon_mat
            rib_g.position = Vector3(0.0, -1.22, -seg_len * 0.5)
            _set_inst_tint(rib_g, core_col if seg_idx == 0 else color)
            beam_holder.add_child(rib_g)
            ctrl.items.append({"node": beam_holder, "kind": "leg1_beam" if seg_idx == 0 else "leg2_beam"})
            var sp := _build_spear_node(3.8 * s, shaft_mat, head_mat, glow_mat)
            sp.scale = Vector3(1.9, 1.9, 1.1)
            sp.position = a_p
            sp.rotation.y = seg_yaw
            ctrl.add_child(sp)
            ctrl.items.append({"node": sp, "kind": "spear1" if seg_idx == 0 else "spear2", "p0": a_p, "p1": b_p})
        # Loé sáng tại đỉnh góc chữ V
        var apex_flare := _make_billboard_halo(2.8 * s, K_STAR_08, core_col, 2.2)
        apex_flare.position = p_apex
        ctrl.add_child(apex_flare)
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.6, "tex": K_SPARK_01, "size": 0.3, "shape": "sphere", "radius": 0.6, "direction": Vector3.UP, "spread": 120.0, "vel_min": 3.0, "vel_max": 6.5, "pos": p_apex}, core_col))
        ctrl.refresh_geoms()
    elif ctrl.mode == "rain":
        var rng := RandomNumberGenerator.new()
        rng.seed = int(hash(str(at.round()) + "spear_rain")) ^ int(Time.get_ticks_usec() & 0xFFFF)
        var count := int(layer.get("count", 30))
        var zone_r := float(layer.get("radius", 5.8)) * s
        var scar_mat := _make_fx_mat(core_col, 0.9, true)
        ctrl.fade_mats.append({"mat": scar_mat, "alpha": 0.9})
        for i in count:
            var ang := (TAU * float(i) / float(count)) + rng.randf_range(-0.25, 0.25)
            var rr := zone_r * sqrt(rng.randf_range(0.04, 1.0))
            var end_p := Vector3(cos(ang) * rr, 0.05, sin(ang) * rr)
            var start_p := end_p + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(9.5, 13.5), rng.randf_range(1.2, 2.2))
            var sp := _build_spear_node(2.8 * s, shaft_mat, head_mat, glow_mat)
            sp.position = start_p
            var fall_dir := (end_p - start_p).normalized()
            # Orient spear -Z along fall_dir
            var z_axis := -fall_dir
            var x_axis := Vector3.UP.cross(z_axis)
            if x_axis.length_squared() < 0.001:
                x_axis = Vector3.RIGHT
            x_axis = x_axis.normalized()
            var y_axis := z_axis.cross(x_axis).normalized()
            sp.basis = Basis(x_axis, y_axis, z_axis)
            sp.visible = false
            ctrl.add_child(sp)
            var scar := MeshInstance3D.new()
            scar.mesh = _build_ring_mesh(0.18 * s, 0.52 * s, 16)
            scar.material_override = scar_mat
            scar.position = Vector3(end_p.x, 0.07, end_p.z)
            scar.visible = false
            scar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(scar)
            ctrl.items.append({
                "spear": sp, "scar": scar, "start": start_p, "end": end_p,
                "delay": rng.randf_range(0.0, 0.58), "fall_dur": rng.randf_range(0.16, 0.26),
            })
    elif ctrl.mode == "barrage":
        var count := maxi(24, int(layer.get("count", 24)))
        for i in count:
            var frac := float(i % 6) / 5.0 - 0.5
            var ang := deg_to_rad(frac * 78.0 + (5.0 if i % 2 == 0 else -5.0))
            var sp := _build_spear_node(3.6 * s, shaft_mat, head_mat, glow_mat)
            sp.scale = Vector3(1.85, 1.85, 1.1)
            sp.rotation.y = ang
            var base_p := Vector3(sin(ang) * 0.55, 1.35 + float(i % 3) * 0.36, -0.45)
            sp.position = base_p
            sp.visible = false
            ctrl.add_child(sp)
            var dir := Vector3(-sin(ang), 0.0, -cos(ang))
            ctrl.items.append({"node": sp, "base": base_p, "dir": dir, "delay": float(i) * 0.036})
        var fan_q := MeshInstance3D.new()
        fan_q.mesh = _build_crescent_mesh(5.2 * s, 1.4 * s, 95.0, 20)
        fan_q.material_override = _get_shared_mat("spear_barrage_fan_sh", SH_SLASH, {
            "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.95, "scroll_speed": 4.0, "distort_strength": 0.07, "sweep": 0.0,
        })
        fan_q.position = Vector3(0.0, 1.35, -0.6)
        _set_inst_tint(fan_q, color)
        ctrl.add_child(fan_q)
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.3, "shape": "box", "extents": Vector3(2.2, 0.5, 2.5), "direction": Vector3(0, 0.2, -1), "spread": 40.0, "vel_min": 5.0, "vel_max": 10.0, "pos": Vector3(0, 1.4, -2.5)}, core_col))
        ctrl.refresh_geoms()
    elif ctrl.mode == "dragon":
        # Rồng gió xanh ngọc-vàng uốn lượn lao qua trận địa
        var dragon_sh := _get_shared_mat("custom_knight_dragon_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.34, "vein_glow": 0.36, "rim_power": 2.2, "rim_glow": 0.56,
            "shimmer_speed": 4.2, "tex_scale": 1.45, "base_alpha": 0.96, "tint_mix": 0.22,
        })
        var wind_body_mat := _get_shared_mat("dragon_wind_body_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "use_fresnel": true, "rim_power": 1.9,
            "intensity": 1.35, "core_boost": 0.45, "scroll_dir": Vector2(0.0, 1.2), "scroll_speed": 4.4,
            "edge_soft": 0.14, "head_fade": 0.12,
        })
        var seg_count := 12
        for i in seg_count:
            var seg := Node3D.new()
            var frac := float(i) / float(seg_count - 1)
            var rad := lerpf(0.68, 0.20, frac) * s
            var body := MeshInstance3D.new()
            if i == 0:
                # Đầu rồng gió 3D điêu khắc sắc nét kèm cặp sừng & bờm gió
                var custom_dh := _load_custom_vfx_mesh(GLB_KNIGHT_DRAGON_HEAD)
                if custom_dh != null:
                    body.mesh = custom_dh
                    body.scale = Vector3.ONE * (1.78 * s)
                    body.material_override = dragon_sh
                    _set_inst_tint(body, Color("#3CE8B8"))
                else:
                    var hm := BoxMesh.new()
                    hm.size = Vector3(1.1 * s, 0.78 * s, 1.45 * s)
                    body.mesh = hm
                    body.material_override = head_mat
            else:
                # Đốt thân rồng khí động học thuôn dài dọc trục -Z với shader luồng gió ngọc
                var cm := CylinderMesh.new()
                cm.top_radius = rad * 0.72
                cm.bottom_radius = rad * 1.06
                cm.height = rad * 2.45
                cm.radial_segments = 8
                cm.rings = 1
                body.mesh = cm
                body.rotation.x = PI * 0.5
                body.material_override = wind_body_mat
                _set_inst_tint(body, Color("#24D8A6").lerp(Color("#6CEBFF"), frac))
            body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            seg.add_child(body)
            if i % 2 == 1:
                var wr := MeshInstance3D.new()
                wr.mesh = _build_ring_mesh(rad * 1.08, rad * 1.48, 16)
                wr.material_override = glow_mat
                wr.rotation.x = PI * 0.5
                wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                seg.add_child(wr)
            seg.visible = false
            ctrl.add_child(seg)
            ctrl.dragon_segs.append(seg)
        ctrl.refresh_geoms()
    return ctrl

# 7. SÉT DÂY CHUYỀN (Mũi Giáo Xuyên Thấu · Sét Dây Chuyền)
class _ChainLightningFx extends SkillFxNode:
    var bolts: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var flicker := 0.72 + 0.28 * sin(t * 48.0)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a * flicker
        super._process(delta)

static func _add_jagged_bolt(parent: Node3D, a: Vector3, b: Vector3, mat_core: Material, mat_glow: Material, jag: float, rng: RandomNumberGenerator) -> void:
    var segs := 6
    var dir := b - a
    var side := dir.cross(Vector3.UP)
    if side.length_squared() < 0.01:
        side = Vector3.RIGHT
    side = side.normalized()
    var prev := a
    for i in range(1, segs + 1):
        var u := float(i) / float(segs)
        var off := Vector3.ZERO if i == segs else (side * rng.randf_range(-jag, jag) + Vector3.UP * rng.randf_range(-jag * 0.65, jag * 0.65))
        var cur := a.lerp(b, u) + off
        _add_vine_segment(parent, prev, cur, 0.115, mat_core)
        _add_vine_segment(parent, prev, cur, 0.28, mat_glow)
        prev = cur

static func _spawn_chain_lightning(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _ChainLightningFx.new()
    ctrl.lifetime = life if life > 0.0 else 0.55
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.55))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation = Vector3.ZERO
    var mat_core := _make_fx_mat(Color("#FFFFFF"), 0.98, true)
    var mat_glow := _make_fx_mat(color, 0.75, true)
    ctrl.fade_mats = [{"mat": mat_core, "alpha": 0.98}, {"mat": mat_glow, "alpha": 0.75}]
    var fwd := Basis(Vector3.UP, yaw) * Vector3.FORWARD
    var right := Basis(Vector3.UP, yaw) * Vector3.RIGHT
    var pts: Array[Vector3] = [Vector3(0.0, 1.15, 0.0) + fwd * 1.4]
    var found: Array[Node3D] = []
    if parent.is_inside_tree():
        for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
            if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                var d := (e as Node3D).global_position.distance_to(at)
                if d <= 9.5:
                    found.append(e as Node3D)
    found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
        return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
    for i in mini(4, found.size()):
        pts.append(found[i].global_position - at + Vector3(0.0, 1.1, 0.0))
    if pts.size() < 4:
        var fallbacks := [
            fwd * 3.8 + Vector3(0.0, 1.1, 0.0),
            fwd * 4.8 + right * 2.1 + Vector3(0.0, 1.1, 0.0),
            fwd * 5.2 - right * 2.2 + Vector3(0.0, 1.1, 0.0),
            fwd * 6.4 + right * 0.6 + Vector3(0.0, 1.1, 0.0),
        ]
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 1.0:
            fallbacks[0] = hit_pos - at + Vector3(0.0, 1.1, 0.0)
        for fp: Vector3 in fallbacks:
            if pts.size() >= 5:
                break
            pts.append(fp)
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(at.round()) + "chain_zap")) ^ int(Time.get_ticks_usec() & 0xFFFF)
    for i in range(pts.size() - 1):
        _add_jagged_bolt(ctrl, pts[i], pts[i + 1], mat_core, mat_glow, 0.45 * s, rng)
        _add_jagged_bolt(ctrl, pts[i], pts[i + 1], mat_core, mat_glow, 0.28 * s, rng)
        var flare := _make_billboard_halo(1.95 * s, K_STAR_08, color.lightened(0.3), 2.35)
        flare.position = pts[i + 1]
        ctrl.add_child(flare)
    ctrl.refresh_geoms()
    return ctrl

# 8. CHUỲ PHÁN XỬ + DẤU ẤN THÁNH GIÁ / BÚA VÀNG + VÒNG HỒI MÁU XANH-VÀNG
class _HolyMaceFx extends SkillFxNode:
    var heal_ring: Node3D = null
    var plus_motes: Array[Dictionary] = []
    var slam_arc: Node3D = null
    var fade_mats: Array[Dictionary] = []
    var heal_r := 4.0

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if slam_arc != null and is_instance_valid(slam_arc):
            var su := clampf(t / 0.24, 0.0, 1.0)
            slam_arc.rotation.x = deg_to_rad(lerpf(-78.0, 16.0, su * su))
        if heal_ring != null and is_instance_valid(heal_ring):
            var hu := 1.0 - pow(1.0 - clampf(t / 0.38, 0.0, 1.0), 2.5)
            var rr := lerpf(0.6, heal_r, hu)
            heal_ring.scale = Vector3(rr, 1.0, rr)
        for pm: Dictionary in plus_motes:
            var node: Node3D = pm["node"]
            if is_instance_valid(node):
                var base_p: Vector3 = pm["base"]
                node.position = base_p + Vector3(0.0, t * 1.45, 0.0)
                node.rotation.y = t * 2.4
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_holy_mace(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _HolyMaceFx.new()
    ctrl.lifetime = life if life > 0.0 else 0.95
    ctrl.grow_time = 0.06
    ctrl.start_scale = 0.8
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.65))
    ctrl.heal_r = float(layer.get("heal_radius", 3.8)) * s
    var forward_dist := float(layer.get("forward", 2.3))
    var target_p := at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -forward_dist)
    if bool(layer.get("use_hit", false)) and hit_pos.is_finite():
        target_p = hit_pos
    parent.add_child(ctrl)
    ctrl.global_position = target_p
    ctrl.rotation.y = yaw
    var gold_mat := _make_fx_mat(color, 0.98, true)
    var white_mat := _make_fx_mat(Color("#FFFCE0"), 0.98, true)
    var mace_crys := _get_shared_mat("holy_mace_crys_sh", SH_CRYSTAL, {
        "base_color": Color(1.0, 0.85, 0.32), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 2.25, "vein_glow": 1.65, "rim_power": 1.5, "height": 4.0,
    })
    ctrl.fade_mats = [{"mat": gold_mat, "alpha": 0.98}, {"mat": white_mat, "alpha": 0.98}]
    # Vòng phù văn thánh quang sắc nét + hố chấn động dưới điểm giáng búa
    var ground_rune := MeshInstance3D.new()
    ground_rune.mesh = _make_ground_quad(4.6 * s)
    ground_rune.material_override = _get_shared_mat("holy_mace_rune_sh", SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "procedural_mix": 0.28, "sides": 4,
        "intensity": 1.38, "spin": 0.35, "distort_strength": 0.04, "noise_scroll": 0.6, "fill": 0.06,
    })
    ground_rune.position = Vector3(0.0, 0.10, 0.0)
    _set_inst_tint(ground_rune, color)
    ctrl.add_child(ground_rune)
    var mace_wave := MeshInstance3D.new()
    mace_wave.mesh = _make_ground_quad(5.0 * s)
    mace_wave.material_override = _get_shared_mat("holy_mace_wave_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.15, "spin": -0.45, "distort_strength": 0.05, "noise_scroll": 0.7, "fill": 0.02,
    })
    mace_wave.position = Vector3(0.0, 0.08, 0.0)
    _set_inst_tint(mace_wave, Color("#FFE278"))
    ctrl.add_child(mace_wave)
    # Đầu búa/chuỳ thánh 3D điêu khắc đập mạnh từ trên xuống
    var arc_holder := Node3D.new()
    arc_holder.position = Vector3(0.0, 0.35, 1.35 * s)
    ctrl.add_child(arc_holder)
    var custom_mace := _load_custom_vfx_mesh(GLB_KNIGHT_MACE)
    if custom_mace != null:
        var mace_mi := MeshInstance3D.new()
        mace_mi.mesh = custom_mace
        mace_mi.scale = Vector3.ONE * (2.65 * s)
        mace_mi.position = Vector3(0.0, 0.12 * s, -1.35 * s)
        mace_mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.58, "vein_glow": 0.45, "rim_power": 2.0, "rim_glow": 0.75,
            "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.98, "tint_mix": 0.20,
        })
        mace_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(mace_mi, Color("#FFE066"))
        arc_holder.add_child(mace_mi)
    else:
        var mace_head := MeshInstance3D.new()
        var mhm := BoxMesh.new()
        mhm.size = Vector3(1.55 * s, 0.95 * s, 0.95 * s)
        mace_head.mesh = mhm
        mace_head.material_override = mace_crys
        mace_head.position = Vector3(0.0, 2.35 * s, -1.35 * s)
        _set_inst_tint(mace_head, Color("#FFE278"))
        arc_holder.add_child(mace_head)
        var streak := MeshInstance3D.new()
        var stm := CylinderMesh.new()
        stm.top_radius = 0.14 * s
        stm.bottom_radius = 0.18 * s
        stm.height = 2.4 * s
        streak.mesh = stm
        streak.material_override = mace_crys
        streak.position = Vector3(0.0, 1.2 * s, -1.35 * s)
        _set_inst_tint(streak, color)
        arc_holder.add_child(streak)
    var hit_flare := _make_billboard_halo(3.2 * s, K_STAR_08, Color("#FFE684"), 2.15)
    hit_flare.position = Vector3(0.0, 1.05, 0.0)
    ctrl.add_child(hit_flare)
    ctrl.slam_arc = arc_holder
    ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.34, "shape": "ring", "radius": 1.6 * s, "inner_radius": 0.4 * s, "direction": Vector3.UP, "spread": 95.0, "vel_min": 3.0, "vel_max": 6.8, "pos": Vector3(0, 0.4, 0)}, Color("#FFF0A0")))
    # Nếu có heal_ring (3_11 Chuỳ Phán Xử · Vòng Chữa Lành): thêm vòng sáng xanh-vàng 4.2m + dấu "+" bay lên
    if bool(layer.get("heal_ring", false)):
        var heal_q := MeshInstance3D.new()
        heal_q.mesh = _make_ground_quad(2.2)
        heal_q.material_override = _get_shared_mat("holy_heal_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "procedural_mix": 0.1,
            "intensity": 2.1, "spin": -0.85, "distort_strength": 0.04, "fill": 0.1,
        })
        heal_q.position = Vector3(0.0, 0.14, 0.0)
        _set_inst_tint(heal_q, Color("#56FF9C"))
        ctrl.add_child(heal_q)
        ctrl.heal_ring = heal_q
        var heal_mat := _make_fx_mat(Color("#5CFF9D"), 0.96, true)
        ctrl.fade_mats.append({"mat": heal_mat, "alpha": 0.96})
        for i in 8:
            var ang := TAU * float(i) / 8.0
            var r_m := ctrl.heal_r * 0.68
            var plus := Node3D.new()
            var bp := Vector3(cos(ang) * r_m, 0.65 + float(i % 3) * 0.35, sin(ang) * r_m)
            plus.position = bp
            for sz: Vector3 in [Vector3(0.48, 0.15, 0.12), Vector3(0.15, 0.48, 0.12)]:
                var bar := MeshInstance3D.new()
                var bm := BoxMesh.new()
                bm.size = sz * s
                bar.mesh = bm
                bar.material_override = heal_mat
                bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                plus.add_child(bar)
            ctrl.add_child(plus)
            ctrl.plus_motes.append({"node": plus, "base": bp})
    ctrl.refresh_geoms()
    return ctrl

# 9. ĐÔI CÁNH THIÊN THẦN 3D + 6 LÔNG VŨ SÁNG RƠI XOAY QUANH ĐIỂM ĐÁP (3_04 & 3_12)
class _AngelWingsFx extends SkillFxNode:
    var follow_ref: WeakRef = null
    var wing_l: Node3D = null
    var wing_r: Node3D = null
    var feathers: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                global_position = host.global_position
                rotation.y = host.rotation.y
        var flap := deg_to_rad(18.0 + sin(t * 7.5) * 18.0)
        if wing_l != null and is_instance_valid(wing_l):
            wing_l.rotation.y = flap
        if wing_r != null and is_instance_valid(wing_r):
            wing_r.rotation.y = -flap
        for f: Dictionary in feathers:
            var node: Node3D = f["node"]
            var ring: Node3D = f["ring"]
            var lt := t - float(f["delay"])
            if lt < 0.0:
                if is_instance_valid(node):
                    node.visible = false
                if is_instance_valid(ring):
                    ring.visible = false
                continue
            var fall_t: float = float(f["fall_t"])
            var u := clampf(lt / fall_t, 0.0, 1.0)
            var ang: float = float(f["ang"]) + u * 2.4
            var rad: float = lerpf(float(f["r_start"]), float(f["r_end"]), u)
            var y: float = lerpf(float(f["y_start"]), 0.22, u * u)
            var center: Vector3 = f["center"]
            if is_instance_valid(node):
                node.visible = true
                node.position = center + Vector3(cos(ang) * rad, y, sin(ang) * rad)
                node.rotation = Vector3(deg_to_rad(lerpf(35.0, 78.0, u)), -ang, sin(lt * 7.0) * 0.45)
            if is_instance_valid(ring):
                ring.visible = u >= 0.88
                if ring.visible:
                    var ru := clampf((lt - fall_t * 0.88) / 0.25, 0.0, 1.0)
                    ring.position = center + Vector3(cos(ang) * float(f["r_end"]), 0.08, sin(ang) * float(f["r_end"]))
                    ring.scale = Vector3.ONE * lerpf(0.35, 1.25, ru)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_angel_wing_side(sgn: float, white_mat: Material, gold_mat: Material, s: float) -> Node3D:
    var wing := Node3D.new()
    var custom_w := _load_custom_vfx_mesh(GLB_KNIGHT_WING)
    if custom_w != null:
        var mi := MeshInstance3D.new()
        mi.mesh = custom_w
        mi.scale = Vector3(sgn * 1.48 * s, 1.48 * s, 1.48 * s)
        mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.58, "vein_glow": 0.42, "rim_power": 2.0, "rim_glow": 0.72,
            "shimmer_speed": 4.0, "tex_scale": 1.35, "base_alpha": 0.96, "tint_mix": 0.18,
        })
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(mi, Color("#FFF4C2"))
        wing.add_child(mi)
        return wing
    var fmesh := _build_feather_mesh(1.55 * s, 0.46 * s)
    # 7 lông chính quạt rộng sang ngang-lên cao + 5 lông phụ lớp dưới
    for i in 7:
        var frac := float(i) / 6.0
        var mi := MeshInstance3D.new()
        mi.mesh = fmesh
        mi.material_override = white_mat if i % 2 == 0 else gold_mat
        mi.scale = Vector3(1.0, 1.0, lerpf(1.18, 0.65, frac))
        # Xòe cánh sang +-X và hơi cong về sau (+Z)
        mi.position = Vector3(sgn * (0.28 + frac * 0.42) * s, (0.35 - frac * 0.52) * s, (0.18 + frac * 0.15) * s)
        mi.rotation = Vector3(deg_to_rad(lerpf(28.0, -34.0, frac)), sgn * deg_to_rad(-82.0 + frac * 18.0), sgn * deg_to_rad(lerpf(-25.0, 20.0, frac)))
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        wing.add_child(mi)
    return wing

static func _spawn_angel_wings(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _AngelWingsFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.55
    ctrl.grow_time = 0.1
    ctrl.start_scale = 0.6
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var white_mat := _make_fx_mat(Color("#FFFDF2"), 0.96, false)
    var gold_mat := _make_fx_mat(color, 0.94, true)
    ctrl.fade_mats = [{"mat": white_mat, "alpha": 0.96}, {"mat": gold_mat, "alpha": 0.94}]
    var wings_root := Node3D.new()
    wings_root.position = Vector3(0.0, 1.32, 0.25)
    ctrl.add_child(wings_root)
    ctrl.wing_l = _build_angel_wing_side(-1.0, white_mat, gold_mat, s)
    ctrl.wing_r = _build_angel_wing_side(1.0, white_mat, gold_mat, s)
    wings_root.add_child(ctrl.wing_l)
    wings_root.add_child(ctrl.wing_r)
    if bool(layer.get("follow", true)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
    # Nếu có feathers_count (3_12: 6 lông vũ sáng rơi xoay quanh điểm đáp)
    var fcount := int(layer.get("feathers_count", 0))
    if fcount > 0:
        var custom_ft := _load_custom_vfx_mesh(GLB_PHOENIX_FEATHER)
        var fmesh: Mesh = custom_ft if custom_ft != null else _build_feather_mesh(1.35 * s, 0.48 * s)
        var f_sh := _get_shared_mat("custom_knight_feather_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.62, "vein_glow": 0.48, "rim_power": 1.9, "rim_glow": 0.72,
            "shimmer_speed": 4.2, "tex_scale": 1.45, "base_alpha": 0.96, "tint_mix": 0.92,
        })
        var center_off := Vector3(0.0, 0.0, float(layer.get("feather_z", -1.4)))
        for i in fcount:
            var ang := TAU * float(i) / float(fcount)
            var fmi := MeshInstance3D.new()
            fmi.mesh = fmesh
            if custom_ft != null:
                fmi.scale = Vector3(0.68, 0.68, 0.92) * s
                fmi.material_override = f_sh
                _set_inst_tint(fmi, Color("#FFF8D6") if i % 2 == 0 else Color("#FFE070"))
            else:
                fmi.material_override = white_mat if i % 2 == 0 else gold_mat
            fmi.visible = false
            fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(fmi)
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(0.22 * s, 0.52 * s, 16)
            ring.material_override = gold_mat
            ring.visible = false
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(ring)
            ctrl.feathers.append({
                "node": fmi, "ring": ring, "ang": ang, "center": center_off,
                "r_start": 3.0 * s, "r_end": 1.95 * s, "y_start": 4.8 + float(i % 2) * 1.1,
                "delay": 0.18 + float(i) * 0.07, "fall_t": 0.52,
            })
    ctrl.refresh_geoms()
    return ctrl

# 10. CỘT SÁNG PHÁN QUYẾT / VÙNG ĐẤT THÁNH / TRỪNG PHẠT (thẳng đứng từ trời, phù văn hình học, KHÔNG dạng hoa nở)
class _HolyPillarFx extends SkillFxNode:
    var mode := "judgement"
    var rune_ring: Node3D = null
    var pillar_core: Node3D = null
    var motes: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if rune_ring != null and is_instance_valid(rune_ring):
            rune_ring.rotation.y = t * (0.85 if mode == "sanctuary" else 1.4)
        if pillar_core != null and is_instance_valid(pillar_core):
            var pulse := 1.0 + 0.06 * sin(t * 14.0)
            pillar_core.scale = Vector3(pulse, 1.0, pulse)
        for m: Dictionary in motes:
            var node: Node3D = m["node"]
            if is_instance_valid(node):
                var u := fmod(t * float(m["spd"]) + float(m["phase"]), 1.0)
                var bp: Vector3 = m["base"]
                node.position = bp + Vector3(0.0, u * float(m["rise"]), 0.0)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_holy_pillar(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _HolyPillarFx.new()
    ctrl.mode = str(layer.get("mode", "judgement"))
    ctrl.lifetime = life if life > 0.0 else (5.0 if ctrl.mode == "sanctuary" else 1.5)
    ctrl.grow_time = 0.1
    ctrl.start_scale = 0.72
    ctrl.end_scale = 1.0
    ctrl.overshoot = 0.08
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var radius := float(layer.get("radius", 4.6 if ctrl.mode == "judgement" else (2.5 if ctrl.mode == "sanctuary" else 1.4))) * s
    var core_col := Color("#FFFDF0")
    var rune_col := Color("#FFD564").lerp(color, 0.35)

    # Trận pháp thánh quang trên mặt đất (quad texture + méo UV mềm, bỏ vòng bát giác phẳng & thanh BoxMesh)
    var rune_holder := Node3D.new()
    rune_holder.position = Vector3(0.0, 0.07, 0.0)
    ctrl.add_child(rune_holder)
    ctrl.rune_ring = rune_holder
    var rune_q := MeshInstance3D.new()
    rune_q.mesh = _make_ground_quad(radius * 2.35)
    rune_q.material_override = _get_shared_mat("holy_rune_sh", SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 8, "glyphs": 12.0,
        "procedural_mix": 0.32, "intensity": 1.65, "spin": 0.45, "distort_strength": 0.03, "fill": 0.16,
    })
    _set_inst_tint(rune_q, rune_col)
    rune_holder.add_child(rune_q)
    var wave_q := MeshInstance3D.new()
    wave_q.mesh = _make_ground_quad(radius * 2.55)
    wave_q.material_override = _get_shared_mat("holy_wave_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.35, "spin": -0.65, "distort_strength": 0.06, "noise_scroll": 0.9,
    })
    wave_q.position = Vector3(0.0, 0.02, 0.0)
    _set_inst_tint(wave_q, core_col)
    rune_holder.add_child(wave_q)

    if ctrl.mode == "judgement" or ctrl.mode == "smite":
        # Cột sáng nhiều lớp mềm mép (cyl_soft) có luồng sáng cuộn xoắn -> KHÔNG trông như ống trụ cứng
        var pil_holder := Node3D.new()
        ctrl.add_child(pil_holder)
        ctrl.pillar_core = pil_holder
        var h := 15.0
        var core_mat := _get_shared_mat("holy_pil_core", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 1.9, "intensity": 2.0,
            "core_boost": 0.95, "uv_scale": Vector2(2.0, 2.4), "scroll_dir": Vector2(0.0, -1.0),
            "scroll_speed": 5.5, "edge_soft": 0.2, "head_fade": 0.01, "distort_strength": 0.08,
        })
        var sheath_mat := _get_shared_mat("holy_pil_sheath", SH_ENERGY, {
            "main_tex": TEX_FBM, "noise_tex": TEX_STREAKS, "cyl_soft": 2.25, "intensity": 1.25,
            "core_boost": 0.55, "uv_scale": Vector2(2.5, 2.0), "scroll_dir": Vector2(0.32, -1.0),
            "scroll_speed": 3.6, "edge_soft": 0.28, "head_fade": 0.01, "distort_strength": 0.12,
        })
        var c_in := MeshInstance3D.new()
        c_in.mesh = _make_band_mesh(radius * 0.44, radius * 0.34, h, 24, 1.4)
        c_in.material_override = core_mat
        _set_inst_tint(c_in, core_col)
        pil_holder.add_child(c_in)
        var c_mid := MeshInstance3D.new()
        c_mid.mesh = _make_band_mesh(radius * 0.78, radius * 0.66, h, 26, -2.6)
        c_mid.material_override = sheath_mat
        _set_inst_tint(c_mid, color)
        pil_holder.add_child(c_mid)
        var c_outer := MeshInstance3D.new()
        c_outer.mesh = _make_band_mesh(radius * 1.02, radius * 0.88, h * 0.72, 24, 3.2)
        c_outer.material_override = sheath_mat
        _set_inst_tint(c_outer, rune_col)
        pil_holder.add_child(c_outer)
        # Loé sáng tại chân cột
        var base_flare := _make_billboard_halo(radius * 1.65, TEX_SOFT_GLOW, core_col, 1.4)
        base_flare.position = Vector3(0.0, 0.85, 0.0)
        pil_holder.add_child(base_flare)
    else:
        # sanctuary: màn ánh sáng bao quanh mềm mép thay cho 8 ống trụ đặc
        var veil_mat := _get_shared_mat("holy_sanct_veil", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 2.1, "intensity": 1.0,
            "uv_scale": Vector2(4.0, 1.2), "scroll_dir": Vector2(0.15, -1.0), "scroll_speed": 2.0,
            "edge_soft": 0.36, "head_fade": 0.01, "distort_strength": 0.09,
        })
        var veil := MeshInstance3D.new()
        veil.mesh = _make_band_mesh(radius * 0.96, radius * 0.92, 4.0, 28, 1.2)
        veil.material_override = veil_mat
        _set_inst_tint(veil, color)
        ctrl.add_child(veil)

    # Hạt ánh sáng thánh bay thẳng lên trời (1 hệ CPUParticles3D thay cho 18 khối BoxMesh)
    ctrl.add_child(_make_cpu_particles({
        "amount": 28, "lifetime": 1.05, "one_shot": false, "tex": K_STAR_07, "size": 0.32 * s,
        "shape": "ring", "radius": radius * 0.88, "inner_radius": radius * 0.15,
        "direction": Vector3.UP, "spread": 18.0, "vel_min": 2.4, "vel_max": 5.8,
        "gravity": Vector3(0, 0.8, 0), "pos": Vector3(0, 0.25, 0),
    }, core_col))
    ctrl.refresh_geoms()
    return ctrl

# 11. MẶT TRỜI THÁNH TREO TRÊN ĐẦU NGƯỜI CHƠI 10S (3_13)
class _HolySunFx extends SkillFxNode:
    var follow_ref: WeakRef = null
    var sun_core: Node3D = null
    var rays_node: Node3D = null
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                global_position = global_position.lerp(host.global_position, clampf(12.0 * delta, 0.0, 1.0))
        if sun_core != null and is_instance_valid(sun_core):
            var p := 1.0 + 0.08 * sin(t * 5.2)
            sun_core.scale = Vector3.ONE * p
        if rays_node != null and is_instance_valid(rays_node):
            rays_node.rotation.y = t * 0.9
            rays_node.rotation.z = sin(t * 1.4) * 0.18
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_holy_sun(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _HolySunFx.new()
    ctrl.lifetime = life if life > 0.0 else 10.0
    ctrl.grow_time = 0.25
    ctrl.start_scale = 0.25
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.88))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var sun_y := float(layer.get("sun_height", 3.55))
    var core_mat := _make_fx_mat(Color("#FFFCE2"), 0.98, false)
    var corona_mat := _make_fx_mat(color, 0.72, true)
    var ray_mat := _make_fx_mat(Color("#FFCC44"), 0.86, true)
    var cone_mat := _make_fx_mat(Color("#FFE892"), 0.20, true)
    ctrl.fade_mats = [
        {"mat": core_mat, "alpha": 0.98},
        {"mat": corona_mat, "alpha": 0.72},
        {"mat": ray_mat, "alpha": 0.86},
        {"mat": cone_mat, "alpha": 0.20},
    ]
    var sun_holder := Node3D.new()
    sun_holder.position = Vector3(0.0, sun_y, 0.0)
    ctrl.add_child(sun_holder)
    ctrl.sun_core = sun_holder
    var rays := Node3D.new()
    sun_holder.add_child(rays)
    ctrl.rays_node = rays
    var custom_sun := _load_custom_vfx_mesh(GLB_KNIGHT_SUN)
    if custom_sun != null:
        var sun_mi := MeshInstance3D.new()
        sun_mi.mesh = custom_sun
        sun_mi.scale = Vector3.ONE * (1.42 * s)
        sun_mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.72, "vein_glow": 0.45, "rim_power": 1.9, "rim_glow": 0.78,
            "shimmer_speed": 4.5, "tex_scale": 1.35, "base_alpha": 0.98, "tint_mix": 0.18,
        })
        sun_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(sun_mi, Color("#FFD84C"))
        rays.add_child(sun_mi)
        sun_holder.add_child(_make_billboard_halo(2.4 * s, K_STAR_08, Color("#FFE47A"), 1.35))
    else:
        var orb := MeshInstance3D.new()
        var om := SphereMesh.new()
        om.radius = 0.72 * s
        om.height = 1.44 * s
        orb.mesh = om
        orb.material_override = core_mat
        sun_holder.add_child(orb)
    # Chùm tia sáng rọi từ mặt trời xuống người chơi
    var cone := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.75 * s
    cm.bottom_radius = 2.6 * s
    cm.height = sun_y
    cm.radial_segments = 16
    cone.mesh = cm
    cone.material_override = cone_mat
    cone.position = Vector3(0.0, sun_y * 0.5, 0.0)
    cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(cone)
    # Vòng hào quang trên đất dưới ánh mặt trời
    var gr := MeshInstance3D.new()
    gr.mesh = _make_ground_quad(5.4 * s)
    gr.material_override = _get_shared_mat("holy_sun_ground_sh", SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 12, "procedural_mix": 0.25,
        "intensity": 1.15, "spin": 0.45, "distort_strength": 0.03, "fill": 0.10,
    })
    gr.position = Vector3(0.0, 0.08, 0.0)
    _set_inst_tint(gr, Color("#FFD652"))
    ctrl.add_child(gr)
    var caster := _find_caster(parent, at)
    if caster != null:
        ctrl.follow_ref = weakref(caster)
    ctrl.refresh_geoms()
    return ctrl

# 12. HÀO QUANG + NHÁT CHÉM ĐỊNH KỲ CỦA LINH THỂ HỘ VỆ (đi kèm spirit:ghost, 3_08)
class _GuardianAuraFx extends SkillFxNode:
    var follow_ref: WeakRef = null
    var follow_offset := Vector3(1.35, 0.0, -0.4)
    var halo_node: Node3D = null
    var next_slash := 0.35
    var slash_interval := 0.95
    var slash_color := Color("#FFF0A6")
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                var desired := host.global_position + Basis(Vector3.UP, host.rotation.y) * follow_offset
                global_position = global_position.lerp(desired, clampf(10.0 * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(10.0 * delta, 0.0, 1.0))
        if halo_node != null and is_instance_valid(halo_node):
            halo_node.rotation.y = t * 2.2
            halo_node.position.y = 2.22 + sin(t * 3.5) * 0.08
        if t >= next_slash and (lifetime <= 0.0 or t < lifetime - 0.45):
            next_slash += slash_interval
            if get_parent() != null and get_parent().is_inside_tree():
                var aim_yaw := rotation.y
                for e in get_tree().get_nodes_in_group("prototype_enemies"):
                    if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                        var to_e := (e as Node3D).global_position - global_position
                        if to_e.length() <= 7.5 and to_e.length_squared() > 0.04:
                            aim_yaw = atan2(-to_e.x, -to_e.z)
                            break
                var s_pos := global_position + Vector3(0.0, 0.95, 0.0) + Basis(Vector3.UP, aim_yaw) * Vector3(0.0, 0.0, -0.9)
                SkillFxKit.spawn(get_parent(), "slash_crescent", s_pos, slash_color, aim_yaw, 1.15, 0.36)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_guardian_aura(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float) -> SkillFxNode:
    var ctrl := _GuardianAuraFx.new()
    ctrl.lifetime = life if life > 0.0 else 10.0
    ctrl.grow_time = 0.12
    ctrl.start_scale = 0.8
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.86))
    ctrl.slash_color = color.lightened(0.2)
    ctrl.next_slash = float(layer.get("first_slash", 0.35))
    ctrl.slash_interval = float(layer.get("slash_interval", 0.95))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var gold_mat := _make_fx_mat(color, 0.94, true)
    var white_mat := _make_fx_mat(Color("#FFFCE8"), 0.92, true)
    ctrl.fade_mats = [{"mat": gold_mat, "alpha": 0.94}, {"mat": white_mat, "alpha": 0.92}]
    # Vòng hào quang thiên thần trên đầu linh thể
    var halo := MeshInstance3D.new()
    halo.mesh = _build_ring_mesh(0.36 * s, 0.50 * s, 24)
    halo.material_override = white_mat
    halo.position = Vector3(0.0, 2.22, 0.0)
    halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(halo)
    ctrl.halo_node = halo
    # Vòng thánh dưới chân linh thể
    var gr := MeshInstance3D.new()
    gr.mesh = _build_ring_mesh(0.68 * s, 0.86 * s, 24)
    gr.material_override = gold_mat
    gr.position = Vector3(0.0, 0.08, 0.0)
    gr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(gr)
    # Thanh kiếm ánh sáng bên tay linh thể
    var sw := _build_spear_node(1.75 * s, gold_mat, white_mat, gold_mat)
    sw.position = Vector3(0.55 * s, 1.05, -0.25)
    sw.rotation.x = deg_to_rad(18.0)
    ctrl.add_child(sw)
    var caster := _find_caster(parent, at)
    if caster != null:
        ctrl.follow_ref = weakref(caster)
        ctrl.follow_offset = _vec(layer.get("offset", [1.35, 0.0, -0.4]))
    return ctrl

# 13. KẺ PHÁ LỜI THỀ (knight_wave14_active_6): ấn phán quyết -> xiềng/thánh giá -> chuỗi nổ nguyên tố
class _OathbreakerFx extends SkillFxNode:
    var brand: Node3D = null
    var chains: Node3D = null
    var cross_blade: Node3D = null
    var bursts: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if brand != null and is_instance_valid(brand):
            brand.rotation.y = t * 1.8
        if chains != null and is_instance_valid(chains):
            var cu := clampf((t - 0.18) / 0.18, 0.0, 1.0)
            chains.visible = t >= 0.18
            chains.scale = Vector3.ONE * lerpf(1.7, 1.0, cu)
        if cross_blade != null and is_instance_valid(cross_blade):
            var bu := clampf((t - 0.24) / 0.16, 0.0, 1.0)
            cross_blade.visible = t >= 0.24
            cross_blade.position.y = lerpf(4.8, 1.25, bu * bu)
        for b: Dictionary in bursts:
            var node: Node3D = b["node"]
            var mat: StandardMaterial3D = b["mat"]
            if not is_instance_valid(node) or mat == null:
                continue
            var lt := t - float(b["delay"])
            if lt < 0.0 or lt > 0.55:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / 0.55, 0.0, 1.0)
            var sc := lerpf(0.25, 1.85, 1.0 - pow(1.0 - u, 2.4))
            node.scale = Vector3.ONE * sc
            mat.albedo_color.a = 0.92 * (1.0 - u)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_oathbreaker(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _OathbreakerFx.new()
    ctrl.lifetime = life if life > 0.0 else 1.75
    ctrl.grow_time = 0.05
    ctrl.start_scale = 0.88
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.80))
    ctrl.tint = color
    var target_p := hit_pos if hit_pos.is_finite() else (at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -3.2))
    parent.add_child(ctrl)
    ctrl.global_position = target_p
    ctrl.rotation.y = yaw
    var gold_mat := _make_fx_mat(color, 0.98, true)
    var crim_mat := _make_fx_mat(Color("#FF3828"), 0.98, true)
    var white_mat := _make_fx_mat(Color("#FFFCE8"), 0.98, true)
    var sword_crys := _get_shared_mat("oath_sword_crys_sh", SH_CRYSTAL, {
        "base_color": Color(1.0, 0.86, 0.42), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 2.35, "vein_glow": 1.85, "rim_power": 1.5, "height": 6.0,
    })
    ctrl.fade_mats = [{"mat": gold_mat, "alpha": 0.98}, {"mat": crim_mat, "alpha": 0.98}, {"mat": white_mat, "alpha": 0.98}]
    # Giai đoạn 1: Ấn phán quyết KHỔNG LỒ 5m trên đất (SH_RUNE) + vương miện lục giác trên đầu mục tiêu
    var br := Node3D.new()
    ctrl.add_child(br)
    ctrl.brand = br
    var g_rune := MeshInstance3D.new()
    g_rune.mesh = _make_ground_quad(6.6 * s)
    g_rune.material_override = _get_shared_mat("oath_ground_rune_sh", SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.3,
        "intensity": 2.25, "spin": 0.75, "distort_strength": 0.05, "fill": 0.12,
    })
    g_rune.position = Vector3(0.0, 0.10, 0.0)
    _set_inst_tint(g_rune, Color("#FF4634"))
    br.add_child(g_rune)
    var seal := MeshInstance3D.new()
    seal.mesh = _build_ring_mesh(1.15 * s, 1.55 * s, 6)
    seal.material_override = gold_mat
    seal.position = Vector3(0.0, 3.0, 0.0)
    seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    br.add_child(seal)
    # Giai đoạn 2: 4 dây xiềng vàng-đỏ mảnh sắc nét giằng từ trên cao xuống mục tiêu + thanh kiếm đại phán quyết 5.6m đâm xuống
    var chain_gold_mat := _make_fx_mat(Color("#E8AA34"), 0.92, false)
    var chain_crim_mat := _make_fx_mat(Color("#D83226"), 0.94, false)
    ctrl.fade_mats.append({"mat": chain_gold_mat, "alpha": 0.92})
    ctrl.fade_mats.append({"mat": chain_crim_mat, "alpha": 0.94})
    var ch := Node3D.new()
    ch.visible = false
    ctrl.add_child(ch)
    ctrl.chains = ch
    for i in 4:
        var ang := TAU * float(i) / 4.0 + PI * 0.25
        var p_out := Vector3(cos(ang) * 3.6 * s, 3.8, sin(ang) * 3.6 * s)
        var p_in := Vector3(cos(ang) * 0.45, 0.9, sin(ang) * 0.45)
        _add_vine_segment(ch, p_out, p_in, 0.085 * s, chain_gold_mat)
        _add_vine_segment(ch, p_out, p_in, 0.048 * s, chain_crim_mat)
        for k in 3:
            var frac := 0.22 + float(k) * 0.28
            var lk := MeshInstance3D.new()
            lk.mesh = _build_ring_mesh(0.14 * s, 0.22 * s, 12)
            lk.material_override = chain_gold_mat if k % 2 == 0 else chain_crim_mat
            lk.position = p_out.lerp(p_in, frac)
            lk.rotation = Vector3(deg_to_rad(52.0), -ang, 0.0)
            lk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ch.add_child(lk)
    var cb := Node3D.new()
    cb.position = Vector3(0.0, 5.4, 0.0)
    cb.visible = false
    ctrl.add_child(cb)
    ctrl.cross_blade = cb
    var custom_sword := _load_custom_vfx_mesh(GLB_KNIGHT_SWORD)
    if custom_sword != null:
        var sw_mi := MeshInstance3D.new()
        sw_mi.mesh = custom_sword
        sw_mi.scale = Vector3.ONE * (5.6 * s)
        sw_mi.material_override = _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.65, "vein_glow": 0.48, "rim_power": 1.9, "rim_glow": 0.78,
            "shimmer_speed": 4.2, "tex_scale": 1.35, "base_alpha": 0.98, "tint_mix": 0.22,
        })
        sw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(sw_mi, Color("#FF9838"))
        cb.add_child(sw_mi)
    else:
        var cv := MeshInstance3D.new()
        var cvm := BoxMesh.new()
        cvm.size = Vector3(0.62 * s, 5.2 * s, 0.34 * s)
        cv.mesh = cvm
        cv.material_override = sword_crys
        _set_inst_tint(cv, Color("#FFF0A6"))
        cb.add_child(cv)
        var chb := MeshInstance3D.new()
        var chbm := BoxMesh.new()
        chbm.size = Vector3(3.1 * s, 0.56 * s, 0.36 * s)
        chb.mesh = chbm
        chb.material_override = sword_crys
        chb.position = Vector3(0.0, 1.15 * s, 0.0)
        _set_inst_tint(chb, Color("#FF4632"))
        cb.add_child(chb)
    var cross_flare := _make_billboard_halo(3.2 * s, K_STAR_08, Color("#FFE278"), 1.65)
    cross_flare.position = Vector3(0.0, 0.4, 0.0)
    cb.add_child(cross_flare)
    # Giai đoạn 3: Chuỗi 5 vụ nổ nguyên tố KHỔNG LỒ quanh mục tiêu (lửa, băng, sét, gió, ánh sáng)
    var elem_cols := [Color("#FF5820"), Color("#36DCFF"), Color("#C458FF"), Color("#42FF96"), Color("#FFE052")]
    var burst_rune_mat := _get_shared_mat("oath_elem_ring_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 2.35, "spin": 1.6, "distort_strength": 0.08, "fill": 0.14,
    })
    var burst_pillar_mat := _get_shared_mat("oath_elem_pillar_sh", SH_ENERGY, {
        "main_tex": TEX_FLAME_WISP, "noise_tex": TEX_FBM, "intensity": 2.3, "core_boost": 0.95,
        "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.8, "edge_soft": 0.14, "head_fade": 0.16,
    })
    var flare_mesh := _make_band_mesh(0.95 * s, 0.35 * s, 3.8 * s, 16, 1.8)
    for i in elem_cols.size():
        var ang := TAU * float(i) / float(elem_cols.size())
        var ec: Color = elem_cols[i]
        var bmat := _make_fx_mat(ec, 0.0, true)
        var bholder := Node3D.new()
        bholder.position = Vector3(cos(ang) * 2.75 * s, 0.15, sin(ang) * 2.75 * s)
        bholder.visible = false
        ctrl.add_child(bholder)
        var pil := MeshInstance3D.new()
        pil.mesh = flare_mesh
        pil.material_override = burst_pillar_mat
        _set_inst_tint(pil, ec)
        bholder.add_child(pil)
        var brg := MeshInstance3D.new()
        brg.mesh = _make_ground_quad(3.2 * s)
        brg.material_override = burst_rune_mat
        brg.position = Vector3(0.0, 0.04, 0.0)
        _set_inst_tint(brg, ec)
        bholder.add_child(brg)
        var bf := _make_billboard_halo(2.4 * s, K_STAR_08, ec.lightened(0.25), 2.3)
        bf.position = Vector3(0.0, 1.35, 0.0)
        bholder.add_child(bf)
        ctrl.bursts.append({"node": bholder, "mat": bmat, "delay": 0.42 + float(i) * 0.12})
    ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.9, "tex": K_SPARK_01, "size": 0.38, "shape": "ring", "radius": 3.0 * s, "inner_radius": 0.8 * s, "direction": Vector3.UP, "spread": 95.0, "vel_min": 3.5, "vel_max": 8.5, "pos": Vector3(0, 0.5, 0)}, Color("#FFE478")))
    ctrl.refresh_geoms()
    return ctrl

# 14. LỰC KÉO AETHER (knight_wave14_active_3): xích giáo Aether phóng ra rồi giật kéo mục tiêu về chân
class _AetherChainFx extends SkillFxNode:
    var chain_beam: Node3D = null
    var hook_head: Node3D = null
    var bind_ring: Node3D = null
    var target_local := Vector3(0.0, 1.0, -4.5)
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var u_out := clampf(t / 0.24, 0.0, 1.0)
        var u_pull := clampf((t - 0.36) / 0.44, 0.0, 1.0)
        var tip_frac := lerpf(0.12, 1.0, u_out) if t < 0.36 else lerpf(1.0, 0.18, u_pull * u_pull)
        var cur_tip := Vector3(0.0, 1.55, 0.0).lerp(target_local, tip_frac)
        if hook_head != null and is_instance_valid(hook_head):
            hook_head.position = cur_tip
        if chain_beam != null and is_instance_valid(chain_beam):
            var dist := maxf(0.25, cur_tip.distance_to(Vector3(0.0, 1.55, 0.0)))
            chain_beam.scale = Vector3(1.0, 1.0, dist)
        if bind_ring != null and is_instance_valid(bind_ring):
            bind_ring.visible = t >= 0.18
            bind_ring.position = Vector3(cur_tip.x, 1.35, cur_tip.z)
            bind_ring.rotation.y = t * 6.5
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_aether_chain(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _AetherChainFx.new()
    ctrl.lifetime = life if life > 0.0 else 0.92
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.74))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var reach := float(layer.get("distance", 5.2)) * s
    if hit_pos.is_finite() and hit_pos.distance_to(at) > 1.2:
        reach = maxf(4.2, minf(6.8, hit_pos.distance_to(at) + 0.6))
    ctrl.target_local = Vector3(0.0, 1.55, -reach)
    var blue_mat := _make_fx_mat(color, 0.98, true)
    var white_mat := _make_fx_mat(Color("#EEFAFF"), 0.98, true)
    var chain_sh := _get_shared_mat("aether_chain_sh", SH_ENERGY, {
        "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.35, "core_boost": 0.95,
        "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 4.2, "edge_soft": 0.14, "head_fade": 0.1,
    })
    ctrl.fade_mats = [{"mat": blue_mat, "alpha": 0.98}, {"mat": white_mat, "alpha": 0.98}]
    var beam_holder := Node3D.new()
    beam_holder.position = Vector3(0.0, 1.55, 0.0)
    ctrl.add_child(beam_holder)
    var rib := MeshInstance3D.new()
    var rm := PlaneMesh.new()
    rm.size = Vector2(0.95 * s, 1.0)
    rib.mesh = rm
    rib.material_override = chain_sh
    rib.position = Vector3(0.0, 0.0, -0.5)
    _set_inst_tint(rib, color)
    beam_holder.add_child(rib)
    var bm := CylinderMesh.new()
    bm.top_radius = 0.22 * s
    bm.bottom_radius = 0.22 * s
    bm.height = 1.0
    var beam := MeshInstance3D.new()
    beam.mesh = bm
    beam.material_override = blue_mat
    beam.rotation.x = PI * 0.5
    beam.position = Vector3(0.0, 0.0, -0.5)
    beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    beam_holder.add_child(beam)
    for k in 7:
        var lk := MeshInstance3D.new()
        lk.mesh = _build_ring_mesh(0.28 * s, 0.48 * s, 14)
        lk.material_override = white_mat if k % 2 == 0 else blue_mat
        lk.rotation.x = PI * 0.5 if k % 2 == 0 else 0.0
        lk.position = Vector3(0.0, 0.0, -0.10 - float(k) * 0.13)
        lk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        beam_holder.add_child(lk)
    ctrl.chain_beam = beam_holder
    var hook := _build_spear_node(2.4 * s, blue_mat, white_mat, blue_mat)
    hook.scale = Vector3(2.0, 2.0, 1.1)
    hook.position = Vector3(0.0, 1.55, -0.4)
    ctrl.add_child(hook)
    ctrl.hook_head = hook
    var ring_root := Node3D.new()
    ring_root.visible = false
    ctrl.add_child(ring_root)
    var ring := MeshInstance3D.new()
    ring.mesh = _make_ground_quad(3.6 * s)
    ring.material_override = _get_shared_mat("aether_chain_bind_sh", SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.25,
        "intensity": 2.2, "spin": 2.5, "distort_strength": 0.05,
    })
    _set_inst_tint(ring, Color("#88E6FF"))
    ring_root.add_child(ring)
    var bind_flare := _make_billboard_halo(2.4 * s, K_STAR_08, Color("#B4F0FF"), 2.2)
    ring_root.add_child(bind_flare)
    ctrl.bind_ring = ring_root
    ctrl.refresh_geoms()
    return ctrl

# 15. MÓC ĐẤT (knight_wave14_active_5): móc đá-vàng trồi lên kẹp chặt mục tiêu
class _EarthClampFx extends SkillFxNode:
    var claws: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var rise_u := 1.0 - pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 3.0)
        var clamp_u := clampf((t - 0.16) / 0.18, 0.0, 1.0)
        for c: Dictionary in claws:
            var node: Node3D = c["node"]
            if not is_instance_valid(node):
                continue
            node.scale = Vector3(1.0, lerpf(0.05, 1.0, rise_u), 1.0)
            var ang: float = float(c["ang"])
            var r := lerpf(float(c["r_out"]), float(c["r_in"]), clamp_u)
            node.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_earth_clamp(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _EarthClampFx.new()
    ctrl.lifetime = life if life > 0.0 else 3.0
    ctrl.grow_time = 0.04
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.82))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var rock_crys := _get_shared_mat("earth_clamp_rock_sh", SH_CRYSTAL, {
        "base_color": Color(0.68, 0.48, 0.24), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 1.45, "vein_glow": 1.35, "rim_power": 1.7, "height": 4.0,
    })
    var gold_crys := _get_shared_mat("earth_clamp_gold_sh", SH_CRYSTAL, {
        "base_color": Color(1.0, 0.78, 0.34), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 1.95, "vein_glow": 1.55, "rim_power": 1.6, "height": 4.0,
    })
    var ring_q := MeshInstance3D.new()
    ring_q.mesh = _make_ground_quad(6.6 * s)
    ring_q.material_override = _get_shared_mat("earth_clamp_rune_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_VORONOI, "procedural_mix": 0.15, "sides": 6,
        "intensity": 1.95, "spin": 0.25, "distort_strength": 0.06, "fill": 0.12,
    })
    ring_q.position = Vector3(0.0, 0.09, 0.0)
    _set_inst_tint(ring_q, color)
    ctrl.add_child(ring_q)
    # 6 móng đá-vàng 3D điêu khắc cong vào trong kẹp chặt mục tiêu
    var custom_claw := _load_custom_vfx_mesh(GLB_KNIGHT_CLAW)
    var claw_sh := _get_shared_mat("custom_knight_holy_sh", SH_KNIGHT_HOLY_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.48, "vein_glow": 0.52, "rim_power": 2.0, "rim_glow": 0.65,
        "shimmer_speed": 3.8, "tex_scale": 1.35, "base_alpha": 0.98, "tint_mix": 0.22,
    })
    var spike_m := CylinderMesh.new()
    spike_m.top_radius = 0.06 * s
    spike_m.bottom_radius = 0.64 * s
    spike_m.height = 3.65 * s
    spike_m.radial_segments = 5
    for i in 6:
        var ang := TAU * float(i) / 6.0
        var pivot := Node3D.new()
        pivot.position = Vector3(cos(ang) * 2.85 * s, 0.0, sin(ang) * 2.85 * s)
        pivot.rotation.y = -ang + PI * 0.5
        ctrl.add_child(pivot)
        var sp := MeshInstance3D.new()
        if custom_claw != null:
            sp.mesh = custom_claw
            sp.scale = Vector3.ONE * (3.25 * s)
            sp.material_override = claw_sh
            sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(sp, Color("#E4A848") if i % 2 == 0 else Color("#FFE078"))
        else:
            sp.mesh = spike_m
            sp.material_override = rock_crys if i % 2 == 0 else gold_crys
            _set_inst_tint(sp, Color("#D89C4E") if i % 2 == 0 else Color("#FFE082"))
            sp.position = Vector3(0.0, 1.55 * s, 0.45 * s)
            sp.rotation.x = deg_to_rad(-28.0)
        pivot.add_child(sp)
        ctrl.claws.append({"node": pivot, "ang": ang, "r_out": 2.85 * s, "r_in": 1.85 * s})
    ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.72, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.48, "size": 0.95, "shape": "ring", "radius": 2.5 * s, "inner_radius": 1.2 * s, "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.5, "vel_max": 3.5, "pos": Vector3(0, 0.3, 0)}, Color("#D4A86A")))
    ctrl.refresh_geoms()
    return ctrl


# ==============================================================================
# CÁC LỚP HIỆU ỨNG BỔ SUNG CHO PHÁP SƯ (MAGE) — KHÔNG ĐỔI LỚP CŨ
# ==============================================================================

static func _build_star5_mesh(r_outer: float, r_inner: float, thick: float = 0.14) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var pts: Array[Vector2] = []
    for i in 10:
        var ang := -PI * 0.5 + float(i) * TAU / 10.0
        var r := r_outer if i % 2 == 0 else r_inner
        pts.append(Vector2(cos(ang) * r, sin(ang) * r))
    var cf := Vector3(0.0, 0.0, -thick)
    var cb := Vector3(0.0, 0.0, thick)
    for i in 10:
        var p0: Vector2 = pts[i]
        var p1: Vector2 = pts[(i + 1) % 10]
        var v0 := Vector3(p0.x, p0.y, 0.0)
        var v1 := Vector3(p1.x, p1.y, 0.0)
        for v: Vector3 in [cf, v0, v1]:
            st.add_vertex(v)
        for v: Vector3 in [cb, v1, v0]:
            st.add_vertex(v)
    st.generate_normals()
    return st.commit()

static func _build_flame_tongue_mesh(w: float, h: float) -> ArrayMesh:
    # Hai tấm lửa chữ thập uốn cong nhẹ có UV đầy đủ (0..1) để chiếu texture flame_wisp.png cuộn động.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var hw := w * 0.62
    var segs := 4
    for plane_i in 2:
        for r in segs:
            var v0 := float(r) / float(segs)
            var v1 := float(r + 1) / float(segs)
            var y0 := v0 * h
            var y1 := v1 * h
            var bow0 := sin(v0 * PI) * w * 0.12
            var bow1 := sin(v1 * PI) * w * 0.12
            var p00: Vector3
            var p10: Vector3
            var p01: Vector3
            var p11: Vector3
            if plane_i == 0:
                p00 = Vector3(-hw, y0, bow0)
                p10 = Vector3(hw, y0, bow0)
                p01 = Vector3(-hw, y1, bow1)
                p11 = Vector3(hw, y1, bow1)
            else:
                p00 = Vector3(bow0, y0, -hw)
                p10 = Vector3(bow0, y0, hw)
                p01 = Vector3(bow1, y1, -hw)
                p11 = Vector3(bow1, y1, hw)
            # UV.y = 1.0 ở đáy, 0.0 ở đỉnh khớp với hình flame_wisp.png
            var quad := [
                [p00, Vector2(0.0, 1.0 - v0)], [p10, Vector2(1.0, 1.0 - v0)], [p11, Vector2(1.0, 1.0 - v1)],
                [p00, Vector2(0.0, 1.0 - v0)], [p11, Vector2(1.0, 1.0 - v1)], [p01, Vector2(0.0, 1.0 - v1)],
            ]
            for q: Array in quad:
                st.set_uv(q[1])
                st.add_vertex(q[0])
    st.generate_normals()
    return st.commit()

static func _build_crescent_mesh(r_outer: float, r_inner: float, arc_deg: float = 135.0, segs: int = 24) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := deg_to_rad(arc_deg * 0.5)
    for i in segs:
        var u0 := float(i) / float(segs)
        var u1 := float(i + 1) / float(segs)
        var a0 := lerpf(-half, half, u0)
        var a1 := lerpf(-half, half, u1)
        var thick0 := sin(u0 * PI)
        var thick1 := sin(u1 * PI)
        var ri0 := lerpf(r_outer, r_inner, maxf(thick0, 0.06))
        var ri1 := lerpf(r_outer, r_inner, maxf(thick1, 0.06))
        var o0 := Vector3(sin(a0) * r_outer, 0.0, -cos(a0) * r_outer)
        var o1 := Vector3(sin(a1) * r_outer, 0.0, -cos(a1) * r_outer)
        var i0 := Vector3(sin(a0) * ri0, 0.04 * thick0, -cos(a0) * ri0)
        var i1 := Vector3(sin(a1) * ri1, 0.04 * thick1, -cos(a1) * ri1)
        var tris := [
            [i0, Vector2(u0, 0.0)], [o0, Vector2(u0, 1.0)], [o1, Vector2(u1, 1.0)],
            [i0, Vector2(u0, 0.0)], [o1, Vector2(u1, 1.0)], [i1, Vector2(u1, 0.0)],
        ]
        for t: Array in tris:
            st.set_normal(Vector3.UP)
            st.set_uv(t[1])
            st.add_vertex(t[0])
    return st.commit()

static func _build_snowflake_node(radius: float, body_mat: Material, core_mat: Material) -> Node3D:
    var root := Node3D.new()
    var center_hex := MeshInstance3D.new()
    var chm := CylinderMesh.new()
    chm.top_radius = radius * 0.20
    chm.bottom_radius = radius * 0.24
    chm.height = 0.08
    chm.radial_segments = 6
    center_hex.mesh = chm
    center_hex.material_override = core_mat
    center_hex.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(center_hex)
    var arm_m := BoxMesh.new()
    arm_m.size = Vector3(radius * 0.11, 0.06, radius * 0.96)
    var sub_m := BoxMesh.new()
    sub_m.size = Vector3(radius * 0.075, 0.055, radius * 0.42)
    var tip_m := BoxMesh.new()
    tip_m.size = Vector3(radius * 0.065, 0.055, radius * 0.28)
    for i in 6:
        var pivot := Node3D.new()
        pivot.rotation.y = float(i) * TAU / 6.0
        root.add_child(pivot)
        var arm := MeshInstance3D.new()
        arm.mesh = arm_m
        arm.material_override = body_mat
        arm.position = Vector3(0.0, 0.0, -radius * 0.50)
        arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pivot.add_child(arm)
        for sgn: float in [-1.0, 1.0]:
            var b1 := MeshInstance3D.new()
            b1.mesh = sub_m
            b1.material_override = body_mat
            b1.position = Vector3(sgn * radius * 0.18, 0.0, -radius * 0.56)
            b1.rotation.y = sgn * deg_to_rad(-52.0)
            b1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            pivot.add_child(b1)
            var b2 := MeshInstance3D.new()
            b2.mesh = tip_m
            b2.material_override = core_mat
            b2.position = Vector3(sgn * radius * 0.12, 0.0, -radius * 0.78)
            b2.rotation.y = sgn * deg_to_rad(-48.0)
            b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            pivot.add_child(b2)
    return root

# 1. SAO CHỔI / THIÊN THẠCH HẢI ĐĂNG / MƯA THIÊN THẠCH / SAO BĂNG RƠI (spirit:comet_fall)
class _CometFallFx extends SkillFxNode:
    var mode := "void_comet"
    var meteors: Array[Dictionary] = []
    var beacon_node: Node3D = null
    var beacon_spin: Node3D = null
    var beacon_end := 0.58
    var gravity_zone: Node3D = null
    var gravity_start := 0.55
    var gravity_orbs: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if beacon_node != null and is_instance_valid(beacon_node):
            var show_b := t < beacon_end + 0.35
            beacon_node.visible = show_b
            if show_b:
                var intro := clampf(t / 0.12, 0.0, 1.0)
                var outro := 1.0 - clampf((t - beacon_end) / 0.32, 0.0, 1.0)
                var pulse := 0.88 + 0.12 * sin(t * 24.0)
                beacon_node.scale = Vector3(intro * pulse * outro + 0.01, 1.0, intro * pulse * outro + 0.01)
                if beacon_spin != null and is_instance_valid(beacon_spin):
                    beacon_spin.rotation.y = t * 5.2
        for m: Dictionary in meteors:
            var body: Node3D = m["body"]
            var impact: Node3D = m["impact"]
            var ring: Node3D = m["ring"]
            var scorch: Node3D = m["scorch"]
            var delay := float(m["delay"])
            var fall_dur := float(m["fall_dur"])
            var local_t := t - delay
            if local_t < 0.0:
                if is_instance_valid(body):
                    body.visible = false
                if is_instance_valid(impact):
                    impact.visible = false
                continue
            if local_t < fall_dur:
                if is_instance_valid(body):
                    body.visible = true
                    var u := clampf(local_t / maxf(fall_dur, 0.05), 0.0, 1.0)
                    var ease_u := u * u
                    var p0: Vector3 = m["start"]
                    var p1: Vector3 = m["end"]
                    body.position = p0.lerp(p1, ease_u)
                    var spin_core: Node3D = m.get("spin_core", null)
                    if spin_core != null and is_instance_valid(spin_core):
                        spin_core.rotation.z = local_t * 9.0
                        spin_core.rotation.x = local_t * 5.0
                if is_instance_valid(impact):
                    impact.visible = false
            else:
                if is_instance_valid(body):
                    body.visible = false
                var after := local_t - fall_dur
                if is_instance_valid(impact):
                    impact.visible = true
                    var pop := clampf(after / 0.14, 0.0, 1.0)
                    var shrink := 1.0 - clampf((after - 0.55) / 1.4, 0.0, 1.0)
                    if is_instance_valid(ring):
                        var ru := clampf(after / 0.42, 0.0, 1.0)
                        ring.scale = Vector3.ONE * lerpf(0.25, float(m["blast_r"]), 1.0 - pow(1.0 - ru, 3.0))
                        ring.visible = after < 0.72
                    if is_instance_valid(scorch):
                        var sc_s := float(m["scorch_s"]) * (0.4 + 0.6 * pop)
                        scorch.scale = Vector3(sc_s, maxf(0.15, shrink) * sc_s, sc_s)
        if gravity_zone != null and is_instance_valid(gravity_zone):
            if t < gravity_start:
                gravity_zone.visible = false
            else:
                gravity_zone.visible = true
                var gu := clampf((t - gravity_start) / 0.35, 0.0, 1.0)
                gravity_zone.scale = Vector3.ONE * lerpf(0.2, 1.0, 1.0 - pow(1.0 - gu, 3.0))
                gravity_zone.rotation.y = (t - gravity_start) * 1.9
                for o: Dictionary in gravity_orbs:
                    var node: Node3D = o["node"]
                    if not is_instance_valid(node):
                        continue
                    var gt := t - gravity_start
                    var ang := float(o["ang"]) + gt * float(o["spd"])
                    var r := float(o["r"]) * (0.72 + 0.28 * sin(gt * 2.2 + float(o["phase"])))
                    node.position = Vector3(cos(ang) * r, float(o["y"]) + sin(gt * 3.1 + float(o["phase"])) * 0.25, sin(ang) * r)
                    node.rotation.y = gt * 4.0
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_comet_body(head_r: float, tail_len: float, core_col: Color, shell_col: Color, tail_col: Color, star_head: bool = false) -> Dictionary:
    var root := Node3D.new()
    var core := Node3D.new()
    root.add_child(core)
    var custom_meteor := _load_custom_vfx_mesh(GLB_METEOR_BOULDER) if not star_head else null
    var custom_flames := _load_custom_vfx_mesh(GLB_FIREBALL_FLAMES)
    if custom_meteor != null:
        var head := MeshInstance3D.new()
        head.mesh = custom_meteor
        head.scale = Vector3.ONE * (head_r * 1.18)
        head.material_override = _get_shared_mat("custom_meteor_boulder_sh", SH_METEOR_MAGMA_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "magma_glow": 1.55, "vein_glow": 0.9, "tex_scale": 1.3, "base_alpha": 0.98,
        })
        _set_inst_tint(head, shell_col)
        head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        core.add_child(head)
        if custom_flames != null:
            var cloak := MeshInstance3D.new()
            cloak.mesh = custom_flames
            cloak.position = Vector3(0.0, 0.0, head_r * 0.75)
            cloak.scale = Vector3(head_r * 1.16, head_r * 1.16, head_r * 1.35)
            cloak.material_override = _get_shared_mat("custom_fireball_flames_sh", SH_FIREBALL_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.24, "scroll_speed": 3.6, "noise_scale": 2.1,
                "flutter_amp": 0.055, "rim_power": 2.2, "rim_boost": 0.48, "base_alpha": 0.94,
                "is_flame": true, "tint_mix": 0.22,
            })
            _set_inst_tint(cloak, shell_col)
            cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            root.add_child(cloak)
    else:
        var head := MeshInstance3D.new()
        if star_head:
            head.mesh = _build_star5_mesh(head_r * 1.45, head_r * 0.62, head_r * 0.48)
        else:
            head.mesh = _make_rock_mesh(head_r * 1.05, 0.24, 913)
        head.material_override = _get_shared_mat("comet_rock_sh", SH_CRYSTAL, {
            "base_color": Color(0.24, 0.16, 0.26), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 2.4, "vein_glow": 2.3, "rim_power": 1.4, "height": 12.0,
        })
        _set_inst_tint(head, shell_col)
        head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        core.add_child(head)
        var shell := MeshInstance3D.new()
        var shm := SphereMesh.new()
        shm.radius = head_r * 1.38
        shm.height = head_r * 2.76
        shm.radial_segments = 14
        shm.rings = 8
        shell.mesh = shm
        shell.material_override = _get_shared_mat("comet_shell_sh", SH_ENERGY, {
            "main_tex": TEX_FBM, "noise_tex": TEX_STREAKS, "use_fresnel": true, "rim_power": 1.9,
            "intensity": 1.65, "scroll_speed": 3.4, "edge_soft": 0.02, "head_fade": 0.02, "distort_strength": 0.1,
        })
        _set_inst_tint(shell, shell_col)
        shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        core.add_child(shell)
    # Quầng sáng billboard quanh đầu sao chổi
    root.add_child(_make_billboard_halo(head_r * 3.0, TEX_SOFT_GLOW, core_col, 1.25))
    # Đuôi lửa/hư không nhiều lớp mềm mép (cyl_soft) cuộn xoắn về +Z — bỏ hình nón đặc
    var tail_mat := _get_shared_mat("comet_tail_sh", SH_ENERGY, {
        "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 1.65, "intensity": 1.85,
        "core_boost": 0.75, "uv_scale": Vector2(2.2, 1.6), "scroll_dir": Vector2(0.2, -1.0),
        "scroll_speed": 6.5, "edge_soft": 0.22, "head_fade": 0.02, "distort_strength": 0.14,
    })
    var tail := MeshInstance3D.new()
    tail.mesh = _make_band_mesh(head_r * 1.35, 0.05, tail_len, 18, 2.8)
    tail.material_override = tail_mat
    tail.rotation.x = PI * 0.5
    tail.position = Vector3(0.0, 0.0, 0.0)
    _set_inst_tint(tail, tail_col)
    tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(tail)
    var tail_inner := MeshInstance3D.new()
    tail_inner.mesh = _make_band_mesh(head_r * 0.72, 0.02, tail_len * 0.78, 14, -2.0)
    tail_inner.material_override = tail_mat
    tail_inner.rotation.x = PI * 0.5
    tail_inner.position = Vector3(0.0, 0.0, 0.0)
    _set_inst_tint(tail_inner, core_col)
    tail_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(tail_inner)
    return {"root": root, "core": core}

static func _spawn_comet_fall(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _CometFallFx.new()
    var mode := str(layer.get("mode", "void_comet"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (4.2 if mode in ["meteor_rain", "star_meteor"] else 2.2)
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.overshoot = 0.0
    ctrl.fade_start = float(layer.get("fade_start", 0.76))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var c2 := Color(str(layer.get("color2", "#FFF2A8")))
    var c3 := Color(str(layer.get("color3", "#260836")))
    var tail_col := color.lerp(c3, 0.35)
    var ring_col := color.lightened(0.25)
    var sky_h := float(layer.get("sky_h", 17.5))
    var radius := float(layer.get("radius", 4.5))
    if mode == "lighthouse":
        var b_root := Node3D.new()
        ctrl.add_child(b_root)
        ctrl.beacon_node = b_root
        ctrl.beacon_end = 0.58
        var beam_mat := _get_shared_mat("comet_beacon_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "cyl_soft": 1.9, "intensity": 1.75,
            "scroll_dir": Vector2(0.0, -1.0), "scroll_speed": 5.0, "edge_soft": 0.22, "head_fade": 0.01,
        })
        var beam := MeshInstance3D.new()
        beam.mesh = _make_band_mesh(1.35, 0.45, sky_h + 2.0, 20, 1.8)
        beam.material_override = beam_mat
        _set_inst_tint(beam, color)
        b_root.add_child(beam)
        var inner_beam := MeshInstance3D.new()
        inner_beam.mesh = _make_band_mesh(0.5, 0.18, sky_h + 2.0, 16, -1.5)
        inner_beam.material_override = beam_mat
        _set_inst_tint(inner_beam, c2)
        b_root.add_child(inner_beam)
        var aim_ring := MeshInstance3D.new()
        aim_ring.mesh = _make_ground_quad(5.0)
        aim_ring.material_override = _get_shared_mat("comet_aim_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.3,
            "intensity": 1.55, "spin": 1.4, "distort_strength": 0.03,
        })
        aim_ring.position = Vector3(0.0, 0.08, 0.0)
        _set_inst_tint(aim_ring, c2)
        b_root.add_child(aim_ring)
        var spin := Node3D.new()
        spin.position = Vector3(0.0, 5.2, 0.0)
        b_root.add_child(spin)
        ctrl.beacon_spin = spin
        for sgn: float in [-1.0, 1.0]:
            var ray := MeshInstance3D.new()
            ray.mesh = _make_band_mesh(1.0, 0.12, 7.5, 14)
            ray.material_override = beam_mat
            ray.rotation.z = sgn * PI * 0.5
            ray.position = Vector3(sgn * 0.2, 0.0, 0.0)
            _set_inst_tint(ray, color)
            spin.add_child(ray)
        var specs := [{"start": Vector3(0.0, sky_h, 0.0), "end": Vector3(0.0, 0.35, 0.0), "delay": 0.42, "dur": 0.34, "head_r": 1.15, "tail": 8.2, "blast_r": 4.8, "scorch_s": 1.45}]
        for sp: Dictionary in specs:
            _add_comet_instance(ctrl, sp, c2, color, tail_col, c3, ring_col, false)
    elif mode == "void_comet":
        var sp := {"start": Vector3(6.8, maxf(sky_h, 18.0), -5.2), "end": Vector3(0.0, 0.35, 0.0), "delay": 0.0, "dur": 0.48, "head_r": 1.18, "tail": 9.5, "blast_r": radius * 1.15, "scorch_s": 1.65}
        _add_comet_instance(ctrl, sp, c2, color, tail_col, c3, ring_col, false)
    elif mode == "star_meteor":
        var sp := {"start": Vector3(-6.2, maxf(sky_h, 18.0), -5.8), "end": Vector3(0.0, 0.35, 0.0), "delay": 0.0, "dur": 0.48, "head_r": 1.25, "tail": 9.2, "blast_r": radius * 1.2, "scorch_s": 1.55}
        _add_comet_instance(ctrl, sp, c2, color, tail_col, c3, ring_col, true)
        var gzone := Node3D.new()
        gzone.visible = false
        ctrl.add_child(gzone)
        ctrl.gravity_zone = gzone
        ctrl.gravity_start = 0.48
        var gr1 := MeshInstance3D.new()
        gr1.mesh = _make_ground_quad(radius * 2.15)
        gr1.material_override = _get_shared_mat("comet_grav_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 5, "procedural_mix": 0.25,
            "intensity": 1.4, "spin": 1.6, "distort_strength": 0.06, "fill": 0.18,
        })
        gr1.position = Vector3(0.0, 0.09, 0.0)
        _set_inst_tint(gr1, color)
        gzone.add_child(gr1)
        var star_m := _build_star5_mesh(0.42, 0.18, 0.12)
        var orb_mat := _get_shared_mat("comet_orb_sh", SH_CRYSTAL, {
            "base_color": Color(0.9, 0.85, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 2.2, "vein_glow": 1.2, "height": 5.0,
        })
        for i in 10:
            var ang := float(i) * TAU / 10.0
            var orb := MeshInstance3D.new()
            orb.mesh = star_m
            orb.material_override = orb_mat
            _set_inst_tint(orb, c2 if i % 2 == 0 else color)
            gzone.add_child(orb)
            ctrl.gravity_orbs.append({"node": orb, "ang": ang, "r": radius * (0.38 + 0.48 * float(i % 3) / 2.0), "y": 0.45 + float(i % 4) * 0.35, "spd": 1.6 + float(i % 3) * 0.55, "phase": float(i) * 0.9})
    else:
        var rng := RandomNumberGenerator.new()
        rng.seed = 133742
        var count := int(layer.get("count", 10))
        var spots := [
            Vector2(0.0, 0.0), Vector2(2.6, -1.8), Vector2(-2.9, 1.5), Vector2(1.4, 3.2),
            Vector2(-3.8, -2.5), Vector2(4.4, 0.8), Vector2(-1.6, -4.1), Vector2(3.5, -3.6),
            Vector2(-4.5, 2.8), Vector2(0.6, -2.4), Vector2(4.8, 3.1), Vector2(-2.2, 4.4),
        ]
        for i in count:
            var pt: Vector2 = spots[i % spots.size()] * (radius / 6.2)
            var sz := float([0.75, 1.15, 0.85, 1.28, 0.95, 0.82, 1.20, 0.90, 1.05, 1.18][i % 10])
            var delay := 0.02 + float(i) * 0.14 if i < 6 else 1.02 + float(i - 6) * 0.34
            var end_p := Vector3(pt.x, 0.25, pt.y)
            var start_p := end_p + Vector3(5.6 + rng.randf_range(-1.2, 1.2), sky_h + rng.randf_range(-1.5, 2.5), -4.2 + rng.randf_range(-1.0, 1.0))
            var sp := {"start": start_p, "end": end_p, "delay": delay, "dur": 0.34 + sz * 0.08, "head_r": 0.72 * sz, "tail": 6.6 * sz, "blast_r": 2.6 * sz, "scorch_s": 0.95 * sz}
            _add_comet_instance(ctrl, sp, c2, color, tail_col, c3, ring_col, false)
    # 1 hệ hạt tàn lửa / mảnh vụn cho cả hiệu ứng (<= 32 hạt)
    ctrl.add_child(_make_cpu_particles({
        "amount": 28, "lifetime": 0.95, "one_shot": false, "tex": K_SPARK_01, "size": 0.3,
        "shape": "ring", "radius": radius * 0.8, "inner_radius": 0.3, "direction": Vector3.UP,
        "spread": 70.0, "vel_min": 1.8, "vel_max": 5.2, "gravity": Vector3(0, -4.0, 0), "pos": Vector3(0, 0.4, 0),
    }, c2))
    ctrl.refresh_geoms()
    return ctrl

static func _add_comet_instance(ctrl: _CometFallFx, sp: Dictionary, core_col: Color, shell_col: Color, tail_col: Color, dark_col: Color, ring_col: Color, star_head: bool) -> void:
    var built := _build_comet_body(float(sp["head_r"]), float(sp["tail"]), core_col, shell_col, tail_col, star_head)
    var body: Node3D = built["root"]
    ctrl.add_child(body)
    var start_p: Vector3 = sp["start"]
    var end_p: Vector3 = sp["end"]
    body.position = start_p
    var dir := (end_p - start_p).normalized()
    if absf(dir.dot(Vector3.UP)) < 0.995:
        body.look_at(body.global_position + ctrl.global_transform.basis * dir, Vector3.UP)
    else:
        body.rotation.x = -PI * 0.5
    body.visible = false
    var impact := Node3D.new()
    impact.position = Vector3(end_p.x, 0.06, end_p.z)
    impact.visible = false
    ctrl.add_child(impact)
    # Sóng chấn texture + méo UV (thay cho vòng phẳng)
    var ring := MeshInstance3D.new()
    ring.mesh = _make_ground_quad(2.3)
    ring.material_override = _get_shared_mat("comet_ring_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.6, "spin": 0.6, "distort_strength": 0.07, "noise_scroll": 0.95,
    })
    _set_inst_tint(ring, ring_col)
    impact.add_child(ring)
    # Hố va chạm núi lửa 3D + vụ nổ hoa lửa 3 tầng 360° (thay cho quad scorch phẳng)
    var scorch := Node3D.new()
    impact.add_child(scorch)
    var custom_crater := _load_custom_vfx_mesh(GLB_METEOR_CRATER)
    var custom_burst := _load_custom_vfx_mesh(GLB_FIREBALL_BURST)
    if custom_crater != null:
        var cr_mi := MeshInstance3D.new()
        cr_mi.mesh = custom_crater
        cr_mi.scale = Vector3(1.85, 1.55, 1.85)
        cr_mi.material_override = _get_shared_mat("custom_meteor_crater_sh", SH_METEOR_MAGMA_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "magma_glow": 1.45, "vein_glow": 0.85, "tex_scale": 1.25, "base_alpha": 0.98,
        })
        cr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(cr_mi, shell_col)
        scorch.add_child(cr_mi)
    else:
        var pit := MeshInstance3D.new()
        pit.mesh = _make_ground_quad(3.6)
        pit.material_override = _get_shared_mat("comet_pit_sh", SH_RUNE, {
            "pattern_tex": K_SCORCH_01, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.25, "spin": 0.0, "distort_strength": 0.03, "fill": 0.14,
        })
        _set_inst_tint(pit, shell_col.lerp(dark_col, 0.35))
        scorch.add_child(pit)
    if custom_burst != null:
        var b_mi := MeshInstance3D.new()
        b_mi.mesh = custom_burst
        b_mi.scale = Vector3(1.25, 1.35, 1.25)
        b_mi.position = Vector3(0.0, 0.05, 0.0)
        b_mi.material_override = _get_shared_mat("custom_fireball_burst_sh", SH_FIREBALL_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.28, "scroll_speed": 4.2, "noise_scale": 1.9,
            "flutter_amp": 0.055, "rim_power": 2.1, "rim_boost": 0.50, "base_alpha": 0.94,
            "is_flame": true, "tint_mix": 0.18,
        })
        b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(b_mi, shell_col)
        scorch.add_child(b_mi)
    else:
        var flame_m := _build_flame_tongue_mesh(0.95, 1.85)
        var flame_mat := _get_shared_mat("comet_flame_sh", SH_ENERGY, {
            "main_tex": TEX_FLAME_WISP, "noise_tex": TEX_FBM, "intensity": 1.65, "core_boost": 0.85,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.6, "edge_soft": 0.12, "head_fade": 0.12, "distort_strength": 0.12,
        })
        for k in 5:
            var ang := float(k) * TAU / 5.0
            var fl := MeshInstance3D.new()
            fl.mesh = flame_m
            fl.material_override = flame_mat
            fl.position = Vector3(cos(ang) * 0.82, 0.02, sin(ang) * 0.82)
            fl.rotation.y = ang
            _set_inst_tint(fl, shell_col if k % 2 == 0 else core_col)
            scorch.add_child(fl)
    ctrl.meteors.append({
        "body": body,
        "spin_core": built["core"],
        "impact": impact,
        "ring": ring,
        "scorch": scorch,
        "start": start_p,
        "end": end_p,
        "delay": float(sp["delay"]),
        "fall_dur": float(sp["dur"]),
        "blast_r": float(sp["blast_r"]),
        "scorch_s": float(sp["scorch_s"]),
    })

# 2. TƯỜNG LỬA / VÒNG LỬA CHÁY / VỆT LỬA / LÔNG VŨ PHƯỢNG (spirit:fire_wall)
class _FireWallFx extends SkillFxNode:
    var mode := "ring"
    var flames: Array[Dictionary] = []
    var feathers: Array[Dictionary] = []
    var sparks: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var rise_u := 1.0 - pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 3.0)
        for f: Dictionary in flames:
            var node: Node3D = f["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(f["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            var pop := 1.0 - pow(1.0 - clampf(local_t / 0.16, 0.0, 1.0), 3.0)
            var ph := float(f["phase"])
            var lick := 0.80 + 0.28 * sin(t * float(f["freq"]) + ph)
            var sway := sin(t * 7.5 + ph) * 0.14
            var bs: Vector3 = f["scale"]
            node.scale = Vector3(bs.x * (0.9 + 0.14 * cos(t * 9.0 + ph)), bs.y * pop * rise_u * lick, bs.z)
            node.rotation.z = sway
        for ft: Dictionary in feathers:
            var node: Node3D = ft["node"]
            if not is_instance_valid(node):
                continue
            var u := clampf(t / maxf(float(ft["dur"]), 0.15), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 2.2)
            var dir: Vector3 = ft["dir"]
            var dist := float(ft["dist"]) * ease_u
            var y := float(ft["y0"]) + sin(u * PI) * float(ft["arc"])
            node.position = dir * dist + Vector3(0.0, y, 0.0)
            node.rotation.z = t * float(ft["roll"])
        for sp: Dictionary in sparks:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var cyc := fmod(t * float(sp["spd"]) + float(sp["phase"]), 1.0)
            var base: Vector3 = sp["base"]
            node.position = base + Vector3(sin(t * 4.5 + float(sp["phase"])) * 0.25, cyc * float(sp["rise"]), cos(t * 4.1 + float(sp["phase"])) * 0.25)
            node.scale = Vector3.ONE * (1.0 - cyc * 0.6)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_fire_wall(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float) -> SkillFxNode:
    var ctrl := _FireWallFx.new()
    var mode := str(layer.get("mode", "ring"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (4.0 if mode in ["ring", "wall"] else 2.2)
    ctrl.grow_time = 0.04
    ctrl.start_scale = 0.92
    ctrl.end_scale = 1.0
    ctrl.overshoot = 0.05
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var col_outer := Color(str(layer.get("color3", "#C82814")))
    var col_mid := color
    var col_inner := Color(str(layer.get("color2", "#FFF1A0")))
    var custom_pillar := _load_custom_vfx_mesh(GLB_FIREWALL_PILLAR)
    var flame_mat := _get_shared_mat("custom_firewall_pillar_sh", SH_FIREBALL_VFX, {
        "noise_tex": TEX_FBM, "intensity": 1.24, "scroll_speed": 3.5, "noise_scale": 2.2,
        "flutter_amp": 0.055, "rim_power": 2.2, "rim_boost": 0.45, "base_alpha": 0.94,
        "is_flame": true, "tint_mix": 0.18,
    }) if custom_pillar != null else _get_shared_mat("firewall_flame_sh", SH_ENERGY, {
        "main_tex": TEX_FLAME_WISP, "noise_tex": TEX_FBM, "intensity": 1.65, "core_boost": 0.88,
        "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.8, "edge_soft": 0.14, "head_fade": 0.14, "distort_strength": 0.15,
    })
    var scorch_mat := _get_shared_mat("firewall_scorch_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.05, "spin": 0.18, "distort_strength": 0.06, "noise_scroll": 0.65, "fill": 0.06,
    })
    var flame_big: Mesh = custom_pillar if custom_pillar != null else _build_flame_tongue_mesh(1.35, 2.55)
    var flame_mid: Mesh = custom_pillar if custom_pillar != null else _build_flame_tongue_mesh(1.0, 1.95)
    var pillar_scale_big := Vector3(1.55, 2.45, 1.55) if custom_pillar != null else Vector3.ONE
    var pillar_scale_mid := Vector3(1.18, 1.88, 1.18) if custom_pillar != null else Vector3.ONE
    if mode == "ring":
        var radius := float(layer.get("radius", 4.5))
        var count := mini(int(layer.get("count", 28)), 24)
        var scorch := MeshInstance3D.new()
        scorch.mesh = _make_ground_quad(radius * 2.45)
        scorch.material_override = scorch_mat
        scorch.position = Vector3(0.0, 0.05, 0.0)
        _set_inst_tint(scorch, col_outer.lerp(col_mid, 0.45))
        ctrl.add_child(scorch)
        for i in count:
            var ang := float(i) * TAU / float(count)
            var r_off := radius + (0.24 if i % 2 == 0 else -0.22)
            var pos := Vector3(cos(ang) * r_off, 0.02, sin(ang) * r_off)
            var fl := MeshInstance3D.new()
            fl.mesh = flame_big if i % 2 == 0 else flame_mid
            fl.material_override = flame_mat
            fl.position = pos
            fl.rotation.y = -ang + float(i % 3) * 0.35
            _set_inst_tint(fl, col_outer if i % 3 == 0 else (col_mid if i % 3 == 1 else col_inner))
            ctrl.add_child(fl)
            var h_scale := 1.0 + 0.34 * sin(float(i) * 1.7)
            var bs_f := (pillar_scale_big if i % 2 == 0 else pillar_scale_mid) * Vector3(1.0, h_scale, 1.0)
            ctrl.flames.append({"node": fl, "delay": float(i % 6) * 0.015, "phase": float(i) * 0.85, "freq": 10.5 + float(i % 4) * 2.1, "scale": bs_f})
        ctrl.add_child(_make_cpu_particles({
            "amount": 28, "lifetime": 0.95, "one_shot": false, "tex": K_FLAME_01, "size": 0.48,
            "shape": "ring", "radius": radius + 0.25, "inner_radius": maxf(0.2, radius - 0.5),
            "direction": Vector3.UP, "spread": 24.0, "vel_min": 1.6, "vel_max": 3.8,
            "gravity": Vector3(0, 0.8, 0), "pos": Vector3(0, 0.3, 0),
        }, col_inner))
    elif mode == "wall":
        var width := float(layer.get("width", 8.6))
        var count := mini(int(layer.get("count", 24)), 24)
        var base_q := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(width + 2.2, 2.8)
        base_q.mesh = pm
        base_q.material_override = _get_shared_mat("firewall_strip_sh", SH_ENERGY, {
            "main_tex": K_SCORCH_01, "noise_tex": TEX_FBM, "intensity": 1.15,
            "scroll_dir": Vector2(0.0, 0.4), "scroll_speed": 1.2, "edge_soft": 0.35, "head_fade": 0.25,
        })
        base_q.position = Vector3(0.0, 0.06, 0.0)
        _set_inst_tint(base_q, Color("#FF4E0C"))
        ctrl.add_child(base_q)
        if custom_pillar == null:
            # Màn rèm lửa liên tục khi không có mesh 3D
            var curtain := MeshInstance3D.new()
            var cm := PlaneMesh.new()
            cm.size = Vector2(width, 3.2)
            cm.orientation = PlaneMesh.FACE_Z
            curtain.mesh = cm
            curtain.material_override = flame_mat
            curtain.position = Vector3(0.0, 1.55, 0.0)
            _set_inst_tint(curtain, col_mid)
            ctrl.add_child(curtain)
        for i in count:
            var u := float(i) / maxf(float(count - 1), 1.0)
            var x := lerpf(-width * 0.5, width * 0.5, u)
            var z := (0.38 if i % 2 == 0 else -0.38)
            var fl := MeshInstance3D.new()
            fl.mesh = flame_big if i % 2 == 0 else flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3(x, 0.04, z)
            fl.rotation.y = float(i % 5) * 0.72
            fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(fl, col_outer if i % 3 == 0 else (col_mid if i % 3 == 1 else col_inner))
            ctrl.add_child(fl)
            var arch := 1.15 + 0.55 * sin(u * PI)
            var wall_s := (pillar_scale_big if i % 2 == 0 else pillar_scale_mid) * Vector3(1.25, arch, 1.25)
            ctrl.flames.append({"node": fl, "delay": absf(u - 0.5) * 0.10, "phase": float(i) * 0.9, "freq": 10.5 + float(i % 3) * 2.2, "scale": wall_s})
        ctrl.add_child(_make_cpu_particles({
            "amount": 32, "lifetime": 1.05, "one_shot": false, "tex": K_FLAME_01, "size": 0.56,
            "shape": "box", "extents": Vector3(width * 0.5, 0.4, 0.55), "direction": Vector3.UP,
            "spread": 24.0, "vel_min": 2.0, "vel_max": 4.8, "gravity": Vector3(0, 1.0, 0), "pos": Vector3(0, 0.45, 0),
        }, col_inner))
    elif mode == "trail":
        var length := float(layer.get("length", 6.8))
        var count := 16
        # Vòng bùng lửa ở điểm đi và điểm đến để dịch chuyển lửa rõ nét
        for end_z: float in [0.0, -minf(length * 0.72, 4.6)]:
            var burst_q := MeshInstance3D.new()
            burst_q.mesh = _make_ground_quad(4.6)
            burst_q.material_override = scorch_mat
            burst_q.position = Vector3(0.0, 0.09, end_z)
            _set_inst_tint(burst_q, col_mid)
            ctrl.add_child(burst_q)
            var burst_fl := _make_billboard_halo(3.2, K_FLAME_01, col_inner, 2.2)
            burst_fl.position = Vector3(0.0, 1.45, end_z)
            ctrl.add_child(burst_fl)
        var ribbon := MeshInstance3D.new()
        var rm := PlaneMesh.new()
        rm.size = Vector2(2.6, length)
        ribbon.mesh = rm
        ribbon.material_override = _get_shared_mat("firewall_trail_sh", SH_ENERGY, {
            "main_tex": K_TRACE_01, "noise_tex": TEX_FBM, "intensity": 2.1,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 2.8, "edge_soft": 0.25, "head_fade": 0.16,
        })
        ribbon.position = Vector3(0.0, 0.08, -length * 0.5)
        _set_inst_tint(ribbon, col_mid)
        ctrl.add_child(ribbon)
        for i in count:
            var u := float(i) / maxf(float(count - 1), 1.0)
            var fl := MeshInstance3D.new()
            fl.mesh = flame_big if i % 2 == 0 else flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3((0.55 if i % 2 == 0 else -0.55), 0.05, -u * length)
            fl.rotation.y = float(i) * 0.7
            _set_inst_tint(fl, col_mid if i % 2 == 0 else col_inner)
            ctrl.add_child(fl)
            var trail_s := (pillar_scale_big if i % 2 == 0 else pillar_scale_mid) * Vector3(1.15, 1.05 + 0.35 * (1.0 - u * 0.35), 1.15)
            ctrl.flames.append({"node": fl, "delay": u * 0.18, "phase": float(i) * 1.1, "freq": 12.0, "scale": trail_s})
        ctrl.add_child(_make_cpu_particles({
            "amount": 28, "lifetime": 0.85, "one_shot": false, "tex": K_FLAME_01, "size": 0.48,
            "shape": "box", "extents": Vector3(0.9, 0.3, length * 0.5), "direction": Vector3.UP,
            "spread": 32.0, "vel_min": 1.8, "vel_max": 4.2, "gravity": Vector3(0, 1.0, 0), "pos": Vector3(0, 0.35, -length * 0.5),
        }, col_inner))
    else:
        # Dịch Chuyển Lửa · Lông Vũ Phượng: 16 lông vũ phượng 3D điêu khắc bùng cánh xoè rực rỡ + vệt lửa 3D
        var custom_ft := _load_custom_vfx_mesh(GLB_PHOENIX_FEATHER)
        var f_mesh: Mesh = custom_ft if custom_ft != null else _build_feather_mesh(2.35, 0.92)
        var f_mat: Material = _get_shared_mat("custom_phoenix_feather_sh", SH_FIREBALL_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.32, "scroll_speed": 3.4, "noise_scale": 2.0,
            "flutter_amp": 0.04, "rim_power": 2.0, "rim_boost": 0.55, "base_alpha": 0.96,
            "is_flame": true, "tint_mix": 0.16,
        }) if custom_ft != null else _get_shared_mat("phoenix_feather_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.45, "core_boost": 0.95, "edge_soft": 0.18, "head_fade": 0.12,
        })
        var wing_ring := MeshInstance3D.new()
        wing_ring.mesh = _make_ground_quad(5.2)
        wing_ring.material_override = scorch_mat
        wing_ring.position = Vector3(0.0, 0.09, -1.2)
        _set_inst_tint(wing_ring, col_mid)
        ctrl.add_child(wing_ring)
        var count := maxi(16, int(layer.get("count", 16)))
        for i in count:
            var ang := float(i) * TAU / float(count)
            var dir := Vector3(cos(ang), 0.0, sin(ang))
            var ft := MeshInstance3D.new()
            ft.mesh = f_mesh
            ft.material_override = f_mat
            ft.position = Vector3(0.0, 1.55, -0.5)
            ft.rotation.y = -ang + PI * 0.5
            if custom_ft != null:
                ft.scale = Vector3.ONE * (2.45 if i % 2 == 0 else 1.95)
            ft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(ft, col_inner if i % 2 == 0 else col_mid)
            ctrl.add_child(ft)
            ctrl.feathers.append({"node": ft, "dir": dir, "dist": 5.8 + float(i % 3) * 0.9, "y0": 1.55, "arc": 1.35 + float(i % 2) * 0.45, "dur": 0.88, "roll": 4.5 if i % 2 == 0 else -4.5})
        for i in 10:
            var fl := MeshInstance3D.new()
            fl.mesh = flame_big if i % 2 == 0 else flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3((0.45 if i % 2 == 0 else -0.45), 0.05, -float(i) * 0.65)
            fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(fl, col_outer if i % 2 == 0 else col_mid)
            ctrl.add_child(fl)
            var f_sc := (pillar_scale_big if i % 2 == 0 else pillar_scale_mid) * Vector3(0.95, 1.05, 0.95)
            ctrl.flames.append({"node": fl, "delay": float(i) * 0.02, "phase": float(i), "freq": 13.0, "scale": f_sc})
        ctrl.add_child(_make_cpu_particles({
            "amount": 30, "lifetime": 0.85, "tex": K_FLAME_01, "size": 0.52, "radius": 0.9,
            "direction": Vector3.UP, "spread": 145.0, "vel_min": 3.5, "vel_max": 7.8, "pos": Vector3(0, 1.2, -0.5),
        }, col_inner))
    ctrl.refresh_geoms()
    return ctrl

# 3. CẦU LỬA / BA CẦU LỬA PHƯỢNG / CẦU LỬA TÁCH BA / NHỊP PHÉP THUẬT (spirit:fire_volley)
class _FireVolleyFx extends SkillFxNode:
    var mode := "single_bolt"
    var orbs: Array[Dictionary] = []
    var bursts: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        for o: Dictionary in orbs:
            var node: Node3D = o["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(o["delay"])
            var dur := float(o["dur"])
            if local_t < 0.0 or local_t > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(local_t / maxf(dur, 0.05), 0.0, 1.0)
            var p0: Vector3 = o["start"]
            var p1: Vector3 = o["end"]
            var pos := p0.lerp(p1, u)
            pos.y += sin(u * PI) * float(o["arc"])
            node.position = pos
            var sc := float(o["scale"]) * (0.85 + 0.25 * sin(local_t * 18.0))
            node.scale = Vector3.ONE * sc
            var spin_n: Node3D = o.get("spin", null)
            if spin_n != null and is_instance_valid(spin_n):
                spin_n.rotation.z = local_t * 12.0
        for b: Dictionary in bursts:
            var node: Node3D = b["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(b["delay"])
            var dur := float(b["dur"])
            if local_t < 0.0 or local_t > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(local_t / maxf(dur, 0.05), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 3.0)
            node.scale = Vector3.ONE * lerpf(0.25, float(b["max_s"]), ease_u)
            node.rotation.y = local_t * 4.5
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_fireball_orb(r: float, core_mat: Material, outer_mat: Material, winged: bool, arcane_diamond: bool) -> Dictionary:
    var root := Node3D.new()
    var spin := Node3D.new()
    root.add_child(spin)
    var halo_col := Color("#FF6CC8") if arcane_diamond else Color("#FF7818")
    var halo_tex := K_MAGIC_05 if arcane_diamond else K_FLAME_01
    var halo_s := r * 3.8 if arcane_diamond else r * 2.55
    var halo_i := 2.35 if arcane_diamond else 1.25
    var glow_halo := _make_billboard_halo(halo_s, halo_tex, halo_col, halo_i)
    root.add_child(glow_halo)
    if arcane_diamond:
        # Nhịp Phép Thuật: tinh thể kim cương phù văn 3D kèm đôi lưỡi liềm phép xoay rực rỡ
        var custom_arc := _load_custom_vfx_mesh(GLB_ARCANE_BOLT)
        if custom_arc != null:
            var arc_mi := MeshInstance3D.new()
            arc_mi.mesh = custom_arc
            arc_mi.scale = Vector3.ONE * (r * 1.55)
            arc_mi.material_override = _get_shared_mat("custom_arcane_bolt_sh", SH_AETHER_BEAM_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.32, "scroll_speed": 2.4, "noise_scale": 2.2,
                "rim_power": 1.9, "rim_boost": 0.58, "base_alpha": 0.96, "tint_mix": 0.22, "scroll_beam": false,
            })
            arc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(arc_mi, Color("#FF56B0"))
            spin.add_child(arc_mi)
        else:
            var dia := MeshInstance3D.new()
            var dm := CylinderMesh.new()
            dm.top_radius = 0.02
            dm.bottom_radius = r * 1.35
            dm.height = r * 2.6
            dm.radial_segments = 4
            dia.mesh = dm
            dia.material_override = core_mat
            dia.rotation.x = -PI * 0.5
            dia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            spin.add_child(dia)
            var halo := MeshInstance3D.new()
            halo.mesh = _build_ring_mesh(r * 1.35, r * 1.95, 6)
            halo.material_override = outer_mat
            halo.rotation.x = PI * 0.5
            halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            spin.add_child(halo)
            var tail := MeshInstance3D.new()
            var tm := CylinderMesh.new()
            tm.top_radius = r * 0.9
            tm.bottom_radius = 0.02
            tm.height = r * 2.6
            tm.radial_segments = 6
            tail.mesh = tm
            tail.material_override = outer_mat
            tail.rotation.x = PI * 0.5
            tail.position = Vector3(0.0, 0.0, r * 1.3)
            tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            root.add_child(tail)
    else:
        var custom_core := _load_custom_vfx_mesh(GLB_FIREBALL_CORE)
        var custom_flames := _load_custom_vfx_mesh(GLB_FIREBALL_FLAMES)
        if custom_core != null and custom_flames != null:
            var core_sh := _get_shared_mat("custom_fireball_core_sh", SH_FIREBALL_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.32, "scroll_speed": 2.4, "noise_scale": 2.3,
                "flutter_amp": 0.0, "rim_power": 2.2, "rim_boost": 0.55, "base_alpha": 0.98,
                "is_flame": false, "tint_mix": 0.14,
            })
            var flames_sh := _get_shared_mat("custom_fireball_flames_sh", SH_FIREBALL_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.24, "scroll_speed": 3.6, "noise_scale": 2.1,
                "flutter_amp": 0.055, "rim_power": 2.2, "rim_boost": 0.48, "base_alpha": 0.94,
                "is_flame": true, "tint_mix": 0.16,
            })
            var core := MeshInstance3D.new()
            core.mesh = custom_core
            core.scale = Vector3.ONE * (r * 1.18)
            core.material_override = core_sh
            core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(core, Color("#FF7A14"))
            spin.add_child(core)
            var flames := MeshInstance3D.new()
            flames.mesh = custom_flames
            flames.scale = Vector3.ONE * (r * 1.08)
            flames.material_override = flames_sh
            flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(flames, Color("#FF5208"))
            spin.add_child(flames)
        else:
            var core := MeshInstance3D.new()
            var cm := SphereMesh.new()
            cm.radius = r * 1.18
            cm.height = r * 2.36
            cm.radial_segments = 12
            cm.rings = 8
            core.mesh = cm
            core.material_override = core_mat
            core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            spin.add_child(core)
            var shell := MeshInstance3D.new()
            var sm := SphereMesh.new()
            sm.radius = r * 1.65
            sm.height = r * 3.3
            sm.radial_segments = 10
            sm.rings = 6
            shell.mesh = sm
            shell.material_override = outer_mat
            shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            spin.add_child(shell)
            # Đuôi gọn vừa phải để KHÔNG thò ngược ra sau lưng pháp sư lúc mới bắn
            var tail := MeshInstance3D.new()
            var tm := CylinderMesh.new()
            tm.top_radius = r * 1.3
            tm.bottom_radius = 0.03
            tm.height = r * 2.8
            tm.radial_segments = 10
            tail.mesh = tm
            tail.material_override = outer_mat
            tail.rotation.x = PI * 0.5
            tail.position = Vector3(0.0, 0.0, r * 1.4)
            tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            root.add_child(tail)
        if winged:
            var w_mesh := _build_feather_mesh(r * 4.0, r * 1.55)
            for sgn: float in [-1.0, 1.0]:
                var w := MeshInstance3D.new()
                w.mesh = w_mesh
                w.material_override = core_mat
                w.position = Vector3(sgn * r * 0.85, 0.0, r * 0.25)
                w.rotation.y = sgn * deg_to_rad(-138.0)
                w.rotation.z = sgn * deg_to_rad(14.0)
                w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                root.add_child(w)
    return {"root": root, "spin": spin}

static func _add_fire_burst(ctrl: _FireVolleyFx, pos: Vector3, delay: float, dur: float, max_s: float, ring_mat: Material, core_mat: Material) -> void:
    var b := Node3D.new()
    b.position = pos
    b.visible = false
    ctrl.add_child(b)
    var ring := MeshInstance3D.new()
    ring.mesh = _make_ground_quad(2.35)
    ring.material_override = _get_shared_mat("fire_volley_ring_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 0.92, "spin": 1.2, "distort_strength": 0.07, "fill": 0.04,
    })
    _set_inst_tint(ring, Color("#FF440A"))
    b.add_child(ring)
    var custom_burst := _load_custom_vfx_mesh(GLB_FIREBALL_BURST)
    if custom_burst != null:
        var burst_sh := _get_shared_mat("custom_fireball_burst_sh", SH_FIREBALL_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.28, "scroll_speed": 4.2, "noise_scale": 1.9,
            "flutter_amp": 0.055, "rim_power": 2.1, "rim_boost": 0.50, "base_alpha": 0.94,
            "is_flame": true, "tint_mix": 0.18,
        })
        var bm_inst := MeshInstance3D.new()
        bm_inst.mesh = custom_burst
        bm_inst.scale = Vector3.ONE * 0.72
        bm_inst.material_override = burst_sh
        bm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(bm_inst, Color("#FF5610"))
        b.add_child(bm_inst)
    else:
        var fl_m := _build_flame_tongue_mesh(0.75, 1.85)
        var fl_sh := _get_shared_mat("firewall_flame_sh", SH_ENERGY, {
            "main_tex": TEX_FLAME_WISP, "noise_tex": TEX_FBM, "intensity": 1.95, "core_boost": 0.9,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.8, "edge_soft": 0.14, "head_fade": 0.14, "distort_strength": 0.15,
        })
        for k in 6:
            var ang := float(k) * TAU / 6.0
            var fl := MeshInstance3D.new()
            fl.mesh = fl_m
            fl.material_override = fl_sh
            fl.position = Vector3(cos(ang) * 0.65, 0.0, sin(ang) * 0.65)
            fl.rotation.y = ang
            _set_inst_tint(fl, Color("#FFF098") if k % 2 == 0 else Color("#FF6418"))
            b.add_child(fl)
    var flare := _make_billboard_halo(1.45, K_FLAME_01, Color("#FF7C1A"), 1.35)
    flare.position = Vector3(0.0, 0.55, 0.0)
    b.add_child(flare)
    ctrl.bursts.append({"node": b, "delay": delay, "dur": dur, "max_s": max_s})

static func _spawn_fire_volley(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _FireVolleyFx.new()
    var mode := str(layer.get("mode", "single_bolt"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else 1.55
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.74))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var core_mat := _make_fx_mat(Color(str(layer.get("color2", "#FFF4B0"))), 0.98, true)
    var outer_mat := _make_fx_mat(color, 0.95, true)
    var ring_mat := _make_fx_mat(Color(str(layer.get("color3", "#FF5420"))), 0.95, true)
    ctrl.fade_mats = [{"mat": core_mat, "alpha": 0.98}, {"mat": outer_mat, "alpha": 0.95}, {"mat": ring_mat, "alpha": 0.95}]
    var reach := float(layer.get("reach", 10.0))
    var target_d := reach
    if hit_pos.is_finite():
        var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
        if d > 1.2 and d < reach + 1.5:
            target_d = maxf(4.2, d)
    if mode == "phoenix_triple":
        # 3 cầu lửa phượng lớn bay lần lượt về PHÍA TRƯỚC (-Z), quả 3 khổng lồ nổ lan 5 m
        for i in 3:
            var big := i == 2
            var built := _build_fireball_orb(0.76 if big else 0.56, core_mat, outer_mat, true, false)
            var node: Node3D = built["root"]
            node.visible = false
            ctrl.add_child(node)
            var lat := (-1.45 if i == 0 else (1.45 if i == 1 else 0.0))
            var p0 := Vector3(lat, 1.85, -1.25)
            var p1 := Vector3(lat * 0.18, 1.35, -target_d - 0.8)
            var delay := float(i) * 0.22
            var dur := 0.48 if big else 0.40
            ctrl.orbs.append({"node": node, "spin": built["spin"], "start": p0, "end": p1, "delay": delay, "dur": dur, "arc": 0.95 if big else 0.65, "scale": 1.35 if big else 1.15})
            _add_fire_burst(ctrl, Vector3(p1.x, 0.16, p1.z), delay + dur * 0.9, 0.78 if big else 0.42, 4.8 if big else 2.2, ring_mat, core_mat)
    elif mode == "split_fan":
        # 1 cầu lửa lớn bay thẳng ra trước rồi tách làm 3 cầu lửa lớn toả hình quạt rộng (-32°, 0°, +32°)
        var split_d := 2.4
        var main_b := _build_fireball_orb(0.68, core_mat, outer_mat, false, false)
        var main_n: Node3D = main_b["root"]
        ctrl.add_child(main_n)
        ctrl.orbs.append({"node": main_n, "spin": main_b["spin"], "start": Vector3(0.0, 1.8, -1.0), "end": Vector3(0.0, 1.8, -split_d), "delay": 0.0, "dur": 0.24, "arc": 0.28, "scale": 1.25})
        _add_fire_burst(ctrl, Vector3(0.0, 1.5, -split_d), 0.22, 0.34, 2.4, core_mat, outer_mat)
        var angles := [-32.0, 0.0, 32.0]
        var fan_len := maxf(target_d * 1.1, 5.2)
        for ang_deg: float in angles:
            var rad := deg_to_rad(ang_deg)
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var sb := _build_fireball_orb(0.56, core_mat, ring_mat, false, false)
            var sn: Node3D = sb["root"]
            sn.rotation.y = -rad
            sn.visible = false
            ctrl.add_child(sn)
            var p0 := Vector3(0.0, 1.8, -split_d)
            var p1 := p0 + dir * fan_len
            ctrl.orbs.append({"node": sn, "spin": sb["spin"], "start": p0, "end": p1, "delay": 0.24, "dur": 0.56, "arc": 0.45, "scale": 1.22})
            _add_fire_burst(ctrl, Vector3(p1.x, 0.18, p1.z), 0.72, 0.56, 2.6, ring_mat, core_mat)
    elif mode == "arcane_rhythm":
        # Nhịp Phép Thuật: 3 thoi phù văn hồng-vàng xoay rực rỡ bay thẳng về trước, nhịp 3 nổ vòng phù văn lớn
        for i in 3:
            var big := i == 2
            var built := _build_fireball_orb(0.76 if big else 0.58, core_mat, outer_mat, false, true)
            var node: Node3D = built["root"]
            node.visible = false
            ctrl.add_child(node)
            var lat := (-1.35 if i == 0 else (1.35 if i == 1 else 0.0))
            var delay := float(i) * 0.20
            var dur := 0.44
            ctrl.orbs.append({"node": node, "spin": built["spin"], "start": Vector3(lat, 1.9 + float(i) * 0.14, -1.2), "end": Vector3(lat * 0.15, 1.5, -target_d - 0.6), "delay": delay, "dur": dur, "arc": 0.55, "scale": 1.42 if big else 1.2})
            _add_fire_burst(ctrl, Vector3(lat * 0.15, 0.20, -target_d - 0.6), delay + dur * 0.9, 0.68 if big else 0.38, 3.8 if big else 2.0, outer_mat, core_mat)
    else:
        # single_bolt: Quả Cầu Lửa 3D sculpted bay rõ tới mục tiêu + tàn lửa bay theo + vụ nổ hoa lửa 3D
        var built := _build_fireball_orb(0.72, core_mat, outer_mat, false, false)
        var node: Node3D = built["root"]
        ctrl.add_child(node)
        ctrl.orbs.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 1.85, -1.1), "end": Vector3(0.0, 1.3, -target_d - 0.5), "delay": 0.0, "dur": 0.46, "arc": 0.55, "scale": 1.35})
        ctrl.add_child(_make_cpu_particles({
            "amount": 22, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.34, "intensity": 1.95,
            "shape": "box", "extents": Vector3(0.55, 0.35, target_d * 0.42),
            "direction": Vector3(0, 0.7, 0.6), "spread": 55.0, "vel_min": 1.2, "vel_max": 3.4,
            "pos": Vector3(0.0, 1.55, -target_d * 0.52),
        }, Color("#FFB83C")))
        _add_fire_burst(ctrl, Vector3(0.0, 0.18, -target_d - 0.5), 0.42, 0.62, 3.2, ring_mat, core_mat)
    ctrl.refresh_geoms()
    return ctrl

# 4. TINH LINH LỬA / CÁO TUYẾT / TINH LINH SAO — ĐẶT TẠI GỐC NÚT TRIỆU HỒI (spirit:mage_wisp)
class _MageWispFx extends SkillFxNode:
    var mode := "fire_wisps"
    var wisps: Array[Dictionary] = []
    var sparks: Array[Dictionary] = []
    var spark_cd := 0.14
    var star_body: Node3D = null
    var star_ring_a: Node3D = null
    var star_ring_b: Node3D = null
    var wing_l: Node3D = null
    var wing_r: Node3D = null
    var beam_node: Node3D = null
    var beam_hit: Node3D = null
    var fox_pivot: Node3D = null
    var fox_pounce_dur := 0.38
    var fox_pounce_start := Vector3.ZERO
    var fox_pounce_ctrl := Vector3.ZERO
    var fox_pounce_active := false
    var fox_prev_world := Vector3.ZERO
    var fox_trail_dots: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _find_nearest_enemy_world(max_d: float = 12.0) -> Node3D:
        if not is_inside_tree():
            return null
        var best: Node3D = null
        var best_sq := max_d * max_d
        var my_pos := global_position
        for e in get_tree().get_nodes_in_group("prototype_enemies"):
            if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                var sq := (e as Node3D).global_position.distance_squared_to(my_pos)
                if sq < best_sq:
                    best_sq = sq
                    best = e as Node3D
        return best

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if mode == "fire_wisps":
            var enemy := _find_nearest_enemy_world(11.0)
            for w: Dictionary in wisps:
                var node: Node3D = w["node"]
                if not is_instance_valid(node):
                    continue
                var ang := float(w["ang"]) + t * float(w["spd"])
                var r := float(w["r"])
                var y := float(w["y"]) + sin(t * 4.5 + float(w["ang"])) * 0.22
                node.position = Vector3(cos(ang) * r, y, sin(ang) * r)
                if enemy != null:
                    var look_p := Vector3(enemy.global_position.x, node.global_position.y, enemy.global_position.z)
                    if look_p.distance_squared_to(node.global_position) > 0.01:
                        node.look_at(look_p, Vector3.UP)
                else:
                    var tan_dir := Vector3(-sin(ang), 0.0, cos(ang))
                    node.look_at(node.global_position + global_transform.basis * tan_dir, Vector3.UP)
            # Thỉnh thoảng bắn tia lửa nhỏ vào kẻ địch gần nhất
            spark_cd -= delta
            if spark_cd <= 0.0 and not sparks.is_empty():
                spark_cd = 0.26
                for sp: Dictionary in sparks:
                    if not bool(sp["active"]):
                        sp["active"] = true
                        sp["t"] = 0.0
                        var idx: int = int(sp["wisp_idx"]) % maxi(1, wisps.size())
                        var origin_local: Vector3 = (wisps[idx]["node"] as Node3D).position
                        sp["start"] = origin_local
                        if enemy != null:
                            sp["end"] = to_local(enemy.global_position + Vector3(0.0, 1.15, 0.0))
                        else:
                            sp["end"] = origin_local + Vector3(0.0, -0.4, -4.5)
                        break
            for sp: Dictionary in sparks:
                var node: Node3D = sp["node"]
                if not is_instance_valid(node):
                    continue
                if not bool(sp["active"]):
                    node.visible = false
                    continue
                sp["t"] = float(sp["t"]) + delta
                var u := float(sp["t"]) / 0.34
                if u >= 1.0:
                    sp["active"] = false
                    node.visible = false
                else:
                    node.visible = true
                    var p0: Vector3 = sp["start"]
                    var p1: Vector3 = sp["end"]
                    node.position = p0.lerp(p1, u)
                    var d := p1 - p0
                    if d.length_squared() > 0.01:
                        node.look_at(node.global_position + global_transform.basis * d.normalized(), Vector3.UP)
        elif mode == "star_spirit":
            if star_body != null and is_instance_valid(star_body):
                var orbit_a := t * 1.45 + 0.75
                star_body.position = Vector3(cos(orbit_a) * 1.75, 2.75 + sin(t * 3.4) * 0.20, sin(orbit_a) * 1.55)
                star_body.rotation.y = t * 1.4
            if star_ring_a != null and is_instance_valid(star_ring_a):
                star_ring_a.rotation.y = t * 3.8
                star_ring_a.rotation.x = deg_to_rad(58.0) + sin(t * 2.0) * 0.25
            if star_ring_b != null and is_instance_valid(star_ring_b):
                star_ring_b.rotation.y = -t * 3.2
                star_ring_b.rotation.z = deg_to_rad(62.0)
            var flap := sin(t * 8.5) * 0.32
            if wing_l != null and is_instance_valid(wing_l):
                wing_l.rotation.y = deg_to_rad(28.0) + flap
            if wing_r != null and is_instance_valid(wing_r):
                wing_r.rotation.y = deg_to_rad(-28.0) - flap
            if beam_node != null and is_instance_valid(beam_node):
                var enemy := _find_nearest_enemy_world(12.0)
                var origin_w := star_body.global_position if star_body != null else global_position + Vector3(0.0, 1.48, 0.0)
                var target_w := (enemy.global_position + Vector3(0.0, 1.05, 0.0)) if enemy != null else (origin_w + (-global_transform.basis.z) * 5.2)
                var diff := target_w - origin_w
                var dist := maxf(0.4, diff.length())
                beam_node.global_position = origin_w
                if absf(diff.normalized().dot(Vector3.UP)) < 0.99:
                    beam_node.look_at(target_w, Vector3.UP)
                var pulse := 0.72 + 0.35 * sin(t * 22.0)
                beam_node.scale = Vector3(pulse, pulse, dist)
                if beam_hit != null and is_instance_valid(beam_hit):
                    beam_hit.global_position = target_w
                    beam_hit.scale = Vector3.ONE * (0.75 + 0.35 * sin(t * 26.0))
        elif mode == "snow_fox":
            if fox_pivot != null and is_instance_valid(fox_pivot):
                if fox_pounce_active and t < fox_pounce_dur:
                    var u := clampf(t / maxf(fox_pounce_dur, 0.05), 0.0, 1.0)
                    var inv := 1.0 - u
                    var p_end := global_position + Vector3(1.55, 0.0, 0.0)
                    var world_p := inv * inv * fox_pounce_start + 2.0 * inv * u * fox_pounce_ctrl + u * u * p_end
                    var vel := 2.0 * inv * (fox_pounce_ctrl - fox_pounce_start) + 2.0 * u * (p_end - fox_pounce_ctrl)
                    fox_pivot.global_position = world_p
                    var flat_v := Vector3(vel.x, 0.0, vel.z)
                    if flat_v.length_squared() > 0.001:
                        fox_pivot.look_at(world_p + flat_v.normalized(), Vector3.UP)
                else:
                    fox_pounce_active = false
                    # Cáo Tuyết chạy vòng quanh điểm triệu hồi (4 chân chạm đất, thân nằm ngang, đầu theo hướng chạy)
                    var ang := (t - fox_pounce_dur) * 2.15
                    var orbit_r := 1.55
                    var desired_w := global_position + Vector3(cos(ang) * orbit_r, 0.0, sin(ang) * orbit_r)
                    fox_pivot.global_position = desired_w
                    var tan_dir := Vector3(-sin(ang), 0.0, cos(ang))
                    if tan_dir.length_squared() > 0.001:
                        fox_pivot.look_at(desired_w + tan_dir, Vector3.UP)
                fox_prev_world = global_position
                # Hạt sương băng lấp lánh quanh đuôi cáo
                for td: Dictionary in fox_trail_dots:
                    var dn: Node3D = td["node"]
                    if not is_instance_valid(dn):
                        continue
                    var cyc := fmod(t * 1.8 + float(td["phase"]), 1.0)
                    dn.position = Vector3(sin(t * 5.0 + float(td["phase"]) * 6.0) * 0.25, 0.25 + cyc * 0.55, 0.65 + cyc * 1.1)
                    dn.scale = Vector3.ONE * (1.0 - cyc * 0.75)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_mage_wisp(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float) -> SkillFxNode:
    var ctrl := _MageWispFx.new()
    var mode := str(layer.get("mode", "fire_wisps"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else 5.0
    ctrl.grow_time = 0.08
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.90))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    ctrl.fox_prev_world = at
    var c2 := Color(str(layer.get("color2", "#FFF6B8")))
    var core_mat := _make_fx_mat(c2, 0.98, true)
    var body_mat := _make_fx_mat(color, 0.92, true)
    var dark_mat := _make_fx_mat(Color("#240A06"), 0.95, false)
    ctrl.fade_mats = [{"mat": core_mat, "alpha": 0.98}, {"mat": body_mat, "alpha": 0.92}, {"mat": dark_mat, "alpha": 0.95}]
    if mode == "fire_wisps":
        # 3 tinh linh lửa 3D điêu khắc có đôi cánh lửa & mắt sáng bay quanh pháp sư, bắn tia lửa
        var custom_wisp := _load_custom_vfx_mesh(GLB_SPIRIT_WISP)
        var wisp_sh := _get_shared_mat("custom_fire_wisp_sh", SH_FIREBALL_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.28, "scroll_speed": 3.2, "noise_scale": 2.0,
            "flutter_amp": 0.035, "rim_power": 2.1, "rim_boost": 0.52, "base_alpha": 0.96,
            "is_flame": true, "tint_mix": 0.18,
        })
        var eye_m := SphereMesh.new()
        eye_m.radius = 0.11
        eye_m.height = 0.22
        for i in 3:
            var wisp := Node3D.new()
            ctrl.add_child(wisp)
            if custom_wisp != null:
                var wm := MeshInstance3D.new()
                wm.mesh = custom_wisp
                wm.scale = Vector3.ONE * 1.18
                wm.material_override = wisp_sh
                wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(wm, Color("#FF7414"))
                wisp.add_child(wm)
                var w_halo := _make_billboard_halo(1.85, K_FLAME_01, Color("#FF9A28"), 1.35)
                wisp.add_child(w_halo)
            else:
                var body_m := SphereMesh.new()
                body_m.radius = 0.44
                body_m.height = 0.98
                var b := MeshInstance3D.new()
                b.mesh = body_m
                b.material_override = body_mat
                b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wisp.add_child(b)
            # Hai mắt sáng nhìn rõ hướng mặt (-Z)
            for sgn: float in [-1.0, 1.0]:
                var eye_bg := MeshInstance3D.new()
                eye_bg.mesh = eye_m
                eye_bg.material_override = dark_mat
                eye_bg.scale = Vector3(1.25, 1.25, 0.7)
                eye_bg.position = Vector3(sgn * 0.18, 0.16, -0.44)
                eye_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wisp.add_child(eye_bg)
                var eye := MeshInstance3D.new()
                eye.mesh = eye_m
                eye.material_override = core_mat
                eye.scale = Vector3(0.85, 0.85, 0.85)
                eye.position = Vector3(sgn * 0.18, 0.16, -0.49)
                eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wisp.add_child(eye)
            ctrl.wisps.append({"node": wisp, "ang": float(i) * TAU / 3.0 + 0.5, "r": 1.95, "y": 2.35 + float(i % 2) * 0.35, "spd": 2.4})
        # 3 đạn tia lửa nhỏ tái sử dụng liên tục
        var bolt_m := CylinderMesh.new()
        bolt_m.top_radius = 0.05
        bolt_m.bottom_radius = 0.18
        bolt_m.height = 1.35
        bolt_m.radial_segments = 8
        for i in 3:
            var sp := MeshInstance3D.new()
            sp.mesh = bolt_m
            sp.material_override = core_mat
            sp.rotation.x = -PI * 0.5
            var holder := Node3D.new()
            holder.add_child(sp)
            holder.visible = false
            ctrl.add_child(holder)
            ctrl.sparks.append({"node": holder, "active": false, "t": 0.0, "wisp_idx": i, "start": Vector3.ZERO, "end": Vector3.ZERO})
        ctrl.refresh_geoms()
    elif mode == "star_spirit":
        # Tinh linh sao 3D rực rỡ: tinh thể sao 5 cánh 3D + ấn ký thiên văn xoay + đôi cánh lông vũ sao + chùm tia xoắn Aether
        var custom_star := _load_custom_vfx_mesh(GLB_STAR_CRYSTAL)
        var custom_sigil := _load_custom_vfx_mesh(GLB_AETHER_SIGIL)
        var custom_ft := _load_custom_vfx_mesh(GLB_PHOENIX_FEATHER)
        var custom_beam := _load_custom_vfx_mesh(GLB_AETHER_BEAM)
        var star_sh := _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
            "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.22, "scroll_beam": false,
        })
        var sb := Node3D.new()
        sb.position = Vector3(1.55, 3.05, 1.15)
        ctrl.add_child(sb)
        ctrl.star_body = sb
        var star := MeshInstance3D.new()
        star.mesh = custom_star if custom_star != null else _build_star5_mesh(1.32, 0.56, 0.42)
        star.scale = Vector3.ONE * 1.25 if custom_star != null else Vector3.ONE
        star.material_override = star_sh
        star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(star, Color("#FFD84A"))
        sb.add_child(star)
        var star_halo := _make_billboard_halo(3.1, K_STAR_08, Color("#B468FF"), 1.65)
        sb.add_child(star_halo)
        var astral_q := MeshInstance3D.new()
        astral_q.mesh = _make_ground_quad(4.6)
        astral_q.material_override = _get_shared_mat("star_spirit_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 5, "procedural_mix": 0.35,
            "intensity": 1.35, "spin": 0.85, "distort_strength": 0.04, "fill": 0.10,
        })
        astral_q.position = Vector3(0.0, 0.12, 0.0)
        _set_inst_tint(astral_q, Color("#9C50FF"))
        ctrl.add_child(astral_q)
        # 2 cánh sao 3D lớn
        var wing_m: Mesh = custom_ft if custom_ft != null else _build_feather_mesh(2.25, 0.88)
        for sgn: float in [-1.0, 1.0]:
            var wp := Node3D.new()
            wp.position = Vector3(sgn * 0.52, 0.12, 0.10)
            sb.add_child(wp)
            for k in 2:
                var wm := MeshInstance3D.new()
                wm.mesh = wing_m
                wm.material_override = star_sh
                wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(wm, Color("#FFE478") if k == 0 else Color("#B472FF"))
                wm.rotation.y = sgn * deg_to_rad(-92.0 - float(k) * 20.0)
                wm.rotation.z = sgn * deg_to_rad(18.0 - float(k) * 24.0)
                var ws := (2.2 if custom_ft != null else 1.0) * (1.0 - float(k) * 0.22)
                wm.scale = Vector3.ONE * ws
                wp.add_child(wm)
            if sgn < 0.0:
                ctrl.wing_l = wp
            else:
                ctrl.wing_r = wp
        # 2 vòng quỹ đạo thiên văn 3D xoay quanh tinh linh
        var ra := MeshInstance3D.new()
        ra.mesh = custom_sigil if custom_sigil != null else _build_ring_mesh(1.42, 1.72, 32)
        ra.scale = Vector3.ONE * 1.48 if custom_sigil != null else Vector3.ONE
        ra.material_override = star_sh
        ra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(ra, Color("#98D8FF"))
        sb.add_child(ra)
        ctrl.star_ring_a = ra
        var rb := MeshInstance3D.new()
        rb.mesh = _build_ring_mesh(1.78, 2.02, 32)
        rb.material_override = core_mat
        rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sb.add_child(rb)
        ctrl.star_ring_b = rb
        # Chùm tia xoắn Aether bắn thẳng vào địch gần nhất
        var b_root := Node3D.new()
        ctrl.add_child(b_root)
        ctrl.beam_node = b_root
        if custom_beam != null:
            var bm_mi := MeshInstance3D.new()
            bm_mi.mesh = custom_beam
            bm_mi.scale = Vector3(0.75, 0.75, 1.0)
            bm_mi.material_override = _get_shared_mat("custom_aether_beam_sh", SH_AETHER_BEAM_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.38, "scroll_speed": 5.8, "noise_scale": 2.6,
                "rim_power": 1.9, "rim_boost": 0.58, "base_alpha": 0.94, "tint_mix": 0.24, "scroll_beam": true,
            })
            bm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(bm_mi, Color("#D8A0FF"))
            b_root.add_child(bm_mi)
        else:
            var bc := MeshInstance3D.new()
            var bcm := CylinderMesh.new()
            bcm.top_radius = 0.18
            bcm.bottom_radius = 0.18
            bcm.height = 1.0
            bcm.radial_segments = 8
            bc.mesh = bcm
            bc.material_override = core_mat
            bc.rotation.x = PI * 0.5
            bc.position = Vector3(0.0, 0.0, -0.5)
            bc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            b_root.add_child(bc)
        var hit_star := _make_billboard_halo(2.2, K_STAR_08, Color("#FFE888"), 1.65)
        ctrl.add_child(hit_star)
        ctrl.refresh_geoms()
        ctrl.beam_hit = hit_star
        ctrl.refresh_geoms()
    else:
        # snow_fox: Cáo Tuyết 4 chân chạm đất, thân nằm ngang, đầu −Z, chạy vòng săn mục tiêu, khối 3D xanh băng
        var pivot := Node3D.new()
        ctrl.add_child(pivot)
        ctrl.fox_pivot = pivot
        var fox_path := "res://assets/quaternius/animals/Fox.gltf"
        var packed := load(fox_path) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            var ice_tint := Color("#4FC2FF").lerp(color, 0.35)
            var ice_mat := _setup_animal_spirit(model, fox_path, ice_tint, "Gallop", 1.55, 0.84)
            ctrl.fade_mats.append({"mat": ice_mat, "alpha": 0.84})
            model.scale = Vector3.ONE * clampf(float(layer.get("fox_scale", 0.82)) * 0.62, 0.72, 0.92)
            pivot.add_child(model)
        # Pounce nhẹ từ phía pháp sư tới vòng chạy quanh mục tiêu
        var caster := _find_caster(parent, at)
        if caster != null and caster.global_position.distance_to(at) > 0.8:
            var fwd := Basis(Vector3.UP, caster.rotation.y) * Vector3.FORWARD
            ctrl.fox_pounce_active = true
            ctrl.fox_pounce_start = caster.global_position + fwd * 0.65 + Vector3(0.0, 0.15, 0.0)
            ctrl.fox_pounce_ctrl = ctrl.fox_pounce_start.lerp(at + Vector3(1.55, 0.0, 0.0), 0.5) + Vector3(0.0, 0.65, 0.0)
            pivot.global_position = ctrl.fox_pounce_start
        # Hạt sương tuyết bay sau đuôi cáo
        var dot_m := BoxMesh.new()
        dot_m.size = Vector3(0.14, 0.14, 0.14)
        for i in 8:
            var dn := MeshInstance3D.new()
            dn.mesh = dot_m
            dn.material_override = core_mat if i % 2 == 0 else body_mat
            dn.rotation = Vector3(0.6, float(i), 0.4)
            dn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            pivot.add_child(dn)
            ctrl.fox_trail_dots.append({"node": dn, "phase": float(i) / 8.0})
    return ctrl

# 5. BĂNG PHA LÊ: MŨI BĂNG, HOA TUYẾT, MẶT ĐẤT ĐÓNG BĂNG, NGỤC BĂNG, LỒNG BĂNG, TRĂNG BĂNG, GIÁO BĂNG, BÃO TUYẾT, VỆT BĂNG (spirit:ice_crystal)
class _IceCrystalFx extends SkillFxNode:
    var mode := "icicle"
    var movers: Array[Dictionary] = []
    var bloom_node: Node3D = null
    var bloom_delay := 0.22
    var bloom_max_s := 1.0
    var spikes: Array[Dictionary] = []
    var mist_puffs: Array[Dictionary] = []
    var shatter_chunks: Array[Dictionary] = []
    var shatter_time := 1.25
    var shatter_done := false
    var prisons: Array[Dictionary] = []
    var decoys: Array[Dictionary] = []
    var swirl_flakes: Array[Dictionary] = []
    var gale_rings: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        for mv: Dictionary in movers:
            var node: Node3D = mv["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(mv["delay"])
            var dur := float(mv["dur"])
            if local_t < 0.0 or local_t > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(local_t / maxf(dur, 0.05), 0.0, 1.0)
            var p0: Vector3 = mv["start"]
            var p1: Vector3 = mv["end"]
            node.position = p0.lerp(p1, u)
            var spin_n: Node3D = mv.get("spin", null)
            if spin_n != null and is_instance_valid(spin_n):
                spin_n.rotation.z = local_t * float(mv.get("spin_spd", 8.0))
        if bloom_node != null and is_instance_valid(bloom_node):
            var bt := t - bloom_delay
            if bt < 0.0:
                bloom_node.visible = false
            else:
                bloom_node.visible = true
                var bu := 1.0 - pow(1.0 - clampf(bt / 0.26, 0.0, 1.0), 3.0)
                bloom_node.scale = Vector3.ONE * lerpf(0.08, bloom_max_s, bu)
                bloom_node.rotation.y = bt * 0.65
        for sp: Dictionary in spikes:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(sp["delay"])
            if local_t < 0.0:
                node.visible = false
                continue
            node.visible = true
            var pop := 1.0 - pow(1.0 - clampf(local_t / 0.18, 0.0, 1.0), 3.0)
            var bs: Vector3 = sp["scale"]
            node.scale = Vector3(bs.x, bs.y * lerpf(0.05, 1.0, pop), bs.z)
        for mp: Dictionary in mist_puffs:
            var node: Node3D = mp["node"]
            if not is_instance_valid(node):
                continue
            var cyc := fmod(t * float(mp["spd"]) + float(mp["phase"]), 1.0)
            var base: Vector3 = mp["base"]
            node.position = base + Vector3(sin(t * 2.4 + float(mp["phase"]) * 6.0) * 0.25, cyc * float(mp["rise"]), cos(t * 2.1 + float(mp["phase"]) * 6.0) * 0.25)
            node.scale = Vector3.ONE * lerpf(0.45, 1.15, sin(cyc * PI))
        for pr: Dictionary in prisons:
            var cage: Node3D = pr["cage"]
            var break_t := float(pr["break_t"])
            if is_instance_valid(cage):
                var local_t := t - float(pr["delay"])
                if local_t < 0.0:
                    cage.visible = false
                elif t < break_t:
                    cage.visible = true
                    var pop := 1.0 - pow(1.0 - clampf(local_t / 0.22, 0.0, 1.0), 3.0)
                    cage.scale = Vector3(1.0, lerpf(0.05, 1.0, pop), 1.0)
                else:
                    cage.visible = false
        for dc: Dictionary in decoys:
            var statue: Node3D = dc["statue"]
            var sigil: Node3D = dc.get("sigil", null)
            var burst_ring: Node3D = dc.get("burst_ring", null)
            var delay_t := float(dc["delay"])
            var break_t := float(dc["break_t"])
            var base_pos: Vector3 = dc["pos"]
            var base_s := float(dc["scale"])
            if is_instance_valid(statue):
                var lt := t - delay_t
                if lt < 0.0:
                    statue.visible = false
                elif t < break_t:
                    statue.visible = true
                    var pop_u := clampf(lt / 0.16, 0.0, 1.0)
                    var spring := 1.0 - pow(1.0 - pop_u, 3.0) + sin(pop_u * PI) * 0.10
                    var sy := lerpf(0.12, 1.0, spring) * base_s
                    var sxz := lerpf(0.55, 1.0, spring) * base_s
                    var jitter := Vector3.ZERO
                    # Rung nứt dữ dội 0.14s trước khi vỡ tan
                    if t >= break_t - 0.14:
                        var fu := clampf((t - (break_t - 0.14)) / 0.14, 0.0, 1.0)
                        var amp := 0.045 * fu
                        jitter = Vector3(sin(t * 78.0) * amp, 0.0, cos(t * 64.0) * amp)
                        sxz *= 1.0 + 0.08 * fu
                        sy *= 1.0 + 0.06 * fu
                    statue.position = base_pos + jitter
                    statue.scale = Vector3(sxz, sy, sxz)
                else:
                    statue.visible = false
            if sigil != null and is_instance_valid(sigil):
                var lt2 := t - delay_t
                if lt2 < 0.0:
                    sigil.visible = false
                else:
                    sigil.visible = true
                    var su := 1.0 - pow(1.0 - clampf(lt2 / 0.18, 0.0, 1.0), 3.0)
                    var fade_ring := 1.0 if t < break_t else maxf(0.0, 1.0 - (t - break_t) / 0.32)
                    sigil.scale = Vector3.ONE * float(dc.get("sigil_scale", 1.0)) * su * lerpf(1.25, 1.0, fade_ring)
                    sigil.visible = fade_ring > 0.03
                    sigil.rotation.y = lt2 * 1.35
            if burst_ring != null and is_instance_valid(burst_ring):
                if t < break_t or t > break_t + 0.42:
                    burst_ring.visible = false
                else:
                    burst_ring.visible = true
                    var bu := clampf((t - break_t) / 0.42, 0.0, 1.0)
                    var ease := 1.0 - pow(1.0 - bu, 2.6)
                    var r_s := lerpf(0.45, 2.35, ease)
                    burst_ring.scale = Vector3(r_s, maxf(0.08, 1.0 - bu), r_s)
        for ch: Dictionary in shatter_chunks:
            var node: Node3D = ch["node"]
            if not is_instance_valid(node):
                continue
            var bt := float(ch["break_t"])
            if t < bt:
                node.visible = false
            else:
                node.visible = true
                var st := t - bt
                var p0: Vector3 = ch["origin"]
                var vel: Vector3 = ch["vel"]
                var p := p0 + vel * st + Vector3(0.0, -5.8 * st * st, 0.0)
                p.y = maxf(0.08, p.y)
                node.position = p
                node.rotation = Vector3(st * 7.0, st * 9.0, st * 5.0)
                node.scale = Vector3.ONE * maxf(0.05, 1.0 - st / 0.65)
        for sf: Dictionary in swirl_flakes:
            var node: Node3D = sf["node"]
            if not is_instance_valid(node):
                continue
            var ang := float(sf["ang"]) + t * float(sf["spd"])
            var r := float(sf["r"])
            var y := fmod(float(sf["y0"]) - t * float(sf["fall"]) + 12.0, 5.2) + 0.25
            node.position = Vector3(cos(ang) * r, y, sin(ang) * r)
            node.rotation = Vector3(t * 4.0, ang, t * 3.0)
        for gr_i in gale_rings.size():
            var gr := gale_rings[gr_i]
            if is_instance_valid(gr):
                gr.rotation.y = t * (3.6 + float(gr_i) * 0.9) * (1.0 if gr_i % 2 == 0 else -1.0)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _add_shatter_burst(ctrl: _IceCrystalFx, center: Vector3, break_t: float, count: int, mat_a: Material, mat_b: Material, spread: float = 4.6) -> void:
    var custom_shard := _load_custom_vfx_mesh(GLB_ICE_DECOY_SHARD)
    var chunk_m: Mesh = custom_shard
    if chunk_m == null:
        var fallback := CylinderMesh.new()
        fallback.top_radius = 0.02
        fallback.bottom_radius = 0.22
        fallback.height = 0.56
        fallback.radial_segments = 4
        chunk_m = fallback
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(center.round()) + str(int(break_t * 100)))) & 0xFFFFFF
    for i in count:
        var ch := MeshInstance3D.new()
        ch.mesh = chunk_m
        ch.material_override = mat_a if i % 2 == 0 else mat_b
        if custom_shard != null:
            _set_inst_tint(ch, Color("#34BEFF") if i % 2 == 0 else Color("#9EEFFF"))
        ch.visible = false
        ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(ch)
        var ang := float(i) * TAU / float(count) + rng.randf_range(-0.22, 0.22)
        var spd := rng.randf_range(spread * 0.52, spread)
        ctrl.shatter_chunks.append({
            "node": ch,
            "origin": center + Vector3(cos(ang) * 0.42, rng.randf_range(0.45, 1.95), sin(ang) * 0.42),
            "vel": Vector3(cos(ang) * spd, rng.randf_range(2.8, 5.6), sin(ang) * spd),
            "break_t": break_t,
        })

static func _build_icicle_lance(length: float, radius: float, crystal_mat: Material, core_mat: Material, is_spear: bool) -> Dictionary:
    var root := Node3D.new()
    var spin := Node3D.new()
    root.add_child(spin)
    var custom_lance := _load_custom_vfx_mesh(GLB_ICE_LANCE)
    if custom_lance != null:
        var lance_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        var mi := MeshInstance3D.new()
        mi.mesh = custom_lance
        var w_s := radius * (3.6 if is_spear else 3.1)
        mi.scale = Vector3(w_s, w_s, length * 1.02)
        mi.material_override = lance_sh
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(mi, Color("#54D2FF"))
        spin.add_child(mi)
        return {"root": root, "spin": spin}
    # Fallback hình trụ nếu chưa có GLB
    var tip := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.008
    tm.bottom_radius = radius
    tm.height = length * 0.72
    tm.radial_segments = 6
    tip.mesh = tm
    tip.material_override = crystal_mat
    tip.rotation.x = -PI * 0.5
    tip.position = Vector3(0.0, 0.0, -length * 0.36)
    tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    spin.add_child(tip)
    var tail := MeshInstance3D.new()
    var tlm := CylinderMesh.new()
    tlm.top_radius = radius * 0.92
    tlm.bottom_radius = 0.015
    tlm.height = length * 0.45
    tlm.radial_segments = 6
    tail.mesh = tlm
    tail.material_override = core_mat
    tail.rotation.x = -PI * 0.5
    tail.position = Vector3(0.0, 0.0, length * 0.22)
    tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    spin.add_child(tail)
    # Vây băng pha lê bên hông để khác hẳn phi tiêu phẳng
    var fin_m := BoxMesh.new()
    fin_m.size = Vector3(radius * (3.2 if is_spear else 1.8), radius * 0.35, length * (0.28 if is_spear else 0.22))
    for k in (2 if is_spear else 1):
        var fin := MeshInstance3D.new()
        fin.mesh = fin_m
        fin.material_override = core_mat
        fin.position = Vector3(0.0, 0.0, -length * 0.02 + float(k) * 0.35)
        fin.rotation.z = float(k) * PI * 0.5
        fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        spin.add_child(fin)
    if is_spear:
        # Cán giáo băng dài + vòng xoáy lạnh quanh thân giáo
        var shaft := MeshInstance3D.new()
        var sm := CylinderMesh.new()
        sm.top_radius = radius * 0.35
        sm.bottom_radius = radius * 0.45
        sm.height = length * 0.95
        sm.radial_segments = 6
        shaft.mesh = sm
        shaft.material_override = crystal_mat
        shaft.rotation.x = PI * 0.5
        shaft.position = Vector3(0.0, 0.0, length * 0.55)
        shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(shaft)
        for r_i in 2:
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(radius * 1.4, radius * 1.95, 16)
            ring.material_override = core_mat
            ring.rotation.x = PI * 0.5
            ring.position = Vector3(0.0, 0.0, -length * 0.12 + float(r_i) * 0.9)
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            spin.add_child(ring)
    return {"root": root, "spin": spin}

static func _spawn_ice_crystal(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _IceCrystalFx.new()
    var mode := str(layer.get("mode", "icicle"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (4.0 if mode in ["ice_ground", "ice_prison", "blizzard"] else 1.65)
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var ice_mat := _make_fx_mat(color, 0.88, false)
    var glow_mat := _make_fx_mat(Color(str(layer.get("color2", "#F0FDFF"))), 0.94, true)
    var deep_mat := _make_fx_mat(Color(str(layer.get("color3", "#2A7CC4"))), 0.82, false)
    var mist_mat := _make_fx_mat(Color("#DDF8FF"), 0.36, true)
    ctrl.fade_mats = [
        {"mat": ice_mat, "alpha": 0.88},
        {"mat": glow_mat, "alpha": 0.94},
        {"mat": deep_mat, "alpha": 0.82},
        {"mat": mist_mat, "alpha": 0.36},
    ]
    var reach := float(layer.get("reach", 10.0))
    var radius := float(layer.get("radius", 4.5))
    var target_d := reach
    if hit_pos.is_finite():
        var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
        if d > 1.0 and d < reach + 2.0:
            target_d = d
    var ice_crys := _get_shared_mat("ice_crys_sh", SH_CRYSTAL, {
        "base_color": Color(0.68, 0.9, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 2.1, "vein_glow": 1.65, "rim_power": 1.7, "height": 4.0,
    })
    if mode == "icicle":
        # Mũi Băng: băng trùy pha lê dài nổi bật 5.1m màu xanh lam đậm tương phản rõ + 3 vòng khí lạnh + vệt sương & mảnh pha lê vỡ
        var built := _build_icicle_lance(5.1, 0.68, ice_crys, glow_mat, false)
        var node: Node3D = built["root"]
        for mi_n in node.find_children("*", "MeshInstance3D", true, false):
            _set_inst_tint(mi_n as GeometryInstance3D, Color("#24AEFF"))
        var tip_halo := _make_billboard_halo(2.45, K_STAR_08, Color("#7CE8FF"), 2.35)
        tip_halo.position = Vector3(0.0, 0.0, -2.2)
        node.add_child(tip_halo)
        ctrl.add_child(node)
        var end_z := maxf(target_d + 3.2, 8.6)
        ctrl.movers.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 1.85, -0.7), "end": Vector3(0.0, 1.75, -end_z), "delay": 0.0, "dur": 0.65, "spin_spd": 8.0})
        # Vệt sương lạnh & 3 vòng khí nén dọc đường bay
        var wake_rib := MeshInstance3D.new()
        var wrm := PlaneMesh.new()
        wrm.size = Vector2(1.95, end_z)
        wake_rib.mesh = wrm
        wake_rib.material_override = _get_shared_mat("icicle_wake_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.25,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.6, "edge_soft": 0.18, "head_fade": 0.14,
        })
        wake_rib.position = Vector3(0.0, 1.65, -end_z * 0.52)
        _set_inst_tint(wake_rib, Color("#30B8FF"))
        ctrl.add_child(wake_rib)
        for r_i in 3:
            var wr := MeshInstance3D.new()
            wr.mesh = _build_ring_mesh(0.65 + float(r_i) * 0.18, 1.02 + float(r_i) * 0.20, 20)
            wr.material_override = ice_crys if r_i % 2 == 0 else glow_mat
            _set_inst_tint(wr, Color("#28B4FF"))
            wr.rotation.x = PI * 0.5
            wr.position = Vector3(0.0, 1.8, -1.5 - float(r_i) * 1.85)
            ctrl.add_child(wr)
            ctrl.spikes.append({"node": wr, "delay": 0.04 + float(r_i) * 0.08, "scale": Vector3.ONE})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.65, "tex": K_STAR_07, "size": 0.38, "shape": "box", "extents": Vector3(0.75, 0.35, end_z * 0.45), "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.0, "vel_max": 2.8, "pos": Vector3(0, 1.5, -end_z * 0.5)}, Color("#8AE8FF")))
        _add_shatter_burst(ctrl, Vector3(0.0, 1.0, -target_d), 0.30, 16, deep_mat, glow_mat, 5.2)
        ctrl.refresh_geoms()
    elif mode == "ice_spear":
        # Giáo Băng: một ngọn giáo băng KHỔNG LỒ dài 6.2 m bay cao rõ trên đầu pháp sư, có vây lớn, 5 vòng khí lạnh & vụn băng nổ
        var built := _build_icicle_lance(6.2, 0.82, ice_crys, glow_mat, true)
        var node: Node3D = built["root"]
        for mi_n in node.find_children("*", "MeshInstance3D", true, false):
            _set_inst_tint(mi_n as GeometryInstance3D, Color("#4AC4FF"))
        var tip_halo := _make_billboard_halo(2.6, K_STAR_08, Color("#C4F6FF"), 2.3)
        tip_halo.position = Vector3(0.0, 0.0, -2.8)
        node.add_child(tip_halo)
        ctrl.add_child(node)
        var end_z := maxf(target_d + 4.4, 9.8)
        ctrl.movers.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 2.25, -0.7), "end": Vector3(0.0, 2.15, -end_z), "delay": 0.0, "dur": 0.72, "spin_spd": 6.5})
        var spear_rib := MeshInstance3D.new()
        var srm := PlaneMesh.new()
        srm.size = Vector2(2.1, end_z)
        spear_rib.mesh = srm
        spear_rib.material_override = _get_shared_mat("icicle_wake_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.1,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.8, "edge_soft": 0.18, "head_fade": 0.14,
        })
        spear_rib.position = Vector3(0.0, 1.95, -end_z * 0.52)
        _set_inst_tint(spear_rib, Color("#60D2FF"))
        ctrl.add_child(spear_rib)
        var wake_mat := _make_fx_mat(Color("#7CE8FF"), 0.52, false)
        ctrl.fade_mats.append({"mat": wake_mat, "alpha": 0.52})
        for r_i in 4:
            var wake := MeshInstance3D.new()
            wake.mesh = _build_ring_mesh(0.88 + float(r_i) * 0.18, 1.02 + float(r_i) * 0.19, 24)
            wake.material_override = wake_mat
            wake.rotation.x = PI * 0.5
            wake.position = Vector3(0.0, 2.1, -1.6 - float(r_i) * 1.95)
            wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(wake)
            ctrl.spikes.append({"node": wake, "delay": 0.05 + float(r_i) * 0.08, "scale": Vector3.ONE})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.72, "tex": K_STAR_07, "size": 0.38, "shape": "box", "extents": Vector3(0.85, 0.45, end_z * 0.45), "direction": Vector3.UP, "spread": 55.0, "vel_min": 1.4, "vel_max": 3.6, "pos": Vector3(0, 1.8, -end_z * 0.5)}, Color("#B8F4FF")))
        _add_shatter_burst(ctrl, Vector3(0.0, 1.0, -target_d), 0.38, 18, deep_mat, glow_mat, 5.8)
        ctrl.refresh_geoms()
    elif mode == "snowflake_bloom":
        # Mũi Băng · Hoa Tuyết: băng trùy lớn bay tới mục tiêu rồi NỞ bông hoa tuyết 6 cánh pha lê KHỔNG LỒ 3.8m + 6 cột gai băng
        var caster := _find_caster(parent, at)
        var launch_local := Vector3(0.0, 1.5, 4.2)
        if caster != null:
            launch_local = ctrl.to_local(caster.global_position + Vector3(0.0, 1.5, 0.0))
        var built := _build_icicle_lance(2.8, 0.38, ice_crys, glow_mat, false)
        var lance: Node3D = built["root"]
        for mi_n in lance.find_children("*", "MeshInstance3D", true, false):
            _set_inst_tint(mi_n as GeometryInstance3D, Color("#7CE4FF"))
        ctrl.add_child(lance)
        ctrl.movers.append({"node": lance, "spin": built["spin"], "start": launch_local, "end": Vector3(0.0, 1.2, 0.0), "delay": 0.0, "dur": 0.24, "spin_spd": 10.0})
        var bloom_r := maxf(radius * 1.28, 3.8)
        var custom_sigil := _load_custom_vfx_mesh(GLB_FROST_SIGIL)
        var custom_shard := _load_custom_vfx_mesh(GLB_FROST_SHARD)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        var flower := Node3D.new()
        if custom_sigil != null:
            var sig_mi := MeshInstance3D.new()
            sig_mi.mesh = custom_sigil
            sig_mi.scale = Vector3(bloom_r, bloom_r * 0.52, bloom_r)
            sig_mi.material_override = crown_sh
            sig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(sig_mi, Color("#40BEFF"))
            flower.add_child(sig_mi)
        else:
            var old_f := _build_snowflake_node(bloom_r, ice_crys, glow_mat)
            flower.add_child(old_f)
        var f_rune := MeshInstance3D.new()
        f_rune.mesh = _make_ground_quad(bloom_r * 2.2)
        f_rune.material_override = _get_shared_mat("snowflake_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 6, "procedural_mix": 0.35,
            "intensity": 1.05, "spin": 0.55, "distort_strength": 0.04, "fill": 0.08,
        })
        f_rune.position = Vector3(0.0, -0.10, 0.0)
        _set_inst_tint(f_rune, Color("#3AB8FF"))
        flower.add_child(f_rune)
        var center_star := _make_billboard_halo(2.4, K_STAR_08, Color("#B8F4FF"), 1.55)
        center_star.position = Vector3(0.0, 0.55, 0.0)
        flower.add_child(center_star)
        flower.position = Vector3(0.0, 0.14, 0.0)
        flower.visible = false
        ctrl.add_child(flower)
        ctrl.bloom_node = flower
        ctrl.bloom_delay = 0.18
        ctrl.bloom_max_s = 1.0
        # 6 cụm tinh thể băng 3D điêu khắc dựng lên ở 6 đầu cánh hoa tuyết
        for i in 6:
            var ang := float(i) * TAU / 6.0
            var sp := MeshInstance3D.new()
            if custom_shard != null:
                sp.mesh = custom_shard
                sp.material_override = crown_sh
                sp.position = Vector3(cos(ang) * bloom_r * 0.74, 0.24, sin(ang) * bloom_r * 0.74)
                sp.rotation = Vector3(sin(ang) * 0.22, -ang, -cos(ang) * 0.22)
                sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sp, Color("#58D2FF") if i % 2 == 0 else Color("#BCEEFF"))
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.22 + float(i) * 0.03, "scale": Vector3(1.55, 1.95, 1.55)})
            else:
                var sp_m := CylinderMesh.new()
                sp_m.top_radius = 0.04
                sp_m.bottom_radius = 0.36
                sp_m.height = 2.45
                sp_m.radial_segments = 5
                sp.mesh = sp_m
                sp.material_override = ice_crys
                _set_inst_tint(sp, Color("#60D8FF") if i % 2 == 0 else Color("#E4FAFF"))
                sp.position = Vector3(cos(ang) * bloom_r * 0.74, 1.15, sin(ang) * bloom_r * 0.74)
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.22 + float(i) * 0.03, "scale": Vector3.ONE})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.85, "tex": K_STAR_07, "size": 0.36, "shape": "ring", "radius": bloom_r * 0.85, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 70.0, "vel_min": 1.6, "vel_max": 4.2, "pos": Vector3(0, 0.4, 0)}, Color("#D8F8FF")))
        ctrl.refresh_geoms()
    elif mode == "ice_ground":
        # Mặt Đất Đóng Băng: trận đồ băng 3D + 12 cụm tinh thể băng điêu khắc + sương lạnh
        var custom_sigil := _load_custom_vfx_mesh(GLB_FROST_SIGIL)
        var custom_shard := _load_custom_vfx_mesh(GLB_FROST_SHARD)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        var frost_q := MeshInstance3D.new()
        frost_q.mesh = _make_ground_quad(radius * 2.25)
        frost_q.material_override = _get_shared_mat("ice_ground_crack_sh", SH_RUNE, {
            "pattern_tex": K_SCORCH_01, "noise_tex": TEX_VORONOI, "procedural_mix": 0.0,
            "intensity": 0.88, "spin": 0.0, "distort_strength": 0.035, "noise_scroll": 0.12, "fill": 0.18,
        })
        frost_q.position = Vector3(0.0, 0.05, 0.0)
        _set_inst_tint(frost_q, Color("#36A8F0"))
        ctrl.add_child(frost_q)
        if custom_sigil != null:
            var sig_mi := MeshInstance3D.new()
            sig_mi.mesh = custom_sigil
            sig_mi.position = Vector3(0.0, 0.07, 0.0)
            sig_mi.scale = Vector3(radius * 0.94, radius * 0.36, radius * 0.94)
            sig_mi.material_override = crown_sh
            sig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(sig_mi, Color("#40BEFF"))
            ctrl.add_child(sig_mi)
        var ring_q := MeshInstance3D.new()
        ring_q.mesh = _make_ground_quad(radius * 2.38)
        ring_q.material_override = _get_shared_mat("ice_ground_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 0.85, "spin": 0.12, "distort_strength": 0.045, "noise_scroll": 0.35,
        })
        ring_q.position = Vector3(0.0, 0.07, 0.0)
        _set_inst_tint(ring_q, Color("#7CE4FF"))
        ctrl.add_child(ring_q)
        for i in 12:
            var ang := float(i) * 2.39996
            var r := radius * (0.26 + 0.66 * sqrt(float(i) / 12.0))
            var sp := MeshInstance3D.new()
            var h_s := 0.85 + float(i % 4) * 0.28
            if custom_shard != null:
                sp.mesh = custom_shard
                sp.material_override = crown_sh
                sp.position = Vector3(cos(ang) * r, 0.16, sin(ang) * r)
                sp.rotation = Vector3(sin(float(i)) * 0.22, ang, cos(float(i)) * 0.22)
                sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sp, Color("#60D2FF") if i % 2 == 0 else color)
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.04 + float(i) * 0.02, "scale": Vector3(0.95 + float(i % 3) * 0.22, h_s, 0.95 + float(i % 3) * 0.22)})
            else:
                var tiny_sp := CylinderMesh.new()
                tiny_sp.top_radius = 0.015
                tiny_sp.bottom_radius = 0.17
                tiny_sp.height = 0.92
                tiny_sp.radial_segments = 5
                sp.mesh = tiny_sp
                sp.material_override = ice_crys
                sp.position = Vector3(cos(ang) * r, 0.36 * h_s, sin(ang) * r)
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.04 + float(i) * 0.018, "scale": Vector3(0.85, h_s, 0.85)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 22, "lifetime": 1.15, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.34,
            "size": 0.95, "shape": "ring", "radius": radius * 0.88, "inner_radius": radius * 0.15,
            "direction": Vector3.UP, "spread": 32.0, "vel_min": 0.45, "vel_max": 1.35,
            "gravity": Vector3(0, 0.2, 0), "pos": Vector3(0, 0.22, 0),
        }, Color("#B8EEFF")))
        ctrl.refresh_geoms()
    elif mode == "ice_prison":
        # Ngục Băng Vĩnh Cửu: lồng pha lê băng 3D điêu khắc trồi lên nhốt TỪNG QUÁI rồi vỡ vụn
        var targets: Array[Vector3] = []
        if parent.is_inside_tree():
            for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
                if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                    var d := (e as Node3D).global_position.distance_to(at)
                    if d <= radius + 4.0:
                        targets.append(ctrl.to_local((e as Node3D).global_position))
        if targets.size() < 4:
            var fallbacks := [Vector3(0.0, 0.0, -3.5), Vector3(3.4, 0.0, -2.2), Vector3(-3.4, 0.0, -2.2), Vector3(2.4, 0.0, 2.8), Vector3(-2.6, 0.0, 2.6)]
            for fp: Vector3 in fallbacks:
                if targets.size() >= 5:
                    break
                var too_close := false
                for ex: Vector3 in targets:
                    if ex.distance_to(fp) < 2.1:
                        too_close = true
                        break
                if not too_close:
                    targets.append(fp)
        var custom_cage := _load_custom_vfx_mesh(GLB_ICE_CAGE)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        var break_at := float(layer.get("break_t", 1.28))
        for ti in targets.size():
            var tpos: Vector3 = targets[ti]
            tpos.y = 0.0
            var cage := Node3D.new()
            cage.position = tpos
            ctrl.add_child(cage)
            if custom_cage != null:
                var cg_mi := MeshInstance3D.new()
                cg_mi.mesh = custom_cage
                cg_mi.scale = Vector3(1.38, 1.42, 1.38)
                cg_mi.rotation.y = float(ti) * 0.85
                cg_mi.material_override = crown_sh
                cg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(cg_mi, Color("#4AC4FF") if ti % 2 == 0 else color)
                cage.add_child(cg_mi)
            else:
                var tomb_m := CylinderMesh.new()
                tomb_m.top_radius = 0.72
                tomb_m.bottom_radius = 1.05
                tomb_m.height = 2.65
                tomb_m.radial_segments = 6
                var tomb := MeshInstance3D.new()
                tomb.mesh = tomb_m
                tomb.material_override = ice_mat
                tomb.position = Vector3(0.0, 1.32, 0.0)
                cage.add_child(tomb)
            var b_t := break_at + float(ti % 3) * 0.12
            ctrl.prisons.append({"cage": cage, "delay": float(ti) * 0.06, "break_t": b_t})
            _add_shatter_burst(ctrl, tpos, b_t, 12, ice_mat, glow_mat, 5.5)
        ctrl.refresh_geoms()
    elif mode == "ice_cage":
        # Lồng Băng: lồng pha lê băng vòm 3D điêu khắc + ấn sàn + bông tuyết 3D trên đỉnh
        var custom_cage := _load_custom_vfx_mesh(GLB_ICE_CAGE)
        var custom_sigil := _load_custom_vfx_mesh(GLB_FROST_SIGIL)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        var r := maxf(float(layer.get("radius", 2.35)), 2.35)
        var floor_q := MeshInstance3D.new()
        floor_q.mesh = _make_ground_quad(r * 2.4)
        floor_q.material_override = _get_shared_mat("ice_cage_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 6, "procedural_mix": 0.3,
            "intensity": 1.15, "spin": 0.45, "distort_strength": 0.04, "fill": 0.10,
        })
        floor_q.position = Vector3(0.0, 0.08, 0.0)
        _set_inst_tint(floor_q, Color("#40BEFF"))
        ctrl.add_child(floor_q)
        if custom_cage != null:
            var cg_mi := MeshInstance3D.new()
            cg_mi.mesh = custom_cage
            cg_mi.material_override = crown_sh
            cg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(cg_mi, Color("#4AC4FF"))
            ctrl.add_child(cg_mi)
            ctrl.spikes.append({"node": cg_mi, "delay": 0.02, "scale": Vector3(r * 1.02, 1.85, r * 1.02)})
        else:
            var bar_m := CylinderMesh.new()
            bar_m.top_radius = 0.10
            bar_m.bottom_radius = 0.36
            bar_m.height = 4.25
            bar_m.radial_segments = 5
            for i in 8:
                var ang := float(i) * TAU / 8.0
                var bar := MeshInstance3D.new()
                bar.mesh = bar_m
                bar.material_override = ice_crys
                bar.position = Vector3(cos(ang) * r, 2.05, sin(ang) * r)
                ctrl.add_child(bar)
                ctrl.spikes.append({"node": bar, "delay": float(i) * 0.02, "scale": Vector3.ONE})
        var cap := Node3D.new()
        if custom_sigil != null:
            var cs_mi := MeshInstance3D.new()
            cs_mi.mesh = custom_sigil
            cs_mi.scale = Vector3(r * 0.72, r * 0.35, r * 0.72)
            cs_mi.material_override = crown_sh
            cs_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(cs_mi, Color("#7CE8FF"))
            cap.add_child(cs_mi)
        else:
            cap.add_child(_build_snowflake_node(r * 1.15, ice_crys, glow_mat))
        cap.position = Vector3(0.0, 3.65, 0.0)
        ctrl.add_child(cap)
        ctrl.bloom_node = cap
        ctrl.bloom_delay = 0.12
        ctrl.bloom_max_s = 1.0
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.3, "shape": "ring", "radius": r, "inner_radius": r * 0.65, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.8, "vel_max": 2.2, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.4, 0)}, Color("#D8F8FF")))
        ctrl.refresh_geoms()
    elif mode == "ice_crescents":
        # Ba Lưỡi Trăng Băng: 3 lưỡi liềm băng pha lê 3D vát cạnh sắc nét + vệt khí băng
        var custom_cres := _load_custom_vfx_mesh(GLB_ICE_CRESCENT)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.55, "vein_glow": 0.65, "rim_power": 2.0, "rim_glow": 0.85,
            "shimmer_speed": 5.0, "tex_scale": 1.6, "base_alpha": 0.96, "tint_mix": 0.25,
        })
        var cres_m := _build_crescent_mesh(3.45, 1.75, 158.0, 28)
        var cres_mat := _get_shared_mat("ice_cres_sh", SH_SLASH, {
            "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.45, "core_boost": 0.75,
            "scroll_speed": 3.2, "distort_strength": 0.08, "sweep": 0.16,
        })
        var angles := [-32.0, 0.0, 32.0]
        for i in 3:
            var rad := deg_to_rad(angles[i])
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var holder := Node3D.new()
            if custom_cres != null:
                var cm_mi := MeshInstance3D.new()
                cm_mi.mesh = custom_cres
                cm_mi.scale = Vector3(2.95, 2.25, 2.95)
                cm_mi.material_override = crown_sh
                cm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(cm_mi, Color("#3AC0FF") if i != 1 else Color("#94EEFF"))
                holder.add_child(cm_mi)
            var blade := MeshInstance3D.new()
            blade.mesh = cres_m
            blade.material_override = cres_mat
            blade.position = Vector3(0.0, -0.05, 0.0)
            _set_inst_tint(blade, Color("#30B8FF") if i != 1 else Color("#8AE8FF"))
            holder.add_child(blade)
            holder.rotation.y = -rad
            holder.rotation.z = deg_to_rad(-10.0 + float(i) * 10.0)
            ctrl.add_child(holder)
            var p0 := Vector3(0.0, 1.75, -0.7)
            var p1 := p0 + dir * maxf(reach, 8.6)
            ctrl.movers.append({"node": holder, "start": p0, "end": p1, "delay": float(i) * 0.08, "dur": 0.65})
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.6, "tex": K_STAR_07, "size": 0.34, "shape": "box", "extents": Vector3(2.2, 0.4, 3.0), "direction": Vector3(0, 0.3, -1), "spread": 45.0, "vel_min": 3.0, "vel_max": 7.0, "pos": Vector3(0, 1.5, -3.2)}, Color("#D4F8FF")))
        ctrl.refresh_geoms()
    elif mode == "blizzard":
        # Bão Tuyết 12m: dải gió xoáy băng shader painterly + vòng tuyết mặt đất + tuyết xoáy + cụm tinh thể băng 3D
        var gale_mat := _get_shared_mat("blizzard_gale_sh", SH_SLASH, {
            "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.35,
            "core_boost": 0.65, "scroll_speed": 3.5, "distort_strength": 0.12, "sweep": 0.0,
        })
        var floor_q := MeshInstance3D.new()
        floor_q.mesh = _make_ground_quad(radius * 2.2)
        floor_q.material_override = _get_shared_mat("blizzard_floor_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.1, "spin": 1.4, "distort_strength": 0.07, "noise_scroll": 0.65, "fill": 0.14,
        })
        floor_q.position = Vector3(0.0, 0.06, 0.0)
        _set_inst_tint(floor_q, color)
        ctrl.add_child(floor_q)
        for g in 5:
            var gr := MeshInstance3D.new()
            gr.mesh = _build_crescent_mesh(radius * (0.48 + float(g) * 0.13), radius * (0.30 + float(g) * 0.12), 230.0, 28)
            gr.material_override = gale_mat
            gr.position = Vector3(0.0, 0.45 + float(g) * 0.9, 0.0)
            _set_inst_tint(gr, Color("#E4FAFF") if g % 2 == 0 else color)
            ctrl.add_child(gr)
            ctrl.gale_rings.append(gr)
        ctrl.add_child(_make_cpu_particles({
            "amount": 36, "lifetime": 1.2, "one_shot": false, "tex": K_STAR_07, "size": 0.34,
            "shape": "ring", "radius": radius * 0.95, "inner_radius": radius * 0.15, "ring_height": 3.8,
            "direction": Vector3(0, -1, 0), "spread": 35.0, "vel_min": 0.8, "vel_max": 2.2,
            "tangential": 4.8, "gravity": Vector3(0, -1.2, 0), "pos": Vector3(0, 2.8, 0),
        }, Color("#EEFCFF")))
        var custom_shard := _load_custom_vfx_mesh(GLB_FROST_SHARD)
        var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
            "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
        })
        for k in 10:
            var ang := float(k) * TAU / 10.0
            var sp := MeshInstance3D.new()
            if custom_shard != null:
                sp.mesh = custom_shard
                sp.material_override = crown_sh
                sp.position = Vector3(cos(ang) * radius * 0.62, 0.24, sin(ang) * radius * 0.62)
                sp.rotation = Vector3(sin(ang) * 0.2, -ang, cos(ang) * 0.2)
                sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sp, Color("#60D2FF") if k % 2 == 0 else color)
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.95 + float(k) * 0.04, "scale": Vector3(1.45, 1.85, 1.45)})
            else:
                var sp_m := CylinderMesh.new()
                sp_m.top_radius = 0.03
                sp_m.bottom_radius = 0.28
                sp_m.height = 1.9
                sp_m.radial_segments = 5
                sp.mesh = sp_m
                sp.material_override = ice_crys
                sp.position = Vector3(cos(ang) * radius * 0.62, 0.9, sin(ang) * radius * 0.62)
                ctrl.add_child(sp)
                ctrl.spikes.append({"node": sp, "delay": 0.95 + float(k) * 0.04, "scale": Vector3.ONE})
        ctrl.refresh_geoms()
    elif mode == "frost_ring":
        # Vòng Băng: ấn ký bông tuyết 3D xoay + vương miện gai băng 360° điêu khắc + cụm tinh thể băng + tuyết & sương lạnh
        var ring_node := Node3D.new()
        ring_node.position = Vector3(0.0, 0.08, 0.0)
        ctrl.add_child(ring_node)
        var r_mesh := MeshInstance3D.new()
        r_mesh.mesh = _make_ground_quad(radius * 2.25)
        r_mesh.material_override = _get_shared_mat("frost_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 0.78, "spin": 0.35, "distort_strength": 0.055, "noise_scroll": 0.75,
        })
        _set_inst_tint(r_mesh, Color("#40B8FF"))
        ring_node.add_child(r_mesh)

        var custom_sigil := _load_custom_vfx_mesh(GLB_FROST_SIGIL)
        var custom_crown := _load_custom_vfx_mesh(GLB_FROST_CROWN)
        var custom_shard := _load_custom_vfx_mesh(GLB_FROST_SHARD)

        if custom_sigil != null:
            var sigil_sh := _get_shared_mat("custom_frost_sigil_sh", SH_FROST_CRYSTAL_VFX, {
                "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
                "glow": 0.68, "vein_glow": 0.55, "rim_power": 2.0, "rim_glow": 0.62,
                "shimmer_speed": 4.8, "tex_scale": 1.6, "base_alpha": 0.94, "tint_mix": 0.35,
            })
            var sigil_mi := MeshInstance3D.new()
            sigil_mi.mesh = custom_sigil
            sigil_mi.position = Vector3(0.0, 0.03, 0.0)
            sigil_mi.scale = Vector3(radius * 0.95, radius * 0.45, radius * 0.95)
            sigil_mi.material_override = sigil_sh
            sigil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(sigil_mi, Color("#36B4FF"))
            ring_node.add_child(sigil_mi)

        ctrl.bloom_node = ring_node
        ctrl.bloom_delay = 0.02
        ctrl.bloom_max_s = 1.0

        if custom_crown != null:
            var crown_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
                "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
                "glow": 0.42, "vein_glow": 0.52, "rim_power": 2.2, "rim_glow": 0.62,
                "shimmer_speed": 4.0, "tex_scale": 1.45, "base_alpha": 0.94, "tint_mix": 0.25,
            })
            var crown_mi := MeshInstance3D.new()
            crown_mi.mesh = custom_crown
            crown_mi.position = Vector3(0.0, 0.02, 0.0)
            crown_mi.material_override = crown_sh
            crown_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(crown_mi, color.lightened(0.08))
            ctrl.add_child(crown_mi)
            ctrl.spikes.append({
                "node": crown_mi, "delay": 0.04,
                "scale": Vector3(radius, radius * 0.92, radius),
            })
            if custom_shard != null:
                for i in 6:
                    var ang := float(i) * TAU / 6.0 + PI / 6.0
                    var sh_mi := MeshInstance3D.new()
                    sh_mi.mesh = custom_shard
                    sh_mi.material_override = crown_sh
                    sh_mi.position = Vector3(cos(ang) * radius * 0.56, 0.24, sin(ang) * radius * 0.56)
                    sh_mi.rotation = Vector3(sin(ang) * 0.16, -ang, -cos(ang) * 0.16)
                    sh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    _set_inst_tint(sh_mi, Color("#E4FAFF") if i % 2 == 0 else color)
                    ctrl.add_child(sh_mi)
                    var sc := 0.92 + float(i % 2) * 0.24
                    ctrl.spikes.append({
                        "node": sh_mi, "delay": 0.08 + float(i) * 0.025,
                        "scale": Vector3(sc, sc * 1.15, sc),
                    })
        else:
            var tooth_m := CylinderMesh.new()
            tooth_m.top_radius = 0.02
            tooth_m.bottom_radius = 0.26
            tooth_m.height = 1.65
            tooth_m.radial_segments = 5
            for i in 14:
                var ang := float(i) * TAU / 14.0
                var tooth := MeshInstance3D.new()
                tooth.mesh = tooth_m
                tooth.material_override = ice_crys
                tooth.position = Vector3(cos(ang) * radius * 0.88, 0.72, sin(ang) * radius * 0.88)
                tooth.rotation.y = -ang
                tooth.rotation.z = deg_to_rad(-22.0)
                _set_inst_tint(tooth, color if i % 2 == 0 else Color("#E4FAFF"))
                ctrl.add_child(tooth)
                ctrl.spikes.append({"node": tooth, "delay": 0.06 + float(i % 4) * 0.02, "scale": Vector3.ONE})

        ctrl.add_child(_make_cpu_particles({
            "amount": 28, "lifetime": 0.85, "tex": K_STAR_07, "size": 0.30,
            "shape": "ring", "radius": radius * 0.92, "inner_radius": radius * 0.42,
            "direction": Vector3.UP, "spread": 65.0, "vel_min": 1.6, "vel_max": 4.2, "pos": Vector3(0, 0.35, 0),
        }, Color("#E4FAFF")))
        ctrl.add_child(_make_cpu_particles({
            "amount": 16, "lifetime": 0.95, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.34,
            "size": 1.05, "shape": "ring", "radius": radius * 0.82, "inner_radius": radius * 0.22,
            "direction": Vector3.UP, "spread": 35.0, "vel_min": 0.5, "vel_max": 1.5,
            "gravity": Vector3(0, 0.15, 0), "pos": Vector3(0, 0.22, 0),
        }, Color("#DDF8FF")))
        ctrl.refresh_geoms()
    elif mode == "ice_trail" or mode == "triple_statue_shatter":
        # Tượng Băng Thế Thân & Tượng Băng · Ba Bản Sao:
        # Tượng pháp sư băng pha lê điêu khắc 3D (Blender) + vệt băng pha lê 3D + ấn tuyết xoay + nổ vỡ mảnh băng.
        var length := float(layer.get("length", 8.0))
        var statue_mesh := _load_custom_vfx_mesh(GLB_ICE_DECOY_STATUE)
        var trail_mesh := _load_custom_vfx_mesh(GLB_ICE_DECOY_TRAIL)
        var sigil_mesh := _load_custom_vfx_mesh(GLB_FROST_SIGIL)
        var statue_sh := _get_shared_mat("ice_decoy_statue_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.24, "vein_glow": 0.50, "rim_power": 2.2, "rim_glow": 0.50,
            "shimmer_speed": 4.2, "tex_scale": 1.65, "base_alpha": 0.96, "tint_mix": 0.18,
        })
        var trail_sh := _get_shared_mat("ice_decoy_trail_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.18, "vein_glow": 0.40, "rim_power": 2.4, "rim_glow": 0.42,
            "shimmer_speed": 3.5, "tex_scale": 1.35, "base_alpha": 0.88, "tint_mix": 0.22,
        })
        var ring_sh := _get_shared_mat("ice_decoy_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.15, "spin": 1.2, "distort_strength": 0.04, "noise_scroll": 0.5, "fill": 0.10,
        })

        # 1. Vệt băng pha lê 3D hữu cơ mọc đúng dọc đường dịch chuyển (-Z, 0..-length).
        if trail_mesh != null:
            var trail_mi := MeshInstance3D.new()
            trail_mi.mesh = trail_mesh
            trail_mi.material_override = trail_sh
            trail_mi.position = Vector3(0.0, 0.03, 0.0)
            trail_mi.scale = Vector3(1.12, 1.0, length / 8.0)
            trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(trail_mi, Color("#1E8CE0"))
            ctrl.add_child(trail_mi)
            ctrl.spikes.append({"node": trail_mi, "delay": 0.02, "scale": trail_mi.scale})

        # 2. Một tượng (2_04) hoặc ba tượng xếp nối tiếp dọc vệt băng (2_12) với đế ấn tuyết, rung nứt và vỡ mảnh 3D.
        var spots: Array = []
        if mode == "triple_statue_shatter":
            spots = [
                {"z": 0.0, "x": 0.0, "delay": 0.00, "break_t": 0.78, "yaw": deg_to_rad(-12.0), "scale": 1.08, "tint": Color("#26AEF5")},
                {"z": -2.7, "x": 0.26, "delay": 0.12, "break_t": 1.04, "yaw": deg_to_rad(10.0), "scale": 1.14, "tint": Color("#3EC8FF")},
                {"z": -5.4, "x": -0.22, "delay": 0.24, "break_t": 1.30, "yaw": deg_to_rad(-8.0), "scale": 1.22, "tint": Color("#64DCFF")},
            ]
        else:
            spots = [
                {"z": 0.0, "x": 0.0, "delay": 0.00, "break_t": float(layer.get("break_t", 1.08)), "yaw": 0.0, "scale": 1.32, "tint": Color("#32C2FF")},
            ]

        for sp_data: Dictionary in spots:
            var pos := Vector3(float(sp_data["x"]), 0.02, float(sp_data["z"]))
            var delay_t := float(sp_data["delay"])
            var break_t := float(sp_data["break_t"])
            var st_scale := float(sp_data["scale"])
            var st_tint: Color = sp_data["tint"]

            var statue_node := Node3D.new()
            statue_node.position = pos
            statue_node.rotation.y = float(sp_data["yaw"])
            if statue_mesh != null:
                var smi := MeshInstance3D.new()
                smi.mesh = statue_mesh
                smi.material_override = statue_sh
                smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(smi, st_tint)
                statue_node.add_child(smi)
            else:
                statue_node.add_child(_build_snowflake_node(1.2, ice_mat, glow_mat))
            ctrl.add_child(statue_node)

            # Ấn băng lục giác xoay nhẹ dưới chân tượng
            var sigil_node: Node3D = null
            if sigil_mesh != null:
                var sgm := MeshInstance3D.new()
                sgm.mesh = sigil_mesh
                sgm.material_override = trail_sh
                sgm.position = pos + Vector3(0.0, 0.06, 0.0)
                sgm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sgm, Color("#4ACDFD"))
                ctrl.add_child(sgm)
                sigil_node = sgm
            else:
                var ped := _build_snowflake_node(1.25, ice_mat, glow_mat)
                ped.position = pos + Vector3(0.0, 0.06, 0.0)
                ctrl.add_child(ped)
                sigil_node = ped

            # Vòng sóng xung kích lạnh bùng tỏa đúng nhịp tượng vỡ
            var ring_mi := MeshInstance3D.new()
            ring_mi.mesh = _make_ground_quad(2.8)
            ring_mi.material_override = ring_sh
            ring_mi.position = pos + Vector3(0.0, 0.14, 0.0)
            ring_mi.visible = false
            ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(ring_mi, Color("#56DEFF"))
            ctrl.add_child(ring_mi)

            ctrl.decoys.append({
                "statue": statue_node,
                "sigil": sigil_node,
                "sigil_scale": 1.28 * st_scale,
                "burst_ring": ring_mi,
                "pos": pos,
                "delay": delay_t,
                "break_t": break_t,
                "scale": st_scale,
            })
            _add_shatter_burst(ctrl, pos + Vector3(0.0, 0.18, 0.0), break_t, 20 if mode == "ice_trail" else 14, statue_sh, trail_sh, 5.6)

        # 3. Hạt tinh thể băng & sương lạnh nhẹ (không lóa trắng) dọc vệt dịch chuyển
        ctrl.add_child(_make_cpu_particles({
            "amount": 24, "lifetime": 0.95, "tex": K_STAR_07, "size": 0.25,
            "shape": "box", "extents": Vector3(0.85, 0.35, length * 0.45),
            "direction": Vector3.UP, "spread": 55.0, "vel_min": 0.8, "vel_max": 2.4,
            "pos": Vector3(0.0, 0.65, -length * 0.45),
        }, Color("#86E8FF")))
        ctrl.add_child(_make_cpu_particles({
            "amount": 14, "lifetime": 1.05, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.24,
            "size": 0.92, "shape": "box", "extents": Vector3(0.75, 0.2, length * 0.42),
            "direction": Vector3.UP, "spread": 32.0, "vel_min": 0.35, "vel_max": 1.1,
            "gravity": Vector3(0.0, 0.1, 0.0), "pos": Vector3(0.0, 0.22, -length * 0.45),
        }, Color("#78D4F6")))
        ctrl.refresh_geoms()
    return ctrl

# 6. NGÔI SAO 5 CÁNH / CHÒM SAO 7 NGÔI / CỔNG SAO / ĐÔI CỔNG BẮN TIA / TIA AETHER (spirit:star_fx)
class _StarFx extends SkillFxNode:
    var mode := "spiral_stars"
    var spirals: Array[Dictionary] = []
    var const_stars: Array[Dictionary] = []
    var const_lines: Array[Node3D] = []
    var portals: Array[Node3D] = []
    var twin_beams: Array[Node3D] = []
    var beam_core: Node3D = null
    var beam_helix: Node3D = null
    var beam_lens: Node3D = null
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        for sp: Dictionary in spirals:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var local_t := t - float(sp["delay"])
            var dur := float(sp["dur"])
            if local_t < 0.0 or local_t > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(local_t / maxf(dur, 0.05), 0.0, 1.0)
            var z := lerpf(-0.6, -float(sp["dist"]), u)
            var ang := float(sp["phase"]) + u * float(sp["turns"]) * TAU
            var r := float(sp["helix_r"]) * sin(u * PI)
            node.position = Vector3(cos(ang) * r, 2.05 + sin(ang) * r * 0.52, z)
            node.rotation.z = local_t * 6.5
            node.rotation.y = 0.0
        for cs: Dictionary in const_stars:
            var star: Node3D = cs["star"]
            var blast: Node3D = cs["blast"]
            var appear_t := float(cs["appear_t"])
            var boom_t := float(cs["boom_t"])
            if is_instance_valid(star):
                if t < appear_t:
                    star.visible = false
                elif t < boom_t:
                    star.visible = true
                    var pop := 1.0 - pow(1.0 - clampf((t - appear_t) / 0.14, 0.0, 1.0), 3.0)
                    var pulse := 0.92 + 0.18 * sin(t * 16.0 + float(cs["idx"]))
                    star.scale = Vector3.ONE * pop * pulse
                    star.rotation.z = t * 2.8
                else:
                    star.visible = false
            if is_instance_valid(blast):
                var bt := t - boom_t
                if bt < 0.0 or bt > 0.45:
                    blast.visible = false
                else:
                    blast.visible = true
                    var bu := 1.0 - pow(1.0 - clampf(bt / 0.28, 0.0, 1.0), 3.0)
                    blast.scale = Vector3.ONE * lerpf(0.25, 2.25, bu)
                    blast.rotation.z = bt * 6.0
        for p_i in portals.size():
            var p := portals[p_i]
            if is_instance_valid(p):
                var pu := 1.0 - pow(1.0 - clampf((t - float(p_i) * 0.08) / 0.22, 0.0, 1.0), 3.0)
                p.scale = Vector3.ONE * maxf(0.05, pu)
                var disc := p.get_node_or_null("Disc") as Node3D
                if disc != null:
                    disc.rotation.z = t * (3.8 if p_i == 0 else -3.8)
        for bi in twin_beams.size():
            var tb := twin_beams[bi]
            if is_instance_valid(tb):
                tb.visible = t >= 0.14
                var pulse := 0.72 + 0.42 * sin(t * 24.0 + float(bi) * 1.9)
                tb.scale = Vector3(pulse, pulse, 1.0)
                tb.rotation.z = t * (5.0 if bi % 2 == 0 else -5.0)
        if beam_lens != null and is_instance_valid(beam_lens):
            beam_lens.rotation.z = t * 5.2
            var lu := 1.0 - pow(1.0 - clampf(t / 0.14, 0.0, 1.0), 3.0)
            beam_lens.scale = Vector3.ONE * lu
        if beam_core != null and is_instance_valid(beam_core):
            var show_b := t >= 0.08
            beam_core.visible = show_b
            if show_b:
                var bu := clampf((t - 0.08) / 0.12, 0.0, 1.0)
                var w := (0.85 + 0.20 * sin(t * 32.0)) * bu
                beam_core.scale = Vector3(w, w, bu)
        if beam_helix != null and is_instance_valid(beam_helix):
            beam_helix.visible = t >= 0.10
            beam_helix.rotation.z = t * 9.0
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_star_portal_arch(radius: float, frame_mat: Material, core_mat: Material, star_mat: Material) -> Node3D:
    var gate := Node3D.new()
    var custom_sigil := _load_custom_vfx_mesh(GLB_AETHER_SIGIL)
    if custom_sigil != null:
        var sig_sh := _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
            "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.26, "scroll_beam": false,
        })
        var arch := MeshInstance3D.new()
        arch.mesh = custom_sigil
        arch.scale = Vector3.ONE * (radius * 1.12)
        arch.material_override = sig_sh
        arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(arch, Color("#B474FF"))
        gate.add_child(arch)
        var disc := MeshInstance3D.new()
        disc.name = "Disc"
        disc.mesh = _build_ring_mesh(0.06, radius * 0.84, 24)
        disc.material_override = core_mat
        disc.rotation.x = PI * 0.5
        disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        gate.add_child(disc)
        return gate
    # Fallback cũ nếu chưa có GLB
    var arch := MeshInstance3D.new()
    arch.mesh = _build_ring_mesh(radius * 0.80, radius * 1.06, 36)
    arch.material_override = frame_mat
    arch.rotation.x = PI * 0.5
    arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gate.add_child(arch)
    var disc := MeshInstance3D.new()
    disc.name = "Disc"
    disc.mesh = _build_ring_mesh(0.08, radius * 0.82, 24)
    disc.material_override = core_mat
    disc.rotation.x = PI * 0.5
    disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gate.add_child(disc)
    var sm := _build_star5_mesh(0.36, 0.15, 0.10)
    for k in 6:
        var ang := float(k) * TAU / 6.0 + PI * 0.5
        var st := MeshInstance3D.new()
        st.mesh = sm
        st.material_override = star_mat
        st.position = Vector3(cos(ang) * radius * 0.96, sin(ang) * radius * 0.96, 0.0)
        st.scale = Vector3.ONE * (1.35 if k == 0 else 0.78)
        st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        gate.add_child(st)
    return gate

static func _spawn_star_fx(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _StarFx.new()
    var mode := str(layer.get("mode", "spiral_stars"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (1.85 if mode in ["portal_pair", "twin_portal_beam", "constellation_7"] else 1.25)
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.76))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var gold_mat := _make_fx_mat(Color(str(layer.get("color2", "#FFF4A8"))), 0.98, true)
    var main_mat := _make_fx_mat(color, 0.92, true)
    var deep_mat := _make_fx_mat(Color(str(layer.get("color3", "#6A4FD9"))), 0.80, true)
    var portal_fill := _make_fx_mat(Color(str(layer.get("color3", "#4B2EB8"))), 0.42, true)
    ctrl.fade_mats = [
        {"mat": gold_mat, "alpha": 0.98},
        {"mat": main_mat, "alpha": 0.92},
        {"mat": deep_mat, "alpha": 0.80},
        {"mat": portal_fill, "alpha": 0.42},
    ]
    var reach := float(layer.get("reach", 10.0))
    if mode == "spiral_stars":
        # Đạn Sao: 3 tinh thể sao 5 cánh 3D điêu khắc vát cạnh bay xoắn ốc rực rỡ
        var custom_star := _load_custom_vfx_mesh(GLB_STAR_CRYSTAL)
        var star_sh := _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
            "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.24, "scroll_beam": false,
        })
        var star_m: Mesh = custom_star if custom_star != null else _build_star5_mesh(1.38, 0.58, 0.30)
        var tail_m := CylinderMesh.new()
        tail_m.top_radius = 0.36
        tail_m.bottom_radius = 0.03
        tail_m.height = 2.8
        tail_m.radial_segments = 8
        for i in 3:
            var holder := Node3D.new()
            ctrl.add_child(holder)
            var st := MeshInstance3D.new()
            st.mesh = star_m
            st.material_override = star_sh
            st.scale = Vector3.ONE * 1.25 if custom_star != null else Vector3.ONE
            st.rotation.x = -0.68
            st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(st, Color("#FFD848") if i != 2 else Color("#BA7CFF"))
            holder.add_child(st)
            var s_halo := _make_billboard_halo(2.4, K_STAR_08, Color("#FFE070") if i != 2 else Color("#B880FF"), 1.65)
            holder.add_child(s_halo)
            var tl := MeshInstance3D.new()
            tl.mesh = tail_m
            tl.material_override = deep_mat
            tl.rotation.x = PI * 0.5
            tl.position = Vector3(0.0, 0.0, 1.55)
            tl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(tl)
            ctrl.spirals.append({
                "node": holder,
                "delay": float(i) * 0.09,
                "dur": 0.92,
                "dist": reach,
                "phase": float(i) * TAU / 3.0,
                "turns": 1.85,
                "helix_r": 2.05,
            })
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.7, "tex": K_STAR_07, "size": 0.36, "shape": "box", "extents": Vector3(1.6, 0.6, reach * 0.4), "direction": Vector3(0, 0.3, -1), "spread": 45.0, "vel_min": 2.5, "vel_max": 6.5, "pos": Vector3(0, 1.8, -reach * 0.42)}, Color("#FFE688")))
        ctrl.refresh_geoms()
    elif mode == "constellation_7":
        # Đạn Sao · Bảy Ngôi: 7 tinh thể sao 5 cánh 3D xếp chòm Bắc Đẩu có đường nối sáng
        var custom_star := _load_custom_vfx_mesh(GLB_STAR_CRYSTAL)
        var star_sh := _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
            "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.24, "scroll_beam": false,
        })
        var pts: Array[Vector3] = [
            Vector3(-3.6, 2.75, -1.6),
            Vector3(-2.1, 3.15, -2.5),
            Vector3(-0.6, 2.95, -3.3),
            Vector3(0.9, 2.75, -4.1),
            Vector3(2.8, 3.15, -4.4),
            Vector3(3.3, 2.65, -6.0),
            Vector3(1.2, 2.55, -5.8),
        ]
        var star_m: Mesh = custom_star if custom_star != null else _build_star5_mesh(0.78, 0.32, 0.20)
        var blast_m: Mesh = custom_star if custom_star != null else _build_star5_mesh(0.95, 0.24, 0.14)
        for i in pts.size():
            var st := MeshInstance3D.new()
            st.mesh = star_m
            st.material_override = star_sh if custom_star != null else (gold_mat if i % 2 == 0 else main_mat)
            if custom_star != null:
                _set_inst_tint(st, Color("#FFD848") if i % 2 == 0 else Color("#BA7CFF"))
            st.position = pts[i]
            st.rotation.x = -0.65
            st.visible = false
            st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(st)
            var blast := MeshInstance3D.new()
            blast.mesh = blast_m
            blast.material_override = star_sh if custom_star != null else gold_mat
            if custom_star != null:
                _set_inst_tint(blast, Color("#FFE470"))
            blast.position = pts[i]
            blast.rotation.x = -0.65
            blast.visible = false
            blast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(blast)
            ctrl.const_stars.append({"star": st, "blast": blast, "appear_t": float(i) * 0.03, "boom_t": 0.52 + float(i) * 0.14, "idx": i})
            if i < pts.size() - 1:
                var seg := _add_vine_segment(ctrl, pts[i], pts[i + 1], 0.11, gold_mat)
                ctrl.const_lines.append(seg)
        # Nối khép kín gáo chòm sao
        ctrl.const_lines.append(_add_vine_segment(ctrl, pts[6], pts[3], 0.10, main_mat))
    elif mode == "portal_pair" or mode == "twin_portal_beam":
        # Cổng Sao / Đôi Cổng: 2 cổng thiên văn 3D + chùm tia xoắn Aether nối giữa 2 cổng
        var dist := float(layer.get("dist", 7.4))
        var pr := 1.45 if mode == "twin_portal_beam" else 1.25
        var gate_a := _build_star_portal_arch(pr, main_mat, portal_fill, gold_mat)
        gate_a.position = Vector3(0.0, pr + 0.08, -0.35)
        ctrl.add_child(gate_a)
        ctrl.portals.append(gate_a)
        var gate_b := _build_star_portal_arch(pr, gold_mat if mode == "twin_portal_beam" else main_mat, portal_fill, gold_mat)
        gate_b.position = Vector3(0.0, pr + 0.08, -dist)
        ctrl.add_child(gate_b)
        ctrl.portals.append(gate_b)
        if mode == "twin_portal_beam":
            var custom_beam := _load_custom_vfx_mesh(GLB_AETHER_BEAM)
            if custom_beam != null:
                var tb := Node3D.new()
                tb.position = Vector3(0.0, pr + 0.08, -0.35)
                tb.visible = false
                ctrl.add_child(tb)
                var bm_mi := MeshInstance3D.new()
                bm_mi.mesh = custom_beam
                bm_mi.scale = Vector3(1.25, 1.25, dist - 0.35)
                bm_mi.material_override = _get_shared_mat("custom_aether_beam_sh", SH_AETHER_BEAM_VFX, {
                    "noise_tex": TEX_FBM, "intensity": 1.38, "scroll_speed": 5.8, "noise_scale": 2.6,
                    "rim_power": 1.9, "rim_boost": 0.58, "base_alpha": 0.94, "tint_mix": 0.24, "scroll_beam": true,
                })
                bm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(bm_mi, Color("#C87CFF"))
                tb.add_child(bm_mi)
                ctrl.twin_beams.append(tb)
            else:
                var bm_core := CylinderMesh.new()
                bm_core.top_radius = 0.14
                bm_core.bottom_radius = 0.14
                bm_core.height = dist - 0.5
                var tb := Node3D.new()
                tb.position = Vector3(0.0, pr + 0.08, -dist * 0.5 - 0.18)
                tb.visible = false
                ctrl.add_child(tb)
                var c := MeshInstance3D.new()
                c.mesh = bm_core
                c.material_override = gold_mat
                c.rotation.x = PI * 0.5
                tb.add_child(c)
                ctrl.twin_beams.append(tb)
    else:
        # aether_beam: Ấn ký thiên văn 3D xoay + chùm tia xoắn ốc Aether + ánh sáng bùng ở mục tiêu
        var len_b := float(layer.get("length", 8.5))
        if hit_pos.is_finite():
            var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
            if d > 2.0:
                len_b = maxf(len_b, d + 1.0)
        var custom_sigil := _load_custom_vfx_mesh(GLB_AETHER_SIGIL)
        var custom_beam := _load_custom_vfx_mesh(GLB_AETHER_BEAM)
        var lens := Node3D.new()
        lens.position = Vector3(0.0, 1.30, -0.95)
        ctrl.add_child(lens)
        ctrl.beam_lens = lens
        if custom_sigil != null:
            var sigil_sh := _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
                "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.22, "scroll_beam": false,
            })
            var s_mi := MeshInstance3D.new()
            s_mi.mesh = custom_sigil
            s_mi.scale = Vector3.ONE * 1.18
            s_mi.material_override = sigil_sh
            s_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(s_mi, Color("#7CE4FF"))
            lens.add_child(s_mi)
        else:
            var lr := MeshInstance3D.new()
            lr.mesh = _build_ring_mesh(0.72, 0.96, 6)
            lr.material_override = gold_mat
            lr.rotation.x = PI * 0.5
            lr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            lens.add_child(lr)
            var lstar := MeshInstance3D.new()
            lstar.mesh = _build_star5_mesh(0.65, 0.25, 0.08)
            lstar.material_override = main_mat
            lstar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            lens.add_child(lstar)
        var bcore := Node3D.new()
        bcore.position = Vector3(0.0, 1.30, -0.95)
        bcore.visible = false
        ctrl.add_child(bcore)
        ctrl.beam_core = bcore
        var helix := Node3D.new()
        helix.position = Vector3(0.0, 1.30, -0.95)
        helix.visible = false
        ctrl.add_child(helix)
        ctrl.beam_helix = helix
        if custom_beam != null:
            var beam_sh := _get_shared_mat("custom_aether_beam_sh", SH_AETHER_BEAM_VFX, {
                "noise_tex": TEX_FBM, "intensity": 1.38, "scroll_speed": 5.8, "noise_scale": 2.6,
                "rim_power": 1.9, "rim_boost": 0.58, "base_alpha": 0.94, "tint_mix": 0.24, "scroll_beam": true,
            })
            var b_mi := MeshInstance3D.new()
            b_mi.mesh = custom_beam
            b_mi.scale = Vector3(1.18, 1.18, len_b)
            b_mi.material_override = beam_sh
            b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(b_mi, Color("#7AE4FF"))
            bcore.add_child(b_mi)
            # Ấn ký đích xoay ở đầu tia bắn trúng mục tiêu
            if custom_sigil != null:
                var end_sig := MeshInstance3D.new()
                end_sig.mesh = custom_sigil
                end_sig.position = Vector3(0.0, 0.0, -len_b * 0.92)
                end_sig.scale = Vector3.ONE * 0.92
                end_sig.material_override = _get_shared_mat("custom_aether_sigil_sh", SH_AETHER_BEAM_VFX, {
                    "noise_tex": TEX_FBM, "intensity": 1.35, "scroll_speed": 2.0, "noise_scale": 2.0,
                    "rim_power": 1.9, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.22, "scroll_beam": false,
                })
                end_sig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(end_sig, Color("#FFE278"))
                helix.add_child(end_sig)
            var tip_glow := _make_billboard_halo(2.4, K_STAR_08, Color("#BCEEFF"), 1.65)
            tip_glow.position = Vector3(0.0, 0.0, -len_b * 0.92)
            bcore.add_child(tip_glow)
            ctrl.add_child(_make_cpu_particles({
                "amount": 24, "lifetime": 0.65, "tex": K_SPARK_01, "size": 0.32, "intensity": 1.75,
                "shape": "box", "extents": Vector3(0.55, 0.45, len_b * 0.46),
                "direction": Vector3(0, 0.4, -1.0), "spread": 40.0, "vel_min": 1.4, "vel_max": 3.8,
                "pos": Vector3(0.0, 1.30, -0.95 - len_b * 0.48),
            }, Color("#9CE8FF")))
        else:
            var inner_m := CylinderMesh.new()
            inner_m.top_radius = 0.20
            inner_m.bottom_radius = 0.24
            inner_m.height = len_b
            inner_m.radial_segments = 12
            var ic := MeshInstance3D.new()
            ic.mesh = inner_m
            ic.material_override = gold_mat
            ic.rotation.x = PI * 0.5
            ic.position = Vector3(0.0, 0.0, -len_b * 0.5)
            ic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            bcore.add_child(ic)
            var outer_m := CylinderMesh.new()
            outer_m.top_radius = 0.48
            outer_m.bottom_radius = 0.58
            outer_m.height = len_b
            outer_m.radial_segments = 12
            var oc := MeshInstance3D.new()
            oc.mesh = outer_m
            oc.material_override = main_mat
            oc.rotation.x = PI * 0.5
            oc.position = Vector3(0.0, 0.0, -len_b * 0.5)
            oc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            bcore.add_child(oc)
            for k in 6:
                var hr := MeshInstance3D.new()
                hr.mesh = _build_ring_mesh(0.55, 0.72, 16)
                hr.material_override = gold_mat if k % 2 == 0 else deep_mat
                hr.rotation.x = PI * 0.5
                hr.position = Vector3(0.0, 0.0, -0.9 - float(k) * (len_b / 6.5))
                hr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                helix.add_child(hr)
    ctrl.refresh_geoms()
    return ctrl

# 7. MÂY GIÔNG ĐÁNH SÉT / SÉT DÂY CHUYỀN 6 ĐỊCH / KÝ HIỆU BÃO (spirit:storm_cloud)
class _StormCloudFx extends SkillFxNode:
    var mode := "cloud_strikes"
    var cloud_root: Node3D = null
    var bolts: Array[Dictionary] = []
    var pylons: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if cloud_root != null and is_instance_valid(cloud_root):
            cloud_root.rotation.y = t * 0.55
            cloud_root.position.y = 4.35 + sin(t * 2.2) * 0.16
        for b: Dictionary in bolts:
            var node: Node3D = b["node"]
            if not is_instance_valid(node):
                continue
            var start_t := float(b["start_t"])
            var dur := float(b["dur"])
            var repeat := float(b.get("repeat", 0.0))
            var local_t := t - start_t
            if repeat > 0.0 and local_t >= 0.0:
                local_t = fmod(local_t, repeat)
            if local_t < 0.0 or local_t > dur:
                node.visible = false
            else:
                node.visible = true
                var flick := 0.8 + 0.35 * sin(t * 55.0 + float(b["idx"]))
                node.scale = Vector3(flick, 1.0, flick)
        for pi in pylons.size():
            var py := pylons[pi]
            if is_instance_valid(py):
                py.position.y = 1.95 + sin(t * 4.0 + float(pi) * 1.5) * 0.22
                py.rotation.y = t * 3.2
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_storm_cloud(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _StormCloudFx.new()
    var mode := str(layer.get("mode", "cloud_strikes"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (3.6 if mode != "chain_bounce" else 1.25)
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var core_mat := _make_fx_mat(Color("#FFFFFF"), 0.98, true)
    var glow_mat := _make_fx_mat(color, 0.90, true)
    var cloud_dark := _make_fx_mat(Color("#2D2548"), 0.86, false)
    var cloud_rim := _make_fx_mat(Color("#6E59B8"), 0.72, false)
    ctrl.fade_mats = [
        {"mat": core_mat, "alpha": 0.98},
        {"mat": glow_mat, "alpha": 0.90},
        {"mat": cloud_dark, "alpha": 0.86},
        {"mat": cloud_rim, "alpha": 0.72},
    ]
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(at.round()) + mode)) ^ int(Time.get_ticks_usec() & 0xFFFF)
    var radius := float(layer.get("radius", 4.6))
    if mode == "cloud_strikes":
        # Vòng Sét: Đám mây giông MỀM bằng texture khói K_SMOKE_04 + hạt mây cuộn (KHÔNG khối cầu phẳng!) + 7 tia sét dày đánh liên hồi từ mây xuống đất
        var cloud := Node3D.new()
        cloud.position = Vector3(0.0, 4.45, 0.0)
        ctrl.add_child(cloud)
        ctrl.cloud_root = cloud
        var puff_mat_dark := _get_shared_mat("storm_cloud_puff_dark", SH_PARTICLE_ALPHA, {
            "particle_tex": K_SMOKE_04, "noise_tex": TEX_FBM, "opacity": 0.78, "tint_mix": 0.85,
        })
        var puff_mat_mid := _get_shared_mat("storm_cloud_puff_mid", SH_PARTICLE_ALPHA, {
            "particle_tex": K_SMOKE_04, "noise_tex": TEX_FBM, "opacity": 0.62, "tint_mix": 0.75,
        })
        var puff_quad := PlaneMesh.new()
        puff_quad.size = Vector2(4.2, 4.2)
        var puff_specs := [
            [Vector3(0.0, 0.25, 0.0), 1.35, true],
            [Vector3(1.9, 0.05, 0.8), 1.05, false],
            [Vector3(-2.0, 0.10, 0.7), 1.10, false],
            [Vector3(1.1, 0.15, -1.7), 1.05, true],
            [Vector3(-1.3, 0.05, -1.6), 1.08, false],
            [Vector3(0.1, -0.10, 1.7), 0.98, true],
            [Vector3(2.4, -0.05, -0.6), 0.92, true],
            [Vector3(-2.4, -0.05, -0.7), 0.95, true],
        ]
        for pi_idx in puff_specs.size():
            var ps: Array = puff_specs[pi_idx]
            var p := MeshInstance3D.new()
            p.mesh = puff_quad
            p.material_override = puff_mat_dark if bool(ps[2]) else puff_mat_mid
            p.position = ps[0]
            p.rotation.y = float(pi_idx) * 0.85
            p.scale = Vector3.ONE * float(ps[1])
            _set_inst_tint(p, Color("#241C3C") if bool(ps[2]) else Color("#4C3D7A"))
            cloud.add_child(p)
        # Chớp điện nhấp nháy bên trong bụng mây giông + hạt mây tối cuộn
        var inner_flash := _make_billboard_halo(3.6, K_STAR_08, Color("#C8B4FF"), 2.0)
        inner_flash.position = Vector3(0.0, -0.15, 0.0)
        cloud.add_child(inner_flash)
        cloud.add_child(_make_cpu_particles({
            "amount": 22, "lifetime": 1.4, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.56,
            "size": 2.4, "shape": "ring", "radius": 2.6, "inner_radius": 0.4, "ring_height": 0.65,
            "direction": Vector3.UP, "spread": 75.0, "vel_min": 0.25, "vel_max": 0.75, "tangential": 1.6,
            "gravity": Vector3.ZERO, "pos": Vector3.ZERO,
        }, Color("#362A5A")))
        # 7 tia sét DÀY rực sáng đánh từ mây thẳng xuống các điểm trong vùng 5m, lặp lại liên tục
        var strike_pts := [Vector2(0.0, 0.0), Vector2(2.3, -1.2), Vector2(-2.2, 1.2), Vector2(1.5, 2.3), Vector2(-1.8, -2.0), Vector2(-2.6, -0.3), Vector2(2.5, 0.5)]
        var imp_rune_mat := _get_shared_mat("storm_strike_imp_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 2.25, "spin": 1.2, "distort_strength": 0.06,
        })
        for i in strike_pts.size():
            var pt: Vector2 = strike_pts[i] * (radius / 4.4)
            var bolt_holder := Node3D.new()
            bolt_holder.visible = false
            ctrl.add_child(bolt_holder)
            var top_p := Vector3(pt.x * 0.5, 4.3, pt.y * 0.5)
            var bot_p := Vector3(pt.x, 0.10, pt.y)
            _add_jagged_bolt(bolt_holder, top_p, bot_p, core_mat, glow_mat, 0.48, rng)
            var imp := MeshInstance3D.new()
            imp.mesh = _make_ground_quad(2.8)
            imp.material_override = imp_rune_mat
            imp.position = bot_p
            _set_inst_tint(imp, Color("#D8C8FF"))
            bolt_holder.add_child(imp)
            var bfl := _make_billboard_halo(2.2, K_STAR_08, Color("#F0E6FF"), 2.35)
            bfl.position = bot_p + Vector3(0.0, 0.65, 0.0)
            bolt_holder.add_child(bfl)
            ctrl.bolts.append({"node": bolt_holder, "start_t": 0.06 + float(i) * 0.16, "dur": 0.42, "repeat": 1.05, "idx": i})
        ctrl.refresh_geoms()
    elif mode == "storm_sigil":
        # Ký Hiệu Bão: phù văn bão khổng lồ 4.2m (SH_RUNE) + tia sét khắc đất + 4 trụ tinh thể bão phóng sét dày liên tục vào tâm
        var sigil_r := maxf(radius * 1.18, 4.2)
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(sigil_r * 2.25)
        rune_q.material_override = _get_shared_mat("storm_sigil_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 4, "procedural_mix": 0.3,
            "intensity": 2.25, "spin": 0.65, "distort_strength": 0.05, "fill": 0.14,
        })
        rune_q.position = Vector3(0.0, 0.09, 0.0)
        _set_inst_tint(rune_q, color)
        ctrl.add_child(rune_q)
        var py_crys := _get_shared_mat("storm_pylon_crys_sh", SH_CRYSTAL, {
            "base_color": Color(0.55, 0.85, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 2.25, "vein_glow": 1.85, "rim_power": 1.5, "height": 3.5,
        })
        var bar_m := BoxMesh.new()
        bar_m.size = Vector3(0.62, 0.10, sigil_r * 1.65)
        var zig := [
            [Vector3(-0.85, 0.11, -sigil_r * 0.42), deg_to_rad(28.0)],
            [Vector3(0.0, 0.11, 0.0), deg_to_rad(-36.0)],
            [Vector3(0.85, 0.11, sigil_r * 0.42), deg_to_rad(28.0)],
        ]
        for z_sp: Array in zig:
            var zb := MeshInstance3D.new()
            zb.mesh = bar_m
            zb.material_override = py_crys
            zb.position = z_sp[0]
            zb.rotation.y = float(z_sp[1])
            zb.scale = Vector3(1.0, 1.0, 0.62)
            _set_inst_tint(zb, Color("#D8F2FF"))
            ctrl.add_child(zb)
        var custom_pylon := _load_custom_vfx_mesh(GLB_STORM_PYLON)
        var pylon_sh := _get_shared_mat("custom_frost_crown_sh", SH_FROST_CRYSTAL_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.48, "vein_glow": 0.58, "rim_power": 2.0, "rim_glow": 0.72,
            "shimmer_speed": 4.8, "tex_scale": 1.45, "base_alpha": 0.96, "tint_mix": 0.25,
        })
        var crystal_m := CylinderMesh.new()
        crystal_m.top_radius = 0.08
        crystal_m.bottom_radius = 0.62
        crystal_m.height = 2.95
        crystal_m.radial_segments = 4
        for i in 4:
            var ang := float(i) * TAU / 4.0 + PI * 0.25
            var ppos := Vector3(cos(ang) * sigil_r * 0.88, 2.05, sin(ang) * sigil_r * 0.88)
            var py := MeshInstance3D.new()
            if custom_pylon != null:
                py.mesh = custom_pylon
                py.scale = Vector3.ONE * 1.48
                py.material_override = pylon_sh
            else:
                py.mesh = crystal_m
                py.material_override = py_crys
            py.position = ppos
            py.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(py, Color("#50D4FF") if i % 2 == 0 else Color("#88B8FF"))
            ctrl.add_child(py)
            ctrl.pylons.append(py)
            var bh := Node3D.new()
            bh.visible = false
            ctrl.add_child(bh)
            _add_jagged_bolt(bh, ppos, Vector3(0.0, 1.25, 0.0), core_mat, glow_mat, 0.48, rng)
            var c_fl := _make_billboard_halo(2.4, K_STAR_08, Color("#C6ECFF"), 2.3)
            c_fl.position = Vector3(0.0, 1.25, 0.0)
            bh.add_child(c_fl)
            ctrl.bolts.append({"node": bh, "start_t": 0.04 + float(i) * 0.12, "dur": 0.48, "repeat": 0.72, "idx": i})
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.75, "one_shot": false, "tex": K_SPARK_01, "size": 0.34, "shape": "ring", "radius": sigil_r * 0.85, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 60.0, "vel_min": 1.6, "vel_max": 4.2, "pos": Vector3(0, 0.4, 0)}, Color("#B8E6FF")))
        ctrl.refresh_geoms()
    else:
        # chain_bounce: Sét Dây Chuyền DÀY rực sáng nảy rõ qua từng địch, mỗi điểm nảy loé sao điện khổng lồ
        var pts: Array[Vector3] = [Vector3(0.0, 1.35, -0.75)]
        var found: Array[Node3D] = []
        if parent.is_inside_tree():
            for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
                if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                    if (e as Node3D).global_position.distance_to(at) <= 12.0:
                        found.append(e as Node3D)
        found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
            return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
        for i in mini(6, found.size()):
            pts.append(ctrl.to_local(found[i].global_position + Vector3(0.0, 1.25, 0.0)))
        var fallbacks := [
            Vector3(0.0, 1.25, -3.6),
            Vector3(2.8, 1.30, -4.6),
            Vector3(-2.8, 1.25, -5.0),
            Vector3(2.0, 1.35, -6.6),
            Vector3(-2.1, 1.25, -7.0),
            Vector3(0.2, 1.30, -8.2),
        ]
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 1.0 and pts.size() == 1:
            fallbacks[0] = ctrl.to_local(hit_pos + Vector3(0.0, 1.25, 0.0))
        for fp: Vector3 in fallbacks:
            if pts.size() >= 7:
                break
            var close := false
            for ex: Vector3 in pts:
                if ex.distance_to(fp) < 1.3:
                    close = true
                    break
            if not close:
                pts.append(fp)
        for i in range(pts.size() - 1):
            var bh := Node3D.new()
            bh.visible = false
            ctrl.add_child(bh)
            _add_jagged_bolt(bh, pts[i], pts[i + 1], core_mat, glow_mat, 0.56, rng)
            _add_jagged_bolt(bh, pts[i], pts[i + 1], core_mat, glow_mat, 0.36, rng)
            var node_fl := _make_billboard_halo(2.8, K_STAR_08, Color("#FFF4AA"), 2.45)
            node_fl.position = pts[i + 1]
            bh.add_child(node_fl)
            var ring_fl := MeshInstance3D.new()
            ring_fl.mesh = _make_ground_quad(2.6)
            ring_fl.material_override = _get_shared_mat("chain_bounce_ring_sh", SH_RUNE, {
                "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
                "intensity": 2.2, "spin": 1.8, "distort_strength": 0.06,
            })
            ring_fl.position = Vector3(pts[i + 1].x, 0.12, pts[i + 1].z)
            _set_inst_tint(ring_fl, color)
            bh.add_child(ring_fl)
            ctrl.bolts.append({"node": bh, "start_t": float(i) * 0.05, "dur": 1.02, "repeat": 0.0, "idx": i})
        ctrl.refresh_geoms()
    return ctrl

# 8. NGƯNG ĐỌNG THỜI GIAN: MẶT ĐỒNG HỒ KHỔNG LỒ 10M, KIM DỪNG, BỤI LƠ LỬNG ĐỨNG YÊN — KHÔNG CỘT SÁNG (spirit:time_clock)
class _TimeClockFx extends SkillFxNode:
    var dial_root: Node3D = null
    var gear_outer: Node3D = null
    var gear_inner: Node3D = null
    var hour_hand: Node3D = null
    var min_hand: Node3D = null
    var frozen_motes: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []
    var freeze_at := 0.36

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        var intro := 1.0 - pow(1.0 - clampf(t / 0.24, 0.0, 1.0), 3.0)
        if dial_root != null and is_instance_valid(dial_root):
            dial_root.scale = Vector3.ONE * lerpf(0.18, 1.0, intro)
        # Kim và bánh răng quay chậm dần rồi ĐỨNG HẲN (ngưng đọng thời gian)
        var spin_u := 1.0 - pow(1.0 - clampf(t / maxf(freeze_at, 0.1), 0.0, 1.0), 3.0)
        if gear_outer != null and is_instance_valid(gear_outer):
            gear_outer.rotation.y = spin_u * 0.55
        if gear_inner != null and is_instance_valid(gear_inner):
            gear_inner.rotation.y = -spin_u * 0.92
        if hour_hand != null and is_instance_valid(hour_hand):
            hour_hand.rotation.y = deg_to_rad(-18.0) - spin_u * deg_to_rad(32.0)
        if min_hand != null and is_instance_valid(min_hand):
            min_hand.rotation.y = deg_to_rad(42.0) - spin_u * deg_to_rad(118.0)
        # Hạt bụi bạc-lam nở ra trong 0.28s đầu rồi ĐỨNG YÊN BẤT ĐỘNG giữa không trung
        var mote_u := 1.0 - pow(1.0 - clampf(t / 0.28, 0.0, 1.0), 3.0)
        for m: Dictionary in frozen_motes:
            var node: Node3D = m["node"]
            if not is_instance_valid(node):
                continue
            var p0: Vector3 = m["p0"]
            var p1: Vector3 = m["p1"]
            node.position = p0.lerp(p1, mote_u)
            var sz := float(m["sz"]) * (0.88 + 0.12 * sin(t * 2.2 + float(m["phase"])))
            node.scale = Vector3.ONE * sz
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_time_clock(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float) -> SkillFxNode:
    var ctrl := _TimeClockFx.new()
    ctrl.lifetime = life if life > 0.0 else 2.5
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.80))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var radius := float(layer.get("radius", 5.0))
    # Màu xám-lam bạc lạnh, KHÔNG cột sáng
    var silver_mat := _make_fx_mat(Color(str(layer.get("color2", "#E6F2FF"))), 0.96, true)
    var slate_mat := _make_fx_mat(color, 0.86, true)
    var dark_blue := _make_fx_mat(Color(str(layer.get("color3", "#4B627C"))), 0.72, false)
    var face_tint := _make_fx_mat(Color("#7C98B8"), 0.26, false)
    ctrl.fade_mats = [
        {"mat": silver_mat, "alpha": 0.96},
        {"mat": slate_mat, "alpha": 0.86},
        {"mat": dark_blue, "alpha": 0.72},
        {"mat": face_tint, "alpha": 0.26},
    ]
    var dial := Node3D.new()
    dial.position = Vector3(0.0, 0.08, 0.0)
    ctrl.add_child(dial)
    ctrl.dial_root = dial
    # Mặt đồng hồ thiên văn 3D vàng-lam điêu khắc (thay vòng phẳng xám nhạt)
    var custom_clock := _load_custom_vfx_mesh(GLB_TIME_CLOCK)
    var outer_g := Node3D.new()
    dial.add_child(outer_g)
    ctrl.gear_outer = outer_g
    var inner_g := Node3D.new()
    dial.add_child(inner_g)
    ctrl.gear_inner = inner_g
    var gold_hand_mat := _make_fx_mat(Color("#FFE066"), 0.98, true)
    ctrl.fade_mats.append({"mat": gold_hand_mat, "alpha": 0.98})
    if custom_clock != null:
        var clk_sh := _get_shared_mat("custom_time_clock_sh", SH_AETHER_BEAM_VFX, {
            "noise_tex": TEX_FBM, "intensity": 1.25, "scroll_speed": 1.6, "noise_scale": 1.8,
            "rim_power": 2.0, "rim_boost": 0.45, "base_alpha": 0.96, "tint_mix": 0.16, "scroll_beam": false,
        })
        var clk_mi := MeshInstance3D.new()
        clk_mi.mesh = custom_clock
        clk_mi.scale = Vector3(radius, radius * 0.95, radius)
        clk_mi.material_override = clk_sh
        clk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _set_inst_tint(clk_mi, Color("#FFD860"))
        outer_g.add_child(clk_mi)
        var clk_glow := MeshInstance3D.new()
        clk_glow.mesh = _make_ground_quad(radius * 2.15)
        clk_glow.material_override = _get_shared_mat("time_clock_rune_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 12, "procedural_mix": 0.25,
            "intensity": 0.78, "spin": 0.12, "distort_strength": 0.02, "fill": 0.12,
        })
        clk_glow.position = Vector3(0.0, -0.02, 0.0)
        _set_inst_tint(clk_glow, Color("#3898FF"))
        inner_g.add_child(clk_glow)
    else:
        var face := MeshInstance3D.new()
        var fm_disc := CylinderMesh.new()
        fm_disc.top_radius = radius
        fm_disc.bottom_radius = radius
        fm_disc.height = 0.03
        fm_disc.radial_segments = 48
        face.mesh = fm_disc
        face.material_override = face_tint
        dial.add_child(face)
        var bezel := MeshInstance3D.new()
        bezel.mesh = _build_ring_mesh(radius * 0.90, radius * 1.02, 48)
        bezel.material_override = silver_mat
        bezel.position = Vector3(0.0, 0.02, 0.0)
        outer_g.add_child(bezel)
    # 2 kim đồng hồ vàng sáng rõ nét (kim giờ ngắn dày, kim phút dài nhọn)
    var hh := Node3D.new()
    hh.position = Vector3(0.0, 0.14, 0.0)
    dial.add_child(hh)
    ctrl.hour_hand = hh
    var hh_bar := MeshInstance3D.new()
    var hbm := BoxMesh.new()
    hbm.size = Vector3(0.28, 0.08, radius * 0.54)
    hh_bar.mesh = hbm
    hh_bar.material_override = gold_hand_mat
    hh_bar.position = Vector3(0.0, 0.0, -radius * 0.26)
    hh_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    hh.add_child(hh_bar)
    var mh := Node3D.new()
    mh.position = Vector3(0.0, 0.17, 0.0)
    dial.add_child(mh)
    ctrl.min_hand = mh
    var mh_bar := MeshInstance3D.new()
    var mbm := BoxMesh.new()
    mbm.size = Vector3(0.18, 0.08, radius * 0.84)
    mh_bar.mesh = mbm
    mh_bar.material_override = gold_hand_mat
    mh_bar.position = Vector3(0.0, 0.0, -radius * 0.40)
    mh_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mh.add_child(mh_bar)
    # 44 hạt bụi thời gian bạc-lam lơ lửng đứng yên khắp vùng 10 m
    var mote_m := BoxMesh.new()
    mote_m.size = Vector3(0.14, 0.14, 0.14)
    for i in 44:
        var ang := float(i) * 2.39996
        var r := radius * (0.18 + 0.80 * sqrt(float(i) / 44.0))
        var y := 0.45 + float(i % 7) * 0.42
        var mt := MeshInstance3D.new()
        mt.mesh = mote_m
        mt.material_override = gold_hand_mat if i % 3 == 0 else silver_mat
        mt.rotation = Vector3(0.7, ang, 0.5)
        mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(mt)
        ctrl.frozen_motes.append({
            "node": mt,
            "p0": Vector3(cos(ang) * r * 0.45, y * 0.6, sin(ang) * r * 0.45),
            "p1": Vector3(cos(ang) * r, y, sin(ang) * r),
            "sz": 0.75 + float(i % 4) * 0.28,
            "phase": float(i) * 0.7,
        })
    ctrl.refresh_geoms()
    return ctrl

# 9. HỐ TRỌNG LỰC (lỗ đen + đĩa bồi tụ sao) vs GIẾNG TRỌNG LỰC (giếng vực sâu hút xuống) (spirit:gravity_abyss)
class _GravityAbyssFx extends SkillFxNode:
    var mode := "black_hole"
    var disk_node: Node3D = null
    var well_rings: Array[Dictionary] = []
    var pulled_motes: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if disk_node != null and is_instance_valid(disk_node):
            disk_node.rotation.y = t * 4.2
        for wr: Dictionary in well_rings:
            var node: Node3D = wr["node"]
            if not is_instance_valid(node):
                continue
            var cyc := fmod(t * 0.85 + float(wr["phase"]), 1.0)
            node.position.y = lerpf(2.2, 0.08, cyc)
            var sc := lerpf(1.15, 0.28, cyc)
            node.scale = Vector3(sc, 1.0, sc)
            node.rotation.y = -t * 3.0 + float(wr["phase"]) * TAU
        for pm: Dictionary in pulled_motes:
            var node: Node3D = pm["node"]
            if not is_instance_valid(node):
                continue
            var cyc := fmod(t * float(pm["spd"]) + float(pm["phase"]), 1.0)
            var ang := float(pm["ang"]) + cyc * 4.8
            var r := lerpf(float(pm["r_max"]), 0.25, cyc * cyc)
            var y := lerpf(float(pm["y_start"]), float(pm["y_end"]), cyc)
            node.position = Vector3(cos(ang) * r, y, sin(ang) * r)
            node.scale = Vector3.ONE * (1.0 - cyc * 0.65)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_gravity_abyss(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float) -> SkillFxNode:
    var ctrl := _GravityAbyssFx.new()
    var mode := str(layer.get("mode", "black_hole"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else 3.0
    ctrl.grow_time = 0.08
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.80))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var radius := float(layer.get("radius", 4.0))
    var black_mat := _make_fx_mat(Color("#0D061A"), 0.96, false)
    var main_mat := _make_fx_mat(color, 0.88, true)
    var bright_mat := _make_fx_mat(Color(str(layer.get("color2", "#FFF0B0"))), 0.94, true)
    ctrl.fade_mats = [{"mat": black_mat, "alpha": 0.96}, {"mat": main_mat, "alpha": 0.88}, {"mat": bright_mat, "alpha": 0.94}]
    var custom_vortex := _load_custom_vfx_mesh(GLB_GRAVITY_VORTEX)
    var vortex_sh := _get_shared_mat("custom_gravity_vortex_sh", SH_AETHER_BEAM_VFX, {
        "noise_tex": TEX_FBM, "intensity": 1.32, "scroll_speed": 3.4, "noise_scale": 2.2,
        "rim_power": 2.0, "rim_boost": 0.55, "base_alpha": 0.96, "tint_mix": 0.22, "scroll_beam": false,
    })
    if mode == "black_hole":
        # Hố Trọng Lực (Sao Trời): lõi hố đen 3D + 3 dải đĩa bồi tụ xoắn ốc điêu khắc + luồng bụi sao bị hút
        var disk_tilt := Node3D.new()
        disk_tilt.position = Vector3(0.0, 1.55, 0.0)
        disk_tilt.rotation.x = deg_to_rad(-24.0)
        ctrl.add_child(disk_tilt)
        var disk := Node3D.new()
        disk_tilt.add_child(disk)
        ctrl.disk_node = disk
        if custom_vortex != null:
            var vx_mi := MeshInstance3D.new()
            vx_mi.mesh = custom_vortex
            vx_mi.scale = Vector3.ONE * 2.55
            vx_mi.material_override = vortex_sh
            vx_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(vx_mi, Color("#B85CFF"))
            disk.add_child(vx_mi)
        else:
            var core := MeshInstance3D.new()
            var cm := SphereMesh.new()
            cm.radius = 1.12
            cm.height = 2.24
            core.mesh = cm
            core.material_override = black_mat
            disk.add_child(core)
        var d1 := MeshInstance3D.new()
        d1.mesh = _make_ground_quad(6.2)
        d1.material_override = _get_shared_mat("blackhole_disk_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.35, "spin": 2.6, "distort_strength": 0.08, "fill": 0.10,
        })
        _set_inst_tint(d1, color)
        disk.add_child(d1)
        var ground_pull := MeshInstance3D.new()
        ground_pull.mesh = _make_ground_quad(radius * 2.25)
        ground_pull.material_override = _get_shared_mat("blackhole_ground_sh", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.2,
            "intensity": 1.25, "spin": -1.4, "distort_strength": 0.05, "fill": 0.08,
        })
        ground_pull.position = Vector3(0.0, 0.09, 0.0)
        _set_inst_tint(ground_pull, Color("#8C5BFF"))
        ctrl.add_child(ground_pull)
        var star_m := _load_custom_vfx_mesh(GLB_STAR_CRYSTAL)
        var sm_use: Mesh = star_m if star_m != null else _build_star5_mesh(0.38, 0.16, 0.08)
        for i in 18:
            var m := MeshInstance3D.new()
            m.mesh = sm_use
            m.scale = Vector3.ONE * 0.36 if star_m != null else Vector3.ONE
            m.material_override = bright_mat if i % 2 == 0 else main_mat
            m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(m)
            ctrl.pulled_motes.append({"node": m, "ang": float(i) * TAU / 18.0, "r_max": radius * 1.15, "y_start": 0.55 + float(i % 4) * 0.55, "y_end": 1.55, "spd": 0.9 + float(i % 3) * 0.25, "phase": float(i) / 18.0})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.95, "one_shot": false, "tex": K_STAR_07, "size": 0.34, "shape": "ring", "radius": radius, "inner_radius": radius * 0.55, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.3, "vel_max": 0.8, "radial_min": -5.5, "radial_max": -3.2, "tangential": 4.2, "gravity": Vector3.ZERO, "pos": Vector3(0, 1.4, 0)}, Color("#FFF0A6")))
        ctrl.refresh_geoms()
    else:
        # deep_well: Giếng Trọng Lực (wave14 dark): xoáy trọng lực 3D tối thẫm trên mặt đất + 4 vòng ép sụp xuống
        if custom_vortex != null:
            var well_spin := Node3D.new()
            well_spin.position = Vector3(0.0, 0.22, 0.0)
            ctrl.add_child(well_spin)
            ctrl.disk_node = well_spin
            var vx_w := MeshInstance3D.new()
            vx_w.mesh = custom_vortex
            vx_w.scale = Vector3(radius * 0.92, radius * 0.45, radius * 0.92)
            vx_w.material_override = vortex_sh
            vx_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(vx_w, Color("#A440FF"))
            well_spin.add_child(vx_w)
        else:
            var pit := MeshInstance3D.new()
            var pm := CylinderMesh.new()
            pm.top_radius = radius * 0.62
            pm.bottom_radius = radius * 0.66
            pm.height = 0.05
            pm.radial_segments = 32
            pit.mesh = pm
            pit.material_override = black_mat
            pit.position = Vector3(0.0, 0.05, 0.0)
            ctrl.add_child(pit)
        for i in 4:
            var wr := MeshInstance3D.new()
            wr.mesh = _build_ring_mesh(radius * 0.72, radius * 0.94, 32)
            wr.material_override = main_mat if i % 2 == 0 else bright_mat
            wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(wr)
            ctrl.well_rings.append({"node": wr, "phase": float(i) / 4.0})
        var shard_m := BoxMesh.new()
        shard_m.size = Vector3(0.18, 0.35, 0.18)
        for i in 16:
            var m := MeshInstance3D.new()
            m.mesh = shard_m
            m.material_override = main_mat if i % 2 == 0 else bright_mat
            m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(m)
            ctrl.pulled_motes.append({"node": m, "ang": float(i) * TAU / 16.0, "r_max": radius * 1.05, "y_start": 1.85, "y_end": 0.12, "spd": 0.75 + float(i % 3) * 0.2, "phase": float(i) / 16.0})
        ctrl.refresh_geoms()
    return ctrl


# ==============================================================================
# CÁC LỚP HIỆU ỨNG BỔ SUNG CHO LỮ KHÁCH (ROGUE): QUẠT PHI KIẾM, ĐÂM BÓNG TỐI, NANH ĐỘC,
# XÍCH BÓNG ĐÊM, PHI TIÊU RẮN LỤC, PHI TIÊU TỰ DẪN, MƯA AXIT, DÂY BẪY (spirit:rogue_blades)
# ==============================================================================

static func _build_blade_mesh(length: float, width: float, curved: bool = false) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [
        [0.0, 0.18, 0.0],
        [0.24, 0.50, 0.08 if curved else 0.0],
        [0.58, 0.44, 0.22 if curved else 0.0],
        [0.84, 0.22, 0.28 if curved else 0.0],
        [1.0, 0.0, 0.14 if curved else 0.0],
    ]
    for r in range(rows.size() - 1):
        var a: Array = rows[r]
        var b: Array = rows[r + 1]
        var za := -float(a[0]) * length
        var zb := -float(b[0]) * length
        var wa := float(a[1]) * width
        var wb := float(b[1]) * width
        var xa := float(a[2]) * width * 2.2
        var xb := float(b[2]) * width * 2.2
        var al := Vector3(xa - wa, 0.0, za)
        var ac := Vector3(xa, 0.09 * width, za)
        var ar := Vector3(xa + wa, 0.0, za)
        var bl := Vector3(xb - wb, 0.0, zb)
        var bc := Vector3(xb, 0.09 * width, zb)
        var br := Vector3(xb + wb, 0.0, zb)
        for v: Vector3 in [al, bl, ac, ac, bl, bc, ac, bc, ar, ar, bc, br]:
            st.set_uv(Vector2(clampf(v.x / maxf(width * 2.0, 0.01) + 0.5, 0.0, 1.0), clampf(-v.z / maxf(length, 0.01), 0.0, 1.0)))
            st.add_vertex(v)
    st.generate_normals()
    return st.commit()

class _RogueBladesFx extends SkillFxNode:
    var mode := "fan_blades"
    var movers: Array[Dictionary] = []
    var bursts: Array[Dictionary] = []
    var raindrops: Array[Dictionary] = []
    var chains: Array[Dictionary] = []
    var trap_rings: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        for mv: Dictionary in movers:
            var node: Node3D = mv["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(mv["delay"])
            var dur := float(mv["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 2.2) if bool(mv.get("ease_out", false)) else u
            if mv.has("ctrl"):
                var p0: Vector3 = mv["start"]
                var pc: Vector3 = mv["ctrl"]
                var p1: Vector3 = mv["end"]
                var inv := 1.0 - ease_u
                var pos := inv * inv * p0 + 2.0 * inv * ease_u * pc + ease_u * ease_u * p1
                var vel := 2.0 * inv * (pc - p0) + 2.0 * ease_u * (p1 - pc)
                node.position = pos
                if vel.length_squared() > 0.01:
                    node.rotation.y = atan2(-vel.x, -vel.z)
            else:
                var p0: Vector3 = mv["start"]
                var p1: Vector3 = mv["end"]
                var pos := p0.lerp(p1, ease_u)
                if float(mv.get("wave_amp", 0.0)) > 0.0:
                    pos.x += sin(u * TAU * 2.2 + float(mv.get("phase", 0.0))) * float(mv["wave_amp"])
                node.position = pos
            if float(mv.get("spin_z", 0.0)) != 0.0:
                node.rotation.z = lt * float(mv["spin_z"])
            if mv.has("scale_z0"):
                var sz := lerpf(float(mv["scale_z0"]), float(mv["scale_z1"]), ease_u)
                node.scale = Vector3(float(mv.get("scale_x", 1.0)), 1.0, sz)
        for b: Dictionary in bursts:
            var node: Node3D = b["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(b["delay"])
            var dur := float(b["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var eu := 1.0 - pow(1.0 - u, 2.5)
            node.scale = Vector3.ONE * lerpf(float(b.get("s0", 0.25)), float(b.get("s1", 1.4)), eu)
            node.rotation.y = lt * float(b.get("spin", 2.0))
        for rd: Dictionary in raindrops:
            var drop: Node3D = rd["drop"]
            var splash: Node3D = rd["splash"]
            var cyc := fmod(t * float(rd["spd"]) + float(rd["phase"]), 1.0)
            var p0: Vector3 = rd["start"]
            var p1: Vector3 = rd["end"]
            if is_instance_valid(drop):
                drop.position = p0.lerp(p1, cyc)
                drop.visible = cyc < 0.88
            if is_instance_valid(splash):
                splash.visible = cyc >= 0.78
                var su := clampf((cyc - 0.78) / 0.22, 0.0, 1.0)
                splash.scale = Vector3.ONE * lerpf(0.35, 1.45, su)
        for ch: Dictionary in chains:
            var node: Node3D = ch["node"]
            if not is_instance_valid(node):
                continue
            var u := clampf((t - float(ch["delay"])) / 0.22, 0.0, 1.0)
            node.visible = t >= float(ch["delay"])
            node.scale = Vector3(1.0, 1.0, lerpf(0.08, 1.0, 1.0 - pow(1.0 - u, 2.5)))
        for tr in trap_rings:
            if is_instance_valid(tr):
                tr.rotation.y = t * 1.4
                var pulse := 1.0 + 0.06 * sin(t * 6.0)
                tr.scale = Vector3(pulse, 1.0, pulse)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_rogue_blades(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _RogueBladesFx.new()
    var mode := str(layer.get("mode", "fan_blades"))
    ctrl.mode = mode
    var def_life: float = float({"fan_blades": 0.95, "shadow_stab": 0.78, "venom_fang_stab": 0.95, "shadow_chains": 1.35, "viper_darts": 0.95, "homing_darts": 1.15, "acid_rain": 4.5, "snare_trap": 4.0}.get(mode, 1.0))
    ctrl.lifetime = life if life > 0.0 else def_life
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.76))
    ctrl.tint = color
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var col2 := Color(str(layer.get("color2", "#FFFFFF")))
    var col3 := Color(str(layer.get("color3", "#2A1248")))
    var blade_crys := _get_shared_mat("rogue_blade_crys_sh", SH_CRYSTAL, {
        "base_color": Color(0.85, 0.96, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 2.3, "vein_glow": 1.75, "rim_power": 1.5, "height": 3.0,
    })
    var streak_mat := _get_shared_mat("rogue_blade_streak_sh", SH_ENERGY, {
        "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 2.25, "core_boost": 0.95,
        "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 4.4, "edge_soft": 0.16, "head_fade": 0.12,
    })
    var slash_mat := _get_shared_mat("rogue_blade_slash_sh", SH_SLASH, {
        "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 2.35, "core_boost": 0.92,
        "scroll_speed": 3.6, "distort_strength": 0.07, "sweep": 0.15,
    })
    var rune_mat := _get_shared_mat("rogue_blade_rune_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.14, "sides": 6,
        "intensity": 1.38, "spin": 1.5, "distort_strength": 0.05, "fill": 0.06,
    })
    var rogue_sh := _get_shared_mat("custom_rogue_shadow_sh", SH_ROGUE_SHADOW_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.26, "vein_glow": 0.34, "rim_power": 2.2, "rim_glow": 0.52,
        "shimmer_speed": 4.2, "tex_scale": 1.65, "base_alpha": 0.97, "tint_mix": 0.22,
    })
    var target_d := 4.4
    if hit_pos.is_finite():
        var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
        if d > 1.2 and d < 12.0:
            target_d = d
    if mode == "fan_blades":
        # Quạt Phi Kiếm (rogue_martial_1_08): 7 phi tiêu gió bạc 3D điêu khắc toả hình quạt rộng -45°..+45° bay rõ về phía trước (-Z)
        var fan_arc := MeshInstance3D.new()
        fan_arc.mesh = _build_crescent_mesh(4.2 * s, 1.6 * s, 118.0, 24)
        fan_arc.material_override = slash_mat
        fan_arc.position = Vector3(0.0, 1.45, -0.5)
        _set_inst_tint(fan_arc, color)
        ctrl.add_child(fan_arc)
        var custom_kunai := _load_custom_vfx_mesh(GLB_ROGUE_KUNAI)
        var b_mesh: Mesh = custom_kunai if custom_kunai != null else _build_blade_mesh(2.35 * s, 0.72 * s, false)
        var angles := [-45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0]
        for i in angles.size():
            var rad := deg_to_rad(angles[i])
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var holder := Node3D.new()
            holder.rotation.y = -rad
            ctrl.add_child(holder)
            var bl := MeshInstance3D.new()
            bl.mesh = b_mesh
            if custom_kunai != null:
                bl.scale = Vector3(2.35, 2.35, 2.65) * s
                bl.material_override = rogue_sh
                _set_inst_tint(bl, Color("#88F0FF") if i % 2 == 0 else Color("#52B8FF"))
            else:
                bl.material_override = blade_crys
                _set_inst_tint(bl, col2 if i % 2 == 0 else color)
            holder.add_child(bl)
            var tr := MeshInstance3D.new()
            var tm := PlaneMesh.new()
            tm.size = Vector2(0.72 * s, 2.6 * s)
            tr.mesh = tm
            tr.material_override = streak_mat
            tr.position = Vector3(0.0, -0.02, 1.35 * s)
            _set_inst_tint(tr, color)
            holder.add_child(tr)
            var p0 := Vector3(sin(rad) * 0.45, 1.55, -0.65)
            var p1 := p0 + dir * 8.2 * s
            ctrl.movers.append({"node": holder, "start": p0, "end": p1, "delay": absf(float(i - 3)) * 0.028, "dur": 0.68})
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.55, "tex": K_SPARK_01, "size": 0.34, "shape": "box", "extents": Vector3(2.8, 0.35, 3.2), "direction": Vector3(0, 0.2, -1), "spread": 55.0, "vel_min": 4.0, "vel_max": 9.0, "pos": Vector3(0, 1.4, -3.2)}, col2))
    elif mode == "shadow_stab":
        # Nhát Đâm Bóng Tối (rogue_martial_2_01): 2 đoản đao bóng tối 3D điêu khắc phóng thẳng về PHÍA TRƯỚC (-Z) + vòng xuyên phá
        var custom_dag := _load_custom_vfx_mesh(GLB_ROGUE_DAGGER)
        var b_mesh: Mesh = custom_dag if custom_dag != null else _build_blade_mesh(4.8 * s, 1.25 * s, false)
        for i in 2:
            var sx := (-0.55 if i == 0 else 0.55) * s
            var holder := Node3D.new()
            ctrl.add_child(holder)
            var bl := MeshInstance3D.new()
            bl.mesh = b_mesh
            if custom_dag != null:
                bl.scale = Vector3((3.8 if i == 0 else -3.8), 3.8, 4.4) * s
                bl.position = Vector3(0.0, 0.0, -1.65 * s)
                bl.material_override = rogue_sh
                _set_inst_tint(bl, Color("#B454FF") if i == 0 else Color("#E48CFF"))
            else:
                bl.material_override = blade_crys
                _set_inst_tint(bl, color if i == 0 else col2)
            holder.add_child(bl)
            var rib := MeshInstance3D.new()
            var rm := PlaneMesh.new()
            rm.size = Vector2(1.55 * s, 4.8 * s)
            rib.mesh = rm
            rib.material_override = streak_mat
            rib.position = Vector3(0.0, -0.04, -2.2 * s)
            _set_inst_tint(rib, col3 if i == 0 else color)
            holder.add_child(rib)
            ctrl.movers.append({"node": holder, "start": Vector3(sx, 1.5 + float(i) * 0.15, -0.3), "end": Vector3(sx * 0.2, 1.5 + float(i) * 0.15, -2.2 * s), "delay": float(i) * 0.14, "dur": 0.52, "ease_out": true, "scale_x": 1.1, "scale_z0": 0.25, "scale_z1": 1.2})
            var imp := Node3D.new()
            imp.position = Vector3(sx * 0.2, 1.35, -target_d)
            imp.visible = false
            ctrl.add_child(imp)
            var fl := _make_billboard_halo(2.4 * s, K_STAR_08, col2, 1.85)
            imp.add_child(fl)
            var rg := MeshInstance3D.new()
            rg.mesh = _make_ground_quad(3.4 * s)
            rg.material_override = rune_mat
            rg.position = Vector3(0.0, -1.2, 0.0)
            _set_inst_tint(rg, color)
            imp.add_child(rg)
            ctrl.bursts.append({"node": imp, "delay": 0.08 + float(i) * 0.14, "dur": 0.48, "s0": 0.35, "s1": 1.35})
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.5, "tex": K_SPARK_01, "size": 0.36, "shape": "box", "extents": Vector3(0.7, 0.35, 2.6), "direction": Vector3(0, 0.25, -1), "spread": 32.0, "vel_min": 5.0, "vel_max": 10.5, "pos": Vector3(0, 1.4, -2.8)}, col2))
    elif mode == "venom_fang_stab":
        # Nhát Đâm Bóng Tối · Nanh Độc (rogue_martial_2_11): cặp nanh độc 3D điêu khắc lao chéo cắn kẹp vào mục tiêu + nổ văng nọc
        var custom_fang := _load_custom_vfx_mesh(GLB_ROGUE_FANG)
        var fang_mesh: Mesh = custom_fang if custom_fang != null else _build_blade_mesh(3.8 * s, 1.05 * s, true)
        for sgn: float in [-1.0, 1.0]:
            var holder := Node3D.new()
            ctrl.add_child(holder)
            var fang := MeshInstance3D.new()
            fang.mesh = fang_mesh
            if custom_fang != null:
                fang.scale = Vector3(sgn * 3.1, 3.1, 3.5) * s
                fang.material_override = rogue_sh
                _set_inst_tint(fang, Color("#5CFF38") if sgn < 0.0 else Color("#A252FF"))
            else:
                fang.scale = Vector3(sgn, 1.0, 1.0)
                fang.material_override = blade_crys
                _set_inst_tint(fang, Color("#5CFF38") if sgn < 0.0 else Color("#9A48FF"))
            holder.add_child(fang)
            var rib := MeshInstance3D.new()
            var rm := PlaneMesh.new()
            rm.size = Vector2(1.15 * s, 3.4 * s)
            rib.mesh = rm
            rib.material_override = streak_mat
            rib.position = Vector3(0.0, -0.04, 1.4 * s)
            _set_inst_tint(rib, Color("#40E82A") if sgn < 0.0 else Color("#7828E8"))
            holder.add_child(rib)
            var p0 := Vector3(sgn * 1.95 * s, 1.65, -0.5)
            var pc := Vector3(sgn * 2.4 * s, 1.65, -target_d * 0.55)
            var p1 := Vector3(-sgn * 0.25, 1.45, -target_d)
            ctrl.movers.append({"node": holder, "start": p0, "ctrl": pc, "end": p1, "delay": 0.0 if sgn < 0.0 else 0.06, "dur": 0.44, "ease_out": true})
        # Vết cắn nanh độc chéo chữ X + vũng nọc sủi bọt xanh tại điểm đích
        var bite := Node3D.new()
        bite.position = Vector3(0.0, 0.14, -target_d)
        bite.visible = false
        ctrl.add_child(bite)
        var pool := MeshInstance3D.new()
        pool.mesh = _make_ground_quad(4.6 * s)
        pool.material_override = rune_mat
        _set_inst_tint(pool, Color("#48EE30"))
        bite.add_child(pool)
        for ang_deg: float in [-42.0, 42.0]:
            var x_sl := MeshInstance3D.new()
            x_sl.mesh = _build_crescent_mesh(2.5 * s, 1.15 * s, 145.0, 18)
            x_sl.material_override = slash_mat
            x_sl.position = Vector3(0.0, 1.25, 0.0)
            x_sl.rotation.y = deg_to_rad(ang_deg)
            x_sl.rotation.z = deg_to_rad(28.0 if ang_deg > 0 else -28.0)
            _set_inst_tint(x_sl, Color("#6BFF3E") if ang_deg > 0 else Color("#A45CFF"))
            bite.add_child(x_sl)
        ctrl.bursts.append({"node": bite, "delay": 0.16, "dur": 0.72, "s0": 0.3, "s1": 1.25, "spin": 0.6})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.65, "tex": K_SPARK_01, "size": 0.36, "shape": "sphere", "radius": 0.8, "direction": Vector3.UP, "spread": 130.0, "vel_min": 3.5, "vel_max": 7.5, "pos": Vector3(0, 1.2, -target_d)}, Color("#6BFF3A")))
    elif mode == "shadow_chains":
        # Xích Bóng Đêm (rogue_martial_2_05): 4 sợi xích tím-đen sắc nét + vòng xiềng gai bát giác 3D điêu khắc
        var chain_mat := _make_fx_mat(color, 0.94, false)
        var dark_mat := _make_fx_mat(col3, 0.96, false)
        ctrl.fade_mats = [{"mat": chain_mat, "alpha": 0.94}, {"mat": dark_mat, "alpha": 0.96}]
        var origins: Array[Vector3] = [Vector3(-1.4, 1.5, -0.3), Vector3(1.4, 1.5, -0.3), Vector3(-2.6, 1.8, -target_d - 1.2), Vector3(2.6, 1.8, -target_d - 1.2)]
        var center := Vector3(0.0, 1.35, -target_d)
        for i in origins.size():
            var ch_holder := Node3D.new()
            ch_holder.position = origins[i]
            var v: Vector3 = center - origins[i]
            var ln: float = v.length()
            ch_holder.rotation.y = atan2(-v.x, -v.z)
            ctrl.add_child(ch_holder)
            _add_vine_segment(ch_holder, Vector3.ZERO, Vector3(0.0, 0.0, -ln), 0.075 * s, dark_mat)
            for k in 7:
                var lk := MeshInstance3D.new()
                lk.mesh = _build_ring_mesh(0.18 * s, 0.32 * s, 12)
                lk.material_override = chain_mat if k % 2 == 0 else dark_mat
                lk.rotation.x = PI * 0.5 if k % 2 == 0 else 0.0
                lk.position = Vector3(0.0, 0.0, -ln * (float(k) + 0.5) / 7.0)
                lk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ch_holder.add_child(lk)
            ctrl.chains.append({"node": ch_holder, "delay": float(i) * 0.04})
        var shackle := Node3D.new()
        shackle.position = Vector3(0.0, 0.14, -target_d)
        ctrl.add_child(shackle)
        var sr := MeshInstance3D.new()
        sr.mesh = _make_ground_quad(5.2 * s)
        sr.material_override = rune_mat
        _set_inst_tint(sr, color)
        shackle.add_child(sr)
        var custom_shackle := _load_custom_vfx_mesh(GLB_ROGUE_SHACKLE)
        var upper := MeshInstance3D.new()
        if custom_shackle != null:
            upper.mesh = custom_shackle
            upper.scale = Vector3(1.92, 2.0, 1.92) * s
            upper.material_override = rogue_sh
            _set_inst_tint(upper, Color("#B454FF"))
        else:
            upper.mesh = _build_ring_mesh(1.55 * s, 2.05 * s, 24)
            upper.material_override = chain_mat
        upper.position = Vector3(0.0, 1.25, 0.0)
        upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        shackle.add_child(upper)
        ctrl.trap_rings.append(shackle)
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.85, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.58, "size": 1.2, "shape": "ring", "radius": 2.2 * s, "inner_radius": 0.6 * s, "direction": Vector3.UP, "spread": 45.0, "vel_min": 0.8, "vel_max": 2.2, "pos": Vector3(0, 0.5, -target_d)}, col3))
    elif mode == "viper_darts":
        # Phi Tiêu Rắn Lục (rogue_martial_3_01): 3 phi tiêu nanh rắn 3D điêu khắc uốn lượn bay về trước (-Z) + nổ nọc
        var custom_fang := _load_custom_vfx_mesh(GLB_ROGUE_FANG)
        var d_mesh: Mesh = custom_fang if custom_fang != null else _build_blade_mesh(2.55 * s, 0.72 * s, true)
        var angles: Array[float] = [-18.0, 0.0, 18.0]
        for i in 3:
            var rad := deg_to_rad(angles[i])
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var holder := Node3D.new()
            holder.rotation.y = -rad
            ctrl.add_child(holder)
            var bl := MeshInstance3D.new()
            bl.mesh = d_mesh
            if custom_fang != null:
                bl.scale = Vector3(2.35, 2.35, 2.65) * s
                bl.material_override = rogue_sh
                _set_inst_tint(bl, Color("#7EFF42") if i == 1 else Color("#4AE838"))
            else:
                bl.material_override = blade_crys
                _set_inst_tint(bl, Color("#7EFF42") if i == 1 else color)
            holder.add_child(bl)
            var tr := MeshInstance3D.new()
            var tm := PlaneMesh.new()
            tm.size = Vector2(0.76 * s, 2.9 * s)
            tr.mesh = tm
            tr.material_override = streak_mat
            tr.position = Vector3(0.0, -0.02, 1.5 * s)
            _set_inst_tint(tr, color)
            holder.add_child(tr)
            var p0 := Vector3(sin(rad) * 0.5, 1.55, -0.7)
            var p1 := p0 + dir * 8.6 * s
            ctrl.movers.append({"node": holder, "start": p0, "end": p1, "delay": float(i) * 0.03, "dur": 0.65, "wave_amp": 0.42, "phase": float(i) * 2.1})
        var splash := Node3D.new()
        splash.position = Vector3(0.0, 0.14, -target_d)
        splash.visible = false
        ctrl.add_child(splash)
        var sp_r := MeshInstance3D.new()
        sp_r.mesh = _make_ground_quad(3.8 * s)
        sp_r.material_override = rune_mat
        _set_inst_tint(sp_r, Color("#4AE82E"))
        splash.add_child(sp_r)
        ctrl.bursts.append({"node": splash, "delay": 0.22, "dur": 0.62, "s0": 0.35, "s1": 1.3})
        ctrl.add_child(_make_cpu_particles({"amount": 24, "lifetime": 0.6, "tex": K_SPARK_01, "size": 0.34, "shape": "box", "extents": Vector3(1.6, 0.35, 3.2), "direction": Vector3(0, 0.3, -1), "spread": 40.0, "vel_min": 3.5, "vel_max": 7.5, "pos": Vector3(0, 1.4, -3.5)}, Color("#88FF46")))
    elif mode == "homing_darts":
        # Phi Tiêu Rắn Lục · Tự Dẫn (rogue_martial_3_11): 5 phi tiêu nanh rắn 3D uốn cong cánh cung rộng hai bên rồi lao khoá mục tiêu
        var custom_fang := _load_custom_vfx_mesh(GLB_ROGUE_FANG)
        var d_mesh: Mesh = custom_fang if custom_fang != null else _build_blade_mesh(2.45 * s, 0.68 * s, true)
        var lanes: Array[float] = [-3.8, -2.0, 0.0, 2.0, 3.8]
        for i in lanes.size():
            var holder := Node3D.new()
            ctrl.add_child(holder)
            var bl := MeshInstance3D.new()
            bl.mesh = d_mesh
            if custom_fang != null:
                bl.scale = Vector3(2.25, 2.25, 2.55) * s
                bl.material_override = rogue_sh
                _set_inst_tint(bl, Color("#98FF54") if i % 2 == 0 else Color("#54E840"))
            else:
                bl.material_override = blade_crys
                _set_inst_tint(bl, Color("#98FF54") if i % 2 == 0 else color)
            holder.add_child(bl)
            var tr := MeshInstance3D.new()
            var tm := PlaneMesh.new()
            tm.size = Vector2(0.72 * s, 2.6 * s)
            tr.mesh = tm
            tr.material_override = streak_mat
            tr.position = Vector3(0.0, -0.02, 1.35 * s)
            _set_inst_tint(tr, color)
            holder.add_child(tr)
            var p0 := Vector3(lanes[i] * 0.22, 1.65, -0.6)
            var pc := Vector3(lanes[i] * 1.15, 2.1, -target_d * 0.48)
            var p1 := Vector3(lanes[i] * 0.35, 1.25, -target_d - 0.5)
            ctrl.movers.append({"node": holder, "start": p0, "ctrl": pc, "end": p1, "delay": float(i) * 0.045, "dur": 0.68})
        var lock_b := Node3D.new()
        lock_b.position = Vector3(0.0, 0.14, -target_d)
        lock_b.visible = false
        ctrl.add_child(lock_b)
        var lr := MeshInstance3D.new()
        lr.mesh = _make_ground_quad(4.8 * s)
        lr.material_override = rune_mat
        _set_inst_tint(lr, Color("#7EFF44"))
        lock_b.add_child(lr)
        var lf := _make_billboard_halo(2.4 * s, K_STAR_08, Color("#A4FF64"), 1.85)
        lf.position = Vector3(0.0, 1.15, 0.0)
        lock_b.add_child(lf)
        ctrl.bursts.append({"node": lock_b, "delay": 0.36, "dur": 0.68, "s0": 0.3, "s1": 1.35, "spin": 3.0})
    elif mode == "acid_rain":
        # Mưa Axit (rogue_martial_3_10): 24 kim nọc axit 3D rơi liên hồi từ trời cao xuống vùng mục tiêu + sóng sủi bọt trên đất
        var radius := float(layer.get("radius", 5.2)) * s
        var pool_q := MeshInstance3D.new()
        pool_q.mesh = _make_ground_quad(radius * 2.2)
        pool_q.material_override = rune_mat
        pool_q.position = Vector3(0.0, 0.09, 0.0)
        _set_inst_tint(pool_q, Color("#40E628"))
        ctrl.add_child(pool_q)
        var custom_fang := _load_custom_vfx_mesh(GLB_ROGUE_FANG)
        var drop_m := CylinderMesh.new()
        drop_m.top_radius = 0.04
        drop_m.bottom_radius = 0.15
        drop_m.height = 2.45
        drop_m.radial_segments = 6
        var drop_mat := _make_fx_mat(Color("#7CFF3E"), 0.92, true)
        ctrl.fade_mats = [{"mat": drop_mat, "alpha": 0.92}]
        var rng := RandomNumberGenerator.new()
        rng.seed = int(hash(str(at.round()) + "acid_rain")) & 0xFFFF
        for i in 24:
            var ang := float(i) * 2.39996
            var r := radius * sqrt(float(i + 1) / 24.0)
            var gx := cos(ang) * r
            var gz := sin(ang) * r
            var drop := MeshInstance3D.new()
            if custom_fang != null:
                drop.mesh = custom_fang
                drop.scale = Vector3(1.15, 1.15, 2.25)
                drop.rotation.x = -PI * 0.5 + deg_to_rad(14.0)
                drop.material_override = rogue_sh
                _set_inst_tint(drop, Color("#74FF3C"))
            else:
                drop.mesh = drop_m
                drop.material_override = drop_mat
                drop.rotation.x = deg_to_rad(14.0)
            drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(drop)
            var splash := MeshInstance3D.new()
            splash.mesh = _build_ring_mesh(0.28, 0.65, 16)
            splash.material_override = drop_mat
            splash.position = Vector3(gx, 0.11, gz)
            splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(splash)
            ctrl.raindrops.append({
                "drop": drop, "splash": splash,
                "start": Vector3(gx + rng.randf_range(-0.6, 0.6), 11.5, gz - 2.2),
                "end": Vector3(gx, 0.15, gz),
                "spd": rng.randf_range(1.65, 2.35),
                "phase": rng.randf(),
            })
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.9, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.45, "size": 1.15, "shape": "ring", "radius": radius * 0.9, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 35.0, "vel_min": 0.8, "vel_max": 2.4, "pos": Vector3(0, 0.25, 0)}, Color("#66FF3A")))
    else:
        # Dây Bẫy (rogue_wave14_active_3 / ranger_root_trap): vòng bẫy sáng rực + 4 cọc bẫy cổ ngữ 3D điêu khắc + mạng dây căng chéo
        var radius := float(layer.get("radius", 3.4)) * s
        var trap_root := Node3D.new()
        ctrl.add_child(trap_root)
        ctrl.trap_rings.append(trap_root)
        var g_rune := MeshInstance3D.new()
        g_rune.mesh = _make_ground_quad(radius * 2.25)
        g_rune.material_override = rune_mat
        g_rune.position = Vector3(0.0, 0.10, 0.0)
        _set_inst_tint(g_rune, color)
        trap_root.add_child(g_rune)
        var custom_stake := _load_custom_vfx_mesh(GLB_ROGUE_STAKE)
        var stake_m := CylinderMesh.new()
        stake_m.top_radius = 0.06
        stake_m.bottom_radius = 0.26
        stake_m.height = 1.65
        stake_m.radial_segments = 5
        var wire_mat := _make_fx_mat(col2, 0.94, true)
        ctrl.fade_mats = [{"mat": wire_mat, "alpha": 0.94}]
        var corners: Array[Vector3] = []
        for i in 4:
            var ang := float(i) * TAU / 4.0 + PI * 0.25
            var cp := Vector3(cos(ang) * radius * 0.86, 0.0, sin(ang) * radius * 0.86)
            corners.append(cp + Vector3(0.0, 0.72, 0.0))
            var st := MeshInstance3D.new()
            if custom_stake != null:
                st.mesh = custom_stake
                st.scale = Vector3(1.55, 1.72, 1.55)
                st.position = cp
                st.rotation.y = -ang
                st.material_override = rogue_sh
                _set_inst_tint(st, color if i % 2 == 0 else col2)
            else:
                st.mesh = stake_m
                st.material_override = blade_crys
                st.position = cp + Vector3(0.0, 0.78, 0.0)
                _set_inst_tint(st, color if i % 2 == 0 else col2)
            trap_root.add_child(st)
        for i in 4:
            var a_p: Vector3 = corners[i]
            var b_p: Vector3 = corners[(i + 1) % 4]
            var c_p: Vector3 = corners[(i + 2) % 4]
            _add_vine_segment(trap_root, a_p, b_p, 0.085, wire_mat)
            if i < 2:
                _add_vine_segment(trap_root, a_p, c_p, 0.075, wire_mat)
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.85, "one_shot": false, "tex": K_SPARK_01, "size": 0.3, "shape": "ring", "radius": radius * 0.85, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 35.0, "vel_min": 0.8, "vel_max": 2.2, "pos": Vector3(0, 0.35, 0)}, col2))
    ctrl.refresh_geoms()
    return ctrl


# ==============================================================================
# CÁC LỚP HIỆU ỨNG BỔ SUNG CHO XẠ THỦ (RANGER) & CHIẾN BINH (BARBARIAN)
# ==============================================================================

const ROCK_MODEL_PATH := "res://assets/kaykit/forest/models/Rock_2_C_Color1.gltf"
const DOUBLE_AXE_PATH := "res://assets/quaternius/pirate/Weapon_DoubleAxe.gltf"

static func _find_enemy_ahead(parent: Node, origin: Vector3, yaw: float, max_dist: float = 15.0) -> Node3D:
    if parent == null or not parent.is_inside_tree():
        return null
    var fwd := Basis(Vector3.UP, yaw) * Vector3.FORWARD
    var best: Node3D = null
    var best_score := INF
    for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
        if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
            var d_vec := (e as Node3D).global_position - origin
            d_vec.y = 0.0
            var dist := d_vec.length()
            if dist <= max_dist and dist > 0.1:
                var dot := fwd.dot(d_vec / dist)
                var score := dist * (1.0 if dot > 0.2 else 2.4)
                if score < best_score:
                    best_score = score
                    best = e as Node3D
    return best

static func _build_styled_arrow(length: float, shaft_mat: Material, head_mat: Material, fletch_mat: Material,
        heavy_bolt: bool = false, vine_wrap: bool = false) -> Node3D:
    ## Mũi tên/nỏ 3D điêu khắc bằng Blender, đầu nhọn hướng −Z, đuôi lông ở +Z.
    var root := Node3D.new()
    var glb_path := GLB_RANGER_THORN_ARROW if vine_wrap else (GLB_RANGER_BOLT if heavy_bolt else GLB_RANGER_ARROW)
    var custom_arr := _load_custom_vfx_mesh(glb_path)
    if custom_arr != null:
        var mi := MeshInstance3D.new()
        mi.mesh = custom_arr
        var w_scale := length * (1.28 if heavy_bolt else 1.15)
        mi.scale = Vector3(w_scale, w_scale, length * 1.12)
        mi.material_override = _get_shared_mat("custom_ranger_nature_sh", SH_RANGER_NATURE_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.30, "vein_glow": 0.35, "rim_power": 2.1, "rim_glow": 0.54,
            "shimmer_speed": 3.8, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.24,
        })
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var tint_c := Color("#6BFF52") if vine_wrap else (Color("#FFC848") if heavy_bolt else Color("#7CFF90"))
        if head_mat is StandardMaterial3D:
            tint_c = (head_mat as StandardMaterial3D).albedo_color
        _set_inst_tint(mi, tint_c)
        root.add_child(mi)
        # Vệt đuôi năng lượng mảnh kéo dài phía sau (+Z) giúp đọc quỹ đạo bay cực rõ từ camera cao
        var trail := MeshInstance3D.new()
        var tm := CylinderMesh.new()
        tm.top_radius = 0.008
        tm.bottom_radius = (0.095 if heavy_bolt else 0.072) * length * 0.52
        tm.height = length * 0.95
        tm.radial_segments = 6
        trail.mesh = tm
        trail.material_override = fletch_mat
        trail.rotation.x = PI * 0.5
        trail.position = Vector3(0.0, 0.0, length * 0.88)
        trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(trail)
        return root
    var shaft := MeshInstance3D.new()
    var sm := CylinderMesh.new()
    sm.top_radius = (0.065 if heavy_bolt else 0.042) * length * 0.55
    sm.bottom_radius = sm.top_radius * 1.15
    sm.height = length
    sm.radial_segments = 6
    shaft.mesh = sm
    shaft.material_override = shaft_mat
    shaft.rotation.x = PI * 0.5
    shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(shaft)
    # Đầu mũi tên rộng, sắc, phát sáng để thấy rõ hướng bắn
    var head := MeshInstance3D.new()
    var hm := CylinderMesh.new()
    hm.top_radius = 0.005
    hm.bottom_radius = (0.19 if heavy_bolt else 0.15) * length * 0.55
    hm.height = length * 0.34
    hm.radial_segments = 4
    head.mesh = hm
    head.material_override = head_mat
    head.rotation.x = -PI * 0.5
    head.position = Vector3(0.0, 0.0, -length * 0.56)
    head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(head)
    # 3 cánh lông đuôi
    var fin_m := BoxMesh.new()
    fin_m.size = Vector3(0.025, (0.20 if heavy_bolt else 0.24) * length * 0.55, length * 0.30)
    for k in 3:
        var fin := MeshInstance3D.new()
        fin.mesh = fin_m
        fin.material_override = fletch_mat
        fin.rotation.z = float(k) * TAU / 3.0
        fin.position = Vector3(0.0, 0.0, length * 0.42)
        fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(fin)
    # Vệt đuôi năng lượng kéo dài phía sau (+Z)
    var trail := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.01
    tm.bottom_radius = (0.12 if heavy_bolt else 0.09) * length * 0.55
    tm.height = length * 1.15
    tm.radial_segments = 6
    trail.mesh = tm
    trail.material_override = fletch_mat
    trail.rotation.x = PI * 0.5
    trail.position = Vector3(0.0, 0.0, length * 0.92)
    trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(trail)
    if vine_wrap:
        # Gai/dây leo xoắn quanh thân tên (Mưa Tên Gai Rừng)
        var thorn_m := CylinderMesh.new()
        thorn_m.top_radius = 0.006
        thorn_m.bottom_radius = 0.075
        thorn_m.height = 0.34
        thorn_m.radial_segments = 4
        for j in 4:
            var th := MeshInstance3D.new()
            th.mesh = thorn_m
            th.material_override = head_mat
            var ang := float(j) * PI * 0.5
            th.position = Vector3(cos(ang) * 0.09, sin(ang) * 0.09, -length * 0.22 + float(j) * length * 0.16)
            th.rotation = Vector3(deg_to_rad(45.0), 0.0, ang)
            th.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            root.add_child(th)
    return root

static func _make_rock_instance(scale_vec: Vector3, tint_col: Color, glow_col: Color = Color(0, 0, 0, 0)) -> Node3D:
    var packed := load(ROCK_MODEL_PATH) as PackedScene
    if packed != null:
        var inst := packed.instantiate() as Node3D
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
        mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        mat.albedo_color = tint_col
        # noise_voronoi là texture đóng gói nhiều kênh (xanh/tím) — dùng fbm xám, triplanar vì UV atlas KayKit dồn một điểm
        mat.albedo_texture = TEX_FBM
        mat.uv1_triplanar = true
        mat.uv1_scale = Vector3.ONE * 0.9
        mat.roughness = 0.88
        if glow_col.a > 0.05:
            mat.emission_enabled = true
            mat.emission = glow_col
            mat.emission_energy_multiplier = 0.55
        for n in inst.find_children("*", "MeshInstance3D", true, false):
            var mi := n as MeshInstance3D
            mi.material_override = mat
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        inst.scale = scale_vec
        return inst
    var fallback := MeshInstance3D.new()
    fallback.mesh = _make_rock_mesh(0.65, 0.28, 709)
    var fmat := StandardMaterial3D.new()
    fmat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    fmat.albedo_color = tint_col
    fallback.material_override = fmat
    fallback.scale = scale_vec
    fallback.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return fallback

# 1. CÁC CHIÊU BẮN TÊN / NỎ / NẢY / HÚT MÁU / LÙI BẮN / LĂN BẮN (spirit:ranger_arrow)
class _RangerArrowFx extends SkillFxNode:
    var arrows: Array[Dictionary] = []
    var bursts: Array[Dictionary] = []
    var rings: Array[Dictionary] = []
    var beams: Array[Dictionary] = []
    var clouds: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        for a: Dictionary in arrows:
            var node: Node3D = a["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(a["delay"])
            var dur := float(a["dur"])
            if lt < 0.0 or lt > dur + float(a.get("stick", 0.0)):
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.02), 0.0, 1.0)
            var p0: Vector3 = a["p0"]
            var p1: Vector3 = a["p1"]
            var arc_h := float(a.get("arc", 0.0))
            var pos := p0.lerp(p1, u)
            pos.y += sin(u * PI) * arc_h
            node.position = pos
            var dir := (p1 - p0).normalized()
            if dir.length_squared() > 0.001 and absf(dir.dot(Vector3.UP)) < 0.98:
                node.look_at(node.global_position + global_transform.basis * dir, Vector3.UP)
            if float(a.get("spin_z", 0.0)) != 0.0:
                node.rotate_object_local(Vector3.FORWARD, t * float(a["spin_z"]))
        for b: Dictionary in bursts:
            var node: Node3D = b["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(b["delay"])
            var dur := float(b["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var s0 := float(b.get("s0", 0.2))
            var s1 := float(b.get("s1", 1.8))
            var eased := 1.0 - pow(1.0 - u, 2.5)
            node.scale = Vector3.ONE * lerpf(s0, s1, eased)
            if float(b.get("spin", 0.0)) != 0.0:
                node.rotation.y = float(b["spin"]) * lt
        for r: Dictionary in rings:
            var node: Node3D = r["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(r["delay"])
            var dur := float(r["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var p0: Vector3 = r["p0"]
            var p1: Vector3 = r["p1"]
            node.position = p0.lerp(p1, u)
            node.scale = Vector3.ONE * lerpf(float(r["s0"]), float(r["s1"]), u)
            node.rotation.z = lt * float(r.get("roll", 0.0))
        for bm: Dictionary in beams:
            var node: Node3D = bm["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(bm["delay"])
            if lt < 0.0 or lt > float(bm["dur"]):
                node.visible = false
                continue
            node.visible = true
            var pulse := 0.78 + 0.32 * sin(lt * 18.0)
            node.scale = Vector3(pulse, pulse, float(bm["len"]))
        for c: Dictionary in clouds:
            var node: Node3D = c["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(c["delay"])
            if lt < 0.0:
                node.visible = false
                continue
            node.visible = true
            var grow := 1.0 - pow(1.0 - clampf(lt / 0.45, 0.0, 1.0), 2.5)
            var base_p: Vector3 = c["base"]
            var ang := float(c["ang"]) + lt * float(c["swirl"])
            var rad := float(c["r"]) * grow
            node.position = base_p + Vector3(cos(ang) * rad, float(c["y"]) + sin(lt * 2.2 + float(c["phase"])) * 0.16, sin(ang) * rad)
            node.scale = Vector3.ONE * float(c["size"]) * lerpf(0.25, 1.0, grow)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_ranger_arrow(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "pierce_triple"))
    var ctrl := _RangerArrowFx.new()
    ctrl.lifetime = life if life > 0.0 else (1.55 if mode != "poison_cloud_arrow" else 4.8)
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var col2 := Color(str(layer.get("color2", "#FFFFFF")))
    var col3 := Color(str(layer.get("color3", "#2A5E22")))
    var shaft_mat := _make_fx_mat(color, 0.96, false)
    var head_mat := _make_fx_mat(col2, 0.98, true)
    var fletch_mat := _make_fx_mat(color.lightened(0.2), 0.88, true)
    var ring_mat := _make_fx_mat(col2, 0.85, true)
    var dark_mat := _make_fx_mat(col3, 0.78, false)
    ctrl.fade_mats = [
        {"mat": shaft_mat, "alpha": 0.96}, {"mat": head_mat, "alpha": 0.98},
        {"mat": fletch_mat, "alpha": 0.88}, {"mat": ring_mat, "alpha": 0.85}, {"mat": dark_mat, "alpha": 0.78},
    ]
    var dist_to_hit := 7.0
    if hit_pos.is_finite() and hit_pos.distance_to(at) > 0.8:
        dist_to_hit = clampf(hit_pos.distance_to(at), 2.5, 13.0)
    var ring_m := _build_ring_mesh(0.65, 1.05, 20)
    var star_m := _build_star5_mesh(0.95, 0.36, 0.16)
    if mode == "backstep_shot":
        # Nhảy Lùi Bắn: sóng gió đạp lùi về SAU (+Z) + 4 vòng tốc độ giật lùi + mũi tên băng-rừng bắn về TRƯỚC (-Z) vào mục tiêu!
        for k in 4:
            var wr := MeshInstance3D.new()
            wr.mesh = ring_m
            wr.material_override = ring_mat
            wr.rotation.x = PI * 0.5
            wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(wr)
            var z0 := 0.3 + float(k) * 0.75
            ctrl.rings.append({"node": wr, "p0": Vector3(0.0, 0.9, z0), "p1": Vector3(0.0, 0.9, z0 + 3.2), "s0": 0.55, "s1": 1.45, "delay": float(k) * 0.04, "dur": 0.42, "roll": 4.0})
        # Mũi tên bắn về trước (-Z) sau nhịp đạp lùi nhẹ
        var arr := _build_styled_arrow(1.95 * s, shaft_mat, head_mat, fletch_mat, false, false)
        ctrl.add_child(arr)
        ctrl.arrows.append({"node": arr, "p0": Vector3(0.0, 1.18, 0.6), "p1": Vector3(0.0, 1.05, -dist_to_hit), "delay": 0.08, "dur": 0.28, "stick": 0.22})
        # Vòng làm chậm nở tại đích phía trước (-Z)
        var imp := MeshInstance3D.new()
        imp.mesh = _build_ring_mesh(0.55, 1.65, 24)
        imp.material_override = head_mat
        imp.position = Vector3(0.0, 0.15, -dist_to_hit)
        imp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(imp)
        ctrl.bursts.append({"node": imp, "s0": 0.2, "s1": 1.9, "delay": 0.32, "dur": 0.85, "spin": 2.4})
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.55, "one_shot": true, "tex": K_SPARK_01, "size": 0.34, "direction": Vector3(0, 0.2, 1), "spread": 32.0, "vel_min": 4.0, "vel_max": 9.0, "pos": Vector3(0, 0.9, 0.4)}, col2))
    elif mode == "backstep_phantom":
        # Nhảy Lùi Bắn · Bóng Cung Thủ: bắn quạt 3 mũi tên xanh-vàng rực rỡ kèm vòng gió cắt + sao nổ ở cả 3 điểm
        for idx in 3:
            var ang_deg := (float(idx) - 1.0) * 19.0
            var rad := deg_to_rad(ang_deg)
            var d_end := Vector3(sin(rad) * (dist_to_hit + 2.5), 1.05, -cos(rad) * (dist_to_hit + 2.5))
            var arr := _build_styled_arrow(1.85 * s, shaft_mat, head_mat, fletch_mat, false, false)
            ctrl.add_child(arr)
            ctrl.arrows.append({"node": arr, "p0": Vector3(0.0, 1.18, 0.2), "p1": d_end, "delay": 0.06 + float(idx) * 0.05, "dur": 0.26, "stick": 0.18})
            var star := MeshInstance3D.new()
            star.mesh = star_m
            star.material_override = head_mat
            star.position = d_end
            star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(star)
            ctrl.bursts.append({"node": star, "s0": 0.2, "s1": 1.55, "delay": 0.30 + float(idx) * 0.05, "dur": 0.52, "spin": 5.5})
        var fan_arc := MeshInstance3D.new()
        fan_arc.mesh = _build_crescent_mesh(2.6 * s, 1.4 * s, 90.0, 20)
        fan_arc.material_override = ring_mat
        fan_arc.position = Vector3(0.0, 1.1, -1.2)
        fan_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(fan_arc)
        ctrl.bursts.append({"node": fan_arc, "s0": 0.45, "s1": 1.65, "delay": 0.08, "dur": 0.55})
    elif mode == "pierce_triple":
        # Ba Mũi Xuyên Rừng: 3 mũi liên tiếp tăng cỡ, mũi thứ 3 cực đại vàng-xanh chí mạng + sao nổ xuyên thấu
        for i in 3:
            var is_crit := i == 2
            var alen := (2.65 if is_crit else 1.75) * s
            var arr := _build_styled_arrow(alen, head_mat if is_crit else shaft_mat, head_mat, fletch_mat, is_crit, is_crit)
            ctrl.add_child(arr)
            var d_fly := 11.5 if is_crit else 9.5
            var x_off := (-0.28 if i == 0 else (0.28 if i == 1 else 0.0))
            ctrl.arrows.append({"node": arr, "p0": Vector3(x_off, 1.15, -0.3), "p1": Vector3(x_off, 1.1, -d_fly), "delay": float(i) * 0.17, "dur": 0.25, "spin_z": 10.0 if is_crit else 0.0})
            if is_crit:
                for rk in 4:
                    var rr := MeshInstance3D.new()
                    rr.mesh = ring_m
                    rr.material_override = head_mat
                    rr.rotation.x = PI * 0.5
                    rr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    ctrl.add_child(rr)
                    var zp := -2.0 - float(rk) * 2.2
                    ctrl.rings.append({"node": rr, "p0": Vector3(0.0, 1.1, zp), "p1": Vector3(0.0, 1.1, zp - 0.5), "s0": 0.35, "s1": 1.75, "delay": 0.36 + float(rk) * 0.04, "dur": 0.55, "roll": 6.0})
                var crit_star := MeshInstance3D.new()
                crit_star.mesh = star_m
                crit_star.material_override = head_mat
                crit_star.position = Vector3(0.0, 1.15, -dist_to_hit)
                crit_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(crit_star)
                ctrl.bursts.append({"node": crit_star, "s0": 0.3, "s1": 2.35, "delay": 0.44, "dur": 0.65, "spin": 7.0})
    elif mode == "wind_cut_arrow":
        # Mũi Tên Nạp Lực · Gió Cắt: đại tiễn gió cắt xuyên 16m + 6 lưỡi gió xoắn dọc đường bay
        var giant := _build_styled_arrow(3.2 * s, shaft_mat, head_mat, fletch_mat, true, false)
        ctrl.add_child(giant)
        ctrl.arrows.append({"node": giant, "p0": Vector3(0.0, 1.18, -0.2), "p1": Vector3(0.0, 1.18, -16.0), "delay": 0.04, "dur": 0.42, "spin_z": 14.0})
        var blade_m := _build_crescent_mesh(1.85 * s, 0.85 * s, 145.0, 20)
        for k in 6:
            var bl := MeshInstance3D.new()
            bl.mesh = blade_m
            bl.material_override = head_mat if k % 2 == 0 else fletch_mat
            bl.position = Vector3(0.0, 1.12, -1.8 - float(k) * 2.15)
            bl.rotation.z = deg_to_rad(55.0 if k % 2 == 0 else -55.0)
            bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(bl)
            ctrl.bursts.append({"node": bl, "s0": 0.35, "s1": 1.65, "delay": 0.06 + float(k) * 0.05, "dur": 0.68, "spin": 4.2})
    elif mode == "wind_dash_arrow":
        # Mũi Tên Gió (ranger_wave14_active_1): tên gió dẫn đầu + đường hầm vòng gió xoáy theo đà lướt
        var arr := _build_styled_arrow(2.3 * s, shaft_mat, head_mat, fletch_mat, false, false)
        ctrl.add_child(arr)
        ctrl.arrows.append({"node": arr, "p0": Vector3(0.0, 1.12, -0.4), "p1": Vector3(0.0, 1.12, -10.5), "delay": 0.0, "dur": 0.34, "spin_z": 12.0})
        for k in 5:
            var rr := MeshInstance3D.new()
            rr.mesh = _build_ring_mesh(0.75, 1.12, 22)
            rr.material_override = ring_mat if k % 2 == 0 else fletch_mat
            rr.rotation.x = PI * 0.5
            rr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(rr)
            var z0 := -0.6 - float(k) * 1.45
            ctrl.rings.append({"node": rr, "p0": Vector3(0.0, 1.05, z0), "p1": Vector3(0.0, 1.05, z0 - 1.2), "s0": 0.45, "s1": 1.55, "delay": float(k) * 0.05, "dur": 0.58, "roll": 7.5})
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.65, "one_shot": true, "tex": K_TRACE_01, "size": 0.35, "direction": Vector3(0, 0.15, -1), "spread": 22.0, "vel_min": 5.0, "vel_max": 11.0, "pos": Vector3(0, 1.0, -0.5)}, col2))
    elif mode == "venom_bolt":
        # Mũi Nỏ Độc: mũi nỏ dày màu lục-tím bay tới đích + vũng độc & dấu phá giáp xoay tại đích
        var bolt := _build_styled_arrow(1.85 * s, shaft_mat, head_mat, fletch_mat, true, false)
        ctrl.add_child(bolt)
        ctrl.arrows.append({"node": bolt, "p0": Vector3(0.0, 1.12, -0.3), "p1": Vector3(0.0, 1.02, -dist_to_hit), "delay": 0.02, "dur": 0.24, "stick": 0.22})
        var splash := MeshInstance3D.new()
        splash.mesh = _build_ring_mesh(0.35, 1.55, 22)
        splash.material_override = head_mat
        splash.position = Vector3(0.0, 0.14, -dist_to_hit)
        splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(splash)
        ctrl.bursts.append({"node": splash, "s0": 0.2, "s1": 1.8, "delay": 0.24, "dur": 0.78, "spin": -3.2})
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.75, "one_shot": true, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.65, "size": 0.85, "direction": Vector3.UP, "spread": 55.0, "vel_min": 1.2, "vel_max": 3.5, "pos": Vector3(0, 0.65, -dist_to_hit)}, color))
    elif mode == "vamp_bolt":
        # Mũi Nỏ Độc · Hút Máu: mũi nỏ đỏ thẫm + 2 tia hút máu xoắn chảy NGƯỢC từ mục tiêu về người bắn!
        var bolt := _build_styled_arrow(2.05 * s, shaft_mat, head_mat, fletch_mat, true, false)
        ctrl.add_child(bolt)
        ctrl.arrows.append({"node": bolt, "p0": Vector3(0.0, 1.14, -0.3), "p1": Vector3(0.0, 1.05, -dist_to_hit), "delay": 0.02, "dur": 0.22, "stick": 0.25})
        # Tia nối hút máu dài từ mục tiêu về xạ thủ
        var siphon_m := CylinderMesh.new()
        siphon_m.top_radius = 0.09
        siphon_m.bottom_radius = 0.16
        siphon_m.height = 1.0
        siphon_m.radial_segments = 8
        var b_root := Node3D.new()
        b_root.position = Vector3(0.0, 1.08, -dist_to_hit * 0.5)
        var b_mesh := MeshInstance3D.new()
        b_mesh.mesh = siphon_m
        b_mesh.material_override = head_mat
        b_mesh.rotation.x = PI * 0.5
        b_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        b_root.add_child(b_mesh)
        ctrl.add_child(b_root)
        ctrl.beams.append({"node": b_root, "delay": 0.22, "dur": 0.85, "len": dist_to_hit})
        # 5 giọt máu/nọc bay NGƯỢC từ đích (-dist_to_hit) về tay xạ thủ (0)
        var orb_m := SphereMesh.new()
        orb_m.radius = 0.22
        orb_m.height = 0.44
        for k in 5:
            var orb := MeshInstance3D.new()
            orb.mesh = orb_m
            orb.material_override = head_mat if k % 2 == 0 else fletch_mat
            orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(orb)
            var sx := sin(float(k) * 1.7) * 0.65
            ctrl.rings.append({"node": orb, "p0": Vector3(sx, 1.05, -dist_to_hit), "p1": Vector3(0.0, 1.1, -0.2), "s0": 1.1, "s1": 0.45, "delay": 0.24 + float(k) * 0.09, "dur": 0.42})
    elif mode == "roll_double_bolt":
        # Lăn Né: vòng khói lăn tím-lục tại chỗ lăn + 2 mũi nỏ kép bắn chéo trên đường lăn
        var roll_r := MeshInstance3D.new()
        roll_r.mesh = _build_ring_mesh(0.65, 1.35, 22)
        roll_r.material_override = dark_mat
        roll_r.position = Vector3(0.0, 0.22, -1.4)
        roll_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(roll_r)
        ctrl.bursts.append({"node": roll_r, "s0": 0.4, "s1": 1.8, "delay": 0.02, "dur": 0.55, "spin": 5.0})
        for i in 2:
            var bolt := _build_styled_arrow(1.65 * s, shaft_mat, head_mat, fletch_mat, true, false)
            ctrl.add_child(bolt)
            var side_x := -0.65 if i == 0 else 0.65
            ctrl.arrows.append({"node": bolt, "p0": Vector3(side_x, 0.95, -0.8 - float(i) * 1.2), "p1": Vector3(side_x * 0.2, 1.0, -dist_to_hit - 1.5), "delay": 0.12 + float(i) * 0.16, "dur": 0.22, "stick": 0.15})
    elif mode == "rapid_fan8":
        # Loạt Nỏ Liên Hoàn: 8 mũi nỏ liên tiếp trong 0.8s hình quạt hẹp 36 độ + chớp nỏ liên hồi
        for i in 8:
            var u_fan := (float(i) / 7.0) * 2.0 - 1.0
            var rad := deg_to_rad(u_fan * 18.0)
            var d_len := dist_to_hit + 2.2
            var bolt := _build_styled_arrow(1.55 * s, shaft_mat, head_mat, fletch_mat, true, false)
            ctrl.add_child(bolt)
            var end_p := Vector3(sin(rad) * d_len, 1.02 + (float(i % 2) * 0.14 - 0.07), -cos(rad) * d_len)
            ctrl.arrows.append({"node": bolt, "p0": Vector3(0.0, 1.12, -0.4), "p1": end_p, "delay": float(i) * 0.085, "dur": 0.22, "stick": 0.14})
            if i % 2 == 0:
                var fl := MeshInstance3D.new()
                fl.mesh = star_m
                fl.material_override = head_mat
                fl.position = end_p
                fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(fl)
                ctrl.bursts.append({"node": fl, "s0": 0.15, "s1": 1.15, "delay": 0.20 + float(i) * 0.085, "dur": 0.35, "spin": 6.0})
    elif mode == "poison_cloud_arrow":
        # Mũi Tên Mây Độc: mũi tên lọ độc bay từ tay tới mục tiêu rồi vỡ tung thành đám mây độc dày đặc 4m!
        var caster := _find_caster(parent, at)
        var start_local := Vector3(0.0, 1.25, 3.8)
        if caster != null and caster.global_position.distance_to(at) > 0.6:
            start_local = ctrl.to_local(caster.global_position + Vector3(0.0, 1.2, 0.0))
        var arr := _build_styled_arrow(1.9 * s, shaft_mat, head_mat, fletch_mat, true, false)
        ctrl.add_child(arr)
        ctrl.arrows.append({"node": arr, "p0": start_local, "p1": Vector3(0.0, 0.65, 0.0), "delay": 0.0, "dur": 0.22, "arc": 0.45})
        # Vũng độc sáng trên đất + 10 cụm mây độc cuộn quanh tâm
        var pool := MeshInstance3D.new()
        pool.mesh = _make_ground_quad(7.6 * s)
        pool.material_override = _get_shared_mat("ranger_poison_cloud_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.45,
            "intensity": 1.6, "spin": -0.6, "distort_strength": 0.06, "fill": 0.22,
        })
        pool.position = Vector3(0.0, 0.10, 0.0)
        _set_inst_tint(pool, color)
        ctrl.add_child(pool)
        var puff_m := SphereMesh.new()
        puff_m.radius = 0.95
        puff_m.height = 1.45
        puff_m.radial_segments = 10
        var puff_mat := _make_fx_mat(color.darkened(0.15), 0.56, false)
        var puff_mat2 := _make_fx_mat(col3, 0.52, false)
        ctrl.fade_mats.append({"mat": puff_mat, "alpha": 0.56})
        ctrl.fade_mats.append({"mat": puff_mat2, "alpha": 0.52})
        for i in 10:
            var pf := MeshInstance3D.new()
            pf.mesh = puff_m
            pf.material_override = puff_mat if i % 2 == 0 else puff_mat2
            pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(pf)
            ctrl.clouds.append({"node": pf, "base": Vector3.ZERO, "ang": float(i) * TAU / 10.0, "swirl": 0.65 if i % 2 == 0 else -0.5, "r": 1.1 + float(i % 3) * 0.95, "y": 0.55 + float(i % 2) * 0.55, "size": 0.85 + float(i % 3) * 0.28, "delay": 0.20, "phase": float(i)})
        ctrl.add_child(_make_cpu_particles({"amount": 34, "lifetime": 1.25, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.55, "size": 1.45, "shape": "ring", "radius": 3.4 * s, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 40.0, "vel_min": 0.5, "vel_max": 1.6, "pos": Vector3(0, 0.4, 0)}, color))
    elif mode == "light_bounce" or mode == "purify_bounce":
        # Mũi Tên Ánh Sáng / Thanh Tẩy: mũi tên bay tới địch 1 rồi nảy zích-zắc sang địch 2 & 3!
        var is_purify := mode == "purify_bounce"
        var pts: Array[Vector3] = [Vector3(0.0, 1.15, -0.3)]
        var p1 := Vector3(0.0, 1.1, -dist_to_hit)
        var p2 := Vector3(-2.6, 1.1, -dist_to_hit - 1.4)
        var p3 := Vector3(2.6, 1.1, -dist_to_hit - 1.2)
        if parent.is_inside_tree():
            var found: Array[Node3D] = []
            for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
                if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                    if (e as Node3D).global_position.distance_to(at) <= 13.0:
                        found.append(e as Node3D)
            found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
                return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
            if found.size() >= 1:
                p1 = ctrl.to_local(found[0].global_position + Vector3(0.0, 1.1, 0.0))
            if found.size() >= 2:
                p2 = ctrl.to_local(found[1].global_position + Vector3(0.0, 1.1, 0.0))
            if found.size() >= 3:
                p3 = ctrl.to_local(found[2].global_position + Vector3(0.0, 1.1, 0.0))
        pts.append_array([p1, p2, p3])
        for seg in 3:
            var arr := _build_styled_arrow(1.95 * s, shaft_mat, head_mat, fletch_mat, is_purify, false)
            ctrl.add_child(arr)
            ctrl.arrows.append({"node": arr, "p0": pts[seg], "p1": pts[seg + 1], "delay": float(seg) * 0.22, "dur": 0.22})
            var star := MeshInstance3D.new()
            star.mesh = star_m
            star.material_override = head_mat
            star.position = pts[seg + 1]
            star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(star)
            ctrl.bursts.append({"node": star, "s0": 0.25, "s1": 1.8 if is_purify else 1.35, "delay": 0.20 + float(seg) * 0.22, "dur": 0.55, "spin": 5.0})
            if is_purify:
                # Thanh Tẩy: mỗi điểm nảy bùng cột sáng + vòng thanh tẩy thánh quang!
                var pil := MeshInstance3D.new()
                var pm := CylinderMesh.new()
                pm.top_radius = 0.55
                pm.bottom_radius = 0.85
                pm.height = 5.2
                pm.radial_segments = 14
                pil.mesh = pm
                pil.material_override = ring_mat
                pil.position = Vector3(pts[seg + 1].x, 2.5, pts[seg + 1].z)
                pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(pil)
                ctrl.bursts.append({"node": pil, "s0": 0.2, "s1": 1.25, "delay": 0.21 + float(seg) * 0.22, "dur": 0.62, "spin": 2.6})
    elif mode == "quad_light_pillar":
        # Bốn Mũi Tên Sáng: 4 mũi liên tiếp, mũi cuối gọi cột sáng khổng lồ giáng xuống từ trời!
        for i in 4:
            var arr := _build_styled_arrow((2.45 if i == 3 else 1.75) * s, shaft_mat, head_mat, fletch_mat, i == 3, false)
            ctrl.add_child(arr)
            var xo := (float(i) - 1.5) * 0.35
            ctrl.arrows.append({"node": arr, "p0": Vector3(xo, 1.15, -0.3), "p1": Vector3(0.0, 1.05, -dist_to_hit), "delay": float(i) * 0.14, "dur": 0.22})
        # Cột sáng giáng xuống từ trời tại mục tiêu sau mũi thứ 4
        var beam_m := CylinderMesh.new()
        beam_m.top_radius = 0.95 * s
        beam_m.bottom_radius = 1.45 * s
        beam_m.height = 11.0
        beam_m.radial_segments = 18
        var beam := MeshInstance3D.new()
        beam.mesh = beam_m
        beam.material_override = head_mat
        beam.position = Vector3(0.0, 5.5, -dist_to_hit)
        beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(beam)
        ctrl.bursts.append({"node": beam, "s0": 0.25, "s1": 1.35, "delay": 0.62, "dur": 0.78, "spin": 2.4})
        var halo := MeshInstance3D.new()
        halo.mesh = _build_ring_mesh(0.9, 2.35, 26)
        halo.material_override = ring_mat
        halo.position = Vector3(0.0, 0.14, -dist_to_hit)
        halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(halo)
        ctrl.bursts.append({"node": halo, "s0": 0.25, "s1": 1.85, "delay": 0.62, "dur": 0.82, "spin": -3.0})
    ctrl.refresh_geoms()
    return ctrl

# 2. MƯA TÊN RƠI TỪ TRỜI XUỐNG VÙNG MỤC TIÊU (spirit:ranger_rain)
#    3 biến thể khác nhau rõ: thorn_rain (gai rừng), dark_rain (tên khói đen + nổ độc), pierce_rain (tên bạc xuyên đất)
class _RangerRainFx extends SkillFxNode:
    var drops: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []
    var ground_rune: Node3D = null

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if ground_rune != null and is_instance_valid(ground_rune):
            ground_rune.rotation.y = t * 0.75
        for d: Dictionary in drops:
            var arrow: Node3D = d["arrow"]
            var impact: Node3D = d["impact"]
            if not is_instance_valid(arrow):
                continue
            var spd := float(d["spd"])
            var cyc := fmod(t * spd + float(d["phase"]), 1.0)
            var p0: Vector3 = d["start"]
            var p1: Vector3 = d["end"]
            if cyc < 0.56:
                var u := cyc / 0.56
                arrow.visible = true
                arrow.position = p0.lerp(p1, u)
                if is_instance_valid(impact):
                    impact.visible = false
            elif cyc < 0.90:
                var u2 := (cyc - 0.56) / 0.34
                arrow.visible = bool(d.get("stick_ground", true))
                arrow.position = p1
                if is_instance_valid(impact):
                    impact.visible = true
                    impact.position = Vector3(p1.x, 0.16, p1.z)
                    impact.scale = Vector3.ONE * lerpf(0.28, float(d["imp_s"]), 1.0 - pow(1.0 - u2, 2.0))
            else:
                arrow.visible = false
                if is_instance_valid(impact):
                    impact.visible = false
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_ranger_rain(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "thorn_rain"))
    var center := at
    if bool(layer.get("aim_enemy", false)):
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 0.8:
            center = hit_pos
        else:
            var enemy := _find_enemy_ahead(parent, at, yaw, 15.0)
            if enemy != null:
                center = enemy.global_position
            else:
                center = at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -5.2)
        center = ground_snap(parent, center)
    var ctrl := _RangerRainFx.new()
    ctrl.lifetime = life if life > 0.0 else (4.2 if mode == "thorn_rain" else 2.8)
    ctrl.grow_time = 0.1
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.84))
    parent.add_child(ctrl)
    ctrl.global_position = center
    ctrl.rotation.y = yaw
    var radius := float(layer.get("radius", 5.2)) * minf(s, 1.35)
    var col2 := Color(str(layer.get("color2", "#F3FFD0")))
    var shaft_mat := _make_fx_mat(color, 0.96, false)
    var head_mat := _make_fx_mat(col2, 0.98, true)
    var fletch_mat := _make_fx_mat(color.lightened(0.25), 0.90, true)
    var imp_mat := _make_fx_mat(col2 if mode == "pierce_rain" else color, 0.92, true)
    ctrl.fade_mats = [
        {"mat": shaft_mat, "alpha": 0.96}, {"mat": head_mat, "alpha": 0.98},
        {"mat": fletch_mat, "alpha": 0.90}, {"mat": imp_mat, "alpha": 0.92},
    ]
    # Vòng mục tiêu dưới đất khác nhau theo từng loại mưa tên
    var rune_q := MeshInstance3D.new()
    rune_q.mesh = _make_ground_quad(radius * 2.2)
    rune_q.material_override = _get_shared_mat("ranger_rain_rune_" + mode, SH_RUNE, {
        "pattern_tex": TEX_RUNE_ARCANE if mode == "thorn_rain" else (TEX_VORONOI if mode == "dark_rain" else TEX_SHOCKWAVE),
        "noise_tex": TEX_FBM, "sides": 6 if mode == "thorn_rain" else (5 if mode == "dark_rain" else 8),
        "procedural_mix": 0.35, "intensity": 1.8, "spin": 0.8 if mode != "dark_rain" else -0.9,
        "distort_strength": 0.05, "fill": 0.16,
    })
    rune_q.position = Vector3(0.0, 0.10, 0.0)
    _set_inst_tint(rune_q, color)
    ctrl.add_child(rune_q)
    ctrl.ground_rune = rune_q
    var count := 28 if mode == "thorn_rain" else (24 if mode == "dark_rain" else 22)
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(mode + str(center.round()))) & 0xFFFF
    var imp_mesh: Mesh
    if mode == "thorn_rain":
        # Hạt mầm nổ gai nhọn trồi lên
        var cone := CylinderMesh.new()
        cone.top_radius = 0.02
        cone.bottom_radius = 0.42
        cone.height = 1.65
        cone.radial_segments = 5
        imp_mesh = cone
    elif mode == "dark_rain":
        # Khối nổ khói độc đen-lục
        var sph := SphereMesh.new()
        sph.radius = 0.72
        sph.height = 1.15
        sph.radial_segments = 10
        imp_mesh = sph
    else:
        # Vòng bạc xung kích xuyên đất
        imp_mesh = _build_ring_mesh(0.28, 0.88, 16)
    for i in count:
        var ang := float(i) * 2.39996
        var r := radius * sqrt(float(i + 1) / float(count))
        var gx := cos(ang) * r
        var gz := sin(ang) * r
        var arrow := _build_styled_arrow(2.15 if mode == "pierce_rain" else 1.85, shaft_mat, head_mat, fletch_mat, mode == "dark_rain", mode == "thorn_rain")
        # Chĩa thẳng xuống đất (đầu -Z hướng xuống -Y)
        arrow.rotation.x = -PI * 0.5 + deg_to_rad(10.0)
        ctrl.add_child(arrow)
        var imp := MeshInstance3D.new()
        imp.mesh = imp_mesh
        imp.material_override = imp_mat
        imp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(imp)
        ctrl.drops.append({
            "arrow": arrow, "impact": imp,
            "start": Vector3(gx + rng.randf_range(-0.5, 0.5), 11.5 + rng.randf_range(0.0, 2.5), gz - 1.6),
            "end": Vector3(gx, 0.55 if mode == "pierce_rain" else 0.42, gz),
            "spd": rng.randf_range(1.15, 1.75),
            "phase": rng.randf(),
            "imp_s": 1.35 if mode == "thorn_rain" else (1.45 if mode == "dark_rain" else 1.55),
            "stick_ground": mode != "dark_rain",
        })
    if mode == "thorn_rain":
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.38, "shape": "ring", "radius": radius * 0.9, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.2, "vel_max": 3.6, "pos": Vector3(0, 0.3, 0)}, col2))
    elif mode == "dark_rain":
        ctrl.add_child(_make_cpu_particles({"amount": 36, "lifetime": 1.05, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.58, "size": 1.35, "shape": "ring", "radius": radius * 0.9, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 45.0, "vel_min": 0.8, "vel_max": 2.4, "pos": Vector3(0, 0.45, 0)}, Color("#4A1E6E")))
    else:
        ctrl.add_child(_make_cpu_particles({"amount": 30, "lifetime": 0.7, "one_shot": false, "tex": K_SPARK_01, "size": 0.34, "shape": "ring", "radius": radius * 0.9, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 30.0, "vel_min": 2.5, "vel_max": 6.5, "pos": Vector3(0, 0.25, 0)}, col2))
    ctrl.refresh_geoms()
    return ctrl

# 3. CÁC BẪY RÕ VẬT THỂ TRÊN ĐẤT + KÍCH HOẠT KHÁC NHAU (spirit:ranger_trap)
#    hunting_net (Lưới Săn), rune_bomb (Bẫy Rune Nổ), roll_traps (Lăn Né Rải Bẫy),
#    rune_chain_grid (Lưới Rune Dây Chuyền), poison_trap (Bẫy Độc hàm sắt + khói độc), thorn_pillar (Cột Gai)
class _RangerTrapFx extends SkillFxNode:
    var mode := "hunting_net"
    var net_root: Node3D = null
    var mines: Array[Dictionary] = []
    var spikes: Array[Dictionary] = []
    var jaw_l: Node3D = null
    var jaw_r: Node3D = null
    var gas_puffs: Array[Dictionary] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if mode == "hunting_net" and net_root != null and is_instance_valid(net_root):
            # Lưới bay từ cao (y=3.4) chụp xuống đất (y=0.18) rồi siết chặt vào tâm
            var drop_u := clampf(t / 0.26, 0.0, 1.0)
            var eased := 1.0 - pow(1.0 - drop_u, 2.5)
            net_root.position.y = lerpf(3.2, 0.16, eased)
            var cinch := 1.0 - clampf((t - 0.26) / 0.35, 0.0, 1.0) * 0.18
            net_root.scale = Vector3(cinch, 1.0, cinch)
        for m: Dictionary in mines:
            var disc: Node3D = m["disc"]
            var blast: Node3D = m["blast"]
            if not is_instance_valid(disc):
                continue
            var lt := t - float(m["delay"])
            if lt < 0.0:
                disc.visible = false
                if is_instance_valid(blast):
                    blast.visible = false
                continue
            disc.visible = true
            disc.rotation.y = lt * 1.8
            var period := float(m.get("period", 1.15))
            var phase := fmod(lt, period)
            if is_instance_valid(blast):
                if phase >= period * 0.55 and phase <= period * 0.92:
                    blast.visible = true
                    var bu := (phase - period * 0.55) / (period * 0.37)
                    blast.scale = Vector3.ONE * lerpf(0.35, float(m.get("blast_s", 2.2)), 1.0 - pow(1.0 - bu, 2.0))
                else:
                    blast.visible = false
        for sp: Dictionary in spikes:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(sp["delay"])
            if lt < 0.0:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / 0.22, 0.0, 1.0)
            var eased := 1.0 - pow(1.0 - u, 3.0)
            node.position.y = lerpf(-1.2, float(sp["h"]) * 0.45, eased)
            node.scale = Vector3(1.0, lerpf(0.2, 1.0, eased), 1.0)
        if mode == "poison_trap":
            var snap_u := clampf((t - 0.18) / 0.14, 0.0, 1.0)
            if jaw_l != null and is_instance_valid(jaw_l):
                jaw_l.rotation.z = lerpf(deg_to_rad(-65.0), deg_to_rad(-14.0), snap_u)
            if jaw_r != null and is_instance_valid(jaw_r):
                jaw_r.rotation.z = lerpf(deg_to_rad(65.0), deg_to_rad(14.0), snap_u)
            for gp: Dictionary in gas_puffs:
                var pn: Node3D = gp["node"]
                if not is_instance_valid(pn):
                    continue
                var lt := t - 0.24
                if lt < 0.0:
                    pn.visible = false
                    continue
                pn.visible = true
                var gu := 1.0 - pow(1.0 - clampf(lt / 0.65, 0.0, 1.0), 2.0)
                var ang := float(gp["ang"]) + lt * 0.6
                var r := float(gp["r"]) * gu
                pn.position = Vector3(cos(ang) * r, 0.45 + float(gp["y"]) * gu + sin(lt * 2.5 + float(gp["ang"])) * 0.15, sin(ang) * r)
                pn.scale = Vector3.ONE * float(gp["size"]) * lerpf(0.2, 1.0, gu)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_ranger_trap(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "hunting_net"))
    var center := at
    if bool(layer.get("aim_enemy", false)):
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 0.6:
            center = hit_pos
        else:
            var en := _find_enemy_ahead(parent, at, yaw, 12.0)
            if en != null:
                center = en.global_position
            else:
                center = at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -3.5)
        center = ground_snap(parent, center)
    var ctrl := _RangerTrapFx.new()
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (2.4 if mode == "hunting_net" else 4.2)
    ctrl.grow_time = 0.04
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.84))
    parent.add_child(ctrl)
    ctrl.global_position = center
    ctrl.rotation.y = yaw
    var col2 := Color(str(layer.get("color2", "#F3FFD0")))
    var rope_mat := _make_fx_mat(color, 0.95, false)
    var glow_mat := _make_fx_mat(col2, 0.94, true)
    var iron_mat := StandardMaterial3D.new()
    iron_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    iron_mat.albedo_color = Color("#464D58")
    iron_mat.metallic = 0.6
    iron_mat.roughness = 0.45
    iron_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ctrl.fade_mats = [
        {"mat": rope_mat, "alpha": 0.95}, {"mat": glow_mat, "alpha": 0.94}, {"mat": iron_mat, "alpha": 0.96},
    ]
    if mode == "hunting_net":
        # Lưới Săn: mạng lưới dây đan chéo 5x5 + 4 quả tạ góc chụp xuống trói chặt địch
        var rad := 2.75 * s
        var net := Node3D.new()
        ctrl.add_child(net)
        ctrl.net_root = net
        for i in range(-2, 3):
            var off := float(i) * (rad * 0.44)
            var span := sqrt(maxf(0.2, rad * rad - off * off))
            _add_vine_segment(net, Vector3(-span, 0.14, off), Vector3(span, 0.14, off), 0.065, rope_mat)
            _add_vine_segment(net, Vector3(off, 0.14, -span), Vector3(off, 0.14, span), 0.065, rope_mat)
        # Vòng viền lưới + 4 cọc nặng sắt ở 4 góc
        var rim := MeshInstance3D.new()
        rim.mesh = _build_ring_mesh(rad * 0.92, rad * 1.04, 24)
        rim.material_override = glow_mat
        rim.position.y = 0.14
        rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        net.add_child(rim)
        var weight_m := SphereMesh.new()
        weight_m.radius = 0.24
        weight_m.height = 0.36
        for k in 4:
            var a := float(k) * PI * 0.5 + PI * 0.25
            var wt := MeshInstance3D.new()
            wt.mesh = weight_m
            wt.material_override = iron_mat
            wt.position = Vector3(cos(a) * rad, 0.18, sin(a) * rad)
            wt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            net.add_child(wt)
    elif mode == "rune_bomb" or mode == "roll_traps" or mode == "rune_chain_grid":
        # Bẫy Rune vật lý 3D trên đất (đĩa đá khắc phù văn + lõi pha lê nhô lên + vòng nổ định kỳ)
        var positions: Array[Vector3] = []
        var delays: Array[float] = []
        if mode == "rune_bomb":
            positions = [Vector3.ZERO, Vector3(-1.4, 0.0, -1.1), Vector3(1.4, 0.0, 1.1)]
            delays = [0.0, 0.12, 0.24]
        elif mode == "roll_traps":
            positions = [Vector3(0.0, 0.0, 0.2), Vector3(0.0, 0.0, -2.1), Vector3(0.0, 0.0, -4.4)]
            delays = [0.04, 0.18, 0.34]
        else:
            # Lưới Rune Dây Chuyền: 1 tâm + 6 đỉnh lục giác bán kính 4.5m nối nhau bằng tia năng lượng!
            positions.append(Vector3.ZERO)
            delays.append(0.0)
            for k in 6:
                var a := float(k) * TAU / 6.0
                positions.append(Vector3(cos(a) * 4.4, 0.0, sin(a) * 4.4))
                delays.append(0.08 + float(k) * 0.09)
            for k in 6:
                var pa: Vector3 = positions[k + 1]
                var pb: Vector3 = positions[((k + 1) % 6) + 1]
                _add_vine_segment(ctrl, Vector3(0.0, 0.22, 0.0), pa + Vector3(0.0, 0.22, 0.0), 0.075, glow_mat)
                _add_vine_segment(ctrl, pa + Vector3(0.0, 0.22, 0.0), pb + Vector3(0.0, 0.22, 0.0), 0.065, rope_mat)
        var custom_mine := _load_custom_vfx_mesh(GLB_RANGER_MINE)
        var ranger_sh := _get_shared_mat("custom_ranger_nature_sh", SH_RANGER_NATURE_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.30, "vein_glow": 0.36, "rim_power": 2.1, "rim_glow": 0.52,
            "shimmer_speed": 3.6, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.24,
        })
        var disc_m := CylinderMesh.new()
        disc_m.top_radius = 0.82
        disc_m.bottom_radius = 0.96
        disc_m.height = 0.16
        disc_m.radial_segments = 6
        var core_m := PrismMesh.new()
        core_m.size = Vector3(0.45, 0.72, 0.45)
        var blast_m := SphereMesh.new()
        blast_m.radius = 0.85
        blast_m.height = 1.4
        blast_m.radial_segments = 12
        for idx in positions.size():
            var mp: Vector3 = positions[idx]
            var holder := Node3D.new()
            holder.position = mp + Vector3(0.0, 0.06, 0.0)
            ctrl.add_child(holder)
            if custom_mine != null:
                var m_mi := MeshInstance3D.new()
                m_mi.mesh = custom_mine
                m_mi.scale = Vector3(1.18, 1.25, 1.18) * s
                m_mi.material_override = ranger_sh
                m_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(m_mi, color)
                holder.add_child(m_mi)
            else:
                var disc := MeshInstance3D.new()
                disc.mesh = disc_m
                disc.material_override = iron_mat
                disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                holder.add_child(disc)
                var core := MeshInstance3D.new()
                core.mesh = core_m
                core.material_override = glow_mat
                core.position.y = 0.42
                core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                holder.add_child(core)
            var rune_ring := MeshInstance3D.new()
            rune_ring.mesh = _build_ring_mesh(0.92, 1.32, 18)
            rune_ring.material_override = glow_mat
            rune_ring.position.y = 0.05
            rune_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(rune_ring)
            var blast := MeshInstance3D.new()
            blast.mesh = blast_m
            blast.material_override = rope_mat
            blast.position = mp + Vector3(0.0, 0.55, 0.0)
            blast.visible = false
            blast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(blast)
            ctrl.mines.append({
                "disc": holder, "blast": blast, "delay": delays[idx],
                "period": 0.95 if mode == "rune_chain_grid" else 1.25,
                "blast_s": 2.4 if mode == "rune_chain_grid" else 1.95,
            })
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.85, "one_shot": false, "tex": K_SPARK_01, "size": 0.36, "shape": "ring", "radius": 4.2 if mode == "rune_chain_grid" else 2.4, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.2, "vel_max": 3.8, "pos": Vector3(0, 0.3, 0)}, col2))
    elif mode == "poison_trap":
        # Bẫy Độc (ranger_wave14_active_2): hàm bẫy sắt răng cưa 3D điêu khắc sập lại + bình độc vỡ tung ra đám mây độc
        var base_ring := MeshInstance3D.new()
        base_ring.mesh = _build_ring_mesh(0.85, 1.22, 16)
        base_ring.material_override = iron_mat
        base_ring.position.y = 0.09
        base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(base_ring)
        var custom_jaw := _load_custom_vfx_mesh(GLB_RANGER_BEAR_JAW)
        var ranger_sh := _get_shared_mat("custom_ranger_nature_sh", SH_RANGER_NATURE_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.28, "vein_glow": 0.34, "rim_power": 2.1, "rim_glow": 0.50,
            "shimmer_speed": 3.6, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.22,
        })
        var tooth_m := CylinderMesh.new()
        tooth_m.top_radius = 0.02
        tooth_m.bottom_radius = 0.10
        tooth_m.height = 0.42
        tooth_m.radial_segments = 4
        for side_i in 2:
            var sgn := -1.0 if side_i == 0 else 1.0
            var jaw := Node3D.new()
            jaw.position = Vector3(sgn * 0.28, 0.14, 0.0)
            ctrl.add_child(jaw)
            if custom_jaw != null:
                var jmi := MeshInstance3D.new()
                jmi.mesh = custom_jaw
                jmi.scale = Vector3(sgn * 1.42, 1.42, 1.42) * s
                jmi.material_override = ranger_sh
                jmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(jmi, color)
                jaw.add_child(jmi)
            else:
                var bar := MeshInstance3D.new()
                var bm := BoxMesh.new()
                bm.size = Vector3(0.22, 0.14, 1.55)
                bar.mesh = bm
                bar.material_override = iron_mat
                bar.position = Vector3(sgn * 0.42, 0.0, 0.0)
                bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                jaw.add_child(bar)
                for tk in 4:
                    var th := MeshInstance3D.new()
                    th.mesh = tooth_m
                    th.material_override = glow_mat
                    th.position = Vector3(sgn * 0.42, 0.25, -0.56 + float(tk) * 0.37)
                    th.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    jaw.add_child(th)
            if side_i == 0:
                ctrl.jaw_l = jaw
            else:
                ctrl.jaw_r = jaw
        var gas_mat := _make_fx_mat(color, 0.62, false)
        ctrl.fade_mats.append({"mat": gas_mat, "alpha": 0.62})
        var pm := SphereMesh.new()
        pm.radius = 0.85
        pm.height = 1.25
        pm.radial_segments = 10
        for i in 8:
            var pn := MeshInstance3D.new()
            pn.mesh = pm
            pn.material_override = gas_mat
            pn.visible = false
            pn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(pn)
            ctrl.gas_puffs.append({"node": pn, "ang": float(i) * TAU / 8.0, "r": 1.45 + float(i % 2) * 1.15, "y": 0.45 + float(i % 2) * 0.45, "size": 0.9 + float(i % 3) * 0.22})
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 1.1, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.56, "size": 1.25, "shape": "ring", "radius": 2.9, "inner_radius": 0.3, "direction": Vector3.UP, "spread": 40.0, "vel_min": 0.7, "vel_max": 1.9, "pos": Vector3(0, 0.35, 0)}, color))
    elif mode == "thorn_pillar":
        # Cột Gai (ranger_wave14_active_5): đĩa hạt gai + 7 cột gai gỗ-rêu nhọn đâm vút từ đất lên trời!
        var seed_ring := MeshInstance3D.new()
        seed_ring.mesh = _build_ring_mesh(1.1, 2.75, 22)
        seed_ring.material_override = glow_mat
        seed_ring.position.y = 0.09
        seed_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(seed_ring)
        var bark_mat := StandardMaterial3D.new()
        bark_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        bark_mat.albedo_color = Color("#5A3E24")
        bark_mat.emission_enabled = true
        bark_mat.emission = color
        bark_mat.emission_energy_multiplier = 0.32
        bark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        ctrl.fade_mats.append({"mat": bark_mat, "alpha": 0.96})
        var custom_thorn := _load_custom_vfx_mesh(GLB_RANGER_THORN_SPIRE)
        var ranger_sh := _get_shared_mat("custom_ranger_nature_sh", SH_RANGER_NATURE_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.26, "vein_glow": 0.34, "rim_power": 2.1, "rim_glow": 0.48,
            "shimmer_speed": 3.4, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.22,
        })
        for i in 7:
            var is_center := i == 0
            var ang := float(i - 1) * TAU / 6.0
            var rad := 0.0 if is_center else 1.75 * s
            var h := (3.5 if is_center else 2.45 + float(i % 2) * 0.55) * s
            var sp := Node3D.new()
            sp.position = Vector3(cos(ang) * rad, -1.2, sin(ang) * rad)
            if not is_center:
                sp.rotation = Vector3(sin(ang) * 0.22, -ang, -cos(ang) * 0.22)
            if custom_thorn != null:
                var smi := MeshInstance3D.new()
                smi.mesh = custom_thorn
                var w_rad := 1.45 if is_center else 1.12
                smi.scale = Vector3(w_rad, h, w_rad)
                smi.position.y = -h * 0.45
                smi.material_override = ranger_sh
                smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(smi, color)
                sp.add_child(smi)
            else:
                var smi := MeshInstance3D.new()
                var cm := CylinderMesh.new()
                cm.top_radius = 0.03
                cm.bottom_radius = 0.38 if is_center else 0.28
                cm.height = h
                cm.radial_segments = 5
                smi.mesh = cm
                smi.material_override = bark_mat if i % 2 == 0 else rope_mat
                smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                sp.add_child(smi)
            ctrl.add_child(sp)
            ctrl.spikes.append({"node": sp, "h": h, "delay": 0.04 + float(i) * 0.045})
    elif mode == "root_trap":
        # Bẫy Rễ (root_trap): vòng bẫy xanh trên đất + 8 cột rễ gai 3D điêu khắc trồi lên ôm chặt vào tâm!
        var root_ring := MeshInstance3D.new()
        root_ring.mesh = _build_ring_mesh(1.35, 2.85, 24)
        root_ring.material_override = glow_mat
        root_ring.position.y = 0.09
        root_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(root_ring)
        var bark_mat := StandardMaterial3D.new()
        bark_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        bark_mat.albedo_color = Color("#5A3E24")
        bark_mat.emission_enabled = true
        bark_mat.emission = color
        bark_mat.emission_energy_multiplier = 0.38
        bark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        ctrl.fade_mats.append({"mat": bark_mat, "alpha": 0.96})
        var custom_thorn := _load_custom_vfx_mesh(GLB_RANGER_THORN_SPIRE)
        var ranger_sh := _get_shared_mat("custom_ranger_nature_sh", SH_RANGER_NATURE_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.26, "vein_glow": 0.34, "rim_power": 2.1, "rim_glow": 0.48,
            "shimmer_speed": 3.4, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.22,
        })
        for i in 8:
            var ang := float(i) * TAU / 8.0
            var rad := 2.25 * s
            var h := (2.15 + float(i % 2) * 0.45) * s
            var rt := Node3D.new()
            rt.position = Vector3(cos(ang) * rad, -1.0, sin(ang) * rad)
            rt.rotation = Vector3(-sin(ang) * 0.42, -ang, cos(ang) * 0.42)
            if custom_thorn != null:
                var rmi := MeshInstance3D.new()
                rmi.mesh = custom_thorn
                rmi.scale = Vector3(1.05, h, 1.05)
                rmi.position.y = -h * 0.45
                rmi.material_override = ranger_sh
                rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(rmi, color)
                rt.add_child(rmi)
            else:
                var rmi := MeshInstance3D.new()
                var cm := CylinderMesh.new()
                cm.top_radius = 0.05
                cm.bottom_radius = 0.26
                cm.height = h
                cm.radial_segments = 6
                rmi.mesh = cm
                rmi.material_override = bark_mat if i % 2 == 0 else rope_mat
                rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                rt.add_child(rmi)
            ctrl.add_child(rt)
            ctrl.spikes.append({"node": rt, "h": h, "delay": 0.04 + float(i) * 0.035})
    ctrl.refresh_geoms()
    return ctrl

const TOAD_MODEL_PATH := "res://assets/summons/toad.glb"
const EAGLE_MODEL_PATH := "res://assets/summons/eagle.glb"

# 4. LINH THÚ XẠ THỦ: ĐẠI BÀNG, DIỀU HÂU, CÓC ĐỘC, SÓI, NAI, VUA NAI, ĐÀN THÚ, HỢP THỂ THÚ THẦN (spirit:ranger_beast)
class _RangerBeastFx extends SkillFxNode:
    var mode := "spirit_eagle"
    var main_pivot: Node3D = null
    var summon_anim_player: AnimationPlayer = null
    var summon_anim_state := ""
    var summon_anim_map: Dictionary = {}
    var base_pivot_scale := Vector3.ONE
    var toad_facing_inited := false
    var trail_sources: Array[Node3D] = []
    var trail_histories: Array = []
    var trail_mesh: ImmediateMesh = null
    var trail_widths: Array[float] = [0.22, 0.22, 0.28]
    var movers: Array[Dictionary] = []
    var spit_orbs: Array[Dictionary] = []
    var follow_ref: WeakRef = null
    var follow_offset := Vector3.ZERO
    var follow_time := 999.0
    var dash_dir := Vector3.FORWARD
    var dash_speed := 0.0
    var fade_mats: Array[Dictionary] = []
    var prev_world := Vector3.ZERO
    var aura_rings: Array[Node3D] = []

    func _find_nearest_enemy_world(max_d: float = 14.0) -> Node3D:
        if not is_inside_tree():
            return null
        var best: Node3D = null
        var best_sq := max_d * max_d
        var my_pos := global_position
        for e in get_tree().get_nodes_in_group("prototype_enemies"):
            if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                var sq := (e as Node3D).global_position.distance_squared_to(my_pos)
                if sq < best_sq:
                    best_sq = sq
                    best = e as Node3D
        return best

    func _set_toad_anim(state_key: String, loop: bool, speed: float = 1.0) -> void:
        if summon_anim_player == null or not is_instance_valid(summon_anim_player):
            return
        if summon_anim_state == state_key and summon_anim_player.is_playing():
            return
        var anim_name: String = str(summon_anim_map.get(state_key, ""))
        if anim_name.is_empty():
            return
        var anim_res := summon_anim_player.get_animation(anim_name)
        if anim_res != null:
            anim_res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
        summon_anim_player.speed_scale = speed
        summon_anim_player.play(anim_name, 0.12)
        summon_anim_state = state_key

    func _update_eagle_trails(out_a: float) -> void:
        if trail_mesh == null or trail_sources.is_empty():
            return
        trail_mesh.clear_surfaces()
        for i in trail_sources.size():
            var src: Node3D = trail_sources[i]
            if not is_instance_valid(src):
                continue
            var hist: Array = trail_histories[i]
            var pt: Vector3 = to_local(src.global_position)
            if hist.is_empty() or (hist[hist.size() - 1] as Vector3).distance_squared_to(pt) > 0.002:
                hist.append(pt)
                if hist.size() > 22:
                    hist.pop_front()
            if hist.size() < 2:
                continue
            var base_w := trail_widths[i] if i < trail_widths.size() else 0.22
            trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
            var count := hist.size()
            for j in count:
                var frac := float(j) / float(count - 1)
                var p: Vector3 = hist[j]
                var tangent: Vector3 = ((hist[j + 1] as Vector3) - p) if j < count - 1 else (p - (hist[j - 1] as Vector3))
                if tangent.length_squared() < 0.0001:
                    tangent = Vector3.FORWARD
                var side := tangent.normalized().cross(Vector3.UP)
                if side.length_squared() < 0.001:
                    side = Vector3.RIGHT
                side = side.normalized() * (base_w * frac)
                var a := pow(frac, 1.35) * 0.92 * out_a
                var col := Color(0.28, 0.96, 0.62, a).lerp(Color(0.95, 1.0, 0.97, a), frac)
                trail_mesh.surface_set_color(col)
                trail_mesh.surface_add_vertex(p - side)
                trail_mesh.surface_set_color(col)
                trail_mesh.surface_add_vertex(p + side)
            trail_mesh.surface_end()

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if mode == "spirit_eagle":
            if main_pivot != null and is_instance_valid(main_pivot):
                # Bay lượn vòng rộng trên không rồi bổ nhào xuống quái (luôn nổi bật phía trên, không chìm vào hình nộm)
                var ang := 1.15 + t * 1.85
                var r := 2.22
                var dive_cycle := fmod(t, 1.85)
                var dive := 0.0
                var dive_slope := 0.0
                if dive_cycle > 0.55 and dive_cycle < 1.32:
                    var u := (dive_cycle - 0.55) / 0.77
                    dive = sin(u * PI)
                    dive_slope = cos(u * PI)
                var y := 3.62 - dive * 1.18
                var rad := r * (1.0 - dive * 0.42)
                var pos := Vector3(cos(ang) * rad, y, sin(ang) * rad)
                main_pivot.position = pos
                main_pivot.scale = base_pivot_scale * maxf(0.05, out_a)
                var tan_v := Vector3(-sin(ang), -dive_slope * 0.48, cos(ang)).normalized()
                if absf(tan_v.dot(Vector3.UP)) < 0.98:
                    main_pivot.look_at(main_pivot.global_position + global_transform.basis * tan_v, Vector3.UP)
                    # Nghiêng cánh tự nhiên khi lượn vòng để camera thấy rõ cả sải cánh rộng
                    main_pivot.rotate_object_local(Vector3.FORWARD, -0.26 - dive * 0.14)
            _update_eagle_trails(out_a)
        elif mode == "companion_hawk":
            if main_pivot != null and is_instance_valid(main_pivot):
                var orbit_spd := 2.8
                var ang := t * orbit_spd
                var r := 1.45
                # Nhịp sà xuống mổ mục tiêu định kỳ
                var dive_cycle := fmod(t, 1.35)
                var dive := 0.0
                var dive_slope := 0.0
                if dive_cycle > 0.75 and dive_cycle < 1.2:
                    var u := (dive_cycle - 0.75) / 0.45
                    dive = sin(u * PI)
                    dive_slope = cos(u * PI)
                var y := 3.1 - dive * 1.85
                var pos := Vector3(cos(ang) * r * (1.0 - dive * 0.65), y, sin(ang) * r * (1.0 - dive * 0.65))
                main_pivot.position = pos
                main_pivot.scale = base_pivot_scale * maxf(0.05, out_a)
                var tan_v := Vector3(-sin(ang), -dive_slope * 0.35, cos(ang)).normalized()
                if absf(tan_v.dot(Vector3.UP)) < 0.98:
                    main_pivot.look_at(main_pivot.global_position + global_transform.basis * tan_v, Vector3.UP)
                    main_pivot.rotate_object_local(Vector3.FORWARD, -0.22 - dive * 0.10)
        elif mode == "giant_toad":
            if main_pivot != null and is_instance_valid(main_pivot):
                main_pivot.position.y = 0.0
                main_pivot.scale = base_pivot_scale * maxf(0.05, out_a)
                var move_d := global_position - prev_world
                move_d.y = 0.0
                var move_speed := move_d.length() / maxf(delta, 0.001)
                var enemy := _find_nearest_enemy_world(14.0)
                if move_speed > 0.35 and move_d.length_squared() > 0.0001:
                    var look_dir := move_d.normalized()
                    main_pivot.look_at(main_pivot.global_position + look_dir, Vector3.UP)
                    toad_facing_inited = true
                elif enemy != null:
                    var to_e := enemy.global_position - main_pivot.global_position
                    to_e.y = 0.0
                    if to_e.length_squared() > 0.01:
                        main_pivot.look_at(main_pivot.global_position + to_e.normalized(), Vector3.UP)
                        toad_facing_inited = true
                elif not toad_facing_inited:
                    main_pivot.rotation = Vector3(0.0, deg_to_rad(32.0), 0.0)
                    toad_facing_inited = true
                prev_world = global_position
                # Phát Jump khi di chuyển/nhảy tới quái, Attack khi phun độc, Idle lúc đứng
                if move_speed > 0.35:
                    _set_toad_anim("Jump", true, 1.25)
                else:
                    var cyc := fmod(t, 1.55)
                    if cyc >= 0.35 and cyc < 1.10:
                        _set_toad_anim("Attack", true, 1.05)
                    else:
                        _set_toad_anim("Idle", true, 1.0)
                # 4 tia nọc phun định kỳ từ miệng cóc hướng thẳng tới quái (−Z của main_pivot)
                var fwd_local := main_pivot.transform.basis * Vector3.FORWARD
                var right_local := main_pivot.transform.basis * Vector3.RIGHT
                var mouth_local := fwd_local * 1.45 + Vector3(0.0, 1.15, 0.0)
                var target_dist := 3.4
                if enemy != null:
                    var en_loc := to_local(enemy.global_position)
                    target_dist = clampf(Vector2(en_loc.x, en_loc.z).length(), 1.8, 5.0)
                for sp: Dictionary in spit_orbs:
                    var orb: Node3D = sp["node"]
                    if not is_instance_valid(orb):
                        continue
                    var ocyc := fmod(t * 1.15 + float(sp["phase"]), 1.0)
                    if ocyc < 0.55:
                        var u := ocyc / 0.55
                        orb.visible = true
                        var spread_x := float(sp["spread"])
                        var p1 := fwd_local * target_dist + right_local * spread_x + Vector3(0.0, 0.55, 0.0)
                        var p := mouth_local.lerp(p1, u)
                        p.y += sin(u * PI) * 0.95
                        orb.position = p
                        orb.scale = Vector3.ONE * lerpf(0.65, 1.25, u)
                    else:
                        orb.visible = false
        elif mode == "spirit_wolf_summon" or mode == "stag_king":
            if main_pivot != null and is_instance_valid(main_pivot):
                var r := 1.45 if mode == "spirit_wolf_summon" else 1.75
                var spd := 2.4 if mode == "spirit_wolf_summon" else 1.75
                var ang := t * spd
                var local_p := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
                main_pivot.position = local_p
                var tan_v := Vector3(-sin(ang), 0.0, cos(ang))
                main_pivot.look_at(main_pivot.global_position + global_transform.basis * tan_v, Vector3.UP)
        elif mode == "wolf_pack_surround":
            for mv: Dictionary in movers:
                var node: Node3D = mv["node"]
                if not is_instance_valid(node):
                    continue
                var ang := float(mv["ang0"]) + t * float(mv["spd"])
                var r := float(mv["r"])
                node.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
                var tan_v := Vector3(-sin(ang), 0.0, cos(ang)) * (1.0 if float(mv["spd"]) >= 0.0 else -1.0)
                node.look_at(node.global_position + global_transform.basis * tan_v, Vector3.UP)
        elif mode == "deer_dash" or mode == "stag_mount_dash" or mode == "beast_god_form":
            if follow_ref != null and t <= follow_time:
                var host := follow_ref.get_ref() as Node3D
                if host != null and is_instance_valid(host) and host.is_inside_tree():
                    var desired := host.global_position + Basis(Vector3.UP, host.rotation.y) * follow_offset
                    global_position = global_position.lerp(desired, clampf(16.0 * delta, 0.0, 1.0))
                    rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
                    dash_dir = Basis(Vector3.UP, rotation.y) * Vector3.FORWARD
            elif dash_speed > 0.0:
                global_position += dash_dir * dash_speed * delta
            for ar: Node3D in aura_rings:
                if is_instance_valid(ar):
                    ar.rotation.y = t * 2.2
        elif mode == "wild_stampede" or mode == "wild_hunt_pack" or mode == "spirit_wolf_strike":
            for mv: Dictionary in movers:
                var node: Node3D = mv["node"]
                if not is_instance_valid(node):
                    continue
                var lt := t - float(mv["delay"])
                if lt < 0.0:
                    node.visible = false
                    continue
                node.visible = true
                var p0: Vector3 = mv["p0"]
                var dir: Vector3 = mv["dir"]
                var spd := float(mv["spd"])
                node.position = p0 + dir * spd * lt
                node.look_at(node.global_position + global_transform.basis * dir, Vector3.UP)
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _find_summon_anim_player(model: Node) -> AnimationPlayer:
    var players := model.find_children("*", "AnimationPlayer", true, false)
    if players.is_empty():
        return null
    return players[0] as AnimationPlayer

static func _resolve_summon_anim(player: AnimationPlayer, target: String) -> String:
    if player == null:
        return ""
    var want := target.to_lower()
    var anims := player.get_animation_list()
    for an in anims:
        var s := String(an)
        var sl := s.to_lower()
        if sl == want or sl.ends_with("|" + want) or sl.ends_with("_" + want):
            return s
    for an in anims:
        var s := String(an)
        if want in s.to_lower():
            return s
    return String(anims[0]) if not anims.is_empty() else ""

static func _style_summon_eagle(model: Node3D, albedo_tint: Color, emission_col: Color, emission_energy: float,
        rim_col: Color, rim_intensity: float, rim_body_alpha: float) -> void:
    var rim := ShaderMaterial.new()
    rim.shader = SPIRIT_SHADER
    rim.set_shader_parameter("noise_tex", TEX_FBM)
    rim.set_shader_parameter("intensity", rim_intensity)
    rim.set_shader_parameter("body_alpha", rim_body_alpha)
    rim.set_shader_parameter("rim_power", 2.15)
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if mi.mesh == null:
            continue
        for si in mi.mesh.get_surface_count():
            var src_mat := mi.get_active_material(si)
            var mat := (src_mat.duplicate() as StandardMaterial3D) if src_mat is StandardMaterial3D else StandardMaterial3D.new()
            mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
            mat.albedo_color = albedo_tint
            mat.roughness = 0.62
            mat.emission_enabled = true
            mat.emission = emission_col
            if mat.albedo_texture != null:
                mat.emission_texture = mat.albedo_texture
                mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
            mat.emission_energy_multiplier = emission_energy
            mat.next_pass = rim
            mi.set_surface_override_material(si, mat)
        mi.set_instance_shader_parameter("tint", rim_col)
        mi.set_instance_shader_parameter("progress", 0.0)

static func _attach_eagle_trails(model: Node3D) -> Array[Node3D]:
    var trails: Array[Node3D] = []
    var skel: Skeleton3D = null
    var skels := model.find_children("*", "Skeleton3D", true, false)
    if not skels.is_empty():
        skel = skels[0] as Skeleton3D
    var specs := [
        ["w_feather.002.L", Vector3(-1.42, 0.0, 0.05)],
        ["w_feather.002.R", Vector3(1.42, 0.0, 0.05)],
        ["t_feather.R", Vector3(0.0, -0.08, 0.92)],
    ]
    for sp: Array in specs:
        var bname: String = str(sp[0])
        if skel != null and skel.find_bone(bname) >= 0:
            var ba := BoneAttachment3D.new()
            ba.bone_name = bname
            skel.add_child(ba)
            trails.append(ba)
        else:
            var m := Node3D.new()
            m.position = sp[1]
            model.add_child(m)
            trails.append(m)
    return trails

static func _style_summon_toad(model: Node3D, rim_col: Color) -> void:
    var rim := ShaderMaterial.new()
    rim.shader = SPIRIT_SHADER
    rim.set_shader_parameter("noise_tex", TEX_FBM)
    rim.set_shader_parameter("intensity", 0.62)
    rim.set_shader_parameter("body_alpha", 0.0)
    rim.set_shader_parameter("rim_power", 2.7)
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if mi.mesh == null:
            continue
        for si in mi.mesh.get_surface_count():
            var src_mat := mi.get_active_material(si)
            var mname := src_mat.resource_name.to_lower() if src_mat != null else ""
            var mat := (src_mat.duplicate() as StandardMaterial3D) if src_mat is StandardMaterial3D else StandardMaterial3D.new()
            mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
            if "green" in mname or si == 0:
                mat.albedo_color = Color("#186A20")
                mat.roughness = 0.56
                mat.emission_enabled = true
                mat.emission = Color("#1E7E24")
                mat.emission_energy_multiplier = 0.14
                mat.next_pass = rim
            elif "yellow" in mname or si == 1:
                mat.albedo_color = Color("#B6EE3A")
                mat.roughness = 0.52
                mat.emission_enabled = true
                mat.emission = Color("#9BE030")
                mat.emission_energy_multiplier = 0.24
                mat.next_pass = rim
            elif "red" in mname or si == 2:
                mat.albedo_color = Color("#FFB01E")
                mat.roughness = 0.30
                mat.emission_enabled = true
                mat.emission = Color("#FFAE22")
                mat.emission_energy_multiplier = 0.65
            else:
                mat.albedo_color = Color("#14061E")
                mat.roughness = 0.18
            mi.set_surface_override_material(si, mat)
        mi.set_instance_shader_parameter("tint", rim_col)
        mi.set_instance_shader_parameter("progress", 0.0)

static func _spawn_ranger_beast(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "spirit_eagle"))
    var ctrl := _RangerBeastFx.new()
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (10.0 if mode == "beast_god_form" else 2.6)
    ctrl.grow_time = 0.14
    ctrl.start_scale = 0.78
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.85))
    parent.add_child(ctrl)
    var spawn_pos := at
    if mode == "wolf_pack_surround" and hit_pos.is_finite() and hit_pos.distance_to(at) > 0.6:
        spawn_pos = hit_pos
    ctrl.global_position = spawn_pos
    ctrl.rotation.y = yaw
    ctrl.prev_world = spawn_pos
    var col2 := Color(str(layer.get("color2", "#FFF4B8")))
    if mode == "spirit_eagle":
        var pivot := Node3D.new()
        ctrl.add_child(pivot)
        ctrl.main_pivot = pivot
        ctrl.base_pivot_scale = Vector3.ONE * (1.45 * minf(s, 1.25))
        pivot.scale = ctrl.base_pivot_scale
        var packed := load(EAGLE_MODEL_PATH) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            pivot.add_child(model)
            _style_summon_eagle(model, Color("#2BA86C"), Color("#26C97E"), 0.28, Color("#D8FFF0"), 1.42, 0.02)
            var ap := _find_summon_anim_player(model)
            if ap != null:
                var fly_anim := _resolve_summon_anim(ap, "Fly")
                if not fly_anim.is_empty():
                    var anim_res := ap.get_animation(fly_anim)
                    if anim_res != null:
                        anim_res.loop_mode = Animation.LOOP_LINEAR
                    ap.speed_scale = 1.45
                    ap.play(fly_anim)
                ctrl.summon_anim_player = ap
            for tr_n: Node3D in _attach_eagle_trails(model):
                ctrl.trail_sources.append(tr_n)
                ctrl.trail_histories.append([])
        # Dải vệt sáng linh hồn kéo dài sau 2 đầu cánh và đuôi đại bàng
        var tmesh := ImmediateMesh.new()
        var tmat := StandardMaterial3D.new()
        tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
        tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
        tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
        tmat.vertex_color_use_as_albedo = true
        var trail_mi := MeshInstance3D.new()
        trail_mi.mesh = tmesh
        trail_mi.material_override = tmat
        trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(trail_mi)
        ctrl.trail_mesh = tmesh
        # Dấu ấn thợ săn trên đất dưới chim
        var mark_q := MeshInstance3D.new()
        mark_q.mesh = _make_ground_quad(4.6)
        mark_q.material_override = _get_shared_mat("ranger_bird_mark_spirit_eagle", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 6,
            "procedural_mix": 0.35, "intensity": 1.85, "spin": -0.7, "distort_strength": 0.03, "fill": 0.14,
        })
        mark_q.position.y = 0.10
        _set_inst_tint(mark_q, color)
        ctrl.add_child(mark_q)
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.85, "one_shot": false, "tex": K_STAR_07, "size": 0.30, "shape": "ring", "radius": 1.8, "inner_radius": 0.4, "direction": Vector3.DOWN, "spread": 45.0, "vel_min": 0.7, "vel_max": 2.0, "pos": Vector3(0, 2.5, 0)}, col2))
    elif mode == "companion_hawk":
        var pivot := Node3D.new()
        ctrl.add_child(pivot)
        ctrl.main_pivot = pivot
        # Sải cánh eagle.glb = 3.0 m -> scale ~0.58 => sải ~1.74 m, màu nâu-vàng ấm
        ctrl.base_pivot_scale = Vector3.ONE * (0.58 * minf(s, 1.15))
        pivot.scale = ctrl.base_pivot_scale
        var packed := load(EAGLE_MODEL_PATH) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            pivot.add_child(model)
            _style_summon_eagle(model, Color("#F5C878"), Color("#D88E26"), 0.30, Color("#FFE480"), 0.82, 0.0)
            var ap := _find_summon_anim_player(model)
            if ap != null:
                var fly_anim := _resolve_summon_anim(ap, "Fly")
                if not fly_anim.is_empty():
                    var anim_res := ap.get_animation(fly_anim)
                    if anim_res != null:
                        anim_res.loop_mode = Animation.LOOP_LINEAR
                    ap.speed_scale = 1.85
                    ap.play(fly_anim)
                ctrl.summon_anim_player = ap
        # Dấu ấn thợ săn trên đất dưới chim
        var mark_q := MeshInstance3D.new()
        mark_q.mesh = _make_ground_quad(3.8)
        mark_q.material_override = _get_shared_mat("ranger_bird_mark_companion_hawk", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 4,
            "procedural_mix": 0.35, "intensity": 1.85, "spin": 1.1, "distort_strength": 0.03, "fill": 0.14,
        })
        mark_q.position.y = 0.10
        _set_inst_tint(mark_q, col2)
        ctrl.add_child(mark_q)
        ctrl.add_child(_make_cpu_particles({"amount": 18, "lifetime": 0.85, "one_shot": false, "tex": K_STAR_07, "size": 0.32, "shape": "ring", "radius": 1.6, "inner_radius": 0.3, "direction": Vector3.DOWN, "spread": 45.0, "vel_min": 0.8, "vel_max": 2.2, "pos": Vector3(0, 2.4, 0)}, col2))
    elif mode == "giant_toad":
        var pivot := Node3D.new()
        ctrl.add_child(pivot)
        ctrl.main_pivot = pivot
        ctrl.base_pivot_scale = Vector3.ONE * (1.55 * minf(s, 1.15))
        pivot.scale = ctrl.base_pivot_scale
        pivot.rotation.y = deg_to_rad(32.0)
        var packed := load(TOAD_MODEL_PATH) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            pivot.add_child(model)
            _style_summon_toad(model, Color("#98FF3E"))
            var ap := _find_summon_anim_player(model)
            if ap != null:
                ctrl.summon_anim_player = ap
                for key: String in ["Idle", "Jump", "Attack", "Death"]:
                    ctrl.summon_anim_map[key] = _resolve_summon_anim(ap, key)
                ctrl._set_toad_anim("Idle", true, 1.0)
        var purple_mat := StandardMaterial3D.new()
        purple_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        purple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        purple_mat.albedo_color = Color(col2, 0.94)
        purple_mat.emission_enabled = true
        purple_mat.emission = col2
        purple_mat.emission_energy_multiplier = 0.85
        var spit_mat := _make_fx_mat(Color("#88FF38"), 0.95, true)
        ctrl.fade_mats = [{"mat": purple_mat, "alpha": 0.94}, {"mat": spit_mat, "alpha": 0.95}]
        # Vũng độc phát sáng xanh-tím dưới 4 chân cóc
        var pool_q := MeshInstance3D.new()
        pool_q.mesh = _make_ground_quad(4.6)
        pool_q.material_override = _get_shared_mat("ranger_toad_pool", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 5,
            "procedural_mix": 0.45, "intensity": 1.65, "spin": 0.5, "distort_strength": 0.05, "fill": 0.18,
        })
        pool_q.position.y = 0.08
        _set_inst_tint(pool_q, col2.lerp(color, 0.45))
        ctrl.add_child(pool_q)
        # 4 tia nọc phun định kỳ từ miệng cóc về phía quái
        var om := SphereMesh.new()
        om.radius = 0.22
        om.height = 0.40
        for k in 4:
            var orb := MeshInstance3D.new()
            orb.mesh = om
            orb.material_override = spit_mat if k % 2 == 0 else purple_mat
            orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(orb)
            ctrl.spit_orbs.append({"node": orb, "phase": float(k) / 4.0, "spread": (float(k) - 1.5) * 0.55})
        # Giọt độc nhỏ xuống quanh miệng & lưng cóc + khói độc bốc nhẹ
        ctrl.add_child(_make_cpu_particles({"amount": 22, "lifetime": 0.75, "one_shot": false, "tex": K_STAR_07, "size": 0.20, "shape": "ring", "radius": 1.4, "inner_radius": 0.4, "direction": Vector3.DOWN, "spread": 28.0, "vel_min": 1.2, "vel_max": 2.4, "gravity": Vector3(0, -6.5, 0), "pos": Vector3(0, 1.45, 0.0)}, Color("#A8FF38")))
        ctrl.add_child(_make_cpu_particles({"amount": 12, "lifetime": 0.95, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.36, "size": 0.85, "shape": "ring", "radius": 1.65, "inner_radius": 0.45, "direction": Vector3.UP, "spread": 35.0, "vel_min": 0.4, "vel_max": 1.2, "pos": Vector3(0, 0.25, 0)}, col2))
    elif mode == "spirit_wolf_summon" or mode == "stag_king":
        var path := "res://assets/quaternius/animals/Wolf.gltf" if mode == "spirit_wolf_summon" else "res://assets/quaternius/animals/Stag.gltf"
        var packed := load(path) as PackedScene
        if packed != null:
            var pivot := Node3D.new()
            ctrl.add_child(pivot)
            ctrl.main_pivot = pivot
            var model := packed.instantiate() as Node3D
            var bmat := _setup_animal_spirit(model, path, color, "Gallop", 1.55, 0.84)
            ctrl.fade_mats.append({"mat": bmat, "alpha": 0.84})
            model.scale = Vector3.ONE * (0.95 if mode == "spirit_wolf_summon" else 1.02) * minf(s, 1.25)
            pivot.add_child(model)
        var ring_q := MeshInstance3D.new()
        ring_q.mesh = _make_ground_quad(4.6 if mode == "stag_king" else 3.6)
        ring_q.material_override = _get_shared_mat("ranger_summon_ring_" + mode, SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.3,
            "intensity": 1.9, "spin": 0.9, "distort_strength": 0.04, "fill": 0.14,
        })
        ring_q.position.y = 0.09
        _set_inst_tint(ring_q, col2 if mode == "stag_king" else color)
        ctrl.add_child(ring_q)
    elif mode == "wolf_pack_surround":
        var packed := load("res://assets/quaternius/animals/Wolf.gltf") as PackedScene
        if packed != null:
            for k in 2:
                var pivot := Node3D.new()
                ctrl.add_child(pivot)
                var model := packed.instantiate() as Node3D
                var bmat := _setup_animal_spirit(model, "res://assets/quaternius/animals/Wolf.gltf", color if k == 0 else col2, "Gallop", 1.7, 0.84)
                ctrl.fade_mats.append({"mat": bmat, "alpha": 0.84})
                model.scale = Vector3.ONE * 0.88
                pivot.add_child(model)
                ctrl.movers.append({"node": pivot, "ang0": float(k) * PI, "r": 1.95, "spd": 3.0})
    elif mode == "deer_dash" or mode == "stag_mount_dash":
        var is_stag := mode == "stag_mount_dash"
        var path := "res://assets/quaternius/animals/Stag.gltf" if is_stag else "res://assets/quaternius/animals/Deer.gltf"
        var packed := load(path) as PackedScene
        ctrl.follow_time = 0.55 if not is_stag else 0.75
        ctrl.dash_speed = 9.5
        ctrl.dash_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
        if packed != null:
            var model := packed.instantiate() as Node3D
            var bmat := _setup_animal_spirit(model, path, color, "Gallop", 1.75, 0.86)
            ctrl.fade_mats.append({"mat": bmat, "alpha": 0.86})
            model.scale = Vector3.ONE * (0.72 if is_stag else 0.68)
            ctrl.add_child(model)
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = Vector3(0.95, 0.0, -0.65)
        if is_stag:
            # Khiên hào quang thần thú miễn sát thương quanh người cưỡi nai
            var dome := MeshInstance3D.new()
            var dm := SphereMesh.new()
            dm.radius = 1.65
            dm.height = 2.6
            dm.radial_segments = 16
            dome.mesh = dm
            var dmat := _make_fx_mat(col2, 0.24, true)
            ctrl.fade_mats.append({"mat": dmat, "alpha": 0.24})
            dome.material_override = dmat
            dome.position = Vector3(-0.95, 1.15, 0.65)
            dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(dome)
            ctrl.aura_rings.append(dome)
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.35, "shape": "ring", "radius": 1.3, "inner_radius": 0.2, "direction": Vector3.UP, "spread": 45.0, "vel_min": 0.9, "vel_max": 2.4, "pos": Vector3(0, 0.35, 0.5)}, col2))
    elif mode == "wild_stampede" or mode == "wild_hunt_pack" or mode == "spirit_wolf_strike":
        var specs: Array = []
        if mode == "wild_stampede":
            specs = [
                ["res://assets/quaternius/animals/Stag.gltf", 0.68, Vector3(0.0, 0.0, -0.5), Vector3(0, 0, -1), 11.5, 0.0, color],
                ["res://assets/quaternius/animals/Wolf.gltf", 0.92, Vector3(-2.1, 0.0, 0.6), Vector3(0.05, 0, -1).normalized(), 12.0, 0.08, col2],
                ["res://assets/quaternius/animals/Fox.gltf", 0.88, Vector3(2.1, 0.0, 0.6), Vector3(-0.05, 0, -1).normalized(), 12.0, 0.14, Color("#96FFDA")],
                ["res://assets/quaternius/animals/Deer.gltf", 0.68, Vector3(-3.6, 0.0, 1.6), Vector3(0.10, 0, -1).normalized(), 11.0, 0.22, color],
            ]
        elif mode == "wild_hunt_pack":
            specs = [
                ["res://assets/quaternius/animals/Wolf.gltf", 0.96, Vector3(0.0, 0.0, -0.4), Vector3(0, 0, -1), 11.5, 0.0, color],
                ["res://assets/quaternius/animals/Husky.gltf", 0.90, Vector3(-2.4, 0.0, 0.8), Vector3(0.22, 0, -1).normalized(), 12.0, 0.06, col2],
                ["res://assets/quaternius/animals/Wolf.gltf", 0.90, Vector3(2.4, 0.0, 0.8), Vector3(-0.22, 0, -1).normalized(), 12.0, 0.10, color.lightened(0.2)],
                ["res://assets/quaternius/animals/Husky.gltf", 0.86, Vector3(-1.4, 0.0, 1.9), Vector3(0.12, 0, -1).normalized(), 12.5, 0.18, col2],
                ["res://assets/quaternius/animals/Wolf.gltf", 0.86, Vector3(1.4, 0.0, 1.9), Vector3(-0.12, 0, -1).normalized(), 12.5, 0.22, color],
            ]
        else:
            # spirit_wolf_strike (on_hit của Hợp Thể Thú Thần): 1 sói linh hồn lao vút qua mục tiêu
            specs = [["res://assets/quaternius/animals/Wolf.gltf", 0.82, Vector3(0.0, 0.0, 1.8), Vector3(0, 0, -1), 9.5, 0.0, color]]
        for sp in specs:
            var packed := load(str(sp[0])) as PackedScene
            if packed == null:
                continue
            var pivot := Node3D.new()
            ctrl.add_child(pivot)
            var model := packed.instantiate() as Node3D
            var bmat := _setup_animal_spirit(model, str(sp[0]), sp[6], "Gallop", 1.85, 0.86)
            ctrl.fade_mats.append({"mat": bmat, "alpha": 0.86})
            model.scale = Vector3.ONE * float(sp[1])
            pivot.add_child(model)
            ctrl.movers.append({"node": pivot, "p0": sp[2], "dir": sp[3], "spd": float(sp[4]), "delay": float(sp[5])})
    elif mode == "beast_god_form":
        # Hợp Thể Thú Thần (10s): bám theo người chơi, bao bởi hình Vua Nai Thần lớn bán trong suốt + vòng phù văn thú thần + đôi cánh linh quang
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = Vector3.ZERO
            ctrl.follow_time = ctrl.lifetime
        var stag_p := load("res://assets/quaternius/animals/Stag.gltf") as PackedScene
        if stag_p != null:
            var stag := stag_p.instantiate() as Node3D
            var smat := _setup_animal_spirit(stag, "res://assets/quaternius/animals/Stag.gltf", color, "Gallop", 1.35, 0.56)
            ctrl.fade_mats.append({"mat": smat, "alpha": 0.56})
            stag.scale = Vector3.ONE * 0.78
            stag.position = Vector3(0.0, 0.0, 0.35)
            ctrl.add_child(stag)
        # Vòng phù văn thần thú xoay dưới chân + 2 vòng hào quang nâng quanh thân
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(5.4)
        rune_q.material_override = _get_shared_mat("ranger_beast_god_rune", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 6, "procedural_mix": 0.35,
            "intensity": 2.2, "spin": 1.0, "distort_strength": 0.04, "fill": 0.16,
        })
        rune_q.position.y = 0.10
        _set_inst_tint(rune_q, color)
        ctrl.add_child(rune_q)
        ctrl.aura_rings.append(rune_q)
        var band := MeshInstance3D.new()
        band.mesh = _make_band_mesh(1.25, 1.65, 2.4, 24, 1.4)
        band.material_override = _get_shared_mat("ranger_beast_god_band", SH_ENERGY, {
            "noise_tex": TEX_STREAKS, "intensity": 1.65, "speed": 1.4, "fade_power": 1.2,
        })
        band.position.y = 0.15
        _set_inst_tint(band, col2)
        ctrl.add_child(band)
        ctrl.aura_rings.append(band)
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 1.1, "one_shot": false, "tex": K_STAR_08, "size": 0.42, "shape": "ring", "radius": 1.75, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 25.0, "vel_min": 1.4, "vel_max": 3.2, "pos": Vector3(0, 0.3, 0)}, col2))
    ctrl.refresh_geoms()
    return ctrl


# 5. ĐÒN RÌU NẶNG, LỐC RÌU, LƯỠI RÌU LỬA, LAO KHÁT MÁU, ĐÀ MÁU, CUỒNG THẦN TRĂNG MÁU (spirit:barb_axe)
class _BarbAxeFx extends SkillFxNode:
    var mode := "triple_heavy_axe"
    var slashes: Array[Dictionary] = []
    var flying_axes: Array[Dictionary] = []
    var orbits: Array[Dictionary] = []
    var debris: Array[Dictionary] = []
    var follow_ref: WeakRef = null
    var follow_time := 0.0
    var spin_nodes: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null and t <= follow_time:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                global_position = global_position.lerp(host.global_position, clampf(16.0 * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
        for sl: Dictionary in slashes:
            var node: Node3D = sl["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(sl["delay"])
            var dur := float(sl["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var eased := 1.0 - pow(1.0 - u, 2.5)
            node.scale = Vector3.ONE * lerpf(float(sl["s0"]), float(sl["s1"]), eased)
            node.rotation.y = float(sl.get("y0", 0.0)) + lerpf(float(sl.get("sweep0", -0.8)), float(sl.get("sweep1", 0.8)), eased)
        for fa: Dictionary in flying_axes:
            var node: Node3D = fa["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(fa["delay"])
            var dur := float(fa["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            var p0: Vector3 = fa["p0"]
            var p1: Vector3 = fa["p1"]
            node.position = p0.lerp(p1, u)
            node.rotation.x = lt * float(fa.get("spin_x", -16.0))
        for ob: Dictionary in orbits:
            var node: Node3D = ob["node"]
            if not is_instance_valid(node):
                continue
            var ang := float(ob["ang0"]) + t * float(ob["spd"])
            var r := float(ob["r"])
            node.position = Vector3(cos(ang) * r, float(ob["y"]), sin(ang) * r)
            node.rotation.y = -ang
        for db: Dictionary in debris:
            var node: Node3D = db["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(db["delay"])
            if lt < 0.0:
                node.visible = false
                continue
            node.visible = true
            var p0: Vector3 = db["p0"]
            var vel: Vector3 = db["vel"]
            var pos := p0 + vel * lt + Vector3(0.0, -7.5 * lt * lt, 0.0)
            if pos.y < 0.14:
                pos.y = 0.14
            node.position = pos
            node.rotation += Vector3(4.0, 3.0, 2.5) * delta
        for sn: Node3D in spin_nodes:
            if is_instance_valid(sn):
                sn.rotation.y = t * 2.4
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_barb_axe(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "triple_heavy_axe"))
    var ctrl := _BarbAxeFx.new()
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (12.0 if mode == "blood_moon_god" else (2.5 if mode == "axe_whirlwind" else 1.55))
    ctrl.grow_time = 0.03
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.80))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var col2 := Color(str(layer.get("color2", "#FFB27A")))
    var col3 := Color(str(layer.get("color3", "#7A1610")))
    var slash_mat := _make_fx_mat(color, 0.94, true)
    var core_mat := _make_fx_mat(col2, 0.96, true)
    var dark_mat := _make_fx_mat(col3, 0.88, false)
    var barb_sh := _get_shared_mat("custom_barb_magma_sh", SH_BARB_MAGMA_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.30, "vein_glow": 0.44, "rim_power": 2.1, "rim_glow": 0.56,
        "shimmer_speed": 3.6, "tex_scale": 1.5, "base_alpha": 0.98, "tint_mix": 0.24,
    })
    ctrl.fade_mats = [{"mat": slash_mat, "alpha": 0.94}, {"mat": core_mat, "alpha": 0.96}, {"mat": dark_mat, "alpha": 0.88}]
    var caster := _find_caster(parent, at)
    if mode == "triple_heavy_axe":
        # Ba Nhát Rìu Nặng: 3 nhát tăng dần cỡ, nhát 3 bổ dọc chẻ đất tung đá vụn + vết nứt đỏ rực!
        var cfg := [
            [0.04, 0.34, 0.85, 1.45, -1.1, 0.9, deg_to_rad(28.0)],
            [0.28, 0.38, 1.05, 1.80, 1.2, -1.0, deg_to_rad(-24.0)],
            [0.54, 0.58, 1.25, 2.35, -0.3, 0.3, deg_to_rad(86.0)],
        ]
        for i in 3:
            var c: Array = cfg[i]
            var sl := MeshInstance3D.new()
            sl.mesh = _build_crescent_mesh((2.2 + float(i) * 0.45) * s, (1.05 + float(i) * 0.2) * s, 145.0, 22)
            sl.material_override = core_mat if i == 2 else slash_mat
            sl.position = Vector3(0.0, 1.15 if i < 2 else 1.35, -1.35 - float(i) * 0.25)
            sl.rotation.z = float(c[6])
            sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(sl)
            ctrl.slashes.append({"node": sl, "delay": float(c[0]), "dur": float(c[1]), "s0": float(c[2]), "s1": float(c[3]), "sweep0": float(c[4]), "sweep1": float(c[5])})
        # Dãy nanh đá dung nham 3D điêu khắc + 8 mảnh đá văng ở nhát thứ 3 (thay hộp BoxMesh phẳng)
        var custom_sp := _load_custom_vfx_mesh(GLB_BARB_EARTH_SPIRE)
        if custom_sp != null:
            for ci in 3:
                var sp_wrap := Node3D.new()
                sp_wrap.position = Vector3(0.0, 0.0, -1.6 - float(ci) * 1.15)
                var sp_mi := MeshInstance3D.new()
                sp_mi.mesh = custom_sp
                sp_mi.scale = Vector3(1.05, 1.85 + float(ci) * 0.45, 1.05) * s
                sp_mi.rotation.y = float(ci) * 1.2
                sp_mi.material_override = barb_sh
                sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sp_mi, color)
                sp_wrap.add_child(sp_mi)
                ctrl.add_child(sp_wrap)
                ctrl.slashes.append({"node": sp_wrap, "delay": 0.54 + float(ci) * 0.04, "dur": 0.90, "s0": 0.25, "s1": 1.15, "sweep0": 0.0, "sweep1": 0.0})
        else:
            var crack := MeshInstance3D.new()
            var cbm := BoxMesh.new()
            cbm.size = Vector3(0.62, 0.14, 4.6)
            crack.mesh = cbm
            crack.material_override = core_mat
            crack.position = Vector3(0.0, 0.10, -2.8)
            crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(crack)
            ctrl.slashes.append({"node": crack, "delay": 0.56, "dur": 0.90, "s0": 0.25, "s1": 1.15, "sweep0": 0.0, "sweep1": 0.0})
        for k in 8:
            var ang := float(k) * TAU / 8.0
            var rock := _make_rock_instance(Vector3.ONE * randf_range(0.28, 0.52), Color("#6E5442"), color)
            ctrl.add_child(rock)
            ctrl.debris.append({"node": rock, "delay": 0.58, "p0": Vector3(0.0, 0.35, -2.5), "vel": Vector3(cos(ang) * 3.8, 5.2 + float(k % 3) * 1.1, sin(ang) * 3.8)})
    elif mode == "fire_axe_wave":
        # Bổ Mạnh · Lưỡi Rìu Lửa: chiến rìu đôi 3D điêu khắc bốc lửa xoay dọc phóng 10m kèm lưỡi chém lửa khổng lồ!
        var holder := Node3D.new()
        ctrl.add_child(holder)
        var custom_axe := _load_custom_vfx_mesh(GLB_BARB_WAR_AXE)
        if custom_axe != null:
            var ami := MeshInstance3D.new()
            ami.mesh = custom_axe
            ami.scale = Vector3.ONE * (2.65 * s)
            ami.material_override = barb_sh
            ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(ami, color)
            holder.add_child(ami)
        else:
            var axe_p := load(DOUBLE_AXE_PATH) as PackedScene
            if axe_p != null:
                var axe := axe_p.instantiate() as Node3D
                axe.scale = Vector3.ONE * 2.2 * s
                for n in axe.find_children("*", "MeshInstance3D", true, false):
                    (n as MeshInstance3D).material_override = core_mat
                    (n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                holder.add_child(axe)
        var blade := MeshInstance3D.new()
        blade.mesh = _build_crescent_mesh(2.45 * s, 1.15 * s, 150.0, 22)
        blade.material_override = slash_mat
        blade.rotation.z = PI * 0.5
        blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(blade)
        ctrl.flying_axes.append({"node": holder, "p0": Vector3(0.0, 1.35, -0.6), "p1": Vector3(0.0, 1.15, -10.5), "delay": 0.05, "dur": 0.62, "spin_x": -18.0})
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.75, "one_shot": true, "tex": K_FLAME_01, "size": 0.72, "direction": Vector3(0, 0.25, -1), "spread": 20.0, "vel_min": 5.0, "vel_max": 12.0, "pos": Vector3(0, 0.85, -0.6)}, color))
    elif mode == "axe_whirlwind":
        # Lốc Rìu: 2 chiến rìu đôi 3D điêu khắc bốc lửa xoay cuồng quanh chiến binh 2.5s + 2 tầng xoáy lửa đỏ-cam
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_time = ctrl.lifetime
        var custom_axe := _load_custom_vfx_mesh(GLB_BARB_WAR_AXE)
        var axe_p := load(DOUBLE_AXE_PATH) as PackedScene if custom_axe == null else null
        for k in 2:
            var piv := Node3D.new()
            ctrl.add_child(piv)
            if custom_axe != null:
                var ami := MeshInstance3D.new()
                ami.mesh = custom_axe
                ami.scale = Vector3.ONE * 2.35
                ami.rotation.z = PI * 0.5
                ami.material_override = barb_sh
                ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(ami, color if k == 0 else col2)
                piv.add_child(ami)
            elif axe_p != null:
                var axe := axe_p.instantiate() as Node3D
                axe.scale = Vector3.ONE * 1.95
                axe.rotation.z = PI * 0.5
                for n in axe.find_children("*", "MeshInstance3D", true, false):
                    (n as MeshInstance3D).material_override = core_mat if k == 0 else slash_mat
                    (n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                piv.add_child(axe)
            var arc := MeshInstance3D.new()
            arc.mesh = _build_crescent_mesh(2.55, 1.45, 130.0, 20)
            arc.material_override = slash_mat
            arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            piv.add_child(arc)
            ctrl.orbits.append({"node": piv, "ang0": float(k) * PI, "r": 1.65, "y": 1.05, "spd": 10.5})
        var band := MeshInstance3D.new()
        band.mesh = _make_band_mesh(1.9, 3.2, 1.85, 24, 1.8)
        band.material_override = _get_shared_mat("barb_axe_whirl_band", SH_ENERGY, {
            "noise_tex": TEX_STREAKS, "intensity": 1.8, "speed": 2.6, "fade_power": 1.1,
        })
        band.position.y = 0.2
        _set_inst_tint(band, color)
        ctrl.add_child(band)
        ctrl.spin_nodes.append(band)
        ctrl.add_child(_make_cpu_particles({"amount": 30, "lifetime": 0.65, "one_shot": false, "tex": K_SPARK_01, "size": 0.36, "shape": "ring", "radius": 2.9, "inner_radius": 1.2, "direction": Vector3.UP, "spread": 40.0, "vel_min": 1.4, "vel_max": 3.5, "pos": Vector3(0, 0.3, 0)}, col2))
    elif mode == "blood_dash" or mode == "undying_dash" or mode == "blood_momentum":
        # Lao Khát Máu / Không Gục Ngã / Đà Máu: cặp sừng chiến thần 3D điêu khắc phóng vút phía trước chiến binh!
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_time = 0.55 if mode != "undying_dash" else 1.05
        var custom_horns := _load_custom_vfx_mesh(GLB_BARB_RAGE_HORNS)
        if custom_horns != null:
            var hmi := MeshInstance3D.new()
            hmi.mesh = custom_horns
            hmi.scale = Vector3.ONE * ((2.15 if mode == "undying_dash" else 1.85) * s)
            hmi.position = Vector3(0.0, 1.15, -0.65)
            hmi.material_override = barb_sh
            hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(hmi, Color("#FFD25A") if mode == "undying_dash" else color)
            ctrl.add_child(hmi)
        else:
            var cone := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius = 0.15
            cm.bottom_radius = 1.35 if mode == "undying_dash" else 1.05
            cm.height = 3.2
            cm.radial_segments = 14
            cone.mesh = cm
            cone.material_override = slash_mat
            cone.rotation.x = -PI * 0.5
            cone.position = Vector3(0.0, 1.05, -0.55)
            cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(cone)
        if mode == "undying_dash":
            # Khiên bất khuất vàng-đỏ + 2 sừng chiến thần bao quanh người trong lúc bất tử
            var sh := MeshInstance3D.new()
            var shm := SphereMesh.new()
            shm.radius = 1.55
            shm.height = 2.5
            shm.radial_segments = 16
            sh.mesh = shm
            var sh_mat := _make_fx_mat(Color("#FFD25A"), 0.34, true)
            ctrl.fade_mats.append({"mat": sh_mat, "alpha": 0.34})
            sh.material_override = sh_mat
            sh.position.y = 1.1
            sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(sh)
            var heal_r := MeshInstance3D.new()
            heal_r.mesh = _build_ring_mesh(1.2, 2.2, 22)
            heal_r.material_override = _make_fx_mat(Color("#66FF7A"), 0.78, true)
            heal_r.position.y = 0.16
            heal_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(heal_r)
            ctrl.spin_nodes.append(heal_r)
        elif mode == "blood_momentum":
            # Đà Máu: vòng xoáy máu sôi + 6 mảnh lửa máu bắn tung phía sau
            for k in 4:
                var rr := MeshInstance3D.new()
                rr.mesh = _build_ring_mesh(0.85, 1.45, 20)
                rr.material_override = dark_mat if k % 2 == 0 else slash_mat
                rr.rotation.x = PI * 0.5
                rr.position = Vector3(0.0, 1.0, 0.4 + float(k) * 0.85)
                rr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(rr)
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.6, "one_shot": false, "tex": K_FLAME_01 if mode != "blood_dash" else K_TRACE_01, "size": 0.58, "direction": Vector3(0, 0.2, 1), "spread": 32.0, "vel_min": 3.0, "vel_max": 7.5, "pos": Vector3(0, 0.9, 0.3)}, color))
    elif mode == "blood_moon_god":
        # Cuồng Thần Trăng Máu (12s): Huy hiệu Trăng Máu 3D 12 sừng rực đỏ treo sau lưng + cột lửa cuồng nộ + vòng phù văn máu!
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_time = ctrl.lifetime
        var custom_moon := _load_custom_vfx_mesh(GLB_BARB_BLOOD_MOON)
        var moon := MeshInstance3D.new()
        if custom_moon != null:
            moon.mesh = custom_moon
            moon.scale = Vector3.ONE * (1.58 * s)
            moon.material_override = barb_sh
            _set_inst_tint(moon, Color("#FF3422"))
        else:
            var mm := SphereMesh.new()
            mm.radius = 1.15
            mm.height = 2.3
            mm.radial_segments = 18
            moon.mesh = mm
            var moon_mat := _make_fx_mat(Color("#FF2A2A"), 0.88, true)
            ctrl.fade_mats.append({"mat": moon_mat, "alpha": 0.88})
            moon.material_override = moon_mat
            moon.scale = Vector3(1.0, 1.0, 0.25)
        moon.position = Vector3(0.0, 2.85, 0.95)
        moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(moon)
        var moon_halo := _make_billboard_halo(3.6, K_FLARE_01, Color("#FF4A2A"), 2.1)
        moon_halo.position = Vector3(0.0, 2.75, 0.92)
        ctrl.add_child(moon_halo)
        var band := MeshInstance3D.new()
        band.mesh = _make_band_mesh(1.15, 1.75, 2.55, 24, 1.8)
        band.material_override = _get_shared_mat("barb_blood_moon_band", SH_ENERGY, {
            "noise_tex": TEX_FLAME_WISP, "intensity": 1.9, "speed": 1.9, "fade_power": 1.15,
        })
        band.position.y = 0.12
        _set_inst_tint(band, color)
        ctrl.add_child(band)
        ctrl.spin_nodes.append(band)
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(5.2)
        rune_q.material_override = _get_shared_mat("barb_blood_moon_rune", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 5, "procedural_mix": 0.4,
            "intensity": 2.2, "spin": -1.1, "distort_strength": 0.05, "fill": 0.18,
        })
        rune_q.position.y = 0.10
        _set_inst_tint(rune_q, Color("#FF3422"))
        ctrl.add_child(rune_q)
        ctrl.add_child(_make_cpu_particles({"amount": 34, "lifetime": 0.95, "one_shot": false, "tex": K_FLAME_01, "size": 0.65, "shape": "ring", "radius": 1.5, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 25.0, "vel_min": 1.8, "vel_max": 4.2, "pos": Vector3(0, 0.25, 0)}, Color("#FF4E2A")))
    elif mode == "blood_moon_on_hit":
        # Hiệu ứng mỗi đòn đánh của Cuồng Thần Trăng Máu: vụ nổ lửa máu gọn, sắc
        var ring := MeshInstance3D.new()
        ring.mesh = _build_ring_mesh(0.55, 1.95, 22)
        ring.material_override = slash_mat
        ring.position.y = 0.25
        ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(ring)
        ctrl.slashes.append({"node": ring, "delay": 0.0, "dur": 0.45, "s0": 0.35, "s1": 1.65, "sweep0": 0.0, "sweep1": 1.8})
        ctrl.add_child(_make_cpu_particles({"amount": 18, "lifetime": 0.45, "one_shot": true, "tex": K_FLAME_01, "size": 0.65, "direction": Vector3.UP, "spread": 65.0, "vel_min": 2.5, "vel_max": 6.5, "pos": Vector3(0, 0.5, 0)}, color))
    ctrl.refresh_geoms()
    return ctrl

# 6. ĐẤT ĐÁ, BÚA CHẤN, KHE NỨT, CỘT ĐÁ, ĐỘNG ĐẤT, NÚI SỤP, TẢNG ĐÁ LĂN/NÉM, TRỐNG TRẬN (spirit:barb_earth)
class _BarbEarthFx extends SkillFxNode:
    var mode := "boulder_throw"
    var rocks: Array[Dictionary] = []
    var rings: Array[Dictionary] = []
    var projectile_rock: Node3D = null
    var proj_p0 := Vector3.ZERO
    var proj_p1 := Vector3.ZERO
    var proj_dur := 0.38
    var proj_arc := 1.65
    var mountain_node: Node3D = null
    var drum_head: Node3D = null
    var drum_wave: Node3D = null
    var follow_ref: WeakRef = null
    var follow_time := 0.0
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if follow_ref != null and t <= follow_time:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                global_position = global_position.lerp(host.global_position, clampf(16.0 * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
        if projectile_rock != null and is_instance_valid(projectile_rock):
            if mode == "boulder_roll":
                projectile_rock.rotation.x -= 11.5 * delta
            elif mode == "boulder_throw" or mode == "boulder_meteor":
                var u := clampf(t / maxf(proj_dur, 0.05), 0.0, 1.0)
                if t <= proj_dur + 0.05:
                    projectile_rock.visible = true
                    var pos := proj_p0.lerp(proj_p1, u)
                    pos.y += sin(u * PI) * proj_arc
                    projectile_rock.position = pos
                    projectile_rock.rotation += Vector3(-9.5, 4.5, 3.0) * delta
                else:
                    projectile_rock.visible = false
        if mountain_node != null and is_instance_valid(mountain_node):
            # Núi Sụp: 0..0.48s mọc núi khổng lồ, 0.48..0.85s rung vỡ rồi sụp xuống!
            if t < 0.50:
                var gu := 1.0 - pow(1.0 - clampf(t / 0.44, 0.0, 1.0), 3.0)
                mountain_node.visible = true
                mountain_node.scale = Vector3(1.0, lerpf(0.08, 1.0, gu), 1.0)
                mountain_node.position.y = lerpf(-1.5, 0.0, gu)
            elif t < 0.88:
                var cu := (t - 0.50) / 0.38
                mountain_node.visible = true
                mountain_node.position = Vector3(sin(t * 58.0) * 0.25, lerpf(0.0, -3.5, cu * cu), cos(t * 52.0) * 0.25)
                mountain_node.scale = Vector3(1.0 + cu * 0.35, maxf(0.05, 1.0 - cu * 0.9), 1.0 + cu * 0.35)
            else:
                mountain_node.visible = false
        if drum_head != null and is_instance_valid(drum_head):
            var beat := fmod(t, 0.65) / 0.65
            var pulse := 1.0 + sin(beat * PI) * 0.16 if beat < 0.35 else 1.0
            drum_head.scale = Vector3(pulse, 1.0, pulse)
            if drum_wave != null and is_instance_valid(drum_wave):
                drum_wave.scale = Vector3.ONE * lerpf(0.4, 3.8, beat)
        for rk: Dictionary in rocks:
            var node: Node3D = rk["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(rk["delay"])
            if lt < 0.0:
                node.visible = false
                continue
            node.visible = true
            var kind := str(rk.get("kind", "erupt"))
            if kind == "erupt":
                var u := 1.0 - pow(1.0 - clampf(lt / 0.22, 0.0, 1.0), 3.0)
                var base_p: Vector3 = rk["p0"]
                var shake := sin(t * 28.0 + float(rk.get("phase", 0.0))) * float(rk.get("quake", 0.0))
                node.position = Vector3(base_p.x, lerpf(-1.4, base_p.y, u) + shake, base_p.z)
            elif kind == "debris":
                var p0: Vector3 = rk["p0"]
                var vel: Vector3 = rk["vel"]
                var pos := p0 + vel * lt + Vector3(0.0, -9.5 * lt * lt, 0.0)
                if pos.y < 0.16:
                    pos.y = 0.16
                node.position = pos
                node.rotation += Vector3(5.0, 3.5, 4.0) * delta
        for rg: Dictionary in rings:
            var node: Node3D = rg["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(rg["delay"])
            var dur := float(rg["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            node.scale = Vector3.ONE * lerpf(float(rg["s0"]), float(rg["s1"]), 1.0 - pow(1.0 - u, 2.2))
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_barb_earth(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "boulder_throw"))
    var center := at
    if bool(layer.get("aim_enemy", false)):
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 0.6:
            center = hit_pos
        else:
            var en := _find_enemy_ahead(parent, at, yaw, 13.0)
            if en != null:
                center = en.global_position
            else:
                center = at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -4.2)
        center = ground_snap(parent, center)
    var ctrl := _BarbEarthFx.new()
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (4.2 if mode in ["stone_pillars", "earthquake", "war_drum"] else 1.7)
    ctrl.grow_time = 0.03
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.82))
    parent.add_child(ctrl)
    ctrl.global_position = center
    ctrl.rotation.y = yaw
    var col2 := Color(str(layer.get("color2", "#FFE2B0")))
    var rock_tint := Color(str(layer.get("rock_color", "#8E7358")))
    var lava_glow := Color(str(layer.get("lava_color", "#FF5418"))) if mode in ["hammer_lava", "boulder_meteor", "mountain_collapse", "colossus_slam"] else Color(0, 0, 0, 0)
    var ring_mat := _make_fx_mat(color, 0.90, true)
    var core_mat := _make_fx_mat(col2, 0.95, true)
    var barb_sh := _get_shared_mat("custom_barb_magma_sh", SH_BARB_MAGMA_VFX, {
        "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
        "glow": 0.30, "vein_glow": 0.44, "rim_power": 2.1, "rim_glow": 0.56,
        "shimmer_speed": 3.6, "tex_scale": 1.5, "base_alpha": 0.98, "tint_mix": 0.24,
    })
    ctrl.fade_mats = [{"mat": ring_mat, "alpha": 0.90}, {"mat": core_mat, "alpha": 0.95}]
    var caster := _find_caster(parent, at)
    if mode == "boulder_throw":
        # Ném Tảng Đá (barbarian_wave14_active_2): tảng đá thật 3D bay từ tay tới mục tiêu rồi vỡ tung thành 12 mảnh vụn!
        var dist := 6.5
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 0.8:
            dist = clampf(hit_pos.distance_to(at), 2.2, 10.5)
        var boulder := _make_rock_instance(Vector3(1.45, 1.35, 1.45) * s, rock_tint)
        ctrl.add_child(boulder)
        ctrl.projectile_rock = boulder
        ctrl.proj_p0 = Vector3(0.0, 1.95, -0.4)
        ctrl.proj_p1 = Vector3(0.0, 0.55, -dist)
        ctrl.proj_dur = 0.44
        ctrl.proj_arc = 1.85
        # Vòng va chạm + 12 mảnh đá vỡ văng tung toé khi trúng mục tiêu
        var imp := MeshInstance3D.new()
        imp.mesh = _build_ring_mesh(0.55, 1.85, 22)
        imp.material_override = ring_mat
        imp.position = Vector3(0.0, 0.14, -dist)
        imp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(imp)
        ctrl.rings.append({"node": imp, "delay": 0.43, "dur": 0.72, "s0": 0.25, "s1": 1.85})
        for k in 12:
            var a := float(k) * TAU / 12.0
            var frag := _make_rock_instance(Vector3.ONE * randf_range(0.24, 0.48), rock_tint)
            ctrl.add_child(frag)
            ctrl.rocks.append({"node": frag, "kind": "debris", "delay": 0.43, "p0": Vector3(0.0, 0.55, -dist), "vel": Vector3(cos(a) * randf_range(3.2, 6.2), randf_range(4.2, 7.2), sin(a) * randf_range(3.2, 6.2))})
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.85, "one_shot": true, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.58, "size": 1.15, "direction": Vector3.UP, "spread": 70.0, "vel_min": 1.5, "vel_max": 4.2, "pos": Vector3(0, 0.4, -dist)}, Color("#B89A78")))
    elif mode == "boulder_roll":
        # Tảng Đá Lăn: tảng đá khổng lồ lăn vòng tròn ngay phía trước chiến binh cùng bụi đá văng tung
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_time = 0.65
        var boulder := _make_rock_instance(Vector3(1.65, 1.65, 1.65) * s, rock_tint)
        boulder.position = Vector3(0.0, 1.05, -0.35)
        ctrl.add_child(boulder)
        ctrl.projectile_rock = boulder
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.75, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.62, "size": 1.1, "direction": Vector3(0, 0.4, 1), "spread": 45.0, "vel_min": 2.0, "vel_max": 5.5, "pos": Vector3(0, 0.35, 0.6)}, Color("#C4A47E")))
    elif mode == "boulder_meteor":
        # Tảng Đá Lăn · Thiên Thạch: thiên thạch bốc lửa rơi thẳng từ trời (y=10m) nện nát mặt đất!
        var meteor := _make_rock_instance(Vector3(1.95, 1.85, 1.95) * s, Color("#563222"), Color("#FF5A1A"))
        ctrl.add_child(meteor)
        ctrl.projectile_rock = meteor
        ctrl.proj_p0 = Vector3(0.0, 10.5, 1.4)
        ctrl.proj_p1 = Vector3(0.0, 0.45, -2.5)
        ctrl.proj_dur = 0.34
        ctrl.proj_arc = 0.0
        var crater := MeshInstance3D.new()
        crater.mesh = _build_ring_mesh(0.95, 2.85, 26)
        crater.material_override = ring_mat
        crater.position = Vector3(0.0, 0.14, -2.5)
        crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(crater)
        ctrl.rings.append({"node": crater, "delay": 0.33, "dur": 0.95, "s0": 0.3, "s1": 1.9})
        for k in 12:
            var a := float(k) * TAU / 12.0
            var frag := _make_rock_instance(Vector3.ONE * randf_range(0.32, 0.58), Color("#5E3826"), Color("#FF5A1A"))
            ctrl.add_child(frag)
            ctrl.rocks.append({"node": frag, "kind": "debris", "delay": 0.33, "p0": Vector3(0.0, 0.45, -2.5), "vel": Vector3(cos(a) * 5.6, randf_range(5.5, 8.8), sin(a) * 5.6)})
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.85, "one_shot": true, "tex": K_FLAME_01, "size": 0.95, "direction": Vector3.UP, "spread": 70.0, "vel_min": 2.5, "vel_max": 7.5, "pos": Vector3(0, 0.5, -2.5)}, Color("#FF6422")))
    elif mode == "hammer_twin" or mode == "hammer_lava" or mode == "hammer_five":
        # Búa Lở Núi (2 cú) / Dung Nham (2 cú phun dung nham) / Năm Nhát Búa Chấn (5 vòng mở rộng dần)
        var count := 5 if mode == "hammer_five" else 2
        var is_lava := mode == "hammer_lava"
        for i in count:
            var dl := float(i) * (0.18 if count == 5 else 0.34)
            var rad := (1.6 + float(i) * 0.95) * s
            var rg := MeshInstance3D.new()
            rg.mesh = _build_ring_mesh(rad * 0.55, rad, 24)
            rg.material_override = core_mat if i == count - 1 else ring_mat
            rg.position = Vector3(0.0, 0.14, -2.0)
            rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(rg)
            ctrl.rings.append({"node": rg, "delay": dl, "dur": 0.58, "s0": 0.28, "s1": 1.35})
            for k in (4 if count == 5 else 6):
                var a := float(k) * TAU / float(4 if count == 5 else 6) + float(i) * 0.5
                var rnode := _make_rock_instance(Vector3.ONE * (0.34 + float(i) * 0.08), rock_tint, lava_glow)
                ctrl.add_child(rnode)
                ctrl.rocks.append({"node": rnode, "kind": "debris", "delay": dl, "p0": Vector3(0.0, 0.3, -2.0), "vel": Vector3(cos(a) * (2.6 + float(i) * 0.8), 4.2 + float(i) * 0.6, sin(a) * (2.6 + float(i) * 0.8))})
            if is_lava:
                # Phun cụm gai đá dung nham 3D điêu khắc tại mỗi cú nện
                var custom_sp := _load_custom_vfx_mesh(GLB_BARB_EARTH_SPIRE)
                if custom_sp != null:
                    var g_wrap := Node3D.new()
                    g_wrap.position = Vector3(0.0, 0.05, -2.0)
                    var geyser := MeshInstance3D.new()
                    geyser.mesh = custom_sp
                    geyser.scale = Vector3(1.85, 2.8 + float(i) * 0.9, 1.85) * s
                    geyser.material_override = barb_sh
                    geyser.rotation.y = float(i) * 1.4
                    geyser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    _set_inst_tint(geyser, Color("#FF5618"))
                    g_wrap.add_child(geyser)
                    ctrl.add_child(g_wrap)
                    ctrl.rings.append({"node": g_wrap, "delay": dl + 0.02, "dur": 0.65, "s0": 0.3, "s1": 1.15})
                else:
                    var geyser := MeshInstance3D.new()
                    var gm := CylinderMesh.new()
                    gm.top_radius = 0.95
                    gm.bottom_radius = 0.45
                    gm.height = 3.2 + float(i) * 1.1
                    gm.radial_segments = 10
                    geyser.mesh = gm
                    geyser.material_override = ring_mat
                    geyser.position = Vector3(0.0, 1.4, -2.0)
                    geyser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    ctrl.add_child(geyser)
                    ctrl.rings.append({"node": geyser, "delay": dl + 0.02, "dur": 0.65, "s0": 0.3, "s1": 1.15})
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.9, "one_shot": true, "tex": K_FLAME_01 if is_lava else K_SMOKE_04, "alpha_blend": not is_lava, "opacity": 0.62, "size": 1.15, "direction": Vector3.UP, "spread": 65.0, "vel_min": 2.0, "vel_max": 5.5, "pos": Vector3(0, 0.35, -2.0)}, Color("#FF5A1C") if is_lava else Color("#BFA07A")))
    elif mode == "fissure_line" or mode == "chain_quake":
        # Khe Nứt Địa Chấn (8m đường thẳng đá nứt) / Địa Chấn Dây Chuyền (4 điểm nổ chấn nối hàng)
        var steps := 6 if mode == "fissure_line" else 4
        var spacing := 1.35 if mode == "fissure_line" else 2.05
        for i in steps:
            var z := -1.2 - float(i) * spacing
            var dl := float(i) * (0.06 if mode == "fissure_line" else 0.13)
            var crack := MeshInstance3D.new()
            var cbm := BoxMesh.new()
            cbm.size = Vector3(0.75 if mode == "fissure_line" else 1.45, 0.12, spacing * 0.95)
            crack.mesh = cbm
            crack.material_override = core_mat if i % 2 == 0 else ring_mat
            crack.position = Vector3(0.0, 0.09, z)
            crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(crack)
            ctrl.rings.append({"node": crack, "delay": dl, "dur": 1.05, "s0": 0.25, "s1": 1.1})
            for side_x: float in [-0.75, 0.75]:
                var slab := _make_rock_instance(Vector3(0.55, 0.95 + float(i) * 0.12, 0.65), rock_tint, lava_glow)
                slab.rotation = Vector3(deg_to_rad(-16.0), float(i) * 0.8, side_x * 0.35)
                ctrl.add_child(slab)
                ctrl.rocks.append({"node": slab, "kind": "erupt", "delay": dl, "p0": Vector3(side_x, 0.35, z)})
            if mode == "chain_quake":
                var rg := MeshInstance3D.new()
                rg.mesh = _build_ring_mesh(0.65, 1.75, 20)
                rg.material_override = ring_mat
                rg.position = Vector3(0.0, 0.14, z)
                rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(rg)
                ctrl.rings.append({"node": rg, "delay": dl, "dur": 0.62, "s0": 0.3, "s1": 1.45})
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 0.95, "one_shot": true, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.56, "size": 1.25, "direction": Vector3(0, 0.8, -0.4), "spread": 45.0, "vel_min": 1.8, "vel_max": 4.8, "pos": Vector3(0, 0.35, -3.5)}, Color("#C4A57B")))
    elif mode == "stone_pillars":
        # Rừng Cột Đá: 9 cột đá khổng lồ cao 2.4-3.8m mọc trồi lên thành vòng rừng đá chặn đường!
        for i in 9:
            var is_c := i == 0
            var ang := float(i - 1) * TAU / 8.0
            var r := 0.0 if is_c else (2.4 + float(i % 2) * 1.45) * minf(s, 1.25)
            var h := (3.5 if is_c else 2.25 + float(i % 3) * 0.55)
            var pil := _make_rock_instance(Vector3(0.82, h * 0.92, 0.82), rock_tint)
            pil.rotation = Vector3(sin(ang) * 0.12, ang, -cos(ang) * 0.12)
            ctrl.add_child(pil)
            ctrl.rocks.append({"node": pil, "kind": "erupt", "delay": float(i) * 0.045, "p0": Vector3(cos(ang) * r, 0.0, sin(ang) * r)})
        ctrl.add_child(_make_cpu_particles({"amount": 30, "lifetime": 1.0, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.5, "size": 1.3, "shape": "ring", "radius": 3.8, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 40.0, "vel_min": 0.7, "vel_max": 2.0, "pos": Vector3(0, 0.25, 0)}, Color("#BFA07A")))
    elif mode == "earthquake":
        # Động Đất: 16 phiến đá rung chấn nhấp nhô liên tục + vòng nứt đất 10m + bụi mù suốt 4s!
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(10.5)
        rune_q.material_override = _get_shared_mat("barb_earthquake_ground", SH_RUNE, {
            "pattern_tex": TEX_VORONOI, "noise_tex": TEX_FBM, "sides": 7, "procedural_mix": 0.4,
            "intensity": 1.85, "spin": 0.35, "distort_strength": 0.06, "fill": 0.20,
        })
        rune_q.position.y = 0.10
        _set_inst_tint(rune_q, color)
        ctrl.add_child(rune_q)
        for i in 14:
            var a := float(i) * 2.39996
            var r := 4.8 * sqrt(float(i + 1) / 14.0)
            var slab := _make_rock_instance(Vector3(0.75, 0.85 + float(i % 3) * 0.35, 0.75), rock_tint)
            slab.rotation = Vector3(randf_range(-0.3, 0.3), a, randf_range(-0.3, 0.3))
            ctrl.add_child(slab)
            ctrl.rocks.append({"node": slab, "kind": "erupt", "delay": float(i) * 0.03, "p0": Vector3(cos(a) * r, 0.1, sin(a) * r), "quake": 0.28, "phase": float(i) * 1.1})
        ctrl.add_child(_make_cpu_particles({"amount": 40, "lifetime": 1.1, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.56, "size": 1.55, "shape": "ring", "radius": 5.2, "inner_radius": 0.6, "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.0, "vel_max": 2.8, "pos": Vector3(0, 0.3, 0)}, Color("#C4A478")))
    elif mode == "mountain_collapse":
        # Núi Sụp: dựng ngọn núi đá khổng lồ cao 5.5m rồi đập vỡ nát văng 18 tảng đá + sóng chấn 14m!
        var mtn := Node3D.new()
        ctrl.add_child(mtn)
        ctrl.mountain_node = mtn
        var peak := _make_rock_instance(Vector3(2.8, 4.2, 2.8), rock_tint, Color("#FF9A3C"))
        mtn.add_child(peak)
        for k in 4:
            var a := float(k) * PI * 0.5 + 0.4
            var side := _make_rock_instance(Vector3(1.85, 2.55, 1.85), rock_tint.darkened(0.15))
            side.position = Vector3(cos(a) * 1.9, 0.0, sin(a) * 1.9)
            mtn.add_child(side)
        var shock := MeshInstance3D.new()
        shock.mesh = _build_ring_mesh(1.5, 5.2, 28)
        shock.material_override = core_mat
        shock.position.y = 0.16
        shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(shock)
        ctrl.rings.append({"node": shock, "delay": 0.50, "dur": 0.95, "s0": 0.3, "s1": 1.65})
        for k in 18:
            var a := float(k) * TAU / 18.0
            var frag := _make_rock_instance(Vector3.ONE * randf_range(0.45, 0.85), rock_tint, Color("#FF8828"))
            ctrl.add_child(frag)
            ctrl.rocks.append({"node": frag, "kind": "debris", "delay": 0.52, "p0": Vector3(cos(a) * 1.2, 2.2, sin(a) * 1.2), "vel": Vector3(cos(a) * randf_range(4.5, 9.2), randf_range(5.5, 9.5), sin(a) * randf_range(4.5, 9.2))})
        ctrl.add_child(_make_cpu_particles({"amount": 42, "lifetime": 1.2, "one_shot": true, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.65, "size": 1.85, "shape": "ring", "radius": 4.2, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 70.0, "vel_min": 2.0, "vel_max": 6.5, "pos": Vector3(0, 0.5, 0)}, Color("#C6A47A")))
    elif mode == "war_drum":
        # Trống Trận (barbarian_wave14_active_5): Trống chiến bộ lạc 3D điêu khắc trên giá X + sóng rung theo nhịp trống!
        var custom_drum := _load_custom_vfx_mesh(GLB_BARB_WAR_DRUM)
        if custom_drum != null:
            var dmi := MeshInstance3D.new()
            dmi.mesh = custom_drum
            dmi.scale = Vector3.ONE * (1.28 * s)
            dmi.material_override = barb_sh
            dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(dmi, color)
            ctrl.add_child(dmi)
            ctrl.drum_head = dmi
        else:
            var wood_mat := StandardMaterial3D.new()
            wood_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            wood_mat.albedo_color = Color("#6B3A1E")
            wood_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            var skin_mat := StandardMaterial3D.new()
            skin_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            skin_mat.albedo_color = Color("#E8C48A")
            skin_mat.emission_enabled = true
            skin_mat.emission = color
            skin_mat.emission_energy_multiplier = 0.42
            skin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            ctrl.fade_mats.append({"mat": wood_mat, "alpha": 0.96})
            ctrl.fade_mats.append({"mat": skin_mat, "alpha": 0.96})
            var body := MeshInstance3D.new()
            var bm := CylinderMesh.new()
            bm.top_radius = 0.85
            bm.bottom_radius = 0.72
            bm.height = 1.35
            bm.radial_segments = 14
            body.mesh = bm
            body.material_override = wood_mat
            body.position.y = 0.88
            body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(body)
            var head := MeshInstance3D.new()
            var hm := CylinderMesh.new()
            hm.top_radius = 0.92
            hm.bottom_radius = 0.92
            hm.height = 0.14
            hm.radial_segments = 16
            head.mesh = hm
            head.material_override = skin_mat
            head.position.y = 1.56
            head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(head)
            ctrl.drum_head = head
            for k in 4:
                var a := float(k) * PI * 0.5
                _add_vine_segment(ctrl, Vector3(cos(a) * 1.15, 0.0, sin(a) * 1.15), Vector3(cos(a) * 0.65, 1.5, sin(a) * 0.65), 0.09, wood_mat)
        var wave := MeshInstance3D.new()
        wave.mesh = _build_ring_mesh(0.75, 1.15, 24)
        wave.material_override = core_mat
        wave.position.y = 0.14
        wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(wave)
        ctrl.drum_wave = wave
        ctrl.add_child(_make_cpu_particles({"amount": 26, "lifetime": 0.85, "one_shot": false, "tex": K_SPARK_01, "size": 0.36, "shape": "ring", "radius": 3.4, "inner_radius": 0.8, "direction": Vector3.UP, "spread": 35.0, "vel_min": 1.2, "vel_max": 3.2, "pos": Vector3(0, 0.3, 0)}, col2))
    elif mode == "colossus_slam":
        # Cú Đập Khổng Lồ (barbarian_wave14_active_6): hố đá nứt 3D + 6 cột đá dung nham phóng xạ + đá & lửa phản ứng bùng lên!
        var shock := MeshInstance3D.new()
        shock.mesh = _build_ring_mesh(1.2, 4.4, 28)
        shock.material_override = core_mat
        shock.position.y = 0.16
        shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(shock)
        ctrl.rings.append({"node": shock, "delay": 0.18, "dur": 0.85, "s0": 0.25, "s1": 1.65})
        var custom_cr := _load_custom_vfx_mesh(GLB_METEOR_CRATER)
        if custom_cr != null:
            var cr_mi := MeshInstance3D.new()
            cr_mi.mesh = custom_cr
            cr_mi.scale = Vector3(3.8, 1.85, 3.8) * s
            cr_mi.position.y = 0.06
            cr_mi.material_override = barb_sh
            cr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _set_inst_tint(cr_mi, color)
            ctrl.add_child(cr_mi)
        var custom_sp := _load_custom_vfx_mesh(GLB_BARB_EARTH_SPIRE)
        for k in 6:
            var a := float(k) * TAU / 6.0
            if custom_sp != null:
                var sp_root := Node3D.new()
                sp_root.position = Vector3(cos(a) * 2.8, 0.0, sin(a) * 2.8)
                sp_root.rotation = Vector3(-sin(a) * 0.32, -a, cos(a) * 0.32)
                var sp_mi := MeshInstance3D.new()
                sp_mi.mesh = custom_sp
                sp_mi.scale = Vector3(1.25, 2.35, 1.25) * s
                sp_mi.material_override = barb_sh
                sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _set_inst_tint(sp_mi, color)
                sp_root.add_child(sp_mi)
                ctrl.add_child(sp_root)
                ctrl.rocks.append({"node": sp_root, "kind": "erupt", "delay": 0.18 + float(k) * 0.03, "p0": Vector3(cos(a) * 2.8, 0.0, sin(a) * 2.8)})
            else:
                var ray := MeshInstance3D.new()
                var rbm := BoxMesh.new()
                rbm.size = Vector3(0.45, 0.14, 4.8)
                ray.mesh = rbm
                ray.material_override = ring_mat
                ray.position = Vector3(cos(a) * 2.4, 0.12, sin(a) * 2.4)
                ray.rotation.y = -a + PI * 0.5
                ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(ray)
                ctrl.rings.append({"node": ray, "delay": 0.20, "dur": 0.88, "s0": 0.2, "s1": 1.15})
        for k in 14:
            var a := float(k) * TAU / 14.0
            var frag := _make_rock_instance(Vector3.ONE * randf_range(0.35, 0.65), rock_tint, Color("#FF7C22"))
            ctrl.add_child(frag)
            ctrl.rocks.append({"node": frag, "kind": "debris", "delay": 0.20, "p0": Vector3(0.0, 0.4, 0.0), "vel": Vector3(cos(a) * 6.2, randf_range(5.2, 8.8), sin(a) * 6.2)})
        ctrl.add_child(_make_cpu_particles({"amount": 36, "lifetime": 1.0, "one_shot": true, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.62, "size": 1.5, "shape": "ring", "radius": 3.5, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 60.0, "vel_min": 2.0, "vel_max": 5.5, "pos": Vector3(0, 0.35, 0)}, Color("#D4B082")))
    ctrl.refresh_geoms()
    return ctrl

# 7. THÚ CHIẾN BINH: GOLEM ĐÁ, TIẾNG GẦM, VUỐT SÓI, BÒ RỪNG HÚC/GIẪM ĐẠP, BẦY SÓI HỒN, VUA DÃ THÚ (spirit:barb_beast)
class _BarbBeastFx extends SkillFxNode:
    var mode := "stone_golem"
    var golem_root: Node3D = null
    var golem_kit: Node3D = null
    var golem_rune_ring: Node3D = null
    var golem_gems: Array[Dictionary] = []
    var golem_anim_slot := -1
    var arm_l: Node3D = null
    var arm_r: Node3D = null
    var movers: Array[Dictionary] = []
    var orbits: Array[Dictionary] = []
    var waves: Array[Dictionary] = []
    var claws: Array[Dictionary] = []
    var follow_ref: WeakRef = null
    var follow_offset := Vector3.ZERO
    var follow_time := 0.0
    var dash_dir := Vector3.FORWARD
    var dash_speed := 0.0
    var prev_world := Vector3.ZERO
    var spin_nodes: Array[Node3D] = []
    var fade_mats: Array[Dictionary] = []

    func _process(delta: float) -> void:
        var t := _t + delta
        var out_a := SkillFxKit._fade_factor(t, lifetime, fade_start, _dismiss_at, fade_time)
        if mode == "stone_golem" and golem_root != null and is_instance_valid(golem_root):
            var mv := global_position - prev_world
            mv.y = 0.0
            var moving := mv.length() > maxf(delta * 0.45, 0.008)
            if mv.length_squared() > 0.0004:
                golem_root.look_at(golem_root.global_position + mv.normalized(), Vector3.UP)
            prev_world = global_position
            if golem_kit != null and is_instance_valid(golem_kit):
                var slot := 2 if moving else (int(floor(t / 1.35)) % 2)
                if slot != golem_anim_slot:
                    golem_anim_slot = slot
                    if slot == 2 and golem_kit.has_method("play"):
                        golem_kit.call("play", "Walking_A", 0.14)
                    elif slot == 0 and golem_kit.has_method("play"):
                        golem_kit.call("play", "Melee_Unarmed_Punch", 0.12)
                    elif golem_kit.has_method("play"):
                        golem_kit.call("play", "Melee_Unarmed_Idle", 0.14)
                if out_a < 0.99:
                    KayKitCharacter.set_fade(golem_kit, out_a)
            else:
                golem_root.position.y = absf(sin(t * 3.2)) * 0.14
                var sw := sin(t * 4.4)
                if arm_l != null and is_instance_valid(arm_l):
                    arm_l.rotation.x = sw * 0.65 - 0.3
                if arm_r != null and is_instance_valid(arm_r):
                    arm_r.rotation.x = -sw * 0.65 - 0.3
            if golem_rune_ring != null and is_instance_valid(golem_rune_ring):
                golem_rune_ring.rotation.y = t * 1.45
                golem_rune_ring.position.y = 1.65 + sin(t * 2.4) * 0.08
            for gm: Dictionary in golem_gems:
                var gnode: Node3D = gm["node"]
                if not is_instance_valid(gnode):
                    continue
                var ga := float(gm["ang"]) + t * 1.6
                var gr := float(gm["r"])
                gnode.position = Vector3(cos(ga) * gr, float(gm["y"]) + sin(t * 3.1 + ga) * 0.10, sin(ga) * gr)
                gnode.rotation.y = -ga
                gnode.rotation.z = sin(t * 2.2 + ga) * 0.25
        if follow_ref != null and t <= follow_time:
            var host := follow_ref.get_ref() as Node3D
            if host != null and is_instance_valid(host) and host.is_inside_tree():
                var desired := host.global_position + Basis(Vector3.UP, host.rotation.y) * follow_offset
                global_position = global_position.lerp(desired, clampf(16.0 * delta, 0.0, 1.0))
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
                dash_dir = Basis(Vector3.UP, rotation.y) * Vector3.FORWARD
        elif dash_speed > 0.0:
            global_position += dash_dir * dash_speed * delta
        for m: Dictionary in movers:
            var node: Node3D = m["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(m["delay"])
            if lt < 0.0:
                node.visible = false
                continue
            node.visible = true
            var p0: Vector3 = m["p0"]
            var dir: Vector3 = m["dir"]
            node.position = p0 + dir * float(m["spd"]) * lt
            node.look_at(node.global_position + global_transform.basis * dir, Vector3.UP)
        for ob: Dictionary in orbits:
            var node: Node3D = ob["node"]
            if not is_instance_valid(node):
                continue
            var ang := float(ob["ang0"]) + t * float(ob["spd"])
            var r := float(ob["r"])
            node.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
            var tan_v := Vector3(-sin(ang), 0.0, cos(ang)) * (1.0 if float(ob["spd"]) >= 0.0 else -1.0)
            node.look_at(node.global_position + global_transform.basis * tan_v, Vector3.UP)
        for w: Dictionary in waves:
            var node: Node3D = w["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(w["delay"])
            var dur := float(w["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            node.scale = Vector3.ONE * lerpf(float(w["s0"]), float(w["s1"]), 1.0 - pow(1.0 - u, 2.2))
        for cl: Dictionary in claws:
            var node: Node3D = cl["node"]
            if not is_instance_valid(node):
                continue
            var lt := t - float(cl["delay"])
            var dur := float(cl["dur"])
            if lt < 0.0 or lt > dur:
                node.visible = false
                continue
            node.visible = true
            var u := clampf(lt / maxf(dur, 0.05), 0.0, 1.0)
            node.scale = Vector3.ONE * lerpf(0.45, float(cl["s1"]), 1.0 - pow(1.0 - u, 2.5))
            node.rotation.y = lerpf(float(cl["y0"]), float(cl["y1"]), u)
        for sn: Node3D in spin_nodes:
            if is_instance_valid(sn):
                sn.rotation.y = t * 2.0
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _build_triple_claw_node(radius: float, mat: Material) -> Node3D:
    var root := Node3D.new()
    var custom_claw := _load_custom_vfx_mesh(GLB_BARB_CLAW_ARC)
    if custom_claw != null:
        var cmi := MeshInstance3D.new()
        cmi.mesh = custom_claw
        cmi.scale = Vector3.ONE * (radius * 0.92)
        cmi.material_override = _get_shared_mat("custom_barb_magma_sh", SH_BARB_MAGMA_VFX, {
            "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 0.34, "vein_glow": 0.46, "rim_power": 2.0, "rim_glow": 0.58,
            "shimmer_speed": 4.0, "tex_scale": 1.5, "base_alpha": 0.97, "tint_mix": 0.28,
        })
        cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var tc := Color("#FF5628")
        if mat is StandardMaterial3D:
            tc = (mat as StandardMaterial3D).albedo_color
        _set_inst_tint(cmi, tc)
        root.add_child(cmi)
        return root
    for i in 3:
        var arc := MeshInstance3D.new()
        arc.mesh = _build_crescent_mesh(radius, radius * 0.68, 125.0, 18)
        arc.material_override = mat
        arc.position.y = (float(i) - 1.0) * 0.34
        arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(arc)
    return root

static func _build_stone_golem_node(rock_tint: Color, rune_col: Color, scale_f: float) -> Dictionary:
    var root := Node3D.new()
    var eye_mat := _make_fx_mat(rune_col.lightened(0.18), 0.98, true)
    # Ưu tiên dùng model người đá thực tế highland_golem.tscn (Skeleton_Golem.glb + Rig_Large), phóng cao ≥ 1.5x nhân vật
    var golem_scene := load("res://assets/characters/monsters/highland_golem.tscn") as PackedScene
    if golem_scene != null:
        var kit := golem_scene.instantiate() as Node3D
        if kit != null:
            kit.set("tint", rock_tint)
            kit.set("glow", rune_col.lightened(0.22))
            kit.set("model_scale", 1.24 * scale_f)
            kit.rotation.y = PI
            root.add_child(kit)
            return {"root": root, "kit": kit, "al": null, "ar": null, "eye_mat": eye_mat}
    # Dự phòng bằng khối đá tự nhiên nếu scene không nạp được
    var chest := _make_rock_instance(Vector3(1.18, 1.05, 0.85) * scale_f, rock_tint, rune_col * 0.25)
    chest.position = Vector3(0.0, 0.95 * scale_f, 0.0)
    root.add_child(chest)
    var head := _make_rock_instance(Vector3(0.62, 0.52, 0.56) * scale_f, rock_tint.darkened(0.12))
    head.position = Vector3(0.0, 1.88 * scale_f, -0.14 * scale_f)
    root.add_child(head)
    var em := SphereMesh.new()
    em.radius = 0.11 * scale_f
    em.height = 0.18 * scale_f
    for sgn: float in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        eye.mesh = em
        eye.material_override = eye_mat
        eye.position = Vector3(sgn * 0.20 * scale_f, 2.08 * scale_f, -0.44 * scale_f)
        eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(eye)
    var core := MeshInstance3D.new()
    var cm := PrismMesh.new()
    cm.size = Vector3(0.45, 0.58, 0.28) * scale_f
    core.mesh = cm
    core.material_override = eye_mat
    core.position = Vector3(0.0, 1.38 * scale_f, -0.48 * scale_f)
    core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(core)
    var al := Node3D.new()
    al.position = Vector3(-0.95 * scale_f, 1.55 * scale_f, 0.0)
    root.add_child(al)
    var ar := Node3D.new()
    ar.position = Vector3(0.95 * scale_f, 1.55 * scale_f, 0.0)
    root.add_child(ar)
    for side_i in 2:
        var ap: Node3D = al if side_i == 0 else ar
        var upper := _make_rock_instance(Vector3(0.48, 0.65, 0.48) * scale_f, rock_tint)
        upper.position = Vector3(0.0, -0.52 * scale_f, 0.0)
        ap.add_child(upper)
        var fist := _make_rock_instance(Vector3(0.62, 0.62, 0.66) * scale_f, rock_tint.darkened(0.15), rune_col * 0.35)
        fist.position = Vector3(0.0, -1.08 * scale_f, -0.18 * scale_f)
        ap.add_child(fist)
    for sgn: float in [-1.0, 1.0]:
        var leg := _make_rock_instance(Vector3(0.52, 0.78, 0.58) * scale_f, rock_tint.darkened(0.18))
        leg.position = Vector3(sgn * 0.42 * scale_f, 0.0, 0.0)
        root.add_child(leg)
    return {"root": root, "kit": null, "al": al, "ar": ar, "eye_mat": eye_mat}

static func _attach_golem_runes(kit: Node3D, rune_mat: Material, core_mat: Material) -> void:
    var skel := kit.find_child("Skeleton3D", true, false) as Skeleton3D
    if skel == null:
        return
    # Lõi rune phát sáng gắn trước ngực & sau lưng (để camera sau lưng vẫn thấy rõ ánh rune trên người đá)
    if skel.find_bone("chest") >= 0:
        var chest_att := BoneAttachment3D.new()
        chest_att.bone_name = "chest"
        skel.add_child(chest_att)
        var gem_m := PrismMesh.new()
        gem_m.size = Vector3(0.42, 0.60, 0.22)
        for z_off: float in [0.46, -0.48]:
            var gem := MeshInstance3D.new()
            gem.mesh = gem_m
            gem.material_override = core_mat if z_off > 0.0 else rune_mat
            gem.position = Vector3(0.0, 0.10, z_off)
            gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            chest_att.add_child(gem)
    # Tinh thể rune gắn trên hai vai to
    var sh_m := PrismMesh.new()
    sh_m.size = Vector3(0.30, 0.56, 0.26)
    for b_info: Array in [["upperarm.l", 0.24, -0.35], ["upperarm.r", -0.24, 0.35]]:
        var bname: String = b_info[0]
        if skel.find_bone(bname) >= 0:
            var att := BoneAttachment3D.new()
            att.bone_name = bname
            skel.add_child(att)
            var sp := MeshInstance3D.new()
            sp.mesh = sh_m
            sp.material_override = rune_mat
            sp.position = Vector3(float(b_info[1]), 0.26, 0.0)
            sp.rotation.z = float(b_info[2])
            sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            att.add_child(sp)
    # Mắt rune vàng rực gắn chắc lên xương đầu
    if skel.find_bone("head") >= 0:
        var head_att := BoneAttachment3D.new()
        head_att.bone_name = "head"
        skel.add_child(head_att)
        var em := SphereMesh.new()
        em.radius = 0.068
        em.height = 0.11
        for sx: float in [-0.125, 0.125]:
            var eye := MeshInstance3D.new()
            eye.mesh = em
            eye.material_override = core_mat
            eye.position = Vector3(sx, 0.16, 0.27)
            eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            head_att.add_child(eye)

static func _spawn_barb_beast(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, _hit_pos: Vector3) -> SkillFxNode:
    var mode := str(layer.get("mode", "stone_golem"))
    var ctrl := _BarbBeastFx.new()
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else (10.0 if mode == "beast_king_form" else (6.0 if mode == "war_roar" else 2.2))
    ctrl.grow_time = 0.08
    ctrl.start_scale = 0.82
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.84))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    ctrl.prev_world = at
    var col2 := Color(str(layer.get("color2", "#FFE0C0")))
    var main_mat := _make_fx_mat(color, 0.94, true)
    var core_mat := _make_fx_mat(col2, 0.96, true)
    ctrl.fade_mats = [{"mat": main_mat, "alpha": 0.94}, {"mat": core_mat, "alpha": 0.96}]
    var caster := _find_caster(parent, at)
    if mode == "stone_golem":
        var g := _build_stone_golem_node(Color("#8F7C66"), color, 1.05 * minf(s, 1.25))
        var groot: Node3D = g["root"]
        ctrl.add_child(groot)
        ctrl.golem_root = groot
        ctrl.golem_kit = g.get("kit")
        ctrl.arm_l = g["al"]
        ctrl.arm_r = g["ar"]
        ctrl.fade_mats.append({"mat": g["eye_mat"], "alpha": 0.98})
        if ctrl.golem_kit != null and is_instance_valid(ctrl.golem_kit):
            _attach_golem_runes(ctrl.golem_kit, main_mat, g["eye_mat"])
            # Chơi động tác đấm mạnh oai vệ của Rig_Large (luôn đứng thẳng, không ngã sấp)
            if ctrl.golem_kit.has_method("play"):
                ctrl.golem_kit.call("play", "Melee_Unarmed_Punch", 0.04)
                ctrl.golem_anim_slot = 0
            # Xoay hơi chéo về phía mục tiêu để camera thấy dáng 3/4 oai vệ (đầu, vai, tay to, lõi rune)
            groot.rotation.y = deg_to_rad(-24.0)
        # Vòng rune hộ vệ quay quanh thân golem + 4 mảnh đá rune lơ lửng
        var halo := MeshInstance3D.new()
        halo.mesh = _build_ring_mesh(1.38, 1.56, 20)
        halo.material_override = main_mat
        halo.position.y = 1.65
        halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(halo)
        ctrl.golem_rune_ring = halo
        var shard_m := PrismMesh.new()
        shard_m.size = Vector3(0.24, 0.46, 0.18)
        for k in 4:
            var sh := MeshInstance3D.new()
            sh.mesh = shard_m
            sh.material_override = core_mat if k % 2 == 0 else main_mat
            sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(sh)
            ctrl.golem_gems.append({"node": sh, "ang": float(k) * TAU / 4.0, "r": 1.62, "y": 1.75 + float(k % 2) * 0.45})
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(4.8)
        rune_q.material_override = _get_shared_mat("barb_golem_rune", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_VORONOI, "sides": 6, "procedural_mix": 0.35,
            "intensity": 1.8, "spin": 0.65, "distort_strength": 0.04, "fill": 0.14,
        })
        rune_q.position.y = 0.09
        _set_inst_tint(rune_q, color)
        ctrl.add_child(rune_q)
        ctrl.add_child(_make_cpu_particles({"amount": 20, "lifetime": 0.9, "one_shot": false, "tex": K_STAR_07, "size": 0.34, "shape": "ring", "radius": 1.6, "inner_radius": 0.4, "direction": Vector3.UP, "spread": 25.0, "vel_min": 0.9, "vel_max": 2.4, "pos": Vector3(0, 0.35, 0)}, col2))
    elif mode == "war_roar" or mode == "beast_roar" or mode == "rending_roar":
        # 3 kiểu Tiếng Gầm rõ sóng âm khác nhau!
        if caster != null and mode == "war_roar":
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_time = ctrl.lifetime
        for k in 3:
            var w := MeshInstance3D.new()
            if mode == "war_roar":
                var sm := SphereMesh.new()
                sm.radius = 1.15
                sm.height = 1.5
                sm.radial_segments = 18
                w.mesh = sm
            elif mode == "beast_roar":
                w.mesh = _build_ring_mesh(0.65, 1.35, 10)
            else:
                w.mesh = _build_star5_mesh(1.55, 0.72, 0.16)
            var wmat := _make_fx_mat(color if k % 2 == 0 else col2, 0.55 if mode == "war_roar" else 0.88, true)
            ctrl.fade_mats.append({"mat": wmat, "alpha": 0.55 if mode == "war_roar" else 0.88})
            w.material_override = wmat
            w.position.y = 1.15 if mode != "rending_roar" else 0.65
            w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(w)
            ctrl.waves.append({"node": w, "delay": float(k) * 0.16, "dur": 0.72, "s0": 0.35, "s1": 3.6 + float(k) * 0.85})
        if mode == "war_roar":
            # Hào quang chiến trận bám theo người 6s
            var aura := MeshInstance3D.new()
            aura.mesh = _make_band_mesh(1.05, 1.45, 2.2, 20, 1.2)
            aura.material_override = _get_shared_mat("barb_war_roar_aura", SH_ENERGY, {
                "noise_tex": TEX_FLAME_WISP, "intensity": 1.65, "speed": 1.6, "fade_power": 1.2,
            })
            aura.position.y = 0.12
            _set_inst_tint(aura, color)
            ctrl.add_child(aura)
            ctrl.spin_nodes.append(aura)
        elif mode == "beast_roar":
            # Sói gầm linh thể thoáng hiện phía trên chiến binh tạo hoảng sợ
            var wp := load("res://assets/quaternius/animals/Wolf.gltf") as PackedScene
            if wp != null:
                var wf := wp.instantiate() as Node3D
                var wm := _setup_animal_spirit(wf, "res://assets/quaternius/animals/Wolf.gltf", color, "Attack", 1.35, 0.62)
                ctrl.fade_mats.append({"mat": wm, "alpha": 0.62})
                wf.scale = Vector3.ONE * 1.12
                wf.position = Vector3(0.0, 0.0, -1.2)
                ctrl.add_child(wf)
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.7, "one_shot": true, "tex": K_SPARK_01, "size": 0.38, "shape": "ring", "radius": 2.4, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 75.0, "vel_min": 2.5, "vel_max": 6.5, "pos": Vector3(0, 1.0, 0)}, col2))
    elif mode == "wolf_claws" or mode == "blood_moon_claws" or mode == "frenzy_rend5":
        # Vuốt Sói (3 vết cào) / Trăng Máu (vết cào đỏ + tia hút máu) / Chuỗi Cào Xé (5 nhát + nhảy bổ)
        var hits := 5 if mode == "frenzy_rend5" else 3
        for i in hits:
            var is_fin := mode == "frenzy_rend5" and i == 4
            var cl := _build_triple_claw_node((2.45 if is_fin else (2.25 if mode == "blood_moon_claws" else 2.35)) * s, core_mat if i % 2 == 1 else main_mat)
            cl.position = Vector3(0.0, 1.12, -1.35)
            cl.rotation.z = deg_to_rad(38.0 if i % 2 == 0 else -38.0) if not is_fin else deg_to_rad(90.0)
            ctrl.add_child(cl)
            ctrl.claws.append({"node": cl, "delay": float(i) * (0.13 if hits == 5 else 0.16), "dur": 0.52, "s1": 1.65 if is_fin else 1.45, "y0": -0.75 if i % 2 == 0 else 0.75, "y1": 0.75 if i % 2 == 0 else -0.75})
        if mode == "blood_moon_claws":
            var moon_r := MeshInstance3D.new()
            moon_r.mesh = _build_ring_mesh(1.1, 2.25, 24)
            moon_r.material_override = main_mat
            moon_r.position.y = 0.18
            moon_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(moon_r)
            ctrl.waves.append({"node": moon_r, "delay": 0.08, "dur": 0.75, "s0": 1.5, "s1": 0.35})
        elif mode == "frenzy_rend5":
            var slam := MeshInstance3D.new()
            slam.mesh = _build_ring_mesh(0.75, 2.55, 24)
            slam.material_override = core_mat
            slam.position = Vector3(0.0, 0.14, -1.8)
            slam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(slam)
            ctrl.waves.append({"node": slam, "delay": 0.56, "dur": 0.65, "s0": 0.25, "s1": 1.65})
    elif mode == "bull_charge" or mode == "wolf_leap":
        var is_bull := mode == "bull_charge"
        var path := "res://assets/quaternius/animals/Bull.gltf" if is_bull else "res://assets/quaternius/animals/Wolf.gltf"
        var packed := load(path) as PackedScene
        ctrl.follow_time = 0.52
        ctrl.dash_speed = 10.5
        ctrl.dash_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
        if packed != null:
            var model := packed.instantiate() as Node3D
            var bmat := _setup_animal_spirit(model, path, color, "Gallop", 1.85, 0.86)
            ctrl.fade_mats.append({"mat": bmat, "alpha": 0.86})
            model.scale = Vector3.ONE * (0.62 if is_bull else 0.96)
            ctrl.add_child(model)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = Vector3(0.85 if is_bull else 0.75, 0.0, -0.75)
        ctrl.add_child(_make_cpu_particles({"amount": 28, "lifetime": 0.75, "one_shot": false, "tex": K_SMOKE_04 if is_bull else K_TRACE_01, "alpha_blend": is_bull, "opacity": 0.55, "size": 1.1 if is_bull else 0.42, "direction": Vector3(0, 0.3, 1), "spread": 35.0, "vel_min": 2.0, "vel_max": 5.5, "pos": Vector3(0, 0.35, 0.7)}, col2))
    elif mode == "bull_stampede":
        # Đàn Bò Rừng Giẫm Đạp: 4 con bò rừng thật lao thành đàn càn quét 14m + bụi đất tung mù!
        var bp := load("res://assets/quaternius/animals/Bull.gltf") as PackedScene
        if bp != null:
            var formation := [
                [Vector3(0.0, 0.0, -0.4), 0.66, 0.0, color],
                [Vector3(-2.3, 0.0, 0.8), 0.58, 0.08, col2],
                [Vector3(2.3, 0.0, 0.8), 0.58, 0.14, color.darkened(0.15)],
                [Vector3(-1.2, 0.0, 2.2), 0.56, 0.22, col2],
            ]
            for f in formation:
                var piv := Node3D.new()
                ctrl.add_child(piv)
                var model := bp.instantiate() as Node3D
                var bm := _setup_animal_spirit(model, "res://assets/quaternius/animals/Bull.gltf", f[3], "Gallop", 1.9, 0.88)
                ctrl.fade_mats.append({"mat": bm, "alpha": 0.88})
                model.scale = Vector3.ONE * float(f[1])
                piv.add_child(model)
                ctrl.movers.append({"node": piv, "p0": f[0], "dir": Vector3(0, 0, -1), "spd": 11.5, "delay": float(f[2])})
        ctrl.add_child(_make_cpu_particles({"amount": 38, "lifetime": 1.0, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.58, "size": 1.4, "shape": "ring", "radius": 3.4, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 45.0, "vel_min": 1.0, "vel_max": 3.2, "pos": Vector3(0, 0.3, -2.5)}, Color("#C69B6A")))
    elif mode == "wolf_pack_summon" or mode == "wolf_phantom_bite":
        # Bầy Sói Hồn (3 sói thật chạy vòng săn quanh gốc nút) / Sói Ảo (1 sói ảo chạy vây cắn 4s)
        var wp := load("res://assets/quaternius/animals/Wolf.gltf") as PackedScene
        var cnt := 3 if mode == "wolf_pack_summon" else 1
        if wp != null:
            for k in cnt:
                var piv := Node3D.new()
                ctrl.add_child(piv)
                var model := wp.instantiate() as Node3D
                var wm := _setup_animal_spirit(model, "res://assets/quaternius/animals/Wolf.gltf", color if k % 2 == 0 else col2, "Gallop", 1.75, 0.84)
                ctrl.fade_mats.append({"mat": wm, "alpha": 0.84})
                model.scale = Vector3.ONE * (0.92 if k == 0 else 0.82)
                piv.add_child(model)
                ctrl.orbits.append({"node": piv, "ang0": float(k) * TAU / float(cnt), "r": 1.55 + float(k) * 0.45, "spd": 2.4 if k % 2 == 0 else -2.1})
    elif mode == "beast_king_form":
        # Vua Dã Thú (10s): bao quanh chiến binh bằng hình Bò Rừng Thần khổng lồ bán trong suốt + hào quang dã thú + vòng rung đất suốt 10s!
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = Vector3.ZERO
            ctrl.follow_time = ctrl.lifetime
        var bp := load("res://assets/quaternius/animals/Bull.gltf") as PackedScene
        if bp != null:
            var bull := bp.instantiate() as Node3D
            var bm := _setup_animal_spirit(bull, "res://assets/quaternius/animals/Bull.gltf", color, "Gallop", 1.25, 0.52)
            ctrl.fade_mats.append({"mat": bm, "alpha": 0.52})
            bull.scale = Vector3.ONE * 0.72
            bull.position = Vector3(0.0, 0.0, 0.35)
            ctrl.add_child(bull)
        var band := MeshInstance3D.new()
        band.mesh = _make_band_mesh(1.35, 1.95, 2.65, 24, 1.5)
        band.material_override = _get_shared_mat("barb_beast_king_band", SH_ENERGY, {
            "noise_tex": TEX_FLAME_WISP, "intensity": 1.85, "speed": 1.7, "fade_power": 1.15,
        })
        band.position.y = 0.14
        _set_inst_tint(band, color)
        ctrl.add_child(band)
        ctrl.spin_nodes.append(band)
        var rune_q := MeshInstance3D.new()
        rune_q.mesh = _make_ground_quad(5.6)
        rune_q.material_override = _get_shared_mat("barb_beast_king_rune", SH_RUNE, {
            "pattern_tex": TEX_RUNE_ARCANE, "noise_tex": TEX_FBM, "sides": 8, "procedural_mix": 0.4,
            "intensity": 2.1, "spin": 0.95, "distort_strength": 0.05, "fill": 0.16,
        })
        rune_q.position.y = 0.10
        _set_inst_tint(rune_q, col2)
        ctrl.add_child(rune_q)
        ctrl.add_child(_make_cpu_particles({"amount": 32, "lifetime": 1.0, "one_shot": false, "tex": K_SPARK_01, "size": 0.42, "shape": "ring", "radius": 1.85, "inner_radius": 0.5, "direction": Vector3.UP, "spread": 30.0, "vel_min": 1.6, "vel_max": 3.8, "pos": Vector3(0, 0.25, 0)}, col2))
    elif mode == "beast_king_on_hit":
        # Hiệu ứng mỗi đòn đánh của Vua Dã Thú: sóng xung kích dã thú + vết cào bùng nổ
        var ring := MeshInstance3D.new()
        ring.mesh = _build_ring_mesh(0.75, 2.35, 24)
        ring.material_override = main_mat
        ring.position.y = 0.16
        ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(ring)
        ctrl.waves.append({"node": ring, "delay": 0.0, "dur": 0.48, "s0": 0.3, "s1": 1.55})
        var cl := _build_triple_claw_node(1.75, core_mat)
        cl.position.y = 1.0
        ctrl.add_child(cl)
        ctrl.claws.append({"node": cl, "delay": 0.0, "dur": 0.36, "s1": 1.4, "y0": -0.6, "y1": 0.6})
    ctrl.refresh_geoms()
    return ctrl
