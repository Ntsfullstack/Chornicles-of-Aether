extends RefCounted
## R11 Vực Thẳm (cấp 100, Chương 11): mặt biển đêm dưới một bầu trời vỡ, soi ngược thế giới bên trên.
## Khe nứt ở Sa Mạc thả người chơi ở Bờ Rơi (tây). Đốm Lửa Cuối → Làng Trong Bóng → Hải Đăng Ngược (đông, Nyx);
## nhánh bắc: Rừng Hoá Đá (tinh anh Bóng Của Bạn); nhánh tây nam: Hầm Ký Ức; nhánh nam: Nghĩa Địa Sao.
## Biển đêm nông, lội được nhưng chậm; vách đá quanh rìa trừ phía nam (chỗ camera).

const ID: String = "r11_abyss"
const DIR: String = "res://world/regions/r11_abyss/"
const BOUNDS := Rect2(760, -110, 192, 160)
const CHUNK_SIZE: int = 32
const TERRAIN_LAYER: int = 8
const BASE: float = 20.6
const WATER_Y: float = 19.4
const SEA_FLOOR: float = 18.5

const LANDING := Vector2(778, -30)        # Bờ Rơi
const CAMP := Vector2(814, -32)           # Đốm Lửa Cuối
const VILLAGE := Vector2(866, -18)        # Làng Trong Bóng
const VILLAGE_RADIUS: float = 15.0
const VILLAGE_HEIGHT: float = 21.0
const FOREST := Vector2(880, -82)         # Rừng Hoá Đá
const FOREST_RADIUS: float = 14.0
const FOREST_HEIGHT: float = 23.0
const STARS := Vector2(878, 26)           # Nghĩa Địa Sao
const TOWER := Vector2(926, -42)          # Hải Đăng Ngược (boss)
const TOWER_RADIUS: float = 15.0
const TOWER_HEIGHT: float = 24.0
const DUNGEON_GATE := Vector2(800, 24)    # Hầm Ký Ức

const PATH: Array[Vector3] = [
	Vector3(770, 21.6, -30), Vector3(792, 21.0, -34), Vector3(814, 21.0, -32), Vector3(840, 20.6, -24),
	Vector3(866, VILLAGE_HEIGHT, -18), Vector3(890, 21.6, -24), Vector3(908, 22.8, -34), Vector3(926, TOWER_HEIGHT, -42),
]
const BRANCHES: Array = [
	[Vector3(866, VILLAGE_HEIGHT, -18), Vector3(868, 20.8, -40), Vector3(876, 21.8, -60), Vector3(880, FOREST_HEIGHT, -82)],
	[Vector3(814, 21.0, -32), Vector3(808, 20.6, -10), Vector3(802, 20.8, 8), Vector3(800, 21.2, 24)],
	[Vector3(866, VILLAGE_HEIGHT, -18), Vector3(872, 20.6, 4), Vector3(878, 20.8, 26)],
	[Vector3(800, 21.2, 24), Vector3(828, 20.6, 30), Vector3(854, 20.6, 30), Vector3(878, 20.8, 26)],
]
const PATH_HALF: float = 3.0
## Trăng tím lạnh, bóng xanh thẫm, sương gần: chỉ ánh đèn là ấm.
const MOOD := {"sun": Color("#CFD4FF"), "energy": 1.0, "ambient": Color("#6E74B4"), "fog": Color("#171235"),
	"fog_range": Vector3(0.9, 26.0, 96.0), "music": &"abyss"}
const EDGE_WALL: float = 13.0
const SOUTH_MARGIN: float = 10.0

const SWITCHES := {"ids": ["abyss_lantern_1", "abyss_lantern_2", "abyss_lantern_3"], "event": "abyss_lanterns",
	"label": "Thắp ba ngọn đèn", "step": "Ngọn đèn đã cháy lại", "done": "Ba ngọn đèn soi lối tới Hải Đăng Ngược"}
const CHAPTER: int = 11
const LAST_QUEST: String = "ch11_epilogue"
const TRAVEL := {"from": "r10_glass", "from_poi": "glass_rift", "to_poi": "abyss_landing", "quest": "ch11_opening",
	"prompt": "Bước qua khe nứt", "model": "res://prototype/world/rift_gate.tscn"}

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite


static func chunk_path(coord: Vector2i) -> String:
	return DIR + "chunks/chunk_%d_%d.res" % [coord.x, coord.y]


static func _n(at: Vector2) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 1111
		_noise.frequency = 0.024
		_noise.fractal_octaves = 2
	return _noise.get_noise_2dv(at)


static func _d(at: Vector2) -> float:
	if _detail == null:
		_detail = FastNoiseLite.new()
		_detail.seed = 1112
		_detail.frequency = 0.1
	return _detail.get_noise_2dv(at)


