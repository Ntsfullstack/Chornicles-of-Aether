@tool
extends SceneTree
## Bake R2 heightmap to the same chunk resource used by R1.

const Layout: GDScript = preload("res://prototype/world/regions/r2_layout.gd")
const Chunk: GDScript = preload("res://prototype/world/terrain_chunk_resource.gd")
const CHUNK_SIZE: int = 32

var _heights: Image

func _initialize() -> void:
    var bounds: Rect2 = Layout.BOUNDS
    var count: Vector2i = Vector2i((bounds.size / float(CHUNK_SIZE)).ceil())
    _heights = Image.load_from_file(Layout.DIR + "heightmap.png")
    if _heights == null or _heights.is_empty():
        push_error("Run gen_r2_maps.gd before baking R2.")
        quit(1)
        return
    for z: int in count.y:
        for x: int in count.x:
            var coord: Vector2i = Vector2i(x, z)
            var resource: Resource = _bake(coord, bounds)
            var error: Error = ResourceSaver.save(resource, Layout.chunk_path(coord), ResourceSaver.FLAG_COMPRESS)
            if error != OK:
                push_error("Cannot bake R2 %s: %s" % [coord, error_string(error)])
                quit(1)
                return
    print("[r2_bake] chunks=%d" % (count.x * count.y))
    quit()

func _bake(coord: Vector2i, bounds: Rect2) -> Resource:
    var chunk: Chunk = Chunk.new()
    var surface: SurfaceTool = SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var heights: PackedFloat32Array = PackedFloat32Array()
    var vertices: PackedVector3Array = PackedVector3Array()
    var origin: Vector2 = Vector2(coord * CHUNK_SIZE)
    var extent: Vector2i = Vector2i((bounds.size - origin).min(Vector2.ONE * CHUNK_SIZE))
    var stride: int = extent.x + 1
    for z: int in extent.y + 1:
        for x: int in extent.x + 1:
            var texel: Color = _heights.get_pixelv(Vector2i((origin + Vector2(x, z)) / Layout.PIXEL).clamp(Vector2i.ZERO, _heights.get_size() - Vector2i.ONE))
            var h: float = lerpf(-8.0, 16.0, float(texel.r8 * 256 + texel.g8) / 65535.0)
            heights.append(h)
            vertices.append(Vector3(x, h, z))
    var nav: NavigationMesh = NavigationMesh.new()
    nav.vertices = vertices
    for z: int in extent.y:
        for x: int in extent.x:
            var a: int = z * stride + x
            _triangle(surface, nav, vertices, origin, bounds, [a, a + 1, a + stride])
            _triangle(surface, nav, vertices, origin, bounds, [a + 1, a + stride + 1, a + stride])
    surface.index()
    chunk.mesh = surface.commit()
    var map: HeightMapShape3D = HeightMapShape3D.new()
    map.map_width = extent.x + 1
    map.map_depth = extent.y + 1
    map.map_data = heights
    chunk.ground = map
    chunk.navigation = nav
    return chunk

func _triangle(surface: SurfaceTool, nav: NavigationMesh, vertices: PackedVector3Array,
        origin: Vector2, bounds: Rect2, indices: PackedInt32Array) -> void:
    var a: Vector3 = vertices[indices[0]]
    var b: Vector3 = vertices[indices[1]]
    var c: Vector3 = vertices[indices[2]]
    var normal: Vector3 = (c - a).cross(b - a).normalized()
    for p: Vector3 in [a, b, c]:
        var at: Vector2 = origin + Vector2(p.x, p.z)
        surface.set_normal(normal)
        surface.set_uv((at / bounds.size * (bounds.size / Layout.PIXEL) + Vector2(0.5, 0.5)) /
            (bounds.size / Layout.PIXEL + Vector2.ONE))
        surface.add_vertex(p)
    var center: Vector3 = (a + b + c) / 3.0
    if normal.y > 0.76 and Layout.walkable(bounds.position + origin + Vector2(center.x, center.z)):
        nav.add_polygon(indices)
