extends RefCounted
## Đỉnh Tinh Tú (R4): núi phía bắc Rừng Lam Vụ. Địa hình giải tích — chân núi rừng thông (nam),
## đèo đá có vách bậc thang, cao nguyên tàn tích (tây), đỉnh có đài thiên văn (bắc).

const ID: String = "r4_peak"
const DIR: String = "res://world/regions/r4_peak/"
## Nới sang x = -80 (đèo tây ↔ R8 Rừng Nấm) và x = 80 (đèo đông ↔ R9 Đồng Tuyết).
const BOUNDS := Rect2(-80, -315, 160, 120)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const SOUTH_Z: float = -195.0
## Đèo từ R1 vào: mép nam R4.
const GATE := Vector2(42, -195)
const GATE_HEIGHT: float = 8.0
const PLATEAU := Vector2(-28, -266)
const PLATEAU_RADIUS: float = 21.0
const PLATEAU_HEIGHT: float = 23.5
const SUMMIT := Vector2(6, -296)
const SUMMIT_RADIUS: float = 13.0
const SUMMIT_HEIGHT: float = 34.0
const SNOW_LINE: float = 27.0
## Đường mòn chính (x, z, độ cao mặt đường).
const PATH: Array[Vector3] = [
    Vector3(42, 8.0, -194), Vector3(40, 9.6, -208), Vector3(26, 11.4, -219),
    Vector3(4, 13.6, -229), Vector3(-22, 16.2, -236), Vector3(-41, 19.0, -248),
    Vector3(-38, 22.0, -259), Vector3(-28, PLATEAU_HEIGHT, -266), Vector3(-10, 25.5, -274),
    Vector3(8, 28.4, -280), Vector3(14, 31.2, -288), Vector3(6, SUMMIT_HEIGHT, -296),
]
const PATH_HALF: float = 3.2
## Đèo nối vùng mới: tây (R8, 19,5 m) và đông (R9, 30,5 m), cắt qua vách biên.
const PASSES: Array = [
    [Vector3(-80, 19.5, -252), Vector3(-61, 19.4, -251), Vector3(-41, 19.0, -248)],
    [Vector3(14, 31.2, -288), Vector3(48, 31.0, -292), Vector3(80, 30.5, -292)],
]
const WEST_PASS := Vector2(-80, -252)
const EAST_PASS := Vector2(80, -292)

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite
static var _r1: Image


static func chunk_path(coord: Vector2i) -> String:
    return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
    if _noise == null:
        _noise = FastNoiseLite.new()
        _noise.seed = 4242
        _noise.frequency = 0.045
        _detail = FastNoiseLite.new()
        _detail.seed = 977
        _detail.frequency = 0.16
    return _noise.get_noise_2dv(at)


static func _d(at: Vector2) -> float:
    _n(at)
    return _detail.get_noise_2dv(at)


## Khoảng cách tới đường mòn (x) và độ cao mặt đường ở điểm gần nhất (y).
static func path_sample(at: Vector2) -> Vector2:
    var best := Vector2(INF, 0.0)
    var lines: Array = [PATH] + PASSES
    for line: Array in lines:
        for i in range(1, line.size()):
            var a := Vector2(line[i - 1].x, line[i - 1].z)
            var b := Vector2(line[i].x, line[i].z)
            var seg := b - a
            var t: float = clampf((at - a).dot(seg) / seg.length_squared(), 0.0, 1.0)
            var dist: float = at.distance_to(a + seg * t)
            if dist < best.x:
                best = Vector2(dist, lerpf(line[i - 1].y, line[i].y, t))
    return best


static func path_distance(at: Vector2) -> float:
    return path_sample(at).x


## Độ cao nền chưa có đường: dốc lên phía bắc + vách bậc thang lượn sóng + vách biên.
static func _raw(at: Vector2) -> float:
    var north: float = SOUTH_Z - at.y
    var blend: float = _n(at)
    var base: float = 8.0 + north * 0.215 + blend * 3.0
    # Bậc thang: thềm phẳng, vách dựng (tạo đèo — đường mòn là lối đi dễ).
    var step: float = 5.5
    var t: float = (base + blend * 2.5) / step
    var terrace: float = (floorf(t) + smoothstep(0.6, 1.0, t - floorf(t))) * step
    var height: float = lerpf(base, terrace, 0.65) + _d(at) * 0.6
    # Vách biên đông/tây/bắc dựng đứng; nam khớp với sống núi R1.
    var side: float = minf(at.x - BOUNDS.position.x, BOUNDS.end.x - at.x)
    var top: float = at.y - BOUNDS.position.y
    var edge: float = minf(side, top) + blend * 3.0
    var opening: float = maxf(1.0 - smoothstep(8.0, 16.0, at.distance_to(WEST_PASS)), 1.0 - smoothstep(8.0, 16.0, at.distance_to(EAST_PASS)))
    height += 16.0 * (1.0 - smoothstep(2.0, 14.0, edge)) * (1.0 - opening)
    # Mỏm đá lớn nhô giữa đèo (mốc che tầm nhìn, tạo hẻm).
    height += 9.0 * exp(-Vector2((at.x - 2.0) / 11.0, (at.y + 250.0) / 8.0).length_squared())
    height += 7.0 * exp(-Vector2((at.x + 52.0) / 9.0, (at.y + 222.0) / 12.0).length_squared())
    # Đỉnh: khối núi nhô lên quanh đài thiên văn.
    height += 6.0 * exp(-Vector2((at.x - SUMMIT.x) / 26.0, (at.y - SUMMIT.y) / 18.0).length_squared())
    return height


static func _carved(at: Vector2) -> float:
    var height: float = _raw(at)
    var info: Vector2 = path_sample(at)
    # Cao nguyên và đỉnh phẳng.
    var plateau: float = 1.0 - smoothstep(PLATEAU_RADIUS * 0.7, PLATEAU_RADIUS * 1.25, at.distance_to(PLATEAU) + _n(at) * 4.0)
    height = lerpf(height, PLATEAU_HEIGHT + _d(at) * 0.35, plateau)
    var summit: float = 1.0 - smoothstep(SUMMIT_RADIUS * 0.75, SUMMIT_RADIUS * 1.5, at.distance_to(SUMMIT))
    height = lerpf(height, SUMMIT_HEIGHT, summit)
    # Đường mòn: lát phẳng theo độ cao đường, hai bên dốc dần.
    var road: float = 1.0 - smoothstep(PATH_HALF, PATH_HALF + 6.5, info.x)
    height = lerpf(height, info.y + _d(at) * 0.15, road)
    return height


## Độ cao R1 ở mép nam (để hai vùng khớp mép, không hở).
static func _r1_edge(x: float) -> float:
    if _r1 == null:
        var tex := load("res://world/regions/r1_forest/heightmap.png") as Texture2D
        _r1 = tex.get_image() if tex != null else Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
    var R1 := preload("res://prototype/world/regions/r1_layout.gd")
    return R1.baked_height(_r1, Vector2(clampf(x + 80.0, 0.0, 159.0), 0.0))


static func height(at: Vector2) -> float:
    var h: float = _carved(at)
    var north: float = SOUTH_Z - at.y
    if north < 10.0:
        h = lerpf(_r1_edge(at.x), h, smoothstep(0.0, 10.0, north))
    return h


static func walkable(at: Vector2) -> bool:
    return BOUNDS.has_point(at)


## Mức tuyết 0..1 (dùng cho shader và rải cây).
static func snow(at: Vector2, h: float) -> float:
    return smoothstep(SNOW_LINE - 2.0, SNOW_LINE + 5.0, h + _n(at) * 3.0)
