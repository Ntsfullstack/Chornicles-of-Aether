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
## Linh thể dùng được trong lớp biến thể: {"fx": "spirit:wolf"} -> [model, anim gợi ý].
## [model, animation, hệ số cỡ]: hươu/bò/ngựa gốc to gấp đôi nhân vật nên thu nhỏ về cỡ ngang sói.
const SPIRITS := {
    "wolf": ["res://assets/quaternius/animals/Wolf.gltf", "Gallop", 1.0],
    "stag": ["res://assets/quaternius/animals/Stag.gltf", "Gallop", 0.55],
    "fox": ["res://assets/quaternius/animals/Fox.gltf", "Gallop", 1.0],
    "bull": ["res://assets/quaternius/animals/Bull.gltf", "Gallop", 0.42],
    "horse": ["res://assets/quaternius/animals/Horse_White.gltf", "Gallop", 0.8],
    "deer": ["res://assets/quaternius/animals/Deer.gltf", "Idle", 0.65],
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
            var look_dir := Vector3(vel.x, vel.y * 0.2, vel.z)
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
            "spirit:star_fx", "spirit:storm_cloud", "spirit:time_clock", "spirit:gravity_abyss"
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
    if bool(layer.get("model_flip", false)):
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
    mat_main.albedo_color = color
    var mat_sub := StandardMaterial3D.new()
    mat_sub.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_sub.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_sub.albedo_color = color2
    var mat_thorn := StandardMaterial3D.new()
    mat_thorn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_thorn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_thorn.albedo_color = thorn_col
    var mat_coil_main := mat_main.duplicate() as StandardMaterial3D
    var mat_coil_sub := mat_sub.duplicate() as StandardMaterial3D
    var mat_coil_thorn := mat_thorn.duplicate() as StandardMaterial3D
    ctrl.whip_mats = [mat_main, mat_sub, mat_thorn]
    ctrl.coil_mats = [mat_coil_main, mat_coil_sub, mat_coil_thorn]
    var p0 := start_world - base_origin
    var p3 := end_world - base_origin
    var p1 := p0.lerp(p3, 0.34) + right * 1.45 + Vector3(0.0, 0.72, 0.0)
    var p2 := p0.lerp(p3, 0.68) - right * 1.15 + Vector3(0.0, 0.52, 0.0)
    var leaf_mesh := _build_leaf_mesh(0.78 * s, 0.46 * s)
    var thorn_mesh := CylinderMesh.new()
    thorn_mesh.top_radius = 0.006
    thorn_mesh.bottom_radius = 0.095 * s
    thorn_mesh.height = 0.48 * s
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
        var tw_r := 0.16 * sin(u * PI)
        var tw_off := right * cos(twist_ang) * tw_r + Vector3.UP * sin(twist_ang) * tw_r
        var cur_a := center_pt + tw_off
        var cur_b := center_pt - tw_off
        var rad := lerpf(0.16, 0.11, u) * s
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
    var coil_r := 1.28 * s
    var prev_c := target_local + Vector3(coil_r, 0.35, 0.0)
    for i in range(1, coil_steps + 1):
        var u := float(i) / float(coil_steps)
        var ang := u * TAU * 2.8 + base_yaw
        var r_now := coil_r * lerpf(1.06, 0.88, u)
        var cur_c := target_local + Vector3(cos(ang) * r_now, lerpf(0.35, 1.85, u), sin(ang) * r_now)
        var seg_c := _add_vine_segment(ctrl, prev_c, cur_c, lerpf(0.145, 0.095, u) * s, mat_coil_main if i % 2 == 0 else mat_coil_sub)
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
    var petal_mesh := _build_petal_mesh(p_len, p_wid)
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
            mi.material_override = mat1 if i % 2 == 0 else mat2
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(mi)
            var ang := (TAU * float(i) / float(petal_count)) + rng.randf_range(-0.22, 0.22)
            mi.position = Vector3(cos(ang) * 0.35 * s, rng.randf_range(0.35, 0.75), sin(ang) * 0.35 * s)
            mi.scale = Vector3.ONE * rng.randf_range(0.45, 0.88)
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

## Linh thể triệu hồi từ một model có sẵn (thú Quaternius, xương KayKit...): áp shader ghost, chạy anim đầu tiên khớp tên.
static func spirit(parent: Node, model_path: String, pos: Vector3, color: Color, yaw: float = 0.0,
        scale: float = 1.0, anim_hint: String = "Run", lifetime: float = 0.0) -> SkillFxNode:
    if parent == null or not parent.is_inside_tree():
        return null
    var packed := load(model_path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate() as Node3D
    var mat := ShaderMaterial.new()
    mat.shader = SPIRIT_SHADER
    for node in model.find_children("*", "MeshInstance3D", true, false):
        (node as MeshInstance3D).material_override = mat
    var holder := SkillFxNode.new()
    holder.lifetime = lifetime
    holder.grow_time = 0.25
    holder.start_scale = 0.4 * scale
    holder.end_scale = scale
    holder.fade_time = 0.4
    holder.tint = color
    holder.add_child(model)
    parent.add_child(holder)
    holder.global_position = pos
    holder.rotation.y = yaw
    var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if player != null:
        for anim_name in player.get_animation_list():
            if anim_hint.to_lower() in String(anim_name).to_lower():
                player.play(anim_name)
                break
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
        m.albedo_color = Color(color.r, color.g, color.b, alpha * 0.84)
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
    # Ngọn giáo 3D chĩa thẳng theo -Z (gốc tại 0, mũi tại -length).
    var root := Node3D.new()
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
        "intensity": 1.4, "spin": 0.5, "distort_strength": 0.06, "noise_scroll": 0.85, "fill": 0.04,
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
        var sh_node := _build_heraldic_shield_node(sw, sh, body_mat, trim_mat, crest_mat)
        tint_shield.call(sh_node)
        sh_node.position = Vector3(0.0, float(layer.get("height", 1.38)), float(layer.get("forward_z", -1.55)) * s)
        sh_node.rotate_object_local(Vector3.RIGHT, deg_to_rad(36.0))
        ctrl.add_child(sh_node)
        ctrl.shields.append({"node": sh_node})
        if bool(layer.get("dawn_rays", false)):
            var rays_holder := Node3D.new()
            rays_holder.position = sh_node.position + Vector3(0.0, 0.0, 0.14)
            ctrl.add_child(rays_holder)
            var flare := _make_billboard_halo(2.4 * s, K_STAR_08, Color("#FFDA7A"), 1.65)
            rays_holder.add_child(flare)
            ctrl.shields.append({"node": rays_holder, "spin_rays": true})
            for side_sgn: float in [-1.0, 1.0]:
                var side_sh := _build_heraldic_shield_node(sw * 0.68, sh * 0.68, body_mat, trim_mat, crest_mat)
                tint_shield.call(side_sh)
                side_sh.position = Vector3(side_sgn * 1.15 * s, 1.05, -0.25 * s)
                side_sh.rotation.y = -side_sgn * deg_to_rad(68.0)
                ctrl.add_child(side_sh)
                ctrl.shields.append({"node": side_sh})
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
    ctrl.lifetime = life if life > 0.0 else 1.25
    ctrl.grow_time = 0.01
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.65))
    var target_p := hit_pos if hit_pos.is_finite() else (at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -2.4))
    parent.add_child(ctrl)
    ctrl.global_position = target_p
    ctrl.rotation.y = yaw
    var steel_mat := _make_fx_mat(Color("#B8C6D8"), 0.96, false)
    var gold_mat := _make_fx_mat(color, 0.98, false)
    var crack_mat := _make_fx_mat(Color("#FFD36E"), 0.95, true)
    var dark_crack_mat := _make_fx_mat(Color("#2D2218"), 0.9, false)
    ctrl.fade_mats = [
        {"mat": steel_mat, "alpha": 0.96},
        {"mat": gold_mat, "alpha": 0.98},
        {"mat": crack_mat, "alpha": 0.95},
        {"mat": dark_crack_mat, "alpha": 0.9},
    ]
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(target_p.round()) + "armor")) ^ int(Time.get_ticks_usec() & 0xFFFF)
    # 7 vết nứt tỏa từ điểm bổ kiếm xuống đất
    for i in 7:
        var ang := (TAU * float(i) / 7.0) + rng.randf_range(-0.22, 0.22)
        var holder := Node3D.new()
        holder.position = Vector3(0.0, 0.06, 0.0)
        holder.rotation.y = ang
        ctrl.add_child(holder)
        var clen := rng.randf_range(1.6, 2.8) * s
        var dk := MeshInstance3D.new()
        var dm := BoxMesh.new()
        dm.size = Vector3(0.24 * s, 0.03, clen)
        dk.mesh = dm
        dk.material_override = dark_crack_mat
        dk.position = Vector3(0.0, 0.0, -clen * 0.5)
        dk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(dk)
        var gl := MeshInstance3D.new()
        var gm := BoxMesh.new()
        gm.size = Vector3(0.11 * s, 0.05, clen * 0.92)
        gl.mesh = gm
        gl.material_override = crack_mat
        gl.position = Vector3(0.0, 0.02, -clen * 0.48)
        gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(gl)
        ctrl.cracks.append(holder)
    # 18 mảnh giáp kim loại (tấm cong/góc cạnh viền vàng) bắn tung tóe
    var count := int(layer.get("count", 18))
    for i in count:
        var shard := MeshInstance3D.new()
        var bm := BoxMesh.new()
        var w := rng.randf_range(0.26, 0.52) * s
        var h := rng.randf_range(0.24, 0.48) * s
        bm.size = Vector3(w, h, 0.07 * s)
        shard.mesh = bm
        shard.material_override = steel_mat if i % 3 != 0 else gold_mat
        shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(shard)
        var ang := (TAU * float(i) / float(count)) + rng.randf_range(-0.25, 0.25)
        shard.position = Vector3(cos(ang) * 0.28, rng.randf_range(0.75, 1.45), sin(ang) * 0.28)
        shard.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
        var vh := rng.randf_range(2.8, 6.2) * s
        var vy := rng.randf_range(3.5, 7.2)
        ctrl.shards.append({
            "node": shard,
            "vel": Vector3(cos(ang) * vh, vy, sin(ang) * vh),
            "spin": Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0)),
        })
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

