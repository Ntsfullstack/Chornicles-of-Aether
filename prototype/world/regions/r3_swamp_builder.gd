class_name R3SwampBuilder
extends "res://prototype/world/regions/region_builder.gd"

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const PoolGarden := preload("res://prototype/world/regions/r3_pool_garden.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Ground := preload("res://world/shared/swamp_ground.gdshader")
const R1Builder := preload("res://prototype/world/regions/r1_forest_builder.gd")
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const LOW_DEAD := "res://assets/kaykit/halloween/models/tree_dead_medium.gltf"
const TREES := "res://assets/lowpoly_packs/TreesPack/split/"
const ROCKS := "res://assets/lowpoly_packs/RocksPack/split/"
const CEMETERY := "res://assets/lowpoly_packs/CementeryPack/split/"
const TEMPLE := "res://assets/quaternius/modular_temple/"
const Resident := preload("res://prototype/world/village_resident.gd")
const TENT := "res://assets/kaykit/hexagon_extra/building_tent_green.gltf"
const LANTERN := "res://assets/kaykit/halloween/models/post_lantern.gltf"
const SWAMP_CUSTOM := "res://assets/custom/environment/swamp/"
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const VFX := preload("res://prototype/vfx.gd")

var streamer := WorldStreamer.new()
var _world: WorldData
var _ground := ShaderMaterial.new()
var _bounds: Rect2
var npcs: Array[Dictionary] = []
var chests: Dictionary[String, TreasureChest] = {}

func build(host: Node3D, capture: bool = false) -> void:
    _world = host.world_data
    host.add_child(self)
    _bounds = _world.region_bounds(Layout.ID)
    _ground.shader = Ground
    streamer.name = "SwampStreamer"
    streamer.configure(_bounds, Layout.CHUNK_SIZE, Layout.chunk_path, _make_chunk)
    add_child(streamer)
    _build_swamp_landmarks()
    _build_fog_water()
    _build_swamp_props()
    PoolGarden.build(self, _world)
    add_child(NatureVegetation.new().setup("r3_swamp"))
    _build_boardwalks()
    _build_npcs(host, capture)
    _add_story_lyra(host, capture)  # Story B1: Lyra đồng hành
    if capture:
        streamer.load_all()

func _make_chunk(coord: Vector2i, data: Resource) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "SwampChunk_%d_%d" % [coord.x, coord.y]
    var origin := _bounds.position + Vector2(coord * Layout.CHUNK_SIZE)
    chunk.position = Vector3(origin.x, 0.0, origin.y)
    var ground := MeshInstance3D.new()
    ground.mesh = (data as Chunk).mesh
    ground.material_override = _ground
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    chunk.add_child(ground)
    var body := StaticBody3D.new()
    body.collision_layer = 1 | Layout.TERRAIN_LAYER
    var shape := CollisionShape3D.new()
    var hm := (data as Chunk).ground as HeightMapShape3D
    shape.shape = hm
    # HeightMap căn giữa theo kích thước thật (chunk mép có thể hẹp hơn CHUNK_SIZE).
    shape.position = Vector3((hm.map_width - 1) * 0.5, 0.0, (hm.map_depth - 1) * 0.5)
    body.add_child(shape)
    chunk.add_child(body)
    var nav := NavigationRegion3D.new()
    nav.navigation_mesh = (data as Chunk).navigation
    chunk.add_child(nav)
    return chunk

func _build_swamp_landmarks() -> void:
    _build_cemetery()
    _build_temple()
    _build_camps_and_huts()
    _build_ferry_landing()
    _build_waystone_shrines()
    var campfire := _grounded(Vector2(-150, -49))
    var ring: Array[Transform3D] = []
    var rock: Mesh = _scaled_mesh(ROCKS + "rock_medium_2.tscn", 0.24)
    if rock != null:
        for i in 8:
            var angle: float = TAU * float(i) / 8.0
            var offset: Vector2 = Vector2.from_angle(angle) * 0.62
            ring.append(Transform3D(Basis(Vector3.UP, angle), _grounded(Vector2(campfire.x, campfire.z) + offset)))
        _add_multimesh(self, "ElfCampfireRocks", rock, ring, _swamp_material(Color("#6A6756")))
    var flame := load("res://assets/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn") as PackedScene
    if flame != null:
        var fire := flame.instantiate() as Node3D
        fire.name = "ElfCampfireFlame"
        fire.position = campfire + Vector3.UP * 0.2
        fire.scale = Vector3.ONE * 0.55
        add_child(fire)
    _build_boss_arena()
    for at: Vector2 in [Vector2(-117, -58), Vector2(-156, -50), Vector2(-187, -116)]:
        VFX.fireflies(self, _grounded(at) + Vector3.UP * 1.2, Vector3(5, 1.4, 5)).amount = 20

func _build_cemetery() -> void:
    var cemetery := Vector2(-171, -69)
    var has_custom: bool = ResourceLoader.exists(SWAMP_CUSTOM + "swamp_mausoleum.glb")
    if not has_custom:
        _add_asset("CemeteryGate", cemetery + Vector2(0, 6), CEMETERY + "arch_001.tscn", 3.0)
        for i in 7:
            var offset := Vector2(float((i % 4) - 2) * 2.5, -2.5 * floorf(float(i) / 4.0))
            _add_asset("Grave_%d" % i, cemetery + offset, CEMETERY + "prop_tomb_4.tscn", 1.1)
        return
    # Lăng mộ đặt phía tây bắc nghĩa địa (tránh rương swamp_chest_02 ở -171,-77 và không chắn camera +X/+Z).
    var mausoleum_at := Vector2(-176.5, -75.5)
    _place_swamp_batch("SwampMausoleum", "swamp_mausoleum.glb", [
        _swamp_xform(mausoleum_at, 0.35, 1.0, -0.08),
    ], true, 80.0)
    _add_box_collider("SwampMausoleumCol", _grounded(mausoleum_at) + Vector3.UP * 1.8, Vector3(4.3, 3.6, 4.7), 0.35)
    # Cổng nghĩa địa mở lối từ ván gỗ vào khu mộ (chỉ đặt va chạm 2 trụ bên, lối giữa rộng 3.2 m đi qua tự do).
    var gate_at := Vector2(-173.4, -71.2)
    var gate_yaw := 0.38
    _place_swamp_batch("SwampCemeteryGate", "swamp_cemetery_gate.glb", [
        _swamp_xform(gate_at, gate_yaw, 1.0, -0.05),
    ], true, 75.0)
    var gate_basis := Basis(Vector3.UP, gate_yaw)
    for sx: float in [-1.0, 1.0]:
        var pier_pos: Vector3 = _grounded(gate_at) + gate_basis * Vector3(sx * 2.15, 1.5, 0.0)
        _add_box_collider("CemeteryPierCol_%d" % int(sx + 2), pier_pos, Vector3(2.2, 3.0, 1.0), gate_yaw)
    # Cụm bia mộ rải tự nhiên (chừa rương -171,-77, lối ván gỗ và cổng hầm mộ -163,-64).
    var graves_a: Array[Transform3D] = [
        _swamp_xform(Vector2(-175.6, -68.4), 0.25, 1.02),
        _swamp_xform(Vector2(-177.8, -69.6), 0.42, 0.94),
        _swamp_xform(Vector2(-169.4, -73.2), -0.18, 1.05),
        _swamp_xform(Vector2(-173.2, -74.6), 0.15, 0.96),
        _swamp_xform(Vector2(-170.2, -71.6), -0.32, 0.92),
    ]
    var graves_b: Array[Transform3D] = [
        _swamp_xform(Vector2(-176.8, -66.8), 0.50, 0.98),
        _swamp_xform(Vector2(-168.6, -75.4), -0.25, 1.06),
        _swamp_xform(Vector2(-172.5, -78.8), 0.12, 0.95),
        _swamp_xform(Vector2(-175.2, -79.0), -0.45, 0.90),
    ]
    _place_swamp_batch("SwampGravesA", "swamp_grave_a.glb", graves_a, false, 60.0)
    _place_swamp_batch("SwampGravesB", "swamp_grave_b.glb", graves_b, false, 60.0)

func _build_camps_and_huts() -> void:
    if not ResourceLoader.exists(SWAMP_CUSTOM + "swamp_stilt_hut_a.glb"):
        for i in 3:
            var at := Vector2(-155.5 + i * 5.5, -55.5 - (i % 2) * 2.5)
            _add_asset("ElfCampTent_%d" % i, at, TENT, 3.2)
            _add_asset("ElfLantern_%d" % i, at + Vector2(1.1, 3), LANTERN, 1.5)
        return
    # Trại Elf (sau lưng Elowen -154,-48 và Seren -147,-48): nhà sàn mái sậy thay 3 lều KayKit xanh.
    var huts_a: Array[Array] = [
        [Vector2(-149.2, -59.5), -0.05],
    ]
    var huts_b: Array[Array] = [
        [Vector2(-142.2, -54.8), -0.45],  # Nhà thương nhân Elf
        [Vector2(-98.2, -91.2), 0.48],    # Chòi lái đò ở Bến Đò Đầm Lầy
        [Vector2(-133.5, -96.5), 0.50],   # Nhà sàn mép nước ở Trại Giáo Đồ 2
    ]
    var hut_a_xf: Array[Transform3D] = []
    for spec: Array in huts_a:
        var at: Vector2 = spec[0]
        var yaw: float = float(spec[1])
        hut_a_xf.append(_swamp_xform(at, yaw, 1.0, -0.05))
        _add_box_collider("StiltHutACol", _grounded(at) + Vector3.UP * 2.1, Vector3(4.5, 4.2, 4.8), yaw)
    _place_swamp_batch("SwampStiltHutsA", "swamp_stilt_hut_a.glb", hut_a_xf, true, 82.0)

    var hut_b_xf: Array[Transform3D] = []
    for idx in huts_b.size():
        var spec: Array = huts_b[idx]
        var at: Vector2 = spec[0]
        var yaw: float = float(spec[1])
        hut_b_xf.append(_swamp_xform(at, yaw, 1.0, -0.05))
        _add_box_collider("StiltHutBCol_%d" % idx, _grounded(at) + Vector3.UP * 1.9, Vector3(3.9, 3.8, 4.2), yaw)
    _place_swamp_batch("SwampStiltHutsB", "swamp_stilt_hut_b.glb", hut_b_xf, true, 82.0)

    # 3 Trại Giáo Đồ (Trại 1 -156,-54; Trại 2 -128,-92; Trại 3 -192,-45): lều vải nhuộm mực tím + cột tế + đèn lồng.
    var tents: Array[Array] = [
        [Vector2(-162.2, -56.5), 0.55],   # Trại 1 (tây ván gỗ, không đè Elowen)
        [Vector2(-126.8, -102.0), -0.15], # Trại 2 (bờ bắc khô ráo, chừa rương -120,-100)
        [Vector2(-195.8, -48.5), 0.45],   # Trại 3 (tây bắc)
        [Vector2(-189.2, -51.0), -0.35],  # Trại 3 (đông bắc, chừa rương -186,-42)
    ]
    var tent_xf: Array[Transform3D] = []
    for idx in tents.size():
        var spec: Array = tents[idx]
        var at: Vector2 = spec[0]
        var yaw: float = float(spec[1])
        tent_xf.append(_swamp_xform(at, yaw, 1.0, -0.04))
        _add_box_collider("CultistTentCol_%d" % idx, _grounded(at) + Vector3.UP * 1.4, Vector3(3.4, 2.8, 3.0), yaw)
    _place_swamp_batch("SwampCultistTents", "swamp_cultist_tent.glb", tent_xf, true, 75.0)

    var totems: Array[Array] = [
        [Vector2(-159.2, -52.8), 0.42],
        [Vector2(-129.8, -100.2), 0.25],
        [Vector2(-192.8, -48.8), 0.10],
    ]
    var totem_xf: Array[Transform3D] = []
    for idx in totems.size():
        var spec: Array = totems[idx]
        var at: Vector2 = spec[0]
        totem_xf.append(_swamp_xform(at, float(spec[1]), 1.0, -0.05))
        _add_cyl_collider("RitualTotemCol_%d" % idx, _grounded(at) + Vector3.UP * 1.6, 0.72, 3.2)
    _place_swamp_batch("SwampRitualTotems", "swamp_ritual_totem.glb", totem_xf, true, 70.0)

    var lanterns: Array[Array] = [
        [Vector2(-151.3, -53.8), 0.20],   # Trại Elf / Trại 1
        [Vector2(-146.4, -52.6), -0.35],
        [Vector2(-158.0, -54.6), 0.75],
        [Vector2(-94.8, -87.8), 0.60],    # Bến đò
        [Vector2(-124.8, -98.0), -0.40],  # Trại 2
        [Vector2(-194.2, -44.2), 0.80],   # Trại 3
        [Vector2(-163.5, -66.8), -0.55],  # Cổng hầm mộ
        [Vector2(-150.0, -79.4), 0.15],   # Đường Mực Tím
        [Vector2(-118.0, -80.4), -0.25],  # Dọc cầu ván phía đông
    ]
    var lantern_xf: Array[Transform3D] = []
    for spec: Array in lanterns:
        lantern_xf.append(_swamp_xform(spec[0], float(spec[1]), 1.0, -0.04))
    _place_swamp_batch("SwampLanternPosts", "swamp_lantern_post.glb", lantern_xf, false, 60.0)

func _build_ferry_landing() -> void:
    if not ResourceLoader.exists(SWAMP_CUSTOM + "swamp_ferry_pier.glb"):
        return
    # Cầu tàu Bến Đò Đầm Lầy vươn từ bờ (-92, -88.1) ra sát thuyền (-92, -94.7), mặt sàn y = WATER_Y + 0.72.
    var pier_pos := Vector3(-92.0, Layout.WATER_Y + 0.72, -91.4)
    _place_swamp_batch("SwampFerryPier", "swamp_ferry_pier.glb", [
        Transform3D(Basis.IDENTITY, pier_pos),
    ], false, 78.0)
    _add_box_collider("SwampFerryPierDeck", pier_pos + Vector3(0.0, -0.10, 0.0), Vector3(3.0, 0.20, 6.6), 0.0)

func _build_waystone_shrines() -> void:
    if not ResourceLoader.exists(SWAMP_CUSTOM + "swamp_waystone_shrine.glb"):
        return
    var shrines: Array[Array] = [
        [Vector2(-182.0, -73.4), 0.05],   # Điểm Lưu Đầm Lầy 1 (-182, -71)
        [Vector2(-133.5, -53.4), 0.18],   # Điểm Lưu Đầm Lầy 2 (-133, -51)
    ]
    var xforms: Array[Transform3D] = []
    for idx in shrines.size():
        var spec: Array = shrines[idx]
        var at: Vector2 = spec[0]
        var y: float = maxf(Layout.WATER_Y + 0.10, Layout.height(at))
        xforms.append(Transform3D(Basis(Vector3.UP, float(spec[1])), Vector3(at.x, y, at.y)))
        _add_cyl_collider("WaystoneShrineCol_%d" % idx, Vector3(at.x, y + 1.5, at.y), 0.95, 3.0)
    _place_swamp_batch("SwampWaystoneShrines", "swamp_waystone_shrine.glb", xforms, true, 75.0)

func _build_boss_arena() -> void:
    var boss := _grounded(Vector2(-190, -120))
    if ResourceLoader.exists(SWAMP_CUSTOM + "swamp_monolith.glb"):
        var pillars: Array[Transform3D] = []
        for i in 16:
            if i in [3, 4]:
                continue
            var ang: float = i * TAU / 16.0
            var offset := Vector2.from_angle(ang) * 8.0
            var at := _grounded(Vector2(boss.x, boss.z) + offset)
            var sc: float = 0.88 + 0.14 * sin(float(i) * 2.1)
            var yaw: float = -ang + PI * 0.5 + 0.25 * sin(float(i) * 1.7)
            pillars.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at - Vector3.UP * 0.08))
            _add_cyl_collider("BossMonolithCol_%d" % i, at + Vector3.UP * 1.3, 0.65 * sc, 2.8 * sc)
        _place_swamp_batch("RootMotherArena", "swamp_monolith.glb", pillars, true, 82.0)
        return
    var stones := CylinderMesh.new()
    stones.top_radius = 0.46
    stones.bottom_radius = 0.72
    stones.height = 1.95
    stones.radial_segments = 6
    var fallback: Array[Transform3D] = []
    for i in 16:
        if i in [3, 4]:
            continue
        var offset := Vector2.from_angle(i * TAU / 16.0) * 8.0
        var at := _grounded(Vector2(boss.x, boss.z) + offset)
        fallback.append(Transform3D(Basis(Vector3.UP, i * 0.73), at + Vector3.UP * 0.92))
    _add_multimesh(self, "RootMotherArena", stones, fallback, _swamp_material(Color("#3D4944")))

