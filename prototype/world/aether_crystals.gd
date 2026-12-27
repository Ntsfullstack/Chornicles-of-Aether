class_name AetherCrystals
extends Node3D

const DATA_PATH: String = "res://data/world/aether_crystals.json"
const GEM_PATH: String = "res://assets/quaternius/pirate/UI_Gem_Blue.gltf"
const REGIONS: Array[String] = ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland", "r8_mushroom", "r9_snowfield", "r10_glass", "r11_abyss"]
const DRAW_DISTANCE: float = 60.0

var nodes: Dictionary[String, Node3D] = {}
var crystals_found: Array[String] = []
var interactions: Array[Dictionary] = []
## Tinh thể đã nhặt ở vùng chưa có trong bản này: giữ nguyên khi lưu.
var _held: Array[String] = []
var _time: float


func build(host: Node3D) -> void:
    name = "AetherCrystals"
    host.add_child(self)
    var contents: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not contents is Dictionary:
        return
    var halo: GradientTexture2D = _halo_texture()
    for region: String in REGIONS:
        if not preload("res://prototype/rpg/release_gate.gd").region(region):
            continue
        var positions: Array = contents.get(region, [])
        for index: int in positions.size():
            var coords: Array = positions[index]
            var id: String = "%s_%02d" % [region.get_slice("_", 0), index + 1]
            var node: Node3D = Node3D.new()
            node.name = id
            node.position = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
            var gem: Node3D = ItemModels.model(GEM_PATH, 1.45, Color.WHITE, false, DRAW_DISTANCE)
            gem.position.y = 1.05
            node.add_child(gem)

            var glow: Sprite3D = Sprite3D.new()
            glow.texture = halo
            glow.position.y = 1.05
            glow.pixel_size = 0.05
            glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
            glow.visibility_range_end = DRAW_DISTANCE
            glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            node.add_child(glow)
            add_child(node)
            nodes[id] = node
            interactions.append({"node": node, "prompt": "Nhặt Tinh Thể Aether",
                "action": Callable(host, "_collect_aether_crystal").bind(id)})


func _halo_texture() -> GradientTexture2D:
    var gradient: Gradient = Gradient.new()
    gradient.colors = PackedColorArray([Color("#67E7FF65"), Color("#67E7FF00")])
    var halo: GradientTexture2D = GradientTexture2D.new()
    halo.gradient = gradient
    halo.fill = GradientTexture2D.FILL_RADIAL
    halo.fill_from = Vector2(0.5, 0.5)
    halo.fill_to = Vector2(1.0, 0.5)
    return halo


func _process(delta: float) -> void:
    var camera: Camera3D = get_viewport().get_camera_3d()
    if camera == null:
        return
    _time = fposmod(_time + delta, TAU * 10.0)
    var camera_at: Vector3 = camera.global_position
    for node: Node3D in nodes.values():
        if not node.visible or camera_at.distance_squared_to(node.global_position) >= DRAW_DISTANCE * DRAW_DISTANCE:
            continue
        var gem: Node3D = node.get_child(0)
        var glow: Sprite3D = node.get_child(1)
        gem.rotation.y = _time * 0.7
        gem.position.y = 1.05 + sin(_time * 1.4 + node.position.x) * 0.18
        glow.position.y = gem.position.y


func collect(id: String, stats: CharacterStats) -> bool:
    if not nodes.has(id) or id in crystals_found:
        return false
    crystals_found.append(id)
    nodes[id].hide()
    stats.star_points += 1
    stats.changed.emit()
    return true


func restore(saved: Variant) -> void:
    crystals_found.clear()
    _held.clear()
    if saved is Array:
        for id: Variant in saved:
            if id is String and nodes.has(id) and id not in crystals_found:
                crystals_found.append(id)
            elif id is String and not nodes.has(id) and id not in _held:
                _held.append(id)
    refresh()


func to_save() -> Array:
    return crystals_found + _held


func refresh() -> void:
    for id: String in nodes:
        nodes[id].visible = id not in crystals_found


func update_map(areas: Array) -> void:
    for area: RefCounted in areas:
        var prefix: String = area.region_id.get_slice("_", 0) + "_"
        var found: int = 0
        var total: int = 0
        for id: String in nodes:
            if id.begins_with(prefix):
                total += 1
                found += int(id in crystals_found)
        area.crystal_progress = "Tinh Thể %d/%d" % [found, total]
