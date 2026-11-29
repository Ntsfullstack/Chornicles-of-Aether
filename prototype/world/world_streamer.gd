class_name WorldStreamer
extends Node3D

signal chunk_loaded(coord: Vector2i)
signal chunk_unloaded(coord: Vector2i)

const LOAD_RADIUS := 2
const RELEASE_RADIUS := 3

var bounds: Rect2
var chunk_size: int
var active_chunks: Dictionary[Vector2i, Node3D] = {}
var _requested: Dictionary[Vector2i, String] = {}
var _center := Vector2i(99999, 99999)
var _dimensions: Vector2i
var _path_for: Callable
var _instantiate_chunk: Callable

func configure(region_bounds: Rect2, size_m: int, path_for: Callable, instantiate_chunk: Callable) -> void:
    bounds = region_bounds
    chunk_size = size_m
    _dimensions = Vector2i((bounds.size / float(chunk_size)).ceil())
    _path_for = path_for
    _instantiate_chunk = instantiate_chunk

func chunk_coord(position: Vector3) -> Vector2i:
    return Vector2i(((Vector2(position.x, position.z) - bounds.position) / float(chunk_size)).floor())

func is_spawn_zone_active(position: Vector3) -> bool:
    return active_chunks.has(chunk_coord(position))

func update_position(position: Vector3) -> void:
    var next := chunk_coord(position)
    if next != _center:
        _center = next
        for coord: Vector2i in active_chunks.keys():
            if _distance(coord) > RELEASE_RADIUS:
                var chunk := active_chunks[coord]
                remove_child(chunk)
                chunk.queue_free()
                active_chunks.erase(coord)
                chunk_unloaded.emit(coord)
        for radius in range(LOAD_RADIUS + 1):
            for z in range(next.y - radius, next.y + radius + 1):
                for x in range(next.x - radius, next.x + radius + 1):
                    var coord := Vector2i(x, z)
                    if _distance(coord) == radius:
                        _request(coord)
    for coord: Vector2i in _requested.keys():
        var path := _requested[coord]
        var status := ResourceLoader.load_threaded_get_status(path)
        if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
            continue
        _requested.erase(coord)
        var resource := ResourceLoader.load_threaded_get(path)
        if status != ResourceLoader.THREAD_LOAD_LOADED:
            push_error("Could not load world chunk " + path)
        elif _distance(coord) <= RELEASE_RADIUS:
            _add_chunk(coord, resource)
            # Limit main-thread instantiation to one chunk per frame.
            break

# Scene entry and teleports need a floor before enabling player physics.
func load_immediate(coord: Vector2i) -> void:
    if not _contains(coord) or active_chunks.has(coord):
        return
    var path: String = _path_for.call(coord)
    var resource: Resource
    if _requested.erase(coord):
        resource = ResourceLoader.load_threaded_get(path)
    else:
        resource = ResourceLoader.load(path)
    if resource != null:
        _add_chunk(coord, resource)

func load_all() -> void:
    for z in _dimensions.y:
        for x in _dimensions.x:
            load_immediate(Vector2i(x, z))

func _request(coord: Vector2i) -> void:
    if not _contains(coord) or active_chunks.has(coord) or _requested.has(coord):
        return
    var path: String = _path_for.call(coord)
    var error := ResourceLoader.load_threaded_request(path)
    if error == OK:
        _requested[coord] = path
    else:
        push_error("Could not request %s: %s" % [path, error_string(error)])

func _add_chunk(coord: Vector2i, resource: Resource) -> void:
    var node: Node3D = _instantiate_chunk.call(coord, resource)
    add_child(node)
    active_chunks[coord] = node
    chunk_loaded.emit(coord)

func _contains(coord: Vector2i) -> bool:
    return Rect2i(Vector2i.ZERO, _dimensions).has_point(coord)

func _distance(coord: Vector2i) -> int:
    var delta := (coord - _center).abs()
    return maxi(delta.x, delta.y)

func _exit_tree() -> void:
    for path: String in _requested.values():
        ResourceLoader.load_threaded_get(path)
    _requested.clear()
