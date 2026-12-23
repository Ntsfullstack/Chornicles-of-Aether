extends "res://prototype/world/regions/r6_temple_builder.gd"
## Cao Nguyên Rồng Ngủ (R7): cao nguyên đá trên biển mây hoàng hôn. Cổng Bình Minh, Trại Người Giữ Lửa,
## Rừng Đá, Nghĩa Địa Xương Rồng, Lò Rèn Người Lùn Cổ, Đỉnh Gió, Miệng Núi Lửa (rồng ngủ, bị phong ấn tới khi
## đánh thức ba Đá Rune theo đúng thứ tự Đá → Gió → Lửa).
## Kế thừa tiện ích từ R6 (_merge_parts, _collider, _label, _rail_box…); mọi hàm build được viết lại.

const HL := preload("res://prototype/world/regions/r7_layout.gd")
const HGround := preload("res://world/shared/highland_ground.gdshader")
const HIGHLAND_ART := "res://assets/custom/environment/highland/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const DUNGEON := "res://assets/kaykit/dungeon/models/"
const DRAGON := "res://assets/quaternius/monsters_animated/Dragon.fbx"
## Thứ tự đúng để đánh thức rune (gợi ý ở bích họa trong trại).
const RUNE_ORDER: Array[String] = ["stone", "wind", "fire"]
const RUNE_COLORS: Dictionary = {"stone": Color("#E0B46A"), "wind": Color("#9FE8FF"), "fire": Color("#FF7A2E")}
const RUNE_NAMES: Dictionary = {"stone": "Đá Rune Đá", "wind": "Đá Rune Gió", "fire": "Đá Rune Lửa"}
const EMBER := Color("#FF8A3D")
const CALDERA_SEAL_RADIUS: float = 17.0

signal runes_changed
var runes_lit: Dictionary = {"stone": false, "wind": false, "fire": false}
var _rune_parts: Dictionary = {}
var _sleeping_dragon: Node3D
var _dragon_breath: OmniLight3D
var _breath_time: float = 0.0


func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(HL.ID)
    _stone.shader = TOON
    _stone.set_shader_parameter("use_vertex_color", true)
    _stone.set_shader_parameter("sun_wrap", 0.35)
    _stone.set_shader_parameter("occlude", true)
    _ground.shader = HGround
    _ground.set_shader_parameter("base_y", HL.BASE)
    streamer.name = "HighlandStreamer"
    streamer.configure(_bounds, HL.CHUNK_SIZE, HL.chunk_path, _make_chunk)
    add_child(streamer)
    _build_clouds()
    _tint_clouds()
    _build_dawn_gate(host, capture)
    _build_keeper_camp(host, capture)
    _build_stone_forest()
    _build_dragon_bones()
    _build_forge()
    _build_runes(host, capture)
    _build_caldera()
    _build_scatter()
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
        _gate_ring.rotate_z(delta * 0.5)
    # Rồng ngủ thở: ánh lửa trong mũi sáng lên rồi tắt dần.
    if _dragon_breath != null and _sleeping_dragon != null and _sleeping_dragon.visible:
        _breath_time += delta
        _dragon_breath.light_energy = 0.6 + 1.4 * pow(maxf(0.0, sin(_breath_time * 0.9)), 3.0)


func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := super._make_chunk(coord, data)
    chunk.name = "HighlandChunk_%d_%d" % [coord.x, coord.y]
    return chunk


func _terrain_layer() -> int:
    return HL.TERRAIN_LAYER


func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, HL.height(at), at.y)


## Mesh gộp từ một scene (tscn/gltf), gốc dời về chân, cao `height` m.
func _scaled_mesh(path: String, height: float) -> Mesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate()
    var parts := SurfaceTool.new()
    parts.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sources: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        sources.push_front(model)
    for source: MeshInstance3D in sources:
        var xf: Transform3D = source.transform
        var parent: Node = source.get_parent()
        while parent is Node3D and parent != model:
            xf = (parent as Node3D).transform * xf
            parent = parent.get_parent()
        if source.mesh != null:
            for i in source.mesh.get_surface_count():
                parts.append_from(source.mesh, i, xf)
    model.free()
    var combined: ArrayMesh = parts.commit()
    if combined == null or combined.get_surface_count() == 0:
        return null
    var box: AABB = combined.get_aabb()
    if box.size.y <= 0.001:
        return null
    var k: float = height / box.size.y
    var pivot: Vector3 = box.get_center()
    pivot.y = box.position.y
    var result := SurfaceTool.new()
    result.begin(Mesh.PRIMITIVE_TRIANGLES)
    result.append_from(combined, 0, Transform3D(Basis.from_scale(Vector3.ONE * k), -pivot * k))
    result.generate_normals()
    return with_lods(result.commit())


func _multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material, range_end: float = 140.0) -> void:
    # Cỏ thấp không đổ bóng (bóng của bụi 0,8 m không thấy từ camera trên cao, tốn gấp đôi tam giác).
    chunked_multimesh(self, node_name, mesh, transforms, material, range_end, range_end > 100.0)


func _asset(node_name: String, path: String, at: Vector3, scale_value: float, yaw: float = 0.0) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var node := packed.instantiate() as Node3D
    node.name = node_name
    node.position = at
    node.rotation.y = yaw
    node.scale = Vector3.ONE * scale_value
    add_child(node)
    for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
        (child as GeometryInstance3D).visibility_range_end = 120.0
    return node


