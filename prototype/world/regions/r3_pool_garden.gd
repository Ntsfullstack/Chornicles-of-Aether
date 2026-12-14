extends RefCounted
## Localized visual dressing within 19 m of Layout.POOL_A (-125, -55) for R3 Swamp.
## Reuses existing Blender GLBs with batched shadowless MultiMeshes, limited visibility,
## deterministic off-path/off-POI placement at Layout.height, and zero colliders.

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")

const POOL_RADIUS: float = 19.0
const SEED_VALUE: int = 3012555

const WILLOW_PATH := "res://assets/custom/environment/trees/ENV_Tree_Willow_01.glb"
const LILY_PATH := "res://assets/custom/environment/lily_pad_cluster.glb"
const ROCK_PATHS: Array[String] = [
    "res://assets/custom/environment/rocks/ENV_Rock_Moss_01.glb",
    "res://assets/custom/environment/rocks/ENV_Rock_Moss_02.glb",
    "res://assets/custom/environment/rocks/ENV_Rock_Moss_03.glb",
]
const GRASS_SHORT_PATH := "res://assets/custom/environment/foliage/ENV_Grass_Clump_Short_01.glb"
const GRASS_TALL_PATH := "res://assets/custom/environment/foliage/ENV_Grass_Clump_Tall_01.glb"
const FLOWER_WARM_PATH := "res://assets/custom/environment/foliage/ENV_Flower_Cluster_Warm_01.glb"
const FLOWER_COOL_PATH := "res://assets/custom/environment/foliage/ENV_Flower_Cluster_Cool_01.glb"


static func build(parent: Node3D, world: WorldData) -> Node3D:
    var root := Node3D.new()
    root.name = "PoolAGarden"
    parent.add_child(root)

    var rng := RandomNumberGenerator.new()
    rng.seed = SEED_VALUE
    var pois: Array[Dictionary] = _collect_pois(world)

    var willow_sites: Array[Vector2] = []
    var rock_sites: Array[Dictionary] = []

    _place_willows(root, rng, pois, willow_sites)
    _place_moss_rocks(root, rng, pois, willow_sites, rock_sites)
    _place_lily_pads(root, rng, pois)
    _place_grass_and_flowers(root, rng, pois, willow_sites, rock_sites)
    return root


static func _collect_pois(world: WorldData) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if world == null:
        return result
    for raw_poi: Dictionary in world.region_pois(Layout.ID):
        var coords: Array = raw_poi.get("pos", [])
        if coords.size() < 3:
            continue
        var at := Vector2(float(coords[0]), float(coords[2]))
        var id := str(raw_poi.get("id", ""))
        var ptype := str(raw_poi.get("type", ""))
        if id == "swamp_temple":
            # Temple mesh is centered 4 m north of the POI coordinate in R3SwampBuilder._build_temple.
            result.append({"pos": at + Vector2(0.0, -4.0), "base": 7.6, "tree": 9.4})
            result.append({"pos": at, "base": 4.2, "tree": 5.5})
        elif ptype == "shrine":
            result.append({"pos": at, "base": 3.2, "tree": 4.8})
        else:
            result.append({"pos": at, "base": 3.0, "tree": 4.5})
    return result


static func _within_pool(at: Vector2, margin: float = 0.2) -> bool:
    return at.distance_to(Layout.POOL_A) <= POOL_RADIUS - margin


static func _clear_of_world(at: Vector2, path_margin: float, pois: Array[Dictionary], is_tree: bool = false) -> bool:
    if not _within_pool(at):
        return false
    if Layout.path_distance(at) < path_margin:
        return false
    for poi: Dictionary in pois:
        var clearance: float = float(poi["tree"]) if is_tree else float(poi["base"])
        if at.distance_to(poi["pos"] as Vector2) < clearance:
            return false
    return true


static func _near_any(at: Vector2, points: Array[Vector2], min_dist: float) -> bool:
    for p: Vector2 in points:
        if at.distance_to(p) < min_dist:
            return true
    return false


static func _near_rock(at: Vector2, rocks: Array[Dictionary], extra_margin: float) -> bool:
    for r: Dictionary in rocks:
        if at.distance_to(r["pos"] as Vector2) < float(r["radius"]) + extra_margin:
            return true
    return false


