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
        var is_custom_spirit := src in ["spirit:ghost", "spirit:smoke", "spirit:mist", "spirit:venom_burst", "spirit:vine", "spirit:flower"]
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
