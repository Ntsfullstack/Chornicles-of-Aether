extends SceneTree
## Xưởng model riêng của game: dựng mesh low-poly bằng code (lathe/torus/gem/extrude) rồi xuất .glb
## vào res://assets/custom/items/. Chạy:
##   godot --headless --path . --script res://tools/model_forge.gd -- [id ...]   (bỏ trống = tất cả)
## sau đó `godot --headless --path . --import` và bake icon bằng tools/bake_item_icons.gd.

const OUT := "res://assets/custom/items/"

const GOLD := Color("#E0B04A")
const SILVER := Color("#C9D3DC")
const BRONZE := Color("#7A5A3A")
const LEAF := Color("#4FA040")
const LEAF_DARK := Color("#2F6B2E")
const WOOD := Color("#8A5A32")
const SEA := Color("#4FC3E0")
const PEARL := Color("#EAF4FA")
const MIRE := Color("#3A3328")
const MIRE_GLOW := Color("#9A5CE0")
const AMBER := Color("#E08A2A")
const NAVY := Color("#2B3A6B")
const STAR := Color("#FFE9A8")
const RUNE := Color("#7FE3FF")
const CORAL := Color("#E8574A")
const CORAL_DARK := Color("#A8323A")
const DEEP := Color("#1F4F5C")
const SUN_GOLD := Color("#FFC94D")
const MOON_SILVER := Color("#B9CFF5")
const ECLIPSE := Color("#3A2A5C")
const DRAGON_RED := Color("#A8342A")
const DRAGON_DARK := Color("#5A1C18")
const OBSIDIAN := Color("#2C2428")
const EMBER := Color("#FF8A3D")

var _parts: Array[Dictionary] = []


func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var wanted: PackedStringArray = OS.get_cmdline_user_args()
    var designs: Dictionary = {
        "grove_ring": _grove_ring, "tide_ring": _tide_ring, "mire_ring": _mire_ring,
        "grove_amulet": _grove_amulet, "tide_amulet": _tide_amulet, "mire_amulet": _mire_amulet,
        "grove_charm": _grove_charm, "tide_charm": _tide_charm, "mire_charm": _mire_charm,
        "grove_armor": _grove_armor, "tide_armor": _tide_armor, "mire_armor": _mire_armor,
        "star_ring": _star_ring, "star_amulet": _star_amulet, "star_charm": _star_charm, "star_armor": _star_armor,
        "coral_ring": _coral_ring, "coral_amulet": _coral_amulet, "coral_charm": _coral_charm, "coral_armor": _coral_armor,
        "eclipse_ring": _eclipse_ring, "eclipse_amulet": _eclipse_amulet, "eclipse_charm": _eclipse_charm, "eclipse_armor": _eclipse_armor,
        "dragonscale_ring": _dragonscale_ring, "dragonscale_amulet": _dragonscale_amulet, "dragonscale_charm": _dragonscale_charm, "dragonscale_armor": _dragonscale_armor,
        "frag_blade": _frag_blade, "frag_plate": _frag_plate, "frag_jewel": _frag_jewel, "frag_rune": _frag_rune,
    }
    var made := 0
    for id: String in designs:
        if not wanted.is_empty() and id not in wanted:
            continue
        _parts.clear()
        (designs[id] as Callable).call()
        if _export(id) == OK:
            made += 1
    print("[model_forge] %d model -> %s" % [made, OUT])
    quit(0)


# ---------------------------------------------------------------- xuất file
func _export(id: String) -> Error:
    var root := Node3D.new()
    root.name = id
    for i in _parts.size():
        var part: Dictionary = _parts[i]
        var mi := MeshInstance3D.new()
        mi.name = "%s_%d" % [part.get("name", "part"), i]
        mi.mesh = part["mesh"]
        mi.transform = part["xf"]
        var mat := StandardMaterial3D.new()
        mat.albedo_color = part["color"]
        mat.metallic = float(part.get("metal", 0.0))
        mat.roughness = float(part.get("rough", 0.7))
        if float(part.get("glow", 0.0)) > 0.0:
            mat.emission_enabled = true
            mat.emission = part["color"]
            mat.emission_energy_multiplier = float(part["glow"])
        mi.material_override = null
        (mi.mesh as ArrayMesh).surface_set_material(0, mat)
        root.add_child(mi)
        mi.owner = root
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var err := doc.append_from_scene(root, state)
    if err == OK:
        err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(OUT + id + ".glb"))
    if err != OK:
        push_error("model_forge %s: %s" % [id, error_string(err)])
    root.free()
    return err


func _add(mesh: ArrayMesh, color: Color, xf: Transform3D = Transform3D.IDENTITY, opts: Dictionary = {}) -> void:
    var part: Dictionary = {"mesh": mesh, "color": color, "xf": xf}
    part.merge(opts)
    _parts.append(part)


## Kim loại kiểu stylized: metallic thấp để không đen khi thiếu phản chiếu môi trường (icon, cảnh tối).
func _metal(mesh: ArrayMesh, color: Color, xf: Transform3D = Transform3D.IDENTITY) -> void:
    _add(mesh, color, xf, {"metal": 0.3, "rough": 0.38, "name": "metal"})


func _gemp(mesh: ArrayMesh, color: Color, xf: Transform3D = Transform3D.IDENTITY, glow: float = 0.35) -> void:
    _add(mesh, color, xf, {"metal": 0.1, "rough": 0.12, "glow": glow, "name": "gem"})


# ---------------------------------------------------------------- hình khối cơ bản (pháp tuyến phẳng, low-poly)
## Pháp tuyến phẳng, luôn hướng ra xa điểm tham chiếu `ref` (tâm khối) để không có mặt bị tối.
static func _flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ref: Variant = null) -> void:
    var n := (b - a).cross(c - a).normalized()
    if ref is Vector3 and n.dot((a + b + c) / 3.0 - (ref as Vector3)) < 0.0:
        n = -n
        var t := b
        b = c
        c = t
    # Godot coi mặt chiều kim đồng hồ là mặt trước: phát đỉnh a, c, b để mặt ngoài là mặt trước.
    for p: Vector3 in [a, c, b]:
        st.set_normal(n)
        st.add_vertex(p)


