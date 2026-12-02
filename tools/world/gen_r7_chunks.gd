extends SceneTree
## Bake địa hình Cao Nguyên Rồng Ngủ (R7): mesh low-poly + HeightMapShape3D + navmesh theo chunk 32 m.
##   godot --headless --path . --script res://tools/world/gen_r7_chunks.gd

const Layout := preload("res://prototype/world/regions/r7_layout.gd")
const Chunk := preload("res://prototype/world/terrain_chunk_resource.gd")

func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Layout.DIR + "chunks"))
    var count := Vector2i((Layout.BOUNDS.size / float(Layout.CHUNK_SIZE)).ceil())
    for z in count.y:
        for x in count.x:
            var error := ResourceSaver.save(_bake(Vector2i(x, z)), Layout.chunk_path(Vector2i(x, z)), ResourceSaver.FLAG_COMPRESS)
            if error != OK:
                push_error("R7 chunk save failed: " + error_string(error))
                quit(1)
                return
    print("[r7_bake] %d chunks, %dx%dm" % [count.x * count.y, Layout.BOUNDS.size.x, Layout.BOUNDS.size.y])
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
    var roads := PackedFloat32Array()
    var steeps := PackedFloat32Array()
    var heights := PackedFloat32Array()
    var deep := PackedByteArray()
    var ash := PackedFloat32Array()
    for z in cells_z + 1:
        for x in cells_x + 1:
            var local := Vector2(x, z)
            var world := Layout.BOUNDS.position + offset + local
            var h := Layout.height(world)
            vertices.append(Vector3(local.x, h, local.y))
            heights.append(Layout.collision_height(world))
            deep.append(1 if h < Layout.EDGE_Y else 0)
            ash.append(1.0 - smoothstep(Layout.CALDERA_RIM - 4.0, Layout.CALDERA_RIM + 14.0, Layout.caldera_distance(world)))
            roads.append(1.0 - smoothstep(Layout.PATH_HALF - 0.6, Layout.PATH_HALF + 0.8, Layout.path_distance(world)))
            # Độ dốc mượt (sai phân trung tâm 1.5 m) để màu đá chuyển êm, không vỡ theo từng tam giác.
            var gx := (Layout.height(world + Vector2(1.5, 0)) - Layout.height(world - Vector2(1.5, 0))) / 3.0
            var gz := (Layout.height(world + Vector2(0, 1.5)) - Layout.height(world - Vector2(0, 1.5))) / 3.0
            steeps.append(smoothstep(0.42, 0.85, Vector2(gx, gz).length()))
    nav.vertices = vertices
    for z in cells_z:
        for x in cells_x:
            var a := z * (cells_x + 1) + x
            var b := a + 1
            var c := a + cells_x + 1
            var d := c + 1
            _tri(surface, nav, vertices, roads, steeps, ash, deep, [a, b, c])
            _tri(surface, nav, vertices, roads, steeps, ash, deep, [b, d, c])
    surface.index()
    resource.mesh = surface.commit()
    resource.ground = HeightMapShape3D.new()
    resource.ground.map_width = cells_x + 1
    resource.ground.map_depth = cells_z + 1
    resource.ground.map_data = heights
    resource.navigation = nav
    return resource

func _tri(surface: SurfaceTool, nav: NavigationMesh, vertices: PackedVector3Array, roads: PackedFloat32Array, steeps: PackedFloat32Array, ash: PackedFloat32Array, deep: PackedByteArray, ids: Array[int]) -> void:
    var a: Vector3 = vertices[ids[0]]
    var b: Vector3 = vertices[ids[1]]
    var c: Vector3 = vertices[ids[2]]
    var normal := (c - a).cross(b - a).normalized()
    for i in 3:
        surface.set_normal(normal)
        surface.set_color(Color(roads[ids[i]], steeps[ids[i]], ash[ids[i]]))
        surface.add_vertex(vertices[ids[i]])
    if normal.y > 0.72 and deep[ids[0]] + deep[ids[1]] + deep[ids[2]] == 0:
        nav.add_polygon(PackedInt32Array(ids))