# Đền đổ nát ghép từ Modular Temple: gộp mọi mảnh thành 1 mesh, mỗi màu gốc 1 surface (≈6 draw call).
const TEMPLE_SCALE: float = 1.6
const TEMPLE_MOSS: Dictionary = {
    "dec3a5": "#8A8A74", "f1e5d9": "#A3A28C", "cca070": "#7A765E",
    "d5b28b": "#878269", "c28f56": "#635F4A",
}

func _build_temple() -> void:
    var poi: Vector3 = _world.poi_position("swamp_temple")
    var center := Vector2(poi.x + 1.0, poi.z - 4.5)
    var base: Vector3 = _grounded(center) + Vector3.UP * 0.14
    if ResourceLoader.exists(SWAMP_CUSTOM + "swamp_ink_temple.glb"):
        _place_swamp_batch("SwampTemple", "swamp_ink_temple.glb", [
            Transform3D(Basis.IDENTITY, base),
        ], true, 85.0)
        var col_root := StaticBody3D.new()
        col_root.name = "SwampTempleCollision"
        add_child(col_root)
        # 6 cột đá (khớp toạ độ trong make_swamp_assets.py, trục Godot Z = -Blender Y).
        for c: Array in [[-2.85, -2.65, 5.2], [2.85, -2.65, 5.2], [-2.95, 0.20, 4.3], [2.95, 0.20, 2.7], [-2.85, 2.65, 2.1], [2.85, 2.65, 1.5]]:
            var c_shape := CylinderShape3D.new()
            c_shape.radius = 0.56
            c_shape.height = float(c[2])
            var c_col := CollisionShape3D.new()
            c_col.shape = c_shape
            c_col.position = base + Vector3(float(c[0]), float(c[2]) * 0.5 + 0.5, float(c[1]))
            col_root.add_child(c_col)
        # Bia đá hậu đài + bàn thờ trung tâm
        var stele_box := BoxShape3D.new()
        stele_box.size = Vector3(3.3, 3.8, 0.85)
        var stele_col := CollisionShape3D.new()
        stele_col.shape = stele_box
        stele_col.position = base + Vector3(0.0, 2.3, -2.85)
        col_root.add_child(stele_col)
        var altar_box := BoxShape3D.new()
        altar_box.size = Vector3(2.1, 1.5, 1.55)
        var altar_col := CollisionShape3D.new()
        altar_col.shape = altar_box
        altar_col.position = base + Vector3(0.0, 0.85, -0.55)
        col_root.add_child(altar_col)
        return
    center = Vector2(poi.x, poi.z) + Vector2(0, -4)
    base = _grounded(center) + Vector3.UP * 0.12
    # [file, x, y, z (đơn vị module), yaw độ, nghiêng độ]
    var parts: Array[Array] = []
    var missing: Array[Vector2i] = [Vector2i(-2, 2), Vector2i(1, 2), Vector2i(1, -2)]
    for gx in range(-2, 2):
        for gz in range(-2, 3):
            if Vector2i(gx, gz) in missing:
                continue
            var file: String = "Floor_Normal_Square" if (gx + gz) % 3 != 0 else "Floor_Ruined_Straight_1"
            parts.append([file, gx + 0.5, 0.0, gz, 90.0 * float((gx * 7 + gz * 3) % 4), 0.0])
    var columns: Array[Array] = [[-2.0, -2.0, 4], [2.0, -2.0, 3], [-2.0, 0.0, 2], [2.0, 0.0, 4], [-2.0, 2.0, 1], [2.0, 2.0, 2]]
    for c: Array in columns:
        var h: int = int(c[2])
        parts.append(["Pillar_Large_Base", c[0], 0.0, c[1], 0.0, 0.0])
        for k in range(1, h):
            var tilt: float = 7.0 if k == h - 1 and h < 4 else 0.0
            parts.append(["Pillar_Large_Middle", c[0], float(k), c[1], 18.0 * k, tilt])
        if h >= 4:
            parts.append(["Pillar_Large_Top", c[0], float(h), c[1], 0.0, 0.0])
    for x in [-1.5, -0.5, 0.5, 1.5]:
        if x == 0.5:
            parts.append(["Prop_Rubble_1", x, 0.0, -3.3, 30.0, 0.0])
            continue
        parts.append(["Wall_Arch_Straight", x, 0.0, -3.0, 0.0, 0.0])
    parts.append(["Pillar_Large_Middle", 3.0, 0.15, 1.0, 70.0, 88.0])
    parts.append(["Prop_Rubble_2", 2.2, 0.0, -1.0, 0.0, 0.0])
    parts.append(["Prop_Rubble_1", -3.0, 0.0, 1.2, 110.0, 0.0])
    parts.append(["Prop_Rubble_2", -0.4, 0.0, 3.4, 40.0, 0.0])
    parts.append(["Prop_Vase_1", -1.4, 0.0, -2.3, 0.0, 0.0])
    parts.append(["Prop_Vase", 0.7, 0.0, -2.4, 0.0, 0.0])
    parts.append(["Prop_Flag_Moon", -1.0, 0.0, -2.55, 0.0, 9.0])
    var tools: Dictionary = {}
    var materials: Dictionary = {}
    for part: Array in parts:
        var mesh := load(TEMPLE + str(part[0]) + ".obj") as Mesh
        if mesh == null:
            continue
        var aabb: AABB = mesh.get_aabb()
        var pivot := Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z)
        var basis := Basis(Vector3.UP, deg_to_rad(float(part[4]))) * Basis(Vector3.RIGHT, deg_to_rad(float(part[5])))
        basis = basis.scaled(Vector3.ONE * TEMPLE_SCALE)
        var origin := Vector3(float(part[1]), float(part[2]), float(part[3])) * TEMPLE_SCALE
        var xf := Transform3D(basis, origin) * Transform3D(Basis.IDENTITY, -pivot)
        for i in mesh.get_surface_count():
            var src := mesh.surface_get_material(i) as StandardMaterial3D
            var key: String = src.albedo_color.to_html(false) if src != null else "808070"
            if not tools.has(key):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                tools[key] = st
                var tint: Color = Color(str(TEMPLE_MOSS.get(key, "#" + key)))
                materials[key] = _swamp_material(tint)
            (tools[key] as SurfaceTool).append_from(mesh, i, xf)
    var merged := ArrayMesh.new()
    for key: String in tools:
        var st: SurfaceTool = tools[key]
        st.generate_normals()
        st.commit(merged)
        merged.surface_set_material(merged.get_surface_count() - 1, materials[key])
    var node := MeshInstance3D.new()
    node.name = "SwampTemple"
    node.mesh = merged
    node.position = base
    node.visibility_range_end = 80.0
    add_child(node)
    var body := StaticBody3D.new()
    body.name = "SwampTempleCollision"
    add_child(body)
    for c: Array in columns:
        var shape := CylinderShape3D.new()
        shape.radius = 0.5 * TEMPLE_SCALE
        shape.height = (float(c[2]) + 0.3) * TEMPLE_SCALE
        var col := CollisionShape3D.new()
        col.shape = shape
        col.position = base + Vector3(float(c[0]), shape.height * 0.5 / TEMPLE_SCALE, float(c[1])) * TEMPLE_SCALE
        body.add_child(col)
    var wall := BoxShape3D.new()
    wall.size = Vector3(2.0, 2.0, 1.0) * TEMPLE_SCALE
    var wall_col := CollisionShape3D.new()
    wall_col.shape = wall
    wall_col.position = base + Vector3(-1.0, 1.0, -3.0) * TEMPLE_SCALE
    body.add_child(wall_col)
    var wall_r := BoxShape3D.new()
    wall_r.size = Vector3(1.0, 2.0, 1.0) * TEMPLE_SCALE
    var wall_r_col := CollisionShape3D.new()
    wall_r_col.shape = wall_r
    wall_r_col.position = base + Vector3(1.5, 1.0, -3.0) * TEMPLE_SCALE
    body.add_child(wall_r_col)

