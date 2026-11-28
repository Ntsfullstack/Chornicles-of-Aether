extends RefCounted

const RECOLOR: Shader = preload("res://prototype/shaders/enemy_recolor.gdshader")

static func build(enemy: PrototypeEnemy, definition: Dictionary) -> KayKitCharacter:
    var model := KayKitCharacter.new()
    model.name = "EnemyVisual"
    model.rotation.y = PI
    model.scale = Vector3.ONE * enemy.body_scale
    enemy.add_child(model)
    if not model.configure(str(definition["model"]), str(definition.get("texture", ""))):
        model.queue_free()
        return null
    if definition.has("tint") or definition.has("aura"):
        _recolor(model, Color(str(definition.get("tint", "#FFFFFF"))),
            Elements.color(str(definition.get("aura", definition["element"]))))
    for slot: String in ["weapon", "offhand"]:
        var item: Dictionary = definition.get(slot, {})
        if not item.is_empty():
            model.attach_weapon(str(item["hand"]), str(item["model"]), float(item["scale"]))
    if definition.has("aura"):
        _aura(enemy, str(definition["aura"]))
    return model

static func _recolor(model: KayKitCharacter, tint: Color, rim: Color) -> void:
    for mesh: MeshInstance3D in model.model.find_children("*", "MeshInstance3D", true, false):
        var original := mesh.material_override as ShaderMaterial
        if original == null:
            continue
        var texture: Variant = original.get_shader_parameter("albedo_texture")
        var material := original.duplicate() as ShaderMaterial
        material.shader = RECOLOR
        material.set_shader_parameter("albedo_texture", texture)
        material.set_shader_parameter("use_texture", texture is Texture2D)
        material.set_shader_parameter("tint", tint)
        material.set_shader_parameter("aura_color", rim)
        material.set_shader_parameter("rim_strength", 1.4 * BinbunFX.LIGHT_SCALE)
        mesh.material_override = material

static func _aura(enemy: PrototypeEnemy, element: String) -> void:
    var aura := Node3D.new()
    aura.name = "ElementAura"
    aura.scale = Vector3.ONE * enemy.body_scale
    enemy.add_child(aura)
    var tint := Elements.color(element)
    var ring := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2.ONE * 1.95
    ring.mesh = plane
    ring.position.y = 0.065
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var ring_material := ShaderMaterial.new()
    ring_material.shader = KenneyFX.SHADER_MIX
    ring_material.set_shader_parameter("tex", KenneyFX.tex("circle_05"))
    ring_material.set_shader_parameter("tint", Color(tint, 0.56))
    ring.material_override = ring_material
    aura.add_child(ring)

    var particles := CPUParticles3D.new()
    particles.amount = 8
    particles.lifetime = 1.35
    particles.local_coords = true
    particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    particles.emission_sphere_radius = 0.52
    particles.position.y = 0.55
    particles.direction = Vector3.UP
    particles.spread = 35.0
    particles.gravity = Vector3.UP * 0.35
    particles.initial_velocity_min = 0.15
    particles.initial_velocity_max = 0.42
    particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    particles.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 2.5, 2))
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE * 0.15
    var particle_material := StandardMaterial3D.new()
    particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    particle_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    particle_material.albedo_texture = KenneyFX.tex("spark_04")
    particle_material.albedo_color = Color(tint, 0.65)
    quad.material = particle_material
    particles.mesh = quad
    aura.add_child(particles)