func _highland_art(label: String, key: String, at: Vector3, yaw: float = 0.0, distance: float = 120.0) -> Node3D:
    var model := _asset(label, HIGHLAND_ART + key + ".glb", at, 1.0, yaw)
    if model != null:
        for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
            part.material_override = _stone
            part.visibility_range_end = distance
    return model


# Mặt dốc tụt sâu hơn chân GLB ở sườn núi. Đỡ phần hở bằng đá, không đổi mặt đi.
func _footing(model: Node3D, mesh: Mesh, depth: float) -> void:
    var support := MeshInstance3D.new()
    support.mesh = mesh
    support.position.y = -depth
    support.material_override = _flat_material(Color("#413941"))
    support.visibility_range_end = 120.0
    model.add_child(support)


func _fire(at: Vector3, size: float) -> void:
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.position = at
        fire.scale = Vector3.ONE * size
        add_child(fire)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
    var light := OmniLight3D.new()
    light.light_color = color
    light.light_energy = energy
    light.omni_range = reach
    light.position = at
    add_child(light)
    return light


# --- biển mây hoàng hôn ------------------------------------------------------------------------
func _tint_clouds() -> void:
    _clouds.position = Vector3(_bounds.get_center().x, HL.CLOUD_Y, _bounds.get_center().y)
    var mat := _clouds.material_override as ShaderMaterial
    mat.set_shader_parameter("top_color", Color(1.0, 0.86, 0.72))
    mat.set_shader_parameter("deep_color", Color(0.78, 0.55, 0.58))


# --- 1. Cổng Bình Minh -------------------------------------------------------------------------
func _build_dawn_gate(host: Node3D, capture: bool) -> void:
    # Giữ lòng bậc trùng tim đường và áp theo độ dốc, không thêm va chạm.
    var path := (HL.CAMP - HL.GATE).normalized()
    var dock := Geometry2D.get_closest_point_to_segment(_poi2("highland_dock"), HL.GATE, HL.CAMP)
    var steps := _highland_art("DawnSteps", "dawn_steps", _grounded(dock) + Vector3.DOWN * 0.05, atan2(-path.x, -path.y))
    if steps != null:
        var across := Vector2(-path.y, path.x)
        # Trừ 9 cm chênh cao đã có sẵn giữa hai đầu bậc.
        steps.rotation.x = atan2(HL.height(dock + path * 3.0) - HL.height(dock - path * 3.0) - 0.09, 6.0)
        steps.rotation.z = atan2(HL.height(dock + across * 3.0) - HL.height(dock - across * 3.0), 6.0)
        # Hai bờ tường đá hai bên lòng bậc (cao ~1 m) chặn người chơi, lòng bậc vẫn đi được.
        for side: float in [-1.0, 1.0]:
            var wall_at: Vector3 = steps.position + Vector3(side * 2.78, 0.5, 0).rotated(Vector3.UP, steps.rotation.y)
            _collider("DawnStepsWall_%d" % int(side), _box(Vector3(0.92, 1.0, 5.4)), wall_at, steps.rotation.y)
    var base: Vector3 = _grounded(_poi2("highland_gate"))
    var yaw: float = Vector2(base.x - HL.CENTER.x, base.z - HL.CENTER.y).angle_to(Vector2.RIGHT)
    var stone := _flat_material(Color("#4A4446"))
    for side in [-1.0, 1.0]:
        var menhir := MeshInstance3D.new()
        var prism := CylinderMesh.new()
        prism.top_radius = 0.45
        prism.bottom_radius = 0.8
        prism.height = 6.0
        prism.radial_segments = 5
        prism.rings = 1
        menhir.mesh = prism
        menhir.material_override = stone
        var offset := Vector3(side * 2.4, 2.8, 0).rotated(Vector3.UP, yaw + PI * 0.5)
        menhir.position = base + offset
        menhir.rotation = Vector3(0.0, side * 0.3, 0.0)
        add_child(menhir)
        _collider("DawnGatePillar_%d" % int(side), _cylinder(0.7, 6.0), base + offset)
        # Rune khắc phát sáng trên mỗi trụ.
        var glyph := MeshInstance3D.new()
        var plate := BoxMesh.new()
        plate.size = Vector3(0.12, 1.6, 0.5)
        glyph.mesh = plate
        glyph.material_override = _flat_material(EMBER, 2.2)
        glyph.position = Vector3(0, 0.6, 0)
        menhir.add_child(glyph)
    _gate_ring = Node3D.new()
    _gate_ring.name = "DawnGateRing"
    _gate_ring.position = base + Vector3.UP * 3.0
    _gate_ring.rotation.y = yaw + PI * 0.5
    add_child(_gate_ring)
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 1.6
    torus.outer_radius = 1.8
    torus.rings = 32
    torus.ring_segments = 6
    ring.mesh = torus
    ring.rotation.x = PI * 0.5
    ring.material_override = _flat_material(Color("#FFB45E"), 2.6)
    _gate_ring.add_child(ring)
    var veil := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 1.6
    disc.bottom_radius = 1.6
    disc.height = 0.02
    disc.radial_segments = 32
    veil.mesh = disc
    veil.rotation.x = PI * 0.5
    var veil_mat := StandardMaterial3D.new()
    veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    veil_mat.albedo_color = Color(1.0, 0.75, 0.45, 0.35)
    veil.material_override = veil_mat
    _gate_ring.add_child(veil)
    _light(base + Vector3.UP * 3.0, Color("#FFB45E"), 1.8, 9.0)
    VFX.fireflies(self, base + Vector3.UP * 2.6, Vector3(1.6, 1.6, 0.6)).amount = 18
    var board := Node3D.new()
    board.name = "DawnGateBoard"
    board.position = base + Vector3(0, 0.2, 0)
    add_child(board)
    _label(board, "Cổng Bình Minh · về Thánh Điện", 4.2, 26).visibility_range_end = 28.0
    if not capture:
        npcs.append({"node": board, "prompt": "Bước qua Cổng Bình Minh về Thánh Điện", "action": Callable(host, "_take_star_gate").bind("highland_to_temple")})


