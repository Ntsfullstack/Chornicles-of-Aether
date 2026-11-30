extends RefCounted

const ID: String = "r3_swamp"
const DIR: String = "res://world/regions/r3_swamp/"
const BOUNDS := Rect2(-220, -145, 140, 140)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const WATER_Y: float = 0.18

static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]

const GATE_Z: float = -80.0
const GATE_HEIGHT: float = 0.8
const POOL_A := Vector2(-125, -55)
const POOL_B := Vector2(-184, -106)
const PATHS: Array[Vector2] = [
    Vector2(-80, GATE_Z), Vector2(-150, -77), Vector2(-171, -69),
    Vector2(-128, -36), Vector2(-154, -48), Vector2(-190, -120)
]

static func height(at: Vector2) -> float:
    var hummocks: float = 0.72 + 0.24 * sin(at.x * 0.18) * cos(at.y * 0.19)
    var cut: float = _water_cut(at)
    var rise: float = pow(maxf(0.0, sin(at.x * 0.22 + at.y * 0.08) * cos(at.y * 0.25)), 2.0)
    hummocks += 0.35 * rise * (1.0 - smoothstep(0.25, 1.0, cut))
    var pool_distance: float = minf(at.distance_to(POOL_A), at.distance_to(POOL_B))
    var basin: float = 0.28 * (1.0 - smoothstep(8.0, 17.0, pool_distance))
    var ridge: float = 0.78 * exp(-Vector2((at.x + 157.0) / 25.0, (at.y + 48.0) / 28.0).length_squared())
    var mound: float = 0.64 * exp(-Vector2((at.x + 109.0) / 22.0, (at.y + 118.0) / 18.0).length_squared())
    var landmark: float = 0.84 * (1.0 - smoothstep(6.0, 12.0, at.distance_to(Vector2(-190, -120))))
    var ground: float = hummocks + ridge + mound + landmark - basin - cut
    var gate: float = (1.0 - smoothstep(0.0, 12.0, -80.0 - at.x)) * (1.0 - smoothstep(7.0, 14.0, absf(at.y - GATE_Z)))
    return lerpf(ground, GATE_HEIGHT, gate)

static func path_distance(at: Vector2) -> float:
    var best: float = INF
    for i in range(1, PATHS.size()):
        best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, PATHS[i - 1], PATHS[i])))
    return best

static func _water_cut(at: Vector2) -> float:
    var stream: float = absf(at.y - (-92.0 + sin(at.x * 0.075) * 7.0))
    var branch: float = absf(at.y - (-106.0 + (at.x + 150.0) * 0.42))
    var pool_a: float = at.distance_to(POOL_A)
    var pool_b: float = at.distance_to(POOL_B)
    return maxf(
        maxf(1.17 * (1.0 - smoothstep(1.8, 7.5, stream)), 1.05 * (1.0 - smoothstep(1.0, 6.0, branch))),
        maxf(1.65 * (1.0 - smoothstep(4.0, 12.0, pool_a)), 1.35 * (1.0 - smoothstep(3.0, 11.0, pool_b))))

static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at)

static func water_channel(at: Vector2) -> bool:
    return BOUNDS.has_point(at) and height(at) < WATER_Y

static func is_wading(at: Vector3) -> bool:
    return at.y < WATER_Y - 0.04 and water_channel(Vector2(at.x, at.z))
