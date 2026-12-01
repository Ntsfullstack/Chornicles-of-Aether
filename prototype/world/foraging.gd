class_name Foraging
extends Node3D

# [id, region, X, Z, item, respawn seconds, tool, gold]
const POINTS: Array[Array] = [
    ["forest_bell_south", "r1_forest", -11, -53, "food_mushroom", 120, "", 0],
    ["forest_bell_creek", "r1_forest", -22, -86, "food_mushroom", 120, "", 0],
    ["forest_bell_ridge", "r1_forest", 27, -119, "food_mushroom", 120, "", 0],
    ["forest_iron", "r1_forest", 4, -70, "ore_iron", 160, "rpg_pickaxe_01", 0],
    ["forest_cache", "r1_forest", 18, -112, "gem_wood", 0, "rpg_shovel_01", 35],
    ["coast_cache", "r2_coast", 92, 29, "ring_water", 0, "rpg_shovel_02", 75],
    ["farm_carrot", "r2_coast", 74, 34, "food_carrot", 125, "", 0],
    ["farm_cabbage", "r2_coast", 75.4, 34, "food_cabbage", 125, "", 0],
    ["farm_pumpkin", "r2_coast", 76.8, 34, "food_pumpkin", 145, "", 0],
    ["farm_onion", "r2_coast", 78.2, 34, "food_onion", 125, "", 0],
    ["farm_apple", "r2_coast", 70, 28, "food_apple", 120, "", 0],
    ["farm_pear", "r2_coast", 73, 28, "food_pear", 120, "", 0],
    ["farm_orange", "r2_coast", 76, 28, "food_orange", 120, "", 0],
    ["farm_lemon", "r2_coast", 79, 28, "food_lemon", 120, "", 0],
    ["silverleaf_r1_a", "r1_forest", -8, -58, "herb_silverleaf", 150, "", 0],
    ["emberroot_r1", "r1_forest", 12, -91, "herb_emberroot", 180, "", 0],
    ["frostbloom_r1", "r1_forest", 25, -105, "herb_frostbloom", 180, "", 0],
    ["marshcap_r1", "r1_forest", -28, -77, "herb_marshcap", 180, "", 0],
    ["silverleaf_r2", "r2_coast", 112, 27, "herb_silverleaf", 150, "", 0],
    ["emberroot_r2", "r2_coast", 126, 36, "herb_emberroot", 180, "", 0],
    ["frostbloom_r2", "r2_coast", 142, 21, "herb_frostbloom", 180, "", 0],
    ["marshcap_r3_a", "r3_swamp", -126, -49, "herb_marshcap", 180, "", 0],
    ["marshcap_r3_b", "r3_swamp", -184, -101, "herb_marshcap", 180, "", 0],
    ["emberroot_r3", "r3_swamp", -158, -72, "herb_emberroot", 180, "", 0],
    ["frostbloom_r3", "r3_swamp", -192, -116, "herb_frostbloom", 180, "", 0],
]
const CHESTS: Array[Array] = [
    ["forest_chest_01", -13, -64, "shard_wood", 24],
    ["forest_chest_02", 20, -116, "scroll_map", 30],
]

var _heightmap: Image
var _forest_origin: Vector2
var nodes: Dictionary[String, Node3D] = {}
var resets: Dictionary = {}
var claims: Dictionary = {}
var map_read: bool
var notes: Dictionary = {}
var interactions: Array[Dictionary] = []


