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
}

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
    for original: Dictionary in v.get("layers", []):
        var layer: Dictionary = original
        var src: String = str(layer.get("fx", ""))
        if zone_lifetime > 0.0 and (src.begins_with("spirit:") or src.begins_with("zone_") or src.begins_with("summon_") or src in ["trap_jaws", "trap_rune"]):
            layer = original.duplicate()
            layer["lifetime"] = maxf(0.1, zone_lifetime - float(layer.get("delay", 0.0)))
        var color := Color(str(layer["color"])) if layer.has("color") else base_color
        if layer.has("shift"):
            color = color.lerp(Color(str(layer["shift"])), 0.5)
        var offset := _vec(layer.get("offset", [0, 0, 0]))
        var base := hit_pos if str(layer.get("at", "")) == "target" else pos
        var at := base + Basis(Vector3.UP, yaw) * (offset * scale)
        var layer_yaw := yaw + deg_to_rad(float(layer.get("yaw", 0.0)))
        var s := scale * float(layer.get("scale", 1.0))
        var delay := float(layer.get("delay", 0.0))
        if delay > 0.0 and parent.is_inside_tree():
            # Nơi chứa có thể đã bị xoá trước khi hết hẹn giờ (rời hầm ngục, nạp lại game): bỏ qua lớp đó.
            var parent_ref: WeakRef = weakref(parent)
            parent.get_tree().create_timer(delay).timeout.connect(func() -> void:
                var holder: Node = parent_ref.get_ref() as Node
                if holder != null and holder.is_inside_tree():
                    _play_layer(holder, layer, at, layer_yaw, color, s))
            continue
        var node := _play_layer(parent, layer, at, layer_yaw, color, s)
        if node != null:
            out.append(node)
    return out

static func _play_layer(parent: Node, layer: Dictionary, at: Vector3, yaw: float, color: Color, s: float) -> Node3D:
    if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
        return null
    var src := str(layer.get("fx", ""))
    var life := float(layer.get("lifetime", -1.0))
    if src.begins_with("binbun:"):
        var colors: Array = [color, color.darkened(0.25), color.darkened(0.6)]
        return BinbunFX.spawn(parent, src.substr(7), at, colors, s, yaw, maxf(life, 0.0), float(layer.get("speed", 1.0)))
    var node: SkillFxNode
    if src.begins_with("spirit:"):
        var spec: Array = SPIRITS.get(src.substr(7), [])
        if spec.is_empty():
            return null
        node = spirit(parent, str(spec[0]), at, color, yaw, s * float(spec[2]), str(spec[1]), life if life > 0.0 else 1.6)
    else:
        node = spawn(parent, src, at, color, yaw, s, life)
    if node != null:
        if layer.has("spin"):
            node.spin_speed = float(layer["spin"])
        if layer.has("travel"):
            node.travel_speed = float(layer["travel"])
            node.travel_dir = Basis(Vector3.UP, yaw) * Vector3.FORWARD
        if layer.has("rise"):
            node.rise_speed = float(layer["rise"])
        if layer.has("tilt"):
            node.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(layer["tilt"])))
    return node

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
