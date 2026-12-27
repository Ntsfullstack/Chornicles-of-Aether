extends "res://prototype/world/regions/region_builder.gd"
## Thánh Điện Nhật Nguyệt (R6): quần đảo bay trên biển mây. Bến Cổng Sao, Vườn Mặt Trời, Vườn Mặt Trăng,
## Thánh Điện ở giữa, Nội Điện Nhật Thực (boss) bị phong ấn tới khi thắp cả hai bàn thờ.

const NameTag := preload("res://prototype/world/name_tag.gd")
const Layout := preload("res://prototype/world/regions/r6_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/sky_ground.gdshader")
const TEMPLE := "res://assets/quaternius/modular_temple/"
const ART := "res://assets/custom/environment/temple/"
const TOON := preload("res://world/shared/vegetation.gdshader")
var _stone := ShaderMaterial.new()
const VFX := preload("res://prototype/vfx.gd")
const Resident := preload("res://prototype/world/village_resident.gd")
## Đá đền: cẩm thạch trắng ngà + viền vàng (thay màu cát gốc của Modular Temple).
const STONE_TINT: Dictionary = {
    "dec3a5": "#DCD3C2", "f1e5d9": "#E8E1D4", "cca070": "#E2D3AE",
    "d5b28b": "#D6C9AF", "c28f56": "#B8995F",
}
const SUN_GOLD := Color("#FFC94D")
const MOON_SILVER := Color("#A9C8FF")

signal altars_changed
var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}
var altars_lit: Dictionary = {"sun": false, "moon": false}
var _altar_flames: Dictionary = {}
var _shrines: Dictionary[String, Vector3] = {}
var _gate_ring: Node3D
var _dawn_gate_ring: Node3D
var _dawn_gate_mesh: MeshInstance3D
var _dawn_gate_veil: MeshInstance3D
var _dawn_gate_light: OmniLight3D
var _dawn_gate_open: bool = true
var _seal: MeshInstance3D
var _seal_body: StaticBody3D
const SEAL_RADIUS: float = 12.0
var _clouds: MeshInstance3D


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    _ground.set_shader_parameter("base_y", Layout.BASE)
    streamer.name = "TempleStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _stone.shader = TOON
    _stone.set_shader_parameter("use_vertex_color", true)
    _stone.set_shader_parameter("sun_wrap", 0.35)
    _stone.set_shader_parameter("occlude", true)
    _build_clouds()
    _build_gate(host, capture)
    _build_east_gate(host, capture)
    _build_hall()
    _build_altar("sun", Layout.SUN, host, capture)
    _build_altar("moon", Layout.MOON, host, capture)
    _build_sanctum()
    _build_bridges()
    _build_floating_rocks()
    _build_shrines(host, capture)
    _build_chests(host, capture)
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    _build_edge_walls()
    if capture:
        streamer.load_all()


func _process(delta: float) -> void:
    if not visible:
        return
    if _gate_ring != null:
        _gate_ring.rotate_z(delta * 0.6)
    if _dawn_gate_open and _dawn_gate_ring != null:
        _dawn_gate_ring.rotate_z(delta * 0.6)


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "TempleChunk_%d_%d" % [coord.x, coord.y]
    var origin: Vector2 = _bounds.position + Vector2(coord * streamer.chunk_size)
    chunk.position = Vector3(origin.x, 0.0, origin.y)
    var ground := MeshInstance3D.new()
    ground.mesh = (data as Chunk).mesh
    ground.material_override = _ground
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(ground)
    var body := StaticBody3D.new()
    body.collision_layer = 1 | _terrain_layer()
    var shape := CollisionShape3D.new()
    var hm := (data as Chunk).ground as HeightMapShape3D
    shape.shape = hm
    shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk


# --- tiện ích ---------------------------------------------------------------------------------
func _terrain_layer() -> int:
    return Layout.TERRAIN_LAYER


func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, Layout.height(at), at.y)


func _poi2(id: String) -> Vector2:
    var p: Vector3 = _world.poi_position(id)
    return Vector2(p.x, p.z)


func _flat_material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.85
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission
    return material


## Kiểm tra cả cụm trước khi đặt để không chồng một phần lên bản cũ.
## Mỗi dòng: tên GLB, vị trí, góc quay Y (radian).
func _art(label: String, pieces: Array, distance: float) -> bool:
    var scenes: Dictionary = {}
    for piece: Array in pieces:
        var key: String = piece[0]
        if scenes.has(key):
            continue
        var path := ART + key + ".glb"
        if not ResourceLoader.exists(path):
            return false
        var scene := load(path) as PackedScene
        if scene == null:
            return false
        scenes[key] = scene
    for i in pieces.size():
        var piece: Array = pieces[i]
        var instance := (scenes[piece[0]] as PackedScene).instantiate() as Node3D
        instance.name = label if i == 0 else "%s_%d" % [label, i]
        instance.position = piece[1]
        instance.rotation.y = piece[2]
        for part: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
            part.material_override = _stone
            part.visibility_range_end = distance
        add_child(instance)
    return true


