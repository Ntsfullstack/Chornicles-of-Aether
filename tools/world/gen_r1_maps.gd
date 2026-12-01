extends SceneTree
## Generates the terrain, material weights, vegetation density, and a top-down map.

const Swamp := preload("res://prototype/world/regions/r3_layout.gd")
const Layout := preload("res://prototype/world/regions/r1_layout.gd")

var world := WorldData.new()
var noise := FastNoiseLite.new()
var trail: Array[Vector3] = []
var clearings: Array[Vector4] = []

func _initialize() -> void:
    noise.seed = 314159
    noise.frequency = 0.035
    var bounds := world.region_bounds(Layout.ID)
    for id in world.trail(Layout.ID):
        trail.append(world.poi_position(id))
    for poi in world.region_pois(Layout.ID):
        if poi.has("clearing") and poi["id"] != "forest_bridge":
            var pos := world.poi_position(str(poi["id"]))
            clearings.append(Vector4(pos.x, pos.y, pos.z, float(poi["clearing"])))

    var size := Vector2i(bounds.size / Layout.PIXEL) + Vector2i.ONE
    var heightmap := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
    var splat := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
    var density := Image.create_empty(size.x, size.y, false, Image.FORMAT_R8)
    var map := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
    for py in size.y:
        for px in size.x:
            var p := bounds.position + Vector2(px, py) * Layout.PIXEL
            var blend := noise.get_noise_2dv(p)
            var trail_info := _trail_sample(p)
            var south := bounds.end.y - p.y
            var edge := minf(80.0 - absf(p.x), p.y - bounds.position.y)
            edge = minf(edge, south + 21.0 * (1.0 - smoothstep(6.0, 17.0, absf(p.x))))
            var cliff := 1.0 - smoothstep(1.5, 16.0, edge + blend * 2.5)
            var hill := 5.0 * exp(-Vector2((p.x + 16.0) / 40.0, (p.y + 148.0) / 32.0).length_squared())
            var height := 1.6 + blend * 2.2 + hill + cliff * (12.0 + blend * 4.0)
            var clearing := 0.0
            for patch in clearings:
                var distance := p.distance_to(Vector2(patch.x, patch.z))
                var weight := 1.0 - smoothstep(patch.w * 0.73, patch.w * 1.55, distance)
                height = lerpf(height, patch.y, weight)
                clearing = maxf(clearing, 1.0 - smoothstep(patch.w, patch.w + 3.0, distance))
            var path_half := lerpf(6.0, 1.9, smoothstep(0.0, 15.0, south))
            height = lerpf(height, trail_info.y, 1.0 - smoothstep(path_half, path_half + 5.5, trail_info.x))
            var stream := absf(p.y - Layout.stream_z(p.x))
            var bed := -1.7 + blend * 0.25
            var bank := smoothstep(1.2, 8.8, stream)
            var bank_height := minf(height, 1.55)
            height = lerpf(bed, bank_height, bank) + (height - bank_height) * smoothstep(9.0, 16.0, stream)
            # Two ramps meet the deck. The combined along/across grade is below 45°.
            var deck_distance := absf(p.y - Layout.BRIDGE_CENTER.z)
            var end_distance := maxf(0.0, absf(deck_distance - Layout.BRIDGE_END) - 0.4)
            var side_distance := maxf(0.0, absf(p.x - Layout.BRIDGE_CENTER.x) - Layout.BRIDGE_HALF_WIDTH)
            var apron := Layout.BRIDGE_CENTER.y - 0.70 * end_distance - 0.30 * side_distance
            height = maxf(height, apron)
            height *= smoothstep(0.0, 7.0, south)
            var road := 1.0 - smoothstep(path_half - 0.4, path_half + 0.6, trail_info.x + blend * 0.55)
            # Cut a gradual pass through the west escarpment at the swamp gate.
            var gate_edge: float = 1.0 - smoothstep(0.0, 30.0, p.x - bounds.position.x)
            var gate_width: float = 1.0 - smoothstep(7.0, 18.0, absf(p.y - Swamp.GATE_Z))
            var gate: float = gate_edge * gate_width
            var pass_height: float = Swamp.GATE_HEIGHT + maxf(0.0, p.x - bounds.position.x) * 0.05
            height = lerpf(height, pass_height, gate)
            road = maxf(road, (1.0 - smoothstep(4.0, 7.0, absf(p.y - Swamp.GATE_Z))) * (1.0 - smoothstep(26.0, 33.0, p.x - bounds.position.x)))
            # Đèo lên Đỉnh Tinh Tú (R4): từ Cổng Hầm Hải Đăng vòng sang đông bắc, xẻ sống núi phía bắc.
            var peak_info: Vector2 = _peak_pass(p)
            var peak_cut: float = 1.0 - smoothstep(4.0, 11.0, peak_info.x + blend * 1.5)
            height = lerpf(height, peak_info.y, peak_cut)
            gate = maxf(gate, peak_cut)
            road = maxf(road, 1.0 - smoothstep(2.2, 3.4, peak_info.x + blend * 0.55))
            var sand := (1.0 - smoothstep(2.4, 5.4, stream)) * (1.0 - road * 0.65)
            var rock := cliff * (1.0 - road) * (1.0 - sand)
            var grass := maxf(0.0, (1.0 - road) * (1.0 - sand) * (1.0 - rock))
            var grown := smoothstep(path_half + 0.7, path_half + 5.0, trail_info.x)
            var forest := lerpf(0.4, 0.94, maxf(smoothstep(0.0, 24.0, absf(p.x)), cliff))
            forest *= grown * (1.0 - clearing) * smoothstep(4.5, 7.0, stream)
            forest *= 1.0 - smoothstep(0.05, 0.45, gate)
            heightmap.set_pixel(px, py, Layout.encode_height(height))
            splat.set_pixel(px, py, Color(grass, road, rock, sand))
            density.set_pixel(px, py, Color(forest, 0, 0))
            var map_color := Color("#698B54").lerp(Color("#385943"), forest)
            map_color = map_color.lerp(Color("#7C8174"), rock).lerp(Color("#AC9065"), road)
            map_color = map_color.lerp(Color("#B1A17B"), sand)
            map_color = map_color.lightened(clampf(height * 0.014 + blend * 0.13, 0.0, 0.25))
            if height < Layout.WATER_Y and stream < Layout.STREAM_BANK_LIMIT:
                map_color = Color("#4F8C9D")
            if absf(p.x) < Layout.BRIDGE_HALF_WIDTH and absf(p.y + 105.0) < Layout.BRIDGE_HALF_LENGTH:
                map_color = Color("#AD8053")
            map.set_pixel(px, py, map_color)
    var paths := [Layout.DIR + "heightmap.png", Layout.DIR + "splat.png",
        Layout.DIR + "density.png", Layout.MAP_BASE]
    var images: Array[Image] = [heightmap, splat, density, map]
    for i in images.size():
        var error := images[i].save_png(paths[i])
        if error != OK:
            push_error("%s: %s" % [paths[i], error_string(error)])
            quit(1)
            return
    print("[r1_maps] %s samples, %.1f m per sample" % [size, Layout.PIXEL])
    quit(0)