func _build_fog_water() -> void:
    var water_root := Node3D.new()
    water_root.name = "Murkwater"
    add_child(water_root)
    var material: ShaderMaterial = R1Builder.toon_water_material(Color("#6B8B7B"), Color("#243D3B"))
    material.set_shader_parameter("depth_size", 0.8)
    material.set_shader_parameter("wave_scale", Vector2(0.12, 0.12))
    material.set_shader_parameter("wave_foam_amount", 0.10)
    material.set_shader_parameter("edge_foam_depth_size", 0.09)
    material.set_shader_parameter("foam_color", Color("#A9B8A5"))
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z in range(int(_bounds.position.y), int(_bounds.end.y), 2):
        for x in range(int(_bounds.position.x), int(_bounds.end.x), 2):
            var at := Vector2(x, z)
            var east := at + Vector2(2, 0)
            var south := at + Vector2(0, 2)
            var corner := at + Vector2(2, 2)
            if minf(minf(Layout.height(at), Layout.height(east)), minf(Layout.height(south), Layout.height(corner))) > Layout.WATER_Y + 0.12:
                continue
            for point: Vector2 in [at, east, south, east, corner, south]:
                surface.set_normal(Vector3.UP)
                surface.add_vertex(Vector3(point.x, Layout.WATER_Y, point.y))
    var pane := MeshInstance3D.new()
    pane.mesh = surface.commit()
    pane.material_override = material
    pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    water_root.add_child(pane)