# --- 2. Trại Người Giữ Lửa ---------------------------------------------------------------------
func _build_keeper_camp(host: Node3D, capture: bool) -> void:
    var camp: Vector2 = HL.CAMP
    # Lệch mái lều về phía tây để chừa lối tới bích họa.
    if _highland_art("KeeperTent", "keeper_tent", _grounded(camp + Vector2(-6.2, -3.4)), 0.65) == null:
        _asset("KeeperTent", "res://assets/kaykit/hexagon_extra/building_tent_red.gltf", _grounded(camp + Vector2(-5, -4)) + Vector3.DOWN * 0.1, 3.0, 0.4)
    _collider("KeeperTentBody", _cylinder(2.4, 3.0), _grounded(camp + Vector2(-5, -4)) + Vector3.UP * 1.5)
    # Ngọn Lửa Cuối
    var hearth: Vector3 = _grounded(camp + Vector2(1.5, 1.0))
    # Tâm chậu lệch khỏi tâm GLB vì có củi dự trữ bên hông.
    var pit := _highland_art("LastFlame", "last_flame", hearth + Vector3(-0.22, 0, -0.03))
    if pit == null:
        var bowl := MeshInstance3D.new()
        var cup := CylinderMesh.new()
        cup.top_radius = 1.1
        cup.bottom_radius = 0.55
        cup.height = 0.9
        cup.radial_segments = 8
        bowl.mesh = cup
        bowl.material_override = _flat_material(Color("#8C6A3E"))
        bowl.position = hearth + Vector3.UP * 1.15
        add_child(bowl)
        var stand := MeshInstance3D.new()
        var leg := CylinderMesh.new()
        leg.top_radius = 0.25
        leg.bottom_radius = 0.5
        leg.height = 0.8
        leg.radial_segments = 6
        stand.mesh = leg
        stand.material_override = _flat_material(Color("#3E3A3A"))
        stand.position = hearth + Vector3.UP * 0.4
        add_child(stand)
    _collider("LastFlameBody", _cylinder(1.0, 1.7), hearth + Vector3.UP * 0.85)
    _fire(hearth + Vector3.UP * (0.8 if pit != null else 1.5), 0.7)
    _light(hearth + Vector3.UP * 2.2, Color("#FFD27A"), 1.6, 12.0)
    VFX.fireflies(self, hearth + Vector3.UP * 2.5, Vector3(1.0, 1.4, 1.0)).amount = 14
    for i in 3:
        var at: Vector2 = camp + Vector2.from_angle(TAU * float(i) / 3.0 + 0.6) * 6.5
        _asset("CampTorch_%d" % i, DUNGEON + "torch_lit.gltf", _grounded(at), 1.6)
        _light(_grounded(at) + Vector3.UP * 2.0, EMBER, 0.6, 5.0)
    _asset("CampBarrels", DUNGEON + "barrel_small_stack.gltf", _grounded(camp + Vector2(-8, 1)), 1.3, 0.8)
    _asset("CampCrates", DUNGEON + "crates_stacked.gltf", _grounded(camp + Vector2(-9, -1)), 1.2, 0.2)
    if _highland_art("KeeperShelter", "keeper_shelter", _grounded(camp + Vector2(4, -7)), -0.25) == null:
        _asset("CampBanner", DUNGEON + "banner_patternA_red.gltf", _grounded(camp + Vector2(3, -6)), 1.6, 0.0)
    # Bích họa: phiến đá khắc ba biểu tượng theo thứ tự đánh thức.
    var mural_at: Vector3 = _grounded(_poi2("highland_mural"))
    var relief := _highland_art("DragonMural", "dragon_mural", mural_at + Vector3(0.3, 0, -0.8), -0.05)
    if relief == null:
        var slab := MeshInstance3D.new()
        var slab_mesh := BoxMesh.new()
        slab_mesh.size = Vector3(3.2, 2.2, 0.4)
        slab.mesh = slab_mesh
        slab.material_override = _flat_material(Color("#5B5352"))
        slab.position = mural_at + Vector3.UP * 1.1
        slab.rotation.y = -0.3
        add_child(slab)
        for i in RUNE_ORDER.size():
            var glyph := MeshInstance3D.new()
            var sym := SphereMesh.new()
            sym.radius = 0.24
            sym.height = 0.48
            sym.radial_segments = 6
            sym.rings = 3
            glyph.mesh = sym
            glyph.material_override = _flat_material(RUNE_COLORS[RUNE_ORDER[i]], 1.8)
            glyph.position = Vector3(-0.9 + 0.9 * i, 0.3, 0.22)
            slab.add_child(glyph)
    _collider("MuralBody", _box(Vector3(3.2, 2.2, 0.4)), mural_at + Vector3.UP * 1.1, -0.3)
    var mural := Node3D.new()
    mural.name = "HighlandMural"
    mural.position = mural_at + Vector3(0, 0.2, 0.8)
    add_child(mural)
    _label(mural, "Bích Họa Rồng Ngủ", 4.0 if relief != null else 2.9, 24).visibility_range_end = 22.0
    if not capture and host.has_method("_read_highland_mural"):
        npcs.append({"node": mural, "prompt": "Xem bích họa", "action": Callable(host, "_read_highland_mural")})