static func _place_willows(root: Node3D, rng: RandomNumberGenerator, pois: Array[Dictionary],
        willow_sites: Array[Vector2]) -> void:
    # ENV_Tree_Willow_01.glb (~6.22 x 4.99 x 7.89 m): staggered north/east/west arc framing Pool A,
    # keeping the south/southwest approach (temple, shrine, boardwalk, camera foreground) open.
    var specs: Array[Array] = [
        # [offset_x, offset_z, scale_min, scale_max, yaw_deg]
        [-5.6, -12.6, 0.94, 1.02, 28.0],
        [11.5, -9.6, 0.70, 0.78, 210.0],
        [12.5, -2.0, 0.90, 0.98, -32.0],
        [11.4, 8.2, 0.76, 0.84, 118.0],
        [-12.6, -7.6, 0.84, 0.92, -148.0],
    ]
    var transforms: Array[Transform3D] = []
    for spec: Array in specs:
        var base_at: Vector2 = Layout.POOL_A + Vector2(float(spec[0]), float(spec[1]))
        var chosen: Vector2 = _find_valid_spot(base_at, 1.6, 8, rng, func(cand: Vector2) -> bool:
            if not _clear_of_world(cand, 4.2, pois, true):
                return false
            if _near_any(cand, willow_sites, 5.2):
                return false
            return Layout.height(cand) >= Layout.WATER_Y + 0.18
        )
        if chosen == Vector2.INF:
            continue
        var sc: float = rng.randf_range(float(spec[2]), float(spec[3]))
        var yaw: float = deg_to_rad(float(spec[4]) + rng.randf_range(-16.0, 16.0))
        var tilt_x: float = deg_to_rad(rng.randf_range(-2.2, 2.2))
        var tilt_z: float = deg_to_rad(rng.randf_range(-2.2, 2.2))
        var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt_x) * Basis(Vector3.FORWARD, tilt_z)
        basis = basis.scaled(Vector3.ONE * sc)
        var y: float = Layout.height(chosen) - 0.14
        transforms.append(Transform3D(basis, Vector3(chosen.x, y, chosen.y)))
        willow_sites.append(chosen)

    _add_glb_batch(root, "PoolAWillows", WILLOW_PATH, transforms, {
        "fade_distance": 62.0,
        "wind": 0.0055,
        "occlude": true,
        "use_vertex_color": true,
        "leaf_sun_wrap": 0.52,
        "leaf_tint": Color("#6E8A55"),
        "leaf_tint_amount": 0.24,
    })


static func _place_moss_rocks(root: Node3D, rng: RandomNumberGenerator, pois: Array[Dictionary],
        willow_sites: Array[Vector2], rock_sites: Array[Dictionary]) -> void:
    # ENV_Rock_Moss_01..03.glb (~3 m base): grouped shore & bank outcrops scaled to ~0.7–1.7 m.
    var groups: Array[Array] = [
        # [offset_x, offset_z, main_scale, companions]
        [-8.6, -7.8, 0.52, 2],
        [1.4, -10.8, 0.48, 2],
        [9.4, -7.2, 0.54, 2],
        [10.8, 1.4, 0.46, 2],
        [8.4, 7.6, 0.44, 1],
        [1.8, 10.6, 0.42, 2],
        [-10.4, 2.6, 0.40, 1],
        [-5.2, -14.8, 0.38, 1],
    ]
    var per_variant: Array[Array] = [[], [], []]
    var variant_idx: int = 0
    for grp: Array in groups:
        var anchor: Vector2 = Layout.POOL_A + Vector2(float(grp[0]), float(grp[1]))
        var main_sc: float = float(grp[2]) * rng.randf_range(0.92, 1.08)
        var placed_anchor: Vector2 = _find_valid_spot(anchor, 1.4, 10, rng, func(cand: Vector2) -> bool:
            if not _clear_of_world(cand, 2.8, pois, false):
                return false
            if _near_any(cand, willow_sites, 1.6):
                return false
            if _near_rock(cand, rock_sites, 0.7):
                return false
            var h: float = Layout.height(cand)
            return h >= Layout.WATER_Y - 0.14 and h <= 1.45
        )
        if placed_anchor == Vector2.INF:
            continue
        _append_rock_instance(per_variant, variant_idx % 3, placed_anchor, main_sc, rng, rock_sites)
        variant_idx += 1

        var companions: int = int(grp[3])
        for c in companions:
            var ang: float = rng.randf_range(0.0, TAU)
            var dist: float = rng.randf_range(1.15, 2.15)
            var comp_at: Vector2 = placed_anchor + Vector2.from_angle(ang) * dist
            if not _clear_of_world(comp_at, 2.6, pois, false):
                continue
            if _near_any(comp_at, willow_sites, 1.3):
                continue
            if _near_rock(comp_at, rock_sites, 0.15):
                continue
            var ch: float = Layout.height(comp_at)
            if ch < Layout.WATER_Y - 0.18 or ch > 1.45:
                continue
            var comp_sc: float = main_sc * rng.randf_range(0.50, 0.72)
            _append_rock_instance(per_variant, variant_idx % 3, comp_at, comp_sc, rng, rock_sites)
            variant_idx += 1

    for i in ROCK_PATHS.size():
        var xforms: Array[Transform3D] = []
        xforms.assign(per_variant[i])
        _add_glb_batch(root, "PoolAMossRocks_%d" % (i + 1), ROCK_PATHS[i], xforms, {
            "fade_distance": 50.0,
            "wind": 0.0,
            "occlude": false,
            "use_vertex_color": true,
            "sun_wrap": 0.35,
        })


