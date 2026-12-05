extends RefCounted
## R9 Đồng Tuyết Gió Bấc (cấp 50–60): cao nguyên tuyết ~30 m phía đông Đỉnh Tinh Tú. Cửa tây nối đèo đông
## Đỉnh núi (30,5 m); hồ băng, làng bỏ hoang, pháo đài đổ, hang Vua Người Tuyết; vịnh băng đông nam đổ dốc
## xuống mặt biển với cảng tàu đi Quần Đảo Hải Tặc. Vách cao quanh rìa (trừ cửa tây và vịnh).

const ID: String = "r9_snowfield"
const DIR: String = "res://world/regions/r9_snowfield/"
const BOUNDS := Rect2(80, -335, 180, 150)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const WATER_Y: float = 0.18
const PLATEAU: float = 30.0

const WEST_GATE := Vector2(81, -292)
const GATE_HEIGHT: float = 30.5
const LAKE := Vector2(140, -300)          # Hồ Băng Gương
const LAKE_RADIUS: float = 15.0
const LAKE_ICE: float = 28.6
const VILLAGE := Vector2(172, -252)       # Làng Bỏ Hoang Băng Giá
const FORT := Vector2(222, -312)          # Pháo Đài Băng (tinh anh)
const DEN := Vector2(118, -322)           # Hang Vua Người Tuyết (boss)
const DEN_RADIUS: float = 13.0
const DEN_HEIGHT: float = 32.0
const HARBOR := Vector2(246, -198)        # Cảng Gió Bấc (tàu ra Quần Đảo)
const HARBOR_HEIGHT: float = 1.1
## Biển ở góc đông nam: x > SEA_X và z > SEA_Z (bờ vịnh cong).
const SEA_X: float = 238.0
const SEA_Z: float = -214.0

const PATH: Array[Vector3] = [
    Vector3(81, GATE_HEIGHT, -292), Vector3(104, 30.2, -286), Vector3(128, 29.6, -274),
    Vector3(152, 29.0, -260), Vector3(172, 28.6, -252), Vector3(196, 25.0, -238),
    Vector3(214, 18.0, -224), Vector3(228, 10.0, -212), Vector3(238, 4.0, -204),
    Vector3(246, HARBOR_HEIGHT, -198),
]
const BRANCHES: Array = [
    [Vector3(128, 29.6, -274), Vector3(124, 30.4, -296), Vector3(120, 31.4, -312), Vector3(118, DEN_HEIGHT, -322)],
    [Vector3(172, 28.6, -252), Vector3(192, 29.6, -276), Vector3(210, 30.6, -298), Vector3(222, 31.0, -312)],
    [Vector3(104, 30.2, -286), Vector3(102, 30.0, -250), Vector3(100, 29.6, -218)],
]
const DUNGEON_GATE := Vector2(100, -216)
const PATH_HALF: float = 3.0
const EDGE_WALL: float = 16.0

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    if _noise == null:
        _noise = FastNoiseLite.new()
        _noise.seed = 9909
        _noise.frequency = 0.02
        _noise.fractal_octaves = 3
    return _noise.get_noise_2dv(at)


static func _d(at: Vector2) -> float:
    if _detail == null:
        _detail = FastNoiseLite.new()
        _detail.seed = 9910
        _detail.frequency = 0.12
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
                var t: float = 0.0 if pa.distance_squared_to(pb) < 0.001 else clampf(pa.distance_to(closest) / pa.distance_to(pb), 0.0, 1.0)
                best = Vector2(d, lerpf(a.y, b.y, t))
    return best


static func path_distance(at: Vector2) -> float:
    return path_sample(at).x


## 0 trên cao nguyên → 1 ở mặt biển (vịnh đông nam).
static func _coast(at: Vector2) -> float:
    var dx: float = at.x - (SEA_X - 34.0)
    var dz: float = at.y - (SEA_Z - 30.0)
    var k: float = clampf(minf(dx / 40.0, dz / 36.0) + 0.15 * _n(at), 0.0, 1.0)
    return smoothstep(0.0, 1.0, maxf(k, minf(dx, dz) / 34.0))


static func _carved(at: Vector2) -> float:
    var h: float = PLATEAU + _n(at) * 3.2 + _d(at) * 0.4
    # Đồi tuyết thoải.
    h += 2.2 * exp(-Vector2((at.x - 200.0) / 22.0, (at.y + 270.0) / 18.0).length_squared())
    h += 1.8 * exp(-Vector2((at.x - 110.0) / 16.0, (at.y + 250.0) / 20.0).length_squared())
    # Vịnh: hạ dần xuống đáy biển.
    var coast: float = _coast(at)
    h = lerpf(h, -1.6, coast)
    # Hồ băng: lòng chảo phẳng.
    var lake: float = 1.0 - smoothstep(LAKE_RADIUS * 0.85, LAKE_RADIUS * 1.25, at.distance_to(LAKE) + _n(at) * 3.0)
    h = lerpf(h, LAKE_ICE, lake)
    # Hang Vua Người Tuyết: lòng chảo phẳng, vành đá.
    var dd: float = at.distance_to(DEN)
    var floor_w: float = 1.0 - smoothstep(DEN_RADIUS * 0.8, DEN_RADIUS * 1.05, dd)
    h = lerpf(h + exp(-pow((dd - DEN_RADIUS * 1.3) / 4.0, 2.0)) * 4.5, DEN_HEIGHT, floor_w)
    # Vách quanh rìa, trừ cửa tây và vịnh.
    var edge: float = minf(minf(at.x - BOUNDS.position.x, BOUNDS.end.x - at.x), minf(at.y - BOUNDS.position.y, BOUNDS.end.y - at.y))
    var opening: float = maxf(1.0 - smoothstep(9.0, 16.0, at.distance_to(WEST_GATE)), coast)
    h += (1.0 - smoothstep(2.0, 10.0, edge)) * EDGE_WALL * (1.0 - opening)
    # Đường mòn.
    var info: Vector2 = path_sample(at)
    var road: float = 1.0 - smoothstep(PATH_HALF, PATH_HALF + 6.0, info.x)
    h = lerpf(h, info.y + _d(at) * 0.1, road)
    return h


static func height(at: Vector2) -> float:
    return _carved(at)


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) > WATER_Y - 0.05


static func is_sea(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) < WATER_Y


## Phủ tuyết 0..1 (đá lộ ở vách dốc, cát ướt ở bờ biển).
static func snow(at: Vector2, h: float) -> float:
    return smoothstep(3.0, 10.0, h + _n(at) * 2.0)


static func on_ice(at: Vector2) -> bool:
    return at.distance_to(LAKE) < LAKE_RADIUS * 0.9
