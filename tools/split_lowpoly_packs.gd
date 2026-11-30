extends SceneTree

const PACKS := {
    "VillagePack": "res://assets/lowpoly_packs/VillagePack/VillagePack.glb",
    "Fishing_village_pack": "res://assets/lowpoly_packs/Fishing_village_pack/fishing_village_pack.glb",
    "CementeryPack": "res://assets/lowpoly_packs/CementeryPack/CementeryPack.glb",
    "TreesPack": "res://assets/lowpoly_packs/TreesPack/TreesPack.glb",
    "RocksPack": "res://assets/lowpoly_packs/RocksPack/RocksPack.glb",
    "Asian_Pack": "res://assets/lowpoly_packs/Asian_Pack/AsianPack.glb"
}

func _initialize() -> void:
    var catalog := {"packs": {}}
    for pack: String in PACKS:
        var source: String = PACKS[pack]
        var scene := load(source) as PackedScene
        var entries: Array = []
        var output_dir := "res://assets/lowpoly_packs/%s/split" % pack
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
        if scene != null:
            var root_node := scene.instantiate()
            for child: Node in root_node.get_children():
                var id := String(child.name).to_snake_case()
                var path := "%s/%s.tscn" % [output_dir, id]
                var marker := Node3D.new()
                marker.name = String(child.name)
                var copy := child.duplicate()
                marker.add_child(copy)
                copy.owner = marker
                marker.set_meta("source_pack", source)
                marker.set_meta("source_node", String(child.name))
                var packed := PackedScene.new()
                packed.pack(marker)
                ResourceSaver.save(packed, path)
                entries.append({"name": String(child.name), "scene": path, "aabb": _aabb(child)})
            root_node.free()
        catalog.packs[pack] = {"source": source, "split": entries}
    var file := FileAccess.open("res://assets/lowpoly_packs/catalog.json", FileAccess.WRITE)
    file.store_string(JSON.stringify(catalog, "  "))
    file.close()
    print("[pack_split] packs=%d" % catalog.packs.size())
    quit(0)

func _aabb(node: Node) -> Array:
    var first := true
    var box := AABB()
    for item: Node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh := item as MeshInstance3D
        if mesh == null or mesh.mesh == null:
            continue
        var local: AABB = node.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
        box = local if first else box.merge(local)
        first = false
    return [box.position.x, box.position.y, box.position.z, box.size.x, box.size.y, box.size.z]
