extends SceneTree
## Sinh thư viện asset hiệu ứng kỹ năng -> assets/skill_fx/scenes/<id>.tscn + assets/skill_fx/catalog.json
##   godot --headless --path . --script res://tools/gen_skill_fx.gd
## Mọi mesh dựng thủ tục (không cần file ngoài). Màu theo hành gán lúc chạy qua SkillFxKit (instance uniform "tint").

const OUT := "res://assets/skill_fx/scenes/"
const CATALOG := "res://assets/skill_fx/catalog.json"
const NODE_SCRIPT := preload("res://assets/skill_fx/skill_fx_node.gd")
const SH_ENERGY := preload("res://assets/skill_fx/shaders/fx_energy.gdshader")
const SH_RUNE := preload("res://assets/skill_fx/shaders/fx_rune.gdshader")
const SH_GHOST := preload("res://assets/skill_fx/shaders/fx_ghost.gdshader")
const SH_CRYSTAL := preload("res://assets/skill_fx/shaders/fx_crystal.gdshader")

var _catalog: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _initialize() -> void:
    _rng.seed = 7421
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    _build_all()
    var f := FileAccess.open(CATALOG, FileAccess.WRITE)
    f.store_string(JSON.stringify({"version": 1, "assets": _catalog}, "  ", true))
    f.close()
    print("[gen_skill_fx] assets=", _catalog.size())
    quit()

# ---------------------------------------------------------------- vật liệu

func _energy(params: Dictionary = {}) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SH_ENERGY
    for k in params:
        m.set_shader_parameter(k, params[k])
    return m

func _rune(params: Dictionary = {}) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SH_RUNE
    for k in params:
        m.set_shader_parameter(k, params[k])
    return m

func _ghost(params: Dictionary = {}) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SH_GHOST
    for k in params:
        m.set_shader_parameter(k, params[k])
    return m

func _crystal(base: Color, height: float, params: Dictionary = {}) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SH_CRYSTAL
    m.set_shader_parameter("base_color", base)
    m.set_shader_parameter("height", height)
    for k in params:
        m.set_shader_parameter(k, params[k])
    return m

# ---------------------------------------------------------------- mesh thủ tục

## Dải cung phẳng trên mặt XZ, đối xứng quanh -Z. UV.x dọc cung, UV.y từ mép trong ra mép ngoài.
func _crescent(arc_deg: float, r_in: float, r_out: float, seg: int = 32, taper: bool = true) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := deg_to_rad(arc_deg) * 0.5
    var verts: Array[Vector3] = []
    var uvs: Array[Vector2] = []
    for i in seg + 1:
        var u := float(i) / float(seg)
        var a := -half + u * half * 2.0
        var w := sin(u * PI) if taper else 1.0
        var ri := lerpf(r_out, r_in, maxf(w, 0.08))
        var dir := Vector3(sin(a), 0.0, -cos(a))
        verts.append(dir * ri)
        uvs.append(Vector2(u, 0.0))
        verts.append(dir * r_out)
        uvs.append(Vector2(u, 1.0))
    for i in seg:
        var a0 := i * 2
        for tri in [[a0, a0 + 1, a0 + 2], [a0 + 1, a0 + 3, a0 + 2]]:
            for idx: int in tri:
                st.set_normal(Vector3.UP)
                st.set_uv(uvs[idx])
                st.add_vertex(verts[idx])
    return st.commit()