static func _append_rock_instance(per_variant: Array[Array], variant: int, at: Vector2,
        sc: float, rng: RandomNumberGenerator, rock_sites: Array[Dictionary]) -> void:
    var yaw: float = rng.randf_range(-PI, PI)
    var tilt_x: float = deg_to_rad(rng.randf_range(-6.0, 6.0))
    var tilt_z: float = deg_to_rad(rng.randf_range(-6.0, 6.0))
    var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt_x) * Basis(Vector3.FORWARD, tilt_z)
    var scale_vec := Vector3(sc * rng.randf_range(0.92, 1.12), sc * rng.randf_range(0.82, 1.05), sc * rng.randf_range(0.92, 1.12))
    basis = basis.scaled(scale_vec)
    var sink: float = clampf(sc * 0.38, 0.10, 0.26)
    var y: float = Layout.height(at) - sink
    (per_variant[variant] as Array).append(Transform3D(basis, Vector3(at.x, y, at.y)))
    rock_sites.append({"pos": at, "radius": maxf(0.55, sc * 1.35)})


static func _place_lily_pads(root: Node3D, rng: RandomNumberGenerator, pois: Array[Dictionary]) -> void:
    # lily_pad_cluster.glb (1.55 x 1.09 x 0.17 m, 4 materials, NO vertex color).
    # Placed in natural floating drifts strictly over submerged water inside Pool A.
    var drifts: Array[Array] = [
        # [offset_x, offset_z, count, spread]
        [4.2, -4.6, 3, 2.2],
        [-3.4, -4.8, 3, 2.1],
        [4.8, 3.2, 3, 2.2],
        [-4.2, 2.8, 2, 1.9],
        [0.4, -0.6, 2, 1.8],
    ]
    var placed_pts: Array[Vector2] = []
    var transforms: Array[Transform3D] = []
    for drift: Array in drifts:
        var center: Vector2 = Layout.POOL_A + Vector2(float(drift[0]), float(drift[1]))
        var count: int = int(drift[2])
        var spread: float = float(drift[3])
        for i in count:
            var chosen: Vector2 = Vector2.INF
            for _attempt in 14:
                var offset := Vector2.ZERO if i == 0 else Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(1.25, spread)
                var cand: Vector2 = center + offset
                if cand.distance_to(Layout.POOL_A) > 10.5 or not _within_pool(cand):
                    continue
                if Layout.path_distance(cand) < 2.4:
                    continue
                if Layout.height(cand) > Layout.WATER_Y - 0.12:
                    continue
                if _near_any(cand, placed_pts, 1.45):
                    continue
                var clear_poi := true
                for poi: Dictionary in pois:
                    if cand.distance_to(poi["pos"] as Vector2) < float(poi["base"]):
                        clear_poi = false
                        break
                if not clear_poi:
                    continue
                chosen = cand
                break
            if chosen == Vector2.INF:
                continue
            var sc: float = rng.randf_range(0.82, 1.18)
            var yaw: float = rng.randf_range(-PI, PI)
            var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc * rng.randf_range(0.95, 1.08), sc))
            transforms.append(Transform3D(basis, Vector3(chosen.x, Layout.WATER_Y + 0.045, chosen.y)))
            placed_pts.append(chosen)

    _add_glb_batch(root, "PoolALilyPads", LILY_PATH, transforms, {
        "fade_distance": 42.0,
        "wind": 0.0,
        "occlude": false,
        "use_vertex_color": false,
        "sun_wrap": 0.25,
    })


