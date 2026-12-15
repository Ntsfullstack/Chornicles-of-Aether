extends RefCounted
## Bộ loài cây cỏ Stylized Nature MegaKit cho làng (r0), Bờ Biển (r2), Đầm Lầy (r3) và Đỉnh Tinh Tú (r4).
## Cùng định dạng với r1_scatter.gd: group canopy/shrub/ground, "cover" chọn vùng mọc,
## "leaf_tint" nhuộm lá (giữ sáng tối texture), "trunk" = bán kính thân có va chạm.

const N := "res://assets/quaternius/stylized_nature/glTF/"
const CT := "res://assets/custom/environment/trees/"
const CF := "res://assets/custom/environment/foliage/"
const CC := "res://assets/custom/environment/coast/"

const R0 := [
    {"id": "oak_a", "path": CT + "r1_oak_a.glb", "spacing": 6.0, "cover": "border",
        "group": "canopy", "scale": 1.0, "trunk": 0.38, "wind": 0.006, "range": 66.0, "rarity": 1.0},
    {"id": "oak_b", "path": CT + "r1_oak_c.glb", "spacing": 6.0, "cover": "border",
        "group": "canopy", "scale": 1.08, "trunk": 0.38, "wind": 0.006, "range": 66.0, "rarity": 1.0},
    {"id": "willow", "path": CT + "ENV_Tree_Willow_01.glb", "spacing": 6.5, "cover": "border",
        "group": "canopy", "scale": 1.0, "trunk": 0.40, "wind": 0.007, "range": 66.0, "rarity": 0.25},
    {"id": "blossom", "path": CT + "ENV_Tree_Blossom_01.glb", "spacing": 6.5, "cover": "border",
        "group": "canopy", "scale": 0.95, "trunk": 0.36, "wind": 0.006, "range": 66.0, "rarity": 0.25},
    {"id": "bush", "path": CT + "r1_bush.glb", "spacing": 3.2, "cover": "grass",
        "group": "shrub", "scale": 1.0, "wind": 0.012, "range": 46.0, "rarity": 0.18},
    {"id": "flowers_a", "path": CF + "ENV_Flower_Cluster_Warm_01.glb", "spacing": 1.6, "cover": "grass",
        "group": "ground", "scale": 0.95, "wind": 0.045, "range": 28.0, "rarity": 0.12},
    {"id": "flowers_b", "path": CF + "ENV_Flower_Cluster_Cool_01.glb", "spacing": 1.6, "cover": "grass",
        "group": "ground", "scale": 0.90, "wind": 0.045, "range": 28.0, "rarity": 0.08},
    {"id": "grass", "path": CF + "ENV_Grass_Clump_Short_01.glb", "spacing": 1.59, "cover": "grass",
        "group": "ground", "scale": 1.15, "wind": 0.08, "range": 28.0, "rarity": 0.7},
    # Chỉ dùng cho điểm rải chân tường (r0_village_builder._wall_base_points), không có trong nature.json.
    {"id": "grass_tall", "path": CF + "ENV_Grass_Clump_Tall_01.glb", "spacing": 1.6, "cover": "grass",
        "group": "ground", "scale": 1.0, "wind": 0.07, "range": 30.0, "rarity": 0.0},
    {"id": "fern", "path": N + "Fern_1.gltf", "spacing": 3.0, "cover": "grass",
        "group": "ground", "scale": 1.0, "wind": 0.03, "range": 30.0, "rarity": 0.0},
]