## Tiện xoay: profile (bán kính, cao) quanh trục Y. scale_z ép dẹt thân (giáp).
static func lathe(profile: Array, segments: int, scale_z: float = 1.0, arc: float = TAU) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var closed: bool = is_equal_approx(arc, TAU)
    var y_min: float = INF
    var y_max: float = -INF
    for q: Vector2 in profile:
        y_min = minf(y_min, q.y)
        y_max = maxf(y_max, q.y)
    var axis := Vector3(0, (y_min + y_max) * 0.5, 0)
    var steps: int = segments if closed else segments
    for s in steps:
        var a0: float = arc * float(s) / float(segments) - (0.0 if closed else arc * 0.5)
        var a1: float = arc * float(s + 1) / float(segments) - (0.0 if closed else arc * 0.5)
        for i in profile.size() - 1:
            var p0: Vector2 = profile[i]
            var p1: Vector2 = profile[i + 1]
            var v00 := Vector3(sin(a0) * p0.x, p0.y, cos(a0) * p0.x * scale_z)
            var v01 := Vector3(sin(a1) * p0.x, p0.y, cos(a1) * p0.x * scale_z)
            var v10 := Vector3(sin(a0) * p1.x, p1.y, cos(a0) * p1.x * scale_z)
            var v11 := Vector3(sin(a1) * p1.x, p1.y, cos(a1) * p1.x * scale_z)
            if p0.x > 0.0001:
                _flat_tri(st, v00, v01, v10, axis)
            if p1.x > 0.0001:
                _flat_tri(st, v01, v11, v10, axis)
    return st.commit()


## Vòng xuyến nằm trong mặt XY (đứng như nhẫn nhìn từ trước).
static func torus(radius: float, thick: float, seg: int = 20, side: int = 6, arc: float = TAU) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in seg:
        for j in side:
            var pts: Array[Vector3] = []
            for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
                var u: float = arc * float(k.x) / float(seg)
                var v: float = TAU * float(k.y) / float(side)
                var r: float = radius + cos(v) * thick
                pts.append(Vector3(cos(u) * r, sin(u) * r, sin(v) * thick))
            var um: float = arc * (float(i) + 0.5) / float(seg)
            var tube := Vector3(cos(um) * radius, sin(um) * radius, 0)
            _flat_tri(st, pts[0], pts[2], pts[1], tube)
            _flat_tri(st, pts[1], pts[2], pts[3], tube)
    return st.commit()


## Đá quý cắt giác: mặt bàn + vương miện + đáy nhọn.
static func gem(radius: float, height: float, facets: int = 8) -> ArrayMesh:
    return lathe([Vector2(0, height * 0.42), Vector2(radius * 0.62, height * 0.42), Vector2(radius, height * 0.16),
        Vector2(radius, height * 0.05), Vector2(0, -height * 0.58)], facets)


static func sphere(radius: float, seg: int = 10, rings: int = 6) -> ArrayMesh:
    var profile: Array = []
    for i in rings + 1:
        var a: float = PI * float(i) / float(rings)
        profile.append(Vector2(sin(a) * radius, cos(a) * radius))
    return lathe(profile, seg)


static func cone(radius: float, height: float, seg: int = 6) -> ArrayMesh:
    return lathe([Vector2(0, 0), Vector2(radius, 0), Vector2(0, height)], seg)


static func box(size: Vector3) -> ArrayMesh:
    var m := BoxMesh.new()
    m.size = size
    var st := SurfaceTool.new()
    st.create_from(m, 0)
    return st.commit()


## Ép khối đa giác (mặt XY) dày theo Z, vát mép trước một chút cho có khối.
static func extrude(poly: PackedVector2Array, depth: float, bevel: float = 0.0) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
    var front: PackedVector2Array = poly
    if bevel > 0.0:
        var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(poly, -bevel)
        if not grown.is_empty() and grown[0].size() == poly.size():
            front = grown[0]
    var center2 := Vector2.ZERO
    for q: Vector2 in poly:
        center2 += q
    center2 /= float(poly.size())
    var ref := Vector3(center2.x, center2.y, 0.0)
    var zf: float = depth * 0.5
    var zb: float = -depth * 0.5
    var ftris: PackedInt32Array = Geometry2D.triangulate_polygon(front)
    for i in range(0, ftris.size(), 3):
        _flat_tri(st, Vector3(front[ftris[i]].x, front[ftris[i]].y, zf + bevel),
            Vector3(front[ftris[i + 1]].x, front[ftris[i + 1]].y, zf + bevel),
            Vector3(front[ftris[i + 2]].x, front[ftris[i + 2]].y, zf + bevel), ref)
    for i in range(0, tris.size(), 3):
        _flat_tri(st, Vector3(poly[tris[i]].x, poly[tris[i]].y, zb), Vector3(poly[tris[i + 2]].x, poly[tris[i + 2]].y, zb),
            Vector3(poly[tris[i + 1]].x, poly[tris[i + 1]].y, zb), ref)
    var n: int = poly.size()
    for i in n:
        var a: Vector2 = poly[i]
        var b: Vector2 = poly[(i + 1) % n]
        _flat_tri(st, Vector3(a.x, a.y, zb), Vector3(b.x, b.y, zb), Vector3(a.x, a.y, zf), ref)
        _flat_tri(st, Vector3(b.x, b.y, zb), Vector3(b.x, b.y, zf), Vector3(a.x, a.y, zf), ref)
        if front != poly:
            var fa: Vector2 = front[i]
            var fb: Vector2 = front[(i + 1) % n]
            _flat_tri(st, Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(fa.x, fa.y, zf + bevel), ref)
            _flat_tri(st, Vector3(b.x, b.y, zf), Vector3(fb.x, fb.y, zf + bevel), Vector3(fa.x, fa.y, zf + bevel), ref)
    # Thứ tự đỉnh của đa giác có thể ngược chiều: để Godot tự tính lại mặt nhìn được cả hai phía.
    return st.commit()