func _ruins(pieces: Array, base: Vector3, radius: float, count: int, indices: Array) -> void:
    for i: int in indices:
        var a := TAU * i / count
        pieces.append(["broken_pillar", base + Vector3(cos(a), 0, sin(a)) * radius, -a])


## Gộp mảnh Modular Temple thành 1 mesh. part = [file, x, y, z (đơn vị module), yaw độ, nghiêng độ]
func _merge_parts(node_name: String, parts: Array[Array], scale_value: float, base: Vector3, range_end: float = 120.0) -> MeshInstance3D:
    var tools: Dictionary = {}
    var materials: Dictionary = {}
    for part: Array in parts:
        var mesh := load(TEMPLE + str(part[0]) + ".obj") as Mesh
        if mesh == null:
            continue
        var aabb: AABB = mesh.get_aabb()
        var pivot := Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z)
        var basis := Basis(Vector3.UP, deg_to_rad(float(part[4]))) * Basis(Vector3.RIGHT, deg_to_rad(float(part[5])))
        basis = basis.scaled(Vector3.ONE * scale_value)
        var origin := Vector3(float(part[1]), float(part[2]), float(part[3])) * scale_value
        var xf := Transform3D(basis, origin) * Transform3D(Basis.IDENTITY, -pivot)
        for i in mesh.get_surface_count():
            var src := mesh.surface_get_material(i) as StandardMaterial3D
            var key: String = src.albedo_color.to_html(false) if src != null else "a9aeb5"
            if not tools.has(key):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                tools[key] = st
                materials[key] = _flat_material(Color(str(STONE_TINT.get(key, "#" + key))))
            (tools[key] as SurfaceTool).append_from(mesh, i, xf)
    var merged := ArrayMesh.new()
    for key: String in tools:
        var st: SurfaceTool = tools[key]
        st.generate_normals()
        st.commit(merged)
        merged.surface_set_material(merged.get_surface_count() - 1, materials[key])
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = merged
    node.position = base
    node.visibility_range_end = range_end
    add_child(node)
    return node


func _collider(node_name: String, shape: Shape3D, at: Vector3, yaw: float = 0.0) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    var col := CollisionShape3D.new()
    col.shape = shape
    body.position = at
    body.rotation.y = yaw
    body.add_child(col)
    add_child(body)
    return body


func _box(size: Vector3) -> BoxShape3D:
    var b := BoxShape3D.new()
    b.size = size
    return b


func _cylinder(radius: float, height: float) -> CylinderShape3D:
    var c := CylinderShape3D.new()
    c.radius = radius
    c.height = height
    return c


func _label(parent: Node3D, caption: String, y: float, size_px: int) -> Label3D:
    var label: Label3D = Label3D.new()
    label.text = caption
    label.position.y = y
    label.font_size = size_px
    label.modulate = CozyTheme.CREAM
    label.outline_size = 8
    label.outline_modulate = CozyTheme.OUTLINE
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)
    return label


func _brazier(node_name: String, at: Vector3, color: Color) -> void:
    if not _art(node_name, [["votive_basin", at, 0.0]], 80.0):
        _merge_parts(node_name, [["Prop_Vase_2", 0.0, 0.0, 0.0, 0.0, 0.0]], 1.6, at, 80.0)
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.position = at + Vector3.UP * 1.25
        fire.scale = Vector3.ONE * 0.35
        add_child(fire)
    var light := OmniLight3D.new()
    light.light_color = color
    light.light_energy = 0.7
    light.omni_range = 5.0
    light.position = at + Vector3.UP * 1.6
    add_child(light)


# --- biển mây ---------------------------------------------------------------------------------
func _build_clouds() -> void:
    _clouds = MeshInstance3D.new()
    _clouds.name = "CloudSea"
    var plane := PlaneMesh.new()
    plane.size = _bounds.grow(160.0).size
    _clouds.mesh = plane
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform vec4 top_color : source_color = vec4(0.98, 0.90, 0.92, 1.0);
uniform vec4 deep_color : source_color = vec4(0.72, 0.66, 0.86, 1.0);
varying vec3 world_pos;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 p = world_pos.xz * 0.03 + vec2(TIME * 0.01, TIME * 0.004);
    float n = noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15;
    ALBEDO = mix(deep_color.rgb, top_color.rgb, smoothstep(0.25, 0.8, n));
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    _clouds.material_override = mat
    _clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _clouds.position = Vector3(_bounds.get_center().x, Layout.CLOUD_Y, _bounds.get_center().y)
    add_child(_clouds)