const R2 := [
    {"id": "oak", "path": CT + "r1_oak_a.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 0.95, "trunk": 0.36, "wind": 0.006, "range": 72.0, "rarity": 0.5},
    {"id": "oak_b", "path": CT + "r1_oak_c.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 0.92, "trunk": 0.34, "wind": 0.006, "range": 72.0, "rarity": 0.4},
    {"id": "pine", "path": CC + "ENV_Tree_CoastalCypress_01.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 0.95, "trunk": 0.34, "wind": 0.005, "range": 72.0, "rarity": 0.45},
    {"id": "palm_a", "path": CC + "ENV_Tree_Palm_01.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 1.0, "trunk": 0.32, "wind": 0.007, "range": 76.0, "rarity": 0.5},
    {"id": "palm_b", "path": CC + "ENV_Tree_Palm_02.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 0.96, "trunk": 0.36, "wind": 0.007, "range": 76.0, "rarity": 0.4},
    {"id": "blossom", "path": CT + "ENV_Tree_Blossom_01.glb", "spacing": 6.5, "cover": "forest",
        "group": "canopy", "scale": 0.9, "trunk": 0.35, "wind": 0.006, "range": 72.0, "rarity": 0.2},
    {"id": "bush", "path": CT + "r1_bush.glb", "spacing": 3.4, "cover": "grass",
        "group": "shrub", "scale": 1.0, "wind": 0.012, "range": 46.0, "rarity": 0.16},
    {"id": "fern", "path": N + "Fern_1.gltf", "spacing": 3.4, "cover": "forest",
        "group": "shrub", "scale": 0.75, "wind": 0.025, "range": 40.0, "rarity": 0.4},
    {"id": "beach_plant", "path": N + "Plant_7_Big.gltf", "spacing": 2.4, "cover": "sand",
        "group": "ground", "scale": 1.2, "wind": 0.045, "range": 30.0, "rarity": 0.35},
    {"id": "flowers_a", "path": CF + "ENV_Flower_Cluster_Warm_01.glb", "spacing": 1.5, "cover": "grass",
        "group": "ground", "scale": 0.95, "wind": 0.045, "range": 28.0, "rarity": 0.1},
    {"id": "flowers_b", "path": CF + "ENV_Flower_Cluster_Cool_01.glb", "spacing": 1.5, "cover": "grass",
        "group": "ground", "scale": 0.9, "wind": 0.045, "range": 28.0, "rarity": 0.07},
    {"id": "grass", "path": CF + "ENV_Grass_Clump_Short_01.glb", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 1.15, "wind": 0.08, "range": 28.0, "rarity": 0.65},
    {"id": "grass_wispy", "path": CF + "ENV_Grass_Clump_Tall_01.glb", "spacing": 1.65, "cover": "grass",
        "group": "ground", "scale": 1.05, "wind": 0.08, "range": 28.0, "rarity": 0.2},
]

const R3 := [
    {"id": "dead_a", "path": N + "DeadTree_1.gltf", "spacing": 6.0, "cover": "forest",
        "group": "canopy", "scale": 0.9, "trunk": 0.36, "wind": 0.002, "range": 70.0, "rarity": 0.45},
    {"id": "dead_b", "path": N + "DeadTree_3.gltf", "spacing": 6.0, "cover": "forest",
        "group": "canopy", "scale": 0.85, "trunk": 0.34, "wind": 0.002, "range": 70.0, "rarity": 0.4},
    {"id": "twisted", "path": N + "TwistedTree_3.gltf", "spacing": 8.0, "cover": "forest",
        "group": "canopy", "scale": 0.42, "trunk": 0.5, "wind": 0.002, "range": 70.0, "rarity": 0.06, "leaf_tint": "#5E6B3A"},
    {"id": "fern", "path": N + "Fern_1.gltf", "spacing": 3.0, "cover": "grass",
        "group": "shrub", "scale": 0.85, "wind": 0.025, "range": 46.0, "rarity": 0.4, "leaf_tint": "#56703A"},
    {"id": "big_plant", "path": N + "Plant_1_Big.gltf", "spacing": 3.0, "cover": "grass",
        "group": "shrub", "scale": 1.0, "wind": 0.03, "range": 46.0, "rarity": 0.2, "leaf_tint": "#617A3C"},
    {"id": "mushroom", "path": N + "Mushroom_Laetiporus.gltf", "spacing": 1.8, "cover": "grass",
        "group": "ground", "scale": 0.6, "wind": 0.0, "range": 26.0, "rarity": 0.02},
    {"id": "reeds", "path": N + "Grass_Wispy_Tall.gltf", "spacing": 1.84, "cover": "grass",
        "group": "ground", "scale": 0.9, "wind": 0.07, "range": 30.0, "rarity": 0.4, "leaf_tint": "#7E8C4C"},
    {"id": "grass", "path": N + "Grass_Common_Short.gltf", "spacing": 1.84, "cover": "grass",
        "group": "ground", "scale": 0.95, "wind": 0.08, "range": 30.0, "rarity": 0.45, "leaf_tint": "#6F7F45"},
]


const R4 := [
    {"id": "pine_a", "path": N + "Pine_1.gltf", "spacing": 5.5, "cover": "forest",
        "group": "canopy", "scale": 1.0, "trunk": 0.32, "wind": 0.004, "range": 85.0, "rarity": 0.5},
    {"id": "pine_b", "path": N + "Pine_3.gltf", "spacing": 5.5, "cover": "forest",
        "group": "canopy", "scale": 0.95, "trunk": 0.32, "wind": 0.004, "range": 85.0, "rarity": 0.45},
    {"id": "pine_c", "path": N + "Pine_5.gltf", "spacing": 6.0, "cover": "snow",
        "group": "canopy", "scale": 0.8, "trunk": 0.3, "wind": 0.003, "range": 85.0, "rarity": 0.3},
    {"id": "rock_a", "path": N + "Rock_Medium_1.gltf", "spacing": 7.0, "cover": "rock",
        "group": "shrub", "scale": 1.6, "wind": 0.0, "range": 70.0, "rarity": 0.18},
    {"id": "rock_b", "path": N + "Rock_Medium_3.gltf", "spacing": 7.0, "cover": "rock",
        "group": "shrub", "scale": 1.3, "wind": 0.0, "range": 70.0, "rarity": 0.16},
    {"id": "bush", "path": N + "Bush_Common.gltf", "spacing": 3.6, "cover": "grass",
        "group": "shrub", "scale": 0.85, "wind": 0.012, "range": 50.0, "rarity": 0.12, "leaf_tint": "#5C7F3A"},
    {"id": "grass_wispy", "path": N + "Grass_Wispy_Short.gltf", "spacing": 1.84, "cover": "grass",
        "group": "ground", "scale": 0.85, "wind": 0.12, "range": 30.0, "rarity": 0.45, "leaf_tint": "#8C9455"},
    {"id": "flowers", "path": N + "Flower_4_Group.gltf", "spacing": 1.8, "cover": "grass",
        "group": "ground", "scale": 0.45, "wind": 0.06, "range": 28.0, "rarity": 0.06},
]


static func for_region(region: String) -> Array:
    return {"r0_village": R0, "r2_coast": R2, "r3_swamp": R3, "r4_peak": R4}.get(region, [])