static func leaf_poly(length: float, width: float, points: int = 7) -> PackedVector2Array:
    var poly := PackedVector2Array()
    for i in points + 1:
        var t: float = float(i) / float(points)
        poly.append(Vector2(sin(t * PI) * width * 0.5 * (1.0 - t * 0.25), t * length))
    for i in range(points - 1, 0, -1):
        var t: float = float(i) / float(points)
        poly.append(Vector2(-sin(t * PI) * width * 0.5 * (1.0 - t * 0.25), t * length))
    return poly


static func fan_poly(radius: float, spread: float, ribs: int) -> PackedVector2Array:
    var poly := PackedVector2Array([Vector2(0, 0)])
    for i in ribs * 2 + 1:
        var a: float = -spread * 0.5 + spread * float(i) / float(ribs * 2)
        var r: float = radius * (1.0 if i % 2 == 0 else 0.9)
        poly.append(Vector2(sin(a) * r, cos(a) * r))
    return poly


static func xf(pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE) -> Transform3D:
    var basis := Basis.from_euler(rot_deg * (PI / 180.0)).scaled(scale_v)
    return Transform3D(basis, pos)


# ---------------------------------------------------------------- NHẪN
func _ring_band(color: Color, radius: float = 0.42, thick: float = 0.075) -> void:
    _metal(torus(radius, thick, 24, 6), color, xf(Vector3(0, 0, 0)))


func _grove_ring() -> void:
    _ring_band(GOLD)
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.17, 0.08), Vector2(0.15, 0.12)], 8), GOLD, xf(Vector3(0, 0.44, 0)))
    _gemp(gem(0.15, 0.2), Color("#3DDC6A"), xf(Vector3(0, 0.62, 0)))
    for side in [-1.0, 1.0]:
        _add(extrude(leaf_poly(0.32, 0.14), 0.03), LEAF, xf(Vector3(side * 0.12, 0.42, 0.02), Vector3(0, 0, side * -62.0)), {"rough": 0.55})


func _tide_ring() -> void:
    _ring_band(SILVER, 0.42, 0.065)
    # sóng xoắn quanh đai
    for i in 6:
        var a: float = deg_to_rad(40.0 + i * 20.0)
        _metal(box(Vector3(0.05, 0.12, 0.16)), SEA.lerp(SILVER, 0.4), xf(Vector3(cos(a) * 0.42, sin(a) * 0.42, 0), Vector3(0, 0, rad_to_deg(a) + 30.0)))
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.15, 0.07)], 8), SILVER, xf(Vector3(0, 0.45, 0)))
    _add(sphere(0.14, 12, 7), PEARL, xf(Vector3(0, 0.6, 0)), {"metal": 0.2, "rough": 0.18, "glow": 0.12})


func _mire_ring() -> void:
    _ring_band(BRONZE, 0.42, 0.095)
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.14, 0.1)], 6), BRONZE.darkened(0.2), xf(Vector3(0, 0.44, 0)))
    _gemp(gem(0.16, 0.24, 6), MIRE_GLOW, xf(Vector3(0, 0.64, 0)), 0.6)
    for i in 4:
        var a: float = TAU * i / 4.0 + PI / 4.0
        _metal(cone(0.035, 0.22, 4), BRONZE.darkened(0.3), xf(Vector3(cos(a) * 0.14, 0.52, sin(a) * 0.14), Vector3(rad_to_deg(sin(a)) * -0.4, 0, rad_to_deg(cos(a)) * 0.4)))


# ---------------------------------------------------------------- BÙA (dây + mặt)
func _chain(color: Color) -> void:
    _metal(torus(0.55, 0.02, 28, 4), color, xf(Vector3(0, 0.62, 0), Vector3(0, 0, 0), Vector3(0.75, 0.6, 1)))
    _metal(torus(0.06, 0.02, 10, 4), color, xf(Vector3(0, 0.27, 0), Vector3(0, 90, 0)))


func _grove_amulet() -> void:
    _chain(GOLD)
    _metal(extrude(leaf_poly(0.62, 0.44), 0.04), GOLD, xf(Vector3(0, 0.22, -0.01), Vector3(0, 0, 180)))
    _add(extrude(leaf_poly(0.56, 0.38), 0.07, 0.012), LEAF, xf(Vector3(0, 0.19, 0.02), Vector3(0, 0, 180)), {"rough": 0.5})
    _add(box(Vector3(0.025, 0.46, 0.02)), LEAF_DARK, xf(Vector3(0, -0.05, 0.065)))
    _gemp(gem(0.07, 0.1), Color("#9CF07A"), xf(Vector3(0, 0.12, 0.08), Vector3(90, 0, 0)), 0.6)


func _tide_amulet() -> void:
    _chain(SILVER)
    _metal(extrude(fan_poly(0.42, deg_to_rad(110.0), 5), 0.06, 0.012), SILVER, xf(Vector3(0, -0.22, 0)))
    for i in 5:
        var a: float = deg_to_rad(-44.0 + i * 22.0)
        _add(box(Vector3(0.03, 0.36, 0.03)), SEA, xf(Vector3(sin(a) * 0.18, -0.22 + cos(a) * 0.18, 0.05), Vector3(0, 0, -rad_to_deg(a))), {"rough": 0.3})
    _add(sphere(0.08, 10, 6), PEARL, xf(Vector3(0, -0.2, 0.07)), {"rough": 0.15, "glow": 0.15})


func _mire_amulet() -> void:
    _chain(BRONZE)
    _add(lathe([Vector2(0, -0.04), Vector2(0.26, -0.04), Vector2(0.3, 0.0), Vector2(0.26, 0.04), Vector2(0, 0.04)], 8), MIRE, xf(Vector3(0, -0.02, 0), Vector3(90, 0, 0)), {"rough": 0.8})
    for i in 6:
        var a: float = TAU * i / 6.0
        _metal(cone(0.04, 0.12, 4), BRONZE, xf(Vector3(cos(a) * 0.31, -0.02 + sin(a) * 0.31, 0), Vector3(0, 0, rad_to_deg(a) - 90.0)))
    _add(sphere(0.12, 10, 6), Color("#E8E0C8"), xf(Vector3(0, -0.02, 0.04), Vector3.ZERO, Vector3(1, 0.7, 0.6)), {"rough": 0.4})
    _gemp(sphere(0.06, 8, 5), MIRE_GLOW, xf(Vector3(0, -0.02, 0.1)), 1.4)


