extends SceneTree
## Rải cây cỏ MegaKit (Poisson theo nhóm, bậc mật độ đồ hoạ) cho làng / Bờ Biển / Đầm Lầy.
## Dựng cả thế giới rồi dò tia xuống: chỉ đặt cây nơi mặt đất trống (không nhà, không đá, không quầy).
##   godot --headless --path . --script res://tools/world/scatter_nature.gd -- r0_village|r2_coast|r3_swamp
## Kết quả: world/regions/<id>/nature.json

const Species := preload("res://prototype/world/nature_species.gd")
const R2Layout := preload("res://prototype/world/regions/r2_layout.gd")
const R3Layout := preload("res://prototype/world/regions/r3_layout.gd")
const R4Layout := preload("res://prototype/world/regions/r4_layout.gd")
const TILE := 48.0

var region: String
var game: Node
var splat: Image
var bounds: Rect2
var space: PhysicsDirectSpaceState3D
var pois: Array[Vector2] = []
var tile: float = TILE
var offset: float = 0.0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    region = args[0] if not args.is_empty() else "r2_coast"
    SaveSystem.enabled = false
    root.get_node("/root/Router")._busy = true
    game = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 10:
        await physics_frame
    match region:
        "r0_village":
            bounds = Rect2(-33, -33, 66, 66)
            tile = 96.0  # làng nhỏ: 1 ô duy nhất → ít draw call ở quảng trường
            offset = -48.0
        "r2_coast":
            bounds = R2Layout.BOUNDS
            splat = Image.load_from_file(R2Layout.DIR + "splat.png")
            game.r2_root.streamer.load_all()
        "r3_swamp":
            bounds = R3Layout.BOUNDS
            game.r3_root.streamer.load_all()
        "r4_peak":
            bounds = R4Layout.BOUNDS
            game.r4_root.streamer.load_all()
    for poi: Dictionary in game.world_data.region_pois(region):
        var p: Array = poi.pos
        pois.append(Vector2(p[0], p[2]))
    for i in 20:
        await physics_frame
    space = game.get_world_3d().direct_space_state
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(region) & 0x7fffffff
    var tiles: Dictionary = {}
    var groups: Dictionary = {}
    var total := 0
    for spec: Dictionary in Species.for_region(region):
        var group := str(spec.group)
        var grid: Dictionary = groups.get(group, {})
        groups[group] = grid
        var spacing := float(spec.spacing)
        var kept := 0
        var candidates: Array[Vector2] = []
        if str(spec.get("cover", "")) == "border":
            candidates = _village_border(str(spec.id))
        else:
            var attempts := roundi(bounds.get_area() / (spacing * spacing) * 2.6 * float(spec.get("rarity", 1.0)))
            for a in attempts:
                candidates.append(Vector2(rng.randf_range(bounds.position.x + 1, bounds.end.x - 1),
                    rng.randf_range(bounds.position.y + 1, bounds.end.y - 1)))
        for at: Vector2 in candidates:
            var weight := _weight(at, str(spec.get("cover", "grass")), group)
            if str(spec.get("cover", "")) != "border" and (weight < 0.03 or rng.randf() > weight):
                continue
            var cell := Vector2i((at / spacing).floor())
            if not _poisson_clear(at, cell, grid, spacing):
                continue
            var ground := _ground(at)
            if not _clear(at, ground, 0.0 if group == "ground" else (1.1 if group == "canopy" else 0.6)):
                continue
            var cell_points: Array = grid.get(cell, [])
            cell_points.append(at)
            grid[cell] = cell_points
            var tier := GraphicsSettings.tier_for_index(kept)
            kept += 1
            var key := "%d_%d" % [floori((at.x - offset) / tile), floori((at.y - offset) / tile)]
            var per_species: Dictionary = tiles.get(key, {})
            var points: Array = per_species.get(str(spec.id), [])
            points.append([snappedf(at.x, 0.001), snappedf(ground, 0.001), snappedf(at.y, 0.001),
                snappedf(rng.randf() * TAU, 0.001), snappedf(rng.randf_range(0.8, 1.2) * float(spec.scale), 0.001), tier])
            per_species[str(spec.id)] = points
            tiles[key] = per_species
            total += 1
    var file := FileAccess.open(NatureVegetation.path_for(region), FileAccess.WRITE)
    file.store_string(JSON.stringify({"tile_size": tile, "offset": offset, "tiles": tiles}))
    file.close()
    print("[scatter_nature] %s: %d cây cỏ, %d ô" % [region, total, tiles.size()])
    quit()


