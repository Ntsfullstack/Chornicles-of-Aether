extends RefCounted

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const DIR := "res://assets/custom/environment/river/"
const MASK_RECT := Rect2(-25.0, -125.0, 50.0, 42.0)
const MASK_W := 128
const MASK_H := 108
const SHADOW_DIR := Vector2(0.39, -0.68)
const NUDGES := [Vector2.ZERO, Vector2(1.4, 0.4), Vector2(-1.4, 0.4), Vector2(0.4, 1.2), Vector2(-1.8, -0.6)]
const ROCK_NUDGES := [Vector2.ZERO, Vector2(1.4, 0.4), Vector2(-1.4, 0.4), Vector2(0.4, 1.2), Vector2(-1.8, -0.6), Vector2(0.0, 1.9), Vector2(2.2, 1.1), Vector2(-2.2, 1.1)]
const SPECS := {
    "alder":    {"file": "alder.glb",    "wind": 0.003, "wrap": 0.55, "fade": 54.0, "occ": true,  "ao_r": 1.45, "ao_s": 0.41, "sink": -0.16, "tint": "#AACAAC"},
    "sapling":  {"file": "sapling.glb",  "wind": 0.007, "wrap": 0.55, "fade": 54.0, "occ": true,  "ao_r": 1.02, "ao_s": 0.34, "sink": -0.12, "tint": "#AACAAC"},
    "shrub":    {"file": "shrub.glb",    "wind": 0.014, "wrap": 0.50, "fade": 50.0, "occ": false, "ao_r": 1.15, "ao_s": 0.42, "sink": -0.07, "tint": "#AACAAC"},
    "sedge":    {"file": "sedge.glb",    "wind": 0.055, "wrap": 0.48, "fade": 38.0, "occ": false, "ao_r": 0.0,  "ao_s": 0.0,  "sink": -0.04, "tint": "#CADAA9"},
    "bells":    {"file": "bells.glb",    "wind": 0.045, "wrap": 0.52, "fade": 38.0, "occ": false, "ao_r": 0.0,  "ao_s": 0.0,  "sink": -0.04},
    "shelf":    {"file": "shelf.glb",    "wind": 0.0,   "wrap": 0.35, "fade": 54.0, "occ": false, "ao_r": 1.75, "ao_s": 0.50, "sink": -0.18, "tint": "#C5BFAF"},
    "outcrop":  {"file": "outcrop.glb",  "wind": 0.0,   "wrap": 0.35, "fade": 56.0, "occ": false, "ao_r": 2.05, "ao_s": 0.55, "sink": -0.24, "tint": "#C5BFAF"},
    "buttress": {"file": "buttress.glb", "wind": 0.0,   "wrap": 0.35, "fade": 60.0, "occ": false, "ao_r": 3.0,  "ao_s": 0.56, "sink": -0.34, "tint": "#C8C1B0"},
    "terrace":  {"file": "terrace.glb",  "wind": 0.0,   "wrap": 0.35, "fade": 58.0, "occ": false, "ao_r": 2.5,  "ao_s": 0.50, "sink": -0.28, "tint": "#C8C1B0"},
    "drift":    {"file": "drift.glb",    "wind": 0.0,   "wrap": 0.30, "fade": 34.0, "occ": false, "ao_r": 0.0,  "ao_s": 0.0,  "sink": -0.03},
}
# [crown_radius, crown_height, strength, lobe_count, root_ao_r, root_ao_s]
const CANOPY_SHADE := {
    "alder":   [2.9, 2.7, 0.44, 5, 0.0,  0.0],
    "sapling": [2.0, 1.9, 0.36, 4, 0.0,  0.0],
    "oak_a":   [3.5, 2.9, 0.58, 5, 1.05, 0.36],
    "oak_b":   [3.5, 3.0, 0.57, 5, 1.10, 0.36],
    "oak_c":   [3.5, 3.0, 0.59, 5, 1.15, 0.37],
    "willow":  [3.6, 2.8, 0.43, 6, 1.20, 0.31],
    "blossom": [3.0, 2.9, 0.35, 5, 1.00, 0.27],
    "twisted": [5.6, 5.0, 0.43, 5, 1.90, 0.31],
    "pine_a":  [2.2, 3.1, 0.46, 4, 0.95, 0.31],
    "pine_b":  [2.2, 2.9, 0.44, 4, 0.90, 0.29],
}
const LEDGES := [[-18.2, -1.0, 1.05], [-12.4, -1.0, 0.0], [-5.8, -1.0, 0.92], [-16.8, 1.0, 1.02], [-10.2, 1.0, 0.94], [-4.8, 1.0, 0.86], [5.2, -1.0, 0.90], [11.6, -1.0, 0.0], [17.5, -1.0, 0.98], [6.8, 1.0, 0.92], [12.8, 1.0, 1.00], [19.0, 1.0, 0.95]]
const OUTCROPS := [[-19.8, -1.0, 1.6, 1.05], [-14.6, -1.0, 1.9, 0.96], [-8.0, -1.0, 1.3, 0.90], [-18.6, 1.0, 1.8, 0.98], [-6.6, 1.0, 1.2, 0.88], [7.6, -1.0, 1.4, 0.94], [13.8, -1.0, 2.1, 1.08], [19.4, -1.0, 1.7, 0.95], [8.8, 1.0, 1.1, 0.90], [15.4, 1.0, 1.2, 0.94]]
const TREES := [["alder", -18.6, -1.0, 3.2, 1.04], ["alder", -11.4, -1.0, 2.7, 0.95], ["sapling", -15.0, -1.0, 2.4, 1.00], ["sapling", -10.8, 1.0, 2.3, 0.96], ["alder", -19.2, 1.0, 2.8, 0.98], ["alder", 10.6, -1.0, 2.9, 1.02], ["alder", 17.8, -1.0, 3.3, 1.06], ["sapling", 14.2, -1.0, 2.4, 0.98], ["sapling", 20.2, -1.0, 2.2, 0.92], ["sapling", 10.4, 1.0, 1.7, 0.92], ["alder", 14.5, 1.0, 2.0, 0.92]]
const POCKETS := [[-5.4, -1.0], [-7.4, 1.0], [-4.6, 1.0], [5.0, -1.0], [6.4, 1.0], [9.8, 1.0], [-13.0, 1.0], [16.2, -1.0]]
# [kind, x, side, bank_off, scale, yaw_off] — two asymmetrical north-bank formations framing the bridge
const FORMATIONS := [
    ["buttress", -12.3, -1.0, 5.6, 0.98,  0.24],
    ["terrace",   -9.0, -1.0, 4.5, 0.90,  0.30],
    ["terrace",  -15.6, -1.0, 5.3, 0.88,  0.10],
    ["buttress",  15.8, -1.0, 5.8, 1.04, -0.22],
    ["buttress",  19.2, -1.0, 6.2, 0.85, -0.34],
    ["terrace",   12.8, -1.0, 5.0, 0.94, -0.16],
    ["terrace",   13.8, -1.0, 7.2, 0.88, -0.10],
]

