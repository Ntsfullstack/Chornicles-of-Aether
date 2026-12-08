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
        var is_ghost_layer := src == "spirit:ghost"
        if zone_lifetime > 0.0 and ((is_ghost_layer and not original.has("lifetime")) or (not is_ghost_layer and (src.begins_with("spirit:") or src.begins_with("zone_") or src.begins_with("summon_") or src in ["trap_jaws", "trap_rune"]))):
            layer = original.duplicate()
            layer["lifetime"] = maxf(0.1, zone_lifetime - float(layer.get("delay", 0.0)))
        var color := Color(str(layer["color"])) if layer.has("color") else base_color
        if layer.has("shift"):
            color = color.lerp(Color(str(layer["shift"])), 0.5)
        var offset := _vec(layer.get("offset", [0, 0, 0]))
        var at_mode := str(layer.get("at", ""))
        var base := hit_pos if at_mode == "target" else (caster.global_position if at_mode == "caster" and caster != null else pos)
        var base_yaw := caster.rotation.y if at_mode == "caster" and caster != null else yaw
        var offset_scale := 1.0 if (at_mode == "caster" and is_ghost_layer) else scale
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
                    _play_layer(holder, layer, spawn_at, spawn_yaw, color, s, scale))
            continue
        var node := _play_layer(parent, layer, at, layer_yaw, color, s, scale)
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

static func _play_layer(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float, root_scale: float = 1.0) -> Node3D:
    if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
        return null
    var src := str(layer.get("fx", ""))
    var life := float(layer.get("lifetime", -1.0))
    if src == "spirit:ghost":
        return _spawn_caster_ghost(parent, layer, at, yaw, color, s, life, root_scale)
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
    if bool(layer.get("follow", false)):
        var caster := _find_caster(parent, at)
        if caster != null:
            ctrl.follow_ref = weakref(caster)
            ctrl.orbit_center = caster.global_position
    parent.add_child(ctrl)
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