# --- 1. Bến Cổng Sao --------------------------------------------------------------------------
func _build_gate(host: Node3D, capture: bool) -> void:
    _gate_ring = _build_portal(host, capture, "temple_gate", "StarGate", Color("#7FE3FF"),
        "Cổng Sao · về Vịnh Xác Tàu", "Bước qua Cổng Sao về Vịnh Xác Tàu", "to_isles")
    VFX.fireflies(self, _gate_ring.position + Vector3.DOWN * 0.2, Vector3(1.6, 1.6, 0.6)).amount = 20


func _build_east_gate(host: Node3D, capture: bool) -> void:
    _dawn_gate_ring = _build_portal(host, capture, "temple_dawn_gate", "DawnGate", Color("#FFB45E"),
        "Cổng Bình Minh · tới Cao Nguyên Rồng Ngủ", "Bước qua Cổng Bình Minh", "to_highland")
    _dawn_gate_mesh = _dawn_gate_ring.get_child(0) as MeshInstance3D
    _dawn_gate_veil = _dawn_gate_ring.get_child(1) as MeshInstance3D
    _dawn_gate_light = _dawn_gate_ring.get_child(2) as OmniLight3D
    set_dawn_gate_open(false)


func _build_portal(host: Node3D, capture: bool, poi: String, node_prefix: String, tint: Color,
        title: String, prompt: String, direction: String) -> Node3D:
    var base: Vector3 = _grounded(_poi2(poi))
    var gate := "star_gate" if poi == "temple_gate" else "dawn_gate"
    if not _art(node_prefix + "Pillars", [[gate, base, 0.0]], 120.0):
        var pillars: Array[Array] = []
        for side: float in [-1.0, 1.0]:
            pillars.append(["Pillar_Large_Base", side * 1.6, 0.0, 0.0, 0.0, 0.0])
            for k: int in range(1, 3):
                pillars.append(["Pillar_Large_Middle", side * 1.6, float(k), 0.0, 0.0, 0.0])
            pillars.append(["Pillar_Large_Top", side * 1.6, 3.0, 0.0, 0.0, 0.0])
        _merge_parts(node_prefix + "Pillars", pillars, 1.4, base + Vector3.DOWN * 0.05)
    for side: float in [-1.0, 1.0]:
        _collider("%sPillar_%d" % [node_prefix, int(side)], _cylinder(0.7, 5.0),
            base + Vector3(side * 1.6 * 1.4, 2.5, 0))
    var ring_node: Node3D = Node3D.new()
    ring_node.name = node_prefix + "Ring"
    ring_node.position = base + Vector3.UP * 2.6
    add_child(ring_node)
    var ring: MeshInstance3D = MeshInstance3D.new()
    var torus: TorusMesh = TorusMesh.new()
    torus.inner_radius = 1.55
    torus.outer_radius = 1.75
    torus.rings = 32
    torus.ring_segments = 6
    ring.mesh = torus
    ring.rotation.x = PI * 0.5
    ring.material_override = _flat_material(tint, 2.6)
    ring_node.add_child(ring)
    var veil: MeshInstance3D = MeshInstance3D.new()
    var disc: CylinderMesh = CylinderMesh.new()
    disc.top_radius = 1.55
    disc.bottom_radius = 1.55
    disc.height = 0.02
    disc.radial_segments = 32
    veil.mesh = disc
    veil.rotation.x = PI * 0.5
    var veil_mat: StandardMaterial3D = StandardMaterial3D.new()
    veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    veil_mat.albedo_color = Color(tint, 0.35)
    veil.material_override = veil_mat
    ring_node.add_child(veil)
    var light: OmniLight3D = OmniLight3D.new()
    light.light_color = tint
    light.light_energy = 1.8
    light.omni_range = 9.0
    ring_node.add_child(light)
    var board: Node3D = Node3D.new()
    board.name = node_prefix + "Board"
    board.position = base + Vector3(0, 0.2, 1.2)
    add_child(board)
    _label(board, title, 3.6, 26).visibility_range_end = 28.0
    if not capture:
        npcs.append({"node": board, "prompt": prompt, "action": Callable(host, "_take_star_gate").bind(direction)})
    return ring_node


func set_dawn_gate_open(open: bool) -> void:
    if _dawn_gate_mesh == null or (_dawn_gate_mesh.material_override != null and _dawn_gate_open == open):
        return
    _dawn_gate_open = open
    _dawn_gate_mesh.material_override = _flat_material(Color("#FFB45E"), 2.6) if open else _flat_material(Color("#565457"))
    _dawn_gate_veil.visible = open
    _dawn_gate_light.visible = open


