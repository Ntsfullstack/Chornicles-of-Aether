extends SceneTree
## Dựng icon kỹ năng v2 → assets/icons/skills_v2/<lớp>_<id>.png (256×256):
## nền tròn màu nguyên tố (sáng ở góc trên-trái), hình bóng game-icons trắng có bóng đổ,
## viền theo loại: chủ động vàng · nội tại bạc · biến thể ngọc · tuyệt kỹ vàng dày + quầng.
## Ghép tên kỹ năng → hình: assets/icons/skills_v2/src/icon_map.json (sinh bằng map_icons.py).
##   godot --headless --path . --script res://tools/_gen_skill_icons.gd

const SRC := "res://assets/icons/skills_v2/src/"
const OUT := "res://assets/icons/skills_v2/"
const SIZE := 256
const GLYPH := 150
const ELEMENT_COLORS := {
    "fire": [Color("#FF8A4C"), Color("#7A1E10")], "water": [Color("#62C4F2"), Color("#123E6B")],
    "wood": [Color("#86D46A"), Color("#1F4D1C")], "metal": [Color("#DDE2EA"), Color("#4A5160")],
    "earth": [Color("#DDAA70"), Color("#5A3A1E")], "light": [Color("#FFE89A"), Color("#B5741C")],
    "dark": [Color("#A982E8"), Color("#2A1748")], "none": [Color("#B7C0CC"), Color("#3A3F4A")],
}
const RINGS := {
    "active": [Color("#F6D98A"), Color("#8A5A1C"), 13.0], "passive": [Color("#E4E8EE"), Color("#5C6470"), 11.0],
    "variant": [Color("#8FF0DF"), Color("#1C6A60"), 13.0], "ultimate": [Color("#FFE38A"), Color("#9A5A10"), 18.0],
}

var _backgrounds: Dictionary = {}


func _initialize() -> void:
    var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "icon_map.json"))
    var count: int = 0
    for key: String in map:
        var entry: Dictionary = map[key]
        var kind: String = str(entry["kind"])
        if not RINGS.has(kind):
            kind = "active"
        var image: Image = _background(str(entry["element"]), kind).duplicate()
        var svg: String = FileAccess.get_file_as_string(SRC + str(entry["glyph"]) + ".svg")
        # Phần lớn file khung 512; bộ "sbed" khung 256.
        var view: float = 256.0 if svg.contains('viewBox="0 0 256 256"') else 512.0
        var scale: float = float(GLYPH) / view
        var shadow := Image.new()
        shadow.load_svg_from_string(svg.replace("#ffffff", "#1A1020"), scale)
        var glyph := Image.new()
        glyph.load_svg_from_string(svg, scale)
        var at := Vector2i((SIZE - glyph.get_width()) / 2, (SIZE - glyph.get_height()) / 2)
        _blend_alpha(image, shadow, at + Vector2i(5, 6), 0.55)
        image.blend_rect(glyph, Rect2i(Vector2i.ZERO, glyph.get_size()), at)
        image.save_png(ProjectSettings.globalize_path(OUT + key.replace(":", "_") + ".png"))
        count += 1
    print("[skill_icons] %d" % count)
    quit()


## Bóng đổ mờ: nhân alpha của ảnh bóng rồi trộn.
func _blend_alpha(target: Image, source: Image, at: Vector2i, alpha: float) -> void:
    var faded: Image = source.duplicate()
    for y: int in faded.get_height():
        for x: int in faded.get_width():
            var c: Color = faded.get_pixel(x, y)
            if c.a > 0.0:
                c.a *= alpha
                faded.set_pixel(x, y, c)
    target.blend_rect(faded, Rect2i(Vector2i.ZERO, faded.get_size()), at)


func _background(element: String, kind: String) -> Image:
    var key: String = element + "|" + kind
    if _backgrounds.has(key):
        return _backgrounds[key]
    var colors: Array = ELEMENT_COLORS.get(element, ELEMENT_COLORS["none"])
    var light: Color = colors[0]
    var dark: Color = colors[1]
    var ring: Array = RINGS[kind]
    var ring_light: Color = ring[0]
    var ring_dark: Color = ring[1]
    var ring_width: float = ring[2]
    var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
    var center := Vector2(SIZE, SIZE) * 0.5
    var outer: float = SIZE * 0.5 - 4.0
    var highlight := center + Vector2(-46, -54)
    for y: int in SIZE:
        for x: int in SIZE:
            var p := Vector2(x + 0.5, y + 0.5)
            var d: float = p.distance_to(center)
            if d > outer + 1.0:
                continue
            var edge_alpha: float = clampf(outer + 1.0 - d, 0.0, 1.0)
            var c: Color
            if d > outer - ring_width:
                # Viền: sáng ở trên, tối ở dưới, mép trong/ngoài sẫm.
                var t: float = clampf((p.y - (center.y - outer)) / (outer * 2.0), 0.0, 1.0)
                c = ring_light.lerp(ring_dark, t * 0.85)
                var inner_edge: float = absf(d - (outer - ring_width))
                if inner_edge < 2.0 or outer - d < 2.0:
                    c = c.darkened(0.45)
            else:
                var t: float = clampf(p.distance_to(highlight) / (outer * 1.75), 0.0, 1.0)
                c = light.lerp(dark, smoothstep(0.0, 1.0, t))
                # Tối dần sát viền (vignette).
                c = c.darkened(smoothstep(outer - ring_width - 30.0, outer - ring_width, d) * 0.35)
            if kind == "ultimate" and d > outer - ring_width - 8.0 and d <= outer - ring_width:
                c = c.lerp(Color("#FFF2B8"), 0.35)
            c.a = edge_alpha
            image.set_pixel(x, y, c)
    _backgrounds[key] = image
    return image