func _build_swamp_props() -> void:
    var root := Node3D.new()
    root.name = "SwampVegetation"
    add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = 15015
    var trunk_body := StaticBody3D.new()
    trunk_body.name = "SwampTrunks"
    root.add_child(trunk_body)
    var temple: Vector3 = _world.poi_position("swamp_temple")
    var camp: Vector3 = _world.poi_position("swamp_camp_1")
    var types: Array[Array] = [
        # Cây chết, cỏ, nấm → MegaKit (NatureVegetation). Giữ rễ + đá; i < 2 không còn loài nào.
        ["Unused0", "", 0, 1.0, Color.WHITE, 0.0],
        ["Unused1", "", 0, 1.0, Color.WHITE, 0.0],
        ["Roots", TREES + "root_2_001.tscn", 40, 0.8, Color("#555444"), 0.0],
        ["Unused3", "", 0, 1.0, Color.WHITE, 0.0],
        ["Unused4", "", 0, 1.0, Color.WHITE, 0.0],
        ["Rocks", ROCKS + "rock_medium_2.tscn", 30, 1.1, Color("#565C50"), 0.0],
    ]
    for i in types.size():
        var spec: Array = types[i]
        if int(spec[2]) <= 0:
            continue
        var mesh: Mesh = _scaled_mesh(str(spec[1]), float(spec[3]))
        if mesh == null:
            continue
        var transforms: Array[Transform3D] = []
        for j in int(spec[2]) * 3:
            if transforms.size() >= int(spec[2]):
                break
            var at := Vector2(rng.randf_range(_bounds.position.x + 3, _bounds.end.x - 3),
                rng.randf_range(_bounds.position.y + 3, _bounds.end.y - 3))
            var height: float = Layout.height(at)
            if at.distance_to(Vector2(-190, -120)) < 9.0 or Layout.path_distance(at) < (3.3 if i < 2 else 1.8):
                continue
            if i < 2 and (at.distance_to(Vector2(temple.x, temple.z - 4.0)) < 6.5
                or at.distance_to(Vector2(camp.x + 5.0, camp.z)) < 9.0):
                continue
            if (i == 3 and absf(height - Layout.WATER_Y) > 0.5) or (i != 3 and height < Layout.WATER_Y):
                continue
            var variation: float = rng.randf_range(0.7, 1.3)
            transforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * variation),
                Vector3(at.x, height, at.y)))
            if float(spec[5]) > 0.0:
                var collision := CollisionShape3D.new()
                var shape := CylinderShape3D.new()
                shape.radius = float(spec[5]) * variation
                shape.height = 2.2
                collision.shape = shape
                collision.position = Vector3(at.x, height + 1.1, at.y)
                trunk_body.add_child(collision)
        _add_multimesh(root, str(spec[0]), mesh, transforms, _swamp_material(spec[4]))