const PEAK_PASS: Array[Vector3] = [Vector3(10, 2.0, -180), Vector3(33, 4.6, -186), Vector3(42, 8.0, -195.5)]

## Khoảng cách tới đèo R4 (x) và độ cao mặt đèo ở điểm gần nhất (y).
func _peak_pass(p: Vector2) -> Vector2:
    var best := Vector2(INF, 0.0)
    for i in range(1, PEAK_PASS.size()):
        var a := Vector2(PEAK_PASS[i - 1].x, PEAK_PASS[i - 1].z)
        var b := Vector2(PEAK_PASS[i].x, PEAK_PASS[i].z)
        var segment := b - a
        var along := clampf((p - a).dot(segment) / segment.length_squared(), 0.0, 1.0)
        var distance := p.distance_to(a + segment * along)
        if distance < best.x:
            best = Vector2(distance, lerpf(PEAK_PASS[i - 1].y, PEAK_PASS[i].y, along))
    return best

func _trail_sample(p: Vector2) -> Vector2:
    var closest := Vector2(INF, 0.0)
    for i in range(1, trail.size()):
        var a := Vector2(trail[i - 1].x, trail[i - 1].z)
        var b := Vector2(trail[i].x, trail[i].z)
        var segment := b - a
        var along := clampf((p - a).dot(segment) / segment.length_squared(), 0.0, 1.0)
        var distance := p.distance_to(a + segment * along)
        if distance < closest.x:
            closest = Vector2(distance, lerpf(trail[i - 1].y, trail[i].y, along))
    return closest