# 4. CHIẾN MÃ ÁNH SÁNG (Horse_White.gltf quay đúng hướng -Z, chạy Gallop, tô ánh sáng vàng rực)
class _LightMountFx extends SkillFxNode:
    var follow_ref: WeakRef = null
    var follow_offset := Vector3(0.0, 0.0, -1.2)
    var follow_time := 0.55
    var gallop_speed := 10.5
    var gallop_dir := Vector3.FORWARD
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
                rotation.y = lerp_angle(rotation.y, host.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
                gallop_dir = Basis(Vector3.UP, rotation.y) * Vector3.FORWARD
        else:
            global_position += gallop_dir * gallop_speed * delta
        for sp: Dictionary in sparks:
            var node: Node3D = sp["node"]
            if not is_instance_valid(node):
                continue
            var u := fmod(t * 2.8 + float(sp["phase"]), 1.0)
            node.position = Vector3(float(sp["x"]), lerpf(0.15, 0.72, u), lerpf(0.4, 3.2, u))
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
    ctrl.start_scale = 0.72
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.74))
    ctrl.follow_time = float(layer.get("follow_time", 0.55))
    ctrl.gallop_speed = float(layer.get("travel", 9.5))
    ctrl.gallop_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var horse_path := "res://assets/quaternius/animals/Horse_White.gltf"
    var packed := load(horse_path) as PackedScene
    var base_mat := StandardMaterial3D.new()
    base_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    base_mat.albedo_color = Color(color, 0.94)
    var rim_mat := ShaderMaterial.new()
    rim_mat.shader = SPIRIT_SHADER
    rim_mat.set_shader_parameter("intensity", 2.2)
    rim_mat.set_shader_parameter("body_alpha", 0.22)
    rim_mat.set_shader_parameter("rim_power", 1.6)
    base_mat.next_pass = rim_mat
    ctrl.fade_mats.append({"mat": base_mat, "alpha": 0.94})
    if packed != null:
        var horse := packed.instantiate() as Node3D
        # Horse_White.gltf gốc quay mặt về +Z -> xoay PI quanh Y để phi thẳng về phía trước (-Z)!
        horse.rotation.y = PI
        var hs := float(layer.get("horse_scale", 0.85)) * s
        horse.scale = Vector3.ONE * hs
        for node in horse.find_children("*", "MeshInstance3D", true, false):
            var mi := node as MeshInstance3D
            mi.material_override = base_mat
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(horse)
        var ap := horse.find_child("AnimationPlayer", true, false) as AnimationPlayer
        if ap != null:
            for anim_name in ap.get_animation_list():
                if "gallop" in String(anim_name).to_lower():
                    ap.speed_scale = 1.65
                    ap.play(anim_name)
                    break
    # Hai dải ánh sáng vàng lướt dọc thân chiến mã + tia vó ngựa
    var trail_mat := _make_fx_mat(Color("#FFF2A8"), 0.78, true)
    ctrl.fade_mats.append({"mat": trail_mat, "alpha": 0.78})
    for side_x: float in [-0.72, 0.72]:
        var rib := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.08 * s, 0.28 * s, 2.8 * s)
        rib.mesh = bm
        rib.material_override = trail_mat
        rib.position = Vector3(side_x * s, 1.15 * s, 0.65 * s)
        rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(rib)
    var spark_m := SphereMesh.new()
    spark_m.radius = 0.14 * s
    spark_m.height = 0.28 * s
    for i in 10:
        var sp := MeshInstance3D.new()
        sp.mesh = spark_m
        sp.material_override = trail_mat
        sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(sp)
        ctrl.sparks.append({"node": sp, "x": (-0.45 if i % 2 == 0 else 0.45) * s, "phase": float(i) / 10.0})
    if bool(layer.get("follow", true)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.follow_offset = _vec(layer.get("offset", [0.0, 0.0, -1.25]))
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
        var sides := 8
        var seg_w := 2.0 * radius * sin(PI / float(sides)) * 0.86
        var wall_h := 1.45 if mode == "citadel" else 1.25
        for i in sides:
            var a0 := TAU * float(i) / float(sides)
            var a_mid := a0 + PI / float(sides)
            # Cột góc thành trì
            var pil := MeshInstance3D.new()
            var pm := BoxMesh.new()
            pm.size = Vector3(0.55, wall_h + 0.95, 0.55)
            pil.mesh = pm
            pil.material_override = stone_mat
            pil.position = Vector3(sin(a0) * radius, (wall_h + 0.95) * 0.5, -cos(a0) * radius)
            pil.rotation.y = -a0
            pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(pil)
            # Đỉnh trụ ánh vàng
            var cap := MeshInstance3D.new()
            var cm := BoxMesh.new()
            cm.size = Vector3(0.72, 0.22, 0.72)
            cap.mesh = cm
            cap.material_override = gold_mat
            cap.position = Vector3(sin(a0) * radius, wall_h + 1.02, -cos(a0) * radius)
            cap.rotation.y = -a0
            cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(cap)
            # Bức tường có lỗ châu mai nối giữa 2 cột
            var wall := MeshInstance3D.new()
            var wm := BoxMesh.new()
            wm.size = Vector3(seg_w, wall_h, 0.34)
            wall.mesh = wm
            wall.material_override = stone_mat
            wall.position = Vector3(sin(a_mid) * radius * 0.94, wall_h * 0.5, -cos(a_mid) * radius * 0.94)
            wall.rotation.y = -a_mid
            wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(wall)
            # Thanh viền vàng trên đỉnh tường + 2 răng châu mai
            for mr: float in [-0.28, 0.28]:
                var merlon := MeshInstance3D.new()
                var mm := BoxMesh.new()
                mm.size = Vector3(seg_w * 0.26, 0.38, 0.38)
                merlon.mesh = mm
                merlon.material_override = gold_mat
                var side_dir := Vector3(cos(a_mid), 0.0, sin(a_mid))
                merlon.position = wall.position + Vector3(0.0, wall_h * 0.5 + 0.18, 0.0) + side_dir * (seg_w * mr)
                merlon.rotation.y = -a_mid
                merlon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                holder.add_child(merlon)
            # Khiên hiệp sĩ gắn trên mặt ngoài các trụ chẵn, cờ phấp phới trên các trụ lẻ
            if i % 2 == 0:
                var sh := _build_heraldic_shield_node(0.88, 1.08, gold_mat, glow_mat, glow_mat)
                sh.position = Vector3(sin(a0) * (radius + 0.38), 1.35, -cos(a0) * (radius + 0.38))
                sh.rotation.y = -a0
                holder.add_child(sh)
            if i % 2 == 0 or mode == "citadel":
                var pole := MeshInstance3D.new()
                var pom := CylinderMesh.new()
                pom.top_radius = 0.04
                pom.bottom_radius = 0.05
                pom.height = 2.0
                pole.mesh = pom
                pole.material_override = gold_mat
                pole.position = Vector3(sin(a0) * radius, wall_h + 1.9, -cos(a0) * radius)
                pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                holder.add_child(pole)
                if i % 2 == 1 or mode == "citadel":
                    var flag := MeshInstance3D.new()
                    var fm := BoxMesh.new()
                    fm.size = Vector3(0.95, 0.62, 0.04)
                    flag.mesh = fm
                    flag.material_override = banner_mat
                    flag.position = pole.position + Vector3(0.48, 0.58, 0.0)
                    flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    holder.add_child(flag)
                    ctrl.banners.append(flag)
        # Mái vòm khiên trong suốt + 4 vòm gân ánh sáng phía trên (chỉ hiện khung trong suốt, không che kín nhân vật)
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
        # Các vòng gân sáng ngang của mái vòm khiên
        for h_frac: float in [0.42, 0.72]:
            var rr := radius * 0.95 * cos(h_frac * PI * 0.45)
            var yy := 0.4 + radius * 1.15 * sin(h_frac * PI * 0.45) * 0.55
            var rib := MeshInstance3D.new()
            rib.mesh = _build_ring_mesh(rr - 0.07, rr + 0.07, 24)
            rib.material_override = glow_mat
            rib.position = Vector3(0.0, yy, 0.0)
            rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            dome_holder.add_child(rib)
    else:
        # mode == "banner_camp" (Vùng Pháo Đài): cắm cờ lớn giữa vùng + 4 cọc khiên + tia lửa thiêu đốt
        var pole := MeshInstance3D.new()
        var pom := CylinderMesh.new()
        pom.top_radius = 0.07
        pom.bottom_radius = 0.09
        pom.height = 4.2
        pole.mesh = pom
        pole.material_override = gold_mat
        pole.position = Vector3(0.0, 2.1, 0.0)
        pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(pole)
        var flag := MeshInstance3D.new()
        var fm := BoxMesh.new()
        fm.size = Vector3(1.5, 1.05, 0.06)
        flag.mesh = fm
        flag.material_override = banner_mat
        flag.position = Vector3(0.76, 3.45, 0.0)
        flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(flag)
        ctrl.banners.append(flag)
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
            var u := clampf(t / maxf(lifetime * 0.55, 0.08), 0.0, 1.0)
            var ease_u := 1.0 - pow(1.0 - u, 3.0)
            if spear_main != null and is_instance_valid(spear_main):
                spear_main.position.z = lerpf(-0.3, -distance * 0.45, ease_u)
                spear_main.scale = Vector3(1.0, 1.0, lerpf(0.35, 1.15, ease_u))
            for item: Dictionary in items:
                var node: Node3D = item["node"]
                if is_instance_valid(node):
                    var ru := clampf((t - float(item["delay"])) / 0.24, 0.0, 1.0)
                    node.visible = t >= float(item["delay"])
                    node.scale = Vector3.ONE * lerpf(0.4, 1.55, ru)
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
                if lt < 0.0 or lt > 0.38:
                    sp.visible = false
                    continue
                sp.visible = true
                var u := clampf(lt / 0.24, 0.0, 1.0)
                var dir: Vector3 = item["dir"]
                var base_p: Vector3 = item["base"]
                sp.position = base_p + dir * lerpf(0.2, 4.4, u)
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
        var sp := _build_spear_node(ctrl.distance * 1.05, shaft_mat, head_mat, glow_mat)
        sp.scale = Vector3(1.5, 1.5, 1.0)
        sp.position = Vector3(float(layer.get("side_x", 0.0)), float(layer.get("height", 1.15)), -0.3)
        ctrl.add_child(sp)
        ctrl.spear_main = sp
        for k in 3:
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(0.26 * s, 0.48 * s, 20)
            ring.material_override = glow_mat
            ring.rotation.x = PI * 0.5
            ring.position = Vector3(float(layer.get("side_x", 0.0)), float(layer.get("height", 1.1)), -1.1 - float(k) * 1.45)
            ring.visible = false
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(ring)
            ctrl.items.append({"node": ring, "delay": float(k) * 0.04})
    elif ctrl.mode == "vortex":
        # Thương cắm thẳng ở tâm cột lốc + 10 ngọn giáo xoay quanh trục + dải gió xanh thép
        var center_sp := _build_spear_node(3.4 * s, shaft_mat, head_mat, glow_mat)
        center_sp.rotation.x = -PI * 0.5
        center_sp.position = Vector3(0.0, 3.3 * s, 0.0)
        ctrl.add_child(center_sp)
        var core_cyl := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 1.65 * s
        cm.bottom_radius = 0.58 * s
        cm.height = 4.2 * s
        cm.radial_segments = 16
        core_cyl.mesh = cm
        var wind_mat := _make_fx_mat(color, 0.24, true)
        ctrl.fade_mats.append({"mat": wind_mat, "alpha": 0.24})
        core_cyl.material_override = wind_mat
        core_cyl.position = Vector3(0.0, 2.1 * s, 0.0)
        core_cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(core_cyl)
        var spear_count := int(layer.get("count", 10))
        for i in spear_count:
            var ang := TAU * float(i) / float(spear_count)
            var frac := float(i % 4) / 3.0
            var r := lerpf(1.25, 2.55, frac) * s
            var y := lerpf(0.75, 3.45, frac) * s
            var sp := _build_spear_node(2.65 * s, shaft_mat, head_mat, glow_mat)
            sp.scale = Vector3(1.3, 1.3, 1.0)
            sp.rotation.x = deg_to_rad(-24.0)
            sp.position = Vector3(cos(ang) * r, y, sin(ang) * r)
            ctrl.add_child(sp)
            ctrl.items.append({"node": sp, "ang": ang, "r": r, "y": y, "spd": 5.8 + frac * 2.2})
        for k in 3:
            var rb := MeshInstance3D.new()
            rb.mesh = _build_ring_mesh((1.1 + float(k) * 0.55) * s, (1.32 + float(k) * 0.55) * s, 28)
            rb.material_override = head_mat
            rb.position = Vector3(0.0, (0.45 + float(k) * 1.15) * s, 0.0)
            rb.rotation.x = deg_to_rad(10.0 if k % 2 == 0 else -10.0)
            rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(rb)
            ctrl.items.append({"node": rb, "ang": float(k) * 1.2, "spd": -7.0 if k % 2 == 0 else 8.0, "is_ribbon": true})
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
        var sp := _build_spear_node(3.1 * s, shaft_mat, head_mat, glow_mat)
        sp.scale = Vector3(1.3, 1.3, 1.1)
        sp.position = Vector3(0.0, 1.05, -0.5)
        ctrl.add_child(sp)
        ctrl.spear_main = sp
        # Vệt gió xoắn dọc quãng lao
        for k in 5:
            var ring := MeshInstance3D.new()
            ring.mesh = _build_ring_mesh(0.45 * s, 0.72 * s, 20)
            ring.material_override = glow_mat if k % 2 == 0 else head_mat
            ring.rotation.x = PI * 0.5
            ring.position = Vector3(0.0, 1.05, -1.2 - float(k) * (ctrl.distance / 5.5))
            ring.visible = false
            ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(ring)
            ctrl.items.append({"node": ring, "delay": float(k) * 0.05})
    elif ctrl.mode == "v_dash":
        # Hai đường lao tạo CHỮ V rõ rệt phía trước người chơi: (0,0,-0.3) -> (-2.9,0,-5.3) -> (+2.9,0,-1.2)
        var p0 := Vector3(0.0, 1.05, -0.30)
        var p_apex := Vector3(-2.85 * s, 1.05, -5.25 * s)
        var p_end := Vector3(2.95 * s, 1.05, -1.25 * s)
        for seg_idx in 2:
            var a_p := p0 if seg_idx == 0 else p_apex
            var b_p := p_apex if seg_idx == 0 else p_end
            var seg_v := b_p - a_p
            var seg_len := seg_v.length()
            var seg_yaw := atan2(-seg_v.x, -seg_v.z)
            # Vệt gió sáng trải dài dọc từng cạnh chữ V
            var beam_holder := Node3D.new()
            beam_holder.position = a_p
            beam_holder.rotation.y = seg_yaw
            ctrl.add_child(beam_holder)
            var bm := BoxMesh.new()
            bm.size = Vector3(0.78 * s, 0.20 * s, seg_len)
            var beam_mi := MeshInstance3D.new()
            beam_mi.mesh = bm
            beam_mi.material_override = shaft_mat if seg_idx == 0 else glow_mat
            beam_mi.position = Vector3(0.0, 0.0, -seg_len * 0.5)
            beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            beam_holder.add_child(beam_mi)
            # Dải sáng trên đất cho dễ đọc chữ V từ góc nhìn trên cao
            var g_mi := MeshInstance3D.new()
            var gm := BoxMesh.new()
            gm.size = Vector3(0.98 * s, 0.06, seg_len)
            g_mi.mesh = gm
            g_mi.material_override = glow_mat
            g_mi.position = Vector3(0.0, -0.95, -seg_len * 0.5)
            g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            beam_holder.add_child(g_mi)
            var g_core := MeshInstance3D.new()
            var gcm := BoxMesh.new()
            gcm.size = Vector3(0.32 * s, 0.08, seg_len)
            g_core.mesh = gcm
            g_core.material_override = head_mat
            g_core.position = Vector3(0.0, -0.93, -seg_len * 0.5)
            g_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            beam_holder.add_child(g_core)
            ctrl.items.append({"node": beam_holder, "kind": "leg1_beam" if seg_idx == 0 else "leg2_beam"})
            # Mũi giáo dẫn đầu mỗi đoạn
            var sp := _build_spear_node(3.0 * s, shaft_mat, head_mat, glow_mat)
            sp.scale = Vector3(1.4, 1.4, 1.0)
            sp.position = a_p
            sp.rotation.y = seg_yaw
            ctrl.add_child(sp)
            ctrl.items.append({"node": sp, "kind": "spear1" if seg_idx == 0 else "spear2", "p0": a_p, "p1": b_p})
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
        var count := int(layer.get("count", 20))
        for i in count:
            var frac := float(i % 5) / 4.0 - 0.5
            var ang := deg_to_rad(frac * 56.0 + (6.0 if i % 2 == 0 else -6.0))
            var sp := _build_spear_node(2.4 * s, shaft_mat, head_mat, glow_mat)
            sp.rotation.y = ang
            var base_p := Vector3(sin(ang) * 0.4, 0.85 + float(i % 3) * 0.32, -0.35)
            sp.position = base_p
            sp.visible = false
            ctrl.add_child(sp)
            var dir := Vector3(-sin(ang), 0.0, -cos(ang))
            ctrl.items.append({"node": sp, "base": base_p, "dir": dir, "delay": float(i) * 0.042})
    elif ctrl.mode == "dragon":
        # Rồng gió xanh-thép uốn lượn lao qua trận địa
        var seg_count := 12
        for i in seg_count:
            var seg := Node3D.new()
            var rad := lerpf(0.68, 0.22, float(i) / float(seg_count - 1)) * s
            var body := MeshInstance3D.new()
            if i == 0:
                # Đầu rồng góc cạnh + 2 sừng gió
                var hm := BoxMesh.new()
                hm.size = Vector3(1.1 * s, 0.78 * s, 1.45 * s)
                body.mesh = hm
                body.material_override = head_mat
                for sgn: float in [-1.0, 1.0]:
                    var horn := MeshInstance3D.new()
                    var hcm := CylinderMesh.new()
                    hcm.top_radius = 0.02
                    hcm.bottom_radius = 0.12 * s
                    hcm.height = 1.1 * s
                    horn.mesh = hcm
                    horn.material_override = glow_mat
                    horn.position = Vector3(sgn * 0.45 * s, 0.42 * s, 0.45 * s)
                    horn.rotation = Vector3(deg_to_rad(-55.0), 0.0, sgn * deg_to_rad(-22.0))
                    horn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    seg.add_child(horn)
            else:
                var sm := SphereMesh.new()
                sm.radius = rad
                sm.height = rad * 2.1
                body.mesh = sm
                body.material_override = glow_mat if i % 2 == 1 else head_mat
            body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            seg.add_child(body)
            if i % 2 == 0:
                var wr := MeshInstance3D.new()
                wr.mesh = _build_ring_mesh(rad * 1.15, rad * 1.65, 16)
                wr.material_override = glow_mat
                wr.rotation.x = PI * 0.5
                wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                seg.add_child(wr)
            seg.visible = false
            ctrl.add_child(seg)
            ctrl.dragon_segs.append(seg)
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
        _add_vine_segment(parent, prev, cur, 0.055, mat_core)
        _add_vine_segment(parent, prev, cur, 0.145, mat_glow)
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
    var node_m := SphereMesh.new()
    node_m.radius = 0.28 * s
    node_m.height = 0.56 * s
    for i in range(pts.size() - 1):
        _add_jagged_bolt(ctrl, pts[i], pts[i + 1], mat_core, mat_glow, 0.36 * s, rng)
        var orb := MeshInstance3D.new()
        orb.mesh = node_m
        orb.material_override = mat_glow
        orb.position = pts[i + 1]
        orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(orb)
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
            var su := clampf(t / 0.16, 0.0, 1.0)
            slam_arc.rotation.x = deg_to_rad(lerpf(-65.0, 28.0, su))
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
    var gold_mat := _make_fx_mat(color, 0.95, true)
    var white_mat := _make_fx_mat(Color("#FFFCE0"), 0.98, true)
    ctrl.fade_mats = [{"mat": gold_mat, "alpha": 0.95}, {"mat": white_mat, "alpha": 0.98}]
    # Dấu ấn thánh giá / đầu búa vàng rõ nét in phẳng trên mặt đất
    var cross_len := 2.4 * s
    var cv := MeshInstance3D.new()
    var cvm := BoxMesh.new()
    cvm.size = Vector3(0.36 * s, 0.05, cross_len)
    cv.mesh = cvm
    cv.material_override = gold_mat
    cv.position = Vector3(0.0, 0.07, 0.0)
    cv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(cv)
    var ch := MeshInstance3D.new()
    var chm := BoxMesh.new()
    chm.size = Vector3(cross_len * 0.78, 0.05, 0.36 * s)
    ch.mesh = chm
    ch.material_override = white_mat
    ch.position = Vector3(0.0, 0.08, -cross_len * 0.16)
    ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(ch)
    var seal_ring := MeshInstance3D.new()
    seal_ring.mesh = _build_ring_mesh(1.18 * s, 1.42 * s, 28)
    seal_ring.material_override = gold_mat
    seal_ring.position = Vector3(0.0, 0.07, 0.0)
    seal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(seal_ring)
    # Vệt nện chuỳ vàng đập từ trên xuống
    var arc_holder := Node3D.new()
    arc_holder.position = Vector3(0.0, 0.2, 0.85)
    ctrl.add_child(arc_holder)
    var mace_head := MeshInstance3D.new()
    var mhm := BoxMesh.new()
    mhm.size = Vector3(0.75 * s, 0.48 * s, 0.48 * s)
    mace_head.mesh = mhm
    mace_head.material_override = white_mat
    mace_head.position = Vector3(0.0, 1.35 * s, -0.85)
    mace_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    arc_holder.add_child(mace_head)
    var streak := MeshInstance3D.new()
    var stm := BoxMesh.new()
    stm.size = Vector3(0.24 * s, 1.6 * s, 0.16 * s)
    streak.mesh = stm
    streak.material_override = gold_mat
    streak.position = Vector3(0.0, 0.8 * s, -0.85)
    streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    arc_holder.add_child(streak)
    ctrl.slam_arc = arc_holder
    # Nếu có heal_ring (3_11 Chuỳ Phán Xử · Vòng Chữa Lành): thêm vòng sáng xanh-vàng 4m + dấu "+" bay lên
    if bool(layer.get("heal_ring", false)):
        var heal_mat := _make_fx_mat(Color("#5CFF9D"), 0.88, true)
        ctrl.fade_mats.append({"mat": heal_mat, "alpha": 0.88})
        var hr := MeshInstance3D.new()
        hr.mesh = _build_ring_mesh(0.84, 1.0, 36)
        hr.material_override = heal_mat
        hr.position = Vector3(0.0, 0.10, 0.0)
        hr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(hr)
        ctrl.heal_ring = hr
        for i in 8:
            var ang := TAU * float(i) / 8.0
            var r_m := ctrl.heal_r * 0.65
            var plus := Node3D.new()
            var bp := Vector3(cos(ang) * r_m, 0.4 + float(i % 3) * 0.25, sin(ang) * r_m)
            plus.position = bp
            for sz: Vector3 in [Vector3(0.32, 0.1, 0.08), Vector3(0.1, 0.32, 0.08)]:
                var bar := MeshInstance3D.new()
                var bm := BoxMesh.new()
                bm.size = sz * s
                bar.mesh = bm
                bar.material_override = heal_mat
                bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                plus.add_child(bar)
            ctrl.add_child(plus)
            ctrl.plus_motes.append({"node": plus, "base": bp})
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
        var fmesh := _build_feather_mesh(1.35 * s, 0.48 * s)
        var center_off := Vector3(0.0, 0.0, float(layer.get("feather_z", -1.4)))
        for i in fcount:
            var ang := TAU * float(i) / float(fcount)
            var fmi := MeshInstance3D.new()
            fmi.mesh = fmesh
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
    # Quả cầu mặt trời rực rỡ
    var orb := MeshInstance3D.new()
    var om := SphereMesh.new()
    om.radius = 0.72 * s
    om.height = 1.44 * s
    orb.mesh = om
    orb.material_override = core_mat
    orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    sun_holder.add_child(orb)
    var corona := MeshInstance3D.new()
    var com := SphereMesh.new()
    com.radius = 1.05 * s
    com.height = 2.10 * s
    corona.mesh = com
    corona.material_override = corona_mat
    corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    sun_holder.add_child(corona)
    # 12 tia mặt trời nhọn tỏa đều quanh quả cầu
    var rays := Node3D.new()
    sun_holder.add_child(rays)
    ctrl.rays_node = rays
    var spike_m := CylinderMesh.new()
    spike_m.top_radius = 0.01
    spike_m.bottom_radius = 0.16 * s
    spike_m.height = 1.35 * s
    spike_m.radial_segments = 4
    for i in 12:
        var ang := TAU * float(i) / 12.0
        var elev := 0.35 if i % 2 == 0 else -0.35
        var dir := Vector3(cos(ang) * cos(elev), sin(elev), sin(ang) * cos(elev)).normalized()
        var sp := MeshInstance3D.new()
        sp.mesh = spike_m
        sp.material_override = ray_mat
        sp.position = dir * (1.28 * s)
        var ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
        var xa := ref.cross(dir).normalized()
        var za := xa.cross(dir).normalized()
        sp.basis = Basis(xa, dir, za)
        sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        rays.add_child(sp)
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
    gr.mesh = _build_ring_mesh(2.1 * s, 2.55 * s, 32)
    gr.material_override = ray_mat
    gr.position = Vector3(0.0, 0.08, 0.0)
    gr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(gr)
    var caster := _find_caster(parent, at)
    if caster != null:
        ctrl.follow_ref = weakref(caster)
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
    ctrl.lifetime = life if life > 0.0 else 1.55
    ctrl.grow_time = 0.06
    ctrl.start_scale = 0.85
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.78))
    var target_p := hit_pos if hit_pos.is_finite() else (at + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -3.2))
    parent.add_child(ctrl)
    ctrl.global_position = target_p
    ctrl.rotation.y = yaw
    var gold_mat := _make_fx_mat(color, 0.95, true)
    var crim_mat := _make_fx_mat(Color("#FF4638"), 0.94, true)
    var white_mat := _make_fx_mat(Color("#FFFCE8"), 0.96, true)
    ctrl.fade_mats = [{"mat": gold_mat, "alpha": 0.95}, {"mat": crim_mat, "alpha": 0.94}, {"mat": white_mat, "alpha": 0.96}]
    # Giai đoạn 1: Ấn phán quyết trên đất + trên đầu mục tiêu
    var br := Node3D.new()
    ctrl.add_child(br)
    ctrl.brand = br
    var ring := MeshInstance3D.new()
    ring.mesh = _build_ring_mesh(1.8 * s, 2.15 * s, 24)
    ring.material_override = crim_mat
    ring.position = Vector3(0.0, 0.09, 0.0)
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    br.add_child(ring)
    var seal := MeshInstance3D.new()
    seal.mesh = _build_ring_mesh(0.75 * s, 0.95 * s, 6)
    seal.material_override = gold_mat
    seal.position = Vector3(0.0, 2.35, 0.0)
    seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    br.add_child(seal)
    # Giai đoạn 2: 4 dây xiềng vàng-đỏ giằng mục tiêu + thanh thánh giá đâm xuống
    var ch := Node3D.new()
    ch.visible = false
    ctrl.add_child(ch)
    ctrl.chains = ch
    for i in 4:
        var ang := TAU * float(i) / 4.0 + PI * 0.25
        var p_out := Vector3(cos(ang) * 2.5 * s, 2.6, sin(ang) * 2.5 * s)
        var p_in := Vector3(cos(ang) * 0.35, 0.85, sin(ang) * 0.35)
        _add_vine_segment(ch, p_out, p_in, 0.09 * s, gold_mat)
    var cb := Node3D.new()
    cb.position = Vector3(0.0, 4.8, 0.0)
    cb.visible = false
    ctrl.add_child(cb)
    ctrl.cross_blade = cb
    var cv := MeshInstance3D.new()
    var cvm := BoxMesh.new()
    cvm.size = Vector3(0.32 * s, 3.2 * s, 0.16 * s)
    cv.mesh = cvm
    cv.material_override = white_mat
    cv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cb.add_child(cv)
    var chb := MeshInstance3D.new()
    var chbm := BoxMesh.new()
    chbm.size = Vector3(1.85 * s, 0.32 * s, 0.16 * s)
    chb.mesh = chbm
    chb.material_override = crim_mat
    chb.position = Vector3(0.0, 0.72 * s, 0.0)
    chb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cb.add_child(chb)
    # Giai đoạn 3: Chuỗi 5 vụ nổ nguyên tố quanh mục tiêu (lửa, băng, sét, gió, ánh sáng)
    var elem_cols := [Color("#FF6B2B"), Color("#4CE0FF"), Color("#C064FF"), Color("#5BFF9E"), Color("#FFE066")]
    var bm_sph := SphereMesh.new()
    bm_sph.radius = 0.85 * s
    bm_sph.height = 1.70 * s
    for i in elem_cols.size():
        var ang := TAU * float(i) / float(elem_cols.size())
        var bmat := _make_fx_mat(elem_cols[i], 0.0, true)
        var bholder := Node3D.new()
        bholder.position = Vector3(cos(ang) * 1.95 * s, 0.85, sin(ang) * 1.95 * s)
        bholder.visible = false
        ctrl.add_child(bholder)
        var sph := MeshInstance3D.new()
        sph.mesh = bm_sph
        sph.material_override = bmat
        sph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        bholder.add_child(sph)
        var brg := MeshInstance3D.new()
        brg.mesh = _build_ring_mesh(0.72 * s, 1.05 * s, 20)
        brg.material_override = bmat
        brg.position = Vector3(0.0, -0.75, 0.0)
        brg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        bholder.add_child(brg)
        ctrl.bursts.append({"node": bholder, "mat": bmat, "delay": 0.44 + float(i) * 0.11})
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
        var u_out := clampf(t / 0.22, 0.0, 1.0)
        var u_pull := clampf((t - 0.30) / 0.38, 0.0, 1.0)
        var tip_frac := lerpf(0.08, 1.0, u_out) if t < 0.30 else lerpf(1.0, 0.16, u_pull * u_pull)
        var cur_tip := Vector3(0.0, 1.05, 0.0).lerp(target_local, tip_frac)
        if hook_head != null and is_instance_valid(hook_head):
            hook_head.position = cur_tip
        if chain_beam != null and is_instance_valid(chain_beam):
            var dist := maxf(0.2, cur_tip.distance_to(Vector3(0.0, 1.05, 0.0)))
            chain_beam.scale = Vector3(1.0, 1.0, dist)
        if bind_ring != null and is_instance_valid(bind_ring):
            bind_ring.visible = t >= 0.20
            bind_ring.position = Vector3(cur_tip.x, 1.05, cur_tip.z)
            bind_ring.rotation.y = t * 6.0
        for fm: Dictionary in fade_mats:
            var mat: StandardMaterial3D = fm["mat"]
            if mat != null:
                mat.albedo_color.a = float(fm["alpha"]) * out_a
        super._process(delta)

