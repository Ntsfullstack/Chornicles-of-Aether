extends SceneTree

const STATUS_CASES: Dictionary = {
    "burn": ["imp_ember", "imp_fireball"],
    "slow": ["bone_frost", "ice_orb"],
    "poison": ["slime_wood", "slime_spore_pool"],
    "stun": ["slime_earth", "slime_gravel_burst"],
}

var _failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EnemySkills.DATA_PATH))
    var owners: Dictionary = {}
    var signatures: Dictionary = {}
    var arena := Node3D.new()
    root.add_child(arena)
    var player := PrototypePlayer.new()
    arena.add_child(player)
    player.setup(Callable())
    player.set_physics_process(false)
    for archetype: String in EnemyDB.ids():
        var definition: Dictionary = EnemyDB.get_def(archetype)
        if definition.has("variant_of"):
            continue
        for id: String in definition["skills"]:
            owners[id] = int(owners.get(id, 0)) + 1
    for archetype: String in EnemyDB.ids():
        var enemy: PrototypeEnemy = _enemy(arena, player, archetype)
        var kit: Array[Dictionary] = EnemySkills.for_enemy(enemy.rank, 1, archetype)
        var unique: bool = false
        var cap: int = 4 if archetype == "orc_chief" else (3 if enemy.rank in ["elite", "champion"] else 2)
        _expect(kit.size() <= cap, "%s exceeds its skill cap" % archetype)
        for skill: Dictionary in kit:
            var id: String = str(skill["id"])
            unique = unique or int(owners.get(id, 0)) == 1
            var element: String = EnemySkills.skill_element(skill, enemy.combat_element())
            _check_recipe(skill, element, signatures)
            _expect(enemy.force_skill(id), "%s could not cast %s" % [archetype, id])
            _check_telegraph(enemy, element)
            _expect(enemy.visual.current_animation == str(skill["windup_animation"]), "%s missing windup %s" %
                [archetype, skill["windup_animation"]])
            _finish(enemy)
            if not enemy.dead:
                _expect(enemy.visual.current_animation == str(skill["animation"]), "%s missing release %s" %
                    [archetype, skill["animation"]])
        var definition: Dictionary = EnemyDB.get_def(archetype)
        if definition.has("variant_of"):
            var base: String = str(definition["variant_of"])
            var base_def: Dictionary = EnemyDB.get_def(base)
            unique = false
            for base_skill: String in base_def["skills"]:
                if int(owners.get(base_skill, 0)) == 1:
                    unique = true
                    break
        _expect(unique, "%s has no exclusive runtime skill" % archetype)
        _clear_zones()
        player.element_state.clear()
        enemy.free()
    for phase: int in range(1, 4):
        var kit: Array[Dictionary] = EnemySkills.for_enemy("boss", phase, "bone_giant")
        _expect(kit.size() <= 3, "Boss phase %d exceeds its skill cap" % phase)
        for skill: Dictionary in kit:
            _check_recipe(skill, EnemySkills.element_for("boss", phase, "bone_giant"), signatures)
    for skill: Dictionary in data["skills"].values():
        var id: String = str(skill["id"])
        _expect(SkillVFX.ENEMY_FX.has(id), "%s has no VFX recipe" % id)
    _check_fx_catalog()
    _check_statuses(arena, player)
    await process_frame
    await _check_beam(arena)
    arena.free()
    print("[enemy_skill_variety] archetypes=%d skills=%d statuses=%d binbun=%d" %
        [EnemyDB.ids().size(), data["skills"].size(),
        STATUS_CASES.size(), BinbunFX.FX.size()])
    quit(1 if _failed else 0)

func _enemy(arena: Node3D, player: PrototypePlayer, archetype: String) -> PrototypeEnemy:
    var enemy := PrototypeEnemy.new()
    enemy.configure_archetype(archetype, 1)
    arena.add_child(enemy)
    enemy.build_body()
    enemy.setup(player)
    enemy.set_physics_process(false)
    player.global_position = Vector3.FORWARD * 1.2
    player.health = 10000.0
    player.max_health = 10000.0
    return enemy

func _check_recipe(skill: Dictionary, element: String, signatures: Dictionary) -> void:
    var id: String = str(skill["id"])
    var recipe: Dictionary = SkillVFX.ENEMY_FX.get(id, {})
    _expect(recipe.has("hit") and not str(recipe.get("hit", "")).is_empty(), "%s has no impact FX" % id)
    var parts: Array[String] = []
    for phase: String in ["cast", "hit", "shot", "flash", "accent"]:
        if recipe.has(phase):
            parts.append(str(recipe[phase]))
    if recipe.has("beam"):
        parts.append("beam")
    if recipe.get("portal", false):
        parts.append("portal")
    parts.sort()
    var signature: String = Elements.color(element).to_html() + ":" + ",".join(parts)
    var previous: String = str(signatures.get(signature, id))
    _expect(previous == id, "%s and %s share their FX and color" % [previous, id])
    signatures[signature] = id
    _expect(SkillVFX.enemy_palette(element)[0].is_equal_approx(Elements.color(element)), "%s has the wrong FX color" % id)