static func path_sample(at: Vector2) -> Vector2:
	var best := Vector2(INF, 0.0)
	for line: Array in [PATH] + BRANCHES:
		for i: int in range(1, line.size()):
			var a: Vector3 = line[i - 1]
			var b: Vector3 = line[i]
			var pa := Vector2(a.x, a.z)
			var pb := Vector2(b.x, b.z)
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, pa, pb)
			var d: float = at.distance_to(closest)
			if d < best.x:
				best = Vector2(d, lerpf(a.y, b.y, clampf(pa.distance_to(closest) / pa.distance_to(pb), 0.0, 1.0)))
	return best


static func path_distance(at: Vector2) -> float:
	return path_sample(at).x


static func _pad(h: float, at: Vector2, center: Vector2, radius: float, level: float, soft: float) -> float:
	return lerpf(h, level, 1.0 - smoothstep(radius, radius + soft, at.distance_to(center)))


static func height(at: Vector2) -> float:
	var info: Vector2 = path_sample(at)
	# Đảo: đất nổi quanh đường mòn và ở vài gò nhiễu, còn lại là đáy biển đêm.
	var island: float = maxf(1.0 - smoothstep(9.0, 15.0, info.x + _n(at) * 7.0), smoothstep(0.10, 0.30, _n(at * 1.15 + Vector2(500, 0))))
	var h: float = lerpf(SEA_FLOOR + _d(at) * 0.12, BASE + _n(at * 1.6) * 1.1 + _d(at) * 0.2, island)
	var edge: float = minf(minf(at.x - BOUNDS.position.x, BOUNDS.end.x - at.x), at.y - BOUNDS.position.y)
	h += (1.0 - smoothstep(3.0, 16.0, edge + _n(at) * 5.0)) * EDGE_WALL
	h = _pad(h, at, VILLAGE, VILLAGE_RADIUS, VILLAGE_HEIGHT, 7.0)
	h = _pad(h, at, FOREST, FOREST_RADIUS, FOREST_HEIGHT, 8.0)
	h = _pad(h, at, TOWER, TOWER_RADIUS, TOWER_HEIGHT, 8.0)
	h = _pad(h, at, CAMP, 9.0, 21.0, 7.0)
	h = _pad(h, at, LANDING, 6.0, 21.6, 6.0)
	h = _pad(h, at, STARS, 11.0, 20.8, 6.0)
	h = _pad(h, at, DUNGEON_GATE, 5.0, 21.2, 6.0)
	return lerpf(h, info.y + _d(at) * 0.08, 1.0 - smoothstep(PATH_HALF, PATH_HALF + 6.0, info.x))


static func is_water(at: Vector2) -> bool:
	return BOUNDS.has_point(at) and height(at) < WATER_Y - 0.05


static func walkable(at: Vector2) -> bool:
	return BOUNDS.has_point(at) and not is_water(at)


## Vân tím phát sáng trong đá 0..1: chỉ quanh Hải Đăng Ngược.
static func vein(at: Vector2) -> float:
	return 1.0 - smoothstep(TOWER_RADIUS * 0.8, TOWER_RADIUS * 1.7, at.distance_to(TOWER) + _d(at) * 3.0)


## Cỏ ma: quanh Làng Trong Bóng và Đốm Lửa Cuối.
static func ghost_grass(at: Vector2) -> float:
	var near: float = minf(at.distance_to(VILLAGE) / 26.0, at.distance_to(CAMP) / 17.0)
	return clampf((1.0 - smoothstep(0.7, 1.05, near + _d(at) * 0.18)) * (0.55 + 0.45 * _n(at * 3.0)) * 1.3, 0.0, 1.0)


static func vertex_color(at: Vector2, _h: float, road: float, steep: float) -> Color:
	return Color(road, steep, vein(at), ghost_grass(at))


static func map_color(at: Vector2, _h: float, slope: float) -> Color:
	if is_water(at):
		return Color("#1B1740").lerp(Color("#2A2560"), 0.5 + 0.5 * _d(at))
	var land: Color = Color("#4A4478").lerp(Color("#5D558F"), 0.5 + 0.5 * _n(at * 1.4))
	land = land.lerp(Color("#332D5A"), smoothstep(0.2, 0.5, slope))
	land = land.lerp(Color("#4D7F8C"), ghost_grass(at) * 0.8)
	land = land.lerp(Color("#A678E8"), vein(at) * 0.7)
	var path: float = 1.0 - smoothstep(PATH_HALF * 0.6, PATH_HALF + 0.6, path_distance(at))
	return land.lerp(Color("#B9B2D8"), path * 0.85)