# --- 3. Rừng Đá --------------------------------------------------------------------------------
func _build_stone_forest() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7070
    var spire: Mesh = _scaled_mesh(ROCKS + "rock_big_b_dark_3.tscn", 1.0)
    var transforms: Array[Transform3D] = []
    for i in 60:
        if transforms.size() >= 22:
            break
        var at: Vector2 = HL.STONE_FOREST + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 22.0)
        if HL.path_distance(at) < 3.6 or not HL.walkable(at) or at.distance_to(_poi2("highland_rune_stone")) < 5.0:
            continue
        var tall: float = rng.randf_range(6.0, 14.0)
        var wide: float = tall * rng.randf_range(0.28, 0.42)
        transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, tall, wide)), _grounded(at) + Vector3.DOWN * 0.4))
        _collider("Spire_%d" % i, _cylinder(wide * 0.32, tall), _grounded(at) + Vector3.UP * tall * 0.5)
    _multimesh("StoneForest", spire, transforms, _flat_material(Color("#5A5250")), 220.0)


# --- 4. Nghĩa Địa Xương Rồng -------------------------------------------------------------------
func _build_dragon_bones() -> void:
    var center: Vector2 = HL.BONES
    var spine_dir := Vector2(0.94, 0.34).normalized()
    var length := 26.0
    var head2 := center + spine_dir * length * 0.55
    var head := _grounded(head2) + Vector3.UP
    var yaw := -spine_dir.angle()
    var spine := _grounded(center + spine_dir * 1.45) + Vector3.DOWN * 0.22
    var ribs := _highland_art("DragonSkeleton", "dragon_ribs", spine, yaw + 0.08, 220.0)
    var skull := _highland_art("DragonHead", "dragon_skull", _grounded(head2 + spine_dir * 1.7), yaw + PI * 0.5, 220.0)
    if ribs != null and skull != null:
        # Trải cột sống theo trục X dọc năm thân va chạm cũ.
        ribs.scale.x = 2.0
    else:
        if ribs != null:
            ribs.free()
        if skull != null:
            skull.free()
        _fallback_bones(center, spine_dir, length, head)
    _collider("DragonSkull", _box(Vector3(3.4, 2.2, 1.8)), head + Vector3(spine_dir.x, 0, spine_dir.y) * 1.7, -spine_dir.angle())
    for i in 5:
        var p2: Vector2 = center + spine_dir * (float(i) / 4.0 - 0.5) * length * 0.8
        _collider("DragonSpine_%d" % i, _cylinder(0.6, 4.0), _grounded(p2) + Vector3.UP * 2.0)


func _fallback_bones(center: Vector2, spine_dir: Vector2, length: float, head: Vector3) -> void:
    var side := Vector2(-spine_dir.y, spine_dir.x)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var prev := Vector3.INF
    for i in 18:
        var t: float = float(i) / 17.0
        var p2: Vector2 = center + spine_dir * (t - 0.5) * length + side * sin(t * PI * 1.3) * 2.5
        var p: Vector3 = _grounded(p2) + Vector3.UP * (2.6 * sin(t * PI) + 0.4)
        if prev.is_finite():
            _rail_box(st, prev, p, 0.55, 0.5)
        prev = p
        # Xương sườn: cung cong hai bên, gãy ngẫu nhiên.
        if i > 3 and i < 14 and i % 2 == 0:
            for s in [-1.0, 1.0]:
                if (i * 7 + int(s)) % 5 == 0:
                    continue
                var last: Vector3 = p
                for k in range(1, 7):
                    var a: float = float(k) / 6.0 * PI * 0.62
                    var reach: float = 3.6 * sin(t * PI) + 1.6
                    var q2: Vector2 = p2 + side * s * sin(a) * reach
                    var q := Vector3(q2.x, p.y - (1.0 - cos(a)) * (p.y - HL.height(q2) + 0.2), q2.y)
                    _rail_box(st, last, q, 0.26, 0.22)
                    last = q
    # Sọ rồng ở đầu cột sống.
    _rail_box(st, head, head + Vector3(spine_dir.x, 0.15, spine_dir.y) * 3.4, 1.5, 1.2)
    for s in [-1.0, 1.0]:
        var horn: Vector3 = head + Vector3(side.x, 0, side.y) * s * 0.5 + Vector3.UP * 0.5
        _rail_box(st, horn, horn + Vector3(-spine_dir.x * 2.0 + side.x * s * 0.6, 1.4, -spine_dir.y * 2.0 + side.y * s * 0.6), 0.28, 0.28)
    _rail_box(st, head + Vector3.DOWN * 0.6, head + Vector3(spine_dir.x, -0.1, spine_dir.y) * 3.0 + Vector3.DOWN * 0.5, 1.1, 0.35)
    st.generate_normals()
    var bones := MeshInstance3D.new()
    bones.name = "DragonSkeleton"
    bones.mesh = st.commit()
    bones.material_override = _flat_material(Color("#E6DCC6"))
    bones.visibility_range_end = 220.0
    add_child(bones)