# ---------------------------------------------------------------- ẤN (charm)
func _grove_charm() -> void:
    # quả sồi vàng-lục có mũ gỗ và lá
    _add(lathe([Vector2(0, -0.34), Vector2(0.12, -0.3), Vector2(0.21, -0.16), Vector2(0.23, 0.0), Vector2(0.2, 0.06)], 10), Color("#B7C250"), xf(Vector3(0, 0, 0)), {"rough": 0.45})
    _add(lathe([Vector2(0.22, 0.02), Vector2(0.27, 0.08), Vector2(0.22, 0.17), Vector2(0.1, 0.22), Vector2(0, 0.23)], 10), WOOD, xf(Vector3(0, 0, 0)), {"rough": 0.85})
    _add(lathe([Vector2(0.03, 0.2), Vector2(0.03, 0.34), Vector2(0, 0.36)], 5), WOOD.darkened(0.2))
    _add(extrude(leaf_poly(0.34, 0.18), 0.03), LEAF, xf(Vector3(0.04, 0.26, 0), Vector3(0, 0, -55)), {"rough": 0.5})
    _metal(torus(0.05, 0.015, 10, 4), GOLD, xf(Vector3(0, 0.39, 0), Vector3(0, 90, 0)))


func _tide_charm() -> void:
    # giọt nước pha lê trong lồng bạc
    _gemp(lathe([Vector2(0, -0.32), Vector2(0.17, -0.22), Vector2(0.21, -0.08), Vector2(0.14, 0.08), Vector2(0.05, 0.22), Vector2(0, 0.3)], 10), SEA, xf(Vector3.ZERO), 0.7)
    for i in 3:
        _metal(torus(0.2, 0.016, 18, 4), SILVER, xf(Vector3(0, -0.08, 0), Vector3(0, 60.0 * i, 0), Vector3(1, 1.25, 1)))
    _metal(lathe([Vector2(0.0, 0.26), Vector2(0.07, 0.28), Vector2(0.05, 0.36), Vector2(0, 0.37)], 6), SILVER)
    _metal(torus(0.05, 0.015, 10, 4), SILVER, xf(Vector3(0, 0.41, 0), Vector3(0, 90, 0)))


func _mire_charm() -> void:
    # bình thuốc thủy tinh tối, ánh tím bên trong, nút bần, dây đồng
    _add(lathe([Vector2(0, -0.3), Vector2(0.2, -0.28), Vector2(0.25, -0.12), Vector2(0.22, 0.02), Vector2(0.08, 0.12), Vector2(0.07, 0.22)], 8), Color("#2E3A2E"), xf(Vector3.ZERO), {"metal": 0.1, "rough": 0.15})
    _gemp(sphere(0.15, 8, 5), MIRE_GLOW, xf(Vector3(0, -0.12, 0)), 1.6)
    _add(lathe([Vector2(0, 0.2), Vector2(0.085, 0.2), Vector2(0.09, 0.3), Vector2(0, 0.31)], 6), WOOD)
    _metal(torus(0.235, 0.02, 16, 4), BRONZE, xf(Vector3(0, -0.06, 0), Vector3(90, 0, 0)))
    _metal(torus(0.05, 0.015, 10, 4), BRONZE, xf(Vector3(0, 0.35, 0), Vector3(0, 90, 0)))


# ---------------------------------------------------------------- GIÁP (thân giáp + vai + huy hiệu)
const TORSO: Array = [Vector2(0.0, -0.55), Vector2(0.4, -0.55), Vector2(0.44, -0.3), Vector2(0.5, 0.05),
    Vector2(0.56, 0.3), Vector2(0.5, 0.45), Vector2(0.24, 0.55), Vector2(0.18, 0.62)]


func _torso(color: Color, opts: Dictionary) -> void:
    _add(lathe(TORSO, 10, 0.62), color, xf(Vector3.ZERO), opts)


func _pauldrons(color: Color, opts: Dictionary, spikes: Color = Color(0, 0, 0, 0)) -> void:
    for side in [-1.0, 1.0]:
        _add(lathe([Vector2(0, 0.2), Vector2(0.14, 0.17), Vector2(0.24, 0.08), Vector2(0.28, -0.04), Vector2(0.26, -0.08)], 8),
            color, xf(Vector3(side * 0.58, 0.36, 0), Vector3(0, 0, side * -22.0)), opts)
        if spikes.a > 0.0:
            _add(cone(0.06, 0.26, 5), spikes, xf(Vector3(side * 0.64, 0.56, 0), Vector3(0, 0, side * -25.0)), {"rough": 0.5})


func _grove_armor() -> void:
    var leather := {"rough": 0.8, "name": "leather"}
    _torso(Color("#4D7A3A"), leather)
    _pauldrons(Color("#6A4A2E"), leather)
    _add(torus(0.47, 0.035, 16, 4), WOOD.darkened(0.25), xf(Vector3(0, -0.32, 0), Vector3(90, 0, 0), Vector3(1, 0.62, 1)))
    _metal(box(Vector3(0.12, 0.09, 0.04)), GOLD, xf(Vector3(0, -0.32, 0.3)))
    # huy hiệu lá vàng trước ngực
    _metal(extrude(leaf_poly(0.32, 0.2), 0.04, 0.008), GOLD, xf(Vector3(0, 0.38, 0.33), Vector3(-12, 0, 180)))
    for side in [-1.0, 1.0]:
        _add(extrude(leaf_poly(0.28, 0.12), 0.03), LEAF, xf(Vector3(side * 0.12, 0.25, 0.33), Vector3(-10, 0, 180 + side * 35.0)), {"rough": 0.5})


