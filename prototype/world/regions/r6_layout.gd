extends RefCounted
## Thánh Điện Nhật Nguyệt (R6): quần đảo bay trên biển mây, cao BASE m. Tới bằng Cổng Sao từ Vịnh Xác Tàu.
## Ngoài đảo là hư không: va chạm bị nâng thành vách vô hình (không rơi khỏi mép).

const ID: String = "r6_temple"
const DIR: String = "res://world/regions/r6_temple/"
const BOUNDS := Rect2(-250, 80, 180, 160)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const BASE: float = 70.0
const VOID_Y: float = BASE - 24.0
## Dưới mức này coi là hư không (mép vách).
const EDGE_Y: float = BASE - 3.0
const VOID_WALL: float = BASE + 14.0
const CLOUD_Y: float = BASE - 11.0

const PORTAL := Vector2(-90, 220)
const SUN := Vector2(-100, 140)
const MOON := Vector2(-225, 205)
const TEMPLE := Vector2(-160, 175)
const SANCTUM := Vector2(-200, 105)
## [tâm, bán kính, độ cao đỉnh so với BASE]
const ISLES: Array = [
    [Vector2(-90, 220), 14.0, 0.0],
    [Vector2(-100, 140), 20.0, 1.0],
    [Vector2(-225, 205), 20.0, 1.0],
    [Vector2(-160, 175), 26.0, 3.0],
    [Vector2(-200, 105), 16.0, 5.0],
]
## Cầu đá nối đảo: [đầu, cuối].
const BRIDGES: Array = [
    [Vector2(-98, 212), Vector2(-137, 190)],
    [Vector2(-93, 207), Vector2(-99, 158)],
    [Vector2(-114, 153), Vector2(-138, 166)],
    [Vector2(-207, 199), Vector2(-183, 186)],
    [Vector2(-172, 153), Vector2(-192, 119)],
]
const BRIDGE_HALF: float = 2.4
## Đường lát đá trên đảo (mặt nạ đường cho shader).
const PATHS: Array = [
    [Vector2(-86, 222), Vector2(-98, 212)],
    [Vector2(-137, 190), Vector2(-160, 175)],
    [Vector2(-138, 166), Vector2(-160, 175)],
    [Vector2(-183, 186), Vector2(-160, 175)],
    [Vector2(-172, 153), Vector2(-160, 175)],
    [Vector2(-114, 153), Vector2(-100, 140)],
    [Vector2(-207, 199), Vector2(-225, 205)],
    [Vector2(-192, 119), Vector2(-200, 105)],
]
const PATH_HALF: float = 1.8


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    return sin(at.x * 0.19 + 0.7) * cos(at.y * 0.23 - 1.1) * 0.5 + sin(at.x * 0.061 + at.y * 0.083) * 0.5


static func _seg_distance(at: Vector2, a: Vector2, b: Vector2) -> float:
    return at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))


static func path_distance(at: Vector2) -> float:
    var best: float = INF
    for line: Array in PATHS:
        best = minf(best, _seg_distance(at, line[0], line[1]))
    for bridge: Array in BRIDGES:
        best = minf(best, _seg_distance(at, bridge[0], bridge[1]))
    return best


static func _isle(at: Vector2, center: Vector2, radius: float, top: float) -> float:
    var angle: float = (at - center).angle()
    var wobble: float = 1.0 + 0.09 * sin(angle * 3.0 + center.x * 0.1) + 0.05 * sin(angle * 7.0 + center.y)
    var d: float = at.distance_to(center) / wobble
    if d > radius:
        # Vách đá dựng đứng rơi xuống hư không.
        return lerpf(BASE + top - 1.5, VOID_Y, smoothstep(0.0, 3.0, d - radius))
    var rim: float = smoothstep(radius * 0.8, radius, d)
    return BASE + top - 1.5 * rim + 0.35 * _n(at) * (1.0 - rim)


static func _bridge_height(at: Vector2) -> float:
    var best: float = VOID_Y
    for bridge: Array in BRIDGES:
        var a: Vector2 = bridge[0]
        var b: Vector2 = bridge[1]
        var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, a, b)
        var d: float = at.distance_to(closest)
        if d > BRIDGE_HALF + 3.0:
            continue
        var t: float = clampf((closest - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
        var deck: float = lerpf(_top_at(a), _top_at(b), t)
        best = maxf(best, lerpf(deck, VOID_Y, smoothstep(BRIDGE_HALF, BRIDGE_HALF + 3.0, d)))
    return best


## Độ cao mặt đảo gần nhất (không gồm cầu) để cầu nối êm hai đầu.
static func _top_at(at: Vector2) -> float:
    var h: float = VOID_Y
    for isle: Array in ISLES:
        h = maxf(h, _isle(at, isle[0], isle[1], isle[2]))
    return maxf(h, BASE - 1.5)


static func height(at: Vector2) -> float:
    var h: float = VOID_Y
    for isle: Array in ISLES:
        h = maxf(h, _isle(at, isle[0], isle[1], isle[2]))
    return maxf(h, _bridge_height(at))


static func collision_height(at: Vector2) -> float:
    var h: float = height(at)
    return VOID_WALL if h < EDGE_Y else h


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) >= EDGE_Y
