class_name NatureVegetation
extends Node3D
## Cây cỏ MegaKit cho một vùng: đọc world/regions/<id>/nature.json (tools/world/scatter_nature.gd),
## dựng MultiMesh theo ô 48 m × loài, thân cây có va chạm, lọc theo bậc mật độ đồ hoạ.

const Species := preload("res://prototype/world/nature_species.gd")
const VEGETATION := preload("res://world/shared/vegetation.gdshader")
const CUSTOM_ENV := "res://assets/custom/environment/"

var region: String = ""
var species: Array = []
var data: Dictionary = {}
var density_tier: int = 2
var canopy_scale: float = 1.0
var _meshes: Dictionary = {}
var _tiles: Node3D
var _trunks: StaticBody3D


static func path_for(region_id: String) -> String:
    return "res://world/regions/%s/nature.json" % region_id


func setup(region_id: String) -> NatureVegetation:
    region = region_id
    name = "NatureVegetation"
    add_to_group("nature_vegetation")
    species = Species.for_region(region_id)
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path_for(region_id))) \
        if FileAccess.file_exists(path_for(region_id)) else null
    data = parsed if parsed is Dictionary else {}
    _apply_profile(GraphicsSettings.current())
    _rebuild()
    return self


func set_graphics(level: String) -> void:
    _apply_profile(level)
    _meshes.clear()
    _rebuild()


func _apply_profile(level: String) -> void:
    var p := GraphicsSettings.profile(level)
    density_tier = int(p["density_tier"])
    canopy_scale = float(p["canopy_range"]) / 78.0


func instance_total() -> int:
    var total := 0
    if _tiles != null:
        for mm: MultiMeshInstance3D in _tiles.find_children("*", "MultiMeshInstance3D", true, false):
            total += mm.multimesh.instance_count
    return total


func trunk_count() -> int:
    return 0 if _trunks == null else _trunks.get_child_count()


func _rebuild() -> void:
    for old: Node in [_tiles, _trunks]:
        if old != null:
            remove_child(old)
            old.queue_free()
    _tiles = Node3D.new()
    _tiles.name = "Tiles"
    add_child(_tiles)
    _trunks = StaticBody3D.new()
    _trunks.name = "Trunks"
    add_child(_trunks)
    var tiles: Dictionary = data.get("tiles", {})
    var tile_size: float = float(data.get("tile_size", 48.0))
    if region == "r0_village":
        _rebuild_r0_merged(tiles)
        return
    for key: String in tiles:
        var parts := key.split("_")
        var offset: float = float(data.get("offset", 0.0))
        var origin := Vector3(int(parts[0]) * tile_size + offset, 0.0, int(parts[1]) * tile_size + offset)
        var tile := Node3D.new()
        tile.name = "Tile_" + key
        tile.position = origin
        var per_species: Dictionary = tiles[key]
        for spec: Dictionary in species:
            var points: Array = per_species.get(str(spec.id), [])
            var transforms: Array[Transform3D] = []
            for p: Array in points:
                if p.size() >= 6 and int(p[5]) > density_tier:
                    continue
                var at := Vector3(float(p[0]), float(p[1]), float(p[2]))
                transforms.append(Transform3D(Basis(Vector3.UP, float(p[3])).scaled(Vector3.ONE * float(p[4])), at - origin))
                var trunk_radius := float(spec.get("trunk", 0.0))
                if trunk_radius > 0.0:
                    var cylinder := CylinderShape3D.new()
                    cylinder.radius = trunk_radius * float(p[4])
                    cylinder.height = float(p[4]) * 2.2
                    var col := CollisionShape3D.new()
                    col.shape = cylinder
                    col.position = at + Vector3.UP * cylinder.height * 0.5
                    _trunks.add_child(col)
            if not transforms.is_empty():
                _add_multimesh(tile, spec, transforms)
        if tile.get_child_count() > 0:
            _tiles.add_child(tile)
        else:
            tile.free()


func _r0_hash(spec_id: String, x: float, z: float) -> int:
    return absi((int(round(x * 13.7)) * 73856093) ^ (int(round(z * 17.3)) * 19349663) ^ spec_id.hash())


