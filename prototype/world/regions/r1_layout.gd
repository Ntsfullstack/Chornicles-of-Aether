extends RefCounted

const ID := "r1_forest"
const DIR := "res://world/regions/r1_forest/"
const MAP_BASE := "res://assets/ui/map/r1_forest_map_base.png"
const PIXEL := 0.5
const HEIGHT_MIN := -3.0
const HEIGHT_MAX := 21.0
const WATER_Y := 0.24
const STREAM_BANK_LIMIT := 7.0
const BRIDGE_CENTER := Vector3(0.0, 1.0, -105.0)
const BRIDGE_HALF_LENGTH := 5.5
const BRIDGE_HALF_WIDTH := 1.8
const BRIDGE_END := BRIDGE_HALF_LENGTH + 0.3
const TERRAIN_LAYER := 8

static func stream_z(x: float) -> float:
    return -105.0 + 0.26 * x + sin(x * 0.093) * 2.0

static func is_wading(at: Vector3) -> bool:
    return at.y < WATER_Y - 0.04 and absf(at.z - stream_z(at.x)) < STREAM_BANK_LIMIT

static func under_bridge(at: Vector3) -> bool:
    var local := at - BRIDGE_CENTER
    return absf(local.x) < BRIDGE_HALF_WIDTH and absf(local.z) < BRIDGE_END and local.y < -0.25

static func encode_height(height: float) -> Color:
    var value := roundi(inverse_lerp(HEIGHT_MIN, HEIGHT_MAX, height) * 65535.0)
    return Color8(value >> 8, value & 255, value >> 8)

static func height_at(image: Image, pixel: Vector2i) -> float:
    var sample := image.get_pixelv(pixel.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))
    return lerpf(HEIGHT_MIN, HEIGHT_MAX, float(sample.r8 * 256 + sample.g8) / 65535.0)

static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]

# Match the baked mesh diagonal so props sit on the same surface as the player.
static func baked_height(image: Image, local: Vector2) -> float:
    var cell := local.floor()
    var f := local - cell
    var pixel := Vector2i(cell / PIXEL)
    var stride := roundi(1.0 / PIXEL)
    var a := height_at(image, pixel)
    var b := height_at(image, pixel + Vector2i(stride, 0))
    var c := height_at(image, pixel + Vector2i(0, stride))
    var d := height_at(image, pixel + Vector2i(stride, stride))
    if f.x + f.y <= 1.0:
        return a + (b - a) * f.x + (c - a) * f.y
    return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y)
