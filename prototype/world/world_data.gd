class_name WorldData
extends RefCounted

const R7Layout = preload("res://prototype/world/regions/r7_layout.gd")
const R8Layout = preload("res://prototype/world/regions/r8_layout.gd")
const R9Layout = preload("res://prototype/world/regions/r9_layout.gd")
const Late = preload("res://prototype/world/late_layouts.gd")
const DATA_PATH := "res://data/world/regions.json"

var _regions: Dictionary = {}
var _pois: Dictionary = {}

func _init() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not (parsed is Dictionary):
        return
    for raw_region in parsed.get("regions", []):
        if not (raw_region is Dictionary):
            continue
        var region: Dictionary = raw_region.duplicate(true)
        var id := str(region.get("id", ""))
        if id.is_empty():
            continue
        _regions[id] = region
        for raw_poi in region.get("pois", []):
            if raw_poi is Dictionary:
                var coords: Array = raw_poi.get("pos", [])
                if id == R7Layout.ID and raw_poi.get("type") != "spawn_zone" and coords.size() == 3:
                    coords[1] = R7Layout.height(Vector2(float(coords[0]), float(coords[2])))
                elif id == R8Layout.ID and raw_poi.get("type") != "spawn_zone" and coords.size() == 3:
                    coords[1] = R8Layout.height(Vector2(float(coords[0]), float(coords[2])))
                elif id == R9Layout.ID and raw_poi.get("type") != "spawn_zone" and coords.size() == 3:
                    coords[1] = R9Layout.height(Vector2(float(coords[0]), float(coords[2])))
                elif Late.has(id) and raw_poi.get("type") != "spawn_zone" and coords.size() == 3:
                    coords[1] = Late.height(id, Vector2(float(coords[0]), float(coords[2])))
                var item: Dictionary = raw_poi.duplicate(true)
                item["region"] = id
                _pois[str(item.get("id", ""))] = item

func poi(id: String) -> Dictionary:
    return _pois.get(id, {}).duplicate(true)

func poi_position(id: String) -> Vector3:
    var item: Dictionary = _pois.get(id, {})
    var coords: Array = item.get("pos", [])
    if coords.size() < 3:
        return Vector3.INF
    return Vector3(float(coords[0]), float(coords[1]), float(coords[2]))

func pois_of_type(region: String, type: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var data: Dictionary = _regions.get(region, {})
    for raw_poi in data.get("pois", []):
        if raw_poi is Dictionary and str(raw_poi.get("type", "")) == type:
            result.append(poi(str(raw_poi["id"])))
    return result

func region_bounds(id: String) -> Rect2:
    var data: Dictionary = _regions.get(id, {})
    var values: Array = data.get("bounds", [])
    if values.size() < 4:
        return Rect2(-27.0, -27.0, 54.0, 54.0)
    return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))

func region_origin(id: String) -> Vector3:
    var data: Dictionary = _regions.get(id, {})
    var values: Array = data.get("origin", [0.0, 0.0, 0.0])
    if values.size() < 3:
        return Vector3.ZERO
    return Vector3(float(values[0]), float(values[1]), float(values[2]))

func region_ids() -> Array[String]:
    var ids: Array[String] = []
    ids.assign(_regions.keys())
    return ids

## [cấp thấp nhất, cấp cao nhất] của vùng; [] nếu vùng không giới hạn (Làng, hầm).
func region_level_range(id: String) -> Array:
    var data: Dictionary = _regions.get(id, {})
    return data.get("level_range", [])

func region_name(id: String) -> String:
    var data: Dictionary = _regions.get(id, {})
    return str(data.get("name", id))

func region_pois(id: String) -> Array[Dictionary]:
    var data: Dictionary = _regions.get(id, {})
    var pois: Array[Dictionary] = []
    pois.assign(data.get("pois", []).duplicate(true))
    return pois

func trail(id: String) -> Array[String]:
    var data: Dictionary = _regions.get(id, {})
    var stops: Array[String] = []
    stops.assign(data.get("trail", []))
    return stops

func routes(id: String) -> Array:
    var data: Dictionary = _regions.get(id, {})
    return data.get("routes", [trail(id)]).duplicate(true)

func chunk_size(id: String) -> int:
    var data: Dictionary = _regions.get(id, {})
    return int(data.get("chunk_size", 32))

func map_markers(region: String) -> Array[Dictionary]:
    const KINDS := {"npc": &"npc", "shop": &"shop", "forge": &"forge",
        "dungeon_gate": &"gate", "landmark": &"place", "camp": &"place", "viewpoint": &"place",
        "shrine": &"shrine", "stables": &"stables", "tavern": &"tavern", "townhall": &"townhall",
        "workshop": &"forge", "well": &"well"}
    var markers: Array[Dictionary] = []
    var data: Dictionary = _regions.get(region, {})
    for item: Dictionary in data.get("pois", []):
        var kind: StringName = KINDS.get(item["type"], &"")
        if kind == &"" or not bool(item.get("on_map", true)):
            continue
        markers.append({"kind": kind, "label": item["name"],
            "position": poi_position(str(item["id"]))})
    return markers