## R0 Làng Lam Vụ (70x70m): gộp 4 ô thành 1 batch duy nhất (-17 draw calls), giảm 1/4 mật độ,
## phân bổ thêm Liễu Rủ & Cây Hoa Anh Đào + hoa đa sắc để đồng bộ với Rừng Lam Vụ.
func _rebuild_r0_merged(tiles: Dictionary) -> void:
    var tile := Node3D.new()
    tile.name = "Tile_R0_All"
    var grouped: Dictionary = {}
    var spec_by_id: Dictionary = {}
    for spec: Dictionary in species:
        spec_by_id[str(spec.id)] = spec
    for key: String in tiles:
        var per_species: Dictionary = tiles[key]
        for spec: Dictionary in species:
            var base_id := str(spec.id)
            var points: Array = per_species.get(base_id, [])
            if points.is_empty():
                continue
            for p: Array in points:
                if p.size() >= 6 and int(p[5]) > density_tier:
                    continue
                var px := float(p[0])
                var py := float(p[1])
                var pz := float(p[2])
                var h := _r0_hash(base_id, px, pz)
                # Giảm 1/4 (-25%) mật độ để tối ưu hiệu năng ở đồ hoạ cao.
                if (h % 4) == 0:
                    continue
                var eff_id := base_id
                if base_id == "oak_a" and (h % 5) == 1:
                    eff_id = "blossom"
                elif base_id == "oak_b" and (h % 5) == 2:
                    eff_id = "willow"
                elif base_id == "flowers_a" and (h % 2) == 1:
                    eff_id = "flowers_b"
                var eff_spec: Dictionary = spec_by_id.get(eff_id, spec)
                var sc := float(p[4])
                if eff_id == "flowers_a" or eff_id == "flowers_b":
                    sc *= 1.45
                elif eff_id == "oak_a" or eff_id == "oak_b":
                    sc *= 0.88
                elif eff_id == "willow":
                    sc *= 0.90
                elif eff_id == "blossom":
                    sc *= 0.86
                var at := Vector3(px, py, pz)
                var arr: Array[Transform3D] = grouped.get(eff_id, [] as Array[Transform3D])
                arr.append(Transform3D(Basis(Vector3.UP, float(p[3])).scaled(Vector3.ONE * sc), at))
                grouped[eff_id] = arr
                var trunk_radius := float(eff_spec.get("trunk", 0.0))
                if trunk_radius > 0.0:
                    var cylinder := CylinderShape3D.new()
                    cylinder.radius = trunk_radius * sc
                    cylinder.height = sc * 2.2
                    var col := CollisionShape3D.new()
                    col.shape = cylinder
                    col.position = at + Vector3.UP * cylinder.height * 0.5
                    _trunks.add_child(col)
    # Thêm 1 Liễu Rủ điểm nhấn góc nam-tây làng chung batch MultiMesh (0 draw call thừa).
    var hero_willow: Array[Transform3D] = grouped.get("willow", [] as Array[Transform3D])
    hero_willow.append(Transform3D(Basis(Vector3.UP, -0.7).scaled(Vector3.ONE * 0.92), Vector3(-15.5, 0.0, 22.5)))
    grouped["willow"] = hero_willow
    for spec: Dictionary in species:
        var sid := str(spec.id)
        var transforms: Array[Transform3D] = grouped.get(sid, [] as Array[Transform3D])
        if not transforms.is_empty():
            _add_multimesh(tile, spec, transforms)
    if tile.get_child_count() > 0:
        _tiles.add_child(tile)
    else:
        tile.free()


func _range_for(spec: Dictionary) -> float:
    var distance := float(spec.get("range", 0.0))
    return distance * canopy_scale if str(spec.group) == "canopy" else distance


func _add_multimesh(tile: Node3D, spec: Dictionary, transforms: Array[Transform3D]) -> void:
    var mesh := _mesh_for(spec)
    if mesh == null:
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    var aabb := AABB()
    for i in transforms.size():
        multi.set_instance_transform(i, transforms[i])
        var footprint := transforms[i] * mesh.get_aabb()
        aabb = footprint if i == 0 else aabb.merge(footprint)
    multi.custom_aabb = aabb.grow(0.35)
    var node := MultiMeshInstance3D.new()
    node.name = str(spec.id)
    node.multimesh = multi
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var distance := _range_for(spec)
    if distance > 0.0:
        node.visibility_range_end = distance + aabb.size.length() * 0.5
        node.visibility_range_end_margin = 3.0
    tile.add_child(node)


## Mesh MegaKit + shader vegetation (gió, mờ xa, đục lỗ quanh nhân vật, nhuộm lá, gốc cỏ hoà nền).
func _mesh_for(spec: Dictionary) -> Mesh:
    var id := str(spec.id)
    if _meshes.has(id):
        return _meshes[id]
    var scene := load(str(spec.path)) as PackedScene
    if scene == null:
        return null
    var model := scene.instantiate()
    var source: MeshInstance3D = model as MeshInstance3D
    if source == null:
        var found := model.find_children("*", "MeshInstance3D", true, false)
        source = null if found.is_empty() else found.front() as MeshInstance3D
    if source == null or source.mesh == null:
        model.free()
        return null
    var mesh := source.mesh.duplicate() as Mesh
    var is_custom := str(spec.path).begins_with(CUSTOM_ENV)
    for surface in mesh.get_surface_count():
        var original := mesh.surface_get_material(surface) as StandardMaterial3D
        var material := ShaderMaterial.new()
        material.shader = VEGETATION
        material.set_shader_parameter("fade_distance", _range_for(spec))
        material.set_shader_parameter("wind", float(spec.wind))
        if is_custom:
            material.set_shader_parameter("use_vertex_color", true)
            if original != null and original.resource_name.begins_with("Lea"):
                material.set_shader_parameter("sun_wrap", 0.55)
        if original != null:
            material.set_shader_parameter("color", original.albedo_color)
            material.set_shader_parameter("textured", original.albedo_texture != null)
            if original.albedo_texture != null:
                material.set_shader_parameter("albedo", original.albedo_texture)
            material.set_shader_parameter("alpha_cutout", original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
            if spec.has("leaf_tint") and (original.resource_name.begins_with("Lea") or original.resource_name.begins_with("Grass")):
                material.set_shader_parameter("tint", Color(str(spec.leaf_tint)))
                material.set_shader_parameter("tint_amount", 0.9)
        if str(spec.group) == "ground":
            material.set_shader_parameter("occlude", false)
            if str(spec.get("cover", "")) == "grass" and not str(spec.id).begins_with("mushroom") and not str(spec.id).begins_with("flowers"):
                material.set_shader_parameter("ground_blend", 0.52 if is_custom else 0.7)
                material.set_shader_parameter("ground_color", NaturePalette.GRASS_A if region != "r3_swamp" else Color("#4E5A34"))
        mesh.surface_set_material(surface, material)
    model.free()
    _meshes[id] = mesh
    return mesh