static func _place_grass_and_flowers(root: Node3D, rng: RandomNumberGenerator, pois: Array[Dictionary],
        willow_sites: Array[Vector2], rock_sites: Array[Dictionary]) -> void:
    # Tall grass (~1.07 m), short grass (~0.6 m), warm & cool flower clusters (~0.9 m).
    var tall_xforms: Array[Transform3D] = []
    var short_xforms: Array[Transform3D] = []
    var warm_xforms: Array[Transform3D] = []
    var cool_xforms: Array[Transform3D] = []

    var tall_pts: Array[Vector2] = []
    var short_pts: Array[Vector2] = []
    var flower_pts: Array[Vector2] = []

    # 1. Tall bank grass tufts tucked near rocks, willow roots, and moist shoreline curves.
    var tall_anchors: Array[Vector2] = []
    for r: Dictionary in rock_sites:
        tall_anchors.append(r["pos"] as Vector2)
    for w: Vector2 in willow_sites:
        tall_anchors.append(w)
    for extra: Vector2 in [
        Vector2(-2.2, -10.8), Vector2(6.4, -9.2), Vector2(11.0, -4.6),
        Vector2(9.8, 4.8), Vector2(4.6, 10.2), Vector2(-6.2, -10.4),
        Vector2(-10.8, -2.6), Vector2(-7.8, 7.6),
    ]:
        tall_anchors.append(Layout.POOL_A + extra)

    for anchor: Vector2 in tall_anchors:
        var tufts: int = rng.randi_range(2, 3)
        for _k in tufts:
            for _attempt in 10:
                var cand: Vector2 = anchor + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.85, 2.35)
                if not _clear_of_world(cand, 2.2, pois, false):
                    continue
                if _near_any(cand, willow_sites, 0.95) or _near_rock(cand, rock_sites, 0.22):
                    continue
                if _near_any(cand, tall_pts, 0.72):
                    continue
                var h: float = Layout.height(cand)
                if h < Layout.WATER_Y + 0.02 or h > 1.15:
                    continue
                var sc: float = rng.randf_range(0.68, 1.02)
                var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(sc, sc * rng.randf_range(0.90, 1.12), sc))
                tall_xforms.append(Transform3D(basis, Vector3(cand.x, h - 0.04, cand.y)))
                tall_pts.append(cand)
                break

    # 2. Short grass clusters arranged in natural meadow patches around the bank (leaving breathing room).
    var short_patches: Array[Array] = [
        # [offset_x, offset_z, radius, count]
        [-7.5, -12.8, 3.6, 8],
        [2.2, -13.6, 3.8, 9],
        [10.8, -10.4, 3.6, 8],
        [13.4, -2.8, 3.8, 9],
        [12.2, 6.6, 3.6, 8],
        [4.8, 12.2, 3.4, 7],
        [-12.8, -8.4, 3.5, 8],
        [-12.6, 1.4, 3.0, 6],
        [-2.8, 11.4, 3.0, 6],
    ]
    for patch: Array in short_patches:
        var center: Vector2 = Layout.POOL_A + Vector2(float(patch[0]), float(patch[1]))
        var spread: float = float(patch[2])
        var target: int = int(patch[3])
        for _i in target:
            for _attempt in 10:
                var rad: float = sqrt(rng.randf()) * spread
                var cand: Vector2 = center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rad
                if not _clear_of_world(cand, 2.1, pois, false):
                    continue
                if _near_any(cand, willow_sites, 0.90) or _near_rock(cand, rock_sites, 0.18):
                    continue
                if _near_any(cand, short_pts, 0.68):
                    continue
                var h: float = Layout.height(cand)
                if h < Layout.WATER_Y + 0.08 or h > 1.55:
                    continue
                var sc: float = rng.randf_range(0.76, 1.16)
                var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.10), sc))
                short_xforms.append(Transform3D(basis, Vector3(cand.x, h - 0.03, cand.y)))
                short_pts.append(cand)
                break

    # 3. Warm flower pockets (sunlit east/southeast bank curves & clearings).
    var warm_pockets: Array[Array] = [
        [11.2, -4.4, 2.6, 5],
        [9.8, 5.4, 2.5, 4],
        [3.4, 11.2, 2.4, 4],
        [6.8, -11.4, 2.4, 4],
    ]
    _fill_flower_pockets(warm_pockets, warm_xforms, flower_pts, rng, pois, willow_sites, rock_sites)

    # 4. Cool flower pockets (shady willow edges & moist north/northwest banks).
    var cool_pockets: Array[Array] = [
        [-6.6, -11.6, 2.6, 5],
        [0.4, -12.4, 2.4, 4],
        [-11.8, -6.2, 2.4, 4],
        [12.8, 1.2, 2.2, 3],
    ]
    _fill_flower_pockets(cool_pockets, cool_xforms, flower_pts, rng, pois, willow_sites, rock_sites)

    _add_glb_batch(root, "PoolAGrassTall", GRASS_TALL_PATH, tall_xforms, {
        "fade_distance": 32.0,
        "wind": 0.052,
        "occlude": false,
        "use_vertex_color": true,
        "sun_wrap": 0.22,
        "ground_blend": 0.50,
        "blend_height": 0.78,
        "ground_color": Color("#425530"),
        "tint": Color("#6D844B"),
        "tint_amount": 0.22,
    })
    _add_glb_batch(root, "PoolAGrassShort", GRASS_SHORT_PATH, short_xforms, {
        "fade_distance": 30.0,
        "wind": 0.065,
        "occlude": false,
        "use_vertex_color": true,
        "sun_wrap": 0.20,
        "ground_blend": 0.52,
        "blend_height": 0.52,
        "ground_color": Color("#445831"),
        "tint": Color("#6F884D"),
        "tint_amount": 0.20,
    })
    _add_glb_batch(root, "PoolAFlowersWarm", FLOWER_WARM_PATH, warm_xforms, {
        "fade_distance": 28.0,
        "wind": 0.042,
        "occlude": false,
        "use_vertex_color": true,
        "sun_wrap": 0.30,
    })
    _add_glb_batch(root, "PoolAFlowersCool", FLOWER_COOL_PATH, cool_xforms, {
        "fade_distance": 28.0,
        "wind": 0.042,
        "occlude": false,
        "use_vertex_color": true,
        "sun_wrap": 0.30,
    })