# --- 5. Lò Rèn Người Lùn Cổ --------------------------------------------------------------------
func _build_forge() -> void:
    var forge: Vector2 = HL.FORGE
    var base: Vector3 = _grounded(forge)
    var smithy := _highland_art("DwarfForge", "dwarf_forge", base + Vector3(0, 0, -4.3))
    if smithy == null:
        _asset("DwarfForge", "res://assets/kaykit/hexagon_extra/building_blacksmith_red.gltf", base + Vector3(0, -0.15, -4.0), 3.4, PI)
    else:
        var footing := BoxMesh.new()
        footing.size = Vector3(7.5, 1.4, 6.1)
        _footing(smithy, footing, 1.15)
    _collider("DwarfForgeBody", _cylinder(3.0, 4.0), base + Vector3(0, 2.0, -4.0))
    var ruins: Array[Array] = [
        ["wall_broken.gltf", Vector2(-6, 2), 0.3], ["wall_cracked.gltf", Vector2(6, 1), -0.4],
        ["pillar.gltf", Vector2(-5, 6), 0.0], ["pillar.gltf", Vector2(5, 6), 0.0],
        ["rubble_large.gltf", Vector2(-3, 7), 0.8], ["rubble_half.gltf", Vector2(7, -3), 0.2],
        ["barrel_large.gltf", Vector2(4, -1), 0.0], ["sword_shield_broken.gltf", Vector2(-4, -1), 1.1],
    ]
    for piece: Array in ruins:
        var at2: Vector2 = forge + (piece[1] as Vector2)
        # Giữ hai bức tường theo va chạm, hạ phần đổ nát sát camera để thấy Durgan và rune.
        if smithy != null and not str(piece[0]).begins_with("wall_"):
            continue
        var ruin := _asset("Forge_" + str(piece[0]).get_basename(), DUNGEON + str(piece[0]), _grounded(at2) + Vector3.DOWN * 0.05, 1.5, float(piece[2]))
        if smithy != null and ruin != null:
            ruin.scale.y = 0.45
    for wall: Array in [[Vector2(-6, 2), 0.3], [Vector2(6, 1), -0.4]]:
        var at2w: Vector2 = forge + (wall[0] as Vector2)
        _collider("ForgeWall_%d" % int(at2w.x), _box(Vector3(6.0, 6.0, 1.5)), _grounded(at2w) + Vector3.UP * 3.0, float(wall[1]))
    # Lò dung nham: vũng lửa phát sáng trước lò.
    var pool := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 1.6
    disc.bottom_radius = 1.6
    disc.height = 0.1
    disc.radial_segments = 10
    pool.mesh = disc
    pool.material_override = _lava_material()
    pool.position = base + Vector3(0, 0.08, 1.0)
    add_child(pool)
    _fire(base + Vector3(0, 0.1, 1.0), 0.45)
    _light(base + Vector3(0, 1.4, 1.0), EMBER, 1.6, 10.0)
    if smithy == null:
        _asset("ForgeAnvilBox", DUNGEON + "box_large.gltf", _grounded(forge + Vector2(2.6, 2.6)), 1.2, 0.3)


func _lava_material() -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 p = wp.xz * 0.8 + vec2(TIME * 0.12, -TIME * 0.07);
    float n = noise(p) * 0.6 + noise(p * 2.7) * 0.4;
    vec3 crust = vec3(0.16, 0.06, 0.04);
    vec3 hot = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.85, 0.35), smoothstep(0.6, 0.9, n));
    ALBEDO = mix(crust, hot * 1.6, smoothstep(0.35, 0.55, n));
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    return mat


# --- 6. Ba Đá Rune -----------------------------------------------------------------------------
func _build_runes(host: Node3D, capture: bool) -> void:
    for id: String in RUNE_ORDER:
        var base: Vector3 = _grounded(_poi2("highland_rune_" + id)) + Vector3.DOWN * 0.1
        # Vòng đá hở phía trước làm tâm trụ lệch +0,4 m theo Z cục bộ. Canh trụ dưới viên ngọc.
        var yaw := 0.35
        var at := base + Vector3.FORWARD.rotated(Vector3.UP, yaw) * 0.4
        var rune := _highland_art("Rune_" + id, "rune_" + id, at, yaw)
        if rune == null:
            var stone := MeshInstance3D.new()
            stone.name = "Rune_" + id
            var prism := CylinderMesh.new()
            prism.top_radius = 0.35
            prism.bottom_radius = 0.75
            prism.height = 3.4
            prism.radial_segments = 4
            prism.rings = 1
            stone.mesh = prism
            stone.material_override = _flat_material(Color("#4E4848"))
            stone.position = base + Vector3.UP * 1.7
            stone.rotation.y = PI * 0.25
            add_child(stone)
            # Vòng đá thấp quanh chân rune.
            for i in 6:
                var a: float = TAU * float(i) / 6.0
                var pebble := MeshInstance3D.new()
                var box := BoxMesh.new()
                box.size = Vector3(0.7, 0.5, 0.5)
                pebble.mesh = box
                pebble.material_override = _flat_material(Color("#625A56"))
                pebble.position = base + Vector3(cos(a), 0.2, sin(a)) * 2.2
                pebble.rotation.y = -a
                add_child(pebble)
        elif id != "fire":
            var footing := CylinderMesh.new()
            footing.top_radius = 2.2
            footing.bottom_radius = 2.4
            footing.height = 1.6
            footing.radial_segments = 10
            footing.rings = 1
            _footing(rune, footing, 1.18)
        _collider("RuneBody_" + id, _cylinder(0.7, 3.4), base + Vector3.UP * 1.7)
        var glyph := MeshInstance3D.new()
        var gem := SphereMesh.new()
        gem.radius = 0.32
        gem.height = 0.8
        gem.radial_segments = 6
        gem.rings = 3
        glyph.mesh = gem
        glyph.position = base + Vector3.UP * 3.9
        glyph.material_override = _flat_material(Color("#5E6070"))
        add_child(glyph)
        var light := _light(glyph.position, RUNE_COLORS[id], 0.0, 9.0)
        _rune_parts[id] = [glyph, light]
        var node := Node3D.new()
        node.name = "RuneTouch_" + id
        node.position = base + Vector3(0, 0.2, 1.6)
        add_child(node)
        _label(node, str(RUNE_NAMES[id]), 4.6, 26).visibility_range_end = 24.0
        if not capture and host.has_method("_touch_highland_rune"):
            npcs.append({"node": node, "prompt": "Chạm " + str(RUNE_NAMES[id]), "action": Callable(host, "_touch_highland_rune").bind(id)})