func _ground(at: Vector2) -> float:
    match region:
        "r2_coast":
            return R2Layout.baked_height(at)
        "r3_swamp":
            return R3Layout.height(at)
        "r4_peak":
            return R4Layout.height(at)
    return 0.0


## Mặt đất trống: tia từ trên xuống phải chạm đúng mặt đất (không mái nhà, quầy, đá, thân cây).
func _clear(at: Vector2, ground: float, radius: float) -> bool:
    var offsets: Array[Vector2] = [Vector2.ZERO]
    if radius > 0.0:
        offsets.append_array([Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)])
    for o: Vector2 in offsets:
        var p := at + o
        var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, ground + 14.0, p.y), Vector3(p.x, ground - 2.0, p.y))
        var hit := space.intersect_ray(q)
        if not hit.is_empty() and float(hit.position.y) > _ground(p) + 0.35:
            return false
    return true


func _weight(at: Vector2, cover: String, group: String) -> float:
    for poi: Vector2 in pois:
        if at.distance_squared_to(poi) < (16.0 if group != "ground" else 4.0):
            return 0.0
    match region:
        "r0_village":
            if game.village_root._is_path_or_square(Vector3(at.x, 0, at.y), 0.6) or at.y < -33.0:
                return 0.0
            return _village_weight(at, cover, group)
        "r2_coast":
            if not R2Layout.walkable(at) or R2Layout.baked_height(at) < R2Layout.WATER_Y + 0.2:
                return 0.0
            var px := Vector2i(((at - bounds.position) / R2Layout.PIXEL).round()).clamp(Vector2i.ZERO, splat.get_size() - Vector2i.ONE)
            var s := splat.get_pixelv(px)
            var grass := clampf((s.r - 0.35) * 1.6, 0.0, 1.0)
            if cover == "sand":
                return clampf((s.a - 0.35) * 1.8, 0.0, 1.0)
            if cover == "forest":
                var cluster := at.x < 65.0 or at.y > 51.0 or (at.x > 147.0 and at.y < -18.0)
                return grass * (0.9 if cluster else 0.06)
            return grass
        "r3_swamp":
            if not R3Layout.walkable(at) or R3Layout.water_channel(at) or R3Layout.height(at) < R3Layout.WATER_Y + 0.12:
                return 0.0
            var path := R3Layout.path_distance(at)
            if path < (5.5 if group == "canopy" else (3.0 if group == "shrub" else 1.4)):
                return 0.0
            for zone: Vector3 in [Vector3(-190, -120, 11), Vector3(-171, -69, 8)]:
                if at.distance_to(Vector2(zone.x, zone.y)) < zone.z:
                    return 0.0
            return 0.75 if cover == "forest" else 0.9
        "r4_peak":
            return _peak_weight(at, cover, group)
    return 0.0


## Đỉnh Tinh Tú: thông dày ở chân núi, thưa dần lên cao; trên tuyết chỉ còn thông lùn; đá trên vách.
func _peak_weight(at: Vector2, cover: String, group: String) -> float:
    var path := R4Layout.path_distance(at)
    if path < (6.0 if group == "canopy" else (3.5 if group == "shrub" else 1.6)):
        return 0.0
    for zone: Vector3 in [Vector3(R4Layout.PLATEAU.x, R4Layout.PLATEAU.y, 17.0), Vector3(R4Layout.SUMMIT.x, R4Layout.SUMMIT.y, 15.0),
            Vector3(49, -214, 8.0)]:
        if at.distance_to(Vector2(zone.x, zone.y)) < zone.z:
            return 0.0
    var h := R4Layout.height(at)
    var e := 0.8
    var slope := maxf(absf(R4Layout.height(at + Vector2(e, 0)) - R4Layout.height(at - Vector2(e, 0))),
        absf(R4Layout.height(at + Vector2(0, e)) - R4Layout.height(at - Vector2(0, e)))) / (2.0 * e)
    var snow := R4Layout.snow(at, h)
    var steep := slope > 0.9
    match cover:
        "rock":
            return 0.0 if steep and slope > 2.5 else clampf(slope * 0.6, 0.15, 0.8)
        "snow":
            return 0.0 if steep else 0.55 * snow
        "forest":
            return 0.0 if steep else 0.85 * (1.0 - snow) * (1.0 - smoothstep(14.0, 22.0, h) * 0.6)
        _:
            return 0.0 if steep else 0.8 * (1.0 - snow)


