@tool
extends SceneTree
## Vẽ ảnh nền bản đồ cho R3 (đầm lầy) và R4 (đỉnh núi) từ hàm độ cao: đổ bóng đồi, đường mòn, nước, tuyết.
## godot --headless --path . --script res://tools/world/gen_region_map_bases.gd

const R3 := preload("res://prototype/world/regions/r3_layout.gd")
const R4 := preload("res://prototype/world/regions/r4_layout.gd")
const R5 := preload("res://prototype/world/regions/r5_layout.gd")
const R6 := preload("res://prototype/world/regions/r6_layout.gd")
const R7 := preload("res://prototype/world/regions/r7_layout.gd")
const R8 := preload("res://prototype/world/regions/r8_layout.gd")
const R9 := preload("res://prototype/world/regions/r9_layout.gd")
const Late := preload("res://prototype/world/late_layouts.gd")
const PIXEL: float = 0.5
const LIGHT := Vector3(-0.55, 0.62, -0.55)


func _initialize() -> void:
    var region: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
    if region.is_empty() or region == "r3_swamp":
        _paint("r3_swamp", R3.BOUNDS, _swamp_color)
    if region.is_empty() or region == "r4_peak":
        _paint("r4_peak", R4.BOUNDS, _peak_color)
    if region.is_empty() or region == "r5_isles":
        _paint("r5_isles", R5.BOUNDS, _isles_color)
    if region.is_empty() or region == "r6_temple":
        _paint("r6_temple", R6.BOUNDS, _temple_color)
    if region.is_empty() or region == "r7_highland":
        _paint("r7_highland", R7.BOUNDS, _highland_color)
    if region.is_empty() or region == "r8_mushroom":
        _paint("r8_mushroom", R8.BOUNDS, _mushroom_color)
    if region.is_empty() or region == "r9_snowfield":
        _paint("r9_snowfield", R9.BOUNDS, _snow_color)
    for id: String in Late.ALL:
        if region.is_empty() or region == id:
            _paint(id, Late.ALL[id].BOUNDS, Late.ALL[id].map_color)
    print("[map_bases] done")
    quit()


func _paint(id: String, bounds: Rect2, colorize: Callable) -> void:
    var extent := Vector2i(bounds.size / PIXEL)
    var image := Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGB8)
    var light := LIGHT.normalized()
    var height: Callable = Late.ALL[id].height if Late.has(id) else R3.height if id == "r3_swamp" else (R4.height if id == "r4_peak" else (R5.height if id == "r5_isles" else (R6.height if id == "r6_temple" else (R8.height if id == "r8_mushroom" else (R9.height if id == "r9_snowfield" else R7.height)))))
    for y in extent.y:
        for x in extent.x:
            var at: Vector2 = bounds.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * PIXEL
            var h: float = height.call(at)
            var dx: float = float(height.call(at + Vector2(PIXEL, 0))) - float(height.call(at - Vector2(PIXEL, 0)))
            var dz: float = float(height.call(at + Vector2(0, PIXEL))) - float(height.call(at - Vector2(0, PIXEL)))
            var normal := Vector3(-dx, 2.0 * PIXEL, -dz).normalized()
            var slope: float = 1.0 - normal.y
            var shade: float = lerpf(1.0, clampf(normal.dot(light) * 1.25, 0.35, 1.15), 0.6)
            var base: Color = colorize.call(at, h, slope)
            image.set_pixel(x, y, Color(base.r * shade, base.g * shade, base.b * shade))
    var path := "res://assets/ui/map/%s_map_base.png" % id
    if image.save_png(path) != OK:
        push_error("Cannot write " + path)


func _swamp_color(at: Vector2, h: float, _slope: float) -> Color:
    var path: float = 1.0 - smoothstep(1.4, 3.0, R3.path_distance(at))
    if h < R3.WATER_Y - 0.05:
        return Color("#3F5B55").lerp(Color("#5C7468"), clampf((h - R3.WATER_Y + 1.2) / 1.2, 0.0, 1.0))
    var land: Color = Color("#4E5F3E").lerp(Color("#6B6A48"), clampf(h / 4.0, 0.0, 1.0))
    return land.lerp(Color("#8E7752"), path)