static func in_shade_slice(wx: float, wz: float) -> bool:
    if not MASK_RECT.grow(-1.0).has_point(Vector2(wx, wz)):
        return false
    return absf(wx) <= 23.5 and absf(wz - Layout.stream_z(wx)) <= 15.0

static func build(parent: Node3D, world: WorldData, bounds: Rect2, chunk_size: int,
        scatter: Dictionary, ground_mat: ShaderMaterial, _canopy_range: float = 54.0,
        old_trees: Array = []) -> Dictionary:
    var existing := parent.get_node_or_null("R1RiverGarden")
    if existing != null:
        parent.remove_child(existing)
        existing.queue_free()
    var hpath := Layout.DIR + "heightmap.png"
    var htex := load(hpath) as Texture2D if ResourceLoader.exists(hpath) else null
    var hmap: Image = htex.get_image() if htex != null else null
    var placed := _plan_clusters(_make_context(hmap, bounds, chunk_size, world, scatter))
    var root := Node3D.new(); root.name = "R1RiverGarden"
    var casters: Array = []
    var rock_shadows: Array = []
    var garden_canopies: Array = []
    for kind: String in SPECS:
        var list: Array = placed[kind]; var spec: Dictionary = SPECS[kind]; var path := DIR + str(spec.file)
        if kind == "alder" and ResourceLoader.exists(DIR + "hero_alder.glb"):
            path = DIR + "hero_alder.glb"
        if list.is_empty() or not ResourceLoader.exists(path):
            continue
        var node := _make_multimesh(kind, path, spec, list)
        if node != null:
            root.add_child(node)
            var is_canopy := kind == "alder" or kind == "sapling"
            var is_rock := kind == "buttress" or kind == "terrace"
            if float(spec.ao_r) > 0.0:
                for xf: Transform3D in list:
                    var rad := float(spec.ao_r) * xf.basis.get_scale().x
                    casters.append(Vector4(xf.origin.x, xf.origin.z, rad, float(spec.ao_s)))
                    if is_rock:
                        rock_shadows.append(Vector4(xf.origin.x, xf.origin.z, rad, 0.25 if kind == "buttress" else 0.19))
            if is_canopy:
                for xf: Transform3D in list:
                    garden_canopies.append({"kind": kind, "x": xf.origin.x, "z": xf.origin.z, "scale": xf.basis.get_scale().x, "yaw": xf.basis.get_euler().y})
    _build_poi_understory(root, hmap, bounds, chunk_size, world, scatter)
    if root.get_child_count() > 0:
        parent.add_child(root)
    else:
        root.free()
    var state := {"base_buf": _build_base_mask(hmap, bounds, casters, rock_shadows), "garden_canopies": garden_canopies}
    ground_mat.set_shader_parameter("river_garden_enabled", true)
    ground_mat.set_shader_parameter("river_garden_rect", Vector4(MASK_RECT.position.x, MASK_RECT.position.y, MASK_RECT.size.x, MASK_RECT.size.y))
    refresh_ground_mask(state, ground_mat, old_trees)
    return state

static func refresh_ground_mask(state: Dictionary, ground_mat: ShaderMaterial, old_trees: Array = []) -> void:
    if state.is_empty() or ground_mat == null:
        return
    var base_buf: PackedByteArray = state.get("base_buf", PackedByteArray())
    if base_buf.is_empty():
        return
    var buf := base_buf.duplicate()
    var canopies: Array = (state.get("garden_canopies", []) as Array).duplicate()
    canopies.append_array(old_trees)
    _bake_canopy_shade(buf, canopies)
    ground_mat.set_shader_parameter("river_garden_mask",
        ImageTexture.create_from_image(Image.create_from_data(MASK_W, MASK_H, false, Image.FORMAT_RGBA8, buf)))