## Làng: cây cỏ mọc theo cụm thay vì rắc đều.
##   hoa: vườn sát nhà (0,6–3,5 m quanh tường) + vài mảng hoa dại theo noise
##   bụi: dọc mép lối đi (0,8–2,4 m) và góc sân; cỏ: theo mảng noise, dày ở mép đường.
var _patch: FastNoiseLite

func _village_weight(at: Vector2, cover: String, group: String) -> float:
    if _patch == null:
        _patch = FastNoiseLite.new()
        _patch.seed = 731
        _patch.frequency = 0.09
    var patch := _patch.get_noise_2dv(at) * 0.5 + 0.5
    var road: float = game.village_root._road_sdf(at)
    var house := _house_distance(at)
    if group == "ground":
        var garden := 1.0 - smoothstep(2.0, 4.0, house)
        var verge := 1.0 - smoothstep(1.2, 3.0, road)
        return clampf(maxf(garden * 0.95, maxf(verge * 0.55, smoothstep(0.52, 0.75, patch) * 0.8)), 0.02, 0.95)
    if group == "shrub":
        if house < 1.2:
            return 0.0
        var hedge := smoothstep(0.7, 1.1, road) * (1.0 - smoothstep(2.0, 3.0, road))
        var yard := (1.0 - smoothstep(2.5, 4.5, house)) * 0.5
        return clampf(maxf(hedge * 0.75, maxf(yard, smoothstep(0.6, 0.8, patch) * 0.5)), 0.0, 0.85)
    return 0.85


## Khoảng cách tới tường nhà gần nhất (theo footprint đã dựng của làng).
func _house_distance(at: Vector2) -> float:
    var best := INF
    for fp: Dictionary in game.village_root._footprints:
        var q: Vector2 = (at - (fp["centre"] as Vector2)).rotated(float(fp["yaw"]))
        var d: Vector2 = q.abs() - (fp["half"] as Vector2)
        best = minf(best, Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0))
    return best


## Lùm cây quanh làng: rừng ở 4 góc + cây sân giữa các nhà. Điểm trùng nhà bị _clear() loại.
func _village_border(id: String) -> Array[Vector2]:
    var spots: Array[Vector2] = [
        # Góc tây bắc sau cối xay, đông bắc sau nghĩa địa.
        Vector2(-28, -26), Vector2(-23, -29), Vector2(-30, -19), Vector2(-17, -28), Vector2(-25, -22),
        Vector2(25, -27), Vector2(30, -21), Vector2(28, -13), Vector2(31, -8), Vector2(23, -22),
        # Mép tây, tây nam, nam, đông.
        Vector2(-31, 9), Vector2(-30, 14), Vector2(-31, 27), Vector2(-24, 30), Vector2(-18, 31),
        Vector2(1, 30), Vector2(5, 32), Vector2(17, 31), Vector2(24, 30), Vector2(30, 27),
        Vector2(31, 13), Vector2(31, 4.5),
        # Cây sân xa lối đi chính (tán lá gần camera tốn GPU: ~2–3 ms khi đặt cạnh quảng trường).
        Vector2(3.5, -21), Vector2(-15, -26), Vector2(7, -27), Vector2(-21, 26.5)]
    var out: Array[Vector2] = []
    for i in spots.size():
        if (i % 2 == 0) == (id == "oak_a"):
            out.append(spots[i])
    return out


func _poisson_clear(local: Vector2, cell: Vector2i, grid: Dictionary, spacing: float) -> bool:
    for z in range(cell.y - 1, cell.y + 2):
        for x in range(cell.x - 1, cell.x + 2):
            for other: Vector2 in grid.get(Vector2i(x, z), []):
                if local.distance_squared_to(other) < spacing * spacing:
                    return false
    return true
