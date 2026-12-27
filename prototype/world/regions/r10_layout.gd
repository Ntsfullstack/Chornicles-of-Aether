extends RefCounted
## R10 Sa Mạc Gương Vỡ (cấp 95–100): biển cát ở rìa đông thế giới, nơi bóng Nyx vỡ tan làm cát chảy thành kính.
## Ignaros thả người chơi ở Mỏm Đá Rồng Đáp (tây). Trại ốc đảo → Đồng Gương → Vương Điện Gương (đông, boss);
## nhánh bắc: Thành Phố Chìm (tinh anh); nhánh tây nam: Hầm Lăng Kính; nhánh nam: Bãi Xương.
## Vùng đứng riêng (không nối đi bộ), cồn cát cao quanh rìa.

const ID: String = "r10_glass"
const DIR: String = "res://world/regions/r10_glass/"
const BOUNDS := Rect2(480, -110, 192, 160)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const BASE: float = 12.0

const LANDING := Vector2(498, -30)        # Mỏm Đá Rồng Đáp
const CAMP := Vector2(536, -30)           # Trại Ốc Đảo
const OASIS := Vector2(545, -48)          # hồ ốc đảo
const OASIS_RADIUS: float = 9.0
const OASIS_WATER: float = 11.0
const WATER_Y: float = OASIS_WATER
const FIELD := Vector2(588, -18)          # Đồng Gương (mặt kính phẳng)
const FIELD_RADIUS: float = 15.0
const FIELD_HEIGHT: float = 12.2
const RUINS := Vector2(604, -84)          # Thành Phố Chìm
const RUINS_RADIUS: float = 15.0
const RUINS_HEIGHT: float = 9.0
const BONES := Vector2(596, 30)           # Bãi Xương
const PALACE := Vector2(646, -44)         # Vương Điện Gương (boss)
const PALACE_RADIUS: float = 14.0
const PALACE_HEIGHT: float = 17.0
const DUNGEON_GATE := Vector2(516, 28)    # Hầm Lăng Kính

const PATH: Array[Vector3] = [
    Vector3(492, 14.0, -30), Vector3(512, 13.0, -34), Vector3(536, 12.0, -30), Vector3(560, 12.4, -22),
    Vector3(588, FIELD_HEIGHT, -18), Vector3(610, 13.4, -26), Vector3(628, 15.4, -38), Vector3(646, PALACE_HEIGHT, -44),
]
const BRANCHES: Array = [
    [Vector3(588, FIELD_HEIGHT, -18), Vector3(596, 12.0, -42), Vector3(602, 10.6, -62), Vector3(604, RUINS_HEIGHT, -84)],
    [Vector3(536, 12.0, -30), Vector3(530, 12.4, -8), Vector3(520, 12.8, 12), Vector3(516, 13.0, 28)],
    [Vector3(588, FIELD_HEIGHT, -18), Vector3(592, 12.4, 6), Vector3(596, 12.0, 30)],
    [Vector3(516, 13.0, 28), Vector3(548, 13.4, 34), Vector3(574, 12.8, 32), Vector3(596, 12.0, 30)],
]
const PATH_HALF: float = 3.0
## Nắng vàng gắt, bóng tím, sương cát xa.
const MOOD := {"sun": Color("#FFE0A8"), "energy": 1.22, "ambient": Color("#B49AC4"), "fog": Color("#E8C39A"),
    "fog_range": Vector3(0.6, 42.0, 150.0), "music": &"desert"}
const EDGE_WALL: float = 13.0
## Người chơi dừng cách rìa nam chừng này, để màn hình không thấy ngoài mép địa hình.
const SOUTH_MARGIN: float = 10.0

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    if _noise == null:
        _noise = FastNoiseLite.new()
        _noise.seed = 1010
        _noise.frequency = 0.022
        _noise.fractal_octaves = 2
    return _noise.get_noise_2dv(at)


static func _d(at: Vector2) -> float:
    if _detail == null:
        _detail = FastNoiseLite.new()
        _detail.seed = 1011
        _detail.frequency = 0.1
    return _detail.get_noise_2dv(at)


static func path_sample(at: Vector2) -> Vector2:
    var best := Vector2(INF, 0.0)
    var lines: Array = [PATH] + BRANCHES
    for line: Array in lines:
        for i: int in range(1, line.size()):
            var a: Vector3 = line[i - 1]
            var b: Vector3 = line[i]
            var pa := Vector2(a.x, a.z)
            var pb := Vector2(b.x, b.z)
            var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, pa, pb)
            var d: float = at.distance_to(closest)
            if d < best.x:
                best = Vector2(d, lerpf(a.y, b.y, clampf(pa.distance_to(closest) / pa.distance_to(pb), 0.0, 1.0)))
    return best


static func path_distance(at: Vector2) -> float:
    return path_sample(at).x


## Cồn cát: sóng lệch, sườn đón gió thoải, sườn khuất gió dốc hơn.
static func _dunes(at: Vector2) -> float:
    var phase: float = (at.x * 0.86 + at.y * 0.5) * 0.115 + _n(at) * 3.4
    var wave: float = fposmod(phase / TAU, 1.0)
    var ridge: float = smoothstep(0.0, 0.68, wave) * (1.0 - smoothstep(0.68, 1.0, wave))
    return ridge * (2.6 + 1.6 * _n(at + Vector2(77, 13)))


