@tool
extends SceneTree
## Run after gen_r1_maps and scatter to bake the surface, collision and navigation.

const Layout := preload("res://prototype/world/regions/r1_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")
const Scatter := preload("res://prototype/world/regions/r1_scatter.gd")
const STEP := 1

var heights: Image
var scatter: Dictionary
var bounds: Rect2
var chunk_size: int
var cells: int

func _initialize() -> void:
    var world := WorldData.new()
    bounds = world.region_bounds(Layout.ID)
    chunk_size = world.chunk_size(Layout.ID)
    cells = chunk_size / STEP
    heights = Image.load_from_file(Layout.DIR + "heightmap.png")
    scatter = Scatter.load_points()
    if heights == null or heights.is_empty() or scatter.is_empty():
        push_error("Run gen_r1_maps.gd and scatter.gd before baking terrain")
        quit(1)
        return
    var count := Vector2i(bounds.size / float(chunk_size))
    for z in count.y:
        for x in count.x:
            var coord := Vector2i(x, z)
            var chunk := _bake(coord)
            var error := ResourceSaver.save(chunk, Layout.chunk_path(coord), ResourceSaver.FLAG_COMPRESS)
            if error != OK:
                push_error("Could not save chunk %s: %s" % [coord, error_string(error)])
                quit(1)
                return
    var error := ResourceSaver.save(_bake_stream(), Layout.DIR + "stream.res")
    if error != OK:
        push_error("Could not save stream mesh: " + error_string(error))
        quit(1)
        return
    print("[r1_bake] %d chunks, %d m, %d triangles per chunk" % [count.x * count.y, chunk_size, cells * cells * 2])
    quit(0)

func _bake(coord: Vector2i) -> Resource:
    var resource := Chunk.new()
    var vertices := PackedVector3Array()
    var ground_heights := PackedFloat32Array()
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var nav := NavigationMesh.new()
    var offset := Vector2(coord * chunk_size)
    for z in cells + 1:
        for x in cells + 1:
            var local := Vector2(x * STEP, z * STEP)
            var pixel := Vector2i((offset + local) / Layout.PIXEL)
            var height := Layout.height_at(heights, pixel)
            ground_heights.append(height / STEP)
            vertices.append(Vector3(local.x, height, local.y))
    var trunks := PackedVector3Array()
    for z in range(coord.y - 1, coord.y + 2):
        for x in range(coord.x - 1, coord.x + 2):
            var neighbor := Vector2i(x, z)
            var points: Dictionary = scatter.get(Scatter.key(neighbor), {})
            for species in Scatter.SPECIES:
                if float(species.get("trunk", 0.0)) <= 0.0:
                    continue
                for tree: Array in points.get(species.id, []):
                    var local := Vector2(float(tree[0]), float(tree[2])) + Vector2((neighbor - coord) * chunk_size)
                    trunks.append(Vector3(local.x, float(tree[4]) * float(species.trunk) + 0.65, local.y))
    nav.vertices = vertices
    for z in cells:
        for x in cells:
            var a := z * (cells + 1) + x
            var b := a + 1
            var c := a + cells + 1
            var d := c + 1
            _triangle(surface, nav, vertices, trunks, offset, [a, b, c])
            _triangle(surface, nav, vertices, trunks, offset, [b, d, c])
    surface.index()
    resource.mesh = surface.commit()
    resource.navigation = nav
    resource.ground = HeightMapShape3D.new()
    resource.ground.map_width = cells + 1
    resource.ground.map_depth = cells + 1
    resource.ground.map_data = ground_heights
    return resource

func _triangle(surface: SurfaceTool, nav: NavigationMesh, vertices: PackedVector3Array,
        trunks: PackedVector3Array, offset: Vector2, indices: PackedInt32Array) -> void:
    var a := vertices[indices[0]]
    var b := vertices[indices[1]]
    var c := vertices[indices[2]]
    var normal := (c - a).cross(b - a).normalized()
    for p in [a, b, c]:
        surface.set_normal(normal)
        surface.set_uv((offset + Vector2(p.x, p.z)) / bounds.size)
        surface.add_vertex(p)
    var center := (a + b + c) / 3.0
    if normal.y < 0.76 or minf(a.y, minf(b.y, c.y)) < Layout.WATER_Y:
        return
    for trunk in trunks:
        if Vector2(center.x - trunk.x, center.z - trunk.z).length_squared() < trunk.y * trunk.y:
            return
    nav.add_polygon(indices)

func _bake_stream() -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ends: Array[Vector2] = []
    for i in roundi(bounds.size.x) + 1:
        var x := bounds.position.x + i
        var center := Layout.stream_z(x)
        var bank := Vector2(center, center)
        for side in [-1, 1]:
            var z := center
            for sample in range(ceili(Layout.STREAM_BANK_LIMIT / 0.25) + 1):
                z = center + float(sample) * 0.25 * side
                var local := Vector2(x, z) - bounds.position
                if Layout.baked_height(heights, local) >= Layout.WATER_Y:
                    break
            if side < 0:
                bank.x = z
            else:
                bank.y = z
        ends.append(bank)
    for i in ends.size() - 1:
        for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
                Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
            var along := i + corner.x
            surface.set_uv(Vector2(corner.y, along))
            surface.set_normal(Vector3.UP)
            surface.add_vertex(Vector3(bounds.position.x + along, Layout.WATER_Y, ends[along][corner.y]))
    surface.index()
    var material := ShaderMaterial.new()
    material.shader = preload("res://world/shared/water.gdshader")
    surface.set_material(material)
    return surface.commit()