static func _plan_clusters(ctx: Dictionary) -> Dictionary:
    var rng: RandomNumberGenerator = ctx.rng; var placed: Dictionary = {}
    for k: String in SPECS:
        placed[k] = []
    for s: Array in LEDGES:
        var x := float(s[0]); var side := float(s[1])
        if float(s[2]) > 0.0:
            var yaw := -atan2(0.26 + 0.186 * cos(x * 0.093), 1.0) + (0.0 if side < 0.0 else PI) + rng.randf_range(-0.26, 0.26)
            _place(placed, ctx, "shelf", x, side, -0.15, float(s[2]), yaw, true)
        _burst(placed, ctx, "sedge", 5, x, side, 2.3, 0.05, 1.55, 0.82, 1.25)
        _burst(placed, ctx, "drift", 2, x, side, 1.9, 0.15, 1.15, 0.75, 1.18)
    for o: Array in OUTCROPS:
        var x := float(o[0]); var side := float(o[1]); var off := float(o[2])
        _place(placed, ctx, "outcrop", x, side, off, float(o[3]), rng.randf() * TAU, false)
        _burst(placed, ctx, "shrub", 2, x, side, 2.4, off + 0.4, off + 2.1, 0.82, 1.22)
        _burst(placed, ctx, "bells", 4, x, side, 2.6, 0.65, 2.8, 0.84, 1.24)
    for t: Array in TREES:
        var x := float(t[1]); var side := float(t[2]); var off := float(t[3])
        _place(placed, ctx, str(t[0]), x, side, off, float(t[4]), rng.randf() * TAU, false)
        _burst(placed, ctx, "shrub", 1, x, side, 1.8, off - 0.9, off + 1.1, 0.85, 1.15)
    for f: Array in POCKETS:
        _burst(placed, ctx, "bells", 3, float(f[0]), float(f[1]), 1.7, 0.55, 2.3, 0.82, 1.22)
        _burst(placed, ctx, "sedge", 1, float(f[0]), float(f[1]), 1.4, 0.05, 1.1, 0.85, 1.25)
    for r: Array in FORMATIONS:
        var x := float(r[1]); var side := float(r[2])
        var yaw := -atan2(0.26 + 0.186 * cos(x * 0.093), 1.0) + float(r[5])
        _place(placed, ctx, str(r[0]), x, side, float(r[3]), float(r[4]), yaw, false)
    # Low, broken planting along the exposed shoulder between the falls and trail.
    # Append after the seeded layout so existing rocks and trees stay put.
    _place(placed, ctx, "shrub", -3.6, -1.0, 4.2, 1.32, 0.8, false, true)
    _place(placed, ctx, "shrub", -2.6, -1.0, 4.9, 0.98, 2.4, false, true)
    for i in 9:
        var x := rng.randf_range(-3.7, -2.25)
        var off := 3.3 + (x + 3.0) * 0.68 + rng.randf_range(-0.6, 0.6)
        _place(placed, ctx, "sedge" if i % 2 else "bells", x, -1.0, off,
                rng.randf_range(0.95, 1.36), rng.randf() * TAU, false, true)
    return placed

static func _burst(placed: Dictionary, ctx: Dictionary, kind: String, count: int, x: float,
        side: float, dx: float, d0: float, d1: float, s0: float, s1: float) -> void:
    var rng: RandomNumberGenerator = ctx.rng
    for _i in count:
        _place(placed, ctx, kind, x + rng.randf_range(-dx, dx), side, rng.randf_range(d0, d1), rng.randf_range(s0, s1), rng.randf() * TAU, false)

static func _place(placed: Dictionary, ctx: Dictionary, kind: String, x: float, side: float,
        bank_off: float, sc: float, yaw: float, water_edge: bool, shoulder: bool = false) -> void:
    var is_tree := kind == "alder" or kind == "sapling"
    var is_rock := kind == "buttress" or kind == "terrace"
    var road_r := 4.5 if is_rock else (3.9 if is_tree else (3.1 if kind in ["outcrop", "shelf", "shrub"] else 2.2))
    var trunk_r := 2.6 if is_rock else (3.1 if is_tree else (1.9 if kind in ["outcrop", "shelf", "shrub"] else 0.9))
    var min_x := 8.0 if is_rock else (9.1 if is_tree else 4.0)
    var hmap: Image = ctx.hmap; var bounds: Rect2 = ctx.bounds; var rng: RandomNumberGenerator = ctx.rng
    var nudges: Array = ROCK_NUDGES if is_rock else NUDGES
    if shoulder:
        # Beyond the bridge deck, still enforce the trail, trunk and POI clearances.
        min_x = 2.2
        nudges = [Vector2.ZERO]
    for n: Vector2 in nudges:
        var px := clampf(x + n.x, -20.8, 20.8)
        if absf(px) < min_x or absf(px) > 21.0:
            continue
        var pz := Layout.stream_z(px) + side * (_shore_d(hmap, bounds, px, side) + (bank_off if water_edge else bank_off + n.y))
        var pos2 := Vector2(px, pz)
        if not _is_clear(pos2, ctx, road_r, trunk_r, is_tree or is_rock):
            continue
        if is_rock and not _clear_of_garden(pos2, placed, kind, sc):
            continue
        var h := Layout.baked_height(hmap, pos2 - bounds.position) if hmap != null else Layout.WATER_Y + 0.5
        if is_rock and hmap != null:
            h = minf(h, Layout.baked_height(hmap, Vector2(px, pz - side * 1.0) - bounds.position))
        if not water_edge and h < Layout.WATER_Y + (0.35 if (is_tree or is_rock) else (-0.08 if kind == "sedge" else 0.08)):
            continue
        var y := (minf(h, Layout.WATER_Y + 0.08) if water_edge else h) + float(SPECS[kind].sink)
        var tilt := 0.03 if (is_tree or is_rock) else (0.08 if water_edge else 0.06)
        (placed[kind] as Array).append(Transform3D(Basis(Vector3.UP, yaw).rotated(Vector3.RIGHT, rng.randf_range(-tilt, tilt)).scaled(Vector3.ONE * sc), Vector3(px, y, pz)))
        return

static func _clear_of_garden(p: Vector2, placed: Dictionary, kind: String, sc: float) -> bool:
    var tree_r := 2.65 * sc
    for tk: String in ["alder", "sapling"]:
        for xf: Transform3D in placed.get(tk, []):
            if p.distance_to(Vector2(xf.origin.x, xf.origin.z)) < tree_r:
                return false
    for xf: Transform3D in placed.get(kind, []):
        if p.distance_to(Vector2(xf.origin.x, xf.origin.z)) < 2.2:
            return false
    return true