# --- 2. Thánh Điện ----------------------------------------------------------------------------
func _legacy_hall(base: Vector3, s: float) -> void:
    var parts: Array[Array] = []
    # Sàn tròn lát đá 7×7 module, thảm Nhật Thực giữa.
    for gx in range(-3, 4):
        for gz in range(-3, 4):
            if Vector2(gx, gz).length() > 3.4:
                continue
            parts.append(["Floor_Normal_Square", gx, 0.0, gz, 0.0, 0.0])
    parts.append(["Prop_Rug_Eclipse", 0.0, 0.03, 0.0, 0.0, 0.0])
    # Vòng 12 cột lớn có vòm, chừa 4 lối vào (đông Mặt Trời, tây Mặt Trăng, bắc Nội Điện, nam Bến).
    for i in 12:
        var a: float = TAU * float(i) / 12.0
        var x: float = cos(a) * 4.2
        var z: float = sin(a) * 4.2
        parts.append(["Pillar_Large_Base", x, 0.0, z, 0.0, 0.0])
        for k in range(1, 4):
            parts.append(["Pillar_Large_Middle", x, float(k), z, 0.0, 0.0])
        parts.append(["Pillar_Large_Top", x, 4.0, z, 0.0, 0.0])
    # Cửa lớn: Mặt Trời phía đông, Mặt Trăng phía tây, Nhật Thực phía bắc.
    parts.append(["Wall_Straight_Door_Sun", 5.4, 0.0, 0.0, 90.0, 0.0])
    parts.append(["Wall_Straight_Door_Moon", -5.4, 0.0, 0.0, 90.0, 0.0])
    parts.append(["Wall_Straight_Door_Eclipse", 0.0, 0.0, -5.4, 0.0, 0.0])
    for side in [-1.0, 1.0]:
        parts.append(["Prop_Flag_Sun", 5.2, 0.0, side * 1.3, 90.0, 0.0])
        parts.append(["Prop_Flag_Moon", -5.2, 0.0, side * 1.3, 90.0, 0.0])
        parts.append(["Prop_Flag_Eclipse", side * 1.3, 0.0, -5.2, 0.0, 0.0])
    # Bệ thờ trung tâm.
    parts.append(["Tower_Decoration_Base", 0.0, 0.0, 0.0, 0.0, 0.0])
    parts.append(["Prop_Vase_1", 2.0, 0.0, 2.0, 0.0, 0.0])
    parts.append(["Prop_Vase_3", -2.0, 0.0, 2.0, 0.0, 0.0])
    var hall := _merge_parts("TempleHall", parts, s, base, 200.0)
    hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _build_hall() -> void:
    var center: Vector2 = Layout.TEMPLE
    var base: Vector3 = Vector3(center.x, Layout.BASE + 3.0 + 0.02, center.y)
    var s: float = 1.6
    var art := [
        ["hall_compass", base + Vector3.DOWN * 0.194, 0.0],
        ["sanctum_facade", base + Vector3.FORWARD * 6.72, 0.0],
        ["side_hall", base + Vector3.LEFT * 6.72, PI / 2.0],
    ]
    # Phía camera (+X, +Z) chỉ đặt cột gãy thấp: nhà phụ mái cao ở +X che sân và bị dither
    # cả mảng mái sát camera (GPU 13.9 -> 25.9 ms ở góc mặt tiền).
    _ruins(art, base, 6.72, 12, [11, 0, 1, 2, 3, 4])
    if not _art("TempleHall", art, 200.0):
        _legacy_hall(base, s)
    for i in 12:
        var a: float = TAU * float(i) / 12.0
        _collider("HallPillar_%d" % i, _cylinder(0.8, 7.0), base + Vector3(cos(a), 0, sin(a)) * 4.2 * s + Vector3.UP * 3.5)
    for door: Array in [[Vector3(5.4, 0, 0), 90.0], [Vector3(-5.4, 0, 0), 90.0], [Vector3(0, 0, -5.4), 0.0]]:
        var at: Vector3 = base + (door[0] as Vector3) * s
        _collider("HallDoor_%d" % int(at.x), _box(Vector3(1.6 * s, 3.4 * s, 0.4)), at + Vector3.UP * 1.7 * s, deg_to_rad(float(door[1])))
    # Quả cầu Nhật Nguyệt lơ lửng trên bệ: nửa vàng nửa bạc, xoay chậm.
    var orb := MeshInstance3D.new()
    orb.name = "EclipseOrb"
    var sphere := SphereMesh.new()
    sphere.radius = 0.9
    sphere.height = 1.8
    sphere.radial_segments = 16
    sphere.rings = 8
    orb.mesh = sphere
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded;
uniform vec4 sun : source_color = vec4(1.0, 0.79, 0.3, 1.0);
uniform vec4 moon : source_color = vec4(0.66, 0.78, 1.0, 1.0);
void fragment() {
    float side = smoothstep(-0.05, 0.05, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).x);
    float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
    ALBEDO = mix(moon.rgb, sun.rgb, side) * (0.8 + rim);
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    orb.material_override = mat
    orb.position = base + Vector3.UP * 3.4
    add_child(orb)
    var spin := orb.create_tween().set_loops()
    spin.tween_property(orb, "rotation:y", TAU, 14.0).from(0.0)
    var glow := OmniLight3D.new()
    glow.light_color = Color("#FFE6B0")
    glow.light_energy = 0.8
    glow.omni_range = 10.0
    glow.position = orb.position
    add_child(glow)
    for i in 4:
        var a: float = TAU * float(i) / 4.0 + PI / 4.0
        _brazier("HallBrazier_%d" % i, base + Vector3(cos(a), 0, sin(a)) * 3.0 * s, Color("#FFC77A"))


