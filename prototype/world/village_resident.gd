extends KayKitCharacter

const SPEECH_RADIUS := 4.0
const ACTIVE_RADIUS := 25.0
const LINE_SECONDS := 3.4

var speech: Label3D
var speech_offset: float = 2.75
var before_boss: Array[String] = []
var after_boss: Array[String] = []
var waypoints: Array[Vector3] = []
var activity: String = "Idle_B"
var motion_clip: String = "Walking_A"
var motion_speed: float = 0.0
var stop_seconds: float = 0.0
var home_yaw: float
var cart: Node3D
var _cart_offset: Vector3
var _cart_yaw: float
var _waypoint: int = 1
var _stop_left: float
var _spoken: int
var _line_left: float
var _boss_was_defeated: bool
var _visual_meshes: Array[MeshInstance3D] = []
var _work_tool: Node3D
var _lunch: Node3D
var _work_clock: float


func set_lunch_break(tool: Node3D, snack: Node3D) -> void:
    _work_tool = tool
    _lunch = snack
    _lunch.hide()
    _work_clock = 9.0


func setup_speech() -> void:
    _visual_meshes.assign(model.find_children("*", "MeshInstance3D", true, false))
    speech = Label3D.new()
    speech.name = "SpeechBubble"
    speech.font = CozyTheme.font(false, 700)
    speech.font_size = 39
    speech.pixel_size = 0.003
    speech.outline_size = 12
    speech.modulate = CozyTheme.CREAM
    speech.outline_modulate = CozyTheme.OUTLINE
    speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech.top_level = true
    add_child(speech)
    speech.hide()
    var clip := _resolve_animation(activity)
    if not clip.is_empty():
        var source := animation_player.get_animation(clip)
        if source.loop_mode == Animation.LOOP_NONE:
            var loop := source.duplicate() as Animation
            loop.loop_mode = Animation.LOOP_LINEAR
            var library := AnimationLibrary.new()
            library.add_animation(activity, loop)
            animation_player.add_animation_library(&"activity", library)
            activity = "activity/" + activity
    play(activity)
    animation_player.advance(0.0)

func tow_cart(node: Node3D, offset: Vector3, yaw: float) -> void:
    cart = node
    _cart_offset = offset
    _cart_yaw = yaw
    _move_cart()

func update_activity(delta: float, viewer: Vector3) -> void:
    var distance_sq: float = global_position.distance_squared_to(viewer)
    var near: bool = distance_sq <= ACTIVE_RADIUS * ACTIVE_RADIUS
    model.visible = near
    var shadow: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
        if distance_sq < 10.0 * 10.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for mesh: MeshInstance3D in _visual_meshes:
        if mesh.cast_shadow != shadow:
            mesh.cast_shadow = shadow
    if is_instance_valid(cart):
        cart.visible = near
    if not near:
        if animation_player.is_playing():
            animation_player.pause()
        return
    var clip := activity
    if is_instance_valid(_lunch):
        _work_clock = fmod(_work_clock + delta, 24.0)
        var eating: bool = _work_clock >= 14.0
        _lunch.visible = eating
        _work_tool.visible = not eating
        if eating:
            clip = "Holding_B"
    if waypoints.size() > 1:
        var target := waypoints[_waypoint]
        var offset := target - position
        if _stop_left > 0.0:
            _stop_left -= delta
        elif offset.length_squared() <= 0.01:
            _waypoint = (_waypoint + 1) % waypoints.size()
            _stop_left = stop_seconds
        else:
            clip = motion_clip
            position = position.move_toward(target, motion_speed * delta)
            rotation.y = lerp_angle(rotation.y, atan2(offset.x, offset.z), minf(1.0, delta * 7.0))
            _move_cart()
    if clip != current_animation or not animation_player.is_playing():
        play(clip)

func update_speech(delta: float, nearby: bool, boss_defeated: bool) -> void:
    if boss_defeated != _boss_was_defeated:
        _boss_was_defeated = boss_defeated
        _spoken = 0
        _line_left = 0.0
    if not nearby:
        if speech.visible:
            _line_left = 0.0
        speech.hide()
        return
    var lines := after_boss if boss_defeated else before_boss
    _line_left -= delta
    if _line_left <= 0.0:
        speech.text = lines[_spoken % lines.size()]
        _spoken += 1
        _line_left = LINE_SECONDS
    speech.global_position = global_position + Vector3.UP * (speech_offset * scale.y)
    speech.show()

func _move_cart() -> void:
    if is_instance_valid(cart):
        cart.position = position + _cart_offset.rotated(Vector3.UP, rotation.y)
        cart.rotation.y = rotation.y + _cart_yaw