## Bật/tắt một rune (từ host hoặc khôi phục save). Trả về true nếu vừa đổi trạng thái.
func set_rune_lit(id: String, lit: bool, quiet: bool = false) -> bool:
    if not runes_lit.has(id) or bool(runes_lit[id]) == lit:
        return false
    runes_lit[id] = lit
    var parts: Array = _rune_parts.get(id, [])
    if parts.size() == 2:
        var color: Color = RUNE_COLORS[id]
        (parts[0] as MeshInstance3D).material_override = _flat_material(color if lit else Color("#5E6070"), 3.0 if lit else 0.0)
        (parts[1] as OmniLight3D).light_energy = 2.2 if lit else 0.0
        if lit and not quiet and is_inside_tree():
            VFX.fireflies(self, (parts[0] as Node3D).position, Vector3(1.0, 1.4, 1.0)).amount = 20
    set_caldera_seal(all_runes_lit())
    if not quiet:
        runes_changed.emit()
    return true


func lit_rune_count() -> int:
    var count: int = 0
    for id: String in RUNE_ORDER:
        if bool(runes_lit[id]):
            count += 1
    return count


func all_runes_lit() -> bool:
    return lit_rune_count() == RUNE_ORDER.size()


## Rune kế tiếp cần chạm theo thứ tự ("" nếu đã đủ).
func next_rune() -> String:
    for id: String in RUNE_ORDER:
        if not bool(runes_lit[id]):
            return id
    return ""


# --- 7. Miệng Núi Lửa + rồng ngủ + phong ấn ---------------------------------------------------
func _build_caldera() -> void:
    var center: Vector3 = _grounded(HL.CALDERA)
    # Vũng dung nham quanh mép lòng chảo (trang trí, không chắn lối khe vào).
    var lava := _lava_material()
    var gap_angle: float = HL.CALDERA_GAP.angle()
    for i in 7:
        var a: float = gap_angle + PI * 0.35 + float(i) * (TAU - PI * 0.7) / 6.0
        var at2: Vector2 = HL.CALDERA + Vector2.from_angle(a) * (HL.ARENA_RADIUS + 2.2)
        var pool := MeshInstance3D.new()
        var disc := CylinderMesh.new()
        disc.top_radius = 1.4 + 0.5 * float(i % 3)
        disc.bottom_radius = disc.top_radius
        disc.height = 0.1
        disc.radial_segments = 9
        pool.mesh = disc
        pool.material_override = lava
        pool.position = _grounded(at2) + Vector3.UP * 0.06
        pool.scale = Vector3(1.6, 1.0, 1.0)
        pool.rotation.y = -a
        add_child(pool)
        if i % 2 == 0:
            _light(pool.position + Vector3.UP * 1.0, EMBER, 1.0, 7.0)
    VFX.fireflies(self, center + Vector3.UP * 4.0, Vector3(10.0, 3.0, 10.0)).amount = 40
    _build_sleeping_dragon(center)
    # Phong ấn: vòm lửa đỏ cam + vòng tường vô hình.
    _seal = MeshInstance3D.new()
    _seal.name = "CalderaSeal"
    var dome := SphereMesh.new()
    dome.radius = CALDERA_SEAL_RADIUS
    dome.height = CALDERA_SEAL_RADIUS * 0.85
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
    float bands = smoothstep(0.92, 1.0, sin(UV.y * 40.0 - TIME * 1.0) * 0.5 + 0.5);
    float runes = smoothstep(0.96, 1.0, sin(UV.x * 120.0) * sin(UV.y * 18.0 + TIME * 0.6));
    ALBEDO = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.8, 0.4), bands);
    ALPHA = clamp(rim * 0.6 + bands * 0.12 + runes * 0.3 + 0.03, 0.0, 1.0);
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    _seal.material_override = mat
    _seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _seal.position = center + Vector3.DOWN * 0.2
    add_child(_seal)
    _seal_body = StaticBody3D.new()
    _seal_body.name = "CalderaSealBody"
    _seal_body.position = _seal.position
    add_child(_seal_body)
    var sides: int = 28
    for i in sides:
        var a: float = TAU * (float(i) + 0.5) / float(sides)
        var col := CollisionShape3D.new()
        col.shape = _box(Vector3(TAU * CALDERA_SEAL_RADIUS / float(sides) + 0.4, 20.0, 0.6))
        col.position = Vector3(cos(a), 0.0, sin(a)) * CALDERA_SEAL_RADIUS + Vector3.UP * 1.0
        col.rotation.y = -a + PI * 0.5
        _seal_body.add_child(col)