# Merge imported mesh surfaces and reset the pivot to the foot of the model.
func _scaled_mesh(path: String, height: float) -> Mesh:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var model := packed.instantiate()
    var source_nodes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        source_nodes.push_front(model)
    var parts := SurfaceTool.new()
    parts.begin(Mesh.PRIMITIVE_TRIANGLES)
    for source: MeshInstance3D in source_nodes:
        var transform := _model_transform(source, model)
        if source.mesh != null:
            for surface in source.mesh.get_surface_count():
                parts.append_from(source.mesh, surface, transform)
    model.free()
    var combined: ArrayMesh = parts.commit()
    if combined == null or combined.get_surface_count() == 0:
        return null
    var bounds: AABB = combined.get_aabb()
    if bounds.size.y <= 0.001:
        return null
    var scale_value: float = height / bounds.size.y
    var pivot: Vector3 = bounds.get_center()
    pivot.y = bounds.position.y
    var result := SurfaceTool.new()
    result.begin(Mesh.PRIMITIVE_TRIANGLES)
    result.append_from(combined, 0, Transform3D(Basis.from_scale(Vector3.ONE * scale_value), -pivot * scale_value))
    return with_lods(result.commit())

func _model_transform(source: Node3D, root: Node) -> Transform3D:
    var result: Transform3D = source.transform
    var parent: Node = source.get_parent()
    while parent is Node3D and parent != root:
        result = parent.transform * result
        parent = parent.get_parent()
    return result

