extends CanvasLayer
## Chuyển scene có hiệu ứng mờ dần, và hiện toast thông báo ngắn.

const SCENES := {
	"title": "res://scenes/title/title_screen.tscn",
	"home": "res://scenes/home/home_screen.tscn",
	"chapters": "res://scenes/chapter/chapter_select.tscn",
	"story": "res://scenes/story/story_scene.tscn",
}

## Tham số truyền sang scene kế tiếp (vd. id chương).
var params: Dictionary = {}

var _fade := ColorRect.new()
var _busy := false
var _toast: PanelContainer
var _toast_label := Label.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade.color = Palette.BG_DEEP
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)

	_toast = PanelContainer.new()
	_toast.theme_type_variation = "GlassPanel"
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 140
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast_label.theme_type_variation = "GoldLabel"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)
	add_child(_toast)


func go(scene_key: String, p: Dictionary = {}, duration := 0.35) -> void:
	if _busy:
		return
	_busy = true
	params = p
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, duration)
	await tw.finished
	get_tree().change_scene_to_file(SCENES.get(scene_key, scene_key))
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, duration)
	await tw.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func toast(text: String, seconds := 1.6) -> void:
	_toast_label.text = text
	_toast.reset_size()
	_toast.position.x = (get_viewport().get_visible_rect().size.x - _toast.size.x) * 0.5
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.15)
	tw.tween_interval(seconds)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.3)
