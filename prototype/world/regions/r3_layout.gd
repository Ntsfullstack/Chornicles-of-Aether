extends RefCounted

const ID: String = "r3_swamp"
const DIR: String = "res://world/regions/r3_swamp/"
const BOUNDS := Rect2(-220, -145, 140, 140)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const WATER_Y: float = 0.18

static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]

static func height(at: Vector2) -> float:
    var swamp := 0.55 + 0.28 * sin(at.x * 0.11) * cos(at.y * 0.08)
    var ridge := 1.9 * exp(-pow((at.x + 156.0) / 25.0, 2.0) - pow((at.y + 48.0) / 34.0, 2.0))
    var mound := 1.1 * exp(-pow((at.x + 104.0) / 22.0, 2.0) - pow((at.y + 118.0) / 18.0, 2.0))
    var pools := 0.36 * sin(at.x * 0.23 + at.y * 0.13)
    return swamp + ridge + mound - maxf(0.0, pools) * 0.45

static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at)