static func _spawn_aether_chain(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _AetherChainFx.new()
    ctrl.lifetime = life if life > 0.0 else 0.78
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var reach := float(layer.get("distance", 4.8)) * s
    if hit_pos.is_finite() and hit_pos.distance_to(at) > 1.2:
        reach = minf(6.2, hit_pos.distance_to(at))
    ctrl.target_local = Vector3(0.0, 1.05, -reach)
    var blue_mat := _make_fx_mat(color, 0.96, false)
    var white_mat := _make_fx_mat(Color("#EEFAFF"), 0.98, true)
    ctrl.fade_mats = [{"mat": blue_mat, "alpha": 0.96}, {"mat": white_mat, "alpha": 0.98}]
    var beam_holder := Node3D.new()
    beam_holder.position = Vector3(0.0, 1.05, 0.0)
    ctrl.add_child(beam_holder)
    var bm := CylinderMesh.new()
    bm.top_radius = 0.16 * s
    bm.bottom_radius = 0.16 * s
    bm.height = 1.0
    var beam := MeshInstance3D.new()
    beam.mesh = bm
    beam.material_override = blue_mat
    beam.rotation.x = PI * 0.5
    beam.position = Vector3(0.0, 0.0, -0.5)
    beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    beam_holder.add_child(beam)
    for k in 5:
        var lk := MeshInstance3D.new()
        lk.mesh = _build_ring_mesh(0.18 * s, 0.30 * s, 12)
        lk.material_override = white_mat
        lk.rotation.x = PI * 0.5
        lk.position = Vector3(0.0, 0.0, -0.15 - float(k) * 0.18)
        lk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        beam_holder.add_child(lk)
    ctrl.chain_beam = beam_holder
    var hook := _build_spear_node(1.75 * s, blue_mat, white_mat, blue_mat)
    hook.scale = Vector3(1.4, 1.4, 1.0)
    hook.position = Vector3(0.0, 1.05, -0.4)
    ctrl.add_child(hook)
    ctrl.hook_head = hook
    var ring := MeshInstance3D.new()
    ring.mesh = _build_ring_mesh(0.65 * s, 0.92 * s, 20)
    ring.material_override = white_mat
    ring.visible = false
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(ring)
    ctrl.bind_ring = ring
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
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var rock_mat := _make_fx_mat(Color("#8B6E4B"), 0.96, false)
    var gold_mat := _make_fx_mat(color, 0.92, true)
    ctrl.fade_mats = [{"mat": rock_mat, "alpha": 0.96}, {"mat": gold_mat, "alpha": 0.92}]
    var ring := MeshInstance3D.new()
    ring.mesh = _build_ring_mesh(1.55 * s, 2.05 * s, 24)
    ring.material_override = gold_mat
    ring.position = Vector3(0.0, 0.07, 0.0)
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ctrl.add_child(ring)
    # 6 móng/móc đá vàng trồi lên nghiêng vào tâm ghim chân địch
    var spike_m := CylinderMesh.new()
    spike_m.top_radius = 0.04 * s
    spike_m.bottom_radius = 0.36 * s
    spike_m.height = 2.1 * s
    spike_m.radial_segments = 5
    for i in 6:
        var ang := TAU * float(i) / 6.0
        var pivot := Node3D.new()
        pivot.position = Vector3(cos(ang) * 1.95 * s, 0.0, sin(ang) * 1.95 * s)
        pivot.rotation.y = -ang + PI * 0.5
        ctrl.add_child(pivot)
        var sp := MeshInstance3D.new()
        sp.mesh = spike_m
        sp.material_override = rock_mat if i % 2 == 0 else gold_mat
        sp.position = Vector3(0.0, 0.95 * s, 0.32 * s)
        sp.rotation.x = deg_to_rad(-28.0)
        sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pivot.add_child(sp)
        ctrl.claws.append({"node": pivot, "ang": ang, "r_out": 1.95 * s, "r_in": 1.25 * s})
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
    root.add_child(_make_billboard_halo(head_r * 3.8, TEX_SOFT_GLOW, core_col, 1.55))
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
    # Hố cháy texture scorch + ngọn lửa cuộn động quanh miệng hố
    var scorch := Node3D.new()
    impact.add_child(scorch)
    var pit := MeshInstance3D.new()
    pit.mesh = _make_ground_quad(3.6)
    pit.material_override = _get_shared_mat("comet_pit_sh", SH_RUNE, {
        "pattern_tex": K_SCORCH_01, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.25, "spin": 0.0, "distort_strength": 0.03, "fill": 0.14,
    })
    _set_inst_tint(pit, shell_col.lerp(dark_col, 0.35))
    scorch.add_child(pit)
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
    # Shader ngọn lửa sống động dùng texture flame_wisp.png + noise cuộn bốc lên + méo UV
    var flame_mat := _get_shared_mat("firewall_flame_sh", SH_ENERGY, {
        "main_tex": TEX_FLAME_WISP, "noise_tex": TEX_FBM, "intensity": 1.65, "core_boost": 0.88,
        "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 3.8, "edge_soft": 0.14, "head_fade": 0.14, "distort_strength": 0.15,
    })
    var scorch_mat := _get_shared_mat("firewall_scorch_sh", SH_RUNE, {
        "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
        "intensity": 1.35, "spin": 0.18, "distort_strength": 0.06, "noise_scroll": 0.65, "fill": 0.08,
    })
    var flame_big := _build_flame_tongue_mesh(1.35, 2.55)
    var flame_mid := _build_flame_tongue_mesh(1.0, 1.95)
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
            ctrl.flames.append({"node": fl, "delay": float(i % 6) * 0.015, "phase": float(i) * 0.85, "freq": 10.5 + float(i % 4) * 2.1, "scale": Vector3(1.0, h_scale, 1.0)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 28, "lifetime": 0.95, "one_shot": false, "tex": K_FLAME_01, "size": 0.48,
            "shape": "ring", "radius": radius + 0.25, "inner_radius": maxf(0.2, radius - 0.5),
            "direction": Vector3.UP, "spread": 24.0, "vel_min": 1.6, "vel_max": 3.8,
            "gravity": Vector3(0, 0.8, 0), "pos": Vector3(0, 0.3, 0),
        }, col_inner))
    elif mode == "wall":
        var width := float(layer.get("width", 8.2))
        var count := mini(int(layer.get("count", 22)), 20)
        var base_q := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(width + 1.2, 2.2)
        base_q.mesh = pm
        base_q.material_override = _get_shared_mat("firewall_strip_sh", SH_ENERGY, {
            "main_tex": K_SCORCH_01, "noise_tex": TEX_FBM, "intensity": 1.25,
            "scroll_dir": Vector2(0.0, 0.4), "scroll_speed": 1.2, "edge_soft": 0.35, "head_fade": 0.2,
        })
        base_q.position = Vector3(0.0, 0.05, 0.0)
        _set_inst_tint(base_q, col_outer)
        ctrl.add_child(base_q)
        for i in count:
            var u := float(i) / maxf(float(count - 1), 1.0)
            var x := lerpf(-width * 0.5, width * 0.5, u)
            var z := (0.28 if i % 2 == 0 else -0.28)
            var fl := MeshInstance3D.new()
            fl.mesh = flame_big if i % 2 == 0 else flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3(x, 0.04, z)
            fl.rotation.y = float(i % 5) * 0.45
            _set_inst_tint(fl, col_outer if i % 3 == 0 else (col_mid if i % 3 == 1 else col_inner))
            ctrl.add_child(fl)
            var arch := 1.2 + 0.55 * sin(u * PI)
            ctrl.flames.append({"node": fl, "delay": absf(u - 0.5) * 0.14, "phase": float(i) * 0.9, "freq": 11.0 + float(i % 3) * 2.5, "scale": Vector3(1.25, arch, 1.25)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 26, "lifetime": 0.95, "one_shot": false, "tex": K_SPARK_01, "size": 0.3,
            "shape": "box", "extents": Vector3(width * 0.5, 0.3, 0.45), "direction": Vector3.UP,
            "spread": 25.0, "vel_min": 1.8, "vel_max": 4.2, "gravity": Vector3(0, 0.9, 0), "pos": Vector3(0, 0.4, 0),
        }, col_inner))
    elif mode == "trail":
        var length := float(layer.get("length", 6.8))
        var count := 14
        var ribbon := MeshInstance3D.new()
        var rm := PlaneMesh.new()
        rm.size = Vector2(1.6, length)
        ribbon.mesh = rm
        ribbon.material_override = _get_shared_mat("firewall_trail_sh", SH_ENERGY, {
            "main_tex": K_TRACE_01, "noise_tex": TEX_FBM, "intensity": 1.35,
            "scroll_dir": Vector2(0.0, 1.0), "scroll_speed": 2.4, "edge_soft": 0.35, "head_fade": 0.2,
        })
        ribbon.position = Vector3(0.0, 0.05, -length * 0.5)
        _set_inst_tint(ribbon, col_outer)
        ctrl.add_child(ribbon)
        for i in count:
            var u := float(i) / maxf(float(count - 1), 1.0)
            var fl := MeshInstance3D.new()
            fl.mesh = flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3((0.35 if i % 2 == 0 else -0.35), 0.04, -u * length)
            fl.rotation.y = float(i) * 0.7
            _set_inst_tint(fl, col_mid if i % 2 == 0 else col_inner)
            ctrl.add_child(fl)
            ctrl.flames.append({"node": fl, "delay": u * 0.24, "phase": float(i) * 1.1, "freq": 12.0, "scale": Vector3(0.95, 0.85 + 0.35 * (1.0 - u * 0.4), 0.95)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 22, "lifetime": 0.8, "one_shot": false, "tex": K_SPARK_01, "size": 0.26,
            "shape": "box", "extents": Vector3(0.5, 0.2, length * 0.5), "direction": Vector3.UP,
            "spread": 30.0, "vel_min": 1.4, "vel_max": 3.4, "gravity": Vector3(0, 0.8, 0), "pos": Vector3(0, 0.3, -length * 0.5),
        }, col_inner))
    else:
        var f_mesh := _build_feather_mesh(1.35, 0.52)
        var f_mat := _get_shared_mat("phoenix_feather_sh", SH_ENERGY, {
            "main_tex": TEX_STREAKS, "noise_tex": TEX_FBM, "intensity": 1.8, "edge_soft": 0.25, "head_fade": 0.15,
        })
        var count := int(layer.get("count", 14))
        for i in count:
            var ang := float(i) * TAU / float(count)
            var dir := Vector3(cos(ang), 0.0, sin(ang))
            var ft := MeshInstance3D.new()
            ft.mesh = f_mesh
            ft.material_override = f_mat
            ft.position = Vector3(0.0, 1.15, 0.0)
            ft.rotation.y = -ang + PI * 0.5
            _set_inst_tint(ft, col_inner if i % 2 == 0 else col_mid)
            ctrl.add_child(ft)
            ctrl.feathers.append({"node": ft, "dir": dir, "dist": 5.2 + float(i % 3) * 0.75, "y0": 1.15, "arc": 0.85 + float(i % 2) * 0.35, "dur": 0.72, "roll": 5.5 if i % 2 == 0 else -5.5})
        for i in 8:
            var fl := MeshInstance3D.new()
            fl.mesh = flame_mid
            fl.material_override = flame_mat
            fl.position = Vector3((0.28 if i % 2 == 0 else -0.28), 0.04, -float(i) * 0.8)
            _set_inst_tint(fl, col_outer if i % 2 == 0 else col_mid)
            ctrl.add_child(fl)
            ctrl.flames.append({"node": fl, "delay": float(i) * 0.025, "phase": float(i), "freq": 13.0, "scale": Vector3(0.85, 0.9, 0.85)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 24, "lifetime": 0.75, "tex": K_SPARK_01, "size": 0.26, "radius": 0.6,
            "direction": Vector3.UP, "spread": 140.0, "vel_min": 3.0, "vel_max": 6.5, "pos": Vector3(0, 1.0, 0),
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
    if arcane_diamond:
        # Nhịp Phép Thuật: lõi thoi/kim cương phù văn + vòng hào quang xoay, khác hẳn cầu lửa
        var dia := MeshInstance3D.new()
        var dm := CylinderMesh.new()
        dm.top_radius = 0.01
        dm.bottom_radius = r * 1.1
        dm.height = r * 2.2
        dm.radial_segments = 4
        dia.mesh = dm
        dia.material_override = core_mat
        dia.rotation.x = -PI * 0.5
        dia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        spin.add_child(dia)
        var halo := MeshInstance3D.new()
        halo.mesh = _build_ring_mesh(r * 1.15, r * 1.65, 6)
        halo.material_override = outer_mat
        halo.rotation.x = PI * 0.5
        halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        spin.add_child(halo)
        var tail := MeshInstance3D.new()
        var tm := CylinderMesh.new()
        tm.top_radius = r * 0.85
        tm.bottom_radius = 0.02
        tm.height = r * 5.2
        tm.radial_segments = 6
        tail.mesh = tm
        tail.material_override = outer_mat
        tail.rotation.x = PI * 0.5
        tail.position = Vector3(0.0, 0.0, r * 2.6)
        tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(tail)
    else:
        var core := MeshInstance3D.new()
        var cm := SphereMesh.new()
        cm.radius = r
        cm.height = r * 2.0
        cm.radial_segments = 12
        cm.rings = 8
        core.mesh = cm
        core.material_override = core_mat
        core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        spin.add_child(core)
        var shell := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = r * 1.42
        sm.height = r * 2.84
        sm.radial_segments = 10
        sm.rings = 6
        shell.mesh = sm
        shell.material_override = outer_mat
        shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        spin.add_child(shell)
        var tail := MeshInstance3D.new()
        var tm := CylinderMesh.new()
        tm.top_radius = r * 1.25
        tm.bottom_radius = 0.03
        tm.height = r * 5.8
        tm.radial_segments = 10
        tail.mesh = tm
        tail.material_override = outer_mat
        tail.rotation.x = PI * 0.5
        tail.position = Vector3(0.0, 0.0, r * 2.9)
        tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(tail)
        if winged:
            var w_mesh := _build_feather_mesh(r * 3.2, r * 1.2)
            for sgn: float in [-1.0, 1.0]:
                var w := MeshInstance3D.new()
                w.mesh = w_mesh
                w.material_override = core_mat
                w.position = Vector3(sgn * r * 0.7, 0.0, r * 0.4)
                w.rotation.y = sgn * deg_to_rad(-145.0)
                w.rotation.z = sgn * deg_to_rad(18.0)
                w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                root.add_child(w)
    return {"root": root, "spin": spin}

static func _add_fire_burst(ctrl: _FireVolleyFx, pos: Vector3, delay: float, dur: float, max_s: float, ring_mat: Material, core_mat: Material) -> void:
    var b := Node3D.new()
    b.position = pos
    b.visible = false
    ctrl.add_child(b)
    var ring := MeshInstance3D.new()
    ring.mesh = _build_ring_mesh(0.55, 1.0, 28)
    ring.material_override = ring_mat
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    b.add_child(ring)
    var fl_m := _build_flame_tongue_mesh(0.55, 1.35)
    for k in 6:
        var ang := float(k) * TAU / 6.0
        var fl := MeshInstance3D.new()
        fl.mesh = fl_m
        fl.material_override = core_mat if k % 2 == 0 else ring_mat
        fl.position = Vector3(cos(ang) * 0.55, 0.0, sin(ang) * 0.55)
        fl.rotation.y = ang
        fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        b.add_child(fl)
    ctrl.bursts.append({"node": b, "delay": delay, "dur": dur, "max_s": max_s})

static func _spawn_fire_volley(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, _s: float, life: float, hit_pos: Vector3) -> SkillFxNode:
    var ctrl := _FireVolleyFx.new()
    var mode := str(layer.get("mode", "single_bolt"))
    ctrl.mode = mode
    ctrl.lifetime = life if life > 0.0 else 1.45
    ctrl.grow_time = 0.02
    ctrl.start_scale = 1.0
    ctrl.end_scale = 1.0
    ctrl.fade_start = float(layer.get("fade_start", 0.72))
    parent.add_child(ctrl)
    ctrl.global_position = at
    ctrl.rotation.y = yaw
    var core_mat := _make_fx_mat(Color(str(layer.get("color2", "#FFF4B0"))), 0.98, true)
    var outer_mat := _make_fx_mat(color, 0.88, true)
    var ring_mat := _make_fx_mat(Color(str(layer.get("color3", "#FF5420"))), 0.92, true)
    ctrl.fade_mats = [{"mat": core_mat, "alpha": 0.98}, {"mat": outer_mat, "alpha": 0.88}, {"mat": ring_mat, "alpha": 0.92}]
    var reach := float(layer.get("reach", 10.0))
    var target_d := reach
    if hit_pos.is_finite():
        var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
        if d > 1.2 and d < reach + 1.5:
            target_d = d
    if mode == "phoenix_triple":
        # 3 cầu lửa phượng bay lần lượt theo vòng cung nổi rõ (quả 3 to và nổ lan 4.5 m)
        for i in 3:
            var big := i == 2
            var built := _build_fireball_orb(0.62 if big else 0.44, core_mat, outer_mat, true, false)
            var node: Node3D = built["root"]
            node.visible = false
            ctrl.add_child(node)
            var lat := (-1.35 if i == 0 else (1.35 if i == 1 else 0.0))
            var p0 := Vector3(lat, 1.65, -0.5)
            var p1 := Vector3(lat * 0.18, 1.35, -target_d)
            var delay := float(i) * 0.24
            var dur := 0.48 if big else 0.42
            ctrl.orbs.append({"node": node, "spin": built["spin"], "start": p0, "end": p1, "delay": delay, "dur": dur, "arc": 0.95 if big else 0.65, "scale": 1.25 if big else 1.05})
            _add_fire_burst(ctrl, Vector3(p1.x, 0.18, -target_d), delay + dur, 0.72 if big else 0.36, 4.6 if big else 1.85, ring_mat, core_mat)
    elif mode == "split_fan":
        # 1 cầu lửa lớn bay ra rồi tách làm 3 mảnh lớn toả hình quạt rộng ~56° xuyên qua đội hình địch
        var split_d := minf(target_d * 0.58, 2.5)
        var main_b := _build_fireball_orb(0.54, core_mat, outer_mat, false, false)
        var main_n: Node3D = main_b["root"]
        ctrl.add_child(main_n)
        ctrl.orbs.append({"node": main_n, "spin": main_b["spin"], "start": Vector3(0.0, 1.65, -0.4), "end": Vector3(0.0, 1.65, -split_d), "delay": 0.0, "dur": 0.26, "arc": 0.35, "scale": 1.2})
        _add_fire_burst(ctrl, Vector3(0.0, 1.45, -split_d), 0.25, 0.30, 1.95, core_mat, outer_mat)
        var angles := [-28.0, 0.0, 28.0]
        var fan_len := maxf(target_d * 0.95, 4.0)
        for ang_deg: float in angles:
            var rad := deg_to_rad(ang_deg)
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var sb := _build_fireball_orb(0.42, core_mat, ring_mat, false, false)
            var sn: Node3D = sb["root"]
            sn.rotation.y = -rad
            sn.visible = false
            ctrl.add_child(sn)
            var p0 := Vector3(0.0, 1.65, -split_d)
            var p1 := p0 + dir * fan_len
            ctrl.orbs.append({"node": sn, "spin": sb["spin"], "start": p0, "end": p1, "delay": 0.26, "dur": 0.52, "arc": 0.45, "scale": 1.12})
            _add_fire_burst(ctrl, Vector3(p1.x, 0.22, p1.z), 0.76, 0.52, 2.15, ring_mat, core_mat)
    elif mode == "arcane_rhythm":
        # Nhịp Phép Thuật: 3 nhịp xung thoi phù văn tím-vàng-hồng rực rỡ khác hẳn mọi cầu lửa
        for i in 3:
            var big := i == 2
            var built := _build_fireball_orb(0.64 if big else 0.46, core_mat, outer_mat, false, true)
            var node: Node3D = built["root"]
            node.visible = false
            ctrl.add_child(node)
            var lat := (-1.15 if i == 0 else (1.15 if i == 1 else 0.0))
            var delay := float(i) * 0.22
            var dur := 0.44
            ctrl.orbs.append({"node": node, "spin": built["spin"], "start": Vector3(lat, 1.75 + float(i) * 0.14, -0.5), "end": Vector3(lat * 0.15, 1.45, -target_d), "delay": delay, "dur": dur, "arc": 0.55, "scale": 1.35 if big else 1.1})
            _add_fire_burst(ctrl, Vector3(lat * 0.15, 0.25, -target_d), delay + dur, 0.62 if big else 0.34, 3.2 if big else 1.65, outer_mat, core_mat)
    else:
        # single_bolt: Quả Cầu Lửa to rõ nét, bay vòng cung tới mục tiêu + nổ gọn
        var built := _build_fireball_orb(0.50, core_mat, outer_mat, false, false)
        var node: Node3D = built["root"]
        ctrl.add_child(node)
        ctrl.orbs.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 1.65, -0.5), "end": Vector3(0.0, 1.25, -target_d), "delay": 0.0, "dur": 0.42, "arc": 0.55, "scale": 1.2})
        _add_fire_burst(ctrl, Vector3(0.0, 0.18, -target_d), 0.41, 0.56, 2.5, ring_mat, core_mat)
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
                    var p_end := global_position
                    var world_p := inv * inv * fox_pounce_start + 2.0 * inv * u * fox_pounce_ctrl + u * u * p_end
                    var vel := 2.0 * inv * (fox_pounce_ctrl - fox_pounce_start) + 2.0 * u * (p_end - fox_pounce_ctrl)
                    fox_pivot.global_position = world_p
                    var flat_v := Vector3(vel.x, 0.0, vel.z)
                    if flat_v.length_squared() > 0.001:
                        fox_pivot.look_at(world_p + flat_v.normalized(), Vector3.UP)
                else:
                    fox_pounce_active = false
                    fox_pivot.position = Vector3(0.0, absf(sin(t * 7.5)) * 0.14, 0.0)
                    var move_dir := global_position - fox_prev_world
                    move_dir.y = 0.0
                    if move_dir.length_squared() > 0.0004:
                        var aim_w := fox_pivot.global_position + move_dir.normalized()
                        fox_pivot.look_at(aim_w, Vector3.UP)
                    else:
                        var enemy := _find_nearest_enemy_world(12.0)
                        if enemy != null:
                            var look_w := Vector3(enemy.global_position.x, fox_pivot.global_position.y, enemy.global_position.z)
                            if look_w.distance_squared_to(fox_pivot.global_position) > 0.04:
                                fox_pivot.look_at(look_w, Vector3.UP)
                fox_prev_world = global_position
                # Hạt sương băng lấp lánh quanh đuôi cáo
                for td: Dictionary in fox_trail_dots:
                    var dn: Node3D = td["node"]
                    if not is_instance_valid(dn):
                        continue
                    var cyc := fmod(t * 1.8 + float(td["phase"]), 1.0)
                    dn.position = Vector3(sin(t * 5.0 + float(td["phase"]) * 6.0) * 0.35, 0.35 + cyc * 0.75, 0.75 + cyc * 1.4)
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
        # 3 tinh linh lửa nổi bật (thân lửa + mắt sáng + mào lửa + đuôi lửa dài) bay cao quanh nút & bắn tia lửa rõ
        var flame_crest := _build_flame_tongue_mesh(0.76, 1.42)
        var body_m := SphereMesh.new()
        body_m.radius = 0.44
        body_m.height = 0.98
        body_m.radial_segments = 12
        var eye_m := SphereMesh.new()
        eye_m.radius = 0.11
        eye_m.height = 0.22
        var tail_m := CylinderMesh.new()
        tail_m.top_radius = 0.34
        tail_m.bottom_radius = 0.03
        tail_m.height = 1.55
        tail_m.radial_segments = 8
        for i in 3:
            var wisp := Node3D.new()
            ctrl.add_child(wisp)
            var b := MeshInstance3D.new()
            b.mesh = body_m
            b.material_override = body_mat
            b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            wisp.add_child(b)
            var crest := MeshInstance3D.new()
            crest.mesh = flame_crest
            crest.material_override = core_mat
            crest.position = Vector3(0.0, 0.22, 0.0)
            crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            wisp.add_child(crest)
            # Hai mắt sáng nhìn rõ hướng mặt (-Z)
            for sgn: float in [-1.0, 1.0]:
                var eye_bg := MeshInstance3D.new()
                eye_bg.mesh = eye_m
                eye_bg.material_override = dark_mat
                eye_bg.scale = Vector3(1.25, 1.25, 0.7)
                eye_bg.position = Vector3(sgn * 0.17, 0.10, -0.36)
                eye_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wisp.add_child(eye_bg)
                var eye := MeshInstance3D.new()
                eye.mesh = eye_m
                eye.material_override = core_mat
                eye.scale = Vector3(0.85, 0.85, 0.85)
                eye.position = Vector3(sgn * 0.17, 0.10, -0.40)
                eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wisp.add_child(eye)
            var tail := MeshInstance3D.new()
            tail.mesh = tail_m
            tail.material_override = body_mat
            tail.rotation.x = PI * 0.5
            tail.position = Vector3(0.0, -0.02, 0.85)
            tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            wisp.add_child(tail)
            ctrl.wisps.append({"node": wisp, "ang": float(i) * TAU / 3.0 + 0.5, "r": 1.85, "y": 2.35 + float(i % 2) * 0.35, "spd": 2.4})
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
    elif mode == "star_spirit":
        # Tinh linh sao: quả cầu/ngôi sao 5 cánh lớn + đôi cánh sáng + 2 vòng quỹ đạo bay cao + tia sáng liên tục vào địch
        var sb := Node3D.new()
        sb.position = Vector3(1.25, 2.75, 1.15)
        ctrl.add_child(sb)
        ctrl.star_body = sb
        var star := MeshInstance3D.new()
        star.mesh = _build_star5_mesh(0.84, 0.36, 0.28)
        star.material_override = core_mat
        star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sb.add_child(star)
        var halo := MeshInstance3D.new()
        var hm := SphereMesh.new()
        hm.radius = 0.48
        hm.height = 0.96
        halo.mesh = hm
        halo.material_override = body_mat
        halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sb.add_child(halo)
        # 2 cánh sao sáng lớn
        var wing_m := _build_feather_mesh(1.75, 0.68)
        for sgn: float in [-1.0, 1.0]:
            var wp := Node3D.new()
            wp.position = Vector3(sgn * 0.40, 0.08, 0.08)
            sb.add_child(wp)
            for k in 2:
                var wm := MeshInstance3D.new()
                wm.mesh = wing_m
                wm.material_override = core_mat if k == 0 else body_mat
                wm.rotation.y = sgn * deg_to_rad(-95.0 - float(k) * 20.0)
                wm.rotation.z = sgn * deg_to_rad(18.0 - float(k) * 24.0)
                wm.scale = Vector3.ONE * (1.0 - float(k) * 0.22)
                wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                wp.add_child(wm)
            if sgn < 0.0:
                ctrl.wing_l = wp
            else:
                ctrl.wing_r = wp
        # 2 vòng quỹ đạo chiêm tinh lớn xoay quanh tinh linh
        var ra := MeshInstance3D.new()
        ra.mesh = _build_ring_mesh(1.12, 1.32, 32)
        ra.material_override = body_mat
        ra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sb.add_child(ra)
        ctrl.star_ring_a = ra
        var rb := MeshInstance3D.new()
        rb.mesh = _build_ring_mesh(1.40, 1.56, 32)
        rb.material_override = core_mat
        rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sb.add_child(rb)
        ctrl.star_ring_b = rb
        # Tia sáng liên tục dày rõ bắn chéo vào địch gần nhất
        var b_root := Node3D.new()
        ctrl.add_child(b_root)
        ctrl.beam_node = b_root
        var bc := MeshInstance3D.new()
        var bcm := CylinderMesh.new()
        bcm.top_radius = 0.12
        bcm.bottom_radius = 0.12
        bcm.height = 1.0
        bcm.radial_segments = 8
        bc.mesh = bcm
        bc.material_override = core_mat
        bc.rotation.x = PI * 0.5
        bc.position = Vector3(0.0, 0.0, -0.5)
        bc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        b_root.add_child(bc)
        var bg := MeshInstance3D.new()
        var bgm := CylinderMesh.new()
        bgm.top_radius = 0.28
        bgm.bottom_radius = 0.28
        bgm.height = 1.0
        bgm.radial_segments = 8
        bg.mesh = bgm
        bg.material_override = body_mat
        bg.rotation.x = PI * 0.5
        bg.position = Vector3(0.0, 0.0, -0.5)
        bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        b_root.add_child(bg)
        var hit_star := MeshInstance3D.new()
        hit_star.mesh = _build_star5_mesh(0.68, 0.28, 0.18)
        hit_star.material_override = core_mat
        hit_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(hit_star)
        ctrl.beam_hit = hit_star
    else:
        # snow_fox: Cáo Tuyết hướng đầu về phía trước/hướng di chuyển (model_flip = PI vì Fox.gltf hướng +Z)
        var pivot := Node3D.new()
        ctrl.add_child(pivot)
        ctrl.fox_pivot = pivot
        var packed := load("res://assets/quaternius/animals/Fox.gltf") as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            var ice_mat := StandardMaterial3D.new()
            ice_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            ice_mat.albedo_color = Color(color.r, color.g, color.b, 0.86)
            var rim_mat := ShaderMaterial.new()
            rim_mat.shader = SPIRIT_SHADER
            rim_mat.set_shader_parameter("intensity", 2.1)
            rim_mat.set_shader_parameter("body_alpha", 0.22)
            rim_mat.set_shader_parameter("rim_power", 1.8)
            ice_mat.next_pass = rim_mat
            ctrl.fade_mats.append({"mat": ice_mat, "alpha": 0.86})
            for node in model.find_children("*", "MeshInstance3D", true, false):
                var mi := node as MeshInstance3D
                mi.material_override = ice_mat
                mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            model.rotation.y = PI
            model.scale = Vector3.ONE * float(layer.get("fox_scale", 1.38))
            pivot.add_child(model)
            var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
            if ap != null:
                for anim_name in ap.get_animation_list():
                    if "gallop" in String(anim_name).to_lower():
                        ap.play(anim_name)
                        break
        # Pounce nhẹ từ phía pháp sư tới gốc nút triệu hồi (như Cáo Nọc Độc)
        var caster := _find_caster(parent, at)
        if caster != null and caster.global_position.distance_to(at) > 0.8:
            var fwd := Basis(Vector3.UP, caster.rotation.y) * Vector3.FORWARD
            ctrl.fox_pounce_active = true
            ctrl.fox_pounce_start = caster.global_position + fwd * 0.7 + Vector3(0.0, 0.35, 0.0)
            ctrl.fox_pounce_ctrl = ctrl.fox_pounce_start.lerp(at, 0.5) + Vector3(0.0, 0.9, 0.0)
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
    var chunk_m := CylinderMesh.new()
    chunk_m.top_radius = 0.02
    chunk_m.bottom_radius = 0.22
    chunk_m.height = 0.56
    chunk_m.radial_segments = 4
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(str(center.round()) + str(int(break_t * 100)))) & 0xFFFFFF
    for i in count:
        var ch := MeshInstance3D.new()
        ch.mesh = chunk_m
        ch.material_override = mat_a if i % 2 == 0 else mat_b
        ch.visible = false
        ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(ch)
        var ang := float(i) * TAU / float(count) + rng.randf_range(-0.2, 0.2)
        var spd := rng.randf_range(spread * 0.55, spread)
        ctrl.shatter_chunks.append({
            "node": ch,
            "origin": center + Vector3(cos(ang) * 0.4, rng.randf_range(0.5, 1.7), sin(ang) * 0.4),
            "vel": Vector3(cos(ang) * spd, rng.randf_range(2.6, 5.2), sin(ang) * spd),
            "break_t": break_t,
        })