static func _make_context(hmap: Image, bounds: Rect2, chunk_size: int, world: WorldData, scatter: Dictionary) -> Dictionary:
    var rng := RandomNumberGenerator.new(); rng.seed = 4107
    var road: Array = []; var trail := world.trail(Layout.ID)
    for i in trail.size() - 1:
        var a := world.poi_position(trail[i]); var b := world.poi_position(trail[i + 1])
        if a.is_finite() and b.is_finite():
            road.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
    var blockers: Array = [Vector3(4.6, -97.6, 1.8), Vector3(-7.8, -97.8, 2.0), Vector3(7.4, -111.8, 1.8)]
    for poi: Dictionary in world.region_pois(Layout.ID):
        var p: Array = poi.get("pos", [])
        if p.size() >= 3 and not (str(poi.get("id", "")) in ["forest_bridge", "bridge_south", "bridge_north"]):
            blockers.append(Vector3(float(p[0]), float(p[2]), maxf(float(poi.get("clearing", 0.0)) * 0.85, maxf(float(poi.get("radius", 0.0)), 3.2))))
    var trunks: Array = []
    var min_c := Vector2i(((MASK_RECT.position - bounds.position) / float(chunk_size)).floor())
    var max_c := Vector2i(((MASK_RECT.end - bounds.position) / float(chunk_size)).floor())
    for cz in range(min_c.y, max_c.y + 1):
        for cx in range(min_c.x, max_c.x + 1):
            var plants: Dictionary = scatter.get(Scatter.key(Vector2i(cx, cz)), {})
            var org := bounds.position + Vector2(cx * chunk_size, cz * chunk_size)
            for sp: Dictionary in Scatter.SPECIES:
                if float(sp.get("trunk", 0.0)) > 0.0:
                    for pt: Array in plants.get(str(sp.id), []):
                        var pos := Vector2(org.x + float(pt[0]), org.y + float(pt[2]))
                        if MASK_RECT.has_point(pos):
                            trunks.append(pos)
    return {"hmap": hmap, "bounds": bounds, "road": road, "blockers": blockers, "trunks": trunks, "rng": rng}

static func _shore_d(hmap: Image, bounds: Rect2, x: float, side: float) -> float:
    if hmap == null:
        return 3.6
    var sz := Layout.stream_z(x)
    for step in range(3, 24):
        if Layout.baked_height(hmap, Vector2(x, sz + side * float(step) * 0.35) - bounds.position) >= Layout.WATER_Y + 0.02:
            return float(step) * 0.35
    return 4.0

static func _is_clear(p: Vector2, ctx: Dictionary, road_r: float, trunk_r: float, strict_poi: bool) -> bool:
    for seg: Array in ctx.road:
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < road_r:
            return false
    for b: Vector3 in ctx.blockers:
        if p.distance_to(Vector2(b.x, b.y)) < (b.z if strict_poi else minf(b.z, 3.0)):
            return false
    for t: Vector2 in ctx.trunks:
        if p.distance_to(t) < trunk_r:
            return false
    return true