## Ống hở (không nắp). UV.x quanh chu vi, UV.y theo chiều cao.
func _band(r_bottom: float, r_top: float, height: float, seg: int = 32, twist: float = 0.0) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := 6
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
            var quad := [grid[j][i], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
            for idx: int in [0, 1, 2, 1, 3, 2]:
                st.set_normal(quad[idx][2])
                st.set_uv(quad[idx][1])
                st.add_vertex(quad[idx][0])
    return st.commit()

## Ống xoắn ốc mở rộng dần (vòng xoáy, lốc).
func _spiral(turns: float, r0: float, r1: float, height: float, width: float, seg: int = 96) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var pts: Array = []
    for i in seg + 1:
        var u := float(i) / float(seg)
        var a := u * turns * TAU
        var r := lerpf(r0, r1, u)
        var c := Vector3(cos(a) * r, u * height, sin(a) * r)
        var outward := Vector3(cos(a), 0.0, sin(a))
        pts.append([c - Vector3.UP * width * 0.5, c + Vector3.UP * width * 0.5 + outward * width * 0.3, u, outward])
    for i in seg:
        var p0: Array = pts[i]
        var p1: Array = pts[i + 1]
        var quad := [[p0[0], Vector2(p0[2], 0.0)], [p1[0], Vector2(p1[2], 0.0)], [p0[1], Vector2(p0[2], 1.0)], [p1[1], Vector2(p1[2], 1.0)]]
        for idx: int in [0, 1, 2, 1, 3, 2]:
            st.set_normal(p0[3])
            st.set_uv(quad[idx][1])
            st.add_vertex(quad[idx][0])
    return st.commit()

func _quad(size: float, vertical: bool = false) -> ArrayMesh:
    var plane := PlaneMesh.new()
    plane.size = Vector2(size, size)
    if vertical:
        plane.orientation = PlaneMesh.FACE_Z
    var st := SurfaceTool.new()
    st.create_from(plane, 0)
    return st.commit()

## Gộp nhiều mesh con (mesh, transform, color) thành một ArrayMesh có vertex color, đổ bóng phẳng.
func _merge(parts: Array, flat: bool = true) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for part: Array in parts:
        var mesh: Mesh = part[0]
        var xf: Transform3D = part[1]
        var color: Color = part[2] if part.size() > 2 else Color.WHITE
        var arrays := mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
        var order: Array[int] = []
        if indices.is_empty():
            for i in verts.size():
                order.append(i)
        else:
            for i in indices:
                order.append(i)
        for i in order:
            st.set_color(color)
            if not uvs.is_empty():
                st.set_uv(uvs[i])
            if not flat and not normals.is_empty():
                st.set_normal((xf.basis * normals[i]).normalized())
            st.add_vertex(xf * verts[i])
    if flat:
        st.generate_normals()
    return st.commit()

func _cone(r: float, h: float, sides: int = 6) -> Mesh:
    var c := CylinderMesh.new()
    c.top_radius = 0.0
    c.bottom_radius = r
    c.height = h
    c.radial_segments = sides
    c.rings = 1
    return c

func _cyl(r: float, h: float, sides: int = 8, r_top: float = -1.0) -> Mesh:
    var c := CylinderMesh.new()
    c.top_radius = r if r_top < 0.0 else r_top
    c.bottom_radius = r
    c.height = h
    c.radial_segments = sides
    c.rings = 1
    return c

func _box(size: Vector3) -> Mesh:
    var b := BoxMesh.new()
    b.size = size
    return b

func _sphere(r: float, radial: int = 10, rings: int = 6, hemi: bool = false) -> Mesh:
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * (1.0 if hemi else 2.0)
    s.radial_segments = radial
    s.rings = rings
    s.is_hemisphere = hemi
    return s

func _torus(r_in: float, r_out: float, rings: int = 24, ring_seg: int = 8) -> Mesh:
    var t := TorusMesh.new()
    t.inner_radius = r_in
    t.outer_radius = r_out
    t.rings = rings
    t.ring_segments = ring_seg
    return t

## Đá gồ ghề low-poly (thiên thạch, tảng đá).
func _rock(r: float, jitter: float) -> ArrayMesh:
    var base := _sphere(r, 8, 5)
    var arrays := base.surface_get_arrays(0)
    var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var cache: Dictionary = {}
    for i in verts.size():
        var key := Vector3i(roundi(verts[i].x * 1000), roundi(verts[i].y * 1000), roundi(verts[i].z * 1000))
        if not cache.has(key):
            cache[key] = 1.0 + _rng.randf_range(-jitter, jitter)
        verts[i] *= float(cache[key])
    arrays[Mesh.ARRAY_VERTEX] = verts
    var tmp := ArrayMesh.new()
    tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return _merge([[tmp, Transform3D.IDENTITY]])

func _sword_mesh(length: float) -> ArrayMesh:
    var blade := _cone(0.09, length * 0.72, 4)
    var parts := [
        [_cyl(0.09, length * 0.08, 4, 0.09), Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.35)), Vector3(0, length * 0.3, 0))],
        [blade, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.35)), Vector3(0, length * 0.3 + length * 0.4, 0))],
        [_box(Vector3(0.42, 0.06, 0.1)), Transform3D(Basis(), Vector3(0, length * 0.25, 0))],
        [_cyl(0.035, length * 0.2, 6), Transform3D(Basis(), Vector3(0, length * 0.13, 0))],
        [_sphere(0.06, 6, 4), Transform3D(Basis(), Vector3(0, length * 0.02, 0))],
    ]
    return _merge(parts)

func _arrow_mesh(length: float) -> ArrayMesh:
    var parts := [
        [_cyl(0.025, length * 0.8, 5), Transform3D(Basis(), Vector3(0, length * 0.4, 0))],
        [_cone(0.07, length * 0.2, 4), Transform3D(Basis(), Vector3(0, length * 0.9, 0))],
        [_box(Vector3(0.16, length * 0.18, 0.01)), Transform3D(Basis(), Vector3(0, length * 0.1, 0))],
        [_box(Vector3(0.01, length * 0.18, 0.16)), Transform3D(Basis(), Vector3(0, length * 0.1, 0))],
    ]
    return _merge(parts)

# ---------------------------------------------------------------- dựng & lưu

func _mi(mesh: Mesh, mat: Material, xf: Transform3D = Transform3D.IDENTITY, name_hint: String = "Mesh") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = name_hint
    mi.mesh = mesh
    mi.material_override = mat
    mi.transform = xf
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi

func _root(id: String, cfg: Dictionary) -> Node3D:
    var root := Node3D.new()
    root.name = id.to_pascal_case()
    root.set_script(NODE_SCRIPT)
    for k in cfg:
        root.set(k, cfg[k])
    return root

func _save(id: String, root: Node3D, category: String, tags: Array, desc: String) -> void:
    root.set("category", category)
    _own(root, root)
    var packed := PackedScene.new()
    var err := packed.pack(root)
    if err == OK:
        err = ResourceSaver.save(packed, OUT + id + ".tscn")
    if err != OK:
        push_error("save %s: %s" % [id, error_string(err)])
    _catalog[id] = {"scene": OUT + id + ".tscn", "category": category, "tags": tags, "desc": desc,
        "lifetime": root.get("lifetime"), "persistent": float(root.get("lifetime")) <= 0.0}
    root.free()

func _own(node: Node, owner_node: Node) -> void:
    for c in node.get_children():
        c.owner = owner_node
        _own(c, owner_node)

func _yaw(deg: float) -> Basis:
    return Basis(Vector3.UP, deg_to_rad(deg))

func _build_all() -> void:
    _melee()
    _projectiles()
    _ground()
    _defense()
    _summons()
    _zones_auras()

# ---------------------------------------------------------------- 1. cận chiến

