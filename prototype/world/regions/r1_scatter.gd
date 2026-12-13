extends RefCounted

const DIR := "res://world/regions/r1_forest/"
const KAYKIT := "res://assets/kaykit/forest/models/"
const NATURE := "res://assets/quaternius/stylized_nature/glTF/"
const CUSTOM_TREES := "res://assets/custom/environment/trees/"
const CUSTOM_FOLIAGE := "res://assets/custom/environment/foliage/"
# Bộ cây & thảm thực vật Rừng Lam Vụ: nâng cấp đa tầng + thêm Liễu Rủ & Cây Hoa + cỏ/hoa Blender 5.3.
# "cover": "grass" → mọc theo kênh cỏ của splat (cả bãi trống), mặc định theo mật độ rừng.
const SPECIES := [
    {"id": "twisted", "path": CUSTOM_TREES + "r1_twisted_autumn.glb", "spacing": 7.5,
        "group": "canopy", "scale": 0.46, "trunk": 0.55, "wind": 0.002, "range": 68.0, "rarity": 0.035},
    {"id": "oak_a", "path": CUSTOM_TREES + "r1_oak_a.glb", "spacing": 6.3,
        "group": "canopy", "scale": 0.82, "trunk": 0.34, "wind": 0.006, "range": 68.0, "rarity": 0.42},
    {"id": "oak_b", "path": CUSTOM_TREES + "r1_oak_b.glb", "spacing": 6.3,
        "group": "canopy", "scale": 0.9, "trunk": 0.34, "wind": 0.005, "range": 68.0, "rarity": 0.42},
    {"id": "oak_c", "path": CUSTOM_TREES + "r1_oak_c.glb", "spacing": 6.3,
        "group": "canopy", "scale": 1.1, "trunk": 0.36, "wind": 0.006, "range": 68.0, "rarity": 0.38},
    {"id": "willow", "path": CUSTOM_TREES + "ENV_Tree_Willow_01.glb", "spacing": 6.8,
        "group": "canopy", "scale": 0.95, "trunk": 0.40, "wind": 0.007, "range": 68.0, "rarity": 0.2},
    {"id": "blossom", "path": CUSTOM_TREES + "ENV_Tree_Blossom_01.glb", "spacing": 6.8,
        "group": "canopy", "scale": 0.90, "trunk": 0.36, "wind": 0.006, "range": 68.0, "rarity": 0.2},
    {"id": "pine_a", "path": CUSTOM_TREES + "r1_pine_a.glb", "spacing": 6.3,
        "group": "canopy", "scale": 0.95, "trunk": 0.33, "wind": 0.003, "range": 68.0, "rarity": 0.5},
    {"id": "pine_b", "path": CUSTOM_TREES + "r1_pine_b.glb", "spacing": 6.3,
        "group": "canopy", "scale": 0.8, "trunk": 0.33, "wind": 0.003, "range": 68.0, "rarity": 0.2},
    {"id": "bush", "path": CUSTOM_TREES + "r1_bush.glb", "spacing": 3.4,
        "group": "shrub", "scale": 1.05, "wind": 0.012, "range": 46.0, "rarity": 0.7},
    {"id": "fern", "path": NATURE + "Fern_1.gltf", "spacing": 3.4,
        "group": "shrub", "scale": 0.8, "wind": 0.03, "range": 40.0, "rarity": 0.45},
    {"id": "flowers_a", "path": CUSTOM_FOLIAGE + "ENV_Flower_Cluster_Warm_01.glb", "spacing": 1.9, "cover": "grass",
        "group": "ground", "scale": 0.92, "wind": 0.045, "range": 28.0, "rarity": 0.1},
    {"id": "flowers_b", "path": CUSTOM_FOLIAGE + "ENV_Flower_Cluster_Cool_01.glb", "spacing": 1.9, "cover": "grass",
        "group": "ground", "scale": 0.90, "wind": 0.045, "range": 28.0, "rarity": 0.07},
    {"id": "mushroom", "path": NATURE + "Mushroom_Common.gltf", "spacing": 1.9,
        "group": "ground", "scale": 0.9, "wind": 0.0, "range": 24.0, "rarity": 0.05},
    {"id": "grass", "path": CUSTOM_FOLIAGE + "ENV_Grass_Clump_Short_01.glb", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 1.15, "wind": 0.08, "range": 28.0, "rarity": 0.75},
    {"id": "grass_wispy", "path": CUSTOM_FOLIAGE + "ENV_Grass_Clump_Short_01.glb", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 0.95, "wind": 0.075, "range": 26.0, "rarity": 0.18},
    {"id": "grass_tall", "path": CUSTOM_FOLIAGE + "ENV_Grass_Clump_Tall_01.glb", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 1.05, "wind": 0.065, "range": 28.0, "rarity": 0.14},
]

static func key(coord: Vector2i) -> String:
    return "%d_%d" % [coord.x, coord.y]

static func load_points() -> Dictionary:
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "scatter.json"))
    return data if data is Dictionary else {}
