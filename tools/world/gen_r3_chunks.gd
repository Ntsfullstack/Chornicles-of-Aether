extends SceneTree

const Layout := preload("res://prototype/world/regions/r3_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")

func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Layout.DIR + "chunks"))
    for z in 5:
        for x in 5:
            var error := ResourceSaver.save(_bake(Vector2i(x, z)), Layout.chunk_path(Vector2i(x, z)), ResourceSaver.FLAG_COMPRESS)
            if error != OK:
                push_error("R3 chunk save failed: " + error_string(error))
                quit(1)
                return
    print("[r3_bake] 25 chunks, 140x140m")
    quit(0)

func _bake(coord: Vector2i) -> Resource:
    var resource := Chunk.new()
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var nav := NavigationMesh.new()
    var offset := Vector2(coord * Layout.CHUNK_SIZE)
    # Chunk mép cắt đúng theo biên vùng: 140 m / 32 m để lại dải 12 m, không được tràn sang R1/R0.
    var cells_x: int = mini(Layout.CHUNK_SIZE, int(Layout.BOUNDS.size.x - offset.x))
    var cells_z: int = mini(Layout.CHUNK_SIZE, int(Layout.BOUNDS.size.y - offset.y))
    var vertices := PackedVector3Array()
    var heights := PackedFloat32Array()
    for z in cells_z + 1:
        for x in cells_x + 1:
            var local := Vector2(x, z)
            var world := Layout.BOUNDS.position + offset + local
            var h := Layout.height(world)
            vertices.append(Vector3(local.x, h, local.y))
            heights.append(h)
    nav.vertices = vertices
    for z in cells_z:
        for x in cells_x:
            var a := z * (cells_x + 1) + x
            var b := a + 1
            var c := a + cells_x + 1
            var d := c + 1
            _tri(surface, nav, vertices, [a, b, c])
            _tri(surface, nav, vertices, [b, d, c])
    surface.index()
    resource.mesh = surface.commit()
    resource.ground = HeightMapShape3D.new()
    resource.ground.map_width = cells_x + 1
    resource.ground.map_depth = cells_z + 1
    resource.ground.map_data = heights
    resource.navigation = nav
    return resource

func _tri(surface: SurfaceTool, nav: NavigationMesh, vertices: PackedVector3Array, ids: Array[int]) -> void:
    var a: Vector3 = vertices[ids[0]]
    var b: Vector3 = vertices[ids[1]]
    var c: Vector3 = vertices[ids[2]]
    var normal := (c - a).cross(b - a).normalized()
    for p in [a, b, c]:
        surface.set_normal(normal)
        surface.add_vertex(p)
    if normal.y > 0.72:
        nav.add_polygon(PackedInt32Array(ids))
