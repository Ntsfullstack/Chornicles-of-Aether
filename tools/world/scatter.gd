extends SceneTree
## Deterministic dart-throwing Poisson disk samples, using shared grids across chunk seams.

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")

func _initialize() -> void:
    var world := WorldData.new()
    var bounds := world.region_bounds(Layout.ID)
    var chunk_size := world.chunk_size(Layout.ID)
    var density := Image.load_from_file(Layout.DIR + "density.png")
    var splat := Image.load_from_file(Layout.DIR + "splat.png")
    var heights := Image.load_from_file(Layout.DIR + "heightmap.png")
    if density == null or heights == null:
        push_error("Run gen_r1_maps.gd before scattering vegetation")
        quit(1)
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 271828
    var chunks := {}
    var groups := {}
    for species: Dictionary in Scatter.SPECIES:
        var group: String = species.group
        var grid: Dictionary = groups.get(group, {})
        groups[group] = grid
        var spacing: float = species.spacing
        var rarity := float(species.get("rarity", 1.0))
        var attempts := roundi(bounds.get_area() / (spacing * spacing) * 2.6 * rarity)
        var kept := 0
        for attempt in attempts:
            var local := Vector2(rng.randf_range(0.8, bounds.size.x - 0.8), rng.randf_range(0.8, bounds.size.y - 0.8))
            var pixel := Vector2i((local / Layout.PIXEL).round())
            var weight := density.get_pixelv(pixel).r
            if str(species.get("cover", "")) == "grass":
                # Cỏ/hoa phủ mọi vùng cỏ của splat (cả bãi trống), thưa dần ở mép đường.
                var sp := splat.get_pixelv(pixel.clamp(Vector2i.ZERO, splat.get_size() - Vector2i.ONE))
                weight = clampf((sp.r - 0.35) * 1.6, 0.0, 1.0)
            if weight < 0.03 or rng.randf() > weight:
                continue
            var cell := Vector2i((local / spacing).floor())
            if not _poisson_clear(local, cell, grid, spacing):
                continue
            var height := Layout.baked_height(heights, local)
            if height < Layout.WATER_Y:
                continue
            var cell_points: Array = grid.get(cell, [])
            cell_points.append(local)
            grid[cell] = cell_points
            # Mật độ 2/3 (tối ưu FPS cho MegaKit): ô vẫn được giữ chỗ để khoảng cách tự nhiên, chỉ bỏ 1/3 cây.
            kept += 1
            if kept % 3 == 0:
                continue
            var chunk := Vector2i((local / float(chunk_size)).floor())
            var chunk_key := Scatter.key(chunk)
            var per_species: Dictionary = chunks.get(chunk_key, {})
            var points: Array = per_species.get(species.id, [])
            var offset := local - Vector2(chunk * chunk_size)
            var scale := rng.randf_range(0.78, 1.24) * float(species.scale)
            points.append([snappedf(offset.x, 0.001), snappedf(height, 0.001), snappedf(offset.y, 0.001),
                snappedf(rng.randf() * TAU, 0.001), snappedf(scale, 0.001)])
            per_species[species.id] = points
            chunks[chunk_key] = per_species
    var file := FileAccess.open(Layout.DIR + "scatter.json", FileAccess.WRITE)
    if file == null:
        push_error("Could not write scatter.json")
        quit(1)
        return
    file.store_string(JSON.stringify(chunks))
    file.close()
    var count := 0
    for chunk: Dictionary in chunks.values():
        for samples: Array in chunk.values():
            count += samples.size()
    print("[r1_scatter] %d Poisson samples across %d chunks" % [count, chunks.size()])
    quit(0)

func _poisson_clear(local: Vector2, cell: Vector2i, grid: Dictionary, spacing: float) -> bool:
    for z in range(cell.y - 1, cell.y + 2):
        for x in range(cell.x - 1, cell.x + 2):
            for other: Vector2 in grid.get(Vector2i(x, z), []):
                if local.distance_squared_to(other) < spacing * spacing:
                    return false
    return true