func _tide_armor() -> void:
    var plate := {"metal": 0.3, "rough": 0.35, "name": "plate"}
    _torso(SILVER, plate)
    _pauldrons(SILVER.darkened(0.08), plate)
    for y in [-0.42, -0.18, 0.06]:
        _add(torus(0.49 + y * 0.12, 0.028, 16, 4), SEA, xf(Vector3(0, y, 0), Vector3(90, 0, 0), Vector3(1, 0.62, 1)), {"rough": 0.3, "glow": 0.15})
    _metal(extrude(fan_poly(0.24, deg_to_rad(120.0), 4), 0.04, 0.008), SEA.lerp(SILVER, 0.3), xf(Vector3(0, 0.22, 0.33), Vector3(-12, 0, 0)))
    _add(sphere(0.055, 8, 5), PEARL, xf(Vector3(0, 0.25, 0.37)), {"rough": 0.15, "glow": 0.2})


func _mire_armor() -> void:
    var dark := {"rough": 0.75, "name": "dark"}
    _torso(MIRE, dark)
    _pauldrons(BRONZE.darkened(0.35), {"metal": 0.25, "rough": 0.45}, Color("#E8E0C8"))
    # đai chéo + khoá đồng
    _add(box(Vector3(0.09, 1.05, 0.03)), Color("#5A3A22"), xf(Vector3(0, 0.0, 0.31), Vector3(-6, 0, 32)), {"rough": 0.8})
    _metal(lathe([Vector2(0, -0.03), Vector2(0.11, -0.03), Vector2(0.11, 0.03), Vector2(0, 0.03)], 6), BRONZE, xf(Vector3(0.0, 0.05, 0.34), Vector3(90, 0, 0)))
    _gemp(gem(0.06, 0.08, 6), MIRE_GLOW, xf(Vector3(0.0, 0.05, 0.38), Vector3(90, 0, 0)), 1.0)
    for i in 3:
        _add(box(Vector3(0.5 - i * 0.06, 0.05, 0.03)), Color("#E8E0C8"), xf(Vector3(0, -0.22 - i * 0.1, 0.3)), {"rough": 0.5})


# ---------------------------------------------------------------- BỘ ĐÁ SAO (R4)
static func star_poly(points: int, outer: float, inner: float) -> PackedVector2Array:
    var poly := PackedVector2Array()
    for i in points * 2:
        var a: float = PI * float(i) / float(points) + PI * 0.5
        var r: float = outer if i % 2 == 0 else inner
        poly.append(Vector2(cos(a) * r, sin(a) * r))
    return poly


func _star_ring() -> void:
    _ring_band(NAVY, 0.42, 0.08)
    _metal(torus(0.42, 0.03, 24, 4), GOLD, xf(Vector3(0, 0, 0.06)))
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.16, 0.08)], 8), GOLD, xf(Vector3(0, 0.45, 0)))
    _gemp(extrude(star_poly(4, 0.2, 0.07), 0.08, 0.02), STAR, xf(Vector3(0, 0.66, 0)), 1.2)


func _star_amulet() -> void:
    _chain(GOLD)
    _metal(extrude(star_poly(5, 0.36, 0.16), 0.06, 0.012), GOLD, xf(Vector3(0, -0.16, 0)))
    _add(extrude(star_poly(5, 0.26, 0.11), 0.07), NAVY, xf(Vector3(0, -0.16, 0.02)), {"rough": 0.4})
    _gemp(gem(0.08, 0.1, 6), STAR, xf(Vector3(0, -0.16, 0.08), Vector3(90, 0, 0)), 1.4)


func _star_charm() -> void:
    # quả cầu thiên văn mini: 3 vòng vàng đan chéo quanh lõi sao sáng, chân đế xanh đêm
    _gemp(sphere(0.13, 10, 6), STAR, xf(Vector3(0, 0.05, 0)), 1.6)
    for i in 3:
        _metal(torus(0.27, 0.018, 22, 4), GOLD, xf(Vector3(0, 0.05, 0), Vector3(60.0 * i, 30.0 * i, 0)))
    _add(lathe([Vector2(0, -0.42), Vector2(0.18, -0.42), Vector2(0.14, -0.36), Vector2(0.05, -0.3), Vector2(0.04, -0.2), Vector2(0, -0.2)], 8), NAVY, xf(Vector3.ZERO), {"rough": 0.4})
    _metal(lathe([Vector2(0.0, -0.22), Vector2(0.03, -0.22), Vector2(0.03, -0.2)], 6), GOLD)


func _star_armor() -> void:
    var cloth := {"rough": 0.55, "name": "navy"}
    _torso(NAVY, cloth)
    _pauldrons(SILVER.darkened(0.05), {"metal": 0.3, "rough": 0.35})
    for y in [-0.42, 0.42]:
        _metal(torus(0.5 + (0.02 if y < 0 else -0.06), 0.025, 16, 4), GOLD, xf(Vector3(0, y, 0), Vector3(90, 0, 0), Vector3(1, 0.62, 1)))
    _metal(extrude(star_poly(4, 0.2, 0.07), 0.04, 0.008), GOLD, xf(Vector3(0, 0.22, 0.33), Vector3(-12, 0, 0)))
    _gemp(sphere(0.05, 8, 5), STAR, xf(Vector3(0, 0.22, 0.37)), 1.5)
    for i in 5:
        var a: float = deg_to_rad(-60.0 + i * 30.0)
        _gemp(sphere(0.018, 6, 4), STAR, xf(Vector3(sin(a) * 0.36, -0.1 + cos(a) * 0.12, 0.3)), 1.2)


