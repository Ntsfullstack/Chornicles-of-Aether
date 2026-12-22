extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_monsters.gd -- <dir>

const Game := preload("res://prototype/prototype_main.tscn")
const Route := preload("res://tools/dungeon_test_route.gd")
const Stag := preload("res://assets/characters/monsters/forest_stag.tscn")
const LINEUPS := [
    ["peak_warden", "peak_hunter", "peak_bronze_guard", "peak_star_keeper", "temple_sentinel", "temple_eclipse_knight", "highland_cultist"],
    ["highland_wyvern_rider", "highland_flame_warden", "coast_raider_axe", "coast_raider_archer", "coast_cultist", "coast_bone_crossbow"],
    ["bandit_axe", "bandit_archer", "bandit_knife", "bandit_captain", "fallen_knight", "cultist", "mist_wraith"],
    ["bone_grunt", "bone_guard", "bone_rogue", "bone_mage", "bone_fire", "bone_frost", "bone_storm"],
    ["bone_crossbow", "bone_bomber", "bone_giant", "bone_necromancer", "bone_swarm", "stone_sentinel", "aether_mote"],
    ["forest_wolf", "mist_fox", "wild_bull", "forest_stag", "imp_ember", "puglin", "orc_chief"],
    ["slime_fire", "slime_water", "slime_earth", "slime_wood", "slime_metal"],
]
const SPACING := 4.6
const DEPTH := 5.2
var _output: String
var _failed := false
var _rows: Array[Node3D] = []
var _camera: Camera3D


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    _output = ProjectSettings.globalize_path("res://" + args[0]) if not args[0].is_absolute_path() else args[0]
    if DirAccess.make_dir_recursive_absolute(_output) != OK:
        quit(1)
        return
    SaveSystem.enabled = false
    var village := Game.instantiate()
    village.set_meta("capture_region", "r0_village")
    root.add_child(village)
    village.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var npcs: Array[Dictionary] = []
    for npc: Dictionary in village.npcs:
        if npc.has("quest_marker"):
            npcs.append({"name": npc["npc_name"], "model": npc["node"].model.scene_file_path})
    village.free()
    var stage := Node3D.new()
    root.add_child(stage)
    _light(stage)
    _camera = Camera3D.new()
    _camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    _camera.keep_aspect = Camera3D.KEEP_WIDTH
    stage.add_child(_camera)
    _camera.current = true

    var row := _row(stage)
    for index in CharacterDB.ORDER.size():
        var class_id: String = CharacterDB.ORDER[index]
        var data := CharacterDB.get_def(class_id)
        _human(row, str(data["model"]), str(data["name"]), index, CharacterDB.ORDER.size() + npcs.size(), str(data["weapon"]) if data.has("weapon") else "")
    for index in npcs.size():
        var npc := npcs[index]
        _human(row, npc.model, npc.name, index + CharacterDB.ORDER.size(), CharacterDB.ORDER.size() + npcs.size())

    for ids: Array in LINEUPS:
        row = _row(stage)
        for index in ids.size():
            var id: String = ids[index]
            var definition := EnemyDB.get_def(id)
            var character := Stag.instantiate() as MonsterKit if id == "forest_stag" else (load(definition.asset) as PackedScene).instantiate() as MonsterKit
            if id != "forest_stag":
                character.scale = Vector3.ONE * float(definition.scale)
            character.position.x = _column(index, ids.size())
            row.add_child(character)
            _label(row, "Nai Rừng" if id == "forest_stag" else definition.name, character.position.x)
    _aim(Vector3(0, 0, -DEPTH * 2.5), Vector3(4.5, 27, 34), 41.5)
    await _shot("00_toan_canh")
    for index in _rows.size():
        for other in _rows.size():
            _rows[other].visible = other == index
        _aim(_rows[index].position + Vector3.UP * 1.45, Vector3(2.2, 4.4, 17), 36.5 if index == 0 else 33.0)
        await _shot("%02d_hang" % (index + 1))
    stage.free()
    await _game_shots()
    quit(1 if _failed else 0)


func _row(stage: Node3D) -> Node3D:
    var row := Node3D.new()
    row.position.z = -DEPTH * _rows.size()
    stage.add_child(row)
    _rows.append(row)
    return row


func _column(index: int, count: int) -> float:
    return (index - (count - 1) * 0.5) * SPACING


func _human(row: Node3D, model: String, label: String, index: int, count: int, weapon := "") -> void:
    var character := KayKitCharacter.new()
    character.position.x = _column(index, count)
    row.add_child(character)
    character.configure(model)
    if not weapon.is_empty():
        character.attach_weapon("r", weapon)
    character.play("Idle_A", 0.0)
    _label(row, label, character.position.x)


func _label(row: Node3D, text: String, x: float) -> void:
    var label := Label3D.new()
    label.text = text
    label.position = Vector3(x, 0.12, 1.5)
    label.font_size = 36
    label.pixel_size = 0.008
    label.outline_size = 10
    label.modulate = Color("#F3E5C7")
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    row.add_child(label)


func _light(stage: Node3D) -> void:
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#A7BAC8")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#BDD0EA")
    env.environment.ambient_light_energy = 0.7
    stage.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, 27, 0)
    sun.shadow_enabled = true
    stage.add_child(sun)
    var floor := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(50, 38)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#777C6E")
    plane.material = material
    floor.mesh = plane
    floor.position = Vector3(0, -0.05, -12)
    stage.add_child(floor)


func _aim(at: Vector3, offset: Vector3, viewport_width: float) -> void:
    _camera.size = viewport_width
    _camera.position = at + offset
    _camera.look_at(at, Vector3.UP)


func _shot(filename: String, delay := 0.45) -> void:
    await create_timer(delay).timeout
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.save_png(_output.path_join(filename + ".png")) != OK:
        _failed = true


func _game_shots() -> void:
    var game := Game.instantiate()
    root.add_child(game)
    game._set_hud_visible(false)
    game.player.set_physics_process(false)
    game.player.invulnerable_time = 90.0
    var camp: Vector3 = game.world_data.poi_position("forest_bandit_camp")
    game.player.global_position = camp + Vector3(0, 0.25, 3)
    game._load_forest_floor()
    await create_timer(1.2).timeout
    game.set_process(false)
    var camera: Camera3D = game.camera_rig
    camera.global_position = camp + Vector3(4.0, 7.0, 10.0)
    camera.look_at(camp + Vector3.UP)
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id.begins_with("bandit") and enemy.global_position.distance_to(camp) < 14.0:
            enemy.force_skill("bandit_arrow" if enemy.archetype_id == "bandit_archer" else "combo_slash")
    await _shot("07_trai_son_tac", 0.28)
    game.quest_manager.from_dict({"rewarded": true})
    game._enter_dungeon()
    Route.clear_guards(game)
    Route.enter_large_room(game)
    for enemy: PrototypeEnemy in game.enemies:
        enemy.set_physics_process(false)
    var at: Vector3 = game.dungeon_root.rooms["combat_large"].global_position
    game.player.global_position = at + Vector3.UP * 0.5
    camera.global_position = at + Vector3(3, 12, 9)
    camera.look_at(at + Vector3.UP * 0.6)
    RenderingServer.global_shader_parameter_set(&"occlusion_target", game.player.global_position + Vector3.UP)
    await _shot("08_ham_chien_dau_lon")
    var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    print("[review_monsters] combat_large enemies=%d calls=%d budget=150" % [game.enemies.size(), calls])
    _failed = _failed or calls > 150
    game.free()