func _grounded(at: Vector2) -> Vector3:
    return Vector3(at.x, Layout.height(at), at.y)

func _swamp_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    return material

func _add_multimesh(parent: Node3D, node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material) -> void:
    chunked_multimesh(parent, node_name, mesh, transforms, material, 0.0, false)

func _build_boardwalks() -> void:
    var root := Node3D.new()
    root.name = "RaisedBoardwalks"
    add_child(root)
    var use_custom: bool = ResourceLoader.exists(SWAMP_CUSTOM + "swamp_boardwalk_segment.glb")
    var deck := BoxMesh.new()
    deck.size = Vector3.ONE
    var wood: StandardMaterial3D = _swamp_material(Color("#604731"))
    var pieces: Array[Transform3D] = []
    var posts: Array[Transform3D] = []
    var segments: Array[Transform3D] = []
    var deck_body := StaticBody3D.new()
    root.add_child(deck_body)
    for edge in range(1, Layout.PATHS.size()):
        var start: Vector2 = Layout.PATHS[edge - 1]
        var end: Vector2 = Layout.PATHS[edge]
        var count: int = ceili(start.distance_to(end) / 2.8)
        for i in count:
            var from := _deck_point(start.lerp(end, float(i) / count))
            var to := _deck_point(start.lerp(end, float(i + 1) / count))
            var surface_mid: Vector3 = (from + to) * 0.5
            var length: float = from.distance_to(to)
            var direction: Vector3 = (to - from).normalized()
            var basis := Basis.looking_at(direction)
            var dimensions := Vector3(2.45, 0.16, length + 0.09)
            var middle: Vector3 = surface_mid - basis.y * 0.08
            var support := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = dimensions
            support.shape = shape
            support.transform = Transform3D(basis, middle)
            deck_body.add_child(support)
            if use_custom:
                var flip_basis := basis * Basis(Vector3.UP, PI) if (i % 2 == 1) else basis
                var seg_basis := flip_basis * Basis.from_scale(Vector3(1.0, 1.0, (length + 0.08) / 2.86))
                segments.append(Transform3D(seg_basis, surface_mid))
                continue
            for strip in 7:
                var local := (float(strip) - 3.0) * length / 7.0
                var at: Vector3 = middle + direction * local
                pieces.append(Transform3D(basis * Basis.from_scale(Vector3(2.45, 0.16, length / 7.0 - 0.019)), at))
            if i % 2 == 0:
                for side: float in [-1.0, 1.0]:
                    var at: Vector3 = middle + basis.x * side * 1.04
                    var ground: float = Layout.height(Vector2(at.x, at.z))
                    var height: float = maxf(0.3, at.y - ground + 0.18)
                    at.y = ground + height * 0.5
                    posts.append(Transform3D(Basis.from_scale(Vector3(0.26, height, 0.26)), at))
    if use_custom:
        var loaded: Dictionary = _load_swamp_mesh("swamp_boardwalk_segment.glb", false)
        if not loaded.is_empty():
            var local_xf: Transform3D = loaded["local"]
            if local_xf != Transform3D.IDENTITY:
                for idx in segments.size():
                    segments[idx] = segments[idx] * local_xf
            chunked_multimesh(root, "SwampBoardwalk", loaded["mesh"] as Mesh, segments, null, 72.0, false)
            return
    _add_multimesh(root, "WoodDeck", deck, pieces, wood)
    _add_multimesh(root, "WoodPiles", deck, posts, _swamp_material(Color("#433329")))