static func _build_icicle_lance(length: float, radius: float, crystal_mat: Material, core_mat: Material, is_spear: bool) -> Dictionary:
    var root := Node3D.new()
    var spin := Node3D.new()
    root.add_child(spin)
    # Thân băng pha lê dài nhọn chĩa thẳng theo -Z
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
    if mode == "icicle":
        # Mũi Băng: băng trùy pha lê dài nổi bật, lấp lánh + vệt sương lạnh & mảnh pha lê vỡ khi trúng
        var built := _build_icicle_lance(3.0, 0.36, ice_mat, glow_mat, false)
        var node: Node3D = built["root"]
        ctrl.add_child(node)
        var end_z := maxf(target_d + 2.4, 7.2)
        ctrl.movers.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 1.75, -0.35), "end": Vector3(0.0, 1.65, -end_z), "delay": 0.0, "dur": 0.56, "spin_spd": 8.0})
        # Vệt sương lạnh & bông tinh thể pha lê rải dày dọc đường bay
        var flake_m := _build_star5_mesh(0.42, 0.18, 0.08)
        var puff_m := SphereMesh.new()
        puff_m.radius = 0.52
        puff_m.height = 0.42
        for i in 12:
            var fl := MeshInstance3D.new()
            fl.mesh = flake_m
            fl.material_override = glow_mat
            fl.position = Vector3((0.48 if i % 2 == 0 else -0.48), 1.55 + sin(float(i)) * 0.25, -0.7 - float(i) * (end_z / 12.0))
            fl.rotation.x = -0.6
            fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(fl)
            ctrl.spikes.append({"node": fl, "delay": float(i) * 0.032, "scale": Vector3.ONE})
            if i % 2 == 0:
                var mp := MeshInstance3D.new()
                mp.mesh = puff_m
                mp.material_override = mist_mat
                mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                ctrl.add_child(mp)
                ctrl.mist_puffs.append({"node": mp, "base": Vector3(0.0, 1.15, -0.9 - float(i) * (end_z / 12.0)), "spd": 0.85, "phase": float(i) * 0.15, "rise": 1.15})
        _add_shatter_burst(ctrl, Vector3(0.0, 0.85, -target_d), 0.34, 10, ice_mat, glow_mat, 3.8)
    elif mode == "ice_spear":
        # Giáo Băng: một ngọn giáo băng KHỔNG LỒ dài 4.6 m có cán, vây lớn, vòng khí lạnh & vụn băng nổ tung
        var built := _build_icicle_lance(4.65, 0.52, deep_mat, glow_mat, true)
        var node: Node3D = built["root"]
        ctrl.add_child(node)
        var end_z := maxf(target_d + 3.2, 8.2)
        ctrl.movers.append({"node": node, "spin": built["spin"], "start": Vector3(0.0, 1.95, -0.25), "end": Vector3(0.0, 1.85, -end_z), "delay": 0.0, "dur": 0.64, "spin_spd": 6.5})
        # Vòng sóng khí lạnh mở rộng phía sau ngọn giáo khi phóng
        for r_i in 4:
            var wake := MeshInstance3D.new()
            wake.mesh = _build_ring_mesh(0.55 + float(r_i) * 0.18, 0.85 + float(r_i) * 0.22, 20)
            wake.material_override = glow_mat if r_i % 2 == 0 else ice_mat
            wake.rotation.x = PI * 0.5
            wake.position = Vector3(0.0, 1.85, -1.2 - float(r_i) * 1.45)
            wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(wake)
            ctrl.spikes.append({"node": wake, "delay": 0.06 + float(r_i) * 0.09, "scale": Vector3.ONE})
        _add_shatter_burst(ctrl, Vector3(0.0, 0.85, -target_d), 0.38, 16, deep_mat, glow_mat, 5.2)
    elif mode == "snowflake_bloom":
        # Mũi Băng · Hoa Tuyết: băng trùy bay tới mục tiêu rồi NỞ bông hoa tuyết 6 cánh to 3 m
        var caster := _find_caster(parent, at)
        var launch_local := Vector3(0.0, 1.1, 4.2)
        if caster != null:
            launch_local = ctrl.to_local(caster.global_position + Vector3(0.0, 1.1, 0.0))
        var built := _build_icicle_lance(1.9, 0.22, ice_mat, glow_mat, false)
        var lance: Node3D = built["root"]
        ctrl.add_child(lance)
        ctrl.movers.append({"node": lance, "spin": built["spin"], "start": launch_local, "end": Vector3(0.0, 0.9, 0.0), "delay": 0.0, "dur": 0.22, "spin_spd": 10.0})
        var flower := _build_snowflake_node(radius, ice_mat, glow_mat)
        flower.position = Vector3(0.0, 0.14, 0.0)
        flower.visible = false
        ctrl.add_child(flower)
        ctrl.bloom_node = flower
        ctrl.bloom_delay = 0.20
        ctrl.bloom_max_s = 1.0
        # 6 gai băng nhọn dựng lên ở 6 đầu cánh hoa tuyết
        var sp_m := CylinderMesh.new()
        sp_m.top_radius = 0.02
        sp_m.bottom_radius = 0.22
        sp_m.height = 1.35
        sp_m.radial_segments = 5
        for i in 6:
            var ang := float(i) * TAU / 6.0
            var sp := MeshInstance3D.new()
            sp.mesh = sp_m
            sp.material_override = glow_mat if i % 2 == 0 else ice_mat
            sp.position = Vector3(cos(ang) * radius * 0.72, 0.55, sin(ang) * radius * 0.72)
            sp.rotation.z = cos(ang) * -0.25
            sp.rotation.x = sin(ang) * 0.25
            sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(sp)
            ctrl.spikes.append({"node": sp, "delay": 0.26 + float(i) * 0.03, "scale": Vector3.ONE})
    elif mode == "ice_ground":
        # Mặt Đất Đóng Băng: nền băng nứt texture + sóng băng méo UV + cụm gai pha lê voronoi + sương lạnh hạt mềm (BỎ đĩa phẳng & thanh BoxMesh & cầu SphereMesh)
        var ice_crys := _get_shared_mat("ice_crys_sh", SH_CRYSTAL, {
            "base_color": Color(0.68, 0.9, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 1.85, "vein_glow": 1.45, "rim_power": 1.9, "height": 3.0,
        })
        var frost_q := MeshInstance3D.new()
        frost_q.mesh = _make_ground_quad(radius * 2.25)
        frost_q.material_override = _get_shared_mat("ice_ground_crack_sh", SH_RUNE, {
            "pattern_tex": K_SCORCH_01, "noise_tex": TEX_VORONOI, "procedural_mix": 0.0,
            "intensity": 1.35, "spin": 0.0, "distort_strength": 0.035, "noise_scroll": 0.12, "fill": 0.24,
        })
        frost_q.position = Vector3(0.0, 0.05, 0.0)
        _set_inst_tint(frost_q, color.lightened(0.15))
        ctrl.add_child(frost_q)
        var ring_q := MeshInstance3D.new()
        ring_q.mesh = _make_ground_quad(radius * 2.38)
        ring_q.material_override = _get_shared_mat("ice_ground_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.25, "spin": 0.12, "distort_strength": 0.045, "noise_scroll": 0.35,
        })
        ring_q.position = Vector3(0.0, 0.07, 0.0)
        _set_inst_tint(ring_q, Color("#E8FBFF"))
        ctrl.add_child(ring_q)
        var tiny_sp := CylinderMesh.new()
        tiny_sp.top_radius = 0.015
        tiny_sp.bottom_radius = 0.17
        tiny_sp.height = 0.92
        tiny_sp.radial_segments = 5
        for i in 18:
            var ang := float(i) * 2.39996
            var r := radius * (0.20 + 0.72 * sqrt(float(i) / 18.0))
            var sp := MeshInstance3D.new()
            sp.mesh = tiny_sp
            sp.material_override = ice_crys
            var h_s := 0.55 + float(i % 4) * 0.28
            sp.position = Vector3(cos(ang) * r, 0.36 * h_s, sin(ang) * r)
            sp.rotation = Vector3(sin(float(i)) * 0.28, ang, cos(float(i)) * 0.28)
            _set_inst_tint(sp, Color("#D8F8FF") if i % 3 == 0 else color)
            ctrl.add_child(sp)
            ctrl.spikes.append({"node": sp, "delay": 0.04 + float(i) * 0.018, "scale": Vector3(0.85 + float(i % 3) * 0.18, h_s, 0.85 + float(i % 3) * 0.18)})
        ctrl.add_child(_make_cpu_particles({
            "amount": 26, "lifetime": 1.15, "one_shot": false, "tex": K_SMOKE_04, "alpha_blend": true, "opacity": 0.42,
            "size": 0.95, "shape": "ring", "radius": radius * 0.88, "inner_radius": radius * 0.15,
            "direction": Vector3.UP, "spread": 32.0, "vel_min": 0.45, "vel_max": 1.35,
            "gravity": Vector3(0, 0.2, 0), "pos": Vector3(0, 0.22, 0),
        }, Color("#DDF8FF")))
        ctrl.refresh_geoms()
    elif mode == "ice_prison":
        # Ngục Băng Vĩnh Cửu: cột/gai băng khổng lồ trồi lên giam TỪNG QUÁI rồi vỡ vụn (KHÔNG tường thành)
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
        var crystal_m := CylinderMesh.new()
        crystal_m.top_radius = 0.06
        crystal_m.bottom_radius = 0.48
        crystal_m.height = 3.1
        crystal_m.radial_segments = 5
        var tomb_m := CylinderMesh.new()
        tomb_m.top_radius = 0.72
        tomb_m.bottom_radius = 1.05
        tomb_m.height = 2.65
        tomb_m.radial_segments = 6
        var tomb_mat := _make_fx_mat(color.lightened(0.15), 0.52, false)
        ctrl.fade_mats.append({"mat": tomb_mat, "alpha": 0.52})
        var break_at := float(layer.get("break_t", 1.28))
        for ti in targets.size():
            var tpos: Vector3 = targets[ti]
            tpos.y = 0.0
            var cage := Node3D.new()
            cage.position = tpos
            ctrl.add_child(cage)
            # Khối pha lê bọc quanh thân quái
            var tomb := MeshInstance3D.new()
            tomb.mesh = tomb_m
            tomb.material_override = tomb_mat
            tomb.position = Vector3(0.0, 1.32, 0.0)
            tomb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            cage.add_child(tomb)
            # 6 cột gai băng khổng lồ chĩa lên ôm chặt mục tiêu
            for k in 6:
                var ang := float(k) * TAU / 6.0
                var sp := MeshInstance3D.new()
                sp.mesh = crystal_m
                sp.material_override = glow_mat if k % 2 == 0 else deep_mat
                sp.position = Vector3(cos(ang) * 0.95, 1.45, sin(ang) * 0.95)
                sp.rotation.y = -ang
                sp.rotation.z = deg_to_rad(18.0)
                sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                cage.add_child(sp)
            var b_t := break_at + float(ti % 3) * 0.12
            ctrl.prisons.append({"cage": cage, "delay": float(ti) * 0.06, "break_t": b_t})
            _add_shatter_burst(ctrl, tpos, b_t, 12, ice_mat, glow_mat, 5.5)
    elif mode == "ice_cage":
        # Lồng Băng đơn mục tiêu: 6 thanh băng pha lê cao úp thành lồng nhốt chặt mục tiêu
        var bar_m := CylinderMesh.new()
        bar_m.top_radius = 0.08
        bar_m.bottom_radius = 0.26
        bar_m.height = 3.25
        bar_m.radial_segments = 5
        var r := float(layer.get("radius", 1.85))
        for i in 6:
            var ang := float(i) * TAU / 6.0
            var bar := MeshInstance3D.new()
            bar.mesh = bar_m
            bar.material_override = glow_mat if i % 2 == 0 else deep_mat
            bar.position = Vector3(cos(ang) * r, 1.55, sin(ang) * r)
            bar.rotation.y = -ang
            bar.rotation.z = deg_to_rad(18.0)
            bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(bar)
            ctrl.spikes.append({"node": bar, "delay": float(i) * 0.025, "scale": Vector3.ONE})
        var cap := _build_snowflake_node(r * 1.22, ice_mat, glow_mat)
        cap.position = Vector3(0.0, 3.05, 0.0)
        ctrl.add_child(cap)
        ctrl.bloom_node = cap
        ctrl.bloom_delay = 0.14
        ctrl.bloom_max_s = 1.0
    elif mode == "ice_crescents":
        # Ba Lưỡi Trăng Băng dùng shader vệt chém painterly (SH_SLASH)
        var cres_m := _build_crescent_mesh(2.35, 1.05, 155.0, 28)
        var cres_mat := _get_shared_mat("ice_cres_sh", SH_SLASH, {
            "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.95,
            "scroll_speed": 3.2, "distort_strength": 0.08, "sweep": 0.2,
        })
        var angles := [-28.0, 0.0, 28.0]
        for i in 3:
            var rad := deg_to_rad(angles[i])
            var dir := Vector3(sin(rad), 0.0, -cos(rad))
            var holder := Node3D.new()
            var blade := MeshInstance3D.new()
            blade.mesh = cres_m
            blade.material_override = cres_mat
            _set_inst_tint(blade, Color("#E4FAFF") if i == 1 else color)
            holder.add_child(blade)
            holder.rotation.y = -rad
            holder.rotation.z = deg_to_rad(-8.0 + float(i) * 8.0)
            ctrl.add_child(holder)
            var p0 := Vector3(0.0, 1.62, -0.5)
            var p1 := p0 + dir * maxf(reach, 7.8)
            ctrl.movers.append({"node": holder, "start": p0, "end": p1, "delay": float(i) * 0.14, "dur": 0.58})
        ctrl.refresh_geoms()
    elif mode == "blizzard":
        # Bão Tuyết 12m: dải gió xoáy băng shader painterly + vòng tuyết mặt đất + 1 hệ CPUParticles3D tuyết xoáy (thay 42 draw calls!) + gai băng pha lê
        var gale_mat := _get_shared_mat("blizzard_gale_sh", SH_SLASH, {
            "slash_tex": TEX_SLASH_ARC, "noise_tex": TEX_STREAKS, "intensity": 1.35,
            "core_boost": 0.65, "scroll_speed": 3.5, "distort_strength": 0.12, "sweep": 0.0,
        })
        var ice_crys := _get_shared_mat("ice_crys_sh", SH_CRYSTAL, {
            "base_color": Color(0.68, 0.9, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 1.85, "vein_glow": 1.45, "rim_power": 1.9, "height": 3.0,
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
        var sp_m := CylinderMesh.new()
        sp_m.top_radius = 0.03
        sp_m.bottom_radius = 0.28
        sp_m.height = 1.9
        sp_m.radial_segments = 5
        for k in 10:
            var ang := float(k) * TAU / 10.0
            var sp := MeshInstance3D.new()
            sp.mesh = sp_m
            sp.material_override = ice_crys
            sp.position = Vector3(cos(ang) * radius * 0.62, 0.9, sin(ang) * radius * 0.62)
            sp.rotation = Vector3(sin(ang) * 0.2, -ang, cos(ang) * 0.2)
            _set_inst_tint(sp, Color("#D8F8FF") if k % 2 == 0 else color)
            ctrl.add_child(sp)
            ctrl.spikes.append({"node": sp, "delay": 0.95 + float(k) * 0.04, "scale": Vector3.ONE})
        ctrl.refresh_geoms()
    elif mode == "frost_ring":
        # Vòng Băng: sóng chấn băng texture + răng băng pha lê voronoi + hạt tuyết bung
        var ice_crys := _get_shared_mat("ice_crys_sh", SH_CRYSTAL, {
            "base_color": Color(0.68, 0.9, 1.0), "detail_tex": TEX_VORONOI, "noise_tex": TEX_FBM,
            "glow": 1.85, "vein_glow": 1.45, "rim_power": 1.9, "height": 3.0,
        })
        var ring_node := Node3D.new()
        ring_node.position = Vector3(0.0, 0.1, 0.0)
        ctrl.add_child(ring_node)
        var r_mesh := MeshInstance3D.new()
        r_mesh.mesh = _make_ground_quad(radius * 2.25)
        r_mesh.material_override = _get_shared_mat("frost_ring_sh", SH_RUNE, {
            "pattern_tex": TEX_SHOCKWAVE, "noise_tex": TEX_FBM, "procedural_mix": 0.0,
            "intensity": 1.65, "spin": 0.4, "distort_strength": 0.06, "noise_scroll": 0.8,
        })
        _set_inst_tint(r_mesh, Color("#E4FAFF"))
        ring_node.add_child(r_mesh)
        ctrl.bloom_node = ring_node
        ctrl.bloom_delay = 0.02
        ctrl.bloom_max_s = 1.0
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
            "amount": 24, "lifetime": 0.75, "tex": K_STAR_07, "size": 0.28,
            "shape": "ring", "radius": radius * 0.9, "inner_radius": radius * 0.5,
            "direction": Vector3.UP, "spread": 60.0, "vel_min": 1.6, "vel_max": 4.2, "pos": Vector3(0, 0.3, 0),
        }, Color("#E4FAFF")))
        ctrl.refresh_geoms()
    elif mode == "ice_trail" or mode == "triple_statue_shatter":
        # Vệt băng dọc đường dịch chuyển + đế băng & vụn băng vỡ vụn đúng nhịp tượng băng tan
        var length := float(layer.get("length", 7.8))
        var strip := MeshInstance3D.new()
        var stm := BoxMesh.new()
        stm.size = Vector3(1.45, 0.06, length)
        strip.mesh = stm
        strip.material_override = ice_mat
        strip.position = Vector3(0.0, 0.04, -length * 0.5)
        strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(strip)
        var shard_m := CylinderMesh.new()
        shard_m.top_radius = 0.02
        shard_m.bottom_radius = 0.16
        shard_m.height = 0.95
        shard_m.radial_segments = 5
        for i in 12:
            var u := float(i) / 11.0
            var sp := MeshInstance3D.new()
            sp.mesh = shard_m
            sp.material_override = glow_mat if i % 2 == 0 else deep_mat
            sp.position = Vector3((0.68 if i % 2 == 0 else -0.68), 0.42, -u * length)
            sp.rotation.z = (0.32 if i % 2 == 0 else -0.32)
            sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(sp)
            ctrl.spikes.append({"node": sp, "delay": u * 0.28, "scale": Vector3.ONE})
        if mode == "triple_statue_shatter":
            # 3 điểm tượng băng vỡ vụn lần lượt dọc đường dịch chuyển
            var spots := [[0.0, 0.80], [-2.8, 1.05], [-5.6, 1.32]]
            for s_spec: Array in spots:
                var z_pos := float(s_spec[0])
                var ped := _build_snowflake_node(1.05, ice_mat, glow_mat)
                ped.position = Vector3(0.0, 0.08, z_pos)
                ctrl.add_child(ped)
                _add_shatter_burst(ctrl, Vector3(0.0, 0.25, z_pos), float(s_spec[1]), 14, ice_mat, glow_mat, 5.2)
        else:
            var ped := _build_snowflake_node(1.25, ice_mat, glow_mat)
            ped.position = Vector3(0.0, 0.08, 0.0)
            ctrl.add_child(ped)
            _add_shatter_burst(ctrl, Vector3(0.0, 0.25, 0.0), float(layer.get("break_t", 1.15)), 16, ice_mat, glow_mat, 5.2)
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
    # Vòng vòm cổng sao dựng đứng cao 2.8m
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
    # 5 ngôi sao 5 cánh đính quanh khung cổng + 1 ngôi sao lớn trên đỉnh vòm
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
        # Đạn Sao: 3 ngôi sao 5 cánh 3D LỚN sáng rực nghiêng về camera bay xoắn ốc rộng về phía mục tiêu
        var star_m := _build_star5_mesh(0.92, 0.38, 0.22)
        var tail_m := CylinderMesh.new()
        tail_m.top_radius = 0.28
        tail_m.bottom_radius = 0.03
        tail_m.height = 2.6
        tail_m.radial_segments = 8
        for i in 3:
            var holder := Node3D.new()
            ctrl.add_child(holder)
            var st := MeshInstance3D.new()
            st.mesh = star_m
            st.material_override = gold_mat if i != 2 else main_mat
            st.rotation.x = -0.68
            st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(st)
            var tl := MeshInstance3D.new()
            tl.mesh = tail_m
            tl.material_override = deep_mat
            tl.rotation.x = PI * 0.5
            tl.position = Vector3(0.0, 0.0, 1.35)
            tl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            holder.add_child(tl)
            ctrl.spirals.append({
                "node": holder,
                "delay": float(i) * 0.09,
                "dur": 0.82,
                "dist": reach,
                "phase": float(i) * TAU / 3.0,
                "turns": 1.8,
                "helix_r": 1.65,
            })
    elif mode == "constellation_7":
        # Đạn Sao · Bảy Ngôi: 7 ngôi sao 5 cánh lớn xếp chòm Bắc Đẩu bay cao nổi bật có đường nối sáng, từng sao nổ riêng
        var pts: Array[Vector3] = [
            Vector3(-3.6, 2.75, -1.6),
            Vector3(-2.1, 3.15, -2.5),
            Vector3(-0.6, 2.95, -3.3),
            Vector3(0.9, 2.75, -4.1),
            Vector3(2.8, 3.15, -4.4),
            Vector3(3.3, 2.65, -6.0),
            Vector3(1.2, 2.55, -5.8),
        ]
        var star_m := _build_star5_mesh(0.78, 0.32, 0.20)
        var blast_m := _build_star5_mesh(0.95, 0.24, 0.14)
        for i in pts.size():
            var st := MeshInstance3D.new()
            st.mesh = star_m
            st.material_override = gold_mat if i % 2 == 0 else main_mat
            st.position = pts[i]
            st.rotation.x = -0.65
            st.visible = false
            st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(st)
            var blast := MeshInstance3D.new()
            blast.mesh = blast_m
            blast.material_override = gold_mat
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
        # Cổng Sao (mở ở chỗ đi và chỗ đến) / Đôi Cổng (hai cổng lớn + tia sao bắn qua lại gây sát thương)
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
            # 3 tia sao năng lượng bắn dày giữa hai cổng sao
            var offsets := [Vector2(0.0, 0.0), Vector2(0.55, 0.42), Vector2(-0.55, -0.35)]
            var bm_core := CylinderMesh.new()
            bm_core.top_radius = 0.14
            bm_core.bottom_radius = 0.14
            bm_core.height = dist - 0.5
            bm_core.radial_segments = 10
            var bm_glow := CylinderMesh.new()
            bm_glow.top_radius = 0.36
            bm_glow.bottom_radius = 0.36
            bm_glow.height = dist - 0.5
            bm_glow.radial_segments = 10
            for oi in offsets.size():
                var off: Vector2 = offsets[oi]
                var tb := Node3D.new()
                tb.position = Vector3(off.x, pr + 0.08 + off.y, -dist * 0.5 - 0.18)
                tb.visible = false
                ctrl.add_child(tb)
                var c := MeshInstance3D.new()
                c.mesh = bm_core if oi == 0 else bm_glow
                c.material_override = gold_mat if oi == 0 else main_mat
                c.rotation.x = PI * 0.5
                c.scale = Vector3(1.0, 1.0, 1.0) if oi == 0 else Vector3(0.45, 1.0, 0.45)
                c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                tb.add_child(c)
                if oi == 0:
                    var g := MeshInstance3D.new()
                    g.mesh = bm_glow
                    g.material_override = deep_mat
                    g.rotation.x = PI * 0.5
                    g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    tb.add_child(g)
                ctrl.twin_beams.append(tb)
    else:
        # aether_beam: Lăng kính nạp lực xoay + tia năng lượng Aether sáng rực + dải xoắn năng lượng
        var len_b := float(layer.get("length", 8.5))
        if hit_pos.is_finite():
            var d := Vector2(hit_pos.x - at.x, hit_pos.z - at.z).length()
            if d > 2.0:
                len_b = maxf(len_b, d + 1.0)
        var lens := Node3D.new()
        lens.position = Vector3(0.0, 1.25, -0.95)
        ctrl.add_child(lens)
        ctrl.beam_lens = lens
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
        bcore.position = Vector3(0.0, 1.25, -0.95)
        bcore.visible = false
        ctrl.add_child(bcore)
        ctrl.beam_core = bcore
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
        # Chuỗi vòng sáng xoắn dọc theo tia Aether
        var helix := Node3D.new()
        helix.position = Vector3(0.0, 1.25, -0.95)
        helix.visible = false
        ctrl.add_child(helix)
        ctrl.beam_helix = helix
        for k in 6:
            var hr := MeshInstance3D.new()
            hr.mesh = _build_ring_mesh(0.55, 0.72, 16)
            hr.material_override = gold_mat if k % 2 == 0 else deep_mat
            hr.rotation.x = PI * 0.5
            hr.position = Vector3(0.0, 0.0, -0.9 - float(k) * (len_b / 6.5))
            hr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            helix.add_child(hr)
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
        # Vòng Sét: Đám mây giông 3D lơ lửng trên cao + sét đánh liên hồi từ mây xuống đất (KHÔNG vòng phép)
        var cloud := Node3D.new()
        cloud.position = Vector3(0.0, 4.35, 0.0)
        ctrl.add_child(cloud)
        ctrl.cloud_root = cloud
        var puff_specs := [
            [Vector3(0.0, 0.35, 0.0), Vector3(2.6, 1.05, 2.3), true],
            [Vector3(2.0, 0.10, 0.9), Vector3(1.9, 0.88, 1.8), false],
            [Vector3(-2.1, 0.15, 0.7), Vector3(2.0, 0.92, 1.8), false],
            [Vector3(1.1, 0.20, -1.8), Vector3(1.85, 0.85, 1.75), true],
            [Vector3(-1.4, 0.05, -1.6), Vector3(1.95, 0.82, 1.8), false],
            [Vector3(0.1, -0.15, 1.9), Vector3(1.75, 0.75, 1.6), true],
        ]
        var sm := SphereMesh.new()
        sm.radius = 1.0
        sm.height = 2.0
        sm.radial_segments = 12
        sm.rings = 8
        for ps: Array in puff_specs:
            var p := MeshInstance3D.new()
            p.mesh = sm
            p.material_override = cloud_dark if bool(ps[2]) else cloud_rim
            p.position = ps[0]
            p.scale = ps[1]
            p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            cloud.add_child(p)
        # 5 tia sét đánh từ đám mây thẳng xuống các điểm trong vùng 5m, lặp lại liên tục
        var strike_pts := [Vector2(0.0, 0.0), Vector2(2.3, -1.4), Vector2(-2.2, 1.3), Vector2(1.5, 2.4), Vector2(-1.8, -2.1)]
        for i in strike_pts.size():
            var pt: Vector2 = strike_pts[i] * (radius / 4.4)
            var bolt_holder := Node3D.new()
            bolt_holder.visible = false
            ctrl.add_child(bolt_holder)
            var top_p := Vector3(pt.x * 0.55, 4.15, pt.y * 0.55)
            var bot_p := Vector3(pt.x, 0.08, pt.y)
            _add_jagged_bolt(bolt_holder, top_p, bot_p, core_mat, glow_mat, 0.42, rng)
            var imp := MeshInstance3D.new()
            imp.mesh = _build_ring_mesh(0.45, 1.05, 18)
            imp.material_override = glow_mat
            imp.position = bot_p
            imp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            bolt_holder.add_child(imp)
            ctrl.bolts.append({"node": bolt_holder, "start_t": 0.14 + float(i) * 0.28, "dur": 0.32, "repeat": 1.4, "idx": i})
    elif mode == "storm_sigil":
        # Ký Hiệu Bão: phù văn tia sét lớn khắc sắc dưới đất + 4 trụ tinh thể bão cao lơ lửng phóng sét liên tục vào tâm
        var bar_m := BoxMesh.new()
        bar_m.size = Vector3(0.42, 0.08, radius * 1.65)
        var zig := [
            [Vector3(-0.75, 0.09, -radius * 0.42), deg_to_rad(28.0)],
            [Vector3(0.0, 0.09, 0.0), deg_to_rad(-36.0)],
            [Vector3(0.75, 0.09, radius * 0.42), deg_to_rad(28.0)],
        ]
        for z_sp: Array in zig:
            var zb := MeshInstance3D.new()
            zb.mesh = bar_m
            zb.material_override = glow_mat
            zb.position = z_sp[0]
            zb.rotation.y = float(z_sp[1])
            zb.scale = Vector3(1.0, 1.0, 0.62)
            zb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(zb)
        var frame_ring := MeshInstance3D.new()
        frame_ring.mesh = _build_ring_mesh(radius * 0.85, radius * 1.04, 4)
        frame_ring.material_override = glow_mat
        frame_ring.position = Vector3(0.0, 0.07, 0.0)
        frame_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(frame_ring)
        var crystal_m := CylinderMesh.new()
        crystal_m.top_radius = 0.05
        crystal_m.bottom_radius = 0.44
        crystal_m.height = 2.15
        crystal_m.radial_segments = 4
        for i in 4:
            var ang := float(i) * TAU / 4.0 + PI * 0.25
            var ppos := Vector3(cos(ang) * radius * 0.92, 1.95, sin(ang) * radius * 0.92)
            var py := MeshInstance3D.new()
            py.mesh = crystal_m
            py.material_override = glow_mat if i % 2 == 0 else cloud_rim
            py.position = ppos
            py.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(py)
            ctrl.pylons.append(py)
            var bh := Node3D.new()
            bh.visible = false
            ctrl.add_child(bh)
            _add_jagged_bolt(bh, ppos, Vector3(0.0, 1.15, 0.0), core_mat, glow_mat, 0.42, rng)
            ctrl.bolts.append({"node": bh, "start_t": 0.06 + float(i) * 0.14, "dur": 0.44, "repeat": 0.78, "idx": i})
    else:
        # chain_bounce: Sét Dây Chuyền nảy rõ ràng qua 6 địch, mỗi điểm nảy loé sáng rực
        var pts: Array[Vector3] = [Vector3(0.0, 1.25, -0.75)]
        var found: Array[Node3D] = []
        if parent.is_inside_tree():
            for e in parent.get_tree().get_nodes_in_group("prototype_enemies"):
                if e is Node3D and is_instance_valid(e) and not bool(e.get("dead")):
                    if (e as Node3D).global_position.distance_to(at) <= 12.0:
                        found.append(e as Node3D)
        found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
            return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
        for i in mini(6, found.size()):
            pts.append(ctrl.to_local(found[i].global_position + Vector3(0.0, 1.15, 0.0)))
        var fallbacks := [
            Vector3(0.0, 1.15, -3.6),
            Vector3(2.4, 1.20, -4.8),
            Vector3(-2.3, 1.15, -5.2),
            Vector3(1.8, 1.25, -6.8),
            Vector3(-1.9, 1.15, -7.2),
            Vector3(0.2, 1.20, -8.4),
        ]
        if hit_pos.is_finite() and hit_pos.distance_to(at) > 1.0 and pts.size() == 1:
            fallbacks[0] = ctrl.to_local(hit_pos + Vector3(0.0, 1.15, 0.0))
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
        var flash_star := _build_star5_mesh(0.86, 0.32, 0.20)
        for i in range(pts.size() - 1):
            var bh := Node3D.new()
            bh.visible = false
            ctrl.add_child(bh)
            # Hai tia sét dày chéo nhau cho cực rõ trên màn hình
            _add_jagged_bolt(bh, pts[i], pts[i + 1], core_mat, glow_mat, 0.52, rng)
            _add_jagged_bolt(bh, pts[i], pts[i + 1], core_mat, glow_mat, 0.34, rng)
            # Loé sáng sao điện ở điểm nảy
            var node_fl := MeshInstance3D.new()
            node_fl.mesh = flash_star
            node_fl.material_override = core_mat
            node_fl.position = pts[i + 1]
            node_fl.rotation.x = -0.55
            node_fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            bh.add_child(node_fl)
            var halo := MeshInstance3D.new()
            var hm := SphereMesh.new()
            hm.radius = 0.54
            hm.height = 1.08
            halo.mesh = hm
            halo.material_override = glow_mat
            halo.position = pts[i + 1]
            halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            bh.add_child(halo)
            ctrl.bolts.append({"node": bh, "start_t": float(i) * 0.06, "dur": 0.92, "repeat": 0.0, "idx": i})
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
    # Mặt kính đồng hồ bán trong suốt trên mặt đất 10 m
    var face := MeshInstance3D.new()
    var fm_disc := CylinderMesh.new()
    fm_disc.top_radius = radius
    fm_disc.bottom_radius = radius
    fm_disc.height = 0.03
    fm_disc.radial_segments = 48
    face.mesh = fm_disc
    face.material_override = face_tint
    face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    dial.add_child(face)
    # Vành ngoài đồng hồ + vành bánh răng ngoài
    var outer_g := Node3D.new()
    dial.add_child(outer_g)
    ctrl.gear_outer = outer_g
    var bezel := MeshInstance3D.new()
    bezel.mesh = _build_ring_mesh(radius * 0.90, radius * 1.02, 48)
    bezel.material_override = silver_mat
    bezel.position = Vector3(0.0, 0.02, 0.0)
    bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    outer_g.add_child(bezel)
    var mid_ring := MeshInstance3D.new()
    mid_ring.mesh = _build_ring_mesh(radius * 0.68, radius * 0.75, 40)
    mid_ring.material_override = slate_mat
    mid_ring.position = Vector3(0.0, 0.02, 0.0)
    mid_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    outer_g.add_child(mid_ring)
    # 12 vạch giờ La Mã rõ nét (vạch 12/3/6/9 to hơn hẳn)
    var major_m := BoxMesh.new()
    major_m.size = Vector3(0.24, 0.05, radius * 0.22)
    var minor_m := BoxMesh.new()
    minor_m.size = Vector3(0.14, 0.05, radius * 0.14)
    for i in 12:
        var ang := float(i) * TAU / 12.0
        var is_major := (i % 3 == 0)
        var tick := MeshInstance3D.new()
        tick.mesh = major_m if is_major else minor_m
        tick.material_override = silver_mat if is_major else slate_mat
        tick.position = Vector3(cos(ang) * radius * 0.81, 0.04, sin(ang) * radius * 0.81)
        tick.rotation.y = -ang + PI * 0.5
        tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        outer_g.add_child(tick)
    # Bánh răng trong có răng cưa
    var inner_g := Node3D.new()
    dial.add_child(inner_g)
    ctrl.gear_inner = inner_g
    var in_ring := MeshInstance3D.new()
    in_ring.mesh = _build_ring_mesh(radius * 0.34, radius * 0.44, 32)
    in_ring.material_override = dark_blue
    in_ring.position = Vector3(0.0, 0.03, 0.0)
    in_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    inner_g.add_child(in_ring)
    var tooth_m := BoxMesh.new()
    tooth_m.size = Vector3(0.22, 0.05, 0.34)
    for i in 16:
        var ang := float(i) * TAU / 16.0
        var tth := MeshInstance3D.new()
        tth.mesh = tooth_m
        tth.material_override = slate_mat
        tth.position = Vector3(cos(ang) * radius * 0.47, 0.04, sin(ang) * radius * 0.47)
        tth.rotation.y = -ang + PI * 0.5
        tth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        inner_g.add_child(tth)
    # Trục giữa + 2 kim đồng hồ (kim giờ ngắn dày, kim phút dài nhọn)
    var hub := MeshInstance3D.new()
    var hm := CylinderMesh.new()
    hm.top_radius = 0.28
    hm.bottom_radius = 0.32
    hm.height = 0.14
    hm.radial_segments = 16
    hub.mesh = hm
    hub.material_override = silver_mat
    hub.position = Vector3(0.0, 0.08, 0.0)
    hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    dial.add_child(hub)
    var hh := Node3D.new()
    hh.position = Vector3(0.0, 0.09, 0.0)
    dial.add_child(hh)
    ctrl.hour_hand = hh
    var hh_bar := MeshInstance3D.new()
    var hbm := BoxMesh.new()
    hbm.size = Vector3(0.26, 0.07, radius * 0.54)
    hh_bar.mesh = hbm
    hh_bar.material_override = silver_mat
    hh_bar.position = Vector3(0.0, 0.0, -radius * 0.26)
    hh_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    hh.add_child(hh_bar)
    var mh := Node3D.new()
    mh.position = Vector3(0.0, 0.11, 0.0)
    dial.add_child(mh)
    ctrl.min_hand = mh
    var mh_bar := MeshInstance3D.new()
    var mbm := BoxMesh.new()
    mbm.size = Vector3(0.18, 0.07, radius * 0.84)
    mh_bar.mesh = mbm
    mh_bar.material_override = silver_mat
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
        mt.material_override = silver_mat if i % 2 == 0 else slate_mat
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
    if mode == "black_hole":
        # Hố Trọng Lực (Sao Trời): quả cầu lỗ đen lơ lửng + đĩa bồi tụ nghiêng vàng-tím + bụi sao bị hút xoáy
        var core := MeshInstance3D.new()
        var cm := SphereMesh.new()
        cm.radius = 0.72
        cm.height = 1.44
        core.mesh = cm
        core.material_override = black_mat
        core.position = Vector3(0.0, 1.05, 0.0)
        core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ctrl.add_child(core)
        var disk_tilt := Node3D.new()
        disk_tilt.position = Vector3(0.0, 1.05, 0.0)
        disk_tilt.rotation.x = deg_to_rad(22.0)
        ctrl.add_child(disk_tilt)
        var disk := Node3D.new()
        disk_tilt.add_child(disk)
        ctrl.disk_node = disk
        var d1 := MeshInstance3D.new()
        d1.mesh = _build_ring_mesh(0.85, 2.35, 36)
        d1.material_override = main_mat
        d1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        disk.add_child(d1)
        var d2 := MeshInstance3D.new()
        d2.mesh = _build_ring_mesh(0.76, 1.15, 28)
        d2.material_override = bright_mat
        d2.position = Vector3(0.0, 0.03, 0.0)
        d2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        disk.add_child(d2)
        var star_m := _build_star5_mesh(0.24, 0.10, 0.06)
        for i in 18:
            var m := MeshInstance3D.new()
            m.mesh = star_m
            m.material_override = bright_mat if i % 2 == 0 else main_mat
            m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            ctrl.add_child(m)
            ctrl.pulled_motes.append({"node": m, "ang": float(i) * TAU / 18.0, "r_max": radius, "y_start": 0.35 + float(i % 4) * 0.45, "y_end": 1.05, "spd": 0.85 + float(i % 3) * 0.25, "phase": float(i) / 18.0})
    else:
        # deep_well: Giếng Trọng Lực (wave14 dark): miệng giếng tối đen trên đất + 4 vòng ép trọng lực sụp xuống hút vào lòng giếng
        var pit := MeshInstance3D.new()
        var pm := CylinderMesh.new()
        pm.top_radius = radius * 0.62
        pm.bottom_radius = radius * 0.66
        pm.height = 0.05
        pm.radial_segments = 32
        pit.mesh = pm
        pit.material_override = black_mat
        pit.position = Vector3(0.0, 0.05, 0.0)
        pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
    return ctrl