func _melee() -> void:
    var r: Node3D
    # Vệt chém ngang hình trăng khuyết
    r = _root("slash_crescent", {"lifetime": 0.32, "grow_time": 0.08, "start_scale": 0.8, "fade_start": 0.35})
    r.add_child(_mi(_crescent(150.0, 0.7, 1.7), _energy({"sweep": 0.6, "intensity": 3.0, "edge_soft": 0.55}), Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-22.0)), Vector3(0, 1.0, 0))))
    _save("slash_crescent", r, "melee", ["slash", "arc", "sword", "axe"], "Vệt chém ngang 150° trước mặt")
    # Chém chữ thập (2 vệt đứng chéo)
    r = _root("slash_cross", {"lifetime": 0.4, "grow_time": 0.1, "start_scale": 0.7, "fade_start": 0.4})
    for ang in [45.0, -45.0]:
        var b := Basis(Vector3.FORWARD, deg_to_rad(ang)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
        r.add_child(_mi(_crescent(120.0, 0.7, 1.3), _energy({"sweep": 0.5, "intensity": 2.8}), Transform3D(b, Vector3(0, 1.1, -0.9))))
    _save("slash_cross", r, "melee", ["slash", "cross", "combo_finisher"], "Hai vệt chém chéo hình chữ X")
    # Vệt chém bay (đứng, bay về phía trước)
    r = _root("slash_wave", {"lifetime": 0.7, "grow_time": 0.1, "start_scale": 0.6, "travel_speed": 14.0, "fade_start": 0.6})
    r.add_child(_mi(_crescent(110.0, 0.9, 1.5), _energy({"intensity": 3.0, "scroll_speed": 3.0}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 1.0, 0))))
    _save("slash_wave", r, "melee", ["slash", "projectile", "wave", "sword"], "Kiếm khí hình cung bay thẳng")
    # Xoáy chém 360°
    r = _root("slash_whirl", {"lifetime": 0.5, "grow_time": 0.1, "spin_speed": 18.0, "fade_start": 0.5})
    r.add_child(_mi(_crescent(300.0, 1.2, 2.2, 48), _energy({"intensity": 2.4, "head_fade": 0.3}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), Vector3(0, 0.9, 0))))
    _save("slash_whirl", r, "melee", ["spin", "aoe", "whirlwind", "axe", "greatsword"], "Vòng chém xoáy quanh người")
    # Ba vết vuốt
    r = _root("claw_triple", {"lifetime": 0.3, "grow_time": 0.06, "fade_start": 0.3})
    for i in 3:
        var b := Basis(Vector3.FORWARD, deg_to_rad(-60.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
        r.add_child(_mi(_crescent(80.0, 0.8, 1.15), _energy({"sweep": 0.4, "intensity": 3.2, "edge_soft": 0.5}), Transform3D(b, Vector3((i - 1) * 0.36, 1.0, -1.0))))
    _save("claw_triple", r, "melee", ["claw", "beast", "dagger", "rend"], "Ba vết cào song song")
    # Đâm thương: vệt nhọn dài
    r = _root("thrust_streak", {"lifetime": 0.28, "grow_time": 0.06, "start_scale": 0.4, "fade_start": 0.3})
    var spear := _band(0.22, 0.0, 3.2, 12)
    r.add_child(_mi(spear, _energy({"intensity": 3.0, "head_fade": 0.01, "use_fresnel": true}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 1.1, -0.3))))
    _save("thrust_streak", r, "melee", ["thrust", "pierce", "spear", "rapier"], "Mũi đâm xuyên thẳng 3 m")
    # Vệt lướt dưới đất
    r = _root("dash_streak", {"lifetime": 0.45, "grow_time": 0.05, "start_scale": 1.0, "fade_start": 0.2})
    var dash := _quad(1.0)
    r.add_child(_mi(dash, _energy({"intensity": 2.0, "head_fade": 0.3}), Transform3D(Basis().scaled(Vector3(0.9, 1.0, 5.0)), Vector3(0, 0.08, 2.5))))
    _save("dash_streak", r, "melee", ["dash", "movement", "blink"], "Vệt sáng kéo dài sau cú lướt (đặt tại điểm đến, quay về hướng lướt)")
    # Đòn đánh xuống: cột năng lượng hẹp + vòng
    r = _root("downward_smash", {"lifetime": 0.45, "grow_time": 0.07, "start_scale": 0.5, "fade_start": 0.35})
    r.add_child(_mi(_band(0.35, 0.05, 2.4, 16), _energy({"intensity": 2.6, "head_fade": 0.01}), Transform3D.IDENTITY, "Column"))
    r.add_child(_mi(_crescent(360.0, 0.9, 1.4, 48, false), _energy({"intensity": 2.0, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Ring"))
    _save("downward_smash", r, "melee", ["smash", "hammer", "mace", "slam"], "Đập xuống: cột sáng + vòng chấn")

# ---------------------------------------------------------------- 2. đạn & phóng

func _projectiles() -> void:
    var r: Node3D
    # Cầu năng lượng (đạn phép chung, tô màu theo hành)
    r = _root("orb_energy", {"lifetime": 0.0, "grow_time": 0.1, "spin_speed": 4.0, "fade_time": 0.2})
    r.add_child(_mi(_sphere(0.32, 16, 10), _energy({"use_fresnel": true, "intensity": 2.4, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D.IDENTITY, "Shell"))
    r.add_child(_mi(_sphere(0.14, 10, 6), _energy({"intensity": 4.0, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D.IDENTITY, "Core"))
    r.add_child(_mi(_torus(0.36, 0.42, 24, 4), _energy({"intensity": 2.0, "head_fade": 0.01}), Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3.ZERO), "Orbit"))
    _save("orb_energy", r, "projectile", ["orb", "bolt", "magic", "persistent"], "Cầu năng lượng bay (đạn phép); dismiss() khi trúng")
    # Mảnh pha lê / băng nhọn bay
    r = _root("crystal_shard", {"lifetime": 0.0, "grow_time": 0.08, "fade_time": 0.15, "spin_speed": 0.0})
    var shard := _merge([[_cone(0.16, 0.7, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 0, -0.35))],
        [_cone(0.16, 0.25, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 0, 0.12))]])
    r.add_child(_mi(shard, _crystal(Color(0.75, 0.9, 1.0), 9.0, {"glow": 2.2})))
    _save("crystal_shard", r, "projectile", ["shard", "ice", "crystal", "pierce", "persistent"], "Mảnh pha lê nhọn bay theo -Z")
    # Thiên thạch (đá rơi có vệt lửa)
    r = _root("meteor_rock", {"lifetime": 0.0, "grow_time": 0.15, "spin_speed": 3.0, "fade_time": 0.2})
    r.add_child(_mi(_rock(0.55, 0.22), _crystal(Color(0.35, 0.25, 0.22), 9.0, {"glow": 2.8, "rim_power": 1.4}), Transform3D.IDENTITY, "Rock"))
    r.add_child(_mi(_band(0.55, 0.05, 2.6, 16), _energy({"intensity": 2.6, "head_fade": 0.01, "scroll_speed": 4.0}), Transform3D(Basis(), Vector3(0, 0.1, 0)), "Trail"))
    _save("meteor_rock", r, "projectile", ["meteor", "fall", "fire", "earth", "persistent"], "Đá thiên thạch có vệt đuôi (cho rơi từ trên xuống)")
    # Mũi tên linh quang
    r = _root("arrow_spectral", {"lifetime": 0.0, "grow_time": 0.05, "fade_time": 0.12})
    r.add_child(_mi(_arrow_mesh(1.1), _ghost({"intensity": 2.4, "body_alpha": 0.45}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3.ZERO), "Arrow"))
    r.add_child(_mi(_band(0.08, 0.0, 1.6, 8), _energy({"intensity": 2.0, "head_fade": 0.01}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 0, 0.1)), "Trail"))
    _save("arrow_spectral", r, "projectile", ["arrow", "bow", "pierce", "persistent"], "Mũi tên ánh sáng có vệt đuôi")
    # Mưa tên: 14 mũi rơi xuống trong bán kính 2.5 m (gốc ở mặt đất, mũi tên rơi từ y=6)
    r = _root("arrow_rain", {"lifetime": 1.1, "grow_time": 0.01, "start_scale": 1.0, "fade_start": 0.75})
    var arrows := MultiMesh.new()
    arrows.transform_format = MultiMesh.TRANSFORM_3D
    arrows.mesh = _arrow_mesh(1.0)
    arrows.instance_count = 14
    for i in 14:
        var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.5
        arrows.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, _rng.randf() * TAU), Vector3(p.x, 0.5 + _rng.randf() * 0.4, p.y)))
    var mmi := MultiMeshInstance3D.new()
    mmi.name = "Arrows"
    mmi.multimesh = arrows
    mmi.material_override = _ghost({"intensity": 2.2, "body_alpha": 0.5})
    r.add_child(mmi)
    r.add_child(_mi(_quad(5.4), _rune({"sides": 3, "glyphs": 12.0, "intensity": 1.2}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Mark"))
    _save("arrow_rain", r, "projectile", ["arrow", "rain", "aoe", "bow"], "Mưa tên cắm xuống vùng tròn 2.5 m")
    # Kiếm ảo bay (một thanh)
    r = _root("spirit_sword", {"lifetime": 0.0, "grow_time": 0.12, "fade_time": 0.2, "bob_amplitude": 0.0})
    r.add_child(_mi(_sword_mesh(1.6), _ghost({"intensity": 2.6, "body_alpha": 0.6}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 0, 0.6)), "Blade"))
    _save("spirit_sword", r, "projectile", ["sword", "phantom", "summon", "persistent"], "Kiếm linh quang (bay theo -Z hoặc lơ lửng)")
    # Vòng kiếm ảo quay quanh người (6 thanh)
    r = _root("sword_ring", {"lifetime": 0.0, "grow_time": 0.25, "start_scale": 0.3, "spin_speed": 3.2, "fade_time": 0.3})
    for i in 6:
        var a := TAU * i / 6.0
        var b := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, deg_to_rad(180.0))
        r.add_child(_mi(_sword_mesh(1.6), _ghost({"intensity": 2.6, "body_alpha": 0.6}), Transform3D(b, Vector3(cos(a) * 1.5, 2.4, sin(a) * 1.5)), "Blade%d" % i))
    _save("sword_ring", r, "buff", ["sword", "phantom", "orbit", "stance", "persistent"], "6 kiếm ảo xoay quanh người (aura / phóng lần lượt)")
    # Xích móc kéo
    r = _root("chain_hook", {"lifetime": 0.6, "grow_time": 0.15, "start_scale": 0.2, "fade_start": 0.6})
    var links: Array = []
    for i in 10:
        var b := Basis(Vector3.FORWARD, PI * 0.5 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
        links.append([_torus(0.06, 0.11, 10, 4), Transform3D(b.scaled(Vector3(1.0, 1.0, 1.6)), Vector3(0, 1.1, -0.28 * i))])
    links.append([_cone(0.14, 0.4, 4), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, 1.1, -2.95))])
    r.add_child(_mi(_merge(links), _crystal(Color(0.55, 0.55, 0.6), 9.0, {"glow": 1.6})))
    _save("chain_hook", r, "control", ["chain", "pull", "hook", "grapple"], "Xích phóng 3 m về trước (kéo mục tiêu)")
    # Tia sáng bùng nổ (tia toả tròn) — cho chí mạng, phản đòn hoàn hảo
    r = _root("burst_rays", {"lifetime": 0.35, "grow_time": 0.08, "start_scale": 0.3, "fade_start": 0.3})
    for i in 10:
        var a := TAU * i / 10.0 + _rng.randf() * 0.2
        var b := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
        r.add_child(_mi(_quad(1.0), _energy({"intensity": 3.2, "head_fade": 0.45, "edge_soft": 0.9}), Transform3D(b.scaled(Vector3(0.12, 1.0, 1.6 + _rng.randf())), Vector3(0, 1.0, 0) + Vector3(cos(a), 0, sin(a)) * 0.9), "Ray%d" % i))
    _save("burst_rays", r, "impact", ["crit", "parry", "burst", "impact"], "Tia sáng toả tròn (chí mạng/phản đòn)")

# ---------------------------------------------------------------- 3. mặt đất

func _ground() -> void:
    var r: Node3D
    r = _root("shockwave_ring", {"lifetime": 0.5, "grow_time": 0.4, "start_scale": 0.2, "end_scale": 1.0, "fade_start": 0.3})
    r.add_child(_mi(_crescent(360.0, 2.4, 3.0, 64, false), _energy({"intensity": 2.4, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 0.08, 0))))
    r.add_child(_mi(_band(3.0, 3.2, 0.6, 48), _energy({"intensity": 1.4, "head_fade": 0.01}), Transform3D.IDENTITY, "Wall"))
    _save("shockwave_ring", r, "ground", ["shockwave", "aoe", "slam", "stomp"], "Sóng chấn lan ra bán kính 3 m")
    r = _root("rune_circle", {"lifetime": 0.0, "grow_time": 0.25, "start_scale": 0.4, "fade_time": 0.3})
    r.add_child(_mi(_quad(3.0), _rune({"sides": 6}), Transform3D(Basis(), Vector3(0, 0.04, 0))))
    _save("rune_circle", r, "ground", ["rune", "cast", "telegraph", "zone", "persistent"], "Trận pháp lục giác đường kính 3 m")
    r = _root("rune_circle_summon", {"lifetime": 0.0, "grow_time": 0.4, "start_scale": 0.2, "fade_time": 0.4})
    r.add_child(_mi(_quad(4.2), _rune({"sides": 5, "glyphs": 10.0, "spin": -0.6, "intensity": 2.4}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Outer"))
    r.add_child(_mi(_quad(2.4), _rune({"sides": 3, "glyphs": 6.0, "spin": 1.1}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Inner"))
    r.add_child(_mi(_band(1.0, 1.1, 3.5, 24), _energy({"intensity": 1.2, "head_fade": 0.01}), Transform3D.IDENTITY, "Column"))
    _save("rune_circle_summon", r, "ground", ["summon", "rune", "ritual", "persistent"], "Trận triệu hồi 2 tầng + cột sáng")
    r = _root("sky_pillar", {"lifetime": 0.9, "grow_time": 0.12, "start_scale": 0.3, "fade_start": 0.45})
    r.add_child(_mi(_band(0.7, 0.55, 12.0, 24), _energy({"intensity": 3.0, "head_fade": 0.01, "scroll_speed": 5.0}), Transform3D.IDENTITY, "Pillar"))
    r.add_child(_mi(_quad(3.0), _rune({"sides": 8, "intensity": 2.4}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Base"))
    _save("sky_pillar", r, "ground", ["pillar", "holy", "lightning", "smite", "sky"], "Cột sáng giáng từ trời xuống")
    r = _root("earth_spikes", {"lifetime": 1.2, "grow_time": 0.14, "start_scale": 1.0, "appear_from_progress": true, "fade_start": 0.7})
    var spikes: Array = []
    for i in 9:
        var a := TAU * i / 9.0 + _rng.randf() * 0.4
        var d := 0.4 + _rng.randf() * 1.3
        var h := 1.0 + _rng.randf() * 1.0
        var b := Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 0.25 * d).rotated(Vector3.UP, _rng.randf() * TAU)
        spikes.append([_cone(0.28, h, 5), Transform3D(b, Vector3(cos(a) * d, h * 0.45, sin(a) * d)), Color(0.75 + _rng.randf() * 0.2, 0.6, 0.45)])
    r.add_child(_mi(_merge(spikes), _crystal(Color(0.62, 0.48, 0.36), 2.2, {"use_vertex_color": true, "glow": 0.9})))
    _save("earth_spikes", r, "ground", ["earth", "spike", "knockup", "eruption"], "Gai đá trồi lên quanh tâm (hất tung)")
    r = _root("ice_spikes", {"lifetime": 1.4, "grow_time": 0.12, "appear_from_progress": true, "fade_start": 0.7})
    var ice: Array = []
    for i in 7:
        var a := TAU * i / 7.0
        var d := 0.2 + _rng.randf() * 1.1
        var h := 1.2 + _rng.randf() * 1.2
        ice.append([_cone(0.22, h, 4), Transform3D(Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 0.3 * d), Vector3(cos(a) * d, h * 0.45, sin(a) * d))])
    r.add_child(_mi(_merge(ice), _crystal(Color(0.7, 0.9, 1.0), 2.6, {"glow": 2.0})))
    _save("ice_spikes", r, "ground", ["ice", "frost", "freeze", "spike"], "Cụm gai băng (đóng băng/làm chậm)")
    r = _root("earth_plates", {"lifetime": 1.0, "grow_time": 0.1, "appear_from_progress": true, "fade_start": 0.65})
    var plates: Array = []
    for i in 6:
        var z := -0.8 - i * 0.75
        var tilt := Basis(Vector3.RIGHT, deg_to_rad(-25.0 - _rng.randf() * 20.0)).rotated(Vector3.UP, _rng.randf_range(-0.4, 0.4))
        plates.append([_box(Vector3(0.9 + _rng.randf() * 0.3, 0.9 + i * 0.12, 0.25)), Transform3D(tilt, Vector3(_rng.randf_range(-0.2, 0.2), 0.35, z)), Color(0.8, 0.66, 0.5)])
    r.add_child(_mi(_merge(plates), _crystal(Color(0.6, 0.47, 0.35), 1.8, {"use_vertex_color": true, "glow": 0.8})))
    _save("earth_plates", r, "ground", ["earth", "fissure", "line", "wave"], "Dãy phiến đá trồi theo đường thẳng 5 m")
    r = _root("vortex", {"lifetime": 0.0, "grow_time": 0.3, "start_scale": 0.3, "spin_speed": 5.0, "fade_time": 0.35})
    r.add_child(_mi(_spiral(3.0, 2.6, 0.2, 1.4, 0.35), _energy({"intensity": 2.4, "head_fade": 0.1})))
    r.add_child(_mi(_quad(5.2), _rune({"sides": 4, "spin": 2.0, "intensity": 1.0, "fill": 0.25}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
    _save("vortex", r, "control", ["vortex", "pull", "gather", "water", "dark", "persistent"], "Xoáy hút quái về tâm")
    r = _root("tornado", {"lifetime": 0.0, "grow_time": 0.3, "start_scale": 0.3, "spin_speed": 9.0, "fade_time": 0.4})
    r.add_child(_mi(_band(0.5, 1.6, 4.0, 32, 4.0), _energy({"intensity": 1.8, "head_fade": 0.01, "scroll_speed": 3.5, "noise_scale": 9.0}), Transform3D.IDENTITY, "Funnel"))
    r.add_child(_mi(_spiral(4.0, 0.6, 1.8, 4.0, 0.25), _energy({"intensity": 2.6}), Transform3D.IDENTITY, "Streaks"))
    _save("tornado", r, "control", ["tornado", "wind", "lift", "persistent"], "Lốc xoáy di chuyển được (hất tung liên tục)")
    r = _root("lightning_strike_ground", {"lifetime": 0.5, "grow_time": 0.04, "start_scale": 1.0, "fade_start": 0.2})
    r.add_child(_mi(_crescent(360.0, 0.0, 1.2, 32, false), _energy({"intensity": 3.0, "head_fade": 0.01, "noise_scale": 14.0}), Transform3D(Basis(), Vector3(0, 0.06, 0)), "Scorch"))
    r.add_child(_mi(_band(0.12, 0.12, 9.0, 8), _energy({"intensity": 4.0, "head_fade": 0.01, "scroll_speed": 12.0}), Transform3D.IDENTITY, "Bolt"))
    _save("lightning_strike_ground", r, "ground", ["lightning", "electric", "strike"], "Sét đánh thẳng xuống một điểm (dùng SkillFxKit.lightning để có tia gấp khúc)")

# ---------------------------------------------------------------- 4. phòng thủ

func _defense() -> void:
    var r: Node3D
    r = _root("shield_dome", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.4, "fade_time": 0.3})
    r.add_child(_mi(_sphere(2.0, 24, 12, true), _energy({"use_fresnel": true, "intensity": 1.6, "head_fade": 0.01, "edge_soft": 0.01, "noise_scale": 10.0})))
    r.add_child(_mi(_quad(4.2), _rune({"sides": 6, "intensity": 1.4}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
    _save("shield_dome", r, "defense", ["shield", "dome", "barrier", "party", "persistent"], "Vòm khiên bán kính 2 m bảo vệ đồng đội")
    r = _root("barrier_wall", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.5, "fade_time": 0.3})
    r.add_child(_mi(_crescent_wall(100.0, 3.0, 2.6), _energy({"use_fresnel": false, "intensity": 1.8, "head_fade": 0.12}), Transform3D(Basis(), Vector3(0, 0, 2.2))))
    _save("barrier_wall", r, "defense", ["wall", "block", "barrier", "persistent"], "Tường chắn cong phía trước 100°")
    r = _root("parry_glyph", {"lifetime": 0.35, "grow_time": 0.06, "start_scale": 0.5, "end_scale": 1.15, "fade_start": 0.4})
    r.add_child(_mi(_quad(1.8, true), _rune({"sides": 6, "intensity": 3.0, "spin": 3.0}), Transform3D(Basis(), Vector3(0, 1.1, -0.7))))
    _save("parry_glyph", r, "defense", ["parry", "counter", "block", "guard"], "Ấn đỡ đòn lục giác dựng trước mặt")
    r = _root("guard_stance_aura", {"lifetime": 0.0, "grow_time": 0.2, "fade_time": 0.25})
    r.add_child(_mi(_band(0.9, 0.9, 2.2, 6), _energy({"intensity": 1.2, "head_fade": 0.01, "scroll_speed": 0.6}), Transform3D.IDENTITY, "Hex"))
    r.add_child(_mi(_quad(2.4), _rune({"sides": 6, "intensity": 1.6, "spin": 0.2}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
    _save("guard_stance_aura", r, "stance", ["stance", "guard", "tank", "persistent"], "Tư thế thủ: lăng trụ lục giác quanh người")
    r = _root("totem_ward", {"lifetime": 0.0, "grow_time": 0.25, "start_scale": 1.0, "appear_from_progress": true, "fade_time": 0.4})
    var totem := _merge([
        [_cyl(0.32, 0.5, 8), Transform3D(Basis(), Vector3(0, 0.25, 0)), Color(0.55, 0.38, 0.24)],
        [_cyl(0.28, 0.55, 8), Transform3D(Basis(), Vector3(0, 0.78, 0)), Color(0.7, 0.5, 0.3)],
        [_cyl(0.3, 0.5, 8), Transform3D(Basis(), Vector3(0, 1.3, 0)), Color(0.62, 0.42, 0.26)],
        [_box(Vector3(1.1, 0.12, 0.2)), Transform3D(Basis(), Vector3(0, 1.25, 0)), Color(0.5, 0.33, 0.2)],
        [_box(Vector3(0.12, 0.12, 0.05)), Transform3D(Basis(), Vector3(-0.1, 0.85, -0.28)), Color(0.15, 0.1, 0.08)],
        [_box(Vector3(0.12, 0.12, 0.05)), Transform3D(Basis(), Vector3(0.1, 0.85, -0.28)), Color(0.15, 0.1, 0.08)],
        [_cone(0.36, 0.45, 8), Transform3D(Basis(), Vector3(0, 1.78, 0)), Color(0.45, 0.3, 0.18)],
    ])
    r.add_child(_mi(totem, _crystal(Color(1, 1, 1), 2.1, {"use_vertex_color": true, "glow": 1.0}), Transform3D.IDENTITY, "Totem"))
    r.add_child(_mi(_sphere(0.16, 10, 6), _energy({"intensity": 4.0, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D(Basis(), Vector3(0, 2.15, 0)), "Gem"))
    r.add_child(_mi(_quad(3.6), _rune({"sides": 4, "intensity": 1.0, "fill": 0.2}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Area"))
    _save("totem_ward", r, "summon", ["totem", "ward", "heal", "buff", "taunt", "persistent"], "Cột totem gỗ có ngọc + vùng tác dụng")
    r = _root("trap_jaws", {"lifetime": 0.0, "grow_time": 0.15, "start_scale": 0.6, "fade_time": 0.25})
    var jaws: Array = [[_torus(0.4, 0.5, 20, 4), Transform3D(Basis(), Vector3(0, 0.05, 0)), Color(0.45, 0.45, 0.5)]]
    for i in 12:
        var a := TAU * i / 12.0
        jaws.append([_cone(0.06, 0.24, 4), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), deg_to_rad(-35.0)), Vector3(cos(a) * 0.45, 0.14, sin(a) * 0.45)), Color(0.8, 0.8, 0.85)])
    r.add_child(_mi(_merge(jaws), _crystal(Color(1, 1, 1), 1.0, {"use_vertex_color": true, "glow": 1.2})))
    r.add_child(_mi(_quad(1.6), _rune({"sides": 3, "intensity": 0.9}), Transform3D(Basis(), Vector3(0, 0.03, 0)), "Hint"))
    _save("trap_jaws", r, "trap", ["trap", "root", "snare", "persistent"], "Bẫy hàm sắt (giữ chân)")
    r = _root("trap_rune", {"lifetime": 0.0, "grow_time": 0.2, "fade_time": 0.25, "spin_speed": 0.5})
    r.add_child(_mi(_quad(1.8), _rune({"sides": 3, "glyphs": 9.0, "intensity": 1.6})))
    r.add_child(_mi(_cone(0.18, 0.35, 3), _crystal(Color(0.9, 0.9, 1.0), 1.0, {"glow": 2.5}), Transform3D(Basis(), Vector3(0, 0.25, 0)), "Core"))
    _save("trap_rune", r, "trap", ["trap", "mine", "explode", "persistent"], "Bẫy phù văn tam giác (nổ khi giẫm)")

func _crescent_wall(arc_deg: float, radius: float, height: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var seg := 24
    var half := deg_to_rad(arc_deg) * 0.5
    for i in seg:
        var u0 := float(i) / seg
        var u1 := float(i + 1) / seg
        var a0 := -half + u0 * half * 2.0
        var a1 := -half + u1 * half * 2.0
        var p0 := Vector3(sin(a0), 0, -cos(a0)) * radius
        var p1 := Vector3(sin(a1), 0, -cos(a1)) * radius
        var verts := [[p0, Vector2(u0, 0)], [p1, Vector2(u1, 0)], [p0 + Vector3.UP * height, Vector2(u0, 1)], [p1 + Vector3.UP * height, Vector2(u1, 1)]]
        for idx: int in [0, 1, 2, 1, 3, 2]:
            st.set_normal(-p0.normalized())
            st.set_uv(verts[idx][1])
            st.add_vertex(verts[idx][0])
    return st.commit()

# ---------------------------------------------------------------- 5. triệu hồi linh thể (mesh thủ tục; thú thật dùng SkillFxKit.spirit)

func _summons() -> void:
    var r: Node3D
    r = _root("summon_wisp", {"lifetime": 0.0, "grow_time": 0.2, "start_scale": 0.2, "bob_amplitude": 0.15, "fade_time": 0.3})
    r.add_child(_mi(_sphere(0.22, 12, 8), _energy({"use_fresnel": true, "intensity": 3.0, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D(Basis(), Vector3(0, 1.6, 0)), "Body"))
    r.add_child(_mi(_band(0.2, 0.0, 0.7, 10), _energy({"intensity": 2.0, "head_fade": 0.01}), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.55, 0)), "Tail"))
    for i in 3:
        var a := TAU * i / 3.0
        r.add_child(_mi(_sphere(0.06, 6, 4), _energy({"intensity": 3.0, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D(Basis(), Vector3(cos(a) * 0.4, 1.6, sin(a) * 0.4)), "Mote%d" % i))
    _save("summon_wisp", r, "summon", ["wisp", "spirit", "familiar", "heal", "persistent"], "Tinh linh nhỏ lơ lửng (đồng hành bắn phép/hồi máu)")
    r = _root("summon_golem_core", {"lifetime": 0.0, "grow_time": 0.35, "appear_from_progress": true, "fade_time": 0.4})
    var golem := _merge([
        [_rock(0.55, 0.15), Transform3D(Basis(), Vector3(0, 1.1, 0)), Color(0.7, 0.62, 0.55)],
        [_rock(0.3, 0.2), Transform3D(Basis(), Vector3(0, 1.85, 0)), Color(0.65, 0.58, 0.5)],
        [_rock(0.26, 0.2), Transform3D(Basis(), Vector3(-0.75, 1.2, 0)), Color(0.6, 0.55, 0.5)],
        [_rock(0.26, 0.2), Transform3D(Basis(), Vector3(0.75, 1.2, 0)), Color(0.6, 0.55, 0.5)],
        [_rock(0.24, 0.2), Transform3D(Basis(), Vector3(-0.3, 0.35, 0)), Color(0.55, 0.5, 0.45)],
        [_rock(0.24, 0.2), Transform3D(Basis(), Vector3(0.3, 0.35, 0)), Color(0.55, 0.5, 0.45)],
    ])
    r.add_child(_mi(golem, _crystal(Color(1, 1, 1), 2.3, {"use_vertex_color": true, "glow": 1.4}), Transform3D.IDENTITY, "Body"))
    r.add_child(_mi(_sphere(0.14, 8, 6), _energy({"intensity": 4.0, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D(Basis(), Vector3(0, 1.15, -0.45)), "Core"))
    _save("summon_golem_core", r, "summon", ["golem", "earth", "summon", "taunt", "persistent"], "Người đá triệu hồi (khiêu khích/chịu đòn)")

# ---------------------------------------------------------------- 6. vùng duy trì & aura

func _zones_auras() -> void:
    var r: Node3D
    var zones := {
        "zone_poison": [5, ["poison", "dot", "wood", "dark"], "Vùng độc sủi bọt", 0.4],
        "zone_fire": [6, ["fire", "burn", "dot"], "Vùng lửa cháy", 1.2],
        "zone_frost": [6, ["frost", "slow", "water"], "Vùng băng giá làm chậm", 0.3],
        "zone_holy": [8, ["holy", "heal", "light", "regen"], "Vùng thánh quang hồi máu", 0.5],
        "zone_shadow": [3, ["dark", "curse", "weaken"], "Vùng bóng tối suy yếu", 0.7],
        "zone_storm": [4, ["electric", "lightning", "stun"], "Vùng tĩnh điện chập chờn", 2.5],
    }
    for id: String in zones:
        var z: Array = zones[id]
        r = _root(id, {"lifetime": 0.0, "grow_time": 0.3, "start_scale": 0.3, "fade_time": 0.4})
        r.add_child(_mi(_quad(5.0), _rune({"sides": z[0], "intensity": 1.2, "fill": 0.32, "spin": 0.15}), Transform3D(Basis(), Vector3(0, 0.04, 0)), "Floor"))
        r.add_child(_mi(_band(2.4, 2.2, 0.9, 40), _energy({"intensity": 1.3, "head_fade": 0.01, "scroll_speed": float(z[3]), "noise_scale": 10.0}), Transform3D.IDENTITY, "Edge"))
        if id == "zone_frost":
            var ice: Array = []
            for i in 10:
                var a := TAU * i / 10.0
                ice.append([_cone(0.12, 0.5, 4), Transform3D(Basis(), Vector3(cos(a) * 2.2, 0.22, sin(a) * 2.2))])
            r.add_child(_mi(_merge(ice), _crystal(Color(0.75, 0.92, 1.0), 0.6, {"glow": 2.0}), Transform3D.IDENTITY, "Ice"))
        elif id == "zone_fire" or id == "zone_poison":
            var mm := MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            mm.mesh = _band(0.18, 0.0, 0.9, 8) if id == "zone_fire" else _sphere(0.12, 8, 5)
            mm.instance_count = 12
            for i in 12:
                var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.0
                mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.7 + _rng.randf() * 0.8)), Vector3(p.x, 0.05 + _rng.randf() * 0.2, p.y)))
            var mmi := MultiMeshInstance3D.new()
            mmi.name = "Puffs"
            mmi.multimesh = mm
            mmi.material_override = _energy({"intensity": 2.2, "head_fade": 0.01, "scroll_speed": 3.0, "use_fresnel": id == "zone_poison", "edge_soft": 0.2})
            r.add_child(mmi)
        _save(id, r, "zone", z[1] + ["zone", "persistent"], z[2] + " bán kính 2.4 m")
    var auras := {
        "aura_flame": [["stance", "rage", "fire", "berserk"], "Hào quang lửa (cuồng nộ)", 0.9, 2.6, 0.0],
        "aura_wind": [["stance", "speed", "wind", "evasion"], "Hào quang gió xoáy (tốc độ)", 0.8, 2.0, 3.0],
        "aura_holy": [["buff", "holy", "light", "ascend"], "Hào quang thánh (thăng cấp/chuyển chức)", 1.0, 3.2, 0.0],
        "aura_shadow": [["stance", "stealth", "dark", "assassin"], "Hào quang bóng tối (ẩn thân)", 0.75, 2.2, -1.5],
    }
    for id: String in auras:
        var a: Array = auras[id]
        r = _root(id, {"lifetime": 0.0, "grow_time": 0.3, "start_scale": 0.6, "fade_time": 0.35, "spin_speed": float(a[4])})
        r.add_child(_mi(_band(float(a[2]), float(a[2]) * 0.55, float(a[3]), 24, 1.5 if id == "aura_wind" else 0.0), _energy({"intensity": 1.3, "head_fade": 0.01, "scroll_speed": 2.2, "noise_scale": 8.0}), Transform3D.IDENTITY, "Body"))
        r.add_child(_mi(_crescent(360.0, float(a[2]) * 0.8, float(a[2]) * 1.25, 40, false), _energy({"intensity": 1.6, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 0.05, 0)), "Floor"))
        if id == "aura_wind":
            r.add_child(_mi(_spiral(2.5, 0.9, 0.6, 2.2, 0.12), _energy({"intensity": 2.4}), Transform3D.IDENTITY, "Streak"))
        _save(id, r, "stance", a[0] + ["aura", "persistent"], a[1])
    r = _root("heal_bloom", {"lifetime": 1.1, "grow_time": 0.3, "start_scale": 0.2, "fade_start": 0.55, "rise_speed": 0.5, "spin_speed": 1.2})
    var petals: Array = []
    for i in 8:
        var ang := TAU * i / 8.0
        var b := Basis(Vector3.UP, -ang) * Basis(Vector3.RIGHT, deg_to_rad(-55.0))
        petals.append([_sphere(0.35, 8, 5), Transform3D(b.scaled(Vector3(0.45, 0.08, 1.0)), Vector3(cos(ang) * 0.4, 0.2, sin(ang) * 0.4))])
    r.add_child(_mi(_merge(petals, false), _energy({"use_fresnel": true, "intensity": 2.2, "head_fade": 0.01, "edge_soft": 0.01}), Transform3D.IDENTITY, "Petals"))
    r.add_child(_mi(_crescent(360.0, 0.7, 0.95, 32, false), _energy({"intensity": 2.2, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, 0.1, 0)), "Ring"))
    _save("heal_bloom", r, "buff", ["heal", "bloom", "wood", "regen"], "Đoá hoa ánh sáng nở dưới chân (hồi máu)")
    r = _root("buff_rise", {"lifetime": 0.9, "grow_time": 0.1, "fade_start": 0.5, "rise_speed": 1.6})
    for i in 3:
        r.add_child(_mi(_crescent(360.0, 0.75 - i * 0.12, 0.9 - i * 0.12, 32, false), _energy({"intensity": 2.4, "head_fade": 0.01}), Transform3D(Basis(), Vector3(0, i * 0.45, 0)), "Ring%d" % i))
    _save("buff_rise", r, "buff", ["buff", "empower", "level_up"], "3 vòng sáng bay lên (cường hoá)")
    r = _root("mark_glyph", {"lifetime": 0.0, "grow_time": 0.15, "start_scale": 0.3, "billboard": true, "bob_amplitude": 0.05, "fade_time": 0.2})
    r.add_child(_mi(_quad(0.7, true), _rune({"sides": 3, "glyphs": 3.0, "intensity": 2.6, "spin": 1.5, "fill": 0.3}), Transform3D(Basis(), Vector3(0, 0, 0))))
    _save("mark_glyph", r, "status", ["mark", "brand", "debuff", "element_mark", "persistent"], "Ấn đánh dấu lơ lửng trên đầu mục tiêu (luôn quay về camera)")
    r = _root("chain_beam_link", {"lifetime": 0.0, "grow_time": 0.05, "fade_time": 0.15})
    r.add_child(_mi(_band(0.07, 0.07, 1.0, 8), _energy({"intensity": 3.0, "head_fade": 0.01, "scroll_speed": 6.0, "noise_scale": 12.0}), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3.ZERO)))
    _save("chain_beam_link", r, "link", ["link", "tether", "drain", "chain", "persistent"], "Dây năng lượng dài 1 m theo -Z (scale.z = khoảng cách) — hút máu, liên kết")