func _swamp_xform(at: Vector2, yaw: float = 0.0, sc: float = 1.0, y_offset: float = 0.0) -> Transform3D:
    return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), _grounded(at) + Vector3.UP * y_offset)

func _load_swamp_mesh(file_name: String, occlude: bool) -> Dictionary:
    var path := SWAMP_CUSTOM + file_name
    if not ResourceLoader.exists(path):
        return {}
    var packed := load(path) as PackedScene
    if packed == null:
        return {}
    var model := packed.instantiate() as Node3D
    if model == null:
        return {}
    var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
    if model is MeshInstance3D:
        meshes.push_front(model)
    var chosen: MeshInstance3D = null
    for item: Node in meshes:
        var mi := item as MeshInstance3D
        if mi != null and mi.mesh != null:
            chosen = mi
            break
    if chosen == null:
        model.free()
        return {}
    var mesh := chosen.mesh.duplicate() as Mesh
    var local_xf: Transform3D = _model_transform(chosen, model)
    for s in mesh.get_surface_count():
        var mat := ShaderMaterial.new()
        mat.shader = VEGETATION
        mat.set_shader_parameter("wind", 0.0)
        mat.set_shader_parameter("occlude", occlude)
        mat.set_shader_parameter("use_vertex_color", true)
        mat.set_shader_parameter("sun_wrap", 0.35)
        mat.set_shader_parameter("color", Color.WHITE)
        mesh.surface_set_material(s, mat)
    model.free()
    return {"mesh": mesh, "local": local_xf}

func _place_swamp_batch(label: String, file_name: String, transforms: Array[Transform3D],
        occlude: bool, range_end: float) -> void:
    if transforms.is_empty():
        return
    var loaded: Dictionary = _load_swamp_mesh(file_name, occlude)
    if loaded.is_empty():
        return
    var mesh := loaded["mesh"] as Mesh
    var local_xf: Transform3D = loaded["local"]
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    var bounds := AABB()
    var mesh_aabb: AABB = mesh.get_aabb()
    for i in transforms.size():
        var xf: Transform3D = transforms[i] * local_xf
        multi.set_instance_transform(i, xf)
        var box: AABB = xf * mesh_aabb
        bounds = box if i == 0 else bounds.merge(box)
    multi.custom_aabb = bounds.grow(0.35)
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = multi
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if range_end > 0.0:
        node.visibility_range_end = range_end + bounds.size.length() * 0.5
        node.visibility_range_end_margin = 4.0
    add_child(node)

