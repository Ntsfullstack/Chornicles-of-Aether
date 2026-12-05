extends RefCounted

const DIR := "res://world/regions/r1_forest/"
const KAYKIT := "res://assets/kaykit/forest/models/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
# Bộ Stylized Nature MegaKit (Quaternius, CC0). Thứ tự trong nhóm = ưu tiên khi rải Poisson.
# "cover": "grass" → mọc theo kênh cỏ của splat (cả bãi trống), mặc định theo mật độ rừng.
const SPECIES := [
    {"id": "twisted", "path": NATURE + "TwistedTree_1.gltf", "spacing": 7.5,
        "group": "canopy", "scale": 0.46, "trunk": 0.55, "wind": 0.002, "range": 78.0, "rarity": 0.035, "leaf_tint": "#F08A2C"},
    {"id": "oak_a", "path": NATURE + "CommonTree_4.gltf", "spacing": 6.3,
        "group": "canopy", "scale": 0.82, "trunk": 0.34, "wind": 0.006, "range": 78.0, "rarity": 0.42},
    {"id": "oak_b", "path": NATURE + "CommonTree_3.gltf", "spacing": 6.3,
        "group": "canopy", "scale": 0.9, "trunk": 0.34, "wind": 0.005, "range": 78.0, "rarity": 0.42},
    {"id": "oak_c", "path": NATURE + "CommonTree_5.gltf", "spacing": 6.3,
        "group": "canopy", "scale": 1.1, "trunk": 0.36, "wind": 0.006, "range": 78.0, "rarity": 0.38},
    {"id": "pine_a", "path": NATURE + "Pine_5.gltf", "spacing": 6.3,
        "group": "canopy", "scale": 0.95, "trunk": 0.33, "wind": 0.003, "range": 78.0, "rarity": 0.5},
    {"id": "pine_b", "path": NATURE + "Pine_4.gltf", "spacing": 6.3,
        "group": "canopy", "scale": 0.8, "trunk": 0.33, "wind": 0.003, "range": 78.0, "rarity": 0.2},
    {"id": "bush", "path": NATURE + "Bush_Common.gltf", "spacing": 3.4,
        "group": "shrub", "scale": 1.05, "wind": 0.012, "range": 56.0, "rarity": 0.7, "leaf_tint": "#5F9230"},
    {"id": "fern", "path": NATURE + "Fern_1.gltf", "spacing": 3.4,
        "group": "shrub", "scale": 0.8, "wind": 0.03, "range": 48.0, "rarity": 0.45},
    {"id": "flowers_a", "path": NATURE + "Flower_3_Group.gltf", "spacing": 1.9, "cover": "grass",
        "group": "ground", "scale": 0.62, "wind": 0.05, "range": 32.0, "rarity": 0.1},
    {"id": "flowers_b", "path": NATURE + "Flower_4_Group.gltf", "spacing": 1.9, "cover": "grass",
        "group": "ground", "scale": 0.5, "wind": 0.05, "range": 32.0, "rarity": 0.07},
    {"id": "mushroom", "path": NATURE + "Mushroom_Common.gltf", "spacing": 1.9,
        "group": "ground", "scale": 0.9, "wind": 0.0, "range": 28.0, "rarity": 0.05},
    {"id": "grass", "path": NATURE + "Grass_Common_Short.gltf", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 1.0, "wind": 0.09, "range": 34.0, "rarity": 0.75},
    {"id": "grass_wispy", "path": NATURE + "Grass_Wispy_Short.gltf", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 0.85, "wind": 0.08, "range": 30.0, "rarity": 0.18},
    {"id": "grass_tall", "path": NATURE + "Grass_Common_Tall.gltf", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 0.85, "wind": 0.07, "range": 30.0, "rarity": 0.14},
]

static func key(coord: Vector2i) -> String:
    return "%d_%d" % [coord.x, coord.y]

static func load_points() -> Dictionary:
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "scatter.json"))
    return data if data is Dictionary else {}