func _build_sleeping_dragon(center: Vector3) -> void:
    if not ResourceLoader.exists(DRAGON):
        return
    var packed := load(DRAGON) as PackedScene
    if packed == null:
        return
    _sleeping_dragon = Node3D.new()
    _sleeping_dragon.name = "SleepingDragon"
    _sleeping_dragon.position = center + Vector3(0, 0.05, -1.5)
    _sleeping_dragon.rotation.y = Vector2.DOWN.angle_to(HL.CALDERA_GAP) * -1.0
    add_child(_sleeping_dragon)
    var model := packed.instantiate() as Node3D
    _sleeping_dragon.add_child(model)
    model.scale = Vector3.ONE * 1.5
    for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
        (mesh as MeshInstance3D).visibility_range_end = 200.0
    var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if player != null:
        # Tư thế nằm cuộn: khung cuối của hoạt ảnh gục xuống, dừng lại.
        var anim: String = "DragonArmature|Dragon_Death"
        if player.has_animation(anim):
            player.play(anim)
            player.seek(player.get_animation(anim).length * 0.98, true)
            player.pause()
    _dragon_breath = _light(_sleeping_dragon.position + Vector3.UP * 1.2, EMBER, 0.6, 8.0)


func set_caldera_seal(open: bool) -> void:
    set_sanctum_seal(open)


## Rồng ngủ chỉ hiện khi chưa bị đánh thức (host ẩn đi khi boss xuất hiện).
func set_dragon_sleeping(sleeping: bool) -> void:
    if _sleeping_dragon != null:
        _sleeping_dragon.visible = sleeping
    if _dragon_breath != null:
        _dragon_breath.visible = sleeping


## Người chơi kẹt trong vòm phong ấn khi tải game: điểm ngay ngoài khe vào chảo.
func seal_exit_for(at: Vector3) -> Vector3:
    if _seal_body == null or _seal_body.process_mode == Node.PROCESS_MODE_DISABLED:
        return Vector3.INF
    var center := Vector2(_seal.position.x, _seal.position.z)
    if Vector2(at.x, at.z).distance_to(center) > CALDERA_SEAL_RADIUS + 0.5:
        return Vector3.INF
    var out: Vector2 = HL.CALDERA + HL.CALDERA_GAP.normalized() * (CALDERA_SEAL_RADIUS + 6.0)
    return _grounded(out) + Vector3.UP * 0.4


# --- 8. Cây, đá, cỏ ----------------------------------------------------------------------------
func _build_scatter() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7171
    var trunk_body := StaticBody3D.new()
    trunk_body.name = "HighlandTrunks"
    add_child(trunk_body)
    var keep_clear: Array[Vector2] = [HL.GATE, HL.CAMP, HL.FORGE, HL.BONES, HL.CALDERA]
    var clear_radius: Array[float] = [8.0, 11.0, 10.0, 15.0, HL.CALDERA_RIM + 6.0]
    # [tên, đường dẫn, số lượng, cao m, màu, bán kính va chạm]
    var kinds: Array[Array] = [
        ["Pines", TREES + "pine_3.tscn", 70, 7.5, Color("#3C5A3A"), 0.45],
        ["PinesTall", TREES + "pine_5.tscn", 24, 8.5, Color("#344F36"), 0.5],
        ["DeadTrees", NATURE + "DeadTree_2.gltf", 26, 5.0, Color("#5C4B3E"), 0.35],
        ["Boulders", ROCKS + "rock_big_b_gray_2.tscn", 34, 2.6, Color("#615A57"), 1.0],
        ["Stones", ROCKS + "rock_medium_3.tscn", 60, 0.9, Color("#6A625C"), 0.0],
        ["Heather", TREES + "grass_purple_group.tscn", 140, 0.7, Color("#8A5C86"), 0.0],
        ["DryGrass", TREES + "grass_yellow_group_2.tscn", 180, 0.8, Color("#B39A52"), 0.0],
    ]
    for kind: Array in kinds:
        var mesh: Mesh = _scaled_mesh(str(kind[1]), float(kind[3]))
        if mesh == null:
            continue
        var transforms: Array[Transform3D] = []
        for j in int(kind[2]) * 4:
            if transforms.size() >= int(kind[2]):
                break
            var at := Vector2(rng.randf_range(_bounds.position.x + 4, _bounds.end.x - 4), rng.randf_range(_bounds.position.y + 4, _bounds.end.y - 4))
            if not HL.walkable(at) or HL.path_distance(at) < (5.0 if float(kind[5]) > 0.0 else 1.6):
                continue
            var blocked: bool = false
            for k in keep_clear.size():
                if at.distance_to(keep_clear[k]) < clear_radius[k] * (1.0 if float(kind[5]) > 0.0 else 0.6):
                    blocked = true
                    break
            if blocked or (float(kind[5]) > 0.0 and at.distance_to(HL.STONE_FOREST) < 20.0 and str(kind[0]).begins_with("Pine")):
                continue
            var variation: float = rng.randf_range(0.75, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * variation), _grounded(at) + Vector3.DOWN * 0.1))
            if float(kind[5]) > 0.0:
                var col := CollisionShape3D.new()
                col.shape = _cylinder(float(kind[5]) * variation, 2.4)
                col.position = _grounded(at) + Vector3.UP * 1.2
                trunk_body.add_child(col)
        _multimesh(str(kind[0]), mesh, transforms, _flat_material(kind[4]), 150.0 if float(kind[5]) > 0.0 else 70.0)


