extends RefCounted

const ID: String = "r2_coast"
const DIR: String = "res://world/regions/r2_coast/"
const BOUNDS: Rect2 = Rect2(35, -35, 160, 120)
const PIXEL: float = 0.5
const WATER_Y: float = 0.0
const GATE_Z: float = 3.0
const GATE_HALF: float = 4.0
const TERRAIN_LAYER: int = 8

static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]

static func shore(z: float) -> float:
    return 154.0 + 3.3 * sin(z * 0.12) + 26.0 * exp(-pow((z + 31.0) / 13.0, 2.0))

static func safe_edge(z: float) -> float:
    return shore(z) + 0.85

static func height(at: Vector2) -> float:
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
    return BOUNDS.has_point(at) and at.x < safe_edge(at.y) - 0.55