# ---------------------------------------------------------------- BỘ SAN HÔ ĐỎ (R5)
## Một nhánh san hô: thân nón + 2–3 nhánh con nghiêng, đầu tròn.
func _coral_branch(base: Vector3, height: float, lean: float, spin: float, color: Color = CORAL) -> void:
    var opts := {"rough": 0.6, "name": "coral"}
    var trunk := xf(base, Vector3(lean, spin, 0))
    _add(cone(height * 0.16, height, 5), color, trunk, opts)
    for k in 3:
        var t: float = 0.35 + 0.2 * k
        var side: float = 1.0 if k % 2 == 0 else -1.0
        var at: Vector3 = trunk * Vector3(0, height * t, 0)
        _add(cone(height * 0.09, height * (0.55 - 0.1 * k), 5), color, xf(at, Vector3(lean + side * 38.0, spin + 70.0 * k, 0)), opts)
    _add(sphere(height * 0.07, 6, 4), color.lightened(0.15), xf(trunk * Vector3(0, height, 0)), opts)


func _coral_ring() -> void:
    _ring_band(GOLD, 0.42, 0.07)
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.16, 0.07)], 8), GOLD, xf(Vector3(0, 0.44, 0)))
    _coral_branch(Vector3(-0.06, 0.48, 0), 0.34, -18.0, 0.0)
    _coral_branch(Vector3(0.07, 0.48, 0.02), 0.28, 22.0, 60.0, CORAL_DARK)
    _add(sphere(0.085, 10, 6), PEARL, xf(Vector3(0.0, 0.56, 0.08)), {"metal": 0.2, "rough": 0.18, "glow": 0.12})


func _coral_amulet() -> void:
    _chain(GOLD)
    # mặt vỏ sò hình quạt san hô + ngọc trai giữa
    _add(extrude(fan_poly(0.4, deg_to_rad(120.0), 6), 0.07, 0.015), CORAL, xf(Vector3(0, -0.24, 0)), {"rough": 0.45})
    _metal(extrude(fan_poly(0.44, deg_to_rad(124.0), 6), 0.04, 0.01), GOLD, xf(Vector3(0, -0.25, -0.02)))
    for i in 5:
        var a: float = deg_to_rad(-48.0 + 24.0 * i)
        _add(box(Vector3(0.02, 0.3, 0.02)), CORAL_DARK, xf(Vector3(sin(a) * 0.17, -0.24 + cos(a) * 0.17, 0.05), Vector3(0, 0, -rad_to_deg(a))), {"rough": 0.5})
    _add(sphere(0.07, 10, 6), PEARL, xf(Vector3(0, -0.2, 0.08)), {"metal": 0.2, "rough": 0.18, "glow": 0.15})


func _coral_charm() -> void:
    # cụm san hô mọc trên mỏm đá biển xanh thẫm, vài ngọc trai
    _add(lathe([Vector2(0, -0.42), Vector2(0.3, -0.42), Vector2(0.27, -0.3), Vector2(0.16, -0.22), Vector2(0, -0.2)], 7), DEEP, xf(Vector3.ZERO), {"rough": 0.7})
    _coral_branch(Vector3(0.0, -0.24, 0.0), 0.62, 0.0, 0.0)
    _coral_branch(Vector3(-0.12, -0.26, 0.05), 0.42, -24.0, 40.0, CORAL_DARK)
    _coral_branch(Vector3(0.13, -0.26, -0.03), 0.38, 26.0, 110.0)
    for i in 3:
        var a: float = TAU * i / 3.0 + 0.4
        _add(sphere(0.045, 8, 5), PEARL, xf(Vector3(cos(a) * 0.2, -0.27, sin(a) * 0.2)), {"metal": 0.2, "rough": 0.18, "glow": 0.15})


func _coral_armor() -> void:
    var leather := {"rough": 0.65, "name": "deep"}
    _torso(DEEP, leather)
    _pauldrons(CORAL, {"rough": 0.55}, CORAL_DARK)
    _add(torus(0.47, 0.035, 16, 4), Color("#5A3A22"), xf(Vector3(0, -0.32, 0), Vector3(90, 0, 0), Vector3(1, 0.62, 1)), {"rough": 0.8})
    for i in 5:
        var a: float = deg_to_rad(-50.0 + i * 25.0)
        _add(sphere(0.035, 8, 5), PEARL, xf(Vector3(sin(a) * 0.4, -0.32, cos(a) * 0.26)), {"metal": 0.2, "rough": 0.18, "glow": 0.12})
    _add(extrude(fan_poly(0.24, deg_to_rad(120.0), 5), 0.04, 0.008), CORAL, xf(Vector3(0, 0.2, 0.33), Vector3(-12, 0, 0)), {"rough": 0.45})
    _metal(extrude(fan_poly(0.27, deg_to_rad(124.0), 5), 0.03, 0.006), GOLD, xf(Vector3(0, 0.19, 0.31), Vector3(-12, 0, 0)))
    _coral_branch(Vector3(0.22, 0.3, 0.26), 0.22, 20.0, 0.0)
    _coral_branch(Vector3(-0.22, 0.3, 0.26), 0.2, -20.0, 30.0, CORAL_DARK)


# ---------------------------------------------------------------- BỘ NHẬT NGUYỆT (R6)
## Đĩa nhật nguyệt: nửa trái vàng (mặt trời, tia), nửa phải bạc (lưỡi liềm).
func _sun_moon_disc(center: Vector3, radius: float, depth: float) -> void:
    # tia mặt trời phía sau
    _metal(extrude(star_poly(12, radius * 1.4, radius * 1.05), depth * 0.6, 0.01), SUN_GOLD, xf(center + Vector3(0, 0, -depth * 0.35)))
    # mặt trời tròn
    var disc := PackedVector2Array()
    for i in 24:
        var a: float = TAU * float(i) / 24.0
        disc.append(Vector2(cos(a), sin(a)) * radius)
    _add(extrude(disc, depth, 0.01), SUN_GOLD, xf(center), {"metal": 0.3, "rough": 0.35, "glow": 0.3})
    # lưỡi liềm trăng bạc che nửa phải (cung ngoài r, cung trong lệch phải)
    var crescent := PackedVector2Array()
    for i in 13:
        var a: float = -PI * 0.5 + PI * float(i) / 12.0
        crescent.append(Vector2(cos(a), sin(a)) * radius * 1.04)
    for i in 13:
        var a: float = PI * 0.5 - PI * float(i) / 12.0
        crescent.append(Vector2(cos(a) * 0.55, sin(a)) * radius * 0.92 + Vector2(radius * 0.05, 0))
    _add(extrude(crescent, depth * 0.6, 0.008), MOON_SILVER, xf(center + Vector3(0, 0, depth * 0.55)), {"metal": 0.3, "rough": 0.3, "glow": 0.25})
    _add(sphere(radius * 0.2, 8, 5), ECLIPSE, xf(center + Vector3(-radius * 0.35, 0, depth * 0.6)), {"rough": 0.3, "glow": 0.5})