static func _make_multimesh(kind: String, path: String, spec: Dictionary,
        transforms: Array, node_name: String = "", tint_mul: Color = Color.WHITE) -> MultiMeshInstance3D:
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var root := scene.instantiate()
    var found := root.find_children("*", "MeshInstance3D", true, false)
    var src := root as MeshInstance3D if root is MeshInstance3D else (found.front() as MeshInstance3D if not found.is_empty() else null)
    if src == null or src.mesh == null:
        root.free(); return null
    var local := Transform3D.IDENTITY; var cur: Node = src
    while cur != null and cur != root:
        if cur is Node3D:
            local = (cur as Node3D).transform * local
        cur = cur.get_parent()
    var mesh := src.mesh.duplicate() as Mesh
    var fade := float(spec.fade)
    var tint := (Color(str(spec.tint)) if spec.has("tint") else Color.WHITE) * tint_mul
    for s in mesh.get_surface_count():
        var orig := src.get_active_material(s) as StandardMaterial3D
        var mat := ShaderMaterial.new(); mat.shader = VEGETATION
        var params := {"use_vertex_color": true, "sun_wrap": float(spec.wrap), "fade_distance": fade,
            "occlude": bool(spec.occ), "wind": float(spec.wind), "color": (orig.albedo_color if orig != null else Color.WHITE) * tint}
        for k: String in params:
            mat.set_shader_parameter(k, params[k])
        if orig != null and orig.albedo_texture != null:
            mat.set_shader_parameter("textured", true); mat.set_shader_parameter("albedo", orig.albedo_texture)
            mat.set_shader_parameter("alpha_cutout", orig.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
        mesh.surface_set_material(s, mat)
    root.free()
    var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = transforms.size()
    var aabb := AABB()
    for i in transforms.size():
        var xf := (transforms[i] as Transform3D) * local
        mm.set_instance_transform(i, xf)
        aabb = (xf * mesh.get_aabb()) if i == 0 else aabb.merge(xf * mesh.get_aabb())
    mm.custom_aabb = aabb.grow(0.35)
    var node := MultiMeshInstance3D.new()
    node.name = ("River_" + kind) if node_name.is_empty() else node_name
    node.multimesh = mm; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = fade + aabb.size.length() * 0.5; node.visibility_range_end_margin = 3.0
    return node

static func _build_poi_understory(root: Node3D, hmap: Image, bounds: Rect2, chunk_size: int,
        world: WorldData, scatter: Dictionary) -> void:
    if world == null:
        return
    var spath := Layout.DIR + "splat.png"
    var stex := load(spath) as Texture2D if ResourceLoader.exists(spath) else null
    var splat: Image = stex.get_image() if stex != null else null
    if splat != null and splat.is_compressed() and splat.decompress() != OK:
        splat = null

    var road: Array = []
    var trail := world.trail(Layout.ID)
    for i in trail.size() - 1:
        var a := world.poi_position(trail[i]); var b := world.poi_position(trail[i + 1])
        if a.is_finite() and b.is_finite():
            road.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
    var spawn_blockers: Array = []
    for poi: Dictionary in world.region_pois(Layout.ID):
        var p: Array = poi.get("pos", [])
        var ptype := str(poi.get("type", ""))
        if p.size() >= 3 and (ptype == "spawn_zone" or ptype == "wildlife"):
            spawn_blockers.append(Vector3(float(p[0]), float(p[2]), maxf(float(poi.get("radius", 0.0)) + 1.4, 2.8)))

    # Each POI uses at most 3 asset kinds -> max 2-3 extra draws per visible POI.
    var poi_plans := [
        {
            "id": "meteor_crater", "tag": "Meteor", "seed": 7319, "tint": Color("#DDEAE0"),
            "kinds": ["shrub", "sedge", "bells"],
            "clear": [Vector3(0.0, 0.0, 6.4), Vector3(2.0, -4.0, 4.0), Vector3(-9.2, 4.5, 2.4), Vector3(8.8, 5.2, 2.2)],
            "pockets": [
                [Vector2(-6.2, -7.2), "shrub", 1, "sedge", 3, "bells", 2],
                [Vector2(-1.4, -9.8), "shrub", 1, "sedge", 3, "bells", 3],
                [Vector2(4.2, -10.4), "shrub", 1, "sedge", 2, "bells", 2],
                [Vector2(8.6, 1.4),   "shrub", 1, "sedge", 3, "bells", 2],
                [Vector2(-5.4, 8.2),  "shrub", 1, "sedge", 3, "bells", 3],
            ],
        },
        {
            "id": "forest_graveyard", "tag": "Graveyard", "seed": 7411, "tint": Color("#BDD0C6"),
            "kinds": ["sedge", "drift", "shrub"],
            "clear": [Vector3(0.0, 4.6, 3.8), Vector3(0.0, 0.5, 4.2), Vector3(5.4, -6.8, 3.8),
                Vector3(-5.5, 3.6, 3.6), Vector3(5.5, 3.6, 3.6), Vector3(-9.4, 8.0, 2.2), Vector3(9.4, 8.0, 2.2)],
            "pockets": [
                [Vector2(-10.8, -1.8), "shrub", 1, "sedge", 3, "drift", 2],
                [Vector2(-6.5, 9.8),   "shrub", 1, "sedge", 3, "drift", 1],
                [Vector2(-3.2, -9.4),  "shrub", 1, "sedge", 4, "drift", 2],
                [Vector2(10.6, -7.8),  "shrub", 1, "sedge", 3, "drift", 2],
                [Vector2(11.4, 4.2),   "shrub", 1, "sedge", 3, "drift", 1],
            ],
        },
        {
            "id": "forest_bandit_camp", "tag": "Camp", "seed": 7507, "tint": Color("#D6D0B4"),
            "kinds": ["shrub", "drift", "sedge"],
            "clear": [Vector3(3.2, 0.0, 5.4), Vector3(3.0, -5.6, 3.4), Vector3(8.5, -3.6, 3.4),
                Vector3(8.7, 4.8, 3.4), Vector3(0.0, -4.5, 2.4), Vector3(2.1, -3.0, 2.2), Vector3(5.3, 4.6, 2.2)],
            "pockets": [
                [Vector2(-1.8, -9.8), "shrub", 2, "drift", 2, "sedge", 3],
                [Vector2(5.2, -10.2), "shrub", 1, "drift", 2, "sedge", 3],
                [Vector2(12.6, -5.4), "shrub", 1, "drift", 2, "sedge", 2],
                [Vector2(12.4, 7.2),  "shrub", 2, "drift", 2, "sedge", 3],
                [Vector2(2.6, 8.6),   "shrub", 1, "drift", 2, "sedge", 3],
            ],
        },
        {
            "id": "forest_viewpoint", "tag": "Viewpoint", "seed": 7603, "tint": Color("#EAE3BE"),
            "kinds": ["bells", "sedge", "shrub"],
            "clear": [Vector3(0.0, 0.0, 4.5), Vector3(-2.5, -2.4, 2.8), Vector3(2.8, -1.0, 2.0), Vector3(0.8, 4.6, 4.2)],
            "pockets": [
                [Vector2(-6.6, -3.8), "shrub", 1, "sedge", 3, "bells", 3],
                [Vector2(-6.8, 2.2),  "shrub", 1, "sedge", 3, "bells", 3],
                [Vector2(-2.2, -6.8), "shrub", 1, "sedge", 3, "bells", 4],
                [Vector2(6.8, -2.6),  "shrub", 1, "sedge", 3, "bells", 3],
                [Vector2(-4.4, 6.2),  "bells", 3, "sedge", 3, "bells", 1],
            ],
        },
    ]

    for plan: Dictionary in poi_plans:
        var at3 := world.poi_position(str(plan.id))
        if not at3.is_finite():
            continue
        var at2 := Vector2(at3.x, at3.z)
        var area := Rect2(at2 - Vector2(16.0, 16.0), Vector2(32.0, 32.0))
        var trunks: Array[Vector2] = []
        var min_c := Vector2i(((area.position - bounds.position) / float(chunk_size)).floor())
        var max_c := Vector2i(((area.end - bounds.position) / float(chunk_size)).floor())
        for cz in range(min_c.y, max_c.y + 1):
            for cx in range(min_c.x, max_c.x + 1):
                var plants: Dictionary = scatter.get(Scatter.key(Vector2i(cx, cz)), {})
                var org := bounds.position + Vector2(cx * chunk_size, cz * chunk_size)
                for sp: Dictionary in Scatter.SPECIES:
                    if float(sp.get("trunk", 0.0)) <= 0.0:
                        continue
                    for pt: Array in plants.get(str(sp.id), []):
                        var pos := Vector2(org.x + float(pt[0]), org.y + float(pt[2]))
                        if area.has_point(pos):
                            trunks.append(pos)

        var clears: Array = spawn_blockers.duplicate()
        for c: Vector3 in plan.clear:
            clears.append(Vector3(at2.x + c.x, at2.y + c.y, c.z))

        var rng := RandomNumberGenerator.new()
        rng.seed = int(plan.seed)
        var buckets: Dictionary = {}
        for k: String in plan.kinds:
            buckets[k] = []

        for pkt: Array in plan.pockets:
            var anchor := at2 + (pkt[0] as Vector2)
            for pair_idx in [1, 3, 5]:
                var kind := str(pkt[pair_idx])
                var count := int(pkt[pair_idx + 1])
                if not buckets.has(kind):
                    continue
                var spread := 1.45 if kind == "shrub" else (1.85 if kind == "drift" else 2.25)
                var road_r := 3.4 if kind == "shrub" else 2.5
                var trunk_r := 1.65 if kind == "shrub" else 1.0
                for _i in count:
                    for _try in 5:
                        var ang := rng.randf() * TAU
                        var rad := rng.randf_range(0.15 if kind == "shrub" else 0.45, spread)
                        var p2 := anchor + Vector2(cos(ang), sin(ang)) * rad
                        if not _poi_spot_ok(p2, kind, hmap, splat, bounds, road, clears, trunks, road_r, trunk_r):
                            continue
                        var h := Layout.baked_height(hmap, p2 - bounds.position) if hmap != null else at3.y
                        if hmap != null and (kind == "shrub" or kind == "drift"):
                            h = minf(h, Layout.baked_height(hmap, p2 + Vector2(0.35, 0.35) - bounds.position))
                            h = minf(h, Layout.baked_height(hmap, p2 - Vector2(0.35, 0.35) - bounds.position))
                        var sc := rng.randf_range(0.76, 1.08) if kind == "shrub" else rng.randf_range(0.80, 1.18)
                        var y := h + float(SPECS[kind].sink) - (0.04 if kind == "shrub" else 0.02)
                        var yaw := rng.randf() * TAU
                        var tilt := rng.randf_range(-0.07, 0.07)
                        (buckets[kind] as Array).append(Transform3D(Basis(Vector3.UP, yaw).rotated(Vector3.RIGHT, tilt).scaled(Vector3.ONE * sc), Vector3(p2.x, y, p2.y)))
                        break

        var tint_mul: Color = plan.tint
        for kind: String in plan.kinds:
            var list: Array = buckets[kind]
            var spec: Dictionary = SPECS[kind]
            var path := DIR + str(spec.file)
            if list.is_empty() or not ResourceLoader.exists(path):
                continue
            var node := _make_multimesh(kind, path, spec, list, "POI_%s_%s" % [str(plan.tag), kind], tint_mul)
            if node != null:
                root.add_child(node)

static func _poi_spot_ok(p: Vector2, kind: String, hmap: Image, splat: Image, bounds: Rect2,
        road: Array, clears: Array, trunks: Array[Vector2], road_r: float, trunk_r: float) -> bool:
    if not bounds.grow(-3.0).has_point(p):
        return false
    for seg: Array in road:
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < road_r:
            return false
    for b: Vector3 in clears:
        if p.distance_to(Vector2(b.x, b.y)) < b.z:
            return false
    for t: Vector2 in trunks:
        if p.distance_to(t) < trunk_r:
            return false
    if hmap != null:
        var h := Layout.baked_height(hmap, p - bounds.position)
        if h < Layout.WATER_Y + 0.35:
            return false
        var hx := Layout.baked_height(hmap, p + Vector2(0.8, 0.0) - bounds.position) - Layout.baked_height(hmap, p - Vector2(0.8, 0.0) - bounds.position)
        var hz := Layout.baked_height(hmap, p + Vector2(0.0, 0.8) - bounds.position) - Layout.baked_height(hmap, p - Vector2(0.0, 0.8) - bounds.position)
        if Vector2(hx, hz).length() > 1.25:
            return false
    if splat != null:
        var uv := (p - bounds.position) / bounds.size
        var px := clampi(int(uv.x * float(splat.get_width())), 0, splat.get_width() - 1)
        var py := clampi(int(uv.y * float(splat.get_height())), 0, splat.get_height() - 1)
        var c := splat.get_pixel(px, py)
        var total := maxf(c.r + c.g + c.b + c.a, 0.001)
        if c.a / total > 0.24 or c.b / total > 0.52:
            return false
        if c.g / total > (0.38 if kind == "drift" else 0.32):
            return false
    return true

static func _build_base_mask(hmap: Image, bounds: Rect2, casters: Array, rock_shadows: Array = []) -> PackedByteArray:
    var buf := PackedByteArray(); buf.resize(MASK_W * MASK_H * 4)
    var ox := MASK_RECT.position.x; var oz := MASK_RECT.position.y; var sx := MASK_RECT.size.x; var sz := MASK_RECT.size.y
    for py in range(1, MASK_H - 1):
        var wz := oz + (float(py) + 0.5) / float(MASK_H) * sz
        for px in range(1, MASK_W - 1):
            var wx := ox + (float(px) + 0.5) / float(MASK_W) * sx; var dz := absf(wz - Layout.stream_z(wx))
            var env := (1.0 - smoothstep(18.5, 24.2, absf(wx))) * (1.0 - smoothstep(8.2, 13.4, dz))
            var dh := (Layout.baked_height(hmap, Vector2(wx, wz) - bounds.position) if hmap != null else Layout.WATER_Y + 0.5) - Layout.WATER_Y
            var wet := (1.0 - smoothstep(-0.08, 0.44, dh)) * (1.0 - smoothstep(4.6, 7.6, dz))
            var moss := smoothstep(0.05, 0.34, dh) * (1.0 - smoothstep(0.78, 1.65, dh)) * (1.0 - smoothstep(6.2, 11.4, dz))
            var idx := (py * MASK_W + px) * 4
            buf[idx] = clampi(roundi(wet * 255.0), 0, 255); buf[idx + 1] = clampi(roundi(moss * 255.0), 0, 255); buf[idx + 3] = clampi(roundi(env * 255.0), 0, 255)
    for c: Vector4 in casters:
        var rad := c.z
        var x0 := clampi(floori((c.x - rad - ox) / sx * float(MASK_W)), 1, MASK_W - 2); var x1 := clampi(ceili((c.x + rad - ox) / sx * float(MASK_W)), 1, MASK_W - 2)
        var y0 := clampi(floori((c.y - rad - oz) / sz * float(MASK_H)), 1, MASK_H - 2); var y1 := clampi(ceili((c.y + rad - oz) / sz * float(MASK_H)), 1, MASK_H - 2)
        for py in range(y0, y1 + 1):
            var wz := oz + (float(py) + 0.5) / float(MASK_H) * sz
            for px in range(x0, x1 + 1):
                var d := Vector2(ox + (float(px) + 0.5) / float(MASK_W) * sx - c.x, wz - c.y).length()
                if d < rad:
                    var t := 1.0 - d / rad; var f := t * t * (3.0 - 2.0 * t); var idx := (py * MASK_W + px) * 4
                    var ao := float(buf[idx + 2]) / 255.0
                    buf[idx + 2] = clampi(roundi(minf(0.84, ao + f * c.w * (1.0 - ao * 0.5)) * 255.0), 0, 255)
                    buf[idx + 1] = clampi(roundi(minf(1.0, float(buf[idx + 1]) / 255.0 + f * 0.28) * 255.0), 0, 255)
    if not rock_shadows.is_empty():
        var sdir := SHADOW_DIR.normalized()
        for r: Vector4 in rock_shadows:
            var rad := r.z
            var lx := r.x + sdir.x * rad * 0.60
            var lz := r.y + sdir.y * rad * 0.60
            var rx := rad * 1.12
            var rz := rad * 0.86
            var bound := maxf(rx, rz)
            var x0 := clampi(floori((lx - bound - ox) / sx * float(MASK_W)), 1, MASK_W - 2)
            var x1 := clampi(ceili((lx + bound - ox) / sx * float(MASK_W)), 1, MASK_W - 2)
            var y0 := clampi(floori((lz - bound - oz) / sz * float(MASK_H)), 1, MASK_H - 2)
            var y1 := clampi(ceili((lz + bound - oz) / sz * float(MASK_H)), 1, MASK_H - 2)
            var inv_rx2 := 1.0 / maxf(rx * rx, 0.04)
            var inv_rz2 := 1.0 / maxf(rz * rz, 0.04)
            for py in range(y0, y1 + 1):
                var wz := oz + (float(py) + 0.5) / float(MASK_H) * sz
                var ez := smoothstep(oz + 0.8, oz + 4.8, wz) * (1.0 - smoothstep(oz + sz - 4.8, oz + sz - 0.8, wz))
                if ez <= 0.001:
                    continue
                var dz := wz - lz
                for px in range(x0, x1 + 1):
                    var wx := ox + (float(px) + 0.5) / float(MASK_W) * sx
                    var dx := wx - lx
                    var u := dx * sdir.x + dz * sdir.y
                    var v := -dx * sdir.y + dz * sdir.x
                    var nd2 := u * u * inv_rx2 + v * v * inv_rz2
                    if nd2 >= 1.0:
                        continue
                    var ex := 1.0 - smoothstep(19.5, 24.2, absf(wx))
                    var edz := 1.0 - smoothstep(11.5, 16.0, absf(wz - Layout.stream_z(wx)))
                    var s_env := ex * ez * edz
                    if s_env <= 0.001:
                        continue
                    var t := 1.0 - sqrt(nd2)
                    var f := t * t * (3.0 - 2.0 * t)
                    var idx := (py * MASK_W + px) * 4
                    var ao := float(buf[idx + 2]) / 255.0
                    buf[idx + 2] = clampi(roundi(minf(0.84, ao + f * r.w * s_env * (1.0 - ao * 0.55)) * 255.0), 0, 255)
    return buf

static func _bake_canopy_shade(buf: PackedByteArray, canopies: Array) -> void:
    if canopies.is_empty():
        return
    var ox := MASK_RECT.position.x; var oz := MASK_RECT.position.y; var sx := MASK_RECT.size.x; var sz := MASK_RECT.size.y
    var col_wx := PackedFloat32Array(); col_wx.resize(MASK_W)
    var col_sz := PackedFloat32Array(); col_sz.resize(MASK_W)
    var col_ex := PackedFloat32Array(); col_ex.resize(MASK_W)
    for px in MASK_W:
        var wx := ox + (float(px) + 0.5) / float(MASK_W) * sx
        col_wx[px] = wx
        col_sz[px] = Layout.stream_z(wx)
        col_ex[px] = 1.0 - smoothstep(19.5, 24.2, absf(wx))
    var canopy_buf := PackedFloat32Array(); canopy_buf.resize(MASK_W * MASK_H)
    var sun_ang := atan2(SHADOW_DIR.y, SHADOW_DIR.x)
    for tree: Dictionary in canopies:
        var kind := str(tree.get("kind", ""))
        var cfg: Array = CANOPY_SHADE.get(kind, [])
        if cfg.is_empty():
            continue
        var tx := float(tree.get("x", 0.0)); var tz := float(tree.get("z", 0.0))
        if not in_shade_slice(tx, tz):
            continue
        var sc := maxf(float(tree.get("scale", 1.0)), 0.25)
        var yaw := float(tree.get("yaw", 0.0))
        var crown_r := float(cfg[0]) * sc
        var crown_h := float(cfg[1]) * sc
        var strength := float(cfg[2])
        var lobe_count := int(cfg[3])
        var root_r := float(cfg[4]) * sc
        var root_s := float(cfg[5])
        if root_r > 0.0 and root_s > 0.0:
            _stamp_lobe(canopy_buf, col_wx, col_sz, col_ex, tx, tz, root_r, root_r, 0.0, root_s, false)
        var trng := RandomNumberGenerator.new()
        trng.seed = absi((int(round(tx * 19.3)) * 73856093) ^ (int(round(tz * 23.7)) * 19349663) ^ kind.hash())
        var cx := tx + SHADOW_DIR.x * crown_h
        var cz := tz + SHADOW_DIR.y * crown_h
        for i in lobe_count:
            var lx: float; var lz: float; var r_base: float; var lobe_s: float
            if i == 0:
                lx = cx - SHADOW_DIR.x * crown_h * 0.28 + trng.randf_range(-0.35, 0.35)
                lz = cz - SHADOW_DIR.y * crown_h * 0.28 + trng.randf_range(-0.35, 0.35)
                r_base = crown_r * trng.randf_range(0.56, 0.70)
                lobe_s = strength * 0.62
            else:
                var ang := yaw + float(i - 1) * TAU / float(maxi(lobe_count - 1, 1)) + trng.randf_range(-0.48, 0.48)
                var dist := crown_r * trng.randf_range(0.32, 0.72)
                lx = cx + cos(ang) * dist
                lz = cz + sin(ang) * dist
                r_base = crown_r * trng.randf_range(0.42, 0.66)
                lobe_s = strength * trng.randf_range(0.54, 0.78)
            var rx := r_base * trng.randf_range(1.06, 1.32)
            var rz := r_base * trng.randf_range(0.76, 1.02)
            _stamp_lobe(canopy_buf, col_wx, col_sz, col_ex, lx, lz, rx, rz, sun_ang + trng.randf_range(-0.45, 0.45), lobe_s, true)
    for pidx in MASK_W * MASK_H:
        var c := canopy_buf[pidx]
        if c > 0.001:
            var idx := pidx * 4 + 2
            var ao := float(buf[idx]) / 255.0
            buf[idx] = clampi(roundi(minf(0.84, ao + c * (1.0 - ao * 0.55)) * 255.0), 0, 255)

static func _stamp_lobe(canopy_buf: PackedFloat32Array, col_wx: PackedFloat32Array, col_sz: PackedFloat32Array,
        col_ex: PackedFloat32Array, lx: float, lz: float, rx: float, rz: float, ang: float,
        lobe_s: float, dapple_on: bool) -> void:
    var ox := MASK_RECT.position.x; var oz := MASK_RECT.position.y; var sx := MASK_RECT.size.x; var sz := MASK_RECT.size.y
    var bound := maxf(rx, rz)
    var x0 := clampi(floori((lx - bound - ox) / sx * float(MASK_W)), 1, MASK_W - 2)
    var x1 := clampi(ceili((lx + bound - ox) / sx * float(MASK_W)), 1, MASK_W - 2)
    var y0 := clampi(floori((lz - bound - oz) / sz * float(MASK_H)), 1, MASK_H - 2)
    var y1 := clampi(ceili((lz + bound - oz) / sz * float(MASK_H)), 1, MASK_H - 2)
    var ca := cos(ang); var sa := sin(ang)
    var inv_rx2 := 1.0 / maxf(rx * rx, 0.04)
    var inv_rz2 := 1.0 / maxf(rz * rz, 0.04)
    for py in range(y0, y1 + 1):
        var wz := oz + (float(py) + 0.5) / float(MASK_H) * sz
        var ez := smoothstep(oz + 0.8, oz + 4.8, wz) * (1.0 - smoothstep(oz + sz - 4.8, oz + sz - 0.8, wz))
        if ez <= 0.001:
            continue
        var dz := wz - lz
        var row := py * MASK_W
        for px in range(x0, x1 + 1):
            var ex := col_ex[px]
            if ex <= 0.001:
                continue
            var wx := col_wx[px]
            var dx := wx - lx
            var u := dx * ca + dz * sa
            var v := -dx * sa + dz * ca
            var nd2 := u * u * inv_rx2 + v * v * inv_rz2
            if nd2 >= 1.0:
                continue
            var edz := 1.0 - smoothstep(11.5, 16.0, absf(wz - col_sz[px]))
            var s_env := ex * ez * edz
            if s_env <= 0.001:
                continue
            var t := 1.0 - sqrt(nd2)
            var f := t * t * (3.0 - 2.0 * t)
            var contrib := f * lobe_s * s_env * (1.65 if dapple_on else 1.0)
            if dapple_on:
                var dapple := 0.5 + 0.28 * sin(wx * 1.45 + wz * 0.95) * cos(wx * 0.85 - wz * 1.65) + 0.22 * sin(wx * 2.65 - wz * 2.05 + 1.3)
                var mottle := lerpf(0.58, 1.06, clampf(dapple, 0.0, 1.0))
                contrib *= lerpf(mottle, 1.0, f * 0.25)
            var pidx := row + px
            var cur := canopy_buf[pidx]
            canopy_buf[pidx] = minf(0.68, cur + contrib * (1.0 - cur * 0.72))
