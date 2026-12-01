extends RefCounted
## Quần Đảo Hải Tặc (R5): 4 đảo giữa biển phía đông Bờ Biển Hải Đăng, nối nhau bằng doi cát nước nông.
## Tới bằng thuyền từ Bến Hải Phong (R2). Mặt biển dùng chung tấm nước R2 ở y = WATER_Y.

const ID: String = "r5_isles"
const DIR: String = "res://world/regions/r5_isles/"
const BOUNDS := Rect2(220, -50, 192, 160)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const WATER_Y: float = 0.0
const SEA_FLOOR: float = -4.0
## Dưới mức này là nước sâu: va chạm địa hình bị nâng thành vách vô hình (không bơi ra biển).
const DEEP_Y: float = -0.85
const DEEP_WALL: float = 3.0

## [tâm, bán kính, độ cao đỉnh]
const PORT := Vector2(252, 40)
const PALM := Vector2(305, 76)
const SKULL := Vector2(302, -6)
const ATOLL := Vector2(372, 30)
const ATOLL_RADIUS: float = 25.0
const ATOLL_WIDTH: float = 9.0
## Bãi cát đấu boss trong vịnh san hô (phía nam vòng đảo).
const BOSS_BEACH := Vector2(372, 44)
const LAGOON := Vector2(372, 26)
const ISLES: Array[Array] = [
    [Vector2(252, 40), 22.0, 2.6],
    [Vector2(305, 76), 21.0, 4.6],
    [Vector2(302, -6), 20.0, 6.5],
]
## Doi cát nối đảo (đoạn thẳng). Phần lớn ngập nông, lội được.
const BARS: Array = [
    [Vector2(221, 40), Vector2(234, 40)],          # dưới cầu tàu
    [Vector2(266, 25), Vector2(286, 8)],           # Cảng → Đầu Lâu
    [Vector2(268, 54), Vector2(289, 67)],          # Cảng → Đảo Dừa
    [Vector2(320, 2), Vector2(349, 16)],           # Đầu Lâu → Vịnh
    [Vector2(323, 68), Vector2(352, 50)],          # Đảo Dừa → Vịnh
]
const BAR_HALF: float = 3.6
## Đường mòn trên đảo (x, z).
const PATHS: Array = [
    [Vector2(234, 40), Vector2(248, 40), Vector2(256, 36), Vector2(266, 25)],
    [Vector2(286, 8), Vector2(294, 0), Vector2(302, -6)],
    [Vector2(256, 36), Vector2(262, 46), Vector2(268, 54)],
    [Vector2(289, 67), Vector2(298, 73), Vector2(308, 74), Vector2(323, 68)],
    [Vector2(349, 16), Vector2(358, 30), Vector2(366, 40), Vector2(372, 44)],
    [Vector2(352, 50), Vector2(362, 47), Vector2(372, 44)],
]
const PATH_HALF: float = 2.2


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    return sin(at.x * 0.21 + 1.3) * cos(at.y * 0.17 - 0.4) * 0.5 + sin(at.x * 0.07 - at.y * 0.09) * 0.5


static func _seg_distance(at: Vector2, line: Array) -> float:
    var best: float = INF
    for i in range(1, line.size()):
        best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i - 1], line[i])))
    return best


static func path_distance(at: Vector2) -> float:
    var best: float = INF
    for line: Array in PATHS:
        best = minf(best, _seg_distance(at, line))
    return best


## Hồ sơ đảo: bờ cát thoải từ mép (0.25 m) lên đỉnh, ngoài mép dốc xuống đáy biển trong ~7 m.
static func _isle(at: Vector2, center: Vector2, radius: float, top: float) -> float:
    var angle: float = (at - center).angle()
    var wobble: float = 1.0 + 0.1 * sin(angle * 3.0 + center.x) + 0.06 * sin(angle * 7.0 + center.y)
    var d: float = at.distance_to(center) / wobble
    if d > radius:
        return lerpf(0.25, SEA_FLOOR, smoothstep(0.0, 7.0, d - radius))
    var t: float = smoothstep(radius, radius * 0.35, d)
    return lerpf(0.25, top, t) + 0.35 * _n(at) * t


static func _atoll(at: Vector2) -> float:
    var rel: Vector2 = at - ATOLL
    var angle: float = rel.angle()
    # Vòng san hô hở phía bắc (cửa vịnh).
    var opening: float = smoothstep(0.55, 0.95, -sin(angle))
    var ring: float = absf(rel.length() - ATOLL_RADIUS * (1.0 + 0.06 * sin(angle * 5.0)))
    var bank: float = (1.0 - smoothstep(ATOLL_WIDTH * 0.35, ATOLL_WIDTH, ring)) * (1.0 - opening)
    var h: float = lerpf(SEA_FLOOR, 1.7 + 0.3 * _n(at), bank)
    # Bãi cát rộng phía nam trong vịnh: sân đấu boss.
    var beach: float = 1.0 - smoothstep(9.0, 13.0, at.distance_to(BOSS_BEACH))
    h = maxf(h, lerpf(SEA_FLOOR, 1.1, beach))
    # Vịnh giữa sâu (boss nổi lên từ đây).
    return h


static func _bar(at: Vector2) -> float:
    var best: float = SEA_FLOOR
    for line: Array in BARS:
        var d: float = _seg_distance(at, line)
        if d > BAR_HALF + 5.0:
            continue
        # Mặt doi cát gợn: phần lớn ngập ~0.35 m, vài gò khô.
        var crest: float = -0.38 + 0.5 * maxf(0.0, sin(at.x * 0.33 + at.y * 0.21))
        if line == BARS[0]:
            crest = -0.6  # dưới cầu tàu: nước, không phải cát khô
        best = maxf(best, lerpf(crest, SEA_FLOOR, smoothstep(BAR_HALF, BAR_HALF + 5.0, d)))
    return best


static func height(at: Vector2) -> float:
    var h: float = SEA_FLOOR + 0.4 * _n(at * 0.5)
    for isle: Array in ISLES:
        h = maxf(h, _isle(at, isle[0], isle[1], isle[2]))
    h = maxf(h, _atoll(at))
    h = maxf(h, _bar(at))
    # Đường mòn trên cạn hơi phẳng hoá.
    var road: float = 1.0 - smoothstep(PATH_HALF, PATH_HALF + 2.0, path_distance(at))
    if h > 0.3:
        h = lerpf(h, maxf(0.3, h - 0.12), road)
    return h


## Độ cao dùng cho va chạm: nước sâu thành vách vô hình.
static func collision_height(at: Vector2) -> float:
    var h: float = height(at)
    return DEEP_WALL if h < DEEP_Y else h


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) >= DEEP_Y


static func is_wading(at: Vector3) -> bool:
    if not BOUNDS.has_point(Vector2(at.x, at.z)):
        return false
    return at.y < WATER_Y - 0.04 and height(Vector2(at.x, at.z)) < WATER_Y
