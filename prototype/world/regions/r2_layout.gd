extends RefCounted

const ID: String = "r2_coast"
const DIR: String = "res://world/regions/r2_coast/"
const BOUNDS: Rect2 = Rect2(35, -35, 160, 120)
const PIXEL: float = 0.5
const WATER_Y: float = 0.0
const GATE_Z: float = 3.0
const GATE_HALF: float = 4.0
const TERRAIN_LAYER: int = 8

## Sông Cửa Biển: từ cửa sông bờ đông chảy ngược vào đất liền, giữa khu cảng và nông trại/bãi đá,
## kết thúc ở hồ nguồn dưới chân đồi nông trại. Mặt nước = mực biển (WATER_Y), lòng sông cạn lội được.
const RIVER_POINTS: PackedVector2Array = [Vector2(170, 19.6), Vector2(157, 18.6), Vector2(147, 17.2),
    Vector2(139, 16.9), Vector2(130, 17.7), Vector2(122, 18.9), Vector2(114, 19.7), Vector2(106, 19.1),
    Vector2(99.5, 17.6)]
const RIVER_SPRING: Vector2 = Vector2(96.5, 16.9)
const RIVER_SPRING_RADIUS: float = 3.4
const RIVER_BANK: float = 4.0
const RIVER_BOX: Rect2 = Rect2(84, 4, 92, 30)
## Cầu gỗ trên tuyến Cảng cá -> Bãi đá (coast_fishing -> coast_tidepool).
const BRIDGE_CENTER: Vector2 = Vector2(129.4, 17.8)
const BRIDGE_DIR: Vector2 = Vector2(0.4472, 0.8944)
const BRIDGE_DECK_Y: float = 0.9
const BRIDGE_HALF_LENGTH: float = 5.8
const BRIDGE_HALF_WIDTH: float = 1.8

static var _river_line: PackedVector2Array

static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]

static func shore(z: float) -> float:
    return 154.0 + 3.3 * sin(z * 0.12) + 26.0 * exp(-pow((z + 31.0) / 13.0, 2.0))

static func safe_edge(z: float) -> float:
    return shore(z) + 0.85

static func height(at: Vector2) -> float:
    return _carve_river(at, base_height(at))

## Địa hình trước khi đào Sông Cửa Biển.
static func base_height(at: Vector2) -> float:
    var bank: float = shore(at.y) - at.x
    var inland: float = 0.9 + 0.36 * sin(at.x * 0.11) * cos(at.y * 0.085)
    var hill: float = 3.4 * exp(-pow((at.x - 75.0) / 29.0, 2.0) - pow((at.y - 40.0) / 17.0, 2.0))
    var cliff: float = 4.8 * exp(-pow((at.x - 165.0) / 19.0, 2.0) - pow((at.y + 32.0) / 11.0, 2.0))
    var rim: float = (smoothstep(44.0, 82.0, at.y) + (1.0 - smoothstep(-35.0, -28.0, at.y))) * 3.2
    var land: float = (inland + hill + cliff + rim) * smoothstep(-0.5, 9.0, bank)
    var sea: float = -minf(8.0, maxf(0.0, -bank) * 0.28)
    return (land + sea) * smoothstep(35.0, 50.0, at.x)

static func baked_height(at: Vector2) -> float:
    var cell: Vector2 = at.floor()
    var f: Vector2 = at - cell
    var a: float = height(cell)
    var b: float = height(cell + Vector2.RIGHT)
    var c: float = height(cell + Vector2.DOWN)
    var d: float = height(cell + Vector2.ONE)
    if f.x + f.y <= 1.0:
        return a + (b - a) * f.x + (c - a) * f.y
    return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y)

static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and at.x < safe_edge(at.y) - 0.55 and river_edge(at) > 0.35

## Đường tâm sông đã làm mượt (Catmull-Rom, 4 đoạn / nhịp), tính một lần.
static func river_line() -> PackedVector2Array:
    if _river_line.is_empty():
        var pts := RIVER_POINTS
        var last := pts.size() - 1
        for i: int in last:
            var p0: Vector2 = pts[maxi(i - 1, 0)]
            var p1: Vector2 = pts[i]
            var p2: Vector2 = pts[i + 1]
            var p3: Vector2 = pts[mini(i + 2, last)]
            for s: int in 4:
                var t: float = float(s) / 4.0
                var t2: float = t * t
                var t3: float = t2 * t
                _river_line.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
                    + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
        _river_line.append(pts[last])
    return _river_line

## Nửa bề rộng mặt nước: hẹp ở nguồn, mở rộng dần ra cửa biển.
static func river_half_width(x: float) -> float:
    return lerpf(2.3, 4.6, clampf((x - 99.0) / 57.0, 0.0, 1.0))

## Khoảng cách tới mép nước (âm = đang ở trong lòng sông / hồ nguồn).
static func river_edge(at: Vector2) -> float:
    if not RIVER_BOX.has_point(at):
        return INF
    var line := river_line()
    var best: float = INF
    var best_x: float = at.x
    for i: int in line.size() - 1:
        var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
        var d: float = at.distance_squared_to(closest)
        if d < best:
            best = d
            best_x = closest.x
    var edge: float = sqrt(best) - river_half_width(best_x)
    var spring: float = at.distance_to(RIVER_SPRING) - RIVER_SPRING_RADIUS - river_half_width(RIVER_SPRING.x)
    return minf(edge, spring)

static func on_bridge(at: Vector2) -> bool:
    var local: Vector2 = at - BRIDGE_CENTER
    return absf(local.dot(BRIDGE_DIR)) < BRIDGE_HALF_LENGTH and absf(local.cross(BRIDGE_DIR)) < BRIDGE_HALF_WIDTH

static func _carve_river(at: Vector2, h: float) -> float:
    var edge: float = river_edge(at)
    if edge >= RIVER_BANK:
        return h
    var river: float
    if edge < 0.0:
        river = -0.08 - 0.72 * smoothstep(0.0, 1.9, -edge)
    else:
        river = lerpf(-0.08, h, smoothstep(0.0, RIVER_BANK, edge))
    var carved: float = minf(h, river)
    # Hai đầu cầu: nền dốc nhẹ lên tới mặt cầu (dưới nhịp cầu vẫn là lòng sông).
    var local: Vector2 = at - BRIDGE_CENTER
    var along: float = absf(local.dot(BRIDGE_DIR))
    var side: float = maxf(0.0, absf(local.cross(BRIDGE_DIR)) - BRIDGE_HALF_WIDTH)
    if along > BRIDGE_HALF_LENGTH - 0.5 and side < 3.0:
        var apron: float = BRIDGE_DECK_Y - 0.05 - 0.3 * maxf(0.0, along - BRIDGE_HALF_LENGTH + 0.2) - 0.45 * side
        carved = maxf(carved, apron)
    return carved