func build(host: Node3D) -> void:
    name = "Foraging"
    host.add_child(self)
    _heightmap = (load("res://world/regions/r1_forest/heightmap.png") as Texture2D).get_image()
    _forest_origin = host.world_data.region_bounds("r1_forest").position
    for point: Array in POINTS:
        var item: ItemData = ItemDB.get_item(point[4])
        var tool: String = point[6]
        var is_cache: bool = int(point[7]) > 0
        var at: Vector3 = _ground(point[1], point[2], point[3])
        var prompt: String = "Đào kho báu" if is_cache else ("Đào quặng" if not tool.is_empty() else "Hái " + item.item_name)
        var node: Node3D = _interaction(point[0], at, prompt, Callable(host, "_harvest").bind(point[0]))
        if is_cache or not tool.is_empty():
            var mound: SphereMesh = SphereMesh.new()
            mound.radial_segments = 8
            mound.rings = 4
            mound.material = StandardMaterial3D.new()
            (mound.material as StandardMaterial3D).albedo_color = Color("#795C49") if is_cache else Color("#858991")
            var stone: MeshInstance3D = MeshInstance3D.new()
            stone.mesh = mound
            stone.scale = Vector3(0.78, 0.24, 0.63)
            stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            stone.visibility_range_end = 19.0
            node.add_child(stone)
        elif str(point[0]).begins_with("farm_") and str(point[4]) in ["food_carrot", "food_cabbage", "food_pumpkin", "food_onion"]:
            var plants: Array[Vector3] = []
            for i: int in range(-2, 3):
                var at_plant: Vector3 = _ground(point[1], point[2], float(point[3]) + i * 0.8)
                plants.append(at_plant - at)
            ItemModels.batch(node, item.model_path, plants, 0.54, 23.0)
        else:
            var fruit: Node3D = ItemModels.model(item.model_path, 0.43, item.model_tint, true, 19.0)
            node.add_child(fruit)
            if str(point[0]).begins_with("farm_"):
                fruit.position = Vector3(0.55, 1.15, 0.08)
                var tree: Node3D = ItemModels.model("res://assets/kaykit/hexagon_extra/tree_single_A.gltf", 2.6, Color.WHITE, true, 25.0)
                node.get_parent().add_child(tree)
                tree.position = at
    for spec: Array in CHESTS:
        var node: Node3D = _interaction(spec[0], _ground("r1_forest", spec[1], spec[2]), "Mở rương khóa",
            Callable(host, "_claim_forest_chest").bind(spec[0]))
        var chest: TreasureChest = TreasureChest.new()
        node.add_child(chest)
        chest.build()
        chest.scale = Vector3.ONE * 0.8


func _interaction(id: String, at: Vector3, prompt: String, action: Callable) -> Node3D:
    var node: Node3D = Node3D.new()
    node.name = id
    node.position = at
    add_child(node)
    nodes[id] = node
    interactions.append({"node": node, "prompt": prompt, "action": action})
    return node


func _ground(region: String, x: float, z: float) -> Vector3:
    var at: Vector2 = Vector2(x, z)
    var height: float
    if region == "r1_forest":
        height = preload("res://prototype/world/regions/r1_layout.gd").baked_height(_heightmap, at - _forest_origin)
    elif region == "r3_swamp":
        height = preload("res://prototype/world/regions/r3_layout.gd").height(at)
    else:
        height = preload("res://prototype/world/regions/r2_layout.gd").baked_height(at)
    return Vector3(x, height, z)


func point(id: String) -> Array:
    for entry: Array in POINTS:
        if entry[0] == id:
            return entry
    return []


func chest_spec(id: String) -> Array:
    for entry: Array in CHESTS:
        if entry[0] == id:
            return entry
    return []


func available(id: String, now: float) -> bool:
    return not claims.has(id) and now >= float(resets.get(id, 0.0))


func mark_harvested(id: String, now: float) -> void:
    var entry: Array = point(id)
    if float(entry[5]) > 0.0:
        resets[id] = now + float(entry[5])
    else:
        claims[id] = true
    nodes[id].hide()


func refresh(now: float) -> void:
    for entry: Array in POINTS:
        var id: String = entry[0]
        if resets.has(id) and now >= float(resets[id]):
            resets.erase(id)
        var is_cache: bool = int(entry[7]) > 0
        nodes[id].visible = available(id, now) and (not is_cache or map_read)


func restore(data: Dictionary) -> void:
    claims = data.get("claims", {}).duplicate()
    resets = data.get("resets", {}).duplicate()
    notes = data.get("notes", {}).duplicate()
    map_read = bool(data.get("map_read", false))
    refresh(Time.get_unix_time_from_system())
    for spec: Array in CHESTS:
        if claims.has(spec[0]):
            var node: Node3D = nodes[spec[0]]
            (node.get_child(0) as TreasureChest).set_open(true)
            node.set_meta("claimed", true)


func snapshot() -> Dictionary:
    return {"claims": claims, "resets": resets, "map_read": map_read, "notes": notes}


func update_map(forest: RefCounted, coast: RefCounted) -> void:
    forest.landmarks = forest.landmarks.filter(func(marker: Dictionary) -> bool: return marker["kind"] != &"treasure")
    coast.landmarks = coast.landmarks.filter(func(marker: Dictionary) -> bool: return marker["kind"] != &"treasure")
    if not map_read:
        return
    for entry: Array in POINTS:
        var id: String = entry[0]
        if int(entry[7]) > 0 and not claims.has(id):
            var area: RefCounted = forest if entry[1] == "r1_forest" else coast
            area.landmarks.append({"kind": &"treasure", "label": "Điểm đào kho báu", "position": nodes[id].global_position})