# --- 3. Hai bàn thờ Mặt Trời / Mặt Trăng ------------------------------------------------------
func _legacy_altar(base: Vector3, id: String, sun: bool) -> void:
    var parts: Array[Array] = []
    for gx in range(-2, 3):
        for gz in range(-2, 3):
            if Vector2(gx, gz).length() < 2.6:
                parts.append(["Floor_Normal_Square", gx, 0.0, gz, 0.0, 0.0])
    parts.append(["Prop_Rug_Sun" if sun else "Prop_Rug_Moon", 0.0, 0.03, 0.0, 0.0, 0.0])
    for i in 6:
        var a: float = TAU * float(i) / 6.0
        parts.append(["Pillar_Large_Base", cos(a) * 3.0, 0.0, sin(a) * 3.0, 0.0, 0.0])
        parts.append(["Pillar_Large_Middle", cos(a) * 3.0, 1.0, sin(a) * 3.0, 0.0, 0.0])
        if i % 2 == 0:
            parts.append(["Pillar_Large_Top", cos(a) * 3.0, 2.0, sin(a) * 3.0, 0.0, 0.0])
    parts.append(["Tower_Decoration_Base", 0.0, 0.0, 0.0, 0.0, 0.0])
    parts.append(["Prop_Flag_Sun" if sun else "Prop_Flag_Moon", 0.0, 0.0, -2.4, 0.0, 0.0])
    _merge_parts("Altar_" + id, parts, 1.5, base, 160.0)


func _build_altar(id: String, center: Vector2, host: Node3D, capture: bool) -> void:
    var base: Vector3 = _grounded(center) + Vector3.DOWN * 0.02
    var sun: bool = id == "sun"
    var art := [[id + "_altar", base, 0.0],
        [id + "_pergola", base + Vector3.FORWARD * (4.5 * sin(PI / 3.0)), 0.0]]
    _ruins(art, base, 4.5, 6, [1, 2])
    if not _art("Altar_" + id, art, 160.0):
        _legacy_altar(base, id, sun)
    for i in 6:
        var a: float = TAU * float(i) / 6.0
        _collider("AltarPillar_%s_%d" % [id, i], _cylinder(0.75, 3.4), base + Vector3(cos(a), 0, sin(a)) * 4.5 + Vector3.UP * 1.7)
    # Ngọn lửa thờ: tắt (đá xám) → thắp (vàng/bạc phát sáng).
    var flame := MeshInstance3D.new()
    flame.name = "AltarFlame_" + id
    var gem := SphereMesh.new()
    gem.radius = 0.5
    gem.height = 1.3
    gem.radial_segments = 6
    gem.rings = 3
    flame.mesh = gem
    flame.position = base + Vector3.UP * 2.3
    flame.material_override = _flat_material(Color("#5E6070"), 0.0)
    add_child(flame)
    var light := OmniLight3D.new()
    light.light_color = SUN_GOLD if sun else MOON_SILVER
    light.light_energy = 0.0
    light.omni_range = 11.0
    light.position = flame.position
    add_child(light)
    _altar_flames[id] = [flame, light]
    var node := Node3D.new()
    node.name = "AltarTouch_" + id
    node.position = base + Vector3(0, 0.2, 2.0)
    add_child(node)
    _label(node, "Bàn Thờ Mặt Trời" if sun else "Bàn Thờ Mặt Trăng", 3.4, 26).visibility_range_end = 26.0
    if not capture:
        npcs.append({"node": node, "prompt": "Thắp " + ("Bàn Thờ Mặt Trời" if sun else "Bàn Thờ Mặt Trăng"),
            "action": Callable(host, "_light_temple_altar").bind(id)})


## Thắp bàn thờ (từ host hoặc khôi phục save). Trả về true nếu vừa đổi trạng thái.
func set_altar_lit(id: String, lit: bool, quiet: bool = false) -> bool:
    if not altars_lit.has(id) or bool(altars_lit[id]) == lit:
        return false
    altars_lit[id] = lit
    var parts: Array = _altar_flames.get(id, [])
    if parts.size() == 2:
        var color: Color = SUN_GOLD if id == "sun" else MOON_SILVER
        (parts[0] as MeshInstance3D).material_override = _flat_material(color if lit else Color("#5E6070"), 3.0 if lit else 0.0)
        (parts[1] as OmniLight3D).light_energy = 2.4 if lit else 0.0
        if lit and not quiet and is_inside_tree():
            VFX.fireflies(self, (parts[0] as Node3D).position, Vector3(1.2, 1.2, 1.2)).amount = 24
    set_sanctum_seal(both_altars_lit())
    if not quiet:
        altars_changed.emit()
    return true