static func _pad(h: float, at: Vector2, center: Vector2, radius: float, level: float, soft: float) -> float:
    return lerpf(h, level, 1.0 - smoothstep(radius, radius + soft, at.distance_to(center)))


static func height(at: Vector2) -> float:
    var h: float = BASE + _dunes(at) + _n(at) * 1.6 + _d(at) * 0.15
    # Rìa nam không có vách: camera đứng phía nam người chơi 16 m, vách ở đó sẽ nuốt camera.
    var edge: float = minf(minf(at.x - BOUNDS.position.x, BOUNDS.end.x - at.x), at.y - BOUNDS.position.y)
    h += (1.0 - smoothstep(3.0, 17.0, edge + _n(at) * 4.0)) * EDGE_WALL
    # Vành đá thấp quanh Thành Phố Chìm và Vương Điện.
    h += 3.4 * exp(-pow((at.distance_to(RUINS) - RUINS_RADIUS * 1.55) / 4.5, 2.0))
    h = _pad(h, at, RUINS, RUINS_RADIUS, RUINS_HEIGHT, 7.0)
    h = _pad(h, at, PALACE, PALACE_RADIUS, PALACE_HEIGHT, 8.0)
    h = _pad(h, at, FIELD, FIELD_RADIUS, FIELD_HEIGHT, 7.0)
    h = _pad(h, at, CAMP, 9.0, 12.0, 7.0)
    h = _pad(h, at, LANDING, 6.0, 14.0, 6.0)
    h = _pad(h, at, DUNGEON_GATE, 5.0, 13.0, 6.0)
    var info: Vector2 = path_sample(at)
    h = lerpf(h, info.y + _d(at) * 0.08, 1.0 - smoothstep(PATH_HALF, PATH_HALF + 6.0, info.x))
    # Hồ ốc đảo: lòng chảo nông.
    h = lerpf(h, OASIS_WATER - 1.0, 1.0 - smoothstep(OASIS_RADIUS * 0.55, OASIS_RADIUS * 1.15, at.distance_to(OASIS)))
    return h


static func is_water(at: Vector2) -> bool:
    return at.distance_to(OASIS) < OASIS_RADIUS * 1.3 and height(at) < OASIS_WATER - 0.05


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and not is_water(at)


## Độ "hoá kính" của cát 0..1: đậm ở Đồng Gương, Vương Điện và các vệt nứt.
static func glass(at: Vector2) -> float:
    var g: float = 1.0 - smoothstep(FIELD_RADIUS * 0.75, FIELD_RADIUS * 1.35, at.distance_to(FIELD) + _d(at) * 3.0)
    g = maxf(g, 1.0 - smoothstep(PALACE_RADIUS * 0.7, PALACE_RADIUS * 1.3, at.distance_to(PALACE) + _d(at) * 3.0))
    var vein: float = 1.0 - smoothstep(0.02, 0.07, absf(_n(at * 1.7 + Vector2(300, 0))))
    return clampf(maxf(g, vein * smoothstep(550.0, 600.0, at.x) * 0.9), 0.0, 1.0)


## Quanh ốc đảo có cỏ.
static func green(at: Vector2) -> float:
    return 1.0 - smoothstep(OASIS_RADIUS * 1.05, OASIS_RADIUS * 1.9, at.distance_to(OASIS) + _d(at) * 2.5)


static func vertex_color(at: Vector2, _h: float, road: float, steep: float) -> Color:
    return Color(road, steep, glass(at), green(at))


static func map_color(at: Vector2, _h: float, slope: float) -> Color:
    if is_water(at):
        return Color("#3E9AA6")
    var land: Color = Color("#D9AE74").lerp(Color("#E9C88F"), 0.5 + 0.5 * _n(at * 1.4))
    land = land.lerp(Color("#A5714A"), smoothstep(0.2, 0.5, slope))
    land = land.lerp(Color("#7FA653"), green(at))
    land = land.lerp(Color("#62B7BE").lerp(Color("#A98FE0"), 0.5 + 0.5 * _d(at * 1.6)), glass(at) * 0.85)
    var path: float = 1.0 - smoothstep(PATH_HALF * 0.6, PATH_HALF + 0.6, path_distance(at))
    return land.lerp(Color("#B98E60"), path * 0.85)


## Ba lăng kính của nhiệm vụ ch10_lenses (bấm theo thứ tự nào cũng được).
const SWITCHES := {"ids": ["glass_prism_1", "glass_prism_2", "glass_prism_3"], "event": "glass_prisms",
    "label": "Xoay ba lăng kính", "step": "Lăng kính đã sáng", "done": "Ba tia sáng đã chụm về Vương Điện Gương"}
## Đường tới đây: vùng đi từ đó, điểm đứng ở hai đầu, nhiệm vụ phải đang làm hoặc đã xong, vật đậu ở đầu bên kia.
const CHAPTER: int = 10
const LAST_QUEST: String = "ch10_epilogue"
const TRAVEL := {"from": "r7_highland", "from_poi": "highland_perch", "to_poi": "glass_landing", "quest": "ch10_opening",
    "prompt": "Cưỡi Ignaros đến Sa Mạc Gương Vỡ", "model": "res://assets/characters/monsters/highland_ancient_dragon.tscn",
    "model_offset": Vector3(-3.0, 0.0, -2.5), "model_yaw": 0.9, "model_scale": 1.7}
