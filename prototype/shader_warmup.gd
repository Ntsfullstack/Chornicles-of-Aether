class_name ShaderWarmup
extends Node
## Làm ấm shader trong lúc splash/menu: vẽ trước mỗi loại vật liệu một lần trong SubViewport
## ẩn để Godot biên dịch pipeline sẵn. Không có bước này, lần đầu một vật liệu xuất hiện
## (vào hầm, tung chiêu, quái mới…) game khựng ~1 giây — trên điện thoại còn nặng hơn.
## Tự giải phóng sau vài khung. Dùng: `add_child(ShaderWarmup.new())`.

signal finished

const FRAMES := 8
const LINGER := 4.0
const CHARACTER := "res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb"
const SKELETON := "res://assets/kaykit/skeletons/characters/Skeleton_Warrior.glb"
const PROPS := [
    "res://assets/kaykit/dungeon/models/floor_wood_large.gltf",
    "res://assets/kaykit/resources/models/Wood_Log_A.gltf",
    "res://assets/kaykit/halloween/models/post_lantern.gltf",
]
const SHADERS := [
    "res://prototype/shaders/ground.gdshader",
    "res://world/shared/ground.gdshader",
    "res://world/shared/vegetation.gdshader",
    "res://world/shared/water.gdshader",
    "res://prototype/shaders/soft_ground_fx.gdshader",
    "res://prototype/shaders/enemy_recolor.gdshader",
    "res://prototype/shaders/kenney_sprite_mix.gdshader",
    "res://prototype/shaders/kenney_sprite_add.gdshader",
]

var _viewport: SubViewport
var _world: Node3D
var _frames := 0

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _viewport = SubViewport.new()
    _viewport.size = Vector2i(256, 256)
    _viewport.own_world_3d = true
    _viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(_viewport)
    _world = Node3D.new()
    _viewport.add_child(_world)
    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.fog_enabled = true
    environment.environment.fog_mode = Environment.FOG_MODE_DEPTH
    environment.environment.glow_enabled = true
    _world.add_child(environment)
    var sun := DirectionalLight3D.new()
    sun.shadow_enabled = true
    sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
    _world.add_child(sun)
    var lamp := OmniLight3D.new()
    lamp.position = Vector3(0.0, 2.0, 1.0)
    _world.add_child(lamp)
    var camera := Camera3D.new()
    _world.add_child(camera)
    camera.position = Vector3(0.0, 3.0, 7.0)
    camera.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)
    camera.current = true
    _spawn_samples()

func _spawn_samples() -> void:
    # Nhân vật skin + toon + outline (biến thể skinning của shader toon).
    var hero := _instance(CHARACTER, Vector3(-1.5, 0.0, 0.0))
    if hero != null:
        KayKitCharacter.apply_toon(hero, null, true, 0.018)
    var skeleton := _instance(SKELETON, Vector3(1.5, 0.0, 0.0))
    if skeleton != null:
        KayKitCharacter.apply_toon(skeleton, null, true, 0.018)
    # Prop tĩnh + biến thể MultiMesh (instancing) của shader toon.
    var x := -2.0
    for path: String in PROPS:
        var prop := _instance(path, Vector3(x, 0.0, -2.0))
        if prop != null:
            KayKitCharacter.apply_toon(prop, null, true, 0.012)
            _multimesh_copy(prop, Vector3(x, 0.0, -3.5))
        x += 2.0
    # Các shader môi trường / hiệu ứng trên một mặt phẳng nhỏ.
    var offset := -3.5
    for path: String in SHADERS:
        var shader := load(path) as Shader
        if shader == null:
            continue
        var quad := MeshInstance3D.new()
        var plane := PlaneMesh.new()
        plane.size = Vector2(0.8, 0.8)
        quad.mesh = plane
        var material := ShaderMaterial.new()
        material.shader = shader
        quad.material_override = material
        quad.position = Vector3(offset, 0.05, 1.5)
        _world.add_child(quad)
        offset += 1.0
    # Mọi hiệu ứng Binbun (hạt GPU + shader riêng của từng FX).
    for key: String in BinbunFX.FX.keys():
        if key != "beam":
            BinbunFX.spawn(_world, key, Vector3(0.0, 1.0, 0.0), SkillVFX.enemy_palette("light"), 0.4)
    BinbunFX.beam(_world, Vector3(-1.0, 1.0, 0.0), Vector3(1.0, 1.0, 0.0),
        SkillVFX.enemy_palette("light"), 0.12, 0.55)
    KenneyFX.sparks(_world, Vector3(0.0, 1.0, 0.0), Color.WHITE)
    KenneyFX.puff(_world, Vector3(0.0, 0.5, 0.0), Color.WHITE)

func _instance(path: String, at: Vector3) -> Node3D:
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var node := packed.instantiate() as Node3D
    _world.add_child(node)
    node.position = at
    return node

func _multimesh_copy(source: Node3D, at: Vector3) -> void:
    for node in source.find_children("*", "MeshInstance3D", true, false):
        var mesh_node := node as MeshInstance3D
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh_node.mesh
        multi.instance_count = 2
        multi.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3.ZERO))
        multi.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(0.5, 0.0, 0.0)))
        var instance := MultiMeshInstance3D.new()
        instance.multimesh = multi
        instance.material_override = mesh_node.material_override
        instance.position = at
        _world.add_child(instance)
        return

func _process(_delta: float) -> void:
    _frames += 1
    if _frames == FRAMES:
        # Shader đã biên dịch: báo xong, ngừng vẽ, nhưng giữ node thêm vài giây để tween/hiệu ứng
        # mẫu tự kết thúc (xoá sớm làm tween gọi lambda của node đã giải phóng → spam lỗi).
        finished.emit()
        _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
        _world.visible = false
        set_process(false)
        get_tree().create_timer(LINGER, true, false, true).timeout.connect(queue_free)