func both_altars_lit() -> bool:
    return bool(altars_lit["sun"]) and bool(altars_lit["moon"])


# --- 4. Nội Điện Nhật Thực (boss) + phong ấn ---------------------------------------------------
func _legacy_sanctum(base: Vector3) -> void:
    var parts: Array[Array] = []
    for gx in range(-4, 5):
        for gz in range(-4, 5):
            if Vector2(gx, gz).length() <= 4.4:
                parts.append(["Floor_Normal_Square", gx, 0.0, gz, 0.0, 0.0])
    parts.append(["Prop_Rug_Eclipse", 0.0, 0.03, 0.0, 0.0, 0.0])
    for i in 10:
        if i == 2:
            continue  # lối vào từ cầu phía đông nam
        var a: float = TAU * float(i) / 10.0
        var x: float = cos(a) * 5.6
        var z: float = sin(a) * 5.6
        parts.append(["Pillar_Large_Base", x, 0.0, z, 0.0, 0.0])
        for k in range(1, 3 + i % 2):
            parts.append(["Pillar_Large_Middle", x, float(k), z, 15.0 * k, 0.0])
        parts.append(["Pillar_Large_Top", x, float(3 + i % 2), z, 0.0, 0.0])
    _merge_parts("Sanctum", parts, 1.6, base, 200.0)


