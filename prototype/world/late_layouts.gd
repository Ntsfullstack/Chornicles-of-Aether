extends RefCounted
## Các vùng thêm sau bản 2.0 (R10 trở đi). Thêm vùng mới = thêm một dòng ở ALL + file layout + builder + dữ liệu;
## prototype_main, prototype_player, world_data và các tool đều đọc danh sách này.
## Layout phải có: ID, DIR, BOUNDS, CHUNK_SIZE, height(), walkable(), is_water(), path_distance(), vertex_color(), map_color(),
## SOUTH_MARGIN, CHAPTER, LAST_QUEST, SWITCHES, TRAVEL, MOOD {sun, energy, ambient, fog, fog_range (mật độ, bắt đầu, kết thúc), music}, LANDING.

const ALL := {
	"r10_glass": preload("res://prototype/world/regions/r10_layout.gd"),
	"r11_abyss": preload("res://prototype/world/regions/r11_layout.gd"),
}


static func has(id: String) -> bool:
	return ALL.has(id)


## Vùng chứa điểm này ("" nếu không phải vùng thêm sau).
static func region_at(at: Vector3) -> String:
	for id: String in ALL:
		if (ALL[id].BOUNDS as Rect2).has_point(Vector2(at.x, at.z)):
			return id
	return ""


static func bounds_at(at: Vector3) -> Rect2:
	var id: String = region_at(at)
	return ALL[id].BOUNDS if not id.is_empty() else Rect2()


static func height(id: String, at: Vector2) -> float:
	return ALL[id].height(at)


static func walkable(id: String, at: Vector2) -> bool:
	return ALL[id].walkable(at)


static func is_wading(at: Vector3) -> bool:
	var id: String = region_at(at)
	return not id.is_empty() and ALL[id].is_water(Vector2(at.x, at.z)) and at.y < ALL[id].WATER_Y - 0.04