func _peak_color(at: Vector2, h: float, slope: float) -> Color:
    var path: float = 1.0 - smoothstep(R4.PATH_HALF * 0.6, R4.PATH_HALF + 0.6, R4.path_distance(at))
    var land: Color = Color("#6A8452").lerp(Color("#7C7A5A"), smoothstep(10.0, 22.0, h))
    land = land.lerp(Color("#7A7F88"), smoothstep(0.18, 0.4, slope))
    land = land.lerp(Color("#DCE3EC"), smoothstep(R4.SNOW_LINE - 1.5, R4.SNOW_LINE + 1.5, h) * (1.0 - smoothstep(0.35, 0.6, slope) * 0.6))
    return land.lerp(Color("#A68C66"), path * 0.85)


func _mushroom_color(at: Vector2, h: float, slope: float) -> Color:
    if h < R8.WATER_Y:
        return Color("#1E2A36")
    var path: float = 1.0 - smoothstep(R8.PATH_HALF * 0.6, R8.PATH_HALF + 0.6, R8.path_distance(at))
    var land: Color = Color("#3F5E48").lerp(Color("#4C4A6E"), smoothstep(6.0, 12.0, h))
    land = land.lerp(Color("#8A6FD0"), R8.glow(at) * 0.45)
    land = land.lerp(Color("#6E6A72"), smoothstep(0.22, 0.45, slope))
    return land.lerp(Color("#B49A72"), path * 0.85)


func _snow_color(at: Vector2, h: float, slope: float) -> Color:
    if h < R9.WATER_Y:
        return Color("#3B6E8C").lerp(Color("#79B4C9"), clampf((h + 1.6) / 1.8, 0.0, 1.0))
    if R9.on_ice(at):
        return Color("#A9D8EC")
    var path: float = 1.0 - smoothstep(R9.PATH_HALF * 0.6, R9.PATH_HALF + 0.6, R9.path_distance(at))
    var land: Color = Color("#8C8778").lerp(Color("#E8EEF6"), R9.snow(at, h))
    land = land.lerp(Color("#7A7F8C"), smoothstep(0.25, 0.5, slope))
    return land.lerp(Color("#A7ADB9"), path * 0.85)


func _isles_color(at: Vector2, h: float, _slope: float) -> Color:
    if h < R5.WATER_Y:
        return Color("#2E7F97").lerp(Color("#7FCBC6"), clampf((h - R5.SEA_FLOOR) / -R5.SEA_FLOOR, 0.0, 1.0))
    var path: float = 1.0 - smoothstep(R5.PATH_HALF * 0.6, R5.PATH_HALF + 0.6, R5.path_distance(at))
    var land: Color = Color("#E2D2A2").lerp(Color("#6E9A4E"), smoothstep(1.1, 1.8, h))
    return land.lerp(Color("#A0784E"), path * smoothstep(0.6, 1.2, h))


func _temple_color(at: Vector2, h: float, slope: float) -> Color:
    if h < R6.EDGE_Y:
        return Color("#D9D2EA").lerp(Color("#EFE6F0"), 0.5 + 0.5 * sin(at.x * 0.05 + at.y * 0.07))
    var side: float = clampf((at.x - R6.MOON.x) / (R6.SUN.x - R6.MOON.x), 0.0, 1.0)
    var land: Color = Color("#6FA394").lerp(Color("#9CB95E"), side)
    land = land.lerp(Color("#B8AE9E"), smoothstep(0.25, 0.6, slope))
    var path: float = 1.0 - smoothstep(R6.PATH_HALF * 0.6, R6.PATH_HALF + 0.8, R6.path_distance(at))
    return land.lerp(Color("#EDE6D8"), path)


func _highland_color(at: Vector2, h: float, slope: float) -> Color:
    if h < R7.EDGE_Y:
        return Color("#E9C9BE").lerp(Color("#F3DDD0"), 0.5 + 0.5 * sin(at.x * 0.05 + at.y * 0.07))
    var land: Color = Color("#A89A5C").lerp(Color("#7F8A4E"), 0.5 + 0.5 * sin(at.x * 0.09) * cos(at.y * 0.07))
    land = land.lerp(Color("#6E6563"), smoothstep(0.22, 0.55, slope))
    land = land.lerp(Color("#4A403E"), 1.0 - smoothstep(R7.CALDERA_RIM - 4.0, R7.CALDERA_RIM + 10.0, at.distance_to(R7.CALDERA)))
    if at.distance_to(R7.CALDERA) < R7.ARENA_RADIUS + 3.0 and sin(at.x * 0.7) * cos(at.y * 0.6) > 0.82:
        land = Color("#E0662A")
    var path: float = 1.0 - smoothstep(R7.PATH_HALF * 0.6, R7.PATH_HALF + 0.8, R7.path_distance(at))
    return land.lerp(Color("#CDBFA4"), path)
