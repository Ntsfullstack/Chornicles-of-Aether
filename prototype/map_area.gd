extends RefCounted
## Map space uses +X east and +Z south, matching the top-down camera.
const LEGACY_VILLAGE_FRAME := Rect2(-32, -30, 64, 60)
const DIR := "res://assets/ui/map/"
const IMAGE_VILLAGE := DIR + "village_map_base.png"
const IMAGE_DUNGEON := DIR + "dungeon_map_base.png"
const IMAGE_R1 := DIR + "r1_forest_map_base.png"
const IMAGE_R2: String = DIR + "r2_coast_map_base.png"
const PAPER := preload("res://prototype/shaders/world_map_parchment.gdshader")
const MASK_SIDE := 128
const COLORS := {
    &"player": Color("#277F82"), &"quest": Color("#F8C45C"),
    &"npc": Color("#664830"), &"shop": Color("#894D26"), &"forge": Color("#894D26"),
    &"gate": Color("#604563"), &"place": Color("#664830"), &"enemy": Color("#AC3B31"),
    &"shrine": Color("#604563"), &"stables": Color("#71503A"), &"tavern": Color("#894D26"),
    &"townhall": Color("#43546B"), &"well": Color("#277F82"), &"treasure": Color("#A36B1C"),
}
const SHAPES := {
    &"player": [Vector2(0, -1), Vector2(0.65, 0.75), Vector2(0, 0.4), Vector2(-0.65, 0.75)],
    &"shop": [Vector2(-0.21, -0.85), Vector2(0.35, -0.85), Vector2(0.25, -0.37),
        Vector2(0.72, 0.17), Vector2(0.65, 0.7), Vector2(0.28, 0.84),
        Vector2(-0.44, 0.84), Vector2(-0.75, 0.58), Vector2(-0.72, 0.13), Vector2(-0.28, -0.37)],
    &"forge": [Vector2(-0.77, -0.92), Vector2(0.48, -0.92), Vector2(0.69, -0.38),
        Vector2(0.14, -0.38), Vector2(0.14, 0.86), Vector2(-0.2, 0.86),
        Vector2(-0.2, -0.38), Vector2(-0.77, -0.38)],
    &"gate": [Vector2(-0.74, 0.82), Vector2(-0.74, -0.34), Vector2(-0.43, -0.78),
        Vector2(0, -0.96), Vector2(0.43, -0.78), Vector2(0.74, -0.34),
        Vector2(0.74, 0.82), Vector2(0.29, 0.82), Vector2(0.29, -0.23),
        Vector2(0, -0.49), Vector2(-0.29, -0.23), Vector2(-0.29, 0.82)],
    &"shrine": [Vector2(-0.24, -0.86), Vector2(0.24, -0.86), Vector2(0.24, -0.24),
        Vector2(0.82, -0.24), Vector2(0.82, 0.24), Vector2(0.24, 0.24), Vector2(0.24, 0.86),
        Vector2(-0.24, 0.86), Vector2(-0.24, 0.24), Vector2(-0.82, 0.24), Vector2(-0.82, -0.24), Vector2(-0.24, -0.24)],
    &"stables": [Vector2(-0.78, -0.72), Vector2(-0.34, -0.72), Vector2(-0.34, 0.19),
        Vector2(0, 0.42), Vector2(0.34, 0.19), Vector2(0.34, -0.72), Vector2(0.78, -0.72),
        Vector2(0.78, 0.34), Vector2(0.44, 0.76), Vector2(-0.44, 0.76), Vector2(-0.78, 0.34)],
    &"tavern": [Vector2(-0.7, -0.72), Vector2(0.47, -0.72), Vector2(0.47, -0.5),
        Vector2(0.91, -0.5), Vector2(0.91, 0.28), Vector2(0.47, 0.47), Vector2(0.36, 0.75), Vector2(-0.6, 0.75)],
    &"townhall": [Vector2(-0.94, -0.18), Vector2(0, -0.86), Vector2(0.94, -0.18),
        Vector2(0.65, -0.18), Vector2(0.65, 0.72), Vector2(-0.65, 0.72), Vector2(-0.65, -0.18)],
    &"treasure": [Vector2(-0.85, -0.26), Vector2(-0.28, -0.26), Vector2(-0.28, -0.84), Vector2(0.28, -0.84), Vector2(0.28, -0.26), Vector2(0.85, -0.26), Vector2(0.85, 0.3), Vector2(0.28, 0.3), Vector2(0.28, 0.84), Vector2(-0.28, 0.84), Vector2(-0.28, 0.3), Vector2(-0.85, 0.3)],
    &"well": [Vector2(0, -0.91), Vector2(0.66, 0.18), Vector2(0.56, 0.59),
        Vector2(0.22, 0.84), Vector2(-0.22, 0.84), Vector2(-0.56, 0.59), Vector2(-0.66, 0.18)],
}

