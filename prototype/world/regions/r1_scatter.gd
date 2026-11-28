extends RefCounted

const DIR := "res://world/regions/r1_forest/"
const KAYKIT := "res://assets/kaykit/forest/models/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const SPECIES := [
    {"id": "broadleaf", "path": KAYKIT + "Tree_1_A_Color1.gltf", "spacing": 5.1,
        "group": "canopy", "scale": 1.7, "trunk": 0.37, "wind": 0.007},
    {"id": "pine", "path": KAYKIT + "Tree_4_A_Color1.gltf", "spacing": 5.1,
        "group": "canopy", "scale": 1.5, "trunk": 0.33, "wind": 0.004},
    {"id": "old_oak", "path": NATURE + "CommonTree_5.gltf", "spacing": 5.1,
        "group": "canopy", "scale": 1.25, "trunk": 0.47, "wind": 0.005, "rarity": 0.13},
    {"id": "shrub", "path": KAYKIT + "Bush_1_A_Color1.gltf", "spacing": 3.6,
        "group": "shrub", "scale": 5.0, "wind": 0.006, "range": 60.0},
    {"id": "fern", "path": NATURE + "Fern_1.gltf", "spacing": 3.6,
        "group": "shrub", "scale": 0.22, "wind": 0.05, "range": 60.0, "rarity": 0.4},
    {"id": "grass", "path": KAYKIT + "Grass_1_B_Color1.gltf", "spacing": 1.95,
        "group": "ground", "scale": 1.8, "wind": 0.11, "range": 35.0},
    {"id": "flowers", "path": NATURE + "Flower_4_Single.gltf", "spacing": 1.95,
        "group": "ground", "scale": 0.3, "wind": 0.045, "range": 35.0, "rarity": 0.25},
]

static func key(coord: Vector2i) -> String:
    return "%d_%d" % [coord.x, coord.y]

static func load_points() -> Dictionary:
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "scatter.json"))
    return data if data is Dictionary else {}