func _eclipse_ring() -> void:
    _ring_band(GOLD, 0.42, 0.07)
    _metal(torus(0.42, 0.03, 24, 4), MOON_SILVER, xf(Vector3(0, 0, 0.06)))
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.15, 0.07)], 8), GOLD, xf(Vector3(0, 0.45, 0)))
    _sun_moon_disc(Vector3(0, 0.66, 0), 0.15, 0.08)


func _eclipse_amulet() -> void:
    _chain(GOLD)
    _sun_moon_disc(Vector3(0, -0.18, 0), 0.26, 0.07)


func _eclipse_charm() -> void:
    # đồng hồ mặt trời mini: đế cẩm thạch, kim vàng, đĩa nhật nguyệt lơ lửng
    _add(lathe([Vector2(0, -0.42), Vector2(0.3, -0.42), Vector2(0.28, -0.34), Vector2(0.2, -0.3), Vector2(0, -0.3)], 10), Color("#E8E1D4"), xf(Vector3.ZERO), {"rough": 0.6})
    _metal(cone(0.05, 0.34, 4), GOLD, xf(Vector3(0, -0.14, 0)))
    _sun_moon_disc(Vector3(0, 0.2, 0), 0.2, 0.06)
    _metal(torus(0.3, 0.015, 24, 4), MOON_SILVER, xf(Vector3(0, 0.2, 0), Vector3(70, 20, 0)))


func _eclipse_armor() -> void:
    var cloth := {"rough": 0.5, "name": "eclipse"}
    _torso(ECLIPSE, cloth)
    _pauldrons(SUN_GOLD.darkened(0.1), {"metal": 0.3, "rough": 0.35})
    for y in [-0.42, 0.42]:
        _metal(torus(0.5 + (0.02 if y < 0 else -0.06), 0.025, 16, 4), MOON_SILVER if y < 0 else GOLD, xf(Vector3(0, y, 0), Vector3(90, 0, 0), Vector3(1, 0.62, 1)))
    _sun_moon_disc(Vector3(0, 0.2, 0.34), 0.14, 0.05)


# ---------------------------------------------------------------- MẢNH GHÉP (hệ thống ghép đồ)
func _frag_blade() -> void:
    # mảnh lưỡi kiếm gãy, mép răng cưa
    var poly := PackedVector2Array([Vector2(-0.12, -0.45), Vector2(0.12, -0.42), Vector2(0.14, 0.05), Vector2(0.05, 0.12),
        Vector2(0.1, 0.22), Vector2(0.0, 0.5), Vector2(-0.07, 0.3), Vector2(-0.13, 0.18), Vector2(-0.08, 0.04)])
    _metal(extrude(poly, 0.05, 0.015), SILVER, xf(Vector3.ZERO, Vector3(0, 0, -20)))
    _metal(box(Vector3(0.36, 0.08, 0.1)), BRONZE, xf(Vector3(0.12, -0.42, 0), Vector3(0, 0, -20)))


func _frag_plate() -> void:
    # mảnh giáp cong có đinh tán
    _metal(lathe([Vector2(0.38, -0.25), Vector2(0.42, 0.0), Vector2(0.38, 0.25)], 6, 1.0, deg_to_rad(110.0)), SILVER.darkened(0.15), xf(Vector3(0, 0, -0.3)))
    for i in 4:
        var a: float = deg_to_rad(-40.0 + i * 26.0)
        _metal(sphere(0.035, 6, 4), GOLD, xf(Vector3(sin(a) * 0.43, (0.16 if i % 2 == 0 else -0.16), cos(a) * 0.43 - 0.3)))


func _frag_jewel() -> void:
    # nửa chiếc nhẫn vỡ + mảnh đá quý
    var band := torus(0.32, 0.06, 16, 6, deg_to_rad(200.0))
    _metal(band, GOLD, xf(Vector3(0, -0.05, 0), Vector3(0, 0, -10)))
    _gemp(gem(0.13, 0.18, 6), Color("#E070C8"), xf(Vector3(0.05, 0.32, 0.02), Vector3(0, 0, 25)), 0.8)
    _gemp(gem(0.06, 0.08, 5), Color("#E070C8"), xf(Vector3(-0.3, 0.3, 0.05), Vector3(30, 0, -40)), 0.8)


func _frag_rune() -> void:
    # mảnh bia đá cổ khắc rune phát sáng
    var poly := PackedVector2Array([Vector2(-0.32, -0.38), Vector2(0.3, -0.4), Vector2(0.34, 0.1), Vector2(0.18, 0.2),
        Vector2(0.24, 0.38), Vector2(-0.1, 0.42), Vector2(-0.2, 0.25), Vector2(-0.34, 0.2)])
    _add(extrude(poly, 0.12, 0.02), Color("#6E7480"), xf(Vector3.ZERO), {"rough": 0.9})
    _gemp(box(Vector3(0.05, 0.4, 0.03)), RUNE, xf(Vector3(-0.08, 0.0, 0.08)), 1.8)
    _gemp(box(Vector3(0.28, 0.05, 0.03)), RUNE, xf(Vector3(0.0, 0.12, 0.08)), 1.8)
    _gemp(box(Vector3(0.05, 0.22, 0.03)), RUNE, xf(Vector3(0.12, -0.12, 0.08), Vector3(0, 0, 35)), 1.8)


