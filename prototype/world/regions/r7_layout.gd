extends RefCounted
## Cao Nguyên Rồng Ngủ (R7): cao nguyên đá trên biển mây, cao BASE m. Tới bằng Cổng Bình Minh từ Vườn Mặt Trời (R6).
## Viền ngoài là sống núi; ngoài mép là hư không: va chạm bị nâng thành vách vô hình.
## Miệng Núi Lửa ở đông bắc: vành đá cao, một khe vào phía tây nam, lòng chảo phẳng làm đấu trường rồng.

const ID: String = "r7_highland"
const DIR: String = "res://world/regions/r7_highland/"
const BOUNDS := Rect2(440, -340, 180, 180)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const BASE: float = 60.0
const VOID_Y: float = BASE - 24.0
## Dưới mức này coi là hư không (mép vách).
const EDGE_Y: float = BASE - 3.0
const VOID_WALL: float = BASE + 14.0
const CLOUD_Y: float = BASE - 11.0

const CENTER := Vector2(530, -250)
const RADIUS: float = 76.0
const GATE := Vector2(478, -199)
const CAMP := Vector2(506, -216)
const STONE_FOREST := Vector2(470, -268)
const BONES := Vector2(540, -228)
const FORGE := Vector2(590, -232)
const WIND_RIDGE := Vector2(503, -304)
const CALDERA := Vector2(552, -290)
const CALDERA_RIM: float = 21.0
## Bán kính lòng chảo phẳng (đấu trường).
const ARENA_RADIUS: float = 14.0
## Hướng khe vào miệng núi lửa (từ tâm chảo ra ngoài, về phía tây nam).
const CALDERA_GAP := Vector2(-0.6, 0.8)
## Đồi: [tâm, bán kính, cao]
const HILLS: Array = [
    [Vector2(470, -268), 20.0, 2.5],
    [Vector2(503, -304), 15.0, 6.5],
    [Vector2(592, -232), 13.0, 1.6],
    [Vector2(455, -235), 10.0, 3.5],
    [Vector2(600, -275), 12.0, 4.0],
]
## Đường mòn đá: [đầu, cuối].
const PATHS: Array = [
    [Vector2(478, -199), Vector2(506, -216)],
    [Vector2(506, -216), Vector2(540, -228)],
    [Vector2(540, -228), Vector2(590, -232)],
    [Vector2(506, -216), Vector2(472, -262)],
    [Vector2(472, -262), Vector2(500, -298)],
    [Vector2(540, -228), Vector2(540, -266)],
    [Vector2(540, -266), Vector2(552, -290)],
]
const PATH_HALF: float = 1.9


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    return sin(at.x * 0.13 + 0.4) * cos(at.y * 0.17 - 0.8) * 0.5 + sin(at.x * 0.047 - at.y * 0.061) * 0.5


static func _seg_distance(at: Vector2, a: Vector2, b: Vector2) -> float:
    return at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))


static func path_distance(at: Vector2) -> float:
    var best: float = INF
    for line: Array in PATHS:
        best = minf(best, _seg_distance(at, line[0], line[1]))
    return best


## Bán kính mép cao nguyên theo hướng (rìa lượn sóng).
static func edge_radius(at: Vector2) -> float:
    var a: float = (at - CENTER).angle()
    # Phình ra phía miệng núi lửa để vành chảo nằm trọn trên cao nguyên.
    var toward: float = maxf(0.0, (at - CENTER).normalized().dot((CALDERA - CENTER).normalized()))
    return RADIUS + 6.0 * sin(a * 3.0 + 0.4) + 4.0 * sin(a * 5.0 + 1.3) + 16.0 * pow(toward, 4.0)


## Độ mở của khe vào chảo (1 = giữa khe, 0 = vành kín).
static func _gap(at: Vector2) -> float:
    var dir: Vector2 = (at - CALDERA).normalized()
    return smoothstep(0.88, 0.97, dir.dot(CALDERA_GAP.normalized()))


static func caldera_distance(at: Vector2) -> float:
    return at.distance_to(CALDERA)


static func height(at: Vector2) -> float:
    var d: float = at.distance_to(CENTER)
    var edge: float = edge_radius(at)
    var h: float = BASE + 0.8 * _n(at)
    for hill: Array in HILLS:
        var t: float = 1.0 - smoothstep(0.0, float(hill[1]), at.distance_to(hill[0]))
        h += float(hill[2]) * t * t * (3.0 - 2.0 * t)
    # Sống núi viền ngoài (thấp ở hướng Cổng Bình Minh để nhìn ra biển mây).
    var toward_gate: float = smoothstep(0.75, 0.95, (at - CENTER).normalized().dot((GATE - CENTER).normalized()))
    h += (5.5 + 2.0 * _n(at * 1.7)) * smoothstep(0.82, 0.97, d / edge) * (1.0 - toward_gate)
    # Miệng núi lửa: vành cao quanh lòng chảo phẳng, khe vào phía tây nam.
    var cd: float = at.distance_to(CALDERA)
    var rim: float = exp(-pow((cd - CALDERA_RIM) / 4.5, 2.0)) * 9.0 * (1.0 - _gap(at) * 0.92)
    var bowl: float = 1.0 - smoothstep(ARENA_RADIUS, CALDERA_RIM - 2.0, cd)
    h = lerpf(h, BASE + 0.4, bowl) + rim * (1.0 - bowl)
    if d > edge:
        # Vách đá dựng đứng rơi xuống hư không.
        h = lerpf(h, VOID_Y, smoothstep(0.0, 4.0, d - edge))
    return h


static func collision_height(at: Vector2) -> float:
    var h: float = height(at)
    return VOID_WALL if h < EDGE_Y else h


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) >= EDGE_Y and at.distance_to(CENTER) < edge_radius(at) - 1.0


## Trong lòng chảo (đấu trường rồng).
static func in_arena(at: Vector2) -> bool:
    return at.distance_to(CALDERA) < ARENA_RADIUS