var origin: Vector3
var bounds: Rect2
var dungeon: bool
var region_id := "r0_village"
var region_name: String
var crystal_progress: String = ""
var mask: Image
var fog: ImageTexture
var landmarks: Array[Dictionary] = []
var features: Array[Dictionary] = []
var base: Texture2D
var _last_reveal := Vector2.INF

func _init(is_dungeon: bool, area_origin: Vector3 = Vector3.ZERO, world_data: WorldData = null,
        selected_region: String = "") -> void:
    dungeon = is_dungeon
    origin = area_origin
    var data := world_data if world_data != null else WorldData.new()
    region_id = selected_region if not selected_region.is_empty() else ("dungeon_lighthouse" if dungeon else "r0_village")
    region_name = data.region_name(region_id)
    bounds = data.region_bounds(region_id)
    if dungeon:
        bounds.position -= Vector2(origin.x, origin.z)
    landmarks = data.map_markers(region_id)
    restore("")

func local(world: Vector3) -> Vector2:
    return Vector2(world.x - origin.x, world.z - origin.z)

func uv(world: Vector3) -> Vector2:
    return (local(world) - bounds.position) / bounds.size

func _mask_pixel(world: Vector3) -> Vector2i:
    return Vector2i((uv(world) * MASK_SIDE).clamp(Vector2.ZERO, Vector2.ONE * (MASK_SIDE - 1)))

func explored(world: Vector3) -> bool:
    if not world.is_finite() or not bounds.has_point(local(world)):
        return false
    return mask.get_pixelv(_mask_pixel(world)).r >= 0.55

func reveal(world: Vector3) -> bool:
    var point := local(world)
    if not bounds.has_point(point) or point.distance_squared_to(_last_reveal) < 0.36:
        return false
    _last_reveal = point
    var diameter_scale: Vector2 = Vector2(MASK_SIDE, MASK_SIDE) / bounds.size
    var radius := 4.0 if dungeon else 13.0
    var center := _mask_pixel(world)
    var extent := Vector2i((diameter_scale * radius).ceil())
    var region := Rect2i(center - extent, extent * 2 + Vector2i.ONE).intersection(
        Rect2i(0, 0, MASK_SIDE, MASK_SIDE))
    var changed := false
    for y in range(region.position.y, region.end.y):
        for x in range(region.position.x, region.end.x):
            var distance: float = (Vector2(Vector2i(x, y) - center) / diameter_scale).length()
            var value := 1.0 - smoothstep(radius * 0.57, radius, distance)
            if value > mask.get_pixel(x, y).r + 0.004:
                mask.set_pixel(x, y, Color(value, 0, 0))
                changed = true
    if changed:
        fog.update(mask)
    return changed

func restore(encoded: String) -> void:
    var raw := Marshalls.base64_to_raw(encoded) if not encoded.is_empty() else PackedByteArray()
    mask = Image.create_from_data(MASK_SIDE, MASK_SIDE, false, Image.FORMAT_R8, raw) if raw.size() == MASK_SIDE * MASK_SIDE else Image.create_empty(MASK_SIDE, MASK_SIDE, false, Image.FORMAT_R8)
    _last_reveal = Vector2.INF
    if region_id == "r0_village":
        # Làng là hub khởi đầu: luôn hiện đầy đủ. Sương mù dành cho vùng hoang dã/hầm.
        mask.fill(Color(1, 0, 0))
    if fog == null:
        fog = ImageTexture.create_from_image(mask)
    else:
        fog.update(mask)

func save_mask() -> String:
    return Marshalls.raw_to_base64(mask.get_data())

func texture() -> Texture2D:
    if base == null:
        var path := IMAGE_DUNGEON if dungeon else (IMAGE_R2 if region_id == "r2_coast" else (IMAGE_R1 if region_id == "r1_forest" else IMAGE_VILLAGE))
        if not dungeon and region_id in ["r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland", "r8_mushroom", "r9_snowfield"] or preload("res://prototype/world/late_layouts.gd").has(region_id):
            path = DIR + region_id + "_map_base.png"
        if ResourceLoader.exists(path, "Texture2D"):
            base = load(path) as Texture2D
            if region_id == "r0_village" and base.get_width() != base.get_height():
                base = _terrain_from_scene(base.get_image())
        if base == null:
            base = _terrain_from_scene()
    return base

func parchment_material(circular: bool = false) -> ShaderMaterial:
    var paper := ShaderMaterial.new()
    paper.shader = PAPER
    paper.set_shader_parameter("exploration", fog)
    paper.set_shader_parameter("world_extent", bounds.size)
    paper.set_shader_parameter("world_start", bounds.position)
    paper.set_shader_parameter("circular", circular)
    return paper

