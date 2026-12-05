extends RefCounted
## R8 Rừng Nấm Phát Quang (cấp 32–42): thung lũng dốc lên phía bắc giữa Đầm Lầy (nam) và Đỉnh Tinh Tú (đông).
## Nam thấp (~1 m, hoà mép Đầm Lầy) → cao nguyên rừng nấm (~10 m) → vách bắc (~20 m); đèo đông bắc lên
## 19,5 m nối đường mòn Đỉnh Tinh Tú. Vách đá cao quanh rìa (trừ hai cửa) giữ người chơi trong vùng.

const R3Layout = preload("res://prototype/world/regions/r3_layout.gd")

const ID: String = "r8_mushroom"
const DIR: String = "res://world/regions/r8_mushroom/"
const BOUNDS := Rect2(-230, -325, 150, 180)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const WATER_Y: float = 0.18
const SOUTH_Z: float = -145.0
const EAST_X: float = -80.0

## Cửa nam (từ Đầm Lầy) và đèo đông (sang Đỉnh Tinh Tú).
const SOUTH_GATE := Vector2(-150, -146)
const EAST_PASS := Vector2(-81, -252)
const PASS_HEIGHT: float = 19.5
## Điểm mốc.
const CAMP := Vector2(-158, -178)          # Trại Thợ Hái Nấm
const GROVE := Vector2(-165, -222)         # Lòng Rừng Phát Quang (cao nguyên)
const HOLLOW := Vector2(-192, -292)        # Hõm Nữ Hoàng (boss)
const HOLLOW_RADIUS: float = 15.0
const HOLLOW_HEIGHT: float = 12.0
const POOL := Vector2(-198, -172)          # Hồ Nước Đen
const RUINS := Vector2(-118, -212)         # Tàn Tích Mũ Đỏ (tinh anh)

## Đường mòn (x, độ cao mặt đường, z).
const PATH: Array[Vector3] = [
    Vector3(-150, 0.9, -146), Vector3(-154, 1.6, -162), Vector3(-158, 2.4, -178),
    Vector3(-164, 5.0, -198), Vector3(-165, 9.6, -222), Vector3(-150, 10.4, -236),
    Vector3(-128, 12.0, -246), Vector3(-106, 15.6, -252), Vector3(-81, PASS_HEIGHT, -252),
]
## Nhánh: lòng rừng → Hõm Nữ Hoàng; trại → tàn tích.
const BRANCHES: Array = [
    [Vector3(-165, 9.6, -222), Vector3(-176, 10.6, -250), Vector3(-186, 11.6, -276), Vector3(-192, HOLLOW_HEIGHT, -292)],
    [Vector3(-158, 2.4, -178), Vector3(-138, 4.0, -192), Vector3(-118, 6.5, -212)],
]
const PATH_HALF: float = 3.0
const EDGE_WALL: float = 14.0

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    if _noise == null:
        _noise = FastNoiseLite.new()
        _noise.seed = 8808
        _noise.frequency = 0.022
        _noise.fractal_octaves = 3
    return _noise.get_noise_2dv(at)


static func _d(at: Vector2) -> float:
    if _detail == null:
        _detail = FastNoiseLite.new()
        _detail.seed = 8809
        _detail.frequency = 0.11
    return _detail.get_noise_2dv(at)


## (khoảng cách tới đường mòn gần nhất, độ cao mặt đường tại đó).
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


## Bậc địa hình theo hướng bắc: thấp (1 m) → cao nguyên (10 m) → vách bắc (20 m).
static func _terrace(at: Vector2) -> float:
    var t: float = clampf((SOUTH_Z - at.y) / 160.0, 0.0, 1.0)
    return 1.0 + 9.0 * smoothstep(0.18, 0.5, t + _n(at) * 0.05) + 9.0 * smoothstep(0.72, 0.98, t + _n(at) * 0.04)


static func _carved(at: Vector2) -> float:
    var h: float = _terrace(at) + _n(at) * 1.6 + _d(at) * 0.35
    # Hồ nước đen ở vùng thấp.
    var pool: float = 1.0 - smoothstep(7.0, 15.0, at.distance_to(POOL) + _n(at) * 3.0)
    h = lerpf(h, -0.9, pool)
    # Hõm Nữ Hoàng: lòng chảo phẳng, vành cao.
    var hd: float = at.distance_to(HOLLOW)
    var floor_w: float = 1.0 - smoothstep(HOLLOW_RADIUS * 0.8, HOLLOW_RADIUS * 1.05, hd)
    var rim: float = exp(-pow((hd - HOLLOW_RADIUS * 1.3) / 4.0, 2.0)) * 4.0
    h = lerpf(h + rim, HOLLOW_HEIGHT, floor_w)
    # Vách quanh rìa (trừ cửa nam và đèo đông).
    var edge: float = minf(minf(at.x - BOUNDS.position.x, BOUNDS.end.x - at.x), minf(at.y - BOUNDS.position.y, BOUNDS.end.y - at.y))
    var opening: float = maxf(1.0 - smoothstep(10.0, 18.0, at.distance_to(SOUTH_GATE)),
        1.0 - smoothstep(9.0, 16.0, at.distance_to(EAST_PASS)))
    var south_edge: bool = BOUNDS.end.y - at.y <= edge + 0.01
    var wall: float = (1.0 - smoothstep(2.0, 9.0, edge)) * EDGE_WALL * (1.0 - opening)
    if south_edge:
        wall *= 0.0  # mép nam hoà vào Đầm Lầy (vách do Đầm Lầy lo ở ngoài cửa)
    h += wall
    # Đường mòn: lát phẳng theo độ cao đường, hai bên dốc dần.
    var info: Vector2 = path_sample(at)
    var road: float = 1.0 - smoothstep(PATH_HALF, PATH_HALF + 6.0, info.x)
    h = lerpf(h, info.y + _d(at) * 0.12, road)
    return h


static func height(at: Vector2) -> float:
    var h: float = _carved(at)
    # Mép nam khớp Đầm Lầy (không hở, không bậc).
    var north: float = SOUTH_Z - at.y
    if north < 10.0:
        h = lerpf(R3Layout.height(Vector2(at.x, SOUTH_Z + 0.5)), h, smoothstep(0.0, 10.0, north))
    return h


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at)


static func water_channel(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) < WATER_Y


static func is_wading(at: Vector3) -> bool:
    return at.y < WATER_Y - 0.04 and water_channel(Vector2(at.x, at.z))


## Mức "phát quang" 0..1 quanh lòng rừng và hõm nữ hoàng (shader + rải nấm sáng).
static func glow(at: Vector2) -> float:
    return maxf(1.0 - smoothstep(18.0, 46.0, at.distance_to(GROVE) + _n(at) * 8.0),
        1.0 - smoothstep(14.0, 30.0, at.distance_to(HOLLOW)))