func _build_sanctum() -> void:
    var center: Vector2 = Layout.SANCTUM
    var base: Vector3 = Vector3(center.x, Layout.BASE + 5.0 + 0.02, center.y)
    var depth := 8.96 * (sin(PI / 5.0) + sin(2.0 * PI / 5.0)) / 2.0
    var art := [["eclipse_court", base, 0.0], ["eclipse_arcade", base + Vector3.FORWARD * depth, 0.0]]
    _ruins(art, base, 8.96, 10, [0, 1, 3, 4, 5])
    if not _art("Sanctum", art, 200.0):
        _legacy_sanctum(base)
    for i in 10:
        if i == 2:
            continue
        var a: float = TAU * float(i) / 10.0
        _collider("SanctumPillar_%d" % i, _cylinder(0.8, 6.5), base + Vector3(cos(a), 0, sin(a)) * 5.6 * 1.6 + Vector3.UP * 3.2)
    # Phong ấn: vòm sáng vàng-bạc + vòng tường vô hình (giống Đỉnh Tinh Tú).
    _seal = MeshInstance3D.new()
    _seal.name = "SanctumSeal"
    var dome := SphereMesh.new()
    dome.radius = SEAL_RADIUS
    dome.height = SEAL_RADIUS * 0.9
    dome.is_hemisphere = true
    dome.radial_segments = 32
    dome.rings = 10
    _seal.mesh = dome
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment() {
    float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
    float side = smoothstep(0.35, 0.65, UV.x);
    vec3 tint = mix(vec3(0.66, 0.78, 1.0), vec3(1.0, 0.8, 0.35), side);
    float bands = smoothstep(0.92, 1.0, sin(UV.y * 50.0 - TIME * 1.2) * 0.5 + 0.5);
    ALBEDO = tint;
    ALPHA = clamp(rim * 0.6 + bands * 0.12 + 0.03, 0.0, 1.0);
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    _seal.material_override = mat
    _seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _seal.position = base + Vector3.DOWN * 0.2
    add_child(_seal)
    _seal_body = StaticBody3D.new()
    _seal_body.name = "SanctumSealBody"
    _seal_body.position = _seal.position
    add_child(_seal_body)
    var sides: int = 24
    for i in sides:
        var a: float = TAU * (float(i) + 0.5) / float(sides)
        var col := CollisionShape3D.new()
        col.shape = _box(Vector3(TAU * SEAL_RADIUS / float(sides) + 0.4, 16.0, 0.6))
        col.position = Vector3(cos(a), 0.0, sin(a)) * SEAL_RADIUS + Vector3.DOWN * 1.0
        col.rotation.y = -a + PI * 0.5
        _seal_body.add_child(col)


func set_sanctum_seal(open: bool) -> void:
    if _seal == null:
        return
    _seal_body.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
    if not open:
        _seal.visible = true
        _seal.scale = Vector3.ONE
        return
    if not is_inside_tree() or not _seal.visible:
        _seal.visible = false
        return
    var tween := _seal.create_tween()
    tween.tween_property(_seal, "scale", Vector3(1.15, 0.05, 1.15), 1.2).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(_seal.hide)


## Người chơi kẹt trong vòm phong ấn khi tải game: điểm ngay ngoài lối vào (đầu cầu).
func seal_exit_for(at: Vector3) -> Vector3:
    if _seal_body == null or _seal_body.process_mode == Node.PROCESS_MODE_DISABLED:
        return Vector3.INF
    var center := Vector2(_seal.position.x, _seal.position.z)
    if Vector2(at.x, at.z).distance_to(center) > SEAL_RADIUS + 0.5:
        return Vector3.INF
    var out: Vector2 = (Layout.BRIDGES[4][1] as Vector2).lerp(Layout.BRIDGES[4][0] as Vector2, 0.25)
    return _grounded(out) + Vector3.UP * 0.4


# --- 5. Cầu đá + đá trôi -----------------------------------------------------------------------
func _build_bridges() -> void:
    for b in Layout.BRIDGES.size():
        var a: Vector2 = Layout.BRIDGES[b][0]
        var c: Vector2 = Layout.BRIDGES[b][1]
        var dir: Vector2 = (c - a).normalized()
        var side := Vector2(-dir.y, dir.x)
        var length: float = a.distance_to(c)
        var steps: int = maxi(2, int(length / 3.0))
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        for s_side in [-1.0, 1.0]:
            for i in steps:
                var p0: Vector2 = a.lerp(c, float(i) / float(steps)) + side * Layout.BRIDGE_HALF * 0.92 * s_side
                var p1: Vector2 = a.lerp(c, float(i + 1) / float(steps)) + side * Layout.BRIDGE_HALF * 0.92 * s_side
                var h0: float = Layout.height(a.lerp(c, float(i) / float(steps)))
                var h1: float = Layout.height(a.lerp(c, float(i + 1) / float(steps)))
                var from := Vector3(p0.x, h0, p0.y)
                var to := Vector3(p1.x, h1, p1.y)
                # Tay vịn: hộp mảnh nối hai cột.
                _rail_box(st, from + Vector3.UP * 0.85, to + Vector3.UP * 0.85, 0.18, 0.14)
                # Cột lan can ở mỗi nút.
                _rail_box(st, from + Vector3.UP * 0.02, from + Vector3.UP * 0.95, 0.22, 0.22)
                if i == steps - 1:
                    _rail_box(st, to + Vector3.UP * 0.02, to + Vector3.UP * 0.95, 0.22, 0.22)
        st.generate_normals()
        var rail := MeshInstance3D.new()
        rail.name = "BridgeRail_%d" % b
        rail.mesh = st.commit()
        rail.material_override = _flat_material(Color("#E2D9C6"))
        rail.visibility_range_end = 140.0
        add_child(rail)


## Hộp chữ nhật từ `from` tới `to` (trục dài), tiết diện w×h. Mặt trước theo chiều kim đồng hồ.
func _rail_box(st: SurfaceTool, from: Vector3, to: Vector3, w: float, h: float) -> void:
    var axis: Vector3 = to - from
    if axis.length() < 0.01:
        return
    var fwd: Vector3 = axis.normalized()
    var up_ref: Vector3 = Vector3.UP if absf(fwd.y) < 0.9 else Vector3.RIGHT
    var right: Vector3 = fwd.cross(up_ref).normalized() * w * 0.5
    var up: Vector3 = right.cross(fwd).normalized() * h * 0.5
    var corners: Array[Vector3] = []
    for end: Vector3 in [from, to]:
        corners.append(end - right - up)
        corners.append(end + right - up)
        corners.append(end + right + up)
        corners.append(end - right + up)
    var faces: Array[Array] = [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
    var center: Vector3 = (from + to) * 0.5
    for f: Array in faces:
        var q: Array[Vector3] = [corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]]]
        for tri: Array in [[0, 1, 2], [0, 2, 3]]:
            var va: Vector3 = q[tri[0]]
            var vb: Vector3 = q[tri[1]]
            var vc: Vector3 = q[tri[2]]
            var n: Vector3 = (vb - va).cross(vc - va)
            if n.dot((va + vb + vc) / 3.0 - center) < 0.0:
                var tmp: Vector3 = vb
                vb = vc
                vc = tmp
            # Godot: mặt trước theo chiều kim đồng hồ khi nhìn từ ngoài → phát a, c, b.
            st.add_vertex(va)
            st.add_vertex(vc)
            st.add_vertex(vb)