func _add_box_collider(node_name: String, at: Vector3, size: Vector3, yaw: float = 0.0) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = at
    body.rotation.y = yaw
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    add_child(body)

func _add_cyl_collider(node_name: String, at: Vector3, radius: float, height: float) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = at
    var shape := CollisionShape3D.new()
    var cyl := CylinderShape3D.new()
    cyl.radius = radius
    cyl.height = height
    shape.shape = cyl
    body.add_child(shape)
    add_child(body)

func _deck_point(at: Vector2) -> Vector3:
    var lift: float = 0.24 * smoothstep(0.0, 5.0, -80.0 - at.x)
    return Vector3(at.x, maxf(Layout.WATER_Y + 0.32, Layout.height(at) + lift), at.y)

func _add_asset(node_name: String, at: Vector2, path: String, scale_value: float) -> void:
    if not ResourceLoader.exists(path):
        return
    var packed := load(path) as PackedScene
    if packed == null:
        return
    var node := packed.instantiate() as Node3D
    node.name = node_name
    node.position = Vector3(at.x, Layout.height(at), at.y)
    node.scale = Vector3.ONE * scale_value
    add_child(node)
    _limit_geometry(node)

func _add_temple_piece(node_name: String, at: Vector2, file: String, dimensions: Vector3, sink: float, solid: bool = false) -> void:
    var mesh := load(TEMPLE + file) as Mesh
    if mesh == null:
        return
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.scale = dimensions
    var bounds: AABB = mesh.get_aabb()
    var foot: Vector3 = bounds.get_center()
    foot.y = bounds.position.y
    node.position = _grounded(at) - foot * dimensions - Vector3.UP * sink
    node.material_override = _swamp_material(Color("#606A4D"))
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = 63.0
    add_child(node)
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name + "Collision"
        var collision := CollisionShape3D.new()
        var shape := CylinderShape3D.new()
        shape.radius = minf(bounds.size.x * dimensions.x, bounds.size.z * dimensions.z) * 0.48
        shape.height = bounds.size.y * dimensions.y
        collision.shape = shape
        collision.position = node.position + bounds.get_center() * dimensions
        body.add_child(collision)
        add_child(body)

func _limit_geometry(node: Node3D) -> void:
    for geometry: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        geometry.visibility_range_end = 46.0

func _build_npcs(host: Node3D, capture: bool) -> void:
    for i in range(1, 9):
        var id: String = "swamp_chest_%02d" % i
        var at: Vector3 = _world.poi_position(id)
        var chest := TreasureChest.new()
        chest.name = id
        chest.position = _grounded(Vector2(at.x, at.z))
        add_child(chest)
        chest.build(Color("#C4B493"))
        chest.scale = Vector3.ONE * 0.79
        chests[id] = chest
        if not capture:
            npcs.append({"node": chest, "prompt": "Mở rương đầm lầy", "action": Callable(host, "_claim_swamp_chest").bind(id)})
    # Người Elf đầm lầy: mô hình Elf Quaternius + trang phục, animation KayKit chuyển khung.
    for id: String in ["swamp_elf_guide", "swamp_elf_trader"]:
        var at: Vector3 = _world.poi_position(id)
        var message: String = "Theo lối ván gỗ để tránh nước sâu." if id.ends_with("guide") else "Dây leo niêm phong rương sẽ cháy bằng Ấn Lửa."
        var elf: Resident = Resident.new()
        elf.name = id
        elf.position = _grounded(Vector2(at.x, at.z))
        elf.activity = "Idle_A" if id.ends_with("guide") else "Idle_B"
        elf.before_boss = [message]
        elf.after_boss = [message]
        add_child(elf)
        if id.ends_with("guide"):
            elf.configure_race("Elf_Female", "Female_Ranger")
        else:
            elf.configure_race("Elf_Male", "Male_Peasant")
        elf.scale = Vector3.ONE * RaceFolk.BODY_SCALE
        elf.setup_speech()
        if not capture and is_instance_valid(elf):
            npcs.append({"node": elf, "home_yaw": 0.0, "npc_name": _world.poi(id).get("name", ""), "prompt": "Nói chuyện", "action": Callable(host, "_talk_swamp_elf").bind(id, message)})


# ---------- Story B1: Lyra đồng hành (xem prototype/world/story_cast.gd) ----------
const StoryCastScript := preload("res://prototype/world/story_cast.gd")

## Lyra cạnh Tinh Linh Dẫn Đường Elowen (Chương 3 · Bến Đò Đầm Lầy).
func _add_story_lyra(host: Node3D, capture: bool) -> void:
    if capture:
        return
    StoryCastScript.spawn_lyra(self, host, Layout.ID, "Tinh Linh Dẫn Đường Elowen",
        func(p: Vector2) -> float: return Layout.height(p),
        func(p: Vector2) -> bool: return Layout.walkable(p))
