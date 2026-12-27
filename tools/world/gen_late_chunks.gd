extends SceneTree
## Sinh chunk địa hình cho vùng thêm sau (prototype/world/late_layouts.gd):
##   godot --headless --path . --script res://tools/world/gen_late_chunks.gd -- r10_glass
## Màu đỉnh do layout quyết định (vertex_color).

const Late := preload("res://prototype/world/late_layouts.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")

var Layout: GDScript

func _initialize() -> void:
    var id: String = OS.get_cmdline_user_args()[0]
    Layout = Late.ALL[id]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Layout.DIR + "chunks"))
    var count := Vector2i((Layout.BOUNDS.size / float(Layout.CHUNK_SIZE)).ceil())
    for z in count.y:
        for x in count.x:
            var error := ResourceSaver.save(_bake(Vector2i(x, z)), Layout.chunk_path(Vector2i(x, z)), ResourceSaver.FLAG_COMPRESS)
            if error != OK:
                push_error("Chunk save failed: " + error_string(error))
                quit(1)
                return
    print("[%s] %d chunks, %dx%dm" % [id, count.x * count.y, Layout.BOUNDS.size.x, Layout.BOUNDS.size.y])
    quit(0)

func _bake(coord: Vector2i) -> Resource:
    var resource := Chunk.new()
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var nav := NavigationMesh.new()
    var offset := Vector2(coord * Layout.CHUNK_SIZE)
    var cells_x: int = mini(Layout.CHUNK_SIZE, int(Layout.BOUNDS.size.x - offset.x))
    var cells_z: int = mini(Layout.CHUNK_SIZE, int(Layout.BOUNDS.size.y - offset.y))
    var vertices := PackedVector3Array()
    var colors := PackedColorArray()
    var heights := PackedFloat32Array()
    for z in cells_z + 1:
        for x in cells_x + 1:
            var world: Vector2 = Layout.BOUNDS.position + offset + Vector2(x, z)
            var h: float = Layout.height(world)
            vertices.append(Vector3(x, h, z))
            heights.append(h)
            var dx: float = Layout.height(world + Vector2(1, 0)) - Layout.height(world - Vector2(1, 0))
            var dz: float = Layout.height(world + Vector2(0, 1)) - Layout.height(world - Vector2(0, 1))
            var steep: float = smoothstep(0.35, 0.9, Vector2(dx, dz).length() * 0.5)
            var road: float = 1.0 - smoothstep(Layout.PATH_HALF * 0.55, Layout.PATH_HALF + 0.8, Layout.path_distance(world))
            colors.append(Layout.vertex_color(world, h, road, steep))
    nav.vertices = vertices
    for z in cells_z:
        for x in cells_x:
            var a := z * (cells_x + 1) + x
            var b := a + 1
            var c := a + cells_x + 1
            var d := c + 1
            _tri(surface, nav, vertices, colors, [a, b, c])
            _tri(surface, nav, vertices, colors, [b, d, c])
    surface.index()
    resource.mesh = surface.commit()
    resource.ground = HeightMapShape3D.new()
    resource.ground.map_width = cells_x + 1
    resource.ground.map_depth = cells_z + 1
    resource.ground.map_data = heights
    resource.navigation = nav
    return resource

func _tri(surface: SurfaceTool, nav: NavigationMesh, vertices: PackedVector3Array, colors: PackedColorArray, ids: Array[int]) -> void:
    var a: Vector3 = vertices[ids[0]]
    var b: Vector3 = vertices[ids[1]]
    var c: Vector3 = vertices[ids[2]]
    var normal := (c - a).cross(b - a).normalized()
    for i: int in 3:
        surface.set_normal(normal)
        surface.set_color(colors[ids[i]])
        surface.add_vertex(vertices[ids[i]])
    if normal.y > 0.72:
        nav.add_polygon(PackedInt32Array(ids))