static func _fill_flower_pockets(pockets: Array[Array], out_xforms: Array[Transform3D],
        used_pts: Array[Vector2], rng: RandomNumberGenerator, pois: Array[Dictionary],
        willow_sites: Array[Vector2], rock_sites: Array[Dictionary]) -> void:
    for pocket: Array in pockets:
        var center: Vector2 = Layout.POOL_A + Vector2(float(pocket[0]), float(pocket[1]))
        var spread: float = float(pocket[2])
        var target: int = int(pocket[3])
        for _i in target:
            for _attempt in 12:
                var rad: float = sqrt(rng.randf()) * spread
                var cand: Vector2 = center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rad
                if not _clear_of_world(cand, 2.3, pois, false):
                    continue
                if _near_any(cand, willow_sites, 1.15) or _near_rock(cand, rock_sites, 0.30):
                    continue
                if _near_any(cand, used_pts, 0.78):
                    continue
                var h: float = Layout.height(cand)
                if h < Layout.WATER_Y + 0.12 or h > 1.50:
                    continue
                var sc: float = rng.randf_range(0.60, 0.90)
                var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * sc)
                out_xforms.append(Transform3D(basis, Vector3(cand.x, h - 0.02, cand.y)))
                used_pts.append(cand)
                break


static func _find_valid_spot(anchor: Vector2, jitter: float, attempts: int,
        rng: RandomNumberGenerator, predicate: Callable) -> Vector2:
    if predicate.call(anchor):
        return anchor
    for _i in attempts:
        var cand: Vector2 = anchor + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.35, jitter)
        if predicate.call(cand):
            return cand
    return Vector2.INF