func _terrain_from_scene(legacy_village: Image = null) -> ImageTexture:
    var pixels := Vector2i(bounds.size * 8.0)
    var raster := Image.create_empty(pixels.x, pixels.y, false, Image.FORMAT_RGB8)
    raster.fill(Color("#29212A") if dungeon else Color("#708458"))
    for feature in features:
        var footprint: Rect2 = feature.area
        var tint: Color = feature.color
        var part := Rect2i(Vector2i((footprint.position - bounds.position) * 8.0),
            Vector2i((footprint.size * 8.0).ceil())).intersection(Rect2i(Vector2i.ZERO, pixels))
        if not part.has_area():
            continue
        if feature.get("round", false):
            for y in range(part.position.y, part.end.y):
                for x in range(part.position.x, part.end.x):
                    var pos := Vector2(x, y) / 8.0 + bounds.position
                    var radius := (pos - footprint.get_center()) / (footprint.size * 0.5)
                    if radius.length_squared() < 1.0:
                        raster.set_pixel(x, y, tint.lightened(0.14 * (1.0 - radius.length())))
        else:
            raster.fill_rect(part, tint.darkened(0.22))
            var inset := part.grow(-1)
            if inset.has_area():
                raster.fill_rect(inset, tint)
    if legacy_village != null and not legacy_village.is_empty():
        var frame := Rect2i(Vector2i((LEGACY_VILLAGE_FRAME.position - bounds.position) * 8.0),
            Vector2i(LEGACY_VILLAGE_FRAME.size * 8.0))
        legacy_village.convert(Image.FORMAT_RGB8)
        legacy_village.resize(frame.size.x, frame.size.y, Image.INTERPOLATE_LANCZOS)
        raster.blit_rect(legacy_village, Rect2i(Vector2i.ZERO, frame.size), frame.position)
    return ImageTexture.create_from_image(raster)

## Biểu tượng NPC có nhiệm vụ trên bản đồ: tròn vàng "!" (nhận) hoặc xanh "?" (trả nhiệm vụ).
static func draw_quest_npc(canvas: CanvasItem, at: Vector2, radius: float, turn_in: bool) -> void:
    var fill: Color = Color("#7FE3FF") if turn_in else Color("#FFD23F")
    canvas.draw_circle(at + Vector2(0, 2), radius + 1.5, Color(0, 0, 0, 0.35), true, -1, true)
    canvas.draw_circle(at, radius + 1.5, CozyTheme.OUTLINE, true, -1, true)
    canvas.draw_circle(at, radius, fill, true, -1, true)
    var font: Font = CozyTheme.font(true, 900)
    var size_px: int = int(radius * 1.7)
    var glyph: String = "?" if turn_in else "!"
    var w: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
    canvas.draw_string(font, at + Vector2(-w * 0.5, size_px * 0.36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, CozyTheme.OUTLINE)

static func draw_icon(canvas: CanvasItem, at: Vector2, kind: StringName, radius: float,
        angle: float = 0.0, pulse: float = 0.0) -> void:
    var ink: Color = COLORS[kind]
    if kind == &"enemy":
        canvas.draw_circle(at, radius * 0.54, CozyTheme.CREAM, true, -1, true)
        canvas.draw_circle(at, radius * 0.42, ink, true, -1, true)
    elif kind == &"quest":
        canvas.draw_circle(at, radius * (1.22 + pulse * 0.25), Color(ink, 0.16 + pulse * 0.19), true, -1, true)
        canvas.draw_circle(at, radius, CozyTheme.OUTLINE, true, -1, true)
        canvas.draw_circle(at, radius * 0.84, ink, true, -1, true)
        canvas.draw_line(at - Vector2(0, radius * 0.47), at + Vector2(0, radius * 0.10), CozyTheme.OUTLINE, radius * 0.26, true)
        canvas.draw_circle(at + Vector2(0, radius * 0.45), radius * 0.13, CozyTheme.OUTLINE, true, -1, true)
    elif kind == &"place":
        canvas.draw_circle(at, radius * 0.5, CozyTheme.CREAM, true, -1, true)
        canvas.draw_circle(at, radius * 0.35, ink, true, -1, true)
    elif kind == &"npc":
        canvas.draw_circle(at - Vector2(0, radius * 0.52), radius * 0.34, ink, true, -1, true)
        canvas.draw_arc(at + Vector2(0, radius * 0.55), radius * 0.62, PI, TAU, 16, ink, radius * 0.32, true)
    else:
        var shape := PackedVector2Array()
        for point: Vector2 in SHAPES[kind]:
            shape.append(at + point.rotated(angle) * radius)
        canvas.draw_colored_polygon(shape, ink)
        shape.append(shape[0])
        canvas.draw_polyline(shape, CozyTheme.CREAM, maxf(1.2, radius * 0.13), true)