func _check_telegraph(enemy: PrototypeEnemy, element: String) -> void:
    if not is_instance_valid(enemy.skill_telegraph):
        _expect(false, "%s did not spawn a telegraph" % enemy.archetype_id)
        return
    var material := enemy.skill_telegraph.material_override as ShaderMaterial
    var tint: Color = material.get_shader_parameter("color")
    _expect(tint.is_equal_approx(Elements.color(element)), "%s telegraph color mismatch" % enemy.archetype_id)

func _finish(enemy: PrototypeEnemy) -> void:
    enemy._process_skill(enemy.skill_windup + 0.01)
    enemy._process_skill(0.01)

func _check_statuses(arena: Node3D, player: PrototypePlayer) -> void:
    for status: String in STATUS_CASES:
        var info: Array = STATUS_CASES[status]
        var enemy: PrototypeEnemy = _enemy(arena, player, str(info[0]))
        var id: String = str(info[1])
        player.element_state.clear()
        player.invulnerable_time = 1.0
        enemy.force_skill(id)
        _finish(enemy)
        Elements.tick(player, 0.05)
        _expect(Elements.active_skill_statuses(player.element_state).is_empty(), status + " bypassed dodge")
        _clear_zones()
        player.invulnerable_time = 0.0
        _expect(enemy.force_skill(id), "Cannot force " + id)
        _finish(enemy)
        _expect(status in Elements.active_skill_statuses(player.element_state), id + " did not apply " + status)
        if status in ["slow", "stun"]:
            _expect(Elements.movement_scale(player) < 1.0, status + " did not limit movement")
        _clear_zones()
        var hp: float = player.health
        for _frame: int in range(72):
            Elements.tick(player, 0.1)
        if status in ["burn", "poison"]:
            _expect(player.health < hp, status + " did not tick damage")
        _expect(Elements.active_skill_statuses(player.element_state).is_empty(), status + " failed to expire")
        _expect(is_equal_approx(Elements.movement_scale(player), 1.0), status + " still limits movement")
        enemy.free()

func _clear_zones() -> void:
    for zone: Node3D in get_nodes_in_group(Elements.SKILL_ZONE_GROUP):
        zone.free()

func _check_beam(arena: Node3D) -> void:
    var gold: Array[Color] = SkillVFX.enemy_palette("light")
    var purple: Array[Color] = SkillVFX.enemy_palette("dark")
    var first: Node3D = BinbunFX.beam(arena, Vector3.UP, Vector3(3, 1, 0), gold, 0.12, 0.60)
    var second: Node3D = BinbunFX.beam(arena, Vector3.UP, Vector3(0, 1, 3), purple, 0.25, 0.60)
    _expect(is_instance_valid(first) and is_instance_valid(second), "Beam could not instantiate")
    if first == null or second == null:
        return
    var first_base := first.find_child("BaseBeamVFX", true, false)
    var second_base := second.find_child("BaseBeamVFX", true, false)
    _expect(first_base != null and second_base != null, "Beam scene is missing")
    if first_base == null or second_base == null:
        return
    var first_core := first_base.get_node("BeamPivot/BeamScalor/BeamCore") as MeshInstance3D
    var second_core := second_base.get_node("BeamPivot/BeamScalor/BeamCore") as MeshInstance3D
    _expect(first_core.mesh != second_core.mesh and first_core.material_override != second_core.material_override,
        "Beam instances share mutable resources")
    var material := first_core.material_override as ShaderMaterial
    var tint: Color = material.get_shader_parameter("primary_color")
    _expect(tint.is_equal_approx(gold[0]), "Dark beam recolored the light beam")
    await create_timer(0.25).timeout
    var open: float = float(first_base.get("open_amount"))
    _expect(is_equal_approx(open, 1.0), "Beam failed to open")
    await create_timer(0.85).timeout
    _expect(not is_instance_valid(first) and not is_instance_valid(second), "Beam failed to free")

func _check_fx_catalog() -> void:
    var source := ""
    for path: String in _gd_files("res://prototype"):
        if path.get_file() not in ["binbun_fx.gd", "shader_warmup.gd"]:
            source += FileAccess.get_file_as_string(path)
    for key: String in BinbunFX.FX:
        _expect(BinbunFX._scene(key) != null, "Binbun scene missing for " + key)
        var referenced: bool = source.contains('"%s"' % key) if key != "beam" else source.contains("BinbunFX.beam(")
        _expect(referenced, "Binbun FX is unused in gameplay: " + key)

func _gd_files(path: String) -> Array[String]:
    var files: Array[String] = []
    var dir: DirAccess = DirAccess.open(path)
    if dir == null:
        return files
    for name: String in dir.get_files():
        if name.ends_with(".gd"):
            files.append(path.path_join(name))
    for name: String in dir.get_directories():
        files.append_array(_gd_files(path.path_join(name)))
    return files

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error(message)