static func _add_glb_batch(parent: Node3D, label: String, path: String,
        transforms: Array[Transform3D], opts: Dictionary) -> void:
    if transforms.is_empty() or not ResourceLoader.exists(path):
        return
    var packed := load(path) as PackedScene
    if packed == null:
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        meshes.push_front(model)

    var part_index: int = 0
    for item: Node in meshes:
        var mi := item as MeshInstance3D
        if mi == null or mi.mesh == null:
            continue
        var mesh := mi.mesh.duplicate() as Mesh
        if mesh == null:
            continue
        _apply_vegetation_materials(mesh, mi, opts)
        var local_xf: Transform3D = _local_to(mi, model)

        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh
        multi.instance_count = transforms.size()
        var bounds := AABB()
        var mesh_aabb: AABB = mesh.get_aabb()
        for i in transforms.size():
            var xf: Transform3D = transforms[i] * local_xf
            multi.set_instance_transform(i, xf)
            var item_box: AABB = xf * mesh_aabb
            bounds = item_box if i == 0 else bounds.merge(item_box)
        multi.custom_aabb = bounds.grow(0.35)

        var node := MultiMeshInstance3D.new()
        node.name = label if part_index == 0 else "%s_%d" % [label, part_index]
        node.multimesh = multi
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var fade_dist: float = float(opts.get("fade_distance", 40.0))
        if fade_dist > 0.0:
            node.visibility_range_end = fade_dist + bounds.size.length() * 0.5
            node.visibility_range_end_margin = 3.0
        parent.add_child(node)
        part_index += 1
    model.free()


static func _apply_vegetation_materials(mesh: Mesh, source: MeshInstance3D, opts: Dictionary) -> void:
    var want_vcol: bool = bool(opts.get("use_vertex_color", false))
    var fade_dist: float = float(opts.get("fade_distance", 40.0))
    var wind: float = float(opts.get("wind", 0.0))
    var occlude: bool = bool(opts.get("occlude", false))
    var base_sun_wrap: float = float(opts.get("sun_wrap", 0.0))
    var leaf_sun_wrap: float = float(opts.get("leaf_sun_wrap", 0.0))
    var has_leaf_tint: bool = opts.has("leaf_tint")
    var has_tint: bool = opts.has("tint")
    var ground_blend: float = float(opts.get("ground_blend", 0.0))

    for s in mesh.get_surface_count():
        var original: Material = mesh.surface_get_material(s)
        if original == null:
            original = source.get_active_material(s)
        var mat := ShaderMaterial.new()
        mat.shader = VEGETATION
        mat.set_shader_parameter("fade_distance", fade_dist)
        mat.set_shader_parameter("wind", wind)
        mat.set_shader_parameter("occlude", occlude)

        var has_vcol: bool = false
        if want_vcol:
            if mesh is ArrayMesh:
                has_vcol = ((mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0
            else:
                var arrays: Array = mesh.surface_get_arrays(s)
                has_vcol = arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] != null
        mat.set_shader_parameter("use_vertex_color", has_vcol)

        var is_leaf: bool = false
        if original is StandardMaterial3D:
            var sm := original as StandardMaterial3D
            mat.set_shader_parameter("color", sm.albedo_color)
            mat.set_shader_parameter("textured", sm.albedo_texture != null)
            if sm.albedo_texture != null:
                mat.set_shader_parameter("albedo", sm.albedo_texture)
            mat.set_shader_parameter("alpha_cutout", sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
            var mname: String = sm.resource_name.to_lower()
            is_leaf = mname.begins_with("lea") or mname.contains("foliage") or mname.contains("canopy")

        if is_leaf and leaf_sun_wrap > 0.0:
            mat.set_shader_parameter("sun_wrap", leaf_sun_wrap)
        elif base_sun_wrap > 0.0:
            mat.set_shader_parameter("sun_wrap", base_sun_wrap)

        if is_leaf and has_leaf_tint:
            mat.set_shader_parameter("tint", opts["leaf_tint"])
            mat.set_shader_parameter("tint_amount", float(opts.get("leaf_tint_amount", 0.25)))
        elif has_tint:
            mat.set_shader_parameter("tint", opts["tint"])
            mat.set_shader_parameter("tint_amount", float(opts.get("tint_amount", 0.20)))

        if ground_blend > 0.0:
            mat.set_shader_parameter("ground_blend", ground_blend)
            mat.set_shader_parameter("blend_height", float(opts.get("blend_height", 0.75)))
            mat.set_shader_parameter("ground_color", opts.get("ground_color", Color("#445831")))

        mesh.surface_set_material(s, mat)


static func _local_to(node: Node3D, root_node: Node3D) -> Transform3D:
    if node == root_node:
        return Transform3D.IDENTITY
    var xf: Transform3D = node.transform
    var parent := node.get_parent() as Node3D
    while parent != null and parent != root_node:
        xf = parent.transform * xf
        parent = parent.get_parent() as Node3D
    return xf