func _build_floating_rocks() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 6060
    var rock_mat := _flat_material(Color("#B9AE9E"))
    var moss := _flat_material(Color("#6F9A5A"))
    for i in 22:
        var p := Vector2(rng.randf_range(_bounds.position.x - 40, _bounds.end.x + 40), rng.randf_range(_bounds.position.y - 40, _bounds.end.y + 40))
        if Layout.height(p) > Layout.EDGE_Y - 8.0:
            continue
        var size: float = rng.randf_range(1.5, 4.5)
        var node := MeshInstance3D.new()
        node.name = "FloatRock_%d" % i
        var cone := CylinderMesh.new()
        cone.top_radius = size
        cone.bottom_radius = 0.1
        cone.height = size * 1.8
        cone.radial_segments = 6
        cone.rings = 1
        node.mesh = cone
        node.material_override = rock_mat
        node.position = Vector3(p.x, Layout.BASE + rng.randf_range(-12.0, 10.0), p.y)
        node.rotation.y = rng.randf() * TAU
        node.visibility_range_end = 260.0
        add_child(node)
        var cap := MeshInstance3D.new()
        var top := CylinderMesh.new()
        top.top_radius = size * 0.92
        top.bottom_radius = size
        top.height = 0.4
        top.radial_segments = 6
        cap.mesh = top
        cap.material_override = moss
        cap.position = Vector3.UP * size * 0.9
        node.add_child(cap)
        var bob := node.create_tween().set_loops()
        bob.tween_property(node, "position:y", node.position.y + 0.8, rng.randf_range(3.0, 5.0)).set_trans(Tween.TRANS_SINE)
        bob.tween_property(node, "position:y", node.position.y, rng.randf_range(3.0, 5.0)).set_trans(Tween.TRANS_SINE)


# --- 6. Điểm lưu, rương, NPC, tường mép ------------------------------------------------------
func _build_shrines(host: Node3D, capture: bool) -> void:
    for poi: Dictionary in _world.pois_of_type(Layout.ID, "shrine"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_poi2(id))
        _shrines[id] = at
        var node := Node3D.new()
        node.name = id
        node.position = at
        add_child(node)
        if not _art(id + "Stone", [["votive_basin", at, 0.0]], 80.0):
            _merge_parts(id + "Stone", [["Tower_Decoration_Base", 0.0, 0.0, 0.0, 0.0, 0.0]], 0.9, at, 80.0)
        var gem := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.26
        sphere.height = 0.65
        sphere.radial_segments = 6
        sphere.rings = 2
        gem.mesh = sphere
        gem.position.y = 1.9
        gem.material_override = _flat_material(Color("#FFE6A0"), 2.4)
        node.add_child(gem)
        _label(node, str(poi.name), 2.7, 26).visibility_range_end = 26.0
        _collider(id + "Body", _cylinder(0.6, 1.6), at + Vector3.UP * 0.8)
        if not capture:
            npcs.append({"node": node, "prompt": "Lưu và hồi máu", "action": Callable(host, "_use_temple_shrine").bind(id)})


func shrine_respawn(id: String) -> Vector3:
    var at: Vector3 = _shrines.get(id, _world.poi_position("temple_dock"))
    return at + Vector3(1.2, 0.6, 1.2)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "temple_chest_%02d" % i
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(_poi2(id))
        add_child(chest)
        chest.build(Color("#F1E3B8"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_temple_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương thánh điện", "action": Callable(host, "_claim_temple_chest").bind(id)})


func _build_npcs(host: Node3D, capture: bool) -> void:
    var id := "temple_priest"
    var npc_name: String = str(_world.poi(id).get("name", id))
    var message := "Mặt Trời và Mặt Trăng từng cùng canh giữ nơi này. Giờ chỉ còn một ngọn lửa le lói."
    var npc: Resident = Resident.new()
    npc.name = id
    npc.position = _grounded(_poi2(id))
    npc.activity = "Idle_B"
    npc.before_boss = [message]
    npc.after_boss = [message]
    add_child(npc)
    npc.configure("res://assets/kaykit/adventurers/characters/Mage.glb", "res://assets/kaykit/adventurers_extra/mage_texture_alt_C.png", "")
    npc.setup_speech()
    NameTag.attach(npc, npc_name, "Tư tế Thánh Điện", 2.75)
    var marker: Label3D = _label(npc, "!", 4.28, 44)
    marker.modulate = CozyTheme.AMBER
    marker.hide()
    if not capture:
        npcs.append({"node": npc, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
            "quest_marker": marker, "action": Callable(host, "_talk_temple_npc").bind(id, message)})


func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    var y: float = Layout.BASE + 10.0
    _collider("TempleEdgeWest", _box(Vector3(1.5, 60, b.size.y)), Vector3(b.position.x + 0.8, y, b.get_center().y))
    _collider("TempleEdgeEast", _box(Vector3(1.5, 60, b.size.y)), Vector3(b.end.x - 0.8, y, b.get_center().y))
    _collider("TempleEdgeNorth", _box(Vector3(b.size.x, 60, 1.5)), Vector3(b.get_center().x, y, b.position.y + 0.8))
    _collider("TempleEdgeSouth", _box(Vector3(b.size.x, 60, 1.5)), Vector3(b.get_center().x, y, b.end.y - 0.8))


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Tư Tế Aurel (Chương 8 · đại điện Thánh Điện).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Tư Tế Aurel",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
