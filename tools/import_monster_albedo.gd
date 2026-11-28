@tool
extends EditorScenePostImport

# The Quaternius monster rigs only need their base-color maps in the toon pass.
func _post_import(scene: Node) -> Object:
    for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh.mesh.get_surface_count():
            var material := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
            if material == null:
                continue
            material.normal_enabled = false
            material.normal_texture = null
            material.ao_enabled = false
            material.ao_texture = null
            material.roughness_texture = null
            material.metallic_texture = null
            material.emission_enabled = false
            material.emission_texture = null
    return scene