# ---------------------------------------------------------------- BỘ VẢY RỒNG (R7)
## Vảy rồng: khiên nhọn đầu (mặt XY), mũi chĩa xuống.
static func scale_poly(width: float, length: float) -> PackedVector2Array:
    var poly := PackedVector2Array()
    for i in 9:
        var a: float = PI * float(i) / 8.0
        poly.append(Vector2(cos(a) * width * 0.5, sin(a) * width * 0.35))
    poly.append(Vector2(-width * 0.42, -length * 0.35))
    poly.append(Vector2(0.0, -length))
    poly.append(Vector2(width * 0.42, -length * 0.35))
    poly.reverse()
    return poly


func _scale_plate(center: Vector3, width: float, color: Color, tilt: Vector3 = Vector3.ZERO) -> void:
    _add(extrude(scale_poly(width, width * 1.15), width * 0.16, width * 0.04), color, xf(center, tilt), {"metal": 0.3, "rough": 0.42, "name": "scale"})


## Móng rồng cong ôm lấy viên ngọc: 3 vuốt nón nghiêng vào tâm.
func _claw_setting(center: Vector3, reach: float, gem_r: float) -> void:
    for i in 3:
        var a: float = 120.0 * float(i) + 30.0
        var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
        _add(cone(reach * 0.16, reach, 5), OBSIDIAN, xf(center + dir * gem_r * 0.95 + Vector3.DOWN * gem_r * 0.6, Vector3(-dir.z * 28.0, 0, dir.x * 28.0)), {"rough": 0.4, "metal": 0.3})
    _add(gem(gem_r, gem_r * 1.6, 8), Color("#D8401A"), xf(center), {"rough": 0.45, "metal": 0.1, "glow": 0.25, "name": "gem"})


func _dragonscale_ring() -> void:
    _ring_band(DRAGON_DARK, 0.42, 0.075)
    for i in 8:
        var a: float = TAU * float(i) / 8.0 + 0.2
        if absf(sin(a) - 1.0) < 0.4:
            continue
        _scale_plate(Vector3(cos(a) * 0.44, sin(a) * 0.44, 0.06), 0.13, Color("#D04A36"), Vector3(0, 0, rad_to_deg(a) - 90.0))
    _metal(lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.13, 0.06)], 8), GOLD, xf(Vector3(0, 0.45, 0)))
    _claw_setting(Vector3(0, 0.64, 0), 0.34, 0.13)


func _dragonscale_amulet() -> void:
    _chain(GOLD)
    _scale_plate(Vector3(0, -0.02, 0), 0.52, DRAGON_RED)
    _scale_plate(Vector3(0, -0.08, 0.06), 0.36, DRAGON_DARK)
    _add(gem(0.09, 0.14, 8), Color("#D8401A"), xf(Vector3(0, -0.2, 0.15), Vector3(90, 0, 0)), {"rough": 0.45, "metal": 0.1, "glow": 0.25, "name": "gem"})


func _dragonscale_charm() -> void:
    # Trứng rồng trên đế móng vuốt, vân vảy đỏ sẫm, khe nứt hồng ngọn lửa.
    var egg: Array = [Vector2(0, -0.32), Vector2(0.16, -0.29), Vector2(0.24, -0.16), Vector2(0.25, 0.0), Vector2(0.21, 0.16), Vector2(0.13, 0.28), Vector2(0, 0.33)]
    _add(lathe(egg, 12), DRAGON_RED, xf(Vector3(0, 0.05, 0)), {"rough": 0.45, "metal": 0.2, "name": "egg"})
    for row in 3:
        var y: float = -0.12 + 0.13 * float(row)
        var r: float = 0.25 - absf(y) * 0.35
        for i in 7:
            var a: float = TAU * float(i) / 7.0 + float(row) * 0.45
            _scale_plate(Vector3(cos(a) * r, y + 0.05, sin(a) * r), 0.09, DRAGON_DARK, Vector3(0, -rad_to_deg(a) + 90.0, 0))
    _gemp(box(Vector3(0.03, 0.2, 0.02)), EMBER, xf(Vector3(0.12, 0.12, 0.2), Vector3(0, 30, 20)), 0.9)
    _gemp(box(Vector3(0.025, 0.14, 0.02)), EMBER, xf(Vector3(0.18, 0.02, 0.14), Vector3(0, 40, -25)), 0.9)
    _add(lathe([Vector2(0, -0.42), Vector2(0.24, -0.42), Vector2(0.2, -0.34), Vector2(0, -0.34)], 8), OBSIDIAN, xf(Vector3.ZERO), {"rough": 0.5})
    for i in 4:
        var a: float = TAU * float(i) / 4.0 + 0.4
        var dir := Vector3(cos(a), 0, sin(a))
        _add(cone(0.045, 0.26, 5), GOLD.darkened(0.15), xf(dir * 0.2 + Vector3(0, -0.36, 0), Vector3(-dir.z * 35.0, 0, dir.x * 35.0)), {"metal": 0.3, "rough": 0.35})


func _dragonscale_armor() -> void:
    _torso(DRAGON_DARK, {"rough": 0.5, "name": "dragonscale"})
    _pauldrons(DRAGON_RED, {"metal": 0.3, "rough": 0.4}, OBSIDIAN)
    # Hàng vảy chồng lên nhau ở ngực và bụng.
    for row in 4:
        var y: float = 0.32 - 0.18 * float(row)
        var count: int = 4 - (row % 2)
        for i in count:
            var x: float = (float(i) - float(count - 1) * 0.5) * 0.17
            _scale_plate(Vector3(x, y, 0.5 - absf(x) * 0.45 - float(row) * 0.015), 0.16, DRAGON_RED if (row + i) % 2 == 0 else DRAGON_RED.darkened(0.15), Vector3(-12, x * 60.0, 0))
    _metal(torus(0.47, 0.03, 16, 4), GOLD, xf(Vector3(0, -0.42, 0), Vector3(90, 0, 0), Vector3(1, 0.7, 1)))
    _add(gem(0.08, 0.12, 8), Color("#D8401A"), xf(Vector3(0, 0.5, 0.42), Vector3(90, 0, 0)), {"rough": 0.45, "metal": 0.1, "glow": 0.25, "name": "gem"})