# --- 9. Điểm lưu, rương, NPC -------------------------------------------------------------------
func _build_shrines(host: Node3D, capture: bool) -> void:
    for poi: Dictionary in _world.pois_of_type(HL.ID, "shrine"):
        var id: String = str(poi.id)
        var at: Vector3 = _grounded(_poi2(id))
        _shrines[id] = at
        var node := Node3D.new()
        node.name = id
        node.position = at
        add_child(node)
        var stone := MeshInstance3D.new()
        var pillar := CylinderMesh.new()
        pillar.top_radius = 0.3
        pillar.bottom_radius = 0.55
        pillar.height = 1.6
        pillar.radial_segments = 6
        stone.mesh = pillar
        stone.material_override = _flat_material(Color("#5B5352"))
        stone.position.y = 0.8
        node.add_child(stone)
        var gem := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.26
        sphere.height = 0.65
        sphere.radial_segments = 6
        sphere.rings = 2
        gem.mesh = sphere
        gem.position.y = 1.9
        gem.material_override = _flat_material(Color("#FFC07A"), 2.4)
        node.add_child(gem)
        _label(node, str(poi.name), 2.7, 26).visibility_range_end = 26.0
        _collider(id + "Body", _cylinder(0.6, 1.6), at + Vector3.UP * 0.8)
        if not capture:
            npcs.append({"node": node, "prompt": "Lưu và hồi máu", "action": Callable(host, "_use_highland_shrine").bind(id)})


func shrine_respawn(id: String) -> Vector3:
    var at: Vector3 = _shrines.get(id, _grounded(_poi2("highland_dock")))
    return at + Vector3(1.2, 0.6, 1.2)


func _build_chests(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "highland_chest_%02d" % i
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(_poi2(id))
        add_child(chest)
        chest.build(Color("#C9A46A"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture and host.has_method("_claim_highland_chest"):
            npcs.append({"node": chest, "prompt": "Mở rương cao nguyên", "action": Callable(host, "_claim_highland_chest").bind(id)})


func _build_npcs(host: Node3D, capture: bool) -> void:
    var specs: Array[Array] = [
        ["highland_keeper", "Người giữ lửa cuối cùng", "Ngọn lửa này là mảnh cuối của Hải Đăng. Ta đã giữ nó ba trăm năm.",
            "res://assets/kaykit/adventurers/characters/Barbarian.glb", "res://assets/kaykit/adventurers_extra/barbarian_texture_alt_B.png", 1.0],
        ["highland_smith", "Thợ rèn người lùn", "Lò này từng rèn vảy rồng thành giáp. Giờ chỉ còn tro và ta.",
            "res://assets/kaykit/adventurers_extra/Barbarian_Large.glb", "res://assets/kaykit/adventurers_extra/barbarian_texture_alt_A.png", 0.78],
    ]
    for spec: Array in specs:
        var id: String = spec[0]
        var npc_name: String = str(_world.poi(id).get("name", id))
        var message: String = spec[2]
        var npc: Resident = Resident.new()
        npc.name = id
        npc.position = _grounded(_poi2(id))
        npc.activity = "Idle_B"
        npc.before_boss = [message]
        npc.after_boss = [message]
        add_child(npc)
        npc.configure(str(spec[3]), str(spec[4]) if ResourceLoader.exists(str(spec[4])) else "", "")
        npc.scale = Vector3.ONE * float(spec[5])
        npc.setup_speech()
        _label(npc, "%s\n%s" % [npc_name, spec[1]], 2.75 / float(spec[5]), 24).visibility_range_end = 25.0
        npc.speech_offset = 3.55
        var marker: Label3D = _label(npc, "!", 4.28 / float(spec[5]), 44)
        marker.modulate = CozyTheme.AMBER
        marker.hide()
        if not capture:
            npcs.append({"node": npc, "home_yaw": 0.0, "prompt": "Nói với " + npc_name, "npc_name": npc_name,
                "quest_marker": marker, "action": Callable(host, "_talk_highland_npc").bind(id, message)})


func _build_edge_walls() -> void:
    var b: Rect2 = _bounds
    var y: float = HL.BASE + 10.0
    _collider("HighlandEdgeWest", _box(Vector3(1.5, 60, b.size.y)), Vector3(b.position.x + 0.8, y, b.get_center().y))
    _collider("HighlandEdgeEast", _box(Vector3(1.5, 60, b.size.y)), Vector3(b.end.x - 0.8, y, b.get_center().y))
    _collider("HighlandEdgeNorth", _box(Vector3(b.size.x, 60, 1.5)), Vector3(b.get_center().x, y, b.position.y + 0.8))
    _collider("HighlandEdgeSouth", _box(Vector3(b.size.x, 60, 1.5)), Vector3(b.get_center().x, y, b.end.y - 0.8))


## Ghi đè các API R6 không dùng ở R7.
func both_altars_lit() -> bool:
    return false


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
# (StoryCastScript kế thừa từ r6_temple_builder.gd; hàm dưới ghi đè bản của R6.)
## Lyra cạnh Người Giữ Lửa Brann (Chương 9 · trại người giữ lửa).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, HL.ID, "Người Giữ Lửa Brann",
        func(p: Vector2) -> float: return HL.height(p),
        func(p: Vector2) -> bool: return HL.walkable(p))
