class_name TreasureChest
extends Node3D

const CHEST: String = "res://assets/treasure/Chest/Basic_Chest/Basic_Chest_"
const OPEN_ANGLE: float = -1.88

var hinge: Node3D
var opened: bool
var _tween: Tween


func build(tint: Color = Color.WHITE, range_end: float = 24.0) -> void:
    add_child(ItemModels.model(CHEST + "Bottom.glb", 0.0, tint, false, range_end))
    hinge = ItemModels.model(CHEST + "Top.glb", 0.0, tint, false, range_end)
    hinge.name = "Hinge"
    hinge.position = Vector3(0.0, 0.55745, -0.5166)
    add_child(hinge)


func set_open(value: bool, animate: bool = false) -> void:
    if _tween != null and _tween.is_running():
        if opened == value:
            return
        _tween.kill()
    opened = value
    var angle: float = OPEN_ANGLE if value else 0.0
    if not animate or not value:
        hinge.rotation.x = angle
        return
    _tween = create_tween()
    _tween.tween_property(hinge, "rotation:x", angle, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    var glow: OmniLight3D = OmniLight3D.new()
    glow.position = Vector3.UP * 0.8
    glow.light_color = Color("#FFE293")
    glow.light_energy = 1.7
    glow.omni_range = 4.0
    add_child(glow)
    _tween.parallel().tween_property(glow, "light_energy", 0.0, 0.8)
    _tween.tween_callback(glow.queue_free)
